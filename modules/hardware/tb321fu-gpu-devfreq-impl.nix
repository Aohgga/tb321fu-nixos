{ pkgs, ... }:
{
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
}
