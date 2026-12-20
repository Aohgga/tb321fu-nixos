# SPDX-License-Identifier: GPL-3.0-or-later
# NixOS integration for Droidloom, adapted from denialwm/droidloom's nixos
# branch (packaging/nixos/module.nix, GPL-3.0-or-later). The package here is
# the aarch64 Arch package set repacked in pkgs/droidloom.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.programs.droidloom;
  userName = config.tb321fu.primaryUser.name;
  userHome = config.users.users.${userName}.home;
  package = import ../../pkgs/droidloom {
    inherit pkgs;
    inherit (cfg) gapps;
  };
  densityScript = pkgs.writeShellScript "tb321fu-droidloom-density" ''
    set -eu
    dpi=195.5
    if systemctl --user is-active --quiet umbriel.service; then
      dpi=150
    fi
    file=${lib.escapeShellArg "${userHome}/.config/droidloom/density-v1.json"}
    dir="$(dirname "$file")"
    mkdir -p "$dir"
    tmp="$file.tmp"
    if [ -f "$file" ] && jq -e 'type == "object"' "$file" >/dev/null 2>&1; then
      jq --argjson dpi "$dpi" '.dpiPerScale = $dpi' "$file" > "$tmp"
    else
      printf '{"dpiPerScale": %s}\n' "$dpi" > "$tmp"
    fi
    mv "$tmp" "$file"
  '';
in
{
  options.programs.droidloom = {
    enable = lib.mkEnableOption "Droidloom, Android applications in native Wayland windows";
    gapps = lib.mkEnableOption "Google apps, chosen before Android first starts";
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [
      package
      pkgs.android-tools
      pkgs.e2fsprogs
      pkgs.iproute2
      pkgs.iptables
      pkgs.nftables
    ];
    systemd.packages = [ package ];
    services.udev.packages = [ package ];
    security.polkit.enable = true;
    # Droidloom's setup helper writes the same rule, but /etc is ephemeral:
    # keep the authorization available before the helper has run.
    security.polkit.extraConfig = ''
      polkit.addRule(function(action, subject) {
        if (action.id === "org.freedesktop.systemd1.manage-units" &&
            subject.user === "${config.tb321fu.primaryUser.name}" &&
            action.lookup("unit") === "droidloomd.service" &&
            (action.lookup("verb") === "start" || action.lookup("verb") === "stop"))
          return polkit.Result.YES;
      });
    '';
    services.pipewire.enable = lib.mkDefault true;

    # Droidloom expects these fixed paths. /usr/lib/droidloom is created by
    # the btrfs wipe script (and the rootfs image builder) so the bind mount
    # has a mountpoint at boot.  Do not add it as a tmpfiles rule: tmpfiles
    # runs after the read-only bind mount and then fails on fchmod.
    systemd.mounts = [
      {
        what = "${package}/lib/droidloom";
        where = "/usr/lib/droidloom";
        type = "none";
        options = "bind,ro";
        wantedBy = [ "local-fs.target" ];
        mountConfig.LazyUnmount = true;
      }
    ];
    systemd.tmpfiles.rules = [
      # Denial's native Settings probes the FHS unit path to decide whether
      # Droidloom is installed.  NixOS's systemd.packages puts the same unit
      # under /etc/systemd/user; expose a symlink at the expected path too.
      "d /usr/lib/systemd/user 0755 root root -"
      "L+ /usr/lib/systemd/user/droidloom.service - - - - ${package}/share/systemd/user/droidloom.service"
      "L+ /usr/share/droidloom - - - - ${package}/share/droidloom"
    ]
    ++ map (name: "L+ /usr/bin/${name} - - - - ${package}/bin/${name}") [
      "droidloom-applications"
      "droidloom-supervisor"
      "droidloom-wayland"
      "droidloomctl"
    ];

    # The user unit is linked by Droidloom's first-run setup
    # (`droidloomctl start`), not started for every user/greeter session.
    systemd.user.services.droidloom = {
      enableDefaultPath = false;
      restartIfChanged = false;
      # UMBRIEL 的 seat/touch 设备比 graphical-session.target 晚一点就绪；
      # 让 Droidloom 等 UMBRIEL 服务启动后再连接，避免拿不到触摸能力。
      after = [ "umbriel.service" "tb321fu-droidloom-density.service" ];
      partOf = [ "graphical-session.target" ];
      # The greeter has its own user manager; this unit is only for nixos.
      unitConfig.ConditionUser = "1000";
    };
    # Droidloom 的密度是按用户共享的；为 Denial 和 UMBRIEL 在各自会话
    # 启动时写入不同值。该用户服务在 Droidloom 之前运行，Denial 下
    # umbriel.service 不活跃，因此不会被 UMBRIEL 的 After 阻塞。
    systemd.user.services.tb321fu-droidloom-density = {
      description = "Set Droidloom density for the current session";
      wantedBy = [ "graphical-session.target" ];
      before = [ "droidloom.service" ];
      after = [ "umbriel.service" ];
      partOf = [ "graphical-session.target" ];
      unitConfig.ConditionUser = userName;
      path = [ pkgs.coreutils pkgs.jq pkgs.systemd ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
      };
      script = "exec ${densityScript}";
    };
    systemd.services.droidloomd = {
      path = [ "/run/current-system/sw" ];
      restartIfChanged = false;
    };

    # Droidloom's first start needs /etc/droidloom and root-owned Android data.
    # Upstream asks the desktop user to run `droidloomctl start`, which uses
    # pkexec for this; create the same setup non-interactively on first boot so
    # a freshly flashed image is already installed.
    systemd.services.droidloom-setup = {
      description = "Droidloom package setup and configuration";
      wantedBy = [ "multi-user.target" ];
      before = [ "display-manager.service" ];
      after = [
        "local-fs.target"
        "usr-lib-droidloom.mount"
        "systemd-udev-settle.service"
      ];
      wants = [
        "usr-lib-droidloom.mount"
        "systemd-udev-settle.service"
      ];
      path = [
        "/run/current-system/sw"
        package
      ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        # The GPU is not always probed when multi-user.target starts.  The
        # helper's --gpu auto otherwise reports "found: none" and leaves no
        # cell.json.  Wait briefly for /dev/dri/renderD128 as well.
        ExecStartPre = pkgs.writeShellScript "droidloom-wait-gpu" ''
          i=0
          while [ "$i" -lt 120 ]; do
            [ -e /dev/dri/renderD128 ] && exit 0
            ${pkgs.coreutils}/bin/sleep 1
            i=$((i + 1))
          done
          exit 0
        '';
      };
      # The NixOS user is dynamically allocated, so config.users.users.aohg.uid
      # is null at evaluation time. Resolve the UID at runtime; otherwise the
      # generated --uid argument is empty and the helper exits with
      # "invalid value '' for '--uid <UID>'".
      script = ''
        uid="$(id -u ${config.tb321fu.primaryUser.name})"
        export PKEXEC_UID="$uid" SUDO_UID="$uid"
        # Run setup on every start: after a root wipe it recreates the
        # configuration, and after a package update it advances package-state
        # so droidloomctl's `prepare` does not invoke pkexec.
        "${package}/lib/droidloom/droidloom-package-helper" setup \
          --uid "$uid" --gpu auto
        ${lib.optionalString cfg.gapps ''
          # /etc is wiped on boot, so setup recreates cell.json without the
          # GApps add-on once Android data exists. Restore gapps_dir when the
          # data records a previous GApps initialization.
          if [ -e "/var/lib/droidloom/users/$uid/data/data/.droidloom-gapps.json" ] \
            && ! ${pkgs.jq}/bin/jq -e '.gapps_dir | length > 0' \
              /etc/droidloom/cell.json >/dev/null 2>&1; then
            if ${pkgs.jq}/bin/jq --arg dir "/usr/lib/droidloom/addons/gapps" \
              '.gapps_dir = $dir' /etc/droidloom/cell.json \
              > /etc/droidloom/cell.json.tmp; then
              ${pkgs.coreutils}/bin/mv /etc/droidloom/cell.json.tmp \
                /etc/droidloom/cell.json
            else
              ${pkgs.coreutils}/bin/rm -f /etc/droidloom/cell.json.tmp
            fi
          fi
        ''}
      '';
    };
  };
}
