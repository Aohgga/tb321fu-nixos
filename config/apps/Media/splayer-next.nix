{ pkgs, ... }:
{
  environment.systemPackages = with pkgs; [ splayer-next ];
}
