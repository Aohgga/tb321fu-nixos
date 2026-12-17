# Denial v0.7.3 reads auto-rotation (and light/proximity) from Phonewave's
# steinerd D-Bus API.  This tablet's sensor stack is exposed through the
# custom TB321FU iio-sensor-proxy; bridge the two.
{ pkgs }:

let
  python = pkgs.python3.withPackages (ps: [ ps."dbus-next" ]);
  script = pkgs.writeScriptBin "tb321fu-steinerd-bridge" ''
    #!${python}/bin/python3
    ${builtins.readFile ./bridge.py}
  '';
in

pkgs.symlinkJoin {
  name = "tb321fu-steinerd-bridge";
  paths = [ script ];
  postBuild = ''
    install -Dm644 ${./org.steinerd.conf} \
      $out/share/dbus-1/system.d/org.steinerd.conf
  '';
}
