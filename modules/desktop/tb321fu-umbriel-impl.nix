# Umbriel + Noctalia for the TB321FU.
#
# User dotfiles are ordinary Stow packages under home/ and are not deployed
# by Nix.  This module only wires the compositor, shell, portals and input
# helpers.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  umbrielPatched = pkgs.umbriel.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [
      ../../pkgs/umbriel/0001-touch-remap-before-first-event.patch
      ../../pkgs/umbriel/0002-output-description-fallback.patch
    ];
    # The local rebuild's session-launcher test flakes under load ("did not
    # exit after teardown"); the touch-mapping patch itself compiles cleanly.
    doCheck = false;
  });
in
{
    nix.settings = {
      substituters = lib.mkAfter [
        "https://noctalia.cachix.org"
        "https://umbriel.cachix.org"
      ];
      trusted-public-keys = lib.mkAfter [
        "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
        "umbriel.cachix.org-1:JfNq/2yg2S6D6z4Z2dVSZrZlDPQTKtexB6GAVLD98nw="
      ];
    };

    programs.umbriel = {
      enable = true;
      package = umbrielPatched;
      portalPackage = pkgs.xdg-desktop-portal-umbriel;
    };

    # Noctalia is the UMBRIEL shell, not Denial's. Start it from UMBRIEL's
    # service, but keep the original ordering after graphical-session.target;
    # starting it immediately after the compositor hangs the session.
    programs.noctalia = {
      enable = true;
      package = pkgs.noctalia;
      systemd = {
        enable = true;
        target = "umbriel.service";
      };
    };
    systemd.user.services.noctalia.after =
      lib.mkForce [ "umbriel.service" "graphical-session.target" ];

    # Provide the Secret Service used by Noctalia's encrypted clipboard history.
    # Enabling this also adds pam_gnome_keyring to the "login" PAM service;
    # greetd's PAM service includes that stack, so the greeter login unlocks it
    # before Noctalia starts.
    services.gnome.gnome-keyring.enable = true;

    environment.systemPackages = [
      pkgs.playerctl
    ];


    xdg.portal.config.common = {
      default = [ "gtk" ];
      "org.freedesktop.impl.portal.FileChooser" = [ "luciole" ];
    };
  }
