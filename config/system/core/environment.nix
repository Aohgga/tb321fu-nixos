{ ... }:
{
  programs.nano.enable = false;

  # 隐藏 Android/vendor 分区，保留 userdata。
  services.udev.extraRules = ''
    KERNEL=="sda[0-9]*", SUBSYSTEM=="block", ENV{ID_PART_ENTRY_NAME}!="userdata", ENV{UDISKS_IGNORE}="1"
  '';
}
