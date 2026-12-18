{ config, lib, pkgs, ... }:
{
  imports = [
    ../../modules/system/tb321fu-persistence.nix
    ../../modules/hardware/tb321fu-hardware-extras.nix
    ../../modules/hardware/tb321fu-userland.nix
    ./unstable-apps.nix
  ];

  system.stateVersion = "26.11";
  networking.hostName = "tb321fu";
  programs.nano.enable = false;
  programs.fish.enable = true;
  nixpkgs.config.allowUnfree = true;
  nixpkgs.overlays = [
    (final: prev: {
      zen-browser = final.callPackage ../../pkgs/zen/package.nix { };
    })
  ];
  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];
  nix.settings.use-xdg-base-directories = true;

  hardware.enableRedistributableFirmware = true;
  hardware.graphics.enable = true;
  networking.nftables.enable = true;
  networking.firewall.backend = "nftables";
  hardware.bluetooth.enable = true;
  hardware.bluetooth.powerOnBoot = true;

  # Denial's mobile shell handles the hardware power key itself.  In UMBRIEL,
  # let the compositor receive it instead of letting logind power off first;
  # UMBRIEL's XF86PowerOff binding opens Noctalia's session/power panel.
  services.logind.settings.Login.HandlePowerKey = "ignore";

  # Hide Android/vendor partitions from GVfs/UDisks, keep userdata visible.
  services.udev.extraRules = ''
    KERNEL=="sda[0-9]*", SUBSYSTEM=="block", ENV{ID_PART_ENTRY_NAME}!="userdata", ENV{UDISKS_IGNORE}="1"
  '';

  # Denial boosts the Adreno devfreq floor while interacting.
  systemd.services.tb321fu-gpu-devfreq = {
    description = "Allow Denial to raise the Adreno GPU devfreq floor";
    wantedBy = [ "multi-user.target" ];
    after = [ "local-fs.target" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    path = [ pkgs.coreutils ];
    script = ''
      for f in /sys/class/devfreq/3d00000.gpu/*; do
        if [ -f "$f" ]; then chmod a+w "$f"; fi
      done
      echo performance > /sys/class/devfreq/3d00000.gpu/governor 2>/dev/null || true
    '';
  };

  fonts.packages = with pkgs; [
    (pkgs.callPackage ../../pkgs/pingfang { })
    inter
    maple-mono.NL-NF-CN-unhinted
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-cjk-serif
    noto-fonts-color-emoji
    roboto
  ];
  fonts.fontconfig.defaultFonts = {
    sansSerif = [ "Inter" "PingFang SC" "Noto Sans CJK SC" ];
    serif = [ "PingFang SC" "Noto Serif CJK SC" ];
    monospace = [ "Maple Mono NL NF CN" ];
    emoji = [ "Noto Color Emoji" ];
  };

  time.timeZone = "Asia/Shanghai";
  i18n.defaultLocale = "zh_CN.UTF-8";
  i18n.supportedLocales = [
    "en_US.UTF-8/UTF-8"
    "zh_CN.UTF-8/UTF-8"
  ];
  console.keyMap = "us";

  users.users.aohg = {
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
    ];
  };

  environment.systemPackages = with pkgs; [
    xdg-user-dirs
    gsettings-desktop-schemas
    kitty
    fish
    bibata-cursors
    yazi
    fastfetch
    btop
    swayimg
    mpv
    luciole
    splayer-next
    git
    zen-browser
    neovim
    vim
    wev
    gcc
    gnumake
    ripgrep
    fd
    curl
    tree-sitter
    pciutils
    usbutils
  ];
}
