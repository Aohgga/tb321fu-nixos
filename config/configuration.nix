# 主机功能模块和配置值入口。设备层由输入的 tb321fu flake 提供。
{ tb321fuSrc, ... }:
{
  imports = [
    (tb321fuSrc + "/modules/system/tb321fu-primary-user.nix")
    (tb321fuSrc + "/modules/desktop/tb321fu-umbriel.nix")
    (tb321fuSrc + "/modules/desktop/tb321fu-session.nix")
    (tb321fuSrc + "/modules/desktop/tb321fu-mouselook.nix")
    (tb321fuSrc + "/modules/desktop/tb321fu-noctalia-keypad.nix")
    (tb321fuSrc + "/modules/desktop/tb321fu-fcitx5-gtk3-cache.nix")
    (tb321fuSrc + "/modules/apps/tb321fu-antimicrox.nix")
    (tb321fuSrc + "/modules/apps/denial.nix")
    (tb321fuSrc + "/modules/apps/droidloom.nix")
    (tb321fuSrc + "/modules/apps/denial-apps.nix")
    (tb321fuSrc + "/modules/apps/tb321fu-steam.nix")
    ./system.nix
    ./desktop.nix
    ./apps.nix
  ];
}
