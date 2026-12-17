# Sensors and haptics userspace from GUF296's verified TB321FU packages,
# repackaged for NixOS. Both features depend only on the kernel drivers and
# firmware already present in modules/tb321fu-hardware.nix.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  sensors = import ../../../pkgs/tb321fu-sensors { inherit pkgs; };
  haptics = import ../../../pkgs/tb321fu-haptics { inherit pkgs; };
in
{
  environment.systemPackages = [
    sensors
    haptics
  ];

  # The sensor package registers its D-Bus policy/system service and udev
  # rule from share/{dbus-1,lib/udev}. The haptics package provides input
  # force-feedback device rules.
  services.dbus.packages = [ sensors ];
  services.udev.packages = [
    sensors
    haptics
  ];
  services.udev.extraRules = builtins.readFile ../../../resources/hardware/udev/80-tb321fu-sensors.rules;

  systemd.services.qcom-sns-init = {
    description = "Initialize the TB321FU Qualcomm SNS sensor registry";
    wantedBy = [ "multi-user.target" ];
    after = [
      "local-fs.target"
      "systemd-udevd.service"
      "dbus.service"
    ];
    before = [ "iio-sensor-proxy.service" ];
    path = with pkgs; [
      coreutils
      findutils
      util-linux
    ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = "${sensors}/libexec/qcom-sns/qcom-sns-init";
    };
  };

  systemd.services.iio-sensor-proxy = {
    description = "IIO Sensor Proxy service (TB321FU Qualcomm SNS backend)";
    after = [
      "qcom-sns-init.service"
      "dbus.service"
    ];
    requires = [ "qcom-sns-init.service" ];
    serviceConfig = {
      Type = "dbus";
      BusName = "net.hadess.SensorProxy";
      ExecStart = "${sensors}/libexec/iio-sensor-proxy";
      RestrictAddressFamilies = [
        "AF_UNIX"
        "AF_LOCAL"
        "AF_NETLINK"
        "AF_QIPCRTR"
      ];
    };
  };

  systemd.services.tb321fu-haptics = {
    description = "Bind the Lenovo TB321FU AW86937 haptics driver";
    wantedBy = [ "multi-user.target" ];
    after = [
      "local-fs.target"
      "systemd-udevd.service"
    ];
    path = with pkgs; [
      kmod
      coreutils
      gawk
      gnugrep
    ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = "${haptics}/libexec/tb321fu-haptics/bind-aw86937";
    };
  };
}
