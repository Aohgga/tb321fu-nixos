# Valve's ARM64 Steam client, installed from Valve on first start.
#
# The client is an X11/glibc program and downloads its own GTK 2 runtime
# libraries.  Run it in an FHS environment so those libraries and the client's
# own bundled loaders see the glibc layout and library names they expect.
# Nothing of Valve's is packaged: steam-bootstrap fetches and verifies it.
{ pkgs }:
let
  # steamclient.so links against libnm (NetworkManager) for its network
  # status. The full networkmanager package would pull its daemons and
  # helpers into the FHS, so only expose the shared library.
  libnm = pkgs.runCommand "libnm-shared" { } ''
    mkdir -p $out/lib
    cp -a ${pkgs.networkmanager}/lib/libnm.so* $out/lib/
  '';

  files = pkgs.stdenvNoCC.mkDerivation {
    pname = "tb321fu-steam-files";
    version = "1";
    src = ./.;
    installPhase = ''
      install -Dm755 steam "$out/bin/steam"
      install -Dm755 steam-bootstrap "$out/lib/tb321fu-steam/steam-bootstrap"
      install -Dm644 steam.desktop "$out/share/applications/steam.desktop"
    '';
  };
in
pkgs.buildFHSEnv {
  pname = "tb321fu-steam";
  version = "1";
  executableName = "steam";

  targetPkgs = ps: with ps; [
    files
    python3
    curl
    cacert
    glibc.bin
    coreutils
    util-linux
    procps
    lsof
    file
    which
    dbus
    bubblewrap
    fuse3
    xdg-utils
    zenity
    pciutils
    libusb1
    libgudev
    udev
    gnutls
    libnm
    pipewire
    libva
    libgbm
    expat
    libssh2
    zstd
    brotli
    libvdpau
    libasyncns
    libsndfile
    SDL2
    openal
    libpulseaudio
    alsa-lib
    at-spi2-core
    cairo
    cups
    fontconfig
    freetype
    gdk-pixbuf
    glib
    gsettings-desktop-schemas
    ibus
    libdrm
    libglvnd
    libnotify
    libxkbcommon
    mesa
    nss
    nspr
    pango
    vulkan-loader
    zlib
    openssl
    libxml2
    libpng
    libjpeg
    libtiff
    libxshmfence
    xorg.libX11
    xorg.libXcomposite
    xorg.libXcursor
    xorg.libXdamage
    xorg.libXext
    xorg.libXfixes
    xorg.libXi
    xorg.libXinerama
    xorg.libXrandr
    xorg.libXrender
    xorg.libXtst
    xorg.libXScrnSaver
    xorg.libXxf86vm
    xorg.libxcb
    libsm
    libice
    gcc-unwrapped.lib
  ];

  # Python's urllib (steam-bootstrap) needs the CA bundle.
  profile = ''
    export SSL_CERT_FILE=${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt
  '';

  # Steam downloads its own runtime; run the launcher script installed from
  # tb321fu-steam-files above.
  runScript = "/usr/bin/steam";

  # Steam's FEX compatibility tool looks for the x86 root at this host path.
  # Make the host directory visible inside the FHS, and create the mount point
  # so the bind is valid before denial-fex-guestos has downloaded the image.
  extraBuildCommands = ''
    mkdir -p $out/usr/share/guestos/fex-mesa
  '';
  extraBwrapArgs = [
    "--ro-bind"
    "/usr/share/guestos/fex-mesa"
    "/usr/share/guestos/fex-mesa"
  ];

  extraInstallCommands = ''
    install -Dm644 ${./steam.desktop} "$out/share/applications/steam.desktop"
  '';

  meta = {
    description = "Valve's ARM64 Steam client (launcher and bootstrap)";
    license = pkgs.lib.licenses.mit;
    platforms = [ "aarch64-linux" ];
  };
}
