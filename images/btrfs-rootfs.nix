# Build a Btrfs root image with the NixOS-style subvolume layout used by the
# tablet:
#   root           -> /            (the default subvolume)
#   nix            -> /nix
#   persistent     -> /persistent
#   home-root      -> /home
#   home-persist   -> /persist-home
#
# The filesystem is shrunk to its contents; the NixOS fileSystems entry grows
# it to the userdata partition on boot.
{
  pkgs,
  lib,
  storePaths,
  toplevel,
  populateCommands ? "",
  volumeLabel ? "NIXOS_TB321FU",
  fsUuid ? "44444444-4444-4444-8888-888888888888",
}:
let
  sdClosureInfo = pkgs.buildPackages.closureInfo { rootPaths = storePaths; };
in
pkgs.stdenv.mkDerivation {
  name = "tb321fu-btrfs-root.img";
  nativeBuildInputs = [
    pkgs.btrfs-progs
    pkgs.libfaketime
    pkgs.coreutils
    pkgs.findutils
    pkgs.util-linux
  ];

  buildCommand = ''
    set -eux
    img=$out

    mkdir -p ./src/root/{boot,etc,home,nix,persistent,persist-home,run,dev,proc,sys,tmp,var,usr}
    mkdir -p ./src/root/bin ./src/root/sbin ./src/root/usr/bin ./src/root/usr/sbin ./src/root/usr/lib ./src/root/usr/share
    mkdir -p ./src/nix/store ./src/nix/var/nix/db ./src/nix/var/nix/profiles
    mkdir -p ./src/persistent ./src/home-root ./src/home-persist
    chmod 1777 ./src/root/tmp

    ${populateCommands}

    # The Nix store and the (empty) Nix DB live on the persistent nix subvolume.
    xargs -I % cp -a --reflink=auto % -t ./src/nix/store/ < ${sdClosureInfo}/store-paths
    install -D -m 0644 ${sdClosureInfo}/registration ./src/nix/nix-path-registration

    # Also leave a copy at the conventional location for tools that look there.
    install -D -m 0644 ${sdClosureInfo}/registration ./src/root/nix-path-registration

    # A NixOS system profile is required for bootloader generation and
    # nixos-rebuild to know what the currently active system is.
    ln -sfn ${toplevel} ./src/nix/var/nix/profiles/system
    ln -sfn ${toplevel} ./src/nix/var/nix/profiles/system-1-link

    export img
    touch $img
    # The build runs as an unprivileged user and copies store paths that are
    # owned by that user on the host.  Record root ownership in the image
    # itself; NetworkManager (and other consumers) reject plugins whose owner
    # is not root.  Run the ownership step and mkfs inside a user namespace so
    # the kernel reports the build user as root; fakeroot does not intercept
    # every ownership lookup used by modern mkfs.btrfs.
    faketime -f "1970-01-01 00:00:01" unshare -Urmf bash -c '
      chown -Rh 0:0 ./src
      mkfs.btrfs \
        -L ${volumeLabel} -U ${fsUuid} \
        -r ./src \
        --subvol default:root \
        --subvol rw:nix \
        --subvol rw:persistent \
        --subvol rw:home-root \
        --subvol rw:home-persist \
        --shrink "$img"
    '

    btrfs check $img
  '';
}
