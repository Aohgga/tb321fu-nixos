{ config, ... }:
{
  # 主用户名只在这里声明；模块只定义选项。
  tb321fu.primaryUser.name = "aohg";

  users.users.${config.tb321fu.primaryUser.name} = {
    isNormalUser = true;
    initialPassword = "nixos";
    extraGroups = [
      "wheel"
      "networkmanager"
      "video"
      "render"
      "input"
      "audio"
      "dialout"
    ] ++ config.tb321fu.primaryUser.extraGroups;
  };
}
