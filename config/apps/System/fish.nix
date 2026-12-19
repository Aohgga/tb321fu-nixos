{ pkgs, ... }:
{
  programs.fish.enable = true;
  environment.systemPackages = [ pkgs.fish ];
}
