# Hardware/platform modules for the TB321FU.  The filesystem and initial RAM
# disk setup remain module-driven because the device uses the super/userdata
# Android-partition layout; boot_a itself is flashed by images/.
{
  imports = [
    ./modules/hardware/tb321fu-hardware.nix
    ./modules/system/tb321fu-btrfs.nix
  ];
}
