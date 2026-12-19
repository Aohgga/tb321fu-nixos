{ lib, ... }:
{
  options.tb321fu.primaryUser.name = lib.mkOption {
    type = lib.types.nonEmptyStr;
    description = "使用这台 TB321FU 的主用户名。";
  };

  options.tb321fu.primaryUser.extraGroups = lib.mkOption {
    type = lib.types.listOf lib.types.str;
    default = [];
    description = "主用户额外的组；由输入设备等模块追加。";
  };
}
