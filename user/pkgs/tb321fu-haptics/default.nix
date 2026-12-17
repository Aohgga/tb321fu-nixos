{ pkgs }:

pkgs.stdenvNoCC.mkDerivation {
  pname = "tb321fu-haptics";
  version = "20260627.2";
  dontUnpack = true;
  dontStrip = true;

  # Userspace side of the AW86937 haptics bring-up (the kernel driver itself
  # is built in the TB321FU kernel: CONFIG_INPUT_AW86937_Y700=m). The upstream
  # 7.1.1 out-of-tree module is deliberately not installed.
  nativeBuildInputs = with pkgs; [
    autoPatchelfHook
  ];
  buildInputs = with pkgs; [
    glibc
  ];

  installPhase = ''
    runHook preInstall
    mkdir -p $out
    cp -a ${../../resources/hardware/haptics-payload}/usr/. $out/
    chmod -R u+w $out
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
