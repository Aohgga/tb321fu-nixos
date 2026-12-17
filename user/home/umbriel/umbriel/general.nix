# Shared umbriel configuration (adapted from the dinit configuration):
# general, environment, events, screencast, hot corners.
{ pkgs, ... }:
{
  programs.umbriel.settings = {
    general = {
      autostart = [
        "echo 'Xft.dpi:192' | xrdb -merge"
        "${pkgs.wvkbd}/bin/wvkbd-mobintl --hidden"
      ];
      mod_key = "Super";
      xwayland = true;
      xwayland_native_resolution = true;
      xwayland_xsettings = true;
      xwayland_primary_output = "DSI-1";
      nvidia_sync_workaround = false;
      show_cheatsheet = false;
      focus_on_activate = false;
      attach_modal_dialogs = false;
      honor_restored_maximize = false;
    };
    environment = {
      ELECTRON_OZONE_PLATFORM_HINT = "auto";
      SDL_VIDEODRIVER = "wayland";
    };
    events = { };
    screencast = {
      disable_dynamic_confirmation = false;
    };
    hot_corners = {
      bottom_left = {
        action = "overview-toggle";
        delay_ms = 500;
        enabled = false;
      };
      bottom_right = {
        action = "spawn wvkbd-toggle";
        delay_ms = 400;
        enabled = true;
      };
      top_left = {
        action = "overview-open";
        delay_ms = 500;
        enabled = true;
      };
      top_right = {
        action = "overview-close";
        delay_ms = 500;
        enabled = false;
      };
    };
  };
}
