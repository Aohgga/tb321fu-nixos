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
  # Squeekboard is started on demand so Fcitx5 stays the session's input
  # method. The installed terminal layout keeps Ctrl/Alt/Shift available.
  squeekboardToggle = pkgs.writeShellScriptBin "squeekboard-toggle" ''
    set -eu
    busctl=${pkgs.systemd}/bin/busctl
    systemctl=${pkgs.systemd}/bin/systemctl
    grep=${pkgs.gnugrep}/bin/grep

    export XDG_RUNTIME_DIR="''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
    if [ -z "''${DBUS_SESSION_BUS_ADDRESS:-}" ]; then
      export DBUS_SESSION_BUS_ADDRESS="unix:path=$XDG_RUNTIME_DIR/bus"
    fi

    if ! "$busctl" --user list --no-legend --no-pager 2>/dev/null \
      | "$grep" -q '^sm\.puri\.OSK0 '; then
      "$systemctl" --user start squeekboard.service
      i=0
      while [ "$i" -lt 50 ]; do
        "$busctl" --user list --no-legend --no-pager 2>/dev/null \
          | "$grep" -q '^sm\.puri\.OSK0 ' && break
        ${pkgs.coreutils}/bin/sleep 0.1
        i=$((i + 1))
      done
    fi

    if "$busctl" --user get-property sm.puri.OSK0 /sm/puri/OSK0 \
      sm.puri.OSK0 Visible 2>/dev/null | "$grep" -q '^b true$'; then
      "$busctl" --user call sm.puri.OSK0 /sm/puri/OSK0 sm.puri.OSK0 \
        SetVisible b false
    else
      "$busctl" --user call sm.puri.OSK0 /sm/puri/OSK0 sm.puri.OSK0 \
        SetVisible b true
    fi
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

    # Started on demand from the Noctalia button; keep Fcitx5 as the input
    # method and avoid starting Squeekboard in a Denial session.
    systemd.user.services.squeekboard = {
      description = "Squeekboard on-screen keyboard";
      partOf = [ "graphical-session.target" ];
      unitConfig.ConditionEnvironment = "XDG_CURRENT_DESKTOP=umbriel";
      serviceConfig = {
        ExecStart = "${pkgs.squeekboard}/bin/squeekboard";
        Restart = "on-failure";
        RestartSec = "1s";
      };
    };

    environment.systemPackages = [
      pkgs.squeekboard
      squeekboardToggle
      pkgs.playerctl
    ];


    xdg.portal.config.common = {
      default = [ "gtk" ];
      "org.freedesktop.impl.portal.FileChooser" = [ "luciole" ];
    };
  }
