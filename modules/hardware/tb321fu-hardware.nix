{
  lib,
  pkgs,
  tbKernel,
  ...
}:
let
  tbFirmware = pkgs.callPackage ../../pkgs/firmware { };

  # All files of the Lenovo TB321FU firmware tree (ADSP/CDSP/GPU zap,
  # touch, Wi-Fi/BT, audio and sensor config) plus the Adreno SQE/GMU files
  # from linux-firmware. Built-in DRM_MSM and the ADSP/CDSP remoteproc drivers
  # probe before the root filesystem is available, so these must be in the
  # initrd. makeModulesClosure checks each name and its .xz/.zst variants.
  tbFirmwareDir = ../../resources/firmware/usr/lib/firmware/qcom/sm8650/lenovo/tb321fu;
  tbFirmwareFiles = lib.mapAttrsToList (
    name: type: "qcom/sm8650/lenovo/tb321fu/${name}"
  ) (lib.filterAttrs (_: type: type != "directory") (builtins.readDir tbFirmwareDir));
  earlyFirmware = tbFirmwareFiles ++ [
    "qcom/gen70900_sqe.fw"
    "qcom/gmu_gen70900.bin"
    "qca/hmtnv20_Kirby_row.bin"
    "qca/hmtbtfw20.tlv"
  ];

in
{
  boot.kernelPackages = pkgs.linuxPackagesFor tbKernel;

  hardware.firmware = [ tbFirmware ];
  boot.initrd.extraFirmwarePaths = earlyFirmware;
  # The armada config is a phone/tablet config and intentionally lacks some
  # x86/legacy modules in NixOS' default initrd list (e.g. ata_piix).
  boot.initrd.allowMissingModules = true;

  # The boot chain (GUF296 GRUB/FAT template on super, rootfs on userdata)
  # provides root=PARTLABEL=userdata in the GRUB command line. ext4 is built
  # into the kernel; autoResize grows the filesystem on first boot.
  fileSystems."/" = {
    device = "/dev/disk/by-partlabel/userdata";
    fsType = "ext4";
    options = [
      "rw"
      "noatime"
      "x-gvfs-hide"
    ];
    autoResize = true;
  };

  # Kernel arguments used by both the GRUB entries and NixOS' initrd.
  boot.kernelParams = [
    "console=tty1"
    "console=ttyMSM0,115200n8"
    "panic=10"
    "efi=novamap"
    # Do not disable fbdev/DRM-client here.  Those armada/Steam-oriented
    # arguments leave Plasma Login Manager with no usable display path.
    "log_buf_len=64M"
    "consoleblank=0"
  ];

  # No NixOS bootloader is installed: images/ generates boot.img (boot_a),
  # super.img (FAT with GRUB, kernel, DTBs and initrd) and the ext4 rootfs.
  boot.loader.grub.enable = false;
  boot.loader.systemd-boot.enable = false;
  boot.loader.efi.canTouchEfiVariables = false;
}
