{ config, lib, pkgs, ... }:
let
  cfg = config.tb321fu.hardware.camera;
in
{
  options.tb321fu.hardware.camera.enable = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = "TB321FU 的 libcamera/PipeWire 相机栈。默认启用；系统必要，不在 config/ 中重复声明。";
  };

  config = lib.mkIf cfg.enable (import ./tb321fu-camera-impl.nix { inherit config lib pkgs; });
}
