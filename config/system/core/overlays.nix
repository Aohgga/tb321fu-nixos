{ unstablePkgs, ... }:
{
  nixpkgs.overlays = [
    (final: prev: {
      zen-browser = final.callPackage ../../../pkgs/zen/package.nix { };
    })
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
        splayer-next
        ;
    })
  ];
}
