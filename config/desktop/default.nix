{ pkgs, ... }:
{
  imports = [
    ./display/display-manager.nix
    ./display/umbriel.nix
    ./theme/theme.nix
    ./input/ydotool.nix
    ./input/mouselook.nix
    ./input/input-method.nix
  ];

  environment.sessionVariables = {
    DENIAL_NO_HARDWARE_CURSOR = "1";
  };
}
