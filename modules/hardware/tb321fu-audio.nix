{ config, lib, pkgs, ... }:
let
  cfg = config.tb321fu.hardware.audio;
in
{
  options.tb321fu.hardware.audio.enable = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = "TB321FU 音频 UCM、WirePlumber 和触摸/背光 udev 规则。默认启用；系统必要，不在 config/ 中重复声明。";
  };

  config = lib.mkIf cfg.enable (import ./tb321fu-audio-impl.nix { inherit lib pkgs; });
}
