{
  config,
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

  # The armada tree overlays TB321FU's ALSA UCM setup on the upstream
  # alsa-ucm-conf. Rebuilding alsa-lib/alsa-ucm-conf through an overlay would
  # change the hash of every audio package; instead combine the trees in a
  # standalone directory and point ALSA_UCM_CONFIG_DIR at it.
  ucm = pkgs.runCommand "tb321fu-alsa-ucm" { } ''
    mkdir -p $out
    cp -a ${pkgs.alsa-ucm-conf}/share/alsa/ucm2/. $out/
    chmod -R u+w $out
    cp -a ${../../resources/hardware/ucm}/. $out/
  '';

  wireplumberConfig = pkgs.writeTextDir
    "share/wireplumber/wireplumber.conf.d/51-lenovo-tb321fu-alsa.conf"
    (builtins.readFile ../../resources/hardware/wireplumber/51-lenovo-tb321fu-alsa.conf);
in
{
  boot.kernelPackages = pkgs.linuxPackagesFor tbKernel;

  hardware.firmware = [ tbFirmware ];
  boot.initrd.extraFirmwarePaths = earlyFirmware;
  # The armada config is a phone/tablet config and intentionally lacks some
  # x86/legacy modules in NixOS' default initrd list (e.g. ata_piix).
  boot.initrd.allowMissingModules = true;

  # Audio: TB321FU UCM and the PipeWire/WirePlumber buffer tuning from the
  # armada hardware bring-up.
  environment.sessionVariables.ALSA_CONFIG_UCM2 = "${ucm}";
  systemd.user.services.wireplumber.environment.ALSA_CONFIG_UCM2 = "${ucm}";
  services.pipewire.wireplumber.configPackages = [ wireplumberConfig ];

  # Touchscreen orientation and the DMA-heap uaccess rule used by the
  # camera stack. Rules that depend on Armada-only services (sensors, USB host,
  # charging, Legion G9) are intentionally not installed yet.
  services.udev.extraRules = lib.concatStringsSep "\n" [
    (builtins.readFile ../../resources/hardware/udev/90-lenovo-tb321fu-touch.rules)
    (builtins.readFile ../../resources/hardware/udev/70-dma-heap-uaccess.rules)
    ''
      ACTION=="add", SUBSYSTEM=="backlight", KERNEL=="ktz8866-backlight", RUN+="${pkgs.coreutils}/bin/chown root:video /sys/class/backlight/%k/brightness"
      ACTION=="add", SUBSYSTEM=="backlight", KERNEL=="ktz8866-backlight", RUN+="${pkgs.coreutils}/bin/chmod 0664 /sys/class/backlight/%k/brightness"
    ''
  ];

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
