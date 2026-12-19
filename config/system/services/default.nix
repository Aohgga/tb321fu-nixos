# 服务启动选择；模块提供实现，config 只决定是否开启。
{ ... }:
{
  imports = [
    ./flatpak.nix
  ];

  networking.networkmanager.enable = true;
  # NetworkManager-wait-online waits for Wi-Fi association and blocks
  # network-online.target, multi-user.target and the display manager.
  systemd.services.NetworkManager-wait-online.enable = false;

  services.pipewire = {
    enable = true;
    alsa.enable = true;
    pulse.enable = true;
  };
  services.upower.enable = true;
  services.power-profiles-daemon.enable = false;
  zramSwap.enable = true;
  zramSwap.memoryPercent = 100;
  services.tuned = {
    enable = true;
    ppdSupport = true;
    ppdSettings.main.default = "performance";
  };
  services.udisks2.enable = true;
  services.openssh = {
    enable = true;
    settings.PasswordAuthentication = true;
  };
  services.gvfs.enable = true;
  services.logind.settings.Login.HandlePowerKey = "ignore";
}
