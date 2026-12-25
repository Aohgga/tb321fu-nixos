# 自定义原因：TB321FU 的 Qualcomm SNS 传感器栈由 GUF296 维护，Nixpkgs 没有
# 对应的 arm64 包；这里从 GUF296 源码构建 libssc、hexagonrpc、
# iio-sensor-proxy、传感器数据和注册表初始化脚本。
{ pkgs }:
let
  libssc = pkgs.callPackage ./libssc.nix { };
  hexagonrpc = pkgs.callPackage ./hexagonrpc.nix { };
  iioSensorProxy = pkgs.callPackage ./iio-sensor-proxy.nix { inherit libssc; };
  sensorData = pkgs.callPackage ./sensor-data.nix { };
  snsInit = pkgs.callPackage ./sns-init.nix { inherit hexagonrpc sensorData; };
in
{
  inherit libssc hexagonrpc iioSensorProxy sensorData snsInit;
}
