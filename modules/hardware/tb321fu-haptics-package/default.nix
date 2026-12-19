# 自定义原因：TB321FU 的 AW86937 触觉反馈用户态程序只由 GUF296 发布 arm64
# deb，Nixpkgs 没有对应包；这里重新打包并设置 NixOS 所需的动态链接环境。
{ pkgs }:

pkgs.stdenvNoCC.mkDerivation {
  pname = "tb321fu-haptics";
  version = "20260627.2";
  dontStrip = true;

  # GUF296 release asset. The payload is not stored in this repository.
  src = pkgs.fetchurl {
    url = "https://github.com/GUF296/tb321fu-haptics-debs/releases/download/tb321fu-haptics-debs-20260627.2/tb321fu-haptics-debs_20260627.2_arm64.tar.gz";
    sha256 = "5a87f510ad07ba60a8a2a663a0782e6f186a56b1586d52c816425fab45b20a37";
  };

  # Userspace side of the AW86937 haptics bring-up (the kernel driver itself
  # is built in the TB321FU kernel: CONFIG_INPUT_AW86937_Y700=m). The upstream
  # 7.1.1 out-of-tree module is deliberately not installed.
  nativeBuildInputs = with pkgs; [
    autoPatchelfHook
    dpkg
  ];
  buildInputs = with pkgs; [
    glibc
  ];

  unpackPhase = ''
    runHook preUnpack
    mkdir -p debs
    tar -xzf $src -C debs
    runHook postUnpack
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p $out
    mkdir -p root
    find debs -name '*.deb' -exec dpkg-deb -x {} root \;
    cp -a root/usr/. $out/
    chmod -R u+w $out
    # The upstream package also carries the old external kernel module; the
    # NixOS kernel provides the driver, so keep only the userspace payload.
    rm -rf $out/lib/modules
    patchShebangs $out/libexec
    runHook postInstall
  '';

  preFixup = ''
    export PYTHONPATH="${
      pkgs.python3.withPackages (ps: [ ps.pyelftools ])
    }/lib/python${pkgs.lib.versions.majorMinor pkgs.python3.version}/site-packages"
  '';

  meta = {
    description = "Lenovo TB321FU AW86937 haptics userspace";
    platforms = [ "aarch64-linux" ];
  };
}
