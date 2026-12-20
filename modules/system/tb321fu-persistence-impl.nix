# Persistence bind mounts for the Mech-style impermanence layout from aohg-nixos.
#
# / and /home are wiped in the initrd.  The image builder stores the selected
# persistent state on /persistent and /persist-home; this service binds those
# directories and files back before user services and login start.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  userName = config.tb321fu.primaryUser.name;
  user = config.users.users.${userName};
  group = user.group;
  home = user.home;
  persistHome = "/persist-home/home/${userName}";

  cfg = config.tb321fu.persistence;
  systemDirs = cfg.systemDirs;
  systemFiles = cfg.systemFiles;
  homeDirs = cfg.homeDirs;
  homeFiles = cfg.homeFiles;

  shellList = items: lib.concatMapStringsSep "\n" (item: "  ${lib.escapeShellArg item}") items;

  persistenceScript = pkgs.writeShellScript "tb321fu-persistence" ''
    set -eu
    export PATH=${lib.makeBinPath [ pkgs.coreutils pkgs.util-linux ]}
    home=${lib.escapeShellArg home}
    homePersist=${lib.escapeShellArg persistHome}
    # users.users.aohg.uid may be dynamically allocated at activation time
    # (it is null in the Nix configuration), so resolve the numeric IDs at
    # runtime instead of baking them into the image.
    homeOwner="$(id -u ${userName}):$(id -g ${userName})"

    systemDirs=(
    ${shellList systemDirs}
    )
    systemFiles=(
    ${shellList systemFiles}
    )
    homeDirs=(
    ${shellList homeDirs}
    )
    homeFiles=(
    ${shellList homeFiles}
    )

    mkdir -p "$home" "$homePersist" /persistent
    chown "$homeOwner" "$home" "$homePersist" 2>/dev/null || true
    chmod 0755 "$home" "$homePersist" 2>/dev/null || true

    mountpoint_present() {
      findmnt -n -M "$1" >/dev/null 2>&1
    }

    bind_dir() {
      src=$1
      dst=$2
      dirOwner=$3
      dirMode=$4
      migrate=''${5:-0}
      allowTrash=''${6:-0}

      if [ ! -d "$src" ]; then
        if [ "$migrate" = 1 ] && [ -d "$dst" ]; then
          mkdir -p "$(dirname "$src")"
          cp -a "$dst" "$src"
        else
          mkdir -p "$src"
        fi
        chown "$dirOwner" "$src" 2>/dev/null || true
        chmod "$dirMode" "$src" 2>/dev/null || true
      fi

      mkdir -p "$dst"
      if ! mountpoint_present "$dst"; then
        if [ "$allowTrash" = 1 ]; then
          mount --bind -o x-gvfs-trash "$src" "$dst"
        else
          mount --bind "$src" "$dst"
        fi
      fi
    }

    bind_file() {
      src=$1
      dst=$2
      fileOwner=$3
      fileMode=$4

      if [ ! -e "$src" ]; then
        mkdir -p "$(dirname "$src")"
        if [ -e "$dst" ]; then
          cp -a "$dst" "$src"
        else
          touch "$src"
          chmod "$fileMode" "$src"
        fi
        chown "$fileOwner" "$src" 2>/dev/null || true
      fi

      mkdir -p "$(dirname "$dst")"
      if [ ! -e "$dst" ]; then
        touch "$dst"
        chmod "$fileMode" "$dst"
      fi
      if ! mountpoint_present "$dst"; then
        mount --bind "$src" "$dst"
      fi
    }

    for p in "''${systemDirs[@]}"; do
      dirOwner="0:0"
      mode=0755
      case "$p" in
        /etc/NetworkManager/system-connections) mode=0700 ;;
        /var/lib/noctalia-greeter)
          dirOwner="$(id -u greeter):$(id -g greeter)"
          mode=0750
          ;;
      esac
      bind_dir "/persistent$p" "$p" "$dirOwner" "$mode" 1
    done

    for p in "''${homeDirs[@]}"; do
      mode=0755
      case "$p" in
        .ssh|.gnupg) mode=0700 ;;
      esac
      # x-gvfs-trash lets the file manager move files in persistent home
      # directories to Trash, matching the aohg-nixos impermanence setup.
      bind_dir "$homePersist/$p" "$home/$p" "$homeOwner" "$mode" 1 1
    done

    for p in "''${homeFiles[@]}"; do
      mode=0644
      case "$p" in
        .bash_history|.zsh_history) mode=0600 ;;
      esac
      bind_file "$homePersist/$p" "$home/$p" "$homeOwner" "$mode"
    done

    # Migrated directories are copied recursively, so the top-level chown in
    # bind_dir is not sufficient for their contents.
    chown -R "$homeOwner" "$homePersist"
    chown "$homeOwner" "$home"

    for p in "''${systemFiles[@]}"; do
      fileOwner="0:0"
      fileMode=0600
      bind_file "/persistent$p" "$p" "$fileOwner" "$fileMode"
    done

    # The directory bind above covers the greeter.toml link that
    # systemd-tmpfiles-setup created before this service. Recreate it inside the
    # mounted persistent directory from the current system generation.
    ${pkgs.systemd}/bin/systemd-tmpfiles --create /etc/tmpfiles.d/10-noctalia-greeter.conf

    if [ -d /persistent/nixos-config ]; then
      chown -R "$homeOwner" /persistent/nixos-config
      chmod -R u+rwX /persistent/nixos-config
      bind_dir /persistent/nixos-config /etc/nixos "$homeOwner" 0755 0
    fi

  '';

  # The mounts above are created with mount --bind, so systemd does not know
  # that they must be released before /persistent is unmounted.  Stop time
  # cleanup is required for a clean shutdown; use a lazy unmount as fallback
  # for files still held by an exiting service.
  unpersistTargets =
    [
      "/etc/nixos"
      "/usr/share/guestos/fex-mesa"
      "/persistent/usr/share/guestos/fex-mesa"
    ]
    ++ systemFiles
    ++ map (p: "${home}/${p}") homeFiles
    ++ map (p: "${home}/${p}") homeDirs
    # One-generation compatibility with the previous single-file bind layout.
    ++ [ "/var/lib/noctalia-greeter/sync.toml" ]
    ++ systemDirs;

  unpersistScript = pkgs.writeShellScript "tb321fu-unpersist" ''
    set +e
    export PATH=${lib.makeBinPath [ pkgs.coreutils pkgs.util-linux ]}

    for dst in ${lib.concatMapStringsSep " " (p: lib.escapeShellArg p) unpersistTargets}; do
      [ -e "$dst" ] || continue
      umount "$dst" 2>/dev/null || umount -l "$dst" 2>/dev/null || true
    done
  '';
in
{
  # Keep SSH host keys across reboots; they live on the persistent subvolume.
  services.openssh.hostKeys = [
    {
      type = "rsa";
      bits = 4096;
      path = "/persistent/etc/ssh/ssh_host_rsa_key";
    }
    {
      type = "ed25519";
      path = "/persistent/etc/ssh/ssh_host_ed25519_key";
    }
    {
      type = "mldsa44-ed25519";
      path = "/persistent/etc/ssh/ssh_host_mldsa44_ed25519_key";
    }
  ];

  systemd.services.tb321fu-persistence = {
    description = "Bind persistent state into the ephemeral root/home";
    wantedBy = [ "sysinit.target" ];
    before = [ "sysinit.target" ];
    after = [ "local-fs.target" "systemd-tmpfiles-setup.service" ];
    unitConfig = {
      DefaultDependencies = false;
      ConditionKernelCommandLine = "!tb321fu.no-persistence";
    };
    path = [
      pkgs.coreutils
      pkgs.util-linux
    ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = "exec ${persistenceScript}";
  };

  # Run cleanup only during shutdown.  An ExecStop on the persistence service
  # would also unmount the bind mounts during a nixos-rebuild restart, racing
  # services that need /var/lib and /etc.
  systemd.services.tb321fu-unpersist = {
    description = "Release ephemeral-root bind mounts before shutdown";
    wantedBy = [ "shutdown.target" ];
    before = [ "shutdown.target" "umount.target" ];
    # systemd-backlight 在停止时保存当前亮度；先让它停止，再解绑
    # /var/lib/systemd/backlight。
    after = [ "systemd-backlight@backlight:ktz8866-backlight.service" ];
    unitConfig = {
      DefaultDependencies = false;
      ConditionKernelCommandLine = "!tb321fu.no-persistence";
    };
    path = [
      pkgs.coreutils
      pkgs.util-linux
    ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = unpersistScript;
    };
  };

  # 这个面板没有 EDID 时 systemd-backlight 会被 udev 在 /persistent bind
  # 之前加载，读不到 /var/lib/systemd/backlight 的状态。只加 drop-in 调整
  # 启动顺序，不替换 systemd-backlight 模板，也不写恢复脚本。
  systemd.services."systemd-backlight@backlight:ktz8866-backlight" = {
    overrideStrategy = "asDropin";
    unitConfig.After = [ "tb321fu-persistence.service" ];
  };
}
