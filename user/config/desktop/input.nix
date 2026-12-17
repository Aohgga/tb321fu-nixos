{ config, lib, pkgs, ... }:
let
  fcitx5Pkg = config.i18n.inputMethod.package;
  gtk3Cache = pkgs.runCommand "tb321fu-gtk3-immodule.cache" {
    buildInputs = [
      fcitx5Pkg
      pkgs.gtk3
    ];
    preferLocalBuild = true;
    allowSubstitutes = false;
  } ''
    mkdir -p $out/etc/gtk-3.0/
    GTK_PATH=${fcitx5Pkg}/lib/gtk-3.0/ \
      ${pkgs.stdenv.hostPlatform.emulator pkgs.buildPackages} gtk-query-immodules-3.0 \
      > $out/etc/gtk-3.0/immodules.cache
    substituteInPlace $out/etc/gtk-3.0/immodules.cache \
      --replace-fail "${lib.getDev pkgs.gtk3}" "/usr/bin/gtk-query-immodules-3.0"
  '';
in
{
  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";
    enableGtk3 = false;
    fcitx5 = {
      waylandFrontend = true;
      addons = with pkgs; [
        qt6Packages.fcitx5-chinese-addons
      ];
    };
  };
  environment.systemPackages = [ gtk3Cache ];
}
