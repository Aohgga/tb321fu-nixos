#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
fail() {
  printf 'check: %s\n' "$*" >&2
  exit 1
}

for file in \
  flake.nix \
  flake.lock \
  config/flake.nix \
  config/flake.lock \
  config/configuration.nix \
  config/minimal.nix \
  hardware-configuration.nix \
  prebuilt/kernel/nix-cache-info; do
  test -e "$ROOT/$file" || fail "missing $file"
done

test ! -e "$ROOT/user" || fail "old user/ layer must not exist"
test ! -e "$ROOT/base" || fail "old base/ layer must not exist"

narinfo="$(find "$ROOT/prebuilt/kernel" -maxdepth 1 -name '*.narinfo' -print -quit)"
test -n "$narinfo" || fail "missing kernel narinfo"
grep -q '^Sig: tb321fu-kernel-1:' "$narinfo" || fail "kernel cache is not signed with tb321fu-kernel-1"
grep -q 'tb321fu-kernel-1:' "$ROOT/modules/system/prebuilt-kernel.nix" \
  || grep -q 'tb321fu-kernel-1:' "$ROOT/modules/system/prebuilt-kernel-impl.nix" \
  || fail "kernel public key missing from base configuration"

url="$(sed -n 's/^URL: //p' "$narinfo" | head -n 1)"
test -n "$url" || fail "kernel narinfo has no URL"
test -f "$ROOT/prebuilt/kernel/$url" || fail "missing kernel NAR $url"

other_prebuilt="$(find "$ROOT/prebuilt" -mindepth 1 -maxdepth 1 ! -name kernel -print -quit)"
test -z "$other_prebuilt" || fail "unexpected prebuilt entry: $other_prebuilt"

if find "$ROOT/resources" -name '*.pkg.tar.zst' -print -quit | grep -q .; then
  fail "compiled pkg.tar.zst files must be downloaded, not committed"
fi

tracked="$(git -C "$ROOT" ls-files)"
if printf '%s\n' "$tracked" | grep -Eq '(^|/)private/|(^|/)secrets/.*\.(age|key|yaml|yml|json)|(^|/)config\.yaml$'; then
  fail "private material is tracked by git"
fi

test ! -e "$ROOT/.github/workflows/cachix.yml" || fail "Cachix workflow should not exist"

if [[ "${1:-}" != "--skip-eval" ]] && command -v nix >/dev/null 2>&1; then
  (cd "$ROOT/config" && nix eval --raw --extra-experimental-features 'nix-command flakes' \
    '.#nixosConfigurations.tb321fu.config.system.build.toplevel.drvPath' >/dev/null) \
    || fail "flake evaluation failed"
  (cd "$ROOT/config" && nix eval --raw --extra-experimental-features 'nix-command flakes' \
    '.#nixosConfigurations.tb321fuMinimal.config.system.build.toplevel.drvPath' >/dev/null) \
    || fail "minimal flake evaluation failed"
fi

printf 'check ok\n'
