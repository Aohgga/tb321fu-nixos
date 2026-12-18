# Umbriel + Noctalia for the TB321FU.
#
# User-visible configuration is kept as ordinary files under ~/.config so it
# can be edited on the tablet.  The first boot copies the defaults into place;
# existing regular files are never overwritten.  Home-manager is not used.
{
  lib,
  pkgs,
  ...
}:
let
  userName = "aohg";
  home = "/home/${userName}";
  group = "users";

  # Pin only the Umbriel/Noctalia resources.  Referring to ../../home/umbriel
  # directly would pull the entire flake source tree (including resources/) into
  # the image's Nix store.
  umbrielSrc = builtins.path {
    path = ../../home/umbriel;
    name = "tb321fu-umbriel";
  };

  nvimSrc = umbrielSrc + "/nvim";
  nvimFiles = map
    (file: {
      path = ".config/nvim/${lib.removePrefix (toString nvimSrc + "/") (toString file)}";
      source = "${file}";
    })
    (lib.filesystem.listFilesRecursive nvimSrc);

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

  squeekboardDesktop = pkgs.writeTextFile {
    name = "on-screen-keyboard";
    destination = "/share/applications/on-screen-keyboard.desktop";
    text = ''
      [Desktop Entry]
      Type=Application
      Name=On-Screen Keyboard
      Name[zh_CN]=屏幕键盘
      Comment=Toggle the Squeekboard on-screen keyboard
      Exec=${squeekboardToggle}/bin/squeekboard-toggle
      Icon=input-keyboard
      Categories=Utility;
    '';
  };

  homeDirs = [
    ".config"
    ".config/umbriel"
    ".config/nvim"
    ".config/noctalia"
    ".config/noctalia/templates"
    ".config/noctalia/templates/papirus-nixos"
    ".config/noctalia/templates/umbriel-gtk"
    ".config/noctalia/templates/umbriel-palette"
    ".config/noctalia/templates/fcitx5-mellow"
    ".config/gtk-3.0"
    ".config/gtk-4.0"
    ".config/kitty"
    ".config/fastfetch"
    ".config/fcitx5"
    ".config/fcitx5/conf"
    ".cache"
    ".cache/noctalia"
    ".cache/noctalia/umbriel-gtk"
    ".local"
    ".local/share"
    ".local/share/color-schemes"
    ".local/share/squeekboard"
    ".local/share/squeekboard/keyboards"
    ".local/share/fcitx5"
    ".local/share/fcitx5/themes"
    ".local/share/fcitx5/themes/noctalia-mellow"
    ".local/state"
    ".local/state/noctalia"
    ".local/state/denial"
  ];

  homeFiles = [
    {
      path = ".config/fastfetch/config.jsonc";
      source = "${umbrielSrc}/fastfetch/config.jsonc";
    }
    {
      path = ".config/kitty/kitty.conf";
      source = "${umbrielSrc}/kitty.conf";
    }
    {
      path = ".local/share/squeekboard/keyboards/us_wide.yaml";
      source = "${umbrielSrc}/squeekboard/us_wide.yaml";
    }
    {
      path = ".local/state/noctalia/settings.toml";
      source = "${umbrielSrc}/noctalia-settings.toml";
    }
    {
      path = ".config/umbriel/config.toml";
      source = "${umbrielSrc}/umbriel-config.toml";
    }
    {
      path = ".config/noctalia/config.toml";
      source = "${umbrielSrc}/noctalia-config.toml";
    }
    {
      path = ".config/noctalia/templates/papirus-nixos/colors";
      source = "${umbrielSrc}/theme/papirus-nixos/colors";
    }
    {
      path = ".config/noctalia/templates/papirus-nixos/apply.sh";
      source = "${umbrielSrc}/theme/papirus-nixos/apply.sh";
    }
    {
      path = ".config/noctalia/templates/umbriel-gtk/firefox-apply.sh";
      source = "${umbrielSrc}/theme/umbriel-gtk/firefox-apply.sh";
    }
    {
      path = ".config/noctalia/templates/umbriel-gtk/firefox-buttons.css";
      source = "${umbrielSrc}/theme/umbriel-gtk/firefox-buttons.css";
    }
    {
      path = ".config/noctalia/templates/umbriel-gtk/firefox-input.sh";
      source = "${umbrielSrc}/theme/umbriel-gtk/firefox-input.sh";
    }
    {
      path = ".config/noctalia/templates/umbriel-gtk/gtk3-apply.sh";
      source = "${umbrielSrc}/theme/umbriel-gtk/gtk3-apply.sh";
    }
    {
      path = ".config/noctalia/templates/umbriel-gtk/gtk3-buttons.css";
      source = "${umbrielSrc}/theme/umbriel-gtk/gtk3-buttons.css";
    }
    {
      path = ".config/noctalia/templates/umbriel-gtk/gtk3-input.sh";
      source = "${umbrielSrc}/theme/umbriel-gtk/gtk3-input.sh";
    }
    {
      path = ".config/noctalia/templates/umbriel-gtk/gtk4-apply.sh";
      source = "${umbrielSrc}/theme/umbriel-gtk/gtk4-apply.sh";
    }
    {
      path = ".config/noctalia/templates/umbriel-gtk/gtk4-buttons.css";
      source = "${umbrielSrc}/theme/umbriel-gtk/gtk4-buttons.css";
    }
    {
      path = ".config/noctalia/templates/umbriel-gtk/gtk4-extras.css";
      source = "${umbrielSrc}/theme/umbriel-gtk/gtk4-extras.css";
    }
    {
      path = ".config/noctalia/templates/umbriel-gtk/gtk4-input.sh";
      source = "${umbrielSrc}/theme/umbriel-gtk/gtk4-input.sh";
    }
    {
      path = ".config/noctalia/templates/umbriel-palette/umbriel.toml";
      source = "${umbrielSrc}/theme/umbriel-palette/umbriel.toml";
    }
    {
      path = ".config/noctalia/templates/fcitx5-mellow/theme.conf";
      source = "${umbrielSrc}/fcitx5-mellow/theme.conf";
    }
    {
      path = ".config/noctalia/templates/fcitx5-mellow/panel.svg";
      source = "${umbrielSrc}/fcitx5-mellow/panel.svg";
    }
    {
      path = ".config/noctalia/templates/fcitx5-mellow/highlight.svg";
      source = "${umbrielSrc}/fcitx5-mellow/highlight.svg";
    }
    {
      path = ".config/noctalia/templates/fcitx5-mellow/apply.sh";
      source = "${umbrielSrc}/fcitx5-mellow/apply.sh";
    }
  ] ++ nvimFiles;

  homeInstall = pkgs.writeShellScript "tb321fu-umbriel-home-files" ''
    set -eu
    ${lib.concatMapStrings (dir: ''
      install -d -m 0755 -o ${userName} -g ${group} ${lib.escapeShellArg "${home}/${dir}"}
      chown ${userName}:${group} ${lib.escapeShellArg "${home}/${dir}"}
    '') homeDirs}
    ${lib.concatMapStrings (file: ''
      target=${lib.escapeShellArg "${home}/${file.path}"}
      source=${lib.escapeShellArg "${file.source}"}
      if [ -L "$target" ] || [ ! -e "$target" ]; then
        rm -f -- "$target"
        install -D -m 0644 -o ${userName} -g ${group} "$source" "$target"
      fi
    '') homeFiles}
    if [ -d ${lib.escapeShellArg "${home}/.config/nvim"} ]; then
      chown -R ${userName}:${group} ${lib.escapeShellArg "${home}/.config/nvim"}
    fi
  '';
in
{
  config = {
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

    programs.noctalia = {
      enable = true;
      package = pkgs.noctalia;
      systemd.enable = true;
    };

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
      squeekboardDesktop
      pkgs.playerctl
    ];

    systemd.services.tb321fu-home-files = {
      description = "Seed Umbriel/Noctalia home configuration";
      wantedBy = [ "multi-user.target" ];
      before = [ "display-manager.service" ];
      after = [ "local-fs.target" ];
      path = [ pkgs.coreutils ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        ExecStart = homeInstall;
      };
    };

    xdg.portal.config.common = {
      default = [ "gtk" ];
      "org.freedesktop.impl.portal.FileChooser" = [ "luciole" ];
    };
  };
}
