{ pkgs, ... }:
{
  environment.systemPackages = with pkgs; [ luciole ];
}
