{ config, lib, pkgs, ... }:
{
  networking.hostName = "tb321fu";
  system.stateVersion = "26.11";
  nixpkgs.config.allowUnfree = true;

  # Console-only host: no display manager, desktop session, or apps.
  systemd.defaultUnit = "multi-user.target";

  users.users.root.initialPassword = "nixos";

  networking.networkmanager.enable = true;
  systemd.services.NetworkManager-wait-online.enable = false;

  services.openssh = {
    enable = true;
    openFirewall = true;
    settings = {
      PasswordAuthentication = true;
      PermitRootLogin = "yes";
    };
  };
}
