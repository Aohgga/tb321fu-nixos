# 自定义原因：Lenovo/Qualcomm 的 TB321FU 专有固件不在 Nixpkgs 中，也不能
# 提交进仓库；这里在构建时从上游发布下载并校验，供内核和 initrd 加载。
{ stdenvNoCC, fetchurl }:

stdenvNoCC.mkDerivation {
  pname = "tb321fu-firmware";
  version = "2026.10.15";
  # The release tarball has a single top-level "usr" directory. Nix would
  # otherwise cd into it and hide the sibling README.md/SHA256SUMS.
  sourceRoot = ".";

  # Armada's build_files/tb321fu-firmware.env pins this same release asset.
  # The proprietary firmware is not stored in this repository; it is fetched
  # and verified at build time.
  src = fetchurl {
    url = "https://github.com/enij90/firmware-lenovo-tb321fu/releases/download/v2026.10.15/firmware-lenovo-tb321fu-2026.10.15.tar.gz";
    sha256 = "951b797a2372abbccb8c5b930de6d34f7e79ad17f893ab2a1975459613c4ea7f";
  };

  installPhase = ''
    runHook preInstall
    mkdir -p $out/lib/firmware/qca $out/share/qcom
    usr=$(find . -type d -path '*/usr' -print -quit)
    if [ -z "$usr" ]; then
      echo "firmware tarball has no usr directory" >&2
      exit 1
    fi
    cp -a "$usr/lib/firmware/." $out/lib/firmware/
    # The vendor firmware tree carries mode 0555; make the output writable
    # before adding the flattened QCA copies below.
    chmod -R u+w $out/lib/firmware
    # The QCA Bluetooth driver asks for qca/hmtnv20_Kirby_row.bin.  The vendor
    # package carries it below firmware/updates, but the early probe can miss
    # that directory; expose the QCA files directly as well.
    cp -a "$usr/lib/firmware/updates/qca/." $out/lib/firmware/qca/
    cp -a "$usr/share/qcom/." $out/share/qcom/
    sha=$(find . -name SHA256SUMS -print -quit)
    if [ -n "$sha" ]; then
      install -Dm644 "$sha" $out/share/tb321fu-firmware/SHA256SUMS
    fi
    readme=$(find . -maxdepth 3 -name README.md -print -quit)
    if [ -n "$readme" ]; then
      install -Dm644 "$readme" $out/share/tb321fu-firmware/README.md
    fi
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
