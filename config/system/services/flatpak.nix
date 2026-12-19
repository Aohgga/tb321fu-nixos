# Flatpak 权限和远程仓库由 nix-flatpak 模块管理，这里只声明本机配置值。
{ ... }:
{
  services.flatpak = {
    enable = true;
    remotes = [
      {
        name = "flathub";
        location = "https://dl.flathub.org/repo/flathub.flatpakrepo";
      }
      {
        name = "flatpark";
        location = "https://dl.flatpark.org/flatpark.flatpakrepo";
      }
    ];
    overrides.settings.global = {
      Context.filesystems = [
        "/nix/store:ro"
        "xdg-config/gtk-3.0:ro"
        "xdg-config/gtk-4.0:ro"
        "xdg-data/themes:ro"
        "xdg-data/fonts:ro"
        "/run/current-system/sw/share/themes:ro"
        "/run/current-system/sw/share/icons:ro"
      ];
      Environment.GTK_THEME = "adw-gtk3";
    };
    uninstallUnmanaged = false;
    update.onActivation = false;
  };
}
