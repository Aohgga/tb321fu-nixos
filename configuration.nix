# NixOS configuration entry point.
{
  imports = [
    ./hardware-configuration.nix
    ./modules/system/tb321fu-boot-slot.nix
    ./modules/system/tb321fu-reboot.nix
    ./modules/system/prebuilt-kernel.nix

    ./modules/system/tb321fu-primary-user.nix

    # Feature implementations.  Values/enable switches are declared in config/.
    ./modules/hardware/tb321fu-audio.nix
    ./modules/hardware/tb321fu-sensors.nix
    ./modules/hardware/tb321fu-gpu-devfreq.nix
    ./modules/system/tb321fu-persistence.nix
    ./modules/desktop/tb321fu-umbriel.nix
    ./modules/desktop/tb321fu-session.nix
    ./modules/desktop/tb321fu-mouselook.nix
    ./modules/desktop/tb321fu-noctalia-keypad.nix
    ./modules/apps/tb321fu-antimicrox.nix
    ./modules/apps/denial.nix
    ./modules/apps/droidloom.nix
    ./modules/apps/denial-apps.nix
    ./modules/apps/tb321fu-steam.nix

    ./config
  ];
}
