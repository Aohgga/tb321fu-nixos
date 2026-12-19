{ lib, pkgs, ... }:
let
  # The armada tree overlays TB321FU's ALSA UCM setup on the upstream
  # alsa-ucm-conf. Rebuilding alsa-lib/alsa-ucm-conf through an overlay would
  # change the hash of every audio package; combine the trees in a standalone
  # directory and point ALSA_UCM_CONFIG_DIR at it.
  ucm = pkgs.runCommand "tb321fu-alsa-ucm" { } ''
    mkdir -p $out
    cp -a ${pkgs.alsa-ucm-conf}/share/alsa/ucm2/. $out/
    chmod -R u+w $out
    cp -a ${../../resources/hardware/ucm}/. $out/
  '';

  wireplumberConfig = pkgs.writeTextDir
    "share/wireplumber/wireplumber.conf.d/51-lenovo-tb321fu-alsa.conf"
    (builtins.readFile ../../resources/hardware/wireplumber/51-lenovo-tb321fu-alsa.conf);
in
{
  # Audio: TB321FU UCM and PipeWire/WirePlumber buffer tuning.
  # ACP looks up the UCM profile by the ALSA CardLongName
  # (lenovo-LenovoLegionY7002025TB321FU); keep the long-name alias beside the
  # short-name file in resources/hardware/ucm/conf.d/sm8650.
  environment.sessionVariables.ALSA_CONFIG_UCM2 = "${ucm}";
  systemd.user.services.wireplumber.environment.ALSA_CONFIG_UCM2 = "${ucm}";
  services.pipewire.wireplumber.configPackages = [ wireplumberConfig ];

  # Touchscreen, camera DMA-heap and backlight rules.
  services.udev.extraRules = lib.concatStringsSep "\n" [
    (builtins.readFile ../../resources/hardware/udev/90-lenovo-tb321fu-touch.rules)
    (builtins.readFile ../../resources/hardware/udev/70-dma-heap-uaccess.rules)
    ''
      ACTION=="add", SUBSYSTEM=="backlight", KERNEL=="ktz8866-backlight", RUN+="${pkgs.coreutils}/bin/chown root:video /sys/class/backlight/%k/brightness"
      ACTION=="add", SUBSYSTEM=="backlight", KERNEL=="ktz8866-backlight", RUN+="${pkgs.coreutils}/bin/chmod 0664 /sys/class/backlight/%k/brightness"
    ''
  ];
}
