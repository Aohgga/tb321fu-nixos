#!/usr/bin/env bash
# Build aarch64 derivations on an x86_64 host without installing NixOS binfmt
# or a remote builder.
#
# It runs Nix inside an unprivileged user namespace, registers a static
# qemu-aarch64 in that namespace's binfmt_misc instance, and uses a private
# chroot store so no root-owned paths on the host are modified.
#
# Requirements on the host:
#   - unprivileged user namespaces (kernel.unprivileged_userns_clone)
#   - nixpkgs available as `nixpkgs` in the flake registry (only to locate
#     pkgsStatic.qemu-user if TB321FU_QEMU_STATIC is not set)
#
# Usage:
#   tools/nix-aarch64.sh build ./config#nixosConfigurations.tb321fu.config.boot.kernelPackages.kernel
#   TB321FU_NIX_STORE=... tools/nix-aarch64.sh build ./config#...
set -euo pipefail

PROJECT_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
STORE="${TB321FU_NIX_STORE:-${XDG_CACHE_HOME:-$HOME/.cache}/tb321fu-nixroot}"
QEMU_STATIC="${TB321FU_QEMU_STATIC:-}"

if [[ -z "$QEMU_STATIC" ]]; then
  QEMU_STATIC="$(command -v qemu-aarch64-static || true)"
fi
if [[ -z "$QEMU_STATIC" || ! -x "$QEMU_STATIC" ]]; then
  QEMU_STATIC="$(
    nix build --no-link --print-out-paths \
      --extra-experimental-features 'nix-command flakes' \
      nixpkgs#pkgsStatic.qemu-user 2>/dev/null | tail -n1
  )/bin/qemu-aarch64"
fi
if [[ ! -x "$QEMU_STATIC" ]]; then
  echo "error: no executable static qemu-aarch64 (set TB321FU_QEMU_STATIC)" >&2
  exit 1
fi

mkdir -p "$STORE"
cd "$PROJECT_ROOT"

QEMU_STATIC="$QEMU_STATIC" STORE="$STORE" exec unshare -Urmf bash -c '
  set -euo pipefail
  export PATH="/run/current-system/sw/bin:$PATH"
  mount --make-rprivate / 2>/dev/null || true
  bm="$(mktemp -d /tmp/tb321fu-binfmt.XXXXXX)"
  trap "umount \"$bm\" 2>/dev/null || true; rmdir \"$bm\" 2>/dev/null || true" EXIT
  mount -t binfmt_misc binfmt_misc "$bm"
  printf "%s\n" ":qemu-aarch64:M::\x7fELF\x02\x01\x01\x00\x00\x00\x00\x00\x00\x00\x00\x00\x02\x00\xb7\x00:\xff\xff\xff\xff\xff\xff\xff\x00\xff\xff\xff\xff\xff\xff\xff\xff\xfe\xff\xff\xff:$QEMU_STATIC:OCF" > "$bm/register"
  nix --store "$STORE" \
    --option build-users-group "" \
    --option require-drop-supplementary-groups false \
    --option sandbox false \
    --option extra-platforms aarch64-linux \
    --extra-experimental-features "nix-command flakes" \
    "$@"
' -- "$@"
