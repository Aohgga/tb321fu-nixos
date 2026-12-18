# Mihomo replaces FlClash.  The decrypted proxy configuration is kept in the
# rootfs image (root-only) rather than in the Nix store; the geodata files are
# also seeded there so mihomo can start without downloading them first.
{
  config,
  lib,
  pkgs,
  ...
}:
{
  environment.systemPackages = [ pkgs.mihomo pkgs.metacubexd ];

  networking.proxy = {
    default = "http://127.0.0.1:7890";
    noProxy = "127.0.0.1,localhost,::1,192.168.0.0/16";
  };

  # Serve the MetaCubeXD dashboard from mihomo's external-ui directory.
  # The runtime config sets external-ui to /var/lib/mihomo/ui; the symlink
  # keeps it pointed at the packaged frontend.
  systemd.tmpfiles.rules = [
    "L+ /var/lib/mihomo/ui - - - - ${pkgs.metacubexd}"
  ];

  systemd.services.mihomo = {
    description = "Mihomo proxy daemon";
    documentation = [ "https://wiki.metacubex.one/" ];
    wantedBy = [ "multi-user.target" ];
    wants = [ "network-online.target" ];
    after = [
      "network-online.target"
      "NetworkManager.service"
    ];

    serviceConfig = {
      Type = "simple";
      ExecStart = "${pkgs.mihomo}/bin/mihomo -d /var/lib/mihomo -f /var/lib/mihomo-config/config.yaml";
      Restart = "on-failure";
      RestartSec = 2;
      LimitNOFILE = 65536;
    };
  };

  # Nix's daemon uses libcurl; keep the proxy in both spellings so local
  # nixos-rebuild can reach cache.nixos.org reliably.
  systemd.services.nix-daemon.environment = {
    HTTP_PROXY = "http://127.0.0.1:7890";
    HTTPS_PROXY = "http://127.0.0.1:7890";
    ALL_PROXY = "http://127.0.0.1:7890";
    NO_PROXY = "127.0.0.1,localhost,::1,192.168.0.0/16";
  };
}
