# GRUB can only reboot the Qualcomm bootloader; it cannot enter fastboot/EDL
# itself.  The boot-menu entries therefore boot this NixOS system with a
# one-shot kernel flag, and this early service asks the kernel/ABL to reboot
# with the corresponding reboot reason.
{
  config,
  lib,
  ...
}:
let
  mkRebootService = flag: argument: {
    description = "Reboot to ${flag}";
    unitConfig.ConditionKernelCommandLine = "tb321fu.reboot=${flag}";
    wantedBy = [ "multi-user.target" ];
    after = [ "local-fs.target" ];
    before = [ "display-manager.service" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${config.systemd.package}/bin/systemctl reboot --reboot-argument=${argument}";
    };
  };
in
{
  systemd.services.tb321fu-reboot-fastboot = mkRebootService "fastboot" "bootloader";
  systemd.services.tb321fu-reboot-edl = mkRebootService "edl" "edl";
}
