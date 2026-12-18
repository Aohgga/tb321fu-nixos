# Denial's Camera app uses Phonewave's braun service over the system D-Bus.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  braun = pkgs.callPackage ../../pkgs/braun { };
in
{
  environment.systemPackages = [ braun ];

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

  services.dbus.packages = [ braun ];

  # The service reads its hard-coded sensor profiles from /usr/share/braun.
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
}
