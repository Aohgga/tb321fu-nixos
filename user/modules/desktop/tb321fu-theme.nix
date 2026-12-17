# Theme integration copied from the Mech NixOS configuration.
#
# GTK uses stock adw-gtk3 with the Papirus icon theme.  Qt applications use
# qtengine + darkly and read Noctalia's KColorScheme output.  The custom GTK,
# UMBRIEL, Fcitx5 and Zen templates are configured by tb321fu-umbriel.nix.
# The Qt/GTK environment variables go through pam_env as well as the NixOS
# session environment because greetd starts Denial directly and does not read
# /etc/profile.
{
  config,
  lib,
  pkgs,
  ...
}:

let
  # Give Qt's xcb cursor loader a default theme even though it ignores
  # XCURSOR_THEME.  This mirrors Mech's home xdg.data.files entries.
  defaultCursor = pkgs.runCommand "tb321fu-default-cursor" { } ''
    mkdir -p $out/share/icons/default
    cat > $out/share/icons/default/index.theme <<'EOF'
    [Icon Theme]
    Inherits=Bibata-Modern-Ice
    EOF
    ln -s ${pkgs.bibata-cursors}/share/icons/Bibata-Modern-Ice \
      $out/share/icons/Bibata-Modern-Ice
  '';
in
{
  environment.systemPackages = with pkgs; [
    adw-gtk3
    kdePackages.breeze-icons
    darkly
    kdePackages.kde-gtk-config
    kdePackages.kconfig
    kdePackages.kwidgetsaddons
    papirus-icon-theme
    qtengine
    xrdb
    defaultCursor
  ];

  environment.etc = {
    "xdg/gtk-3.0/settings.ini".text = ''
      [Settings]
      gtk-theme-name=adw-gtk3
      gtk-icon-theme-name=Papirus
      gtk-cursor-theme-name=Bibata-Modern-Ice
      gtk-cursor-theme-size=20
      gtk-font-name=苹方-简 10
    '';

    "xdg/gtk-4.0/settings.ini".text = ''
      [Settings]
      gtk-theme-name=adw-gtk3
      gtk-icon-theme-name=Papirus
      gtk-cursor-theme-name=Bibata-Modern-Ice
      gtk-cursor-theme-size=20
      gtk-font-name=苹方-简 10
    '';

    # qtengine reads the KColorScheme template output written by Noctalia.
    "xdg/qtengine/config.json".text = ''
      {
        "misc": {
          "cursorFlashTime": 1000,
          "dialogButtonBoxLayout": 2,
          "dialogTheme": "xdgdesktopportal",
          "keyboardScheme": 3,
          "menusHaveIcons": true,
          "mouseDoubleClickInterval": 400,
          "shortcutsForContextMenus": true,
          "singleClickActivate": false,
          "toolButtonStyle": 3,
          "uiEffects": 1,
          "wheelScrollLines": 3
        },
        "theme": {
          "colorScheme": "/home/aohg/.local/share/color-schemes/noctalia.colors",
          "font": {
            "family": "苹方-简",
            "size": 10,
            "weight": -1
          },
          "fontFixed": {
            "family": "Maple Mono NL NF CN",
            "size": 10,
            "weight": -1
          },
          "iconTheme": "breeze-dark",
          "quickStyle": "org.kde.desktop",
          "style": "darkly"
        }
      }
    '';

    "xdg/darklyrc".text = ''
      [Common]
      ButtonHeight=1
      CornerRadius=13

      [Style]
      NoOutline=true
      OpaqueInactiveWindows=true
      RoundedRubberBandFrame=false
    '';
  };

  # Mech's GTK window-control layout.
  programs.dconf.profiles.user.databases = [
    {
      settings = {
        "org/gnome/desktop/wm/preferences" = {
          button-layout = ":appmenu,minimize,maximize,close";
        };
        # GTK_USE_PORTAL=1 makes the settings portal read these dconf keys
        # instead of only /etc/xdg/gtk-3.0/settings.ini.  Without them, apps
        # such as Luciole fall back to Adwaita and do not show Papirus.
        "org/gnome/desktop/interface" = {
          gtk-theme = "adw-gtk3";
          icon-theme = "Papirus";
          cursor-theme = "Bibata-Modern-Ice";
          cursor-size = lib.gvariant.mkInt32 20;
          font-name = "苹方-简 10";
          color-scheme = "prefer-dark";
        };
      };
    }
  ];

  # NixOS 26.11 has no security.pam.environment option.  environment.sessionVariables
  # reaches the greetd session on this image (the existing
  # DENIAL_NO_HARDWARE_CURSOR value proves it), so keep all desktop variables there.
  environment.sessionVariables = {
    GTK3_MODULES = "${pkgs.kdePackages.kde-gtk-config}/lib/gtk-3.0/modules/libcolorreload-gtk-module.so";
    GTK_USE_PORTAL = "1";
    GTK_CSD = "0";
    QT_QPA_PLATFORMTHEME = "qtengine";
  };
}
