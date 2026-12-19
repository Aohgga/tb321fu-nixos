{ ... }:
{
  system.stateVersion = "26.11";
  networking.hostName = "tb321fu";
  nixpkgs.config.allowUnfree = true;

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];
  nix.settings.use-xdg-base-directories = true;
}
