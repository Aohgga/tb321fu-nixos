{ pkgs, ... }:
{
  # Create XDG user directories before the graphical session starts.
  systemd.services.tb321fu-xdg-user-dirs = {
    description = "Create XDG user directories";
    wantedBy = [ "multi-user.target" ];
    before = [ "display-manager.service" ];
    serviceConfig.Type = "oneshot";
    serviceConfig.RemainAfterExit = true;
    path = [ pkgs.coreutils ];
    script = ''
      install -d -m 0755 -o aohg -g users /home/aohg/Desktop /home/aohg/Documents \
        /home/aohg/Downloads /home/aohg/Music /home/aohg/Pictures \
        /home/aohg/Public /home/aohg/Templates /home/aohg/Videos /home/aohg/.config
      if [ ! -e /home/aohg/.config/user-dirs.dirs ]; then
        cat > /home/aohg/.config/user-dirs.dirs <<'XDGEOF'
      XDG_DESKTOP_DIR="$HOME/Desktop"
      XDG_DOWNLOAD_DIR="$HOME/Downloads"
      XDG_TEMPLATES_DIR="$HOME/Templates"
      XDG_PUBLICSHARE_DIR="$HOME/Public"
      XDG_DOCUMENTS_DIR="$HOME/Documents"
      XDG_MUSIC_DIR="$HOME/Music"
      XDG_PICTURES_DIR="$HOME/Pictures"
      XDG_VIDEOS_DIR="$HOME/Videos"
      XDGEOF
        chown aohg:users /home/aohg/.config/user-dirs.dirs
        chmod 0644 /home/aohg/.config/user-dirs.dirs
      fi
    '';
  };
}
