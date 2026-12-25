# TB321FU 传感器与触觉用户态。包从 GUF296 源码构建，内核驱动和固件由
# modules/hardware/tb321fu-hardware.nix 及 armada 内核提供。
{
  config,
  lib,
  pkgs,
  ...
}:
let
  sensors = import ./tb321fu-sensors-package { inherit pkgs; };
  haptics = pkgs.callPackage ./tb321fu-haptics-package { };
in
{
  environment.systemPackages = [
    sensors.libssc
    sensors.hexagonrpc
    sensors.iioSensorProxy
    haptics
  ];

  hardware.firmware = [ haptics ];

  # libssc/hexagonrpc 由 iio-sensor-proxy 使用；sensor-data 和 haptics 提供
  # 自己的 udev 规则，D-Bus 服务来自 iio-sensor-proxy。
  services.dbus.packages = [ sensors.iioSensorProxy ];
  services.udev.packages = [
    sensors.sensorData
    sensors.iioSensorProxy
    haptics
  ];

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
      ExecStart = "${sensors.snsInit}/bin/qcom-sns-init";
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
      ExecStart = "${sensors.iioSensorProxy}/libexec/iio-sensor-proxy";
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
