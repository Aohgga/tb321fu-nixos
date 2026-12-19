{ config, lib, pkgs, ... }:
{
  networking.proxy = {
    default = "http://127.0.0.1:7890";
    noProxy = "127.0.0.1,localhost,::1,192.168.0.0/16";
  };

  # 运行时配置保存在根分区/持久化的私有目录，不进入 Nix store。
  services.mihomo = {
    enable = true;
    configFile = "/var/lib/mihomo-config/config.yaml";
    webui = pkgs.metacubexd;
  };

  # 平板的 /var/lib/private/mihomo 是持久化 bind mount，归 root 所有；
  # 官方服务的 DynamicUser/StateDirectory 无法接管这个持久目录，因此在
  # 平板上固定用 root 运行，保证跨 generation 都可用。
  #
  # U-Boot 启动时 RTC 还是 1970，系统时间要等 NTP 同步；mihomo 在时间
  # 错误的早期启动会失败一次。补上时间同步和挂载依赖，并允许失败后重试。
  systemd.services.mihomo = {
    after = [ "time-sync.target" ];
    wants = [ "time-sync.target" ];
    unitConfig = {
      RequiresMountsFor = [
        "/var/lib/mihomo-config"
        "/var/lib/private/mihomo"
      ];
      # 允许在时间/挂载尚未就绪时持续重试，直到 NTP 同步。
      StartLimitIntervalSec = 0;
    };
  };

  systemd.services.mihomo.serviceConfig = {
    DynamicUser = lib.mkForce false;
    User = lib.mkForce "root";
    Group = lib.mkForce "root";
    PrivateUsers = lib.mkForce false;
    Restart = lib.mkForce "on-failure";
    RestartSec = lib.mkForce 5;
  };

  # Nix daemon 使用 libcurl；保持代理，确保本地 rebuild 能访问缓存。
  systemd.services.nix-daemon.environment = {
    HTTP_PROXY = config.networking.proxy.default;
    HTTPS_PROXY = config.networking.proxy.default;
    ALL_PROXY = config.networking.proxy.default;
    NO_PROXY = config.networking.proxy.noProxy;
  };
}
