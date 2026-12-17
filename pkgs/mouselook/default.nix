# 常驻的小步长鼠标注入器：按住方向键时持续向 ydotoold 注入相对鼠标事件。
# 从 aohg-nixos/dinit/pkgs/mouselook 移植。
{ stdenv }:
stdenv.mkDerivation {
  pname = "mouselook";
  version = "1";
  src = ./mouselook.c;

  dontUnpack = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out/bin
    $CC -O2 -Wall $src -o $out/bin/mouselook
    runHook postInstall
  '';

  meta.mainProgram = "mouselook";
}
