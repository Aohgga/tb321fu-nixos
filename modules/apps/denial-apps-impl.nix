# Denial 的四个手机风格应用。它们的 Camera、Sensors 等应用需要 Phonewave
# 的 braun/steinerd 服务；braun 和 steinerd 作为必要依赖直接放进这里，不再
# 单独暴露成独立配置。
{ pkgs, ... }:

let
  braun = pkgs.callPackage ./denial-apps-package/braun { };
  steinerdBridge = import ./denial-apps-package/steinerd-bridge { inherit pkgs; };
in
{
  environment.systemPackages = [
    (import ./denial-apps-package { inherit pkgs; })
    braun
  ];

  # braun：Denial Camera 使用的 Phonewave 相机服务。
  users.groups.braun = { };
  users.users.braun = {
    isSystemUser = true;
    group = "braun";
    extraGroups = [
      "video"
      "render"
    ];
    description = "Phonewave camera service";
  };

  # steinerd：把本机的 iio-sensor-proxy 桥接到 Phonewave 的 steinerd API。
  services.dbus.packages = [
    braun
    steinerdBridge
  ];

  # braun 从 /usr/share/braun 读取传感器的硬编码配置。
  systemd.tmpfiles.rules = [
    "L+ /usr/share/braun - - - - ${braun}/share/braun"
  ];

  systemd.services.braun = {
    description = "Phonewave camera service";
    wantedBy = [ "multi-user.target" ];
    after = [
      "dbus.service"
      "systemd-tmpfiles-setup.service"
    ];
    serviceConfig = {
      Type = "dbus";
      BusName = "org.braun";
      ExecStart = "${braun}/bin/braun";
      User = "braun";
      Group = "braun";
      SupplementaryGroups = [
        "video"
        "render"
      ];
      CacheDirectory = "braun";
      Environment = [
        "XDG_CACHE_HOME=/var/cache/braun"
        "VK_ICD_FILENAMES=${pkgs.mesa}/share/vulkan/icd.d/freedreno_icd.aarch64.json"
      ];
      Restart = "on-failure";
      RestartSec = 2;
      TimeoutStopSec = 5;
      NoNewPrivileges = true;
      ProtectSystem = "strict";
      ProtectHome = true;
      ProtectControlGroups = true;
      ProtectKernelLogs = true;
      RestrictAddressFamilies = [ "AF_UNIX" ];
      RestrictSUIDSGID = true;
      LockPersonality = true;
      UMask = "0077";
    };
  };

  # steinerd 桥接服务
  systemd.services.tb321fu-steinerd = {
    description = "Bridge iio-sensor-proxy to the Phonewave steinerd sensor API";
    wantedBy = [ "multi-user.target" ];
    wants = [ "iio-sensor-proxy.service" ];
    after = [ "dbus.service" "iio-sensor-proxy.service" ];
    serviceConfig = {
      Type = "simple";
      ExecStart = "${steinerdBridge}/bin/tb321fu-steinerd-bridge";
      Restart = "always";
      RestartSec = 2;
    };
  };
}
