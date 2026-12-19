# mouselook：按住方向键时通过官方 ydotool 的 socket 注入相对鼠标移动。
{ config, lib, pkgs, ... }:
let
  mouselook = pkgs.callPackage ./mouselook { };
in
{
  environment.systemPackages = [ mouselook ];

  systemd.user.services.mouselook = {
    description = "mouselook relative mouse daemon";
    wantedBy = [ "default.target" ];
    unitConfig.ConditionUser = config.tb321fu.primaryUser.name;
    after = [ "graphical-session-pre.target" ];
    environment.YDOTOOL_SOCKET = "/run/ydotoold/socket";
    serviceConfig = {
      Type = "simple";
      ExecStart = "${pkgs.writeShellScript "mouselook-start" ''
        _i=0
        while [ "$_i" -lt 100 ] && [ ! -S /run/ydotoold/socket ]; do
          ${pkgs.coreutils}/bin/sleep 0.1
          _i=$((_i + 1))
        done
        # Let ydotoold finish listen() after the socket file appears.
        ${pkgs.coreutils}/bin/sleep 0.2
        exec ${mouselook}/bin/mouselook daemon
      ''}";
      Restart = "always";
      RestartSec = 1;
    };
  };
}
