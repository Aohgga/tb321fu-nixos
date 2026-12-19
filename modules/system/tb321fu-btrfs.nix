{ config, lib, pkgs, ... }:
let
  cfg = config.tb321fu.system.btrfs;
in
{
  options.tb321fu.system.btrfs.enable = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = "TB321FU Btrfs 子卷与挂载布局。默认启用；系统必要，不在 config/ 中重复声明。";
  };

  config = lib.mkIf cfg.enable (import ./tb321fu-btrfs-impl.nix { inherit config lib pkgs; });
}
