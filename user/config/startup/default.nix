# Service/application startup choices for this tablet.  Modules define
# capabilities; only this category decides what is enabled.
{ pkgs, ... }:
{
  networking.networkmanager.enable = true;

  services.pipewire = {
    enable = true;
    alsa.enable = true;
    pulse.enable = true;
  };
  services.upower.enable = true;
  services.power-profiles-daemon.enable = false;
  # zram swap sized to the full amount of RAM (compressed).
  zramSwap.enable = true;
  zramSwap.memoryPercent = 100;
  services.tuned = {
    enable = true;
    ppdSupport = true;
    ppdSettings.main.default = "performance";
  };
  services.udisks2.enable = true;
  services.openssh = {
    enable = true;
    settings.PasswordAuthentication = true;
  };
  services.flatpak.enable = true;
  services.gvfs.enable = true;

  programs.denial.enable = true;
  programs.droidloom.enable = true;
  programs.droidloom.gapps = true;
}
