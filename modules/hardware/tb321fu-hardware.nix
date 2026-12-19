{ config, lib, pkgs, tbKernel, ... }:
let
  cfg = config.tb321fu.hardware;
in
{
  options.tb321fu.hardware.enable = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = "TB321FU 固件、图形、蓝牙和设备硬件支持。默认启用；系统必要，不在 config/ 中重复声明。";
  };

  config = lib.mkIf cfg.enable (import ./tb321fu-hardware-impl.nix { inherit lib pkgs tbKernel; });
}
