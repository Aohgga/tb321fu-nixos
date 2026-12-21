# TB321FU 的设备/功能模块集合。主机配置值在 config/；本文件供
# nixosModules.tb321fu 复用，不设置 hostname、用户或桌面配置。
{ ... }:
{
  imports = [
    ./hardware-configuration.nix
    ./modules/system/tb321fu-boot-slot.nix
    ./modules/system/tb321fu-reboot.nix
    ./modules/system/prebuilt-kernel.nix

    ./modules/system/tb321fu-primary-user.nix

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
  ];
}
