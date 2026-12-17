{ ... }:
{
  imports = [
    ../modules/hardware/tb321fu-hardware.nix
    ../modules/system/tb321fu-btrfs.nix
    ../modules/system/tb321fu-boot-slot.nix
    ../modules/system/tb321fu-reboot.nix
    ./prebuilt-kernel.nix
  ];

  system.stateVersion = "26.11";
  networking.hostName = "tb321fu";
  nixpkgs.config.allowUnfree = true;
  hardware.enableRedistributableFirmware = true;
  hardware.graphics.enable = true;
}
