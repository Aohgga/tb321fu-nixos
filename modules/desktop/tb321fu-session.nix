{ config, lib, pkgs, ... }:
let
  cfg = config.tb321fu.desktop.session;
in
{
  options.tb321fu.desktop.session = {
    enable = lib.mkEnableOption "SDDM 自动登录和 Denial/UMBRIEL 会话切换";

    defaultSession = lib.mkOption {
      type = lib.types.str;
      default = "denial";
      description = "默认桌面会话。";
    };
    autoLogin = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "是否自动登录主用户。";
    };
  };

  config = lib.mkIf cfg.enable (import ./tb321fu-session-impl.nix {
    inherit config lib pkgs;
  });
}
