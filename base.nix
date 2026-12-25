# TB321FU 的最小设备层：只包含没有就无法使用平板的专属模块。
# 主机配置、用户、桌面和应用由宿主提供。
{ ... }:
{
  imports = [
    ./hardware-configuration.nix
    ./modules/system/tb321fu-boot-slot.nix
    ./modules/system/prebuilt-kernel.nix
    ./modules/system/tb321fu-reboot.nix
    ./modules/hardware/tb321fu-audio.nix
    ./modules/hardware/tb321fu-camera.nix
    ./modules/hardware/tb321fu-sensors.nix
    ./modules/hardware/tb321fu-gpu-devfreq.nix
  ];
}
