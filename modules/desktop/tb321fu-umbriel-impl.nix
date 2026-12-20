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
  # The Noctalia keypad plugin replaces Squeekboard; Fcitx5 remains the input method.
  reloadAfterUnlock = pkgs.writeShellScript "tb321fu-reload-after-unlock" ''
    set -eu
    session="''${XDG_SESSION_ID:-1}"
    loginctl="${pkgs.systemd}/bin/loginctl"
    systemctl="${pkgs.systemd}/bin/systemctl"
    sleep="${pkgs.coreutils}/bin/sleep"
    locked() {
      [ "$("$loginctl" show-session "$session" -p LockedHint --value 2>/dev/null)" = "yes" ]
    }
    seen=0
    i=0
    while [ "$i" -lt 100 ]; do
      if locked; then
        seen=1
        break
      fi
      "$sleep" 0.2
      i=$((i + 1))
    done
    [ "$seen" = 1 ] || exit 0
    i=0
    while [ "$i" -lt 600 ]; do
      if ! locked; then
        "$sleep" 1
        "$systemctl" --user restart noctalia.service
        exit 0
      fi
      "$sleep" 0.2
      i=$((i + 1))
    done
  '';
  keyringPromptSuppress = pkgs.writeShellScript "tb321fu-keyring-prompt-suppress" ''
    set -eu
    i=0
    while [ "$i" -lt 200 ]; do
      "${pkgs.procps}/bin/pkill" -9 -f "/libexec/gcr-prompter" 2>/dev/null || true
      "${pkgs.coreutils}/bin/sleep" 0.1
      i=$((i + 1))
    done
  '';
  autolock = pkgs.writeShellScript "tb321fu-autolock" ''
    set -eu
    i=0
    while [ "$i" -lt 80 ]; do
      if "${pkgs.noctalia}/bin/noctalia" msg session lock 2>/dev/null \
        | "${pkgs.gnugrep}/bin/grep" -qx 'ok'; then
        # Noctalia starts before the lock screen PAM unlock. Its first Secret
        # Service access can therefore raise a premature keyring prompt; dismiss
        # it, and let PAM unlock the login keyring when the user unlocks.
        "${pkgs.procps}/bin/pkill" -9 -f "/libexec/gcr-prompter" 2>/dev/null || true
        exit 0
      fi
      "${pkgs.coreutils}/bin/sleep" 0.25
      i=$((i + 1))
    done
    exit 1
  '';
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
      package = pkgs.umbriel;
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
    # Enabling this also adds pam_gnome_keyring to the "login" PAM service, which
    # noctalia-pam-helper uses to unlock the keyring when the lock screen is unlocked.
    services.gnome.gnome-keyring.enable = true;

    systemd.user.services.tb321fu-reload-after-unlock = {
      description = "Reload Noctalia after the session-start lock screen unlock";
      wantedBy = [ "umbriel.service" ];
      after = [ "noctalia.service" "tb321fu-autolock.service" ];
      partOf = [ "umbriel.service" ];
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${reloadAfterUnlock}";
        TimeoutStartSec = "150s";
      };
    };

    systemd.user.services.tb321fu-keyring-prompt-suppress = {
      description = "Suppress premature keyring prompt during session start";
      wantedBy = [ "umbriel.service" ];
      after = [ "noctalia.service" ];
      partOf = [ "umbriel.service" ];
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${keyringPromptSuppress}";
      };
    };

    systemd.user.services.tb321fu-autolock = {
      description = "Lock the UMBRIEL session after each start";
      wantedBy = [ "umbriel.service" ];
      after = [ "noctalia.service" ];
      partOf = [ "umbriel.service" ];
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${autolock}";
      };
    };



    environment.systemPackages = [
      pkgs.playerctl
    ];


    xdg.portal.config.common = {
      default = [ "gtk" ];
      "org.freedesktop.impl.portal.FileChooser" = [ "luciole" ];
    };
  }
