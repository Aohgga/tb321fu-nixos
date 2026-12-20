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
  systemd.services.mihomo.serviceConfig = {
    DynamicUser = lib.mkForce false;
    User = lib.mkForce "root";
    Group = lib.mkForce "root";
    PrivateUsers = lib.mkForce false;
    # NixOS runs mihomo with ProtectSystem=strict.  The persistent data dir
    # is outside StateDirectory, so allow the subscription/geo files there
    # to refresh instead of failing with "read-only file system".
    ReadWritePaths = [ "/var/lib/private/mihomo" ];
  };

  # Nix daemon 使用 libcurl；保持代理，确保本地 rebuild 能访问缓存。
  systemd.services.nix-daemon.environment = {
    HTTP_PROXY = config.networking.proxy.default;
    HTTPS_PROXY = config.networking.proxy.default;
    ALL_PROXY = config.networking.proxy.default;
    NO_PROXY = config.networking.proxy.noProxy;
  };
}
