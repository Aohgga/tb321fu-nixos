{ ... }:
{
  imports = [
    ./boot/boot.nix
    ./core
    ./locale/i18n.nix
    ./network
    ./persistence/aohg.nix
    ./services
    ./xdg-dirs.nix
  ];
}
