{ config, lib, pkgs, unstablePkgs, ... }:
{
  config = lib.mkMerge [
    # boot
    {
      boot.loader.timeout = 1;
      boot.loader.systemd-boot.editor = false;
      boot.loader.systemd-boot.configurationLimit = 8;
    }

    # environment
    {
      programs.nano.enable = false;
      services.udev.extraRules = ''
        KERNEL=="sda[0-9]*", SUBSYSTEM=="block", ENV{ID_PART_ENTRY_NAME}!="userdata", ENV{UDISKS_IGNORE}="1"
      '';
    }

    # nix
    {
      system.stateVersion = "26.11";
      networking.hostName = "tb321fu";
      nixpkgs.config.allowUnfree = true;
      nix.settings.experimental-features = [
        "nix-command"
        "flakes"
      ];
      nix.settings.use-xdg-base-directories = true;
    }

    # overlays
    {
      nixpkgs.overlays = [
        (final: prev: {
          inherit (unstablePkgs)
            luciole
            umbriel
            noctalia
            noctalia-greeter
            xdg-desktop-portal-umbriel
            gamescope
            yazi
            fastfetch
            btop
            swayimg
            mpv
            kitty
            splayer-next
            ;
        })
        # libbpf-sys fails to compile its vendored C library with GCC 16 on
        # aarch64. Use the LLVM toolchain that is already used for the BPF
        # object build.
        (final: prev: {
          scx = prev.scx // {
            rustscheds = prev.scx.rustscheds.overrideAttrs (old: {
              env = (old.env or {}) // {
                CC = "${final.clang}/bin/clang";
                HOST_CC = "${final.clang}/bin/clang";
                CC_aarch64_unknown_linux_gnu = "${final.clang}/bin/clang";
                CFLAGS = "-include ${final.linuxHeaders}/include/linux/types.h -I${final.linuxHeaders}/include";
                CFLAGS_aarch64_unknown_linux_gnu = "-include ${final.linuxHeaders}/include/linux/types.h -I${final.linuxHeaders}/include";
                HOST_CFLAGS = "-include ${final.linuxHeaders}/include/linux/types.h -I${final.linuxHeaders}/include";
              };
            });
          };
        })
      ];
    }

    # users
    {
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

    # locale
    {
      time.timeZone = "Asia/Shanghai";
      i18n.defaultLocale = "zh_CN.UTF-8";
      i18n.supportedLocales = [
        "en_US.UTF-8/UTF-8"
        "zh_CN.UTF-8/UTF-8"
      ];
    }

    # networking
    {
      networking.nftables.enable = true;
    }

    # services
    {
      networking.networkmanager.enable = true;
      # NetworkManager-wait-online waits for Wi-Fi association and blocks
      # network-online.target, multi-user.target and the display manager.
      systemd.services.NetworkManager-wait-online.enable = false;
      # NetworkManager 的 shared/hotspot 模式需要 dnsmasq 提供 DHCP/DNS；
      # NixOS 的 NetworkManager 服务默认 PATH 不包含它。
      systemd.services.NetworkManager.path = lib.mkAfter [ pkgs.dnsmasq ];

      services.pipewire = {
        enable = true;
        alsa.enable = true;
        pulse.enable = true;
      };
      services.upower.enable = true;
      services.power-profiles-daemon.enable = false;
      zramSwap.enable = true;
      zramSwap.memoryPercent = 100;
      services.tuned = {
        enable = true;
        ppdSupport = true;
        ppdSettings.main.default = "performance";
      };
      services.scx-loader = {
        enable = true;
        config.default_sched = "scx_lavd";
      };
      services.udisks2.enable = true;
      services.openssh = {
        enable = true;
        settings.PasswordAuthentication = true;
      };
      services.gvfs.enable = true;
      services.logind.settings.Login.HandlePowerKey = "ignore";
    }

    # flatpak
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

    # xdg
    {
      xdg.directories.enable = true;
      environment.etc."xdg/autostart/xdg-user-dirs.desktop".source =
        "${pkgs.xdg-user-dirs}/etc/xdg/autostart/xdg-user-dirs.desktop";
    }
  ];
}
