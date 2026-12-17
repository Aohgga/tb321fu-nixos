# The stock Qualcomm ABL tracks A/B boot slots in GPT attribute bits 50
# (active) and 54 (successful) and gives up on a slot after 7 unconfirmed
# boots. Armada marks the active slot successful; do the same here.
{ pkgs, ... }:

let
  markBootSuccessful = pkgs.writeShellScript "tb321fu-mark-boot-successful" ''
    for p in boot_a boot_b; do
      dev=$(readlink -f /dev/disk/by-partlabel/$p) || continue
      disk=/dev/$(lsblk -no PKNAME "$dev")
      n=$(cat /sys/class/block/''${dev##*/}/partition)
      attr=$(sgdisk -i "$n" "$disk" | sed -n "s/^Attribute flags: //p")
      [ -n "$attr" ] || continue
      if [ $(( (0x$attr >> 50) & 1 )) = 1 ]; then
        [ $(( (0x$attr >> 54) & 1 )) = 1 ] && exit 0
        echo "marking $p successful"
        exec sgdisk -A "$n:set:54" "$disk"
      fi
    done
    echo "no active boot slot found" >&2
    exit 1
  '';
in
{
  systemd.services.tb321fu-mark-boot-successful = {
    description = "Mark the TB321FU A/B boot slot successful (ABL drops it after 7 unconfirmed boots)";
    wantedBy = [ "multi-user.target" ];
    after = [ "local-fs.target" ];
    unitConfig.ConditionFirmware = "device-tree-compatible(lenovo,tb321fu)";
    path = with pkgs; [
      coreutils
      util-linux
      gptfdisk
      gnused
    ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = "${markBootSuccessful}";
    };
  };
}
