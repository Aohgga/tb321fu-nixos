{ unstablePkgs, ... }:
{
  # Personal desktop/application packages.  They live in the user layer, not
  # in the shared base system.
  nixpkgs.overlays = [
    (final: prev: {
      inherit (unstablePkgs)
        luciole
        umbriel
        noctalia
        noctalia-greeter
        xdg-desktop-portal-umbriel
        gamescope
        yazi
        fastfetch
        btop
        swayimg
        mpv
        kitty
        ;
    })
  ];
}
