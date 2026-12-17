#!/usr/bin/env bash
# Flash the TB321FU NixOS image. Requires an unlocked bootloader and
# Android platform-tools (adb/fastboot). This ERASES the tablet's userdata.
set -euo pipefail

DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
BOOT="$DIR/boot.img"
SUPER="$DIR/super.img"
ROOTFS="$DIR/rootfs.img"

for f in "$BOOT" "$SUPER" "$ROOTFS"; do
  [ -f "$f" ] || { echo "error: missing $f" >&2; exit 1; }
done

if [ "${1:-}" != "--yes" ]; then
  cat <<'EOF'
This will replace Android / the current installation on the TB321FU:
  boot.img   -> boot_a (or the active boot slot)
  super.img  -> super
  rootfs.img -> userdata (all data on the tablet is erased)

Back up the tablet and make sure the bootloader is unlocked first.
Type YES to continue:
EOF
  read -r answer
  [ "$answer" = "YES" ] || { echo "aborted"; exit 1; }
fi

adb reboot bootloader 2>/dev/null || true
echo "Waiting for fastboot device..."
for _ in $(seq 1 30); do
  fastboot devices 2>/dev/null | grep -q 'fastboot' && break
  sleep 1
done
fastboot devices 2>/dev/null | grep -q 'fastboot' || {
  echo "error: no fastboot device found (or USB permission missing)." >&2
  exit 1
}

unlock_state="$(fastboot getvar unlocked 2>&1 | sed -n 's/^unlocked: *//p' | head -n 1 | tr -d '\r')"
if [ -z "$unlock_state" ]; then
  unlock_state="$(
    fastboot oem device-info 2>&1 |
      sed -n 's/.*Device unlocked: *//p' |
      head -n 1 |
      tr -d '\r'
  )"
fi
case "$unlock_state" in
  no|false|0)
    echo "error: the bootloader is locked." >&2
    echo "This image replaces the Android boot chain and requires an unlocked bootloader;" >&2
    echo "unlocking with the Lenovo sn.img procedure erases the tablet." >&2
    exit 1
    ;;
  yes|true|1)
    ;;
  "")
    echo "warning: could not determine the bootloader unlock state; continuing." >&2
    ;;
  *)
    echo "warning: unrecognized unlock state '$unlock_state'; continuing." >&2
    ;;
esac

slotfile="$(mktemp)"
fastboot getvar current-slot >"$slotfile" 2>&1 || true
slot="$(sed -n 's/^current-slot: *//p' "$slotfile" | head -n 1)"
rm -f "$slotfile"
case "$slot" in
  b) bootPart=boot_b ;;
  *) bootPart=boot_a ;;
esac
echo "Using $bootPart (active slot: ${slot:-unknown})"

fastboot flash "$bootPart" "$BOOT"
fastboot flash super "$SUPER"
fastboot -S 700M flash userdata "$ROOTFS"
fastboot reboot
echo "Flashing complete. The first boot can take longer (ext4 resize, KDE setup)."
