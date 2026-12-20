# Long-term storage/boot layout for the tablet:
#   userdata is one Btrfs filesystem with the subvolumes
#   root, nix, persistent, home-root and home-persist.
#
# The image builder (images/btrfs-rootfs.nix) creates those subvolumes.  The
# initial image uses manually-created systemd-boot entries; once booted, the
# normal NixOS systemd-boot module takes over bootloader generation for
# local nixos-rebuild.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  userdata = "/dev/disk/by-partlabel/userdata";
  btrfsOptions = subvol: [
    "subvol=${subvol}"
    "compress=zstd:3"
    "noatime"
  ];
in
{
  # Replace the old ext4 root entry from tb321fu-hardware.nix.
  fileSystems."/" = lib.mkForce {
    device = userdata;
    fsType = "btrfs";
    options = [
      "rw"
      "noatime"
    ];
    autoResize = true;
  };

  fileSystems."/nix" = {
    device = userdata;
    fsType = "btrfs";
    neededForBoot = true;
    options = btrfsOptions "nix";
  };

  fileSystems."/home" = {
    device = userdata;
    fsType = "btrfs";
    neededForBoot = true;
    options = btrfsOptions "home-root";
  };

  fileSystems."/persistent" = {
    device = userdata;
    fsType = "btrfs";
    neededForBoot = true;
    options = btrfsOptions "persistent";
  };

  fileSystems."/persist-home" = {
    device = userdata;
    fsType = "btrfs";
    neededForBoot = true;
    options = btrfsOptions "home-persist";
  };

  # Replace the old noauto /boot entry from the host module.  The super
  # partition is now a 4K-sector FAT32 filesystem, so Linux can mount it.
  fileSystems."/boot" = lib.mkForce {
    device = "/dev/disk/by-partlabel/super";
    fsType = "vfat";
    neededForBoot = true;
    options = [
      "fmask=0077"
      "dmask=0077"
    ];
  };

  # CONFIG_BTRFS_FS is a module in the TB321FU kernel.
  boot.initrd.availableKernelModules = [ "btrfs" ];
  boot.initrd.kernelModules = [ "btrfs" ];
  boot.initrd.systemd.extraBin.btrfs = "${pkgs.btrfs-progs}/bin/btrfs";
  boot.initrd.systemd.extraBin.udevadm = "${config.systemd.package}/bin/udevadm";
  boot.initrd.systemd.extraBin.chattr = "${pkgs.e2fsprogs}/bin/chattr";
  boot.initrd.systemd.storePaths = [ pkgs.btrfs-progs pkgs.e2fsprogs ];

  # root and home-root are ephemeral.  The storage driver above mounts the
  # persistent subvolumes separately, so only these two subvolumes are wiped.
  # The top-level Btrfs mount is used only for this short operation and is
  # unmounted before the initrd mounts /sysroot.
  boot.initrd.systemd.services.tb321fu-btrfs-wipe = {
    description = "Wipe ephemeral Btrfs root and home subvolumes";
    wantedBy = [ "initrd-root-device.target" "initrd-root-fs.target" ];
    requires = [ "dev-disk-by\\x2dpartlabel-userdata.device" ];
    before = [
      "initrd-root-device.target"
      "sysroot.mount"
      "initrd-root-fs.target"
      "initrd-fs.target"
    ];
    after = [ "dev-disk-by\\x2dpartlabel-userdata.device" "systemd-udevd.service" ];
    unitConfig = {
      DefaultDependencies = false;
      ConditionKernelCommandLine = "!tb321fu.no-wipe";
    };
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      Restart = "no";
    };
    script = ''
      set -eu
      /bin/udevadm settle --timeout=15 || true
      /bin/mkdir -p /btrfs_tmp
      /bin/mount -t btrfs -o subvolid=5 ${userdata} /btrfs_tmp
      # NixOS activation sets /var/empty immutable.  The next boot's wipe must
      # clear that flag before rm can remove the old root tree.
      /bin/chattr -R -i /btrfs_tmp/root /btrfs_tmp/home-root 2>/dev/null || true

      for f in /btrfs_tmp/root/* /btrfs_tmp/root/.[!.]* /btrfs_tmp/root/..?*; do
        if [ -e "$f" ] || [ -L "$f" ]; then
          /bin/rm -rf -- "$f"
        fi
      done
      for f in /btrfs_tmp/home-root/* /btrfs_tmp/home-root/.[!.]* /btrfs_tmp/home-root/..?*; do
        if [ -e "$f" ] || [ -L "$f" ]; then
          /bin/rm -rf -- "$f"
        fi
      done

      /bin/mkdir -p \
        /btrfs_tmp/root/bin \
        /btrfs_tmp/root/boot \
        /btrfs_tmp/root/dev \
        /btrfs_tmp/root/etc \
        /btrfs_tmp/root/home \
        /btrfs_tmp/root/lib \
        /btrfs_tmp/root/lib64 \
        /btrfs_tmp/root/nix \
        /btrfs_tmp/root/persist-home \
        /btrfs_tmp/root/persistent \
        /btrfs_tmp/root/proc \
        /btrfs_tmp/root/root \
        /btrfs_tmp/root/run \
        /btrfs_tmp/root/sbin \
        /btrfs_tmp/root/sys \
        /btrfs_tmp/root/tmp \
        /btrfs_tmp/root/usr/bin \
        /btrfs_tmp/root/usr/lib \
        /btrfs_tmp/root/usr/lib/droidloom \
        /btrfs_tmp/root/usr/sbin \
        /btrfs_tmp/root/usr/share \
        /btrfs_tmp/root/var/lib \
        /btrfs_tmp/root/var/lib/nixos \
        /btrfs_tmp/root/var/log \
        /btrfs_tmp/home-root
      /bin/chmod 1777 /btrfs_tmp/root/tmp
      /bin/ln -sfn /persistent/var/log/journal /btrfs_tmp/root/var/log/journal
      /bin/umount /btrfs_tmp || /bin/umount -l /btrfs_tmp
    '';
  };

  hardware.deviceTree = {
    enable = lib.mkForce true;
    name = lib.mkForce "qcom/sm8650-lenovo-tb321fu.dtb";
    overlays = [
      {
        name = "tb321fu-rtc-offset";
        # apply_overlays.py treats filter as a substring, not a glob.
        filter = "sm8650-lenovo-tb321fu.dtb";
        # Compile without the kernel dev tree; the overlay has no includes and
        # must not force a kernel rebuild for the SDAM/RTC nvmem cell.
        dtboFile = pkgs.runCommand "tb321fu-rtc-offset.dtbo" { } ''
          ${pkgs.dtc}/bin/dtc -@ -I dts -O dtb -o $out \
            ${../../pkgs/kernel/dts/tb321fu-rtc-offset-overlay.dts}
        '';
      }
      {
        name = "tb321fu-thermal-listeners";
        filter = "sm8650-lenovo-tb321fu.dtb";
        dtboFile = pkgs.runCommand "tb321fu-thermal-listeners.dtbo" { } ''
          ${pkgs.dtc}/bin/dtc -@ -I dts -O dtb -o $out \
            ${../../pkgs/kernel/dts/tb321fu-thermal-listeners-overlay.dts}
        '';
      }
    ];
  };

  # Stock NixOS systemd-boot generation entries with the BOE DTB, no UKIs.
  # boot_a remains the device's U-Boot image.
  boot.loader.grub.enable = lib.mkForce false;
  boot.loader.systemd-boot.enable = lib.mkForce true;

  # The image closure is copied into /nix/store but the image has no Nix
  # database.  Load the image registration once so nixos-rebuild can recognise
  # the existing kernel/system closure instead of trying to rebuild it.
  systemd.services.tb321fu-nix-store-registration = {
    description = "Register the pre-populated Nix store closure";
    wantedBy = [ "multi-user.target" ];
    before = [ "nix-daemon.service" ];
    after = [ "local-fs.target" "nix.mount" ];
    path = [ config.nix.package ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      set -eu
      current="$(readlink -f /run/current-system || true)"
      if [ -r /nix/nix-path-registration ] \
        && [ -n "$current" ] \
        && ! ${lib.getExe' config.nix.package "nix-store"} --check-validity "$current" >/dev/null 2>&1; then
        ${lib.getExe' config.nix.package "nix-store"} --load-db < /nix/nix-path-registration
      fi
    '';
  };
}
