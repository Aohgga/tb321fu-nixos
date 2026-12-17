{ pkgs }:

let
  inherit (pkgs) lib;

  # The GPUI apps come from Arch Linux ARM builds of denial-apps. They load
  # EGL/Vulkan/Wayland libraries at runtime (dlopen), so those directories are
  # added to every binary in postFixup.
  runtimeLibraryPath = lib.makeLibraryPath (
    with pkgs;
    [
      libglvnd
      mesa
      vulkan-loader
      wayland
      libxkbcommon
      libgcc
      fontconfig
      glib
    ]
  );

  # denial-apps has no GitHub release with Arch packages; the official
  # package repository is the upstream binary source.
  sources = [
    (pkgs.fetchurl {
      url = "https://packages.denialwm.org/phone/aarch64/denial-app-calls-2026.12.17.r179-1-aarch64.pkg.tar.zst";
      hash = "sha256-V3k/r4d2v0wbDGtyMUt8SfckCPQ7TA7Cus/vRgc9dao=";
    })
    (pkgs.fetchurl {
      url = "https://packages.denialwm.org/phone/aarch64/denial-app-camera-2026.12.17.r179-1-aarch64.pkg.tar.zst";
      hash = "sha256-GPastZoxithkw9bqRQGm2R1P1KETkp1r8iP0hAFBXy0=";
    })
    (pkgs.fetchurl {
      url = "https://packages.denialwm.org/phone/aarch64/denial-app-messages-2026.12.17.r179-1-aarch64.pkg.tar.zst";
      hash = "sha256-jjlVqfcNpi5OrvH3JAiEVARAmw83/0e+8nlZDYaB7Bo=";
    })
    (pkgs.fetchurl {
      url = "https://packages.denialwm.org/phone/aarch64/denial-app-sensors-2026.12.17.r179-1-aarch64.pkg.tar.zst";
      hash = "sha256-WJPKSyi4PROMuGAt3Rf40Ek7aFm9O6wrvNAcMHWK7sg=";
    })
  ];
in
pkgs.stdenvNoCC.mkDerivation {
  pname = "denial-apps";
  version = "2026.12.17.r179";
  dontUnpack = true;
  dontStrip = true;

  nativeBuildInputs = with pkgs; [
    libarchive
    autoPatchelfHook
    patchelf
  ];
  buildInputs = with pkgs; [
    fontconfig
    glib
    libgcc
    libglvnd
    libxkbcommon
    mesa
    vulkan-loader
    wayland
  ];

  installPhase = ''
    runHook preInstall

    mkdir -p unpack $out
    for pkg in ${lib.concatStringsSep " " sources}; do
      ${pkgs.libarchive}/bin/bsdtar -xf "$pkg" -C unpack
    done
    cp -a unpack/usr/. $out/
    chmod -R u+w $out

    # The package's launchers point at /usr/lib/denial-apps and its notifier at
    # the same path. Point them at this store path.
    substituteInPlace $out/share/applications/*.desktop \
      --replace-fail '/usr/lib/denial-apps/' "$out/lib/denial-apps/"
    substituteInPlace $out/lib/systemd/user/messages-notifier.service \
      --replace-fail '/usr/lib/denial-apps/messages-notifier' \
      "$out/lib/denial-apps/messages-notifier"

    runHook postInstall
  '';

  preFixup = ''
    export PYTHONPATH="${
      pkgs.python3.withPackages (ps: [ ps.pyelftools ])
    }/lib/python${pkgs.lib.versions.majorMinor pkgs.python3.version}/site-packages"
  '';

  appendRunpaths = runtimeLibraryPath;

  postFixup = ''
    for app in $out/lib/denial-apps/*; do
      if [ -f "$app" ]; then
        patchelf --add-rpath "${runtimeLibraryPath}" "$app"
      fi
    done
  '';

  meta = {
    description = "Denial Calls, Camera, Messages and Sensors applications";
    homepage = "https://github.com/denialwm/denial-apps";
    license = lib.licenses.gpl3Plus;
    platforms = [ "aarch64-linux" ];
  };
}
