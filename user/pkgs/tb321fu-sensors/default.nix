{ pkgs }:

pkgs.stdenvNoCC.mkDerivation {
  pname = "tb321fu-sensors";
  version = "20260627.1";
  dontUnpack = true;
  dontStrip = true;
  # libssc.so and libhexagonrpc.so live in this same output; they are wired up
  # with a RUNPATH in postFixup below.
  autoPatchelfIgnoreMissingDeps = true;

  # GUF296's verified Qualcomm SNS stack: patched libssc, hexagonrpc,
  # iio-sensor-proxy and the TB321FU sensor registry/config data.
  nativeBuildInputs = with pkgs; [
    autoPatchelfHook
    patchelf
  ];
  buildInputs = with pkgs; [
    glib
    libqmi
    libqrtr-glib
    protobufc
    libgudev
    polkit
  ];

  installPhase = ''
    runHook preInstall
    mkdir -p $out
    cp -a ${../../resources/hardware/sensor-payload}/usr/. $out/
    chmod -R u+w $out
    rm -rf $out/include $out/lib/pkgconfig $out/lib/aarch64-linux-gnu/pkgconfig

    patchShebangs $out/libexec $out/bin

    substituteInPlace $out/libexec/qcom-sns/qcom-sns-init \
      --replace-fail 'HEXAGONRPCD=/usr/bin/hexagonrpcd' "HEXAGONRPCD=$out/bin/hexagonrpcd" \
      --replace-fail 'ROOT=/usr/share/qcom/sm8650/Lenovo/tb321fu' "ROOT=$out/share/qcom/sm8650/Lenovo/tb321fu"

    substituteInPlace $out/share/dbus-1/system-services/net.hadess.SensorProxy.service \
      --replace-fail 'Exec=/usr/libexec/iio-sensor-proxy' "Exec=$out/libexec/iio-sensor-proxy"

    substituteInPlace $out/lib/systemd/system/iio-sensor-proxy.service \
      --replace-fail 'ExecStart=/usr/libexec/iio-sensor-proxy' "ExecStart=$out/libexec/iio-sensor-proxy"
    substituteInPlace $out/lib/systemd/system/qcom-sns-init.service \
      --replace-fail 'ExecStart=/usr/libexec/qcom-sns/qcom-sns-init' "ExecStart=$out/libexec/qcom-sns/qcom-sns-init"

    runHook postInstall
  '';

  postFixup = ''
    libdir="$out/lib/aarch64-linux-gnu"
    for f in \
      $out/libexec/iio-sensor-proxy \
      $out/bin/ssccli \
      $out/bin/hexagonrpcd \
      $out/bin/monitor-sensor
    do
      if [ -f "$f" ]; then
        patchelf --add-rpath "$libdir" "$f"
      fi
    done
  '';

  preFixup = ''
    export PYTHONPATH="${
      pkgs.python3.withPackages (ps: [ ps.pyelftools ])
    }/lib/python${pkgs.lib.versions.majorMinor pkgs.python3.version}/site-packages"
  '';

  meta = {
    description = "Qualcomm SNS sensor stack for Lenovo TB321FU";
    platforms = [ "aarch64-linux" ];
  };
}
