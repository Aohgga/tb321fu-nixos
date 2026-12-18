{ pkgs, ... }:
{
  imports = [
    ../../modules/desktop/tb321fu-umbriel.nix
    ../../modules/desktop/tb321fu-session.nix
    ../../modules/desktop/tb321fu-theme.nix
    ../../modules/desktop/tb321fu-input.nix
    ./input.nix
    ./xdg.nix
  ];

  qt.enable = true;
  programs.xwayland.package = pkgs.xwayland;
  environment.sessionVariables = {
    DENIAL_NO_HARDWARE_CURSOR = "1";
  };
}
