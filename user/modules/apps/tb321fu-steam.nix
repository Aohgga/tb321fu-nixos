# Valve's ARM64 Steam client plus the x86 guest root its FEX tool expects.
#
# Steam itself is an FHS environment; denial-fex-guestos provides the EroFS
# root at /usr/share/guestos/fex-mesa that Steam's FEX compatibility tool
# mounts.  The image is the FEX project's official ArchLinux x86 root and is
# fetched after boot, never packaged in the Nix store.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  imageName = "ArchLinux-2026-08-11.ero";
  imageUrl = "https://rootfs.fex-emu.gg/ArchLinux/2026-08-11/ArchLinux.ero";
  imageSize = 2184523776;
  imageSha256 = "b035dcfe31a3d8e7ee497f2809caa11bf3a85bc68d707c7621d7433839d19ff2";
  imageDir = "/var/lib/denial-fex-guestos";
  imagePath = "${imageDir}/${imageName}";
  guestRoot = "/usr/share/guestos/fex-mesa";

  steam = pkgs.callPackage ../../../pkgs/denial-steam { };

  # The gamescope session from nixpkgs normally launches nixpkgs' x86 Steam.
  # TB321FU uses the ARM64 Steam build with FEX instead, so keep the gamescope
  # session contract but point it at the custom Steam wrapper and its FEX
  # guest root.  The arguments match programs.steam.gamescopeSession defaults.
  steamGamescope = pkgs.writeShellScriptBin "steam-gamescope" ''
    exec ${pkgs.gamescope}/bin/gamescope --steam -- \
      ${steam}/bin/steam -tenfoot -pipewire-dmabuf
  '';

  steamSession = (pkgs.writeTextDir "share/wayland-sessions/steam.desktop" ''
    [Desktop Entry]
    Name=Steam
    Comment=Steam Big Picture on gamescope
    Exec=${steamGamescope}/bin/steam-gamescope
    Icon=steam
    Type=Application
  '').overrideAttrs
    (_: {
      passthru.providedSessions = [ "steam" ];
    });
in
{
  environment.systemPackages = [ steam ];

  programs.gamescope.enable = true;
  hardware.steam-hardware.enable = true;
  services.displayManager.sessionPackages = [ steamSession ];

  # The guest root is an EroFS image; the kernel has erofs/LZ4.  binfmt_misc
  # is how FEX registers x86 binaries; ntsync is built into the kernel.
  boot.kernelModules = [
    "erofs"
    "binfmt_misc"
  ];

  systemd.services.denial-fex-guestos = {
    description = "Fetch the x86 root for Steam's FEX tool";
    unitConfig = {
      DefaultDependencies = false;
      After = [ "sysinit.target" ];
      Conflicts = [ "shutdown.target" ];
      Before = [ "shutdown.target" ];
    };
    serviceConfig = {
      Type = "oneshot";
      Nice = 10;
      IOSchedulingClass = "idle";
      # The first download is 2.2 GB and curl retries until DNS/Wi-Fi works.
      TimeoutStartSec = "infinity";
    };
    path = [
      pkgs.curl
      pkgs.coreutils
      pkgs.systemd
    ];
    script = ''
      set -eu
      dir=${imageDir}
      image=${imagePath}
      mkdir -p "$dir"

      if [ ! -e "$image" ]; then
        echo "fetching ${imageUrl} (${toString imageSize} bytes)"
        ${pkgs.curl}/bin/curl -fsSL --retry 60 --retry-delay 10 \
          --retry-all-errors -C - -o "$image.part" "${imageUrl}"
        [ "$(${pkgs.coreutils}/bin/stat -c %s "$image.part")" = "${toString imageSize}" ] || {
          echo "size differs from the pinned one; starting over next time" >&2
          rm -f "$image.part"
          exit 1
        }
        echo "${imageSha256}  $image.part" | ${pkgs.coreutils}/bin/sha256sum -c --quiet || {
          echo "SHA-256 differs from the pinned one; deleted" >&2
          rm -f "$image.part"
          exit 1
        }
        mv "$image.part" "$image"
        sync
      fi

      # An image an older version pinned. Still mounted, it stays in use until
      # the next boot; the disk space comes back then.
      for old in "$dir"/*.ero "$dir"/*.ero.part; do
        case "$old" in
          "$image"|"$image.part") ;;
          *) rm -f "$old" ;;
        esac
      done

      unit=$(${pkgs.systemd}/bin/systemd-escape -p --suffix=mount ${guestRoot})
      ${pkgs.systemd}/bin/systemctl start --no-block "$unit"
    '';
  };

  # Start the (idempotent) root setup after the graphical boot has time to get
  # Wi-Fi up, and retry while the first 2.2 GB download is unavailable.
  systemd.timers.denial-fex-guestos = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnBootSec = "45s";
      OnUnitActiveSec = "10min";
      Unit = "denial-fex-guestos.service";
    };
  };

  systemd.mounts = [
    {
      description = "x86 root for Steam's FEX tool";
      what = imagePath;
      where = guestRoot;
      type = "erofs";
      options = "ro,nodev,nofail";
      unitConfig = {
        ConditionPathExists = imagePath;
        ConditionDirectoryNotEmpty = "!${guestRoot}";
        RequiresMountsFor = imageDir;
      };
    }
  ];
}
