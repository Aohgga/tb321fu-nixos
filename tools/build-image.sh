#!/usr/bin/env bash
# Build the three flashable images and collect them in images/out/.
#
# Usage:
#   ./tools/build-image.sh
#   ./tools/build-image.sh --variant minimal
#   ./tools/build-image.sh --variant full --out images/out/full
#
# The full image uses config/configuration.nix; the minimal image uses
# config/minimal.nix (root/nixos, NetworkManager, SSH, console only).
#
# Uses tools/nix-aarch64.sh (unprivileged user namespace + static qemu + a
# private chroot Nix store) so no host-wide binfmt setup is needed.
#
# Entry point: the config flake.
set -euo pipefail

PROJECT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
VARIANT=full
OUT=""
while [ "$#" -gt 0 ]; do
  case "$1" in
    --variant)
      [ "$#" -ge 2 ] || { echo "error: --variant requires a value" >&2; exit 2; }
      VARIANT="$2"
      shift 2
      ;;
    --out)
      [ "$#" -ge 2 ] || { echo "error: --out requires a value" >&2; exit 2; }
      OUT="$2"
      shift 2
      ;;
    *)
      echo "error: unknown argument: $1" >&2
      exit 2
      ;;
  esac
done

case "$VARIANT" in
  full)
    IMAGES_ATTR="images.tb321fu"
    : "${OUT:=$PROJECT/images/out}"
    ;;
  minimal)
    IMAGES_ATTR="images.tb321fuMinimal"
    : "${OUT:=$PROJECT/images/out/minimal}"
    ;;
  *)
    echo "error: unknown variant: $VARIANT (expected full or minimal)" >&2
    exit 2
    ;;
esac

STORE="${TB321FU_NIX_STORE:-${XDG_CACHE_HOME:-$HOME/.cache}/tb321fu-nixroot}"
STATUS_FILE="${TB321FU_BUILD_STATUS:-/tmp/tb321fu-build.status}"
# Show the build phase in the log and in $STATUS_FILE.  A terminal progress
# bar is only useful while watching the script; the status file lets the
# caller check the same state from another shell/chat.
stage() {
  local n="$1" total="$2" label="$3"
  local width=24 filled=$((n * 24 / total))
  local bar="" rest=""
  printf -v bar '%*s' "$filled" ''
  bar="${bar// /#}"
  printf -v rest '%*s' "$((width - filled))" ''
  rest="${rest// /-}"
  printf '[%s%s] %d/%d %s\n' "$bar" "$rest" "$n" "$total" "$label" | tee "$STATUS_FILE"
}

fail_status() {
  printf '[FAILED] %s\n' "$1" >> "$STATUS_FILE"
}

build_image() {
  local image="$1"
  if [ "$NATIVE" = 1 ]; then
    nix build --no-link --print-out-paths \
      --extra-experimental-features 'nix-command flakes' \
      "$PROJECT/config#$IMAGES_ATTR.$image"
  else
    "$PROJECT/tools/nix-aarch64.sh" build --no-link --print-out-paths \
      --extra-experimental-features 'nix-command flakes' \
      "$PROJECT/config#$IMAGES_ATTR.$image"
  fi
}

if [ "$(uname -m)" = "aarch64" ] && [ "${TB321FU_FORCE_QEMU:-0}" != 1 ]; then
  NATIVE=1
  SRC_PREFIX=""
else
  NATIVE=0
  SRC_PREFIX="$STORE"
fi

stage 1 6 "building boot image"
boot_path="$(build_image boot | tail -n 1)"
stage 2 6 "building super image"
super_path="$(build_image super | tail -n 1)"
stage 3 6 "building rootfs image"
rootfs_path="$(build_image rootfs | tail -n 1)"

stage 4 6 "copying images to $OUT"
mkdir -p "$OUT"
# Outputs from the private chroot store are logical /nix/store paths there;
# on the host they live under $STORE/nix/store.
cp -f "$SRC_PREFIX$boot_path" "$OUT/boot.img"
cp -f "$SRC_PREFIX$super_path" "$OUT/super.img"
cp -f "$SRC_PREFIX$rootfs_path" "$OUT/rootfs.img"

install -m 755 "$PROJECT/images/flash.sh" "$OUT/flash.sh"
stage 5 6 "writing checksums"
(cd "$OUT" && sha256sum boot.img super.img rootfs.img > SHA256SUMS)

stage 6 6 "done"
echo "Images written to $OUT"
ls -lh "$OUT"
