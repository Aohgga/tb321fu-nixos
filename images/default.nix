{
  buildPkgs,
  lib,
  nixpkgsSrc,
  nixpkgsUnstableSrc,
  kernelSrc,
  kernel,
  initrd,
  toplevel,
  kernelParams,
  systemdPackage,
  repoSource,
}:
let
  pkgs = buildPkgs;

  # The initrd is NixOS 26.11's systemd initrd.  root=fstab comes from
  # boot.kernelParams; the root, nix, home and persistence mounts are described
  # by the NixOS fileSystems configuration.
  kernelArgs =
    "init=${toplevel}/init "
    + lib.concatStringsSep " " kernelParams;

  cmdlineBase = "${kernelArgs} loglevel=4";

  # Diagnostic raw-kernel command line: keep the root/init arguments but
  # suppress Plymouth and show kernel/systemd progress on the console.
  debugKernelParams = lib.filter
    (p: p != "quiet" && p != "splash" && !(lib.hasPrefix "loglevel=" p))
    kernelParams;
  debugKernelArgs =
    "init=${toplevel}/init "
    + lib.concatStringsSep " " debugKernelParams;
  debugCmdline =
    "${debugKernelArgs} loglevel=7 ignore_loglevel "
    + "systemd.show_status=1 rd.systemd.show_status=1 plymouth.enable=0";

  dtbBoe = "${kernel}/dtbs/qcom/sm8650-lenovo-tb321fu.dtb";
  dtbCsot = "${kernel}/dtbs/qcom/sm8650-lenovo-tb321fu-csot.dtb";

  # boot_a UEFI loader from GUF296, fetched at build time instead of being
  # stored in this repository. The release asset is pinned by hash.
  boot7z = pkgs.fetchurl {
    url = "https://raw.githubusercontent.com/GUF296/ubuntu-y700-build-ci/4f87bbc51c6e8ab4434d421bd16fac3f7a8cb1d3/source/boot-image/boot.img.7z";
    sha256 = "a9c2e176b34d3205f8f71b5819c58d215dcb993395191d8d44f37d922f592b02";
  };
  bootImage = pkgs.runCommand "tb321fu-boot.img" {
    nativeBuildInputs = [ pkgs._7zz ];
  } ''
    mkdir -p unpack
    7zz x -y -o"unpack" ${boot7z} >/dev/null
    install -Dm644 unpack/boot.img $out
  '';

  specialOptions = flag: "${cmdlineBase} tb321fu.reboot=${flag}";

  loaderConf = ''
    default nixos-boe-raw.conf
    timeout 5
    console-mode keep
    editor no
    auto-entries no
  '';

  entryBoeRaw = ''
    title NixOS TB321FU (BOE, raw)
    sort-key nixos-tb321fu-boe-raw
    linux /Image
    initrd /initramfs.img
    devicetree /dtb/sm8650-lenovo-tb321fu.dtb
    options ${cmdlineBase}
  '';

  entryCsotRaw = ''
    title NixOS TB321FU (CSOT, raw)
    sort-key nixos-tb321fu-csot-raw
    linux /Image
    initrd /initramfs.img
    devicetree /dtb/sm8650-lenovo-tb321fu-csot.dtb
    options ${cmdlineBase}
  '';

  entryBoeRawDebug = ''
    title NixOS TB321FU (BOE, raw debug)
    sort-key nixos-tb321fu-boe-raw-debug
    linux /Image
    initrd /initramfs.img
    devicetree /dtb/sm8650-lenovo-tb321fu.dtb
    options ${debugCmdline}
  '';

  entryCsotRawDebug = ''
    title NixOS TB321FU (CSOT, raw debug)
    sort-key nixos-tb321fu-csot-raw-debug
    linux /Image
    initrd /initramfs.img
    devicetree /dtb/sm8650-lenovo-tb321fu-csot.dtb
    options ${debugCmdline}
  '';

  entryFastboot = ''
    title Reboot to fastboot
    sort-key tb321fu-reboot-fastboot
    linux /Image
    initrd /initramfs.img
    devicetree /dtb/sm8650-lenovo-tb321fu.dtb
    options ${specialOptions "fastboot"}
  '';

  entryBoeNoGreeter = ''
    title NixOS TB321FU (BOE, multi-user, no greeter)
    sort-key nixos-tb321fu-boe-nogreeter
    linux /Image
    initrd /initramfs.img
    devicetree /dtb/sm8650-lenovo-tb321fu.dtb
    options ${cmdlineBase} systemd.unit=multi-user.target systemd.mask=greetd.service
  '';

  entryBoeRecovery = ''
    title NixOS TB321FU (BOE, recovery, no wipe/persistence/greeter)
    sort-key nixos-tb321fu-boe-recovery
    linux /Image
    initrd /initramfs.img
    devicetree /dtb/sm8650-lenovo-tb321fu.dtb
    options ${cmdlineBase} tb321fu.no-wipe tb321fu.no-persistence systemd.unit=multi-user.target systemd.mask=greetd.service
  '';

  # Root filesystem: a Btrfs image with the subvolumes used by the tablet's
  # impermanence layout.  The closure is stored on the persistent nix
  # subvolume; NixOS' autoResize grows the filesystem to the userdata
  # partition on first boot.
  rootfs = pkgs.callPackage ./btrfs-rootfs.nix {
    inherit pkgs lib toplevel;
    # Include the flake inputs and kernel source in the image so a local
    # nixos-rebuild can evaluate the configuration without downloading them
    # again.
    storePaths = [ toplevel nixpkgsSrc nixpkgsUnstableSrc kernelSrc ];
    volumeLabel = "NIXOS_TB321FU";
    populateCommands = ''
      mkdir -p src/root/usr/lib/droidloom src/root/usr/share/guestos/fex-mesa \
        src/root/usr/bin src/root/usr/share src/root/var/lib/denial-fex-guestos \
        src/root/var/lib/private/mihomo src/root/var/lib/mihomo-config src/root/var/log \
        src/root/var/lib/nixos
      ln -sfn /persistent/var/log/journal src/root/var/log/journal
      install -D -m 0644 ${../resources/mihomo/GEOIP.metadb} \
        src/root/var/lib/private/mihomo/GEOIP.metadb
      install -D -m 0644 ${../resources/mihomo/GEOSITE.dat} \
        src/root/var/lib/private/mihomo/GEOSITE.dat

      # Persistent copies of state that must survive the root/home wipes.
      mkdir -p src/persistent/usr/lib/droidloom \
        src/persistent/usr/share/guestos/fex-mesa \
        src/persistent/var/lib/denial-fex-guestos \
        src/persistent/var/lib/private/mihomo src/persistent/var/lib/mihomo-config \
        src/persistent/var/lib/droidloom src/persistent/var/log/journal
      install -D -m 0644 ${../resources/mihomo/GEOIP.metadb} \
        src/persistent/var/lib/private/mihomo/GEOIP.metadb
      install -D -m 0644 ${../resources/mihomo/GEOSITE.dat} \
        src/persistent/var/lib/private/mihomo/GEOSITE.dat
      cp -a ${repoSource} src/persistent/nixos-config
    '';
  };

  # systemd-boot lives on super.  boot_a is still the GUF296 UEFI loader; it
  # loads /EFI/BOOT/BOOTAA64.EFI, which is now systemd-boot.  Entries use raw
  # kernel/initrd/DTB files (no UKIs); the special entry uses the same
  # kernel/initrd so the boot menu can request a reboot into fastboot/EDL.
  super = pkgs.runCommand "tb321fu-super-2" {
    nativeBuildInputs = with pkgs; [
      dosfstools
      mtools
      coreutils
      findutils
    ];
  } ''
    mkdir -p root/EFI/BOOT root/EFI/systemd root/loader/entries root/dtb
    cp ${systemdPackage}/lib/systemd/boot/efi/systemd-bootaa64.efi root/EFI/BOOT/BOOTAA64.EFI
    cp ${systemdPackage}/lib/systemd/boot/efi/systemd-bootaa64.efi root/EFI/systemd/systemd-bootaa64.efi
    cp ${kernel}/Image root/Image
    cp ${initrd} root/initramfs.img
    cp ${dtbBoe} root/dtb/sm8650-lenovo-tb321fu.dtb
    cp ${dtbCsot} root/dtb/sm8650-lenovo-tb321fu-csot.dtb

    cat > root/loader/loader.conf <<'EOF'
    ${loaderConf}
    EOF
    cat > root/loader/entries/fastboot.conf <<'EOF'
    ${entryFastboot}
    EOF
    cat > root/loader/entries/nixos-boe-raw.conf <<'EOF'
    ${entryBoeRaw}
    EOF
    cat > root/loader/entries/nixos-csot-raw.conf <<'EOF'
    ${entryCsotRaw}
    EOF
    cat > root/loader/entries/nixos-boe-raw-debug.conf <<'EOF'
    ${entryBoeRawDebug}
    EOF
    cat > root/loader/entries/nixos-csot-raw-debug.conf <<'EOF'
    ${entryCsotRawDebug}
    EOF
    cat > root/loader/entries/nixos-boe-raw-nogreeter.conf <<'EOF'
    ${entryBoeNoGreeter}
    EOF
    cat > root/loader/entries/nixos-boe-raw-recovery.conf <<'EOF'
    ${entryBoeRecovery}
    EOF

    truncate -s 2G $out
    # The UFS block device reports 4K logical sectors, so a 512-byte-sector
    # FAT cannot be mounted by Linux.  systemd-boot and boot_a read 4K-sector FAT.
    mkfs.fat -F 32 -S 4096 -s 1 -n Y700BOOT $out
    mmd -i $out ::/EFI ::/EFI/BOOT ::/EFI/systemd ::/loader ::/loader/entries ::/dtb
    mcopy -i $out root/EFI/BOOT/BOOTAA64.EFI ::/EFI/BOOT/BOOTAA64.EFI
    mcopy -i $out root/EFI/systemd/systemd-bootaa64.efi ::/EFI/systemd/systemd-bootaa64.efi
    mcopy -i $out root/Image ::/Image
    mcopy -i $out root/initramfs.img ::/initramfs.img
    mcopy -i $out root/dtb/sm8650-lenovo-tb321fu.dtb ::/dtb/sm8650-lenovo-tb321fu.dtb
    mcopy -i $out root/dtb/sm8650-lenovo-tb321fu-csot.dtb ::/dtb/sm8650-lenovo-tb321fu-csot.dtb
    mcopy -i $out root/loader/loader.conf ::/loader/loader.conf
    mcopy -i $out root/loader/entries/fastboot.conf ::/loader/entries/fastboot.conf
    mcopy -i $out root/loader/entries/nixos-boe-raw.conf ::/loader/entries/nixos-boe-raw.conf
    mcopy -i $out root/loader/entries/nixos-csot-raw.conf ::/loader/entries/nixos-csot-raw.conf
    mcopy -i $out root/loader/entries/nixos-boe-raw-debug.conf ::/loader/entries/nixos-boe-raw-debug.conf
    mcopy -i $out root/loader/entries/nixos-csot-raw-debug.conf ::/loader/entries/nixos-csot-raw-debug.conf
    mcopy -i $out root/loader/entries/nixos-boe-raw-nogreeter.conf ::/loader/entries/nixos-boe-raw-nogreeter.conf
    mcopy -i $out root/loader/entries/nixos-boe-raw-recovery.conf ::/loader/entries/nixos-boe-raw-recovery.conf
    fsck.fat -n $out
  '';

  # boot_a UEFI loader (DuoWoA) from GUF296.  It still shows the stock
  # Lenovo/Android imagefv logo before systemd-boot; the previous locally
  # modified NixOS-logo image is no longer stored in the repository.
  boot = bootImage;
in
{
  inherit rootfs super boot;
}
