{ config, lib, pkgs, ... }:
let
  cfg = config.tb321fu.hardware.sensors;
in
{
  options.tb321fu.hardware.sensors.enable = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = "TB321FU 传感器与触觉反馈用户态。默认启用；系统必要，不在 config/ 中重复声明。";
  };

  config = lib.mkIf cfg.enable (import ./tb321fu-sensors-impl.nix { inherit config lib pkgs; });
}
