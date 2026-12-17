#!/usr/bin/env bash
# Build the three flashable images and collect them in images/out/.
#
# Uses tools/nix-aarch64.sh (unprivileged user namespace + static qemu + a
# private chroot Nix store) so no host-wide binfmt setup is needed.
#
# Personal entry points:
#   default              user/flake.nix (flake mode)
#   TB321FU_IMAGE_MODE=channel ./tools/build-image.sh   user/images.nix
set -euo pipefail

PROJECT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
OUT="${1:-$PROJECT/images/out}"
STORE="${TB321FU_NIX_STORE:-${XDG_CACHE_HOME:-$HOME/.cache}/tb321fu-nixroot}"
STATUS_FILE="${TB321FU_BUILD_STATUS:-/tmp/tb321fu-build.status}"
MODE="${TB321FU_IMAGE_MODE:-flake}"

case "$MODE" in
  flake|channel) ;;
  *) printf 'unknown TB321FU_IMAGE_MODE: %s\n' "$MODE" >&2; exit 1 ;;
esac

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
  if [[ "$MODE" == channel ]]; then
    "$PROJECT/tools/nix-aarch64.sh" build --no-link --print-out-paths \
      --file "$PROJECT/user/images.nix" "images.$image"
  else
    "$PROJECT/tools/nix-aarch64.sh" build --no-link --print-out-paths \
      --extra-experimental-features 'nix-command flakes' \
      "$PROJECT/user#images.tb321fu.$image"
  fi
}

stage 1 6 "building boot image"
boot_path="$(build_image boot | tail -n 1)"
stage 2 6 "building super image"
super_path="$(build_image super | tail -n 1)"
stage 3 6 "building rootfs image"
rootfs_path="$(build_image rootfs | tail -n 1)"

stage 4 6 "copying images to images/out"
mkdir -p "$OUT"
# Outputs from the private chroot store are logical /nix/store paths there;
# on the host they live under $STORE/nix/store.
cp -f "$STORE$boot_path" "$OUT/boot.img"
cp -f "$STORE$super_path" "$OUT/super.img"
cp -f "$STORE$rootfs_path" "$OUT/rootfs.img"

install -m 755 "$PROJECT/images/flash.sh" "$OUT/flash.sh"
stage 5 6 "writing checksums"
(cd "$OUT" && sha256sum boot.img super.img rootfs.img > SHA256SUMS)

stage 6 6 "done"
echo "Images written to $OUT"
ls -lh "$OUT"
