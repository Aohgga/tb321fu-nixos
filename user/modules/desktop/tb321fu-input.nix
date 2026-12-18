# ydotool + mouselook, adapted from the Legion host configuration.
#
# ydotool's daemon needs /dev/uinput; the udev rule grants the active seat's
# user access through the input group.  mouselook is a small user daemon that
# talks to ydotool's socket for smooth relative mouse motion.
{
  config,
  lib,
  pkgs,
  ...
}:

let
  mouselook = pkgs.callPackage ../../pkgs/mouselook { };
in
{
  hardware.uinput.enable = true;

  services.udev.extraRules = lib.mkAfter ''
    KERNEL=="uinput", GROUP="input", MODE="0660", TAG+="uaccess"
  '';

  environment.systemPackages = [
    pkgs.ydotool
    pkgs.antimicrox
    mouselook
  ];

  environment.sessionVariables.YDOTOOL_SOCKET = "/run/ydotoold/socket";

  systemd.services.ydotoold = {
    description = "ydotool virtual input daemon";
    wantedBy = [ "multi-user.target" ];
    wants = [ "systemd-udev-settle.service" ];
    after = [
      "local-fs.target"
      "systemd-udev-settle.service"
    ];
    serviceConfig = {
      Type = "simple";
      User = "aohg";
      Group = "input";
      SupplementaryGroups = [ "input" ];
      ExecStart = "${pkgs.ydotool}/bin/ydotoold --socket-path=/run/ydotoold/socket --socket-perm=0600";
      RuntimeDirectory = "ydotoold";
      RuntimeDirectoryMode = "0755";
      Restart = "always";
      RestartSec = 1;
    };
  };

  systemd.user.services.mouselook = {
    description = "mouselook relative mouse daemon";
    wantedBy = [ "default.target" ];
    unitConfig.ConditionUser = "1000";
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
