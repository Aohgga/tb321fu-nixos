# 自定义原因：Nixpkgs 没有供 UMBRIEL 鼠标视角使用的常驻注入器，按住方向键
# 时需要持续向 ydotoold 发送相对鼠标事件；这里从 aohg-nixos 的
# dinit/modules/desktop/mouselook 移植并重新打包。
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
