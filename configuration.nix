# NixOS configuration entry point. The reusable device modules live in
# base.nix; the host-specific values live in config/.
{
  imports = [
    ./base.nix
    ./config
  ];
}
