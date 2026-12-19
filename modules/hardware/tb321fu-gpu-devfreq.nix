{ config, lib, pkgs, ... }:
let
  cfg = config.tb321fu.hardware.gpuDevfreq;
in
{
  options.tb321fu.hardware.gpuDevfreq.enable = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = "允许 Denial 提高 Adreno GPU devfreq 下限。默认启用；系统必要，不在 config/ 中重复声明。";
  };

  config = lib.mkIf cfg.enable (import ./tb321fu-gpu-devfreq-impl.nix { inherit pkgs; });
}
