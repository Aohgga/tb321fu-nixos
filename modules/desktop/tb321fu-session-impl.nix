# SDDM autologin and UMBRIEL/Denial session switching, following Armada's
# session-select design: persist the chosen session in an SDDM drop-in and
# restart the display manager.
{ config, pkgs, ... }:
let
  cfg = config.tb321fu.desktop.session;
  userName = config.tb321fu.primaryUser.name;

  sessionSwitch = pkgs.writeShellScript "tb321fu-session-switch" ''
    set -eu
    case "''${1:-}" in
      denial|umbriel) ;;
      *)
        echo "usage: $0 denial|umbriel" >&2
        exit 2
        ;;
    esac
    session="$1"
    ${pkgs.coreutils}/bin/mkdir -p /etc/sddm.conf.d
    printf '[Autologin]\nSession=%s.desktop\n' "$session" \
      > /etc/sddm.conf.d/zz-tb321fu-autologin.conf
    ${pkgs.systemd}/bin/systemctl reset-failed display-manager.service 2>/dev/null || true
    ${pkgs.systemd}/bin/systemctl --no-block restart display-manager.service
  '';

  iconUmbriel = pkgs.writeTextDir "share/icons/hicolor/scalable/apps/tb321fu-switch-umbriel.svg" ''
    <svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64">
      <rect x="8" y="10" width="48" height="34" rx="4" fill="#1f2937" stroke="#60a5fa" stroke-width="4"/>
      <path d="M20 22v10a6 6 0 0 0 12 0V22" fill="none" stroke="#e5f2ff" stroke-width="4" stroke-linecap="round"/>
      <path d="M24 54h16M32 44v10" fill="none" stroke="#60a5fa" stroke-width="4" stroke-linecap="round"/>
    </svg>
  '';

  iconDenial = pkgs.writeTextDir "share/icons/hicolor/scalable/apps/tb321fu-switch-denial.svg" ''
    <svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64">
      <rect x="18" y="6" width="28" height="52" rx="6" fill="#1f1633" stroke="#c4b5fd" stroke-width="4"/>
      <path d="M27 18v28h6a14 14 0 0 0 0-28z" fill="none" stroke="#f5f3ff" stroke-width="4" stroke-linejoin="round"/>
    </svg>
  '';

  switchToUmbriel = pkgs.writeTextDir "share/applications/tb321fu-switch-umbriel.desktop" ''
    [Desktop Entry]
    Type=Application
    Name=Switch to Umbriel
    Name[zh_CN]=切换到 UMBRIEL
    Comment=Switch to the Umbriel desktop
    Comment[zh_CN]=切换到 UMBRIEL 桌面
    Exec=${pkgs.systemd}/bin/systemctl --no-block start tb321fu-session-switch@umbriel.service
    Icon=tb321fu-switch-umbriel
    Terminal=false
    Categories=System;
    OnlyShowIn=Denial;denial;
    StartupNotify=false
  '';

  switchToDenial = pkgs.writeTextDir "share/applications/tb321fu-switch-denial.desktop" ''
    [Desktop Entry]
    Type=Application
    Name=Switch to Denial
    Name[zh_CN]=切换到 Denial
    Comment=Switch to the Denial desktop
    Comment[zh_CN]=切换到 Denial 桌面
    Exec=${pkgs.systemd}/bin/systemctl --no-block start tb321fu-session-switch@denial.service
    Icon=tb321fu-switch-denial
    Terminal=false
    Categories=System;
    OnlyShowIn=umbriel;Umbriel;
    StartupNotify=false
  '';
in
{
  services.displayManager = {
    defaultSession = cfg.defaultSession;
    autoLogin = {
      enable = cfg.autoLogin;
      user = userName;
    };
    sddm = {
      enable = true;
      autoLogin.relogin = true;
      wayland = {
        enable = true;
        compositor = "weston";
      };
      extraPackages = [ pkgs.weston ];
    };
  };

  services.accounts-daemon.enable = true;
  security.polkit.enablePkexecWrapper = true;

  systemd.services."tb321fu-session-switch@" = {
    description = "Switch TB321FU graphical session";
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${sessionSwitch} %i";
    };
  };

  security.polkit.extraConfig = ''
    polkit.addRule(function(action, subject) {
      if (action.id === "org.freedesktop.systemd1.manage-units" &&
          subject.user === "${userName}" &&
          action.lookup("verb") === "start" &&
          (action.lookup("unit") === "tb321fu-session-switch@denial.service" ||
           action.lookup("unit") === "tb321fu-session-switch@umbriel.service"))
        return polkit.Result.YES;
    });
  '';

  environment.systemPackages = [
    iconUmbriel
    iconDenial
    switchToUmbriel
    switchToDenial
  ];
}
