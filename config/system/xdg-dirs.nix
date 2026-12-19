{ pkgs, ... }:
{
  # 使用 NixOS 官方 XDG 基础目录模块；用户目录由官方 xdg-user-dirs 包维护，
  # 不再自建 systemd 服务。
  xdg.directories.enable = true;

  environment.etc."xdg/autostart/xdg-user-dirs.desktop".source =
    "${pkgs.xdg-user-dirs}/etc/xdg/autostart/xdg-user-dirs.desktop";
}
