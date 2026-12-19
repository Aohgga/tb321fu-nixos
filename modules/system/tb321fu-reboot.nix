{ config, lib, ... }:
let
  cfg = config.tb321fu.system.reboot;
in
{
  options.tb321fu.system.reboot.enable = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = "从启动菜单重启到 fastboot/EDL。默认启用；系统必要，不在 config/ 中重复声明。";
  };

  config = lib.mkIf cfg.enable (import ./tb321fu-reboot-impl.nix { inherit config lib; });
}
