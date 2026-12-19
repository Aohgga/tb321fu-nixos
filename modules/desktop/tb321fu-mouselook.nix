{ config, lib, pkgs, ... }:
let
  cfg = config.tb321fu.desktop.mouselook;
in
{
  options.tb321fu.desktop.mouselook.enable = lib.mkEnableOption "mouselook 相对鼠标注入器";

  config = lib.mkIf cfg.enable (import ./tb321fu-mouselook-impl.nix {
    inherit config lib pkgs;
  });
}
