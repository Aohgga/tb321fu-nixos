{ config, lib, pkgs, ... }:
let
  cfg = config.tb321fu.persistence;
in
{
  options.tb321fu.persistence = {
    enable = lib.mkEnableOption "Mech 风格持久化 bind mount（来源：aohg-nixos 仓库）";

    systemDirs = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [];
      description = "需要跨重启保留的系统目录。";
    };
    systemFiles = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [];
      description = "需要跨重启保留的系统文件。";
    };
    homeDirs = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [];
      description = "主用户 home 下需要跨重启保留的目录。";
    };
    homeFiles = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [];
      description = "主用户 home 下需要跨重启保留的文件。";
    };
  };

  config = lib.mkIf cfg.enable (import ./tb321fu-persistence-impl.nix {
    inherit config lib pkgs;
  });
}
