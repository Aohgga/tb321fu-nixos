# FlClash 0.9.6 for aarch64, repackaged from the official Debian package.
# TUN mode needs the helper service (see modules/tb321fu-flclash.nix); the
# AppImage variant cannot authorize TUN because its Core sits on a read-only
# nosuid mount.
{
  lib,
  stdenv,
  fetchurl,
  dpkg,
  autoPatchelfHook,
  patchelf,
  makeWrapper,
  python3,
  libsecret,
  gtk3,
  gdk-pixbuf,
  glib,
  cairo,
  pango,
  harfbuzz,
  atk,
  libX11,
  libXext,
  libXrender,
  libXi,
  libXcursor,
  libXrandr,
  libXfixes,
  zlib,
  libGL,
  libepoxy,
  libnotify,
  dbus,
  wayland,
  libxkbcommon,
  fontconfig,
  freetype,
  libayatana-appindicator,
}:
stdenv.mkDerivation rec {
  pname = "flclash";
  version = "0.9.6";

  src = fetchurl {
    url = "https://github.com/concord-net/FlClash/releases/download/v${version}/FlClash-${version}-linux-arm64.deb";
    hash = "sha256-mLliT1vMn9n9QQKaq8fetiCtMy1cTxpRfyaHDjypGqM=";
  };

  nativeBuildInputs = [
    dpkg
    autoPatchelfHook
    patchelf
    makeWrapper
  ];

  buildInputs = [
    libsecret
    gtk3
    gdk-pixbuf
    glib
    cairo
    pango
    harfbuzz
    atk
    libX11
    libXext
    libXrender
    libXi
    libXcursor
    libXrandr
    libXfixes
    zlib
    libGL
    libepoxy
    libnotify
    dbus
    wayland
    libxkbcommon
    fontconfig
    freetype
    libayatana-appindicator
  ];

  # libdartjni.so is an unused Android JNI helper in the Linux bundle; it
  # asks for libjvm.so, but FlClash never loads it on Linux.
  autoPatchelfIgnoreMissingDeps = [ "libjvm.so" ];

  dontUnpack = true;
  dontBuild = true;
  dontStrip = true;

  # Under the qemu-user build the autoPatchelf Python environment does not
  # see its vendored pyelftools; put it on PYTHONPATH explicitly (same workaround
  # as the Denial package).
  preFixup = ''
    export PYTHONPATH="${
      python3.withPackages (ps: [ ps.pyelftools ])
    }/lib/python${lib.versions.majorMinor python3.version}/site-packages"
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p $out/opt $out/share
    dpkg-deb -x "$src" .
    cp -a opt/FlClash $out/opt/
    cp -a usr/share/. $out/share/
    mkdir -p $out/bin
    makeWrapper $out/opt/FlClash/FlClash $out/bin/FlClash \
      --prefix LD_LIBRARY_PATH : "$out/opt/FlClash/lib"
    substituteInPlace $out/share/applications/FlClash.desktop \
      --replace-fail 'Exec=FlClash' "Exec=$out/bin/FlClash"
    runHook postInstall
  '';

  # autoPatchelfHook rewrites RUNPATH; keep the app's own lib/ and top-level
  # shared objects reachable as well.
  postFixup = ''
    if [ -f $out/opt/FlClash/FlClash ]; then
      patchelf --add-rpath '$ORIGIN/lib' $out/opt/FlClash/FlClash
    fi
    for f in $out/opt/FlClash/*.so; do
      [ -e "$f" ] && patchelf --add-rpath '$ORIGIN' "$f"
    done
    for f in $out/opt/FlClash/lib/*.so; do
      [ -e "$f" ] && patchelf --add-rpath '$ORIGIN' "$f"
    done
  '';

  meta = {
    description = "FlClash proxy client";
    homepage = "https://github.com/concord-net/FlClash";
    license = lib.licenses.gpl3Only;
    platforms = [ "aarch64-linux" ];
    mainProgram = "FlClash";
  };
}
