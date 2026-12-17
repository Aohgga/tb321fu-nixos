# Flatpak remotes and the host module's sandbox overrides.
{
  pkgs,
  ...
}:

{
  environment.systemPackages = [ pkgs.flatpak ];

  # The host NixOS configuration adds both remotes and exposes the Nix store,
  # GTK config and themes to sandboxed apps.  Repeat the setup
  # idempotently; network failures are non-fatal.
  systemd.services.flatpak-remotes = {
    description = "Add Flathub/Flatpark remotes and theme access";
    wantedBy = [ "multi-user.target" ];
    after = [
      "network-online.target"
      "dbus.service"
    ];
    wants = [ "network-online.target" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    path = [ pkgs.flatpak ];
    script = ''
      set -u
      ${pkgs.flatpak}/bin/flatpak remote-add --system --if-not-exists flathub \
        https://dl.flathub.org/repo/flathub.flatpakrepo || true
      ${pkgs.flatpak}/bin/flatpak remote-add --system --if-not-exists flatpark \
        https://dl.flatpark.org/flatpark.flatpakrepo || true

      ${pkgs.flatpak}/bin/flatpak override --system --filesystem=/nix/store:ro || true
      ${pkgs.flatpak}/bin/flatpak override --system --filesystem=xdg-config/gtk-3.0:ro || true
      ${pkgs.flatpak}/bin/flatpak override --system --filesystem=xdg-config/gtk-4.0:ro || true
      ${pkgs.flatpak}/bin/flatpak override --system --filesystem=xdg-data/themes:ro || true
      ${pkgs.flatpak}/bin/flatpak override --system \
        --filesystem=/run/current-system/sw/share/themes:ro || true
      ${pkgs.flatpak}/bin/flatpak override --system \
        --filesystem=/run/current-system/sw/share/icons:ro || true
      ${pkgs.flatpak}/bin/flatpak override --system --env=GTK_THEME=adw-gtk3 || true
    '';
  };

  # On a fresh image, Wi-Fi is configured only after login, so the boot
  # network-online target is reached before DNS is usable.  Retry the
  # idempotent remote setup every five minutes until it succeeds.
  systemd.timers.flatpak-remotes = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnBootSec = "1min";
      OnUnitActiveSec = "5min";
      Unit = "flatpak-remotes.service";
    };
  };
}
