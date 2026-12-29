{ config, lib, pkgs, ... }:
let
  user = config.tb321fu.primaryUser.name;
  home = config.users.users.${user}.home;
  keypad = pkgs.callPackage ../pkgs/tb321fu-keypad { };

  # Qt6 的 xcb 光标实现不读 XCURSOR_THEME，只认 Xcursor.theme 资源。
  defaultCursor = pkgs.runCommand "default-cursor" { } ''
    mkdir -p $out/share/icons/default
    cat > $out/share/icons/default/index.theme <<'EOF'
    [Icon Theme]
    Inherits=Bibata-Modern-Ice
    EOF
    ln -s ${pkgs.bibata-cursors}/share/icons/Bibata-Modern-Ice \
      $out/share/icons/Bibata-Modern-Ice
  '';
in
{
  config = lib.mkMerge [
    # 会话与桌面
    {
      environment.sessionVariables = {
        DENIAL_NO_HARDWARE_CURSOR = "1";
      };
      tb321fu.desktop.session = {
        enable = true;
      };
      tb321fu.desktop.umbriel.enable = true;
      tb321fu.desktop.mouselook.enable = true;

      programs.ydotool.enable = true;
      hardware.uinput.enable = true;
      tb321fu.primaryUser.extraGroups = [ config.programs.ydotool.group ];
    }

    # 独立屏幕键盘；Noctalia 中的旧插件只保留给锁屏使用。
    {
      environment.systemPackages = [ keypad ];
    }

    # 输入法
    {
      i18n.inputMethod = {
        enable = true;
        type = "fcitx5";
        fcitx5 = {
          waylandFrontend = true;
          addons = with pkgs; [
            qt6Packages.fcitx5-chinese-addons
          ];
        };
      };
    }

    # 主题、字体、GTK/Qt 和光标配置
    {
      programs.dconf.profiles.user.databases = [
        {
          settings = {
            "org/gnome/desktop/wm/preferences" = {
              button-layout = ":appmenu,minimize,maximize,close";
            };
            "org/gnome/desktop/interface" = {
              gtk-theme = "adw-gtk3";
              icon-theme = "Yaru-dark";
              cursor-theme = "Bibata-Modern-Ice";
              cursor-size = lib.gvariant.mkInt32 20;
              font-name = "苹方-简 10";
              color-scheme = "prefer-dark";
            };
          };
        }
      ];

      environment.etc = {
        "xdg/gtk-3.0/settings.ini".text = ''
          [Settings]
          gtk-theme-name=adw-gtk3
          gtk-icon-theme-name=Yaru-dark
          gtk-cursor-theme-name=Bibata-Modern-Ice
          gtk-cursor-theme-size=20
          gtk-font-name=苹方-简 10
        '';
        "xdg/gtk-4.0/settings.ini".text = ''
          [Settings]
          gtk-theme-name=adw-gtk3
          gtk-icon-theme-name=Yaru-dark
          gtk-cursor-theme-name=Bibata-Modern-Ice
          gtk-cursor-theme-size=20
          gtk-font-name=苹方-简 10
        '';
      };

      qt.enable = true;
      environment.sessionVariables.QT_STYLE_OVERRIDE = "darkly";

      programs.qtengine = {
        enable = true;
        config = {
          theme = {
            colorScheme = "${home}/.local/share/color-schemes/noctalia.colors";
            iconTheme = "breeze-dark";
            style = "darkly";
            quickStyle = "org.kde.desktop";
            font = {
              family = "苹方-简";
              size = 10;
              weight = -1;
            };
            fontFixed = {
              family = "Maple Mono NL NF CN";
              size = 10;
              weight = -1;
            };
          };
          misc = {
            singleClickActivate = false;
            menusHaveIcons = true;
            shortcutsForContextMenus = true;
            dialogTheme = "xdgdesktopportal";
            dialogButtonBoxLayout = 2;
            keyboardScheme = 3;
            uiEffects = 1;
            toolButtonStyle = 3;
          };
        };
      };

      environment.sessionVariables = {
        GTK3_MODULES = "${pkgs.kdePackages.kde-gtk-config}/lib/gtk-3.0/modules/libcolorreload-gtk-module.so";
        GTK_USE_PORTAL = "1";
        GTK_CSD = "0";
      };

      environment.systemPackages = with pkgs; [
        adw-gtk3
        bibata-cursors
        darkly
        imagemagick
        kdePackages.kconfig
        kdePackages.kde-gtk-config
        kdePackages.kwidgetsaddons
        python3
        xrdb
        yaru-theme
        defaultCursor
      ];

      environment.etc."xdg/darklyrc".text = ''
        [Common]
        ButtonHeight=1
        CornerRadius=13

        [Style]
        NoOutline=true
        OpaqueInactiveWindows=true
        RoundedRubberBandFrame=false
      '';
    }
  ];
}
