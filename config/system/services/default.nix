# 服务启动选择；模块提供实现，config 只决定是否开启。
{ lib, pkgs, ... }:
{
  imports = [
    ./flatpak.nix
  ];

  networking.networkmanager.enable = true;
  # NetworkManager-wait-online waits for Wi-Fi association and blocks
  # network-online.target, multi-user.target and the display manager.
  systemd.services.NetworkManager-wait-online.enable = false;
  # NetworkManager 的 shared/hotspot 模式需要 dnsmasq 提供 DHCP/DNS；
  # NixOS 的 NetworkManager 服务默认 PATH 不包含它。
  systemd.services.NetworkManager.path = lib.mkAfter [ pkgs.dnsmasq ];

  services.pipewire = {
    enable = true;
    alsa.enable = true;
    pulse.enable = true;
  };
  services.upower.enable = true;
  # /var/log/journal 是指向 /persistent 的符号链接，journald 到关机最后阶段
  # 仍持有这些文件，导致 /persistent 无法正常卸载。当前启动的日志留在
  # /run/log/journal，旧日志仍保留在 /persistent/var/log/journal。
  services.journald.settings.Journal.Storage = "volatile";
  # systemd's journal-nocow tmpfiles rule sets +C on /var/log/journal; here
  # that path is a symlink to /persistent, so file flags are rejected.  Apply
  # the same flags to the real persistent directories instead.
  environment.etc."tmpfiles.d/journal-nocow.conf".text = ''
    h /persistent/var/log/journal - - - - +C
    h /persistent/var/log/journal/%m - - - - +C
    h /persistent/var/log/journal/remote - - - - +C
  '';
  services.power-profiles-daemon.enable = false;
  zramSwap.enable = true;
  zramSwap.memoryPercent = 100;
  services.tuned = {
    enable = true;
    ppdSupport = true;
    ppdSettings.main.default = "performance";
  };
  services.scx-loader = {
    enable = true;
    config.default_sched = "scx_lavd";
  };
  services.udisks2.enable = true;
  services.openssh = {
    enable = true;
    settings.PasswordAuthentication = true;
  };
  services.gvfs.enable = true;
  services.logind.settings.Login.HandlePowerKey = "ignore";
}
