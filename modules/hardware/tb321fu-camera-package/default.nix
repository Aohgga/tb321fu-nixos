# 自定义原因：Nixpkgs 的 libcamera/PipeWire/WirePlumber 缺少 Y700 所需的
# GUF296 对焦、传感器、闪光和相机命名支持；只在 TB321FU 的 PipeWire 服务中
# 使用这组构建，避免全局覆盖 libcamera 引起无关重建。
{ pkgs }:
let
  libcamera = pkgs.libcamera.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [
      ./patches/0001-y700-camera-stack.patch
      ./patches/0002-increase-af-stats-rate.patch
    ];
  });

  pipewire = (pkgs.pipewire.override { inherit libcamera; }).overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [
      ./patches/0003-pipewire-auto-af-trigger.patch
    ];
  });

  wireplumber = (pkgs.wireplumber.override {
    inherit pipewire;
    enableDocs = false;
  }).overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [
      ./patches/0004-wireplumber-y700-camera-label.patch
    ];
  });
in
{
  inherit libcamera pipewire wireplumber;
}
