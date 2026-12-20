{ ... }:
{
  tb321fu.persistence = {
    enable = true;

    systemDirs = [
      "/etc/NetworkManager/system-connections"
      "/etc/tuned"
      "/usr/lib/droidloom"
      "/usr/share/guestos"
      "/var/lib/AccountsService"
      "/var/lib/bluetooth"
      "/var/lib/denial-fex-guestos"
      "/var/lib/droidloom"
      "/var/lib/flatpak"
      "/var/lib/private/mihomo"
      "/var/lib/mihomo-config"
      "/var/lib/NetworkManager"
      "/var/lib/nixos"
      "/var/lib/systemd/backlight"
      "/var/lib/udisks2"
      "/var/lib/upower"
    ];

    systemFiles = [
      "/etc/machine-id"
      "/etc/sddm.conf.d/zz-tb321fu-autologin.conf"
    ];

    homeDirs = [
      "Desktop"
      "Documents"
      "Downloads"
      "Music"
      "Pictures"
      "Public"
      "Templates"
      "Videos"
      ".config"
      ".local/share"
      ".local/state"
      ".var"
      ".ssh"
      ".gnupg"
      ".steam"
    ];

    homeFiles = [
      ".bash_history"
      ".bashrc"
      ".bash_profile"
      ".profile"
      ".gitconfig"
      ".zsh_history"
    ];
  };
}
