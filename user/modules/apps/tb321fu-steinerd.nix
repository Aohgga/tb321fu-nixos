# Denial v0.7.3 reads phone sensors from Phonewave's steinerd D-Bus API.
# The tablet's custom sensor backend only exposes iio-sensor-proxy, so mirror
# its readings to org.steinerd.  This restores Denial's auto-rotation,
# automatic brightness and call-proximity support.
{ pkgs, ... }:

let
  bridge = import ../../../pkgs/steinerd-bridge { inherit pkgs; };
in
{
  # The NixOS D-Bus module owns /etc/dbus-1 as one generated tree;
  # adding a file under it via environment.etc is rejected at build time.
  # Register the policy through services.dbus.packages instead.
  services.dbus.packages = [ bridge ];

  systemd.services.tb321fu-steinerd = {
    description = "Bridge iio-sensor-proxy to the Phonewave steinerd sensor API";
    wantedBy = [ "multi-user.target" ];
    wants = [ "iio-sensor-proxy.service" ];
    after = [ "dbus.service" "iio-sensor-proxy.service" ];
    serviceConfig = {
      Type = "simple";
      ExecStart = "${bridge}/bin/tb321fu-steinerd-bridge";
      Restart = "always";
      RestartSec = 2;
    };
  };
}
