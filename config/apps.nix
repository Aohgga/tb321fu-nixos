{ pkgs, ... }:
{
  environment.systemPackages = with pkgs; [
    # Development
    neovim
    vim
    git
    ripgrep
    fd
    gcc
    gnumake
    tree-sitter
    wev

    # Graphics / media
    swayimg
    mpv
    splayer-next

    # Network / system
    curl
    btop
    fastfetch
    gsettings-desktop-schemas
    kitty
    luciole
    pciutils
    usbutils
    xdg-user-dirs
    yazi
    fish
  ];

  programs.fish.enable = true;

  # Denial 应用；Camera 所需的 braun 和 Sensors 所需的 steinerd
  # 作为必要依赖由模块内部提供。
  programs.denial.enable = true;
  programs.droidloom.enable = true;
  programs.droidloom.gapps = true;
  tb321fu.apps.denialApps.enable = true;
  tb321fu.apps.antimicrox.enable = true;
  tb321fu.apps.steam.enable = true;
}
