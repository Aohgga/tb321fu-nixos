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

  # wvkbd is the on-screen keyboard.  Noctalia only uses the virtual-keyboard
  # protocol for paste shortcuts; it does not ship a full on-screen keyboard.
  wvkbdToggle = pkgs.writeShellScriptBin "wvkbd-toggle" ''
    if ${pkgs.procps}/bin/pgrep -x wvkbd-mobintl >/dev/null 2>&1; then
      ${pkgs.procps}/bin/pkill -34 -x wvkbd-mobintl
    else
      ${pkgs.util-linux}/bin/setsid ${pkgs.wvkbd}/bin/wvkbd-mobintl >/dev/null 2>&1 &
    fi
  '';

  wvkbdDesktop = pkgs.writeTextFile {
    name = "on-screen-keyboard";
    destination = "/share/applications/on-screen-keyboard.desktop";
    text = ''
      [Desktop Entry]
      Type=Application
      Name=On-Screen Keyboard
      Name[zh_CN]=屏幕键盘
      Comment=Toggle the wvkbd on-screen keyboard
      Exec=${wvkbdToggle}/bin/wvkbd-toggle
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
    ".config/fcitx5"
    ".config/fcitx5/conf"
    ".cache"
    ".cache/noctalia"
    ".cache/noctalia/umbriel-gtk"
    ".local"
    ".local/share"
    ".local/share/color-schemes"
    ".local/share/fcitx5"
    ".local/share/fcitx5/themes"
    ".local/share/fcitx5/themes/noctalia-mellow"
    ".local/state"
    ".local/state/noctalia"
    ".local/state/denial"
  ];

  homeFiles = [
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

    # No initial_session: boot stops at Noctalia Greeter and the session is
    # chosen manually.  UMBRIEL and Denial are both available.
    services.displayManager.noctalia-greeter = {
      enable = true;
      package = pkgs.noctalia-greeter;
      # Keep the greeter pinned to the internal panel.  The greeter only maps
      # the cursor to an output when a preferred output is configured; that
      # mapping is what makes wlroots apply DSI-1's 270-degree transform to
      # absolute touch events.  Without it the UI is rotated but touch stays
      # at 0 degrees (and taps land on the wrong session/controls).
      passwordlessSyncUsers = [ userName ];
      settings = {
        session.default = "umbriel";
        user.default = userName;
        output = {
          name = "DSI-1";
          use_synced_settings = false;
          transforms = "DSI-1:270";
          scales = "DSI-1:2";
        };
      };
    };

    # While the Greeter is being brought up on the new boot layout, do not
    # restart it in a tight loop: a failing Greeter on tty1 makes the other
    # VTs unusable for debugging.  Re-enable automatic restart after the
    # Greeter has been verified.
    services.greetd.restart = lib.mkForce false;
    systemd.services.greetd = {
      unitConfig.StartLimitIntervalSec = 0;
      serviceConfig.RestartSec = 1;
    };

    environment.systemPackages = [
      pkgs.wvkbd
      wvkbdToggle
      wvkbdDesktop
      pkgs.playerctl
    ];

    systemd.services.tb321fu-home-files = {
      description = "Seed Umbriel/Noctalia home configuration";
      wantedBy = [ "multi-user.target" ];
      before = [ "greetd.service" ];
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
