# FlClash 0.9.6 with TUN through its installed Helper service.
#
# The Helper runs the Core as root and owns /run/flclash/helper.sock.  A
# systemd unit at the app's expected path makes FlClash treat the Helper as
# already installed, so the TUN switch needs no pkexec/sudo prompt.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  flclash = pkgs.callPackage ../../../pkgs/flclash { };
in
{
  environment.systemPackages = [ flclash ];

  # TUN needs /dev/net/tun; the Helper itself runs as root.
  boot.kernelModules = [ "tun" ];

  systemd.services.flclash-helper = {
    description = "FlClash Helper starts the FlClash Core with TUN privileges";
    wantedBy = [ "multi-user.target" ];
    after = [ "nftables.service" ];
    unitConfig = {
      StartLimitIntervalSec = 60;
      StartLimitBurst = 5;
    };
    serviceConfig = {
      Type = "simple";
      ExecStart = "${flclash}/opt/FlClash/FlClashHelperService";
      Group = "users";
      Environment = [
        "FLCLASH_HELPER_OWNER_UID=1000"
        "FLCLASH_HELPER_OWNER_GID=100"
      ];
      RuntimeDirectory = "flclash";
      RuntimeDirectoryMode = "0755";
      Restart = "on-failure";
      RestartSec = 5;
    };
  };
}
