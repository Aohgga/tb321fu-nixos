{ lib, pkgs, ... }:
let
  camera = import ./tb321fu-camera-package { inherit pkgs; };
in
{
  # Y700 相机栈只替换 PipeWire/WirePlumber 服务包，保持全局包不变。
  services.pipewire = {
    package = lib.mkDefault camera.pipewire;
    wireplumber.package = lib.mkDefault camera.wireplumber;
  };
}
