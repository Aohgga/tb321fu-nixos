{ ... }:
{
  # Bootloader enabling and the device-specific boot chain stay in
  # modules/; these are optional presentation settings.
  boot.loader.timeout = 1;
  boot.loader.systemd-boot.editor = false;
  boot.loader.systemd-boot.configurationLimit = 8;
}
