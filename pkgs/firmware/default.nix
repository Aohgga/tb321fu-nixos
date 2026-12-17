{ stdenvNoCC }:

stdenvNoCC.mkDerivation {
  pname = "tb321fu-firmware";
  version = "2026.10.15";
  dontUnpack = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out/lib/firmware/qca $out/share/qcom
    cp -a ${../../resources/firmware/usr/lib/firmware}/. $out/lib/firmware/
    # The vendor firmware tree carries mode 0555; make the output writable
    # before adding the flattened QCA copies below.
    chmod -R u+w $out/lib/firmware
    # The QCA Bluetooth driver asks for qca/hmtnv20_Kirby_row.bin.  The vendor
    # package carries it below firmware/updates, but the early probe can miss
    # that directory; expose the QCA files directly as well.
    cp -a ${../../resources/firmware/usr/lib/firmware/updates/qca}/. $out/lib/firmware/qca/
    cp -a ${../../resources/firmware/usr/share/qcom}/. $out/share/qcom/
    install -Dm644 ${../../resources/firmware/SHA256SUMS} $out/share/tb321fu-firmware/SHA256SUMS
    install -Dm644 ${../../resources/firmware/README.md} $out/share/tb321fu-firmware/README.md
    runHook postInstall
  '';

  meta = {
    description = "Proprietary Lenovo TB321FU firmware (ADSP/CDSP, GPU zap, touch, Wi-Fi/BT, audio, sensors)";
    license = {
      fullName = "Proprietary Lenovo/Qualcomm firmware";
      free = false;
    };
    platforms = [ "aarch64-linux" ];
  };
}
