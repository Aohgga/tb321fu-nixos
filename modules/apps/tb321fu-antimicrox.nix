# AntiMicroX：手柄映射工具及其电源菜单开关；由 config/apps/System 开启。
{ config, lib, pkgs, ... }:
let
  cfg = config.tb321fu.apps.antimicrox;
in
{
  options.tb321fu.apps.antimicrox.enable = lib.mkEnableOption "AntiMicroX 手柄映射和开关命令";

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [
      pkgs.antimicrox
      (pkgs.writeShellScriptBin "tb321fu-antimicrox-toggle" ''
        set -u
        anti=/run/current-system/sw/bin/antimicrox
        pattern='(^|/)\.?antimicrox(-wrapped)?( |$)'
        if ${pkgs.procps}/bin/pgrep -f "$pattern" >/dev/null 2>&1; then
          ${pkgs.procps}/bin/pkill -f "$pattern" >/dev/null 2>&1 || true
          ${pkgs.libnotify}/bin/notify-send -a AntiMicroX -i input-gaming "AntiMicroX 已关闭" >/dev/null 2>&1 || true
        else
          if [ ! -x "$anti" ]; then
            ${pkgs.libnotify}/bin/notify-send -a AntiMicroX -i input-gaming "AntiMicroX 未安装" >/dev/null 2>&1 || true
            exit 1
          fi
          ${pkgs.util-linux}/bin/setsid "$anti" --tray --eventgen uinput >/dev/null 2>&1 < /dev/null &
          ${pkgs.libnotify}/bin/notify-send -a AntiMicroX -i input-gaming "AntiMicroX 已开启" >/dev/null 2>&1 || true
        fi
      '')
    ];
  };
}
