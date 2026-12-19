{ config, ... }:
{
  # ydotool 使用官方 NixOS 模块；主用户加入 ydotool 组以访问 socket。
  programs.ydotool.enable = true;
  hardware.uinput.enable = true;
  tb321fu.primaryUser.extraGroups = [ config.programs.ydotool.group ];
}
