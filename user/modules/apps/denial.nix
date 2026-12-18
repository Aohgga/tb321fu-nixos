# SPDX-License-Identifier: GPL-3.0-or-later
# NixOS integration for Denial, adapted from denialwm/denial's
# nix/module.nix (GPL-3.0-or-later). Unlike upstream, the package is the
# aarch64 Arch package repacked in user/pkgs/denial.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.programs.denial;
in
{
  options.programs.denial = {
    enable = lib.mkEnableOption "Denial, a Flutter-native Wayland compositor";

    package = lib.mkOption {
      type = lib.types.package;
      default = import ../../pkgs/denial { inherit pkgs; };
      defaultText = lib.literalExpression "tb321fu pkgs.denial";
      description = "Denial package to install.";
    };

    polkitAgent.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to run a PolicyKit authentication agent in Denial sessions.";
    };

    polkitAgent.command = lib.mkOption {
      type = lib.types.str;
      default = "${cfg.package}/bin/denial-polkit-agent";
      defaultText = lib.literalExpression ''"''${config.programs.denial.package}/bin/denial-polkit-agent"'';
      description = "Absolute command used for the PolicyKit authentication agent.";
    };

    ddc.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to enable I2C device access for Denial's DDC monitor controls.";
    };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [
      cfg.package
      pkgs.zenity
    ];

    fonts.packages = [ pkgs.source-han-sans ];

    services.displayManager.sessionPackages = [ cfg.package ];
    services.graphical-desktop.enable = true;

    security.polkit.enable = true;
    security.rtkit.enable = true;
    hardware.i2c.enable = lib.mkDefault cfg.ddc.enable;
    programs.dconf.enable = lib.mkDefault true;
    programs.xwayland.enable = lib.mkDefault true;

    systemd.user.services.denial-polkit-agent = {
      enable = cfg.polkitAgent.enable;
      description = "PolicyKit authentication agent for Denial";
      documentation = [ "https://github.com/denialwm/denial" ];
      wantedBy = [ "denial-session.target" ];
      partOf = [ "denial-session.target" ];
      after = [ "graphical-session-pre.target" ];
      serviceConfig = {
        ExecStart = [
          ""
          cfg.polkitAgent.command
        ];
        Restart = "on-failure";
        RestartSec = "250ms";
      };
    };

    services.dbus.packages = [ cfg.package ];
    systemd.packages = [ cfg.package ];

    environment.etc."systemd/system-sleep/denial-suspend-mode".source =
      "${cfg.package}/lib/systemd/system-sleep/denial-suspend-mode";
    environment.etc."xdg/xdg-desktop-portal-wlr/Denial".source =
      "${cfg.package}/etc/xdg/xdg-desktop-portal-wlr/Denial";

    xdg.portal = {
      enable = lib.mkDefault true;
      wlr = {
        enable = true;
        settings.screencast = {
          chooser_type = "dmenu";
          chooser_cmd = "GDK_DEBUG=no-portals ${pkgs.zenity}/bin/zenity --list --title='Share your screen' --text='Choose a source to share' --column='Source' --width=520 --height=320";
        };
      };
      extraPortals = [
        cfg.package
        pkgs.xdg-desktop-portal-gtk
        pkgs.luciole
      ];
      config.denial = {
        default = [ "gtk" ];
        # Denial has an AppChooser (which app opens a link/file) but no
        # FileChooser.  Route file dialogs to Luciole, which ships a
        # FileChooser portal.
        "org.freedesktop.impl.portal.FileChooser" = [ "luciole" ];
        "org.freedesktop.impl.portal.Settings" = [
          "denial"
          "gtk"
        ];
        "org.freedesktop.impl.portal.Access" = [
          "denial"
          "gtk"
        ];
        "org.freedesktop.impl.portal.RemoteDesktop" = "denial";
        "org.freedesktop.impl.portal.Inhibit" = "denial";
        "org.freedesktop.impl.portal.ScreenCast" = "wlr";
        "org.freedesktop.impl.portal.Screenshot" = "wlr";
      };
    };
  };
}
