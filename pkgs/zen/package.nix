# 自定义原因：Nixpkgs 的 zen-browser 打包/版本不满足当前 aarch64 Linux beta
# 的需要；这里直接使用 Zen 官方 tarball，并用 wrapFirefox 补齐运行时。
# Zen Browser 的 Linux beta 构建。安装上游官方 tarball，再用 wrapFirefox 补齐运行时。
{
  lib,
  stdenv,
  fetchzip,
  wrapFirefox,
  wrapGAppsHook3,
  autoPatchelfHook,
  copyDesktopItems,
  makeDesktopItem,
  writeText,
  p11-kit,
  gtk3,
  adwaita-icon-theme,
  alsa-lib,
  dbus-glib,
  libXtst,
  libva,
  libGL,
  pciutils,
  pipewire,
  curl,
  python3,
  ffmpeg_8,
  ffmpeg_9 ? ffmpeg_8,
  patchelfUnstable,
  config,
}:

let
  version = "1.27b";
  # Zen 的版本号（1.27b）不参与 Firefox 的版本比较，这个 Gecko 里程碑给
  # wrapFirefox 选择 ffmpeg 分支用。
  firefoxVersion = "162.0.1";

  binaryName = "zen";
  applicationName = "Zen Browser";
  libName = "zen-bin-${version}";

  zenArch = if stdenv.hostPlatform.isAarch64 then "aarch64" else "x86_64";
  src = fetchzip {
    url = "https://github.com/zen-browser/desktop/releases/download/${version}/zen.linux-${zenArch}.tar.xz";
    hash =
      if stdenv.hostPlatform.isAarch64 then
        "sha256-XoW0VQ8Xd3uX9G8U5kRK9LiGCMEsjJnPoeAwgq2Ge1o="
      else
        "sha256-JiDV4gyh1haDuawZYawrCzF3QAg86XNqYInKHr3KIlo=";
  };

  # Zen 自带的 NSS 读不到系统信任库，把 p11-kit 作为额外的 SecurityDevices。
  policiesJson = writeText "firefox-policies.json" (
    builtins.toJSON {
      policies = {
        SecurityDevices."System Trust" = "${p11-kit}/lib/pkcs11/p11-kit-trust.so";
      } // (config.firefox.policies or { });
    }
  );

  unwrapped = stdenv.mkDerivation {
    pname = "zen-bin-unwrapped";
    inherit version src;

    nativeBuildInputs = [
      autoPatchelfHook
      copyDesktopItems
      patchelfUnstable
      wrapGAppsHook3
    ];

    buildInputs = [
      adwaita-icon-theme
      alsa-lib
      dbus-glib
      ffmpeg_9
      gtk3
      libXtst
    ];

    runtimeDependencies = [
      curl
      libGL
      libva.out
      pciutils
    ];

    appendRunpaths = [
      "${libGL}/lib"
      "${pipewire}/lib"
    ];

    # Firefox 用 relrhack 从固定偏移处理重定位，patchelf 不能清旧节。
    patchelfFlags = [ "--no-clobber-old-sections" ];

    preFixup = ''
      # autoPatchelfHook's Python environment needs its site-packages explicitly
      # on the path when building under the qemu-user binfmt setup.
      export PYTHONPATH="${
        python3.withPackages (ps: [ ps.pyelftools ])
      }/lib/python${lib.versions.majorMinor python3.version}/site-packages"
      gappsWrapperArgs+=(
        --prefix LD_LIBRARY_PATH : "${lib.makeLibraryPath [ ffmpeg_9 ]}"
        --add-flags "--name=''${MOZ_APP_LAUNCHER:-${binaryName}}"
        --add-flags "--class=''${MOZ_APP_LAUNCHER:-${binaryName}}"
      )
    '';

    desktopItems = [
      (makeDesktopItem {
        name = binaryName;
        desktopName = applicationName;
        exec = "${binaryName} %u";
        icon = "zen-browser";
        type = "Application";
        mimeTypes = [
          "text/html"
          "text/xml"
          "application/xhtml+xml"
          "x-scheme-handler/http"
          "x-scheme-handler/https"
          "application/x-xpinstall"
          "application/pdf"
          "application/json"
        ];
        startupWMClass = binaryName;
        categories = [
          "Network"
          "WebBrowser"
        ];
        startupNotify = true;
        terminal = false;
        extraConfig.X-MultipleArgs = "false";
        keywords = [
          "Internet"
          "WWW"
          "Browser"
          "Web"
          "Explorer"
        ];
        actions = {
          new-windows = {
            name = "Open a New Window";
            exec = "${binaryName} %u";
          };
          new-private-window = {
            name = "Open a New Private Window";
            exec = "${binaryName} --private-window %u";
          };
          profilemanager = {
            name = "Open the Profile Manager";
            exec = "${binaryName} --ProfileManager %u";
          };
        };
      })
    ];

    installPhase = ''
      runHook preInstall

      mkdir -p "$prefix/lib/${libName}"
      cp -r "$src"/* "$prefix/lib/${libName}"

      mkdir -p "$out/bin"
      ln -s "$prefix/lib/${libName}/zen" "$out/bin/${binaryName}"

      mkdir -p "$out/lib/${libName}/distribution"
      ln -s ${policiesJson} "$out/lib/${libName}/distribution/policies.json"

      for size in 16 32 48 64 128; do
        install -D "$src/browser/chrome/icons/default/default''${size}.png" \
          "$out/share/icons/hicolor/''${size}x''${size}/apps/zen-browser.png"
      done

      runHook postInstall
    '';

    passthru = {
      inherit applicationName binaryName libName;
      ffmpegSupport = true;
      gssSupport = true;
      inherit gtk3;
    };

    meta = {
      description = "Experience tranquillity while browsing the web without people tracking you!";
      homepage = "https://zen-browser.app";
      downloadPage = "https://zen-browser.app/download/";
      changelog = "https://github.com/zen-browser/desktop/releases";
      sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
      platforms = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      hydraPlatforms = [ ];
      mainProgram = binaryName;
    };
  };
in
wrapFirefox (unwrapped // { version = firefoxVersion; }) {
  version = version;
  icon = "zen-browser";
}
// { inherit unwrapped; }
