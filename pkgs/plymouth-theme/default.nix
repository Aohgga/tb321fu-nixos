# NixOS boot splash matching the NixOS snowflake .splash frame embedded in
# the UKIs.  Adapted from aohg-nixos's dinit Plymouth theme; the spinner is
# retained as the only "still booting" indicator.
{ pkgs }:

pkgs.runCommand "tb321fu-plymouth-theme" {
  nativeBuildInputs = [ pkgs.imagemagick ];
} ''
  theme=$out/share/plymouth/themes/tb321fu
  spinner=${pkgs.plymouth}/share/plymouth/themes/spinner
  mkdir -p $theme
  cp $spinner/*.png $theme/
  rm -f $theme/watermark.png $theme/animation-*.png
  convert ${pkgs.nixos-icons}/share/icons/hicolor/1024x1024/apps/nix-snowflake-white.png \
    -resize 220x220 $theme/watermark.png

  i=0
  for f in $spinner/animation-*.png; do
    i=$((i + 1))
    [ $((i % 3)) -eq 1 ] || continue
    cp "$f" "$theme/startup-animation-$(printf '%04d' $i).png"
  done
  for n in 1 2 3; do
    cp $spinner/animation-0036.png "$theme/startup-animation-$(printf '%04d' $((100 + n))).png"
  done
  for f in "$theme"/*.png; do
    convert "$f" -strip "$f.tmp"
    mv "$f.tmp" "$f"
  done
  cat > $theme/tb321fu.plymouth <<EOF
[Plymouth Theme]
Name=TB321FU
Description=NixOS splash (matches the UKI .splash)
ModuleName=two-step

[two-step]
Font=DejaVu Sans 12
TitleFont=DejaVu Sans 30
ImageDir=$theme
WatermarkHorizontalAlignment=.5
WatermarkVerticalAlignment=.5
HorizontalAlignment=.5
VerticalAlignment=.66
Transition=none
TransitionDuration=0.0
BackgroundStartColor=0x000000
BackgroundEndColor=0x000000
ProgressBarBackgroundColor=0x303030
ProgressBarForegroundColor=0xffffff
MessageBelowAnimation=true

[boot-up]
UseEndAnimation=false
UseFirmwareBackground=false

[shutdown]
UseEndAnimation=false
UseFirmwareBackground=false

[reboot]
UseEndAnimation=false
UseFirmwareBackground=false
EOF
''
