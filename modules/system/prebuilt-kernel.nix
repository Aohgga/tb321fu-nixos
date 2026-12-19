{ config, lib, ... }:
let
  cfg = config.tb321fu.system.prebuiltKernel;
in
{
  options.tb321fu.system.prebuiltKernel.enable = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = "使用签名的预编译 TB321FU 内核缓存。默认启用；系统必要，不在 config/ 中重复声明。";
  };

  config = lib.mkIf cfg.enable (import ./prebuilt-kernel-impl.nix { inherit lib; });
}
