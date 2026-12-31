#!/usr/bin/env bash
# 在 x86_64 构建机上重建 tb321fu 内核预编译缓存。
# 缓存必须同时包含内核 out 和 modules：aohg-nixos 的平板系统构建需要这两个
# 输出；缺少 modules 时平板会尝试本地构建内核，并在 installkernel 上报
# required system x86_64-linux / current system aarch64-linux。
set -euo pipefail

PROJECT_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
STORE="${TB321FU_NIX_STORE:-${XDG_CACHE_HOME:-$HOME/.cache}/tb321fu-nixroot}"
KEY="${TB321FU_KERNEL_KEY:-$HOME/Documents/tb321fu-kernel-key/tb321fu-kernel-key.sec}"
CACHE="$PROJECT_ROOT/prebuilt/kernel"
ATTR='./config#nixosConfigurations.tb321fu.config.boot.kernelPackages.kernel'

if [[ "$(uname -m)" != x86_64 ]]; then
  echo "error: 内核缓存必须在 x86_64 构建机上生成（当前 $(uname -m)）" >&2
  exit 1
fi
if [[ ! -r "$KEY" ]]; then
  echo "error: 找不到内核签名密钥：$KEY（可用 TB321FU_KERNEL_KEY 指定）" >&2
  exit 1
fi
test -x "$PROJECT_ROOT/tools/check.sh" || {
  echo "error: 缺少 tools/check.sh" >&2
  exit 1
}

mkdir -p "$STORE"
cd "$PROJECT_ROOT"

nix_store=(nix --store "$STORE" --extra-experimental-features 'nix-command flakes')
nix_build=(
  "${nix_store[@]}"
  --option build-users-group ""
  --option require-drop-supplementary-groups false
  --option sandbox false
)

KERNEL="$("${nix_build[@]}" build --no-link --print-out-paths "$ATTR.out")"
MODULES="$("${nix_build[@]}" build --no-link --print-out-paths "$ATTR.modules")"
for path in "$KERNEL" "$MODULES"; do
  test -e "$STORE$path" || {
    echo "error: 构建结果不存在于私有 store：$STORE$path" >&2
    exit 1
  }
done

for path in "$KERNEL" "$MODULES"; do
  "${nix_store[@]}" store sign --key-file "$KEY" "$path"
done

tmp="$(mktemp -d "$PROJECT_ROOT/prebuilt/.kernel.new.XXXXXX")"
old="$PROJECT_ROOT/prebuilt/.kernel.old.$$"
cleanup() {
  if [[ -n "${old:-}" && -e "$old" && ! -e "$CACHE" ]]; then
    mv "$old" "$CACHE"
  fi
  if [[ -n "${tmp:-}" ]]; then
    rm -rf -- "$tmp"
  fi
}
trap cleanup EXIT

"${nix_store[@]}" copy --to "file://$tmp" "$KERNEL" "$MODULES"
chmod 755 "$tmp"

test ! -e "$old" || rm -rf -- "$old"
if [[ -e "$CACHE" ]]; then
  mv "$CACHE" "$old"
fi
if mv "$tmp" "$CACHE"; then
  tmp=""
  rm -rf -- "$old"
  old=""
else
  if [[ -e "$old" ]]; then
    mv "$old" "$CACHE"
  fi
  echo "error: 无法替换 $CACHE" >&2
  exit 1
fi

"$PROJECT_ROOT/tools/check.sh" --skip-eval

echo "内核缓存已更新："
echo "  out:     $KERNEL"
echo "  modules: $MODULES"
echo "下一步：提交 prebuilt/kernel 的变更，并在 aohg-nixos 中更新 tb321fu-nixos pin。"
