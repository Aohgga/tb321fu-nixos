{ config, lib, pkgs, ... }:
let
  cfg = config.tb321fu.system.bootSlot;
in
{
  options.tb321fu.system.bootSlot.enable = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = "标记 Qualcomm A/B 启动槽成功。默认启用；系统必要，不在 config/ 中重复声明。";
  };

  config = lib.mkIf cfg.enable (import ./tb321fu-boot-slot-impl.nix { inherit pkgs; });
}
