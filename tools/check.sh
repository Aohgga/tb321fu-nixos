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

cache="$ROOT/prebuilt/kernel"
mapfile -t narinfos < <(find "$cache" -maxdepth 1 -name '*.narinfo' -print | sort)
test "${#narinfos[@]}" -gt 0 || fail "missing kernel narinfo"
test "${#narinfos[@]}" -eq 2 || fail "expected kernel out and modules narinfos, found ${#narinfos[@]}"
grep -q 'tb321fu-kernel-1:' "$ROOT/modules/system/prebuilt-kernel.nix" \
  || grep -q 'tb321fu-kernel-1:' "$ROOT/modules/system/prebuilt-kernel-impl.nix" \
  || fail "kernel public key missing from base configuration"

declare -A seen_paths=()
declare -A seen_nars=()
declare -A seen_derivers=()
for narinfo in "${narinfos[@]}"; do
  name="$(basename "$narinfo")"
  grep -q '^Sig: tb321fu-kernel-1:' "$narinfo" || fail "$name is not signed with tb321fu-kernel-1"
  store_path="$(sed -n 's/^StorePath: //p' "$narinfo" | head -n 1)"
  test -n "$store_path" || fail "$name has no StorePath"
  url="$(sed -n 's/^URL: //p' "$narinfo" | head -n 1)"
  test -n "$url" || fail "$name has no URL"
  test -f "$cache/$url" || fail "missing kernel NAR $url"
  deriver="$(sed -n 's/^Deriver: //p' "$narinfo" | head -n 1)"
  test -n "$deriver" || fail "$name has no Deriver"
  seen_paths[$store_path]=1
  seen_nars[$url]=1
  seen_derivers[$deriver]=1
done

test "${#seen_derivers[@]}" -eq 1 || fail "kernel outputs have different Deriver values"
kernel_out=""
kernel_modules=""
for store_path in "${!seen_paths[@]}"; do
  base="${store_path##*/}"
  name="${base#*-}"
  case "$name" in
    linux-tb321fu-*-modules) kernel_modules="$store_path" ;;
    linux-tb321fu-*) kernel_out="$store_path" ;;
    *) fail "unexpected kernel cache output: $store_path" ;;
  esac
done
test -n "$kernel_out" || fail "missing kernel out in prebuilt/kernel"
test -n "$kernel_modules" || fail "missing kernel modules in prebuilt/kernel"

if [[ -d "$cache/nar" ]]; then
  while IFS= read -r nar; do
    rel="${nar#"$cache"/}"
    [[ -v "seen_nars[$rel]" ]] || fail "unreferenced kernel NAR $rel"
  done < <(find "$cache/nar" -type f -print | sort)
fi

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
  eval_out="$(cd "$ROOT/config" && nix eval --raw --extra-experimental-features 'nix-command flakes' \
    '.#nixosConfigurations.tb321fu.config.boot.kernelPackages.kernel.outPath')" \
    || fail "kernel out evaluation failed"
  eval_modules="$(cd "$ROOT/config" && nix eval --raw --extra-experimental-features 'nix-command flakes' \
    '.#nixosConfigurations.tb321fu.config.boot.kernelPackages.kernel.modules.outPath')" \
    || fail "kernel modules evaluation failed"
  [[ -v "seen_paths[$eval_out]" ]] \
    || fail "prebuilt/kernel does not match kernel out; run tools/update-prebuilt-kernel.sh"
  [[ -v "seen_paths[$eval_modules]" ]] \
    || fail "prebuilt/kernel does not match kernel modules; run tools/update-prebuilt-kernel.sh"
fi

printf 'check ok\n'
