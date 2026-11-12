#!/usr/bin/env bash
# Renders the SVG brand sources to the PNGs Plymouth and Plasma need.
# Runs after the files module has copied files/system onto /.
set -euo pipefail

src=/usr/share/crestline/branding
walls=/usr/share/wallpapers/Crestline/contents

mkdir -p "$walls/images" "$walls/images_dark"
for size in 3840x2160 2560x1440 1920x1080; do
  w="${size%x*}"
  h="${size#*x}"
  rsvg-convert -w "$w" -h "$h" "$src/wallpaper-light.svg" -o "$walls/images/$size.png"
  rsvg-convert -w "$w" -h "$h" "$src/wallpaper-dark.svg" -o "$walls/images_dark/$size.png"
done
cp "$walls/images/1920x1080.png" "$walls/screenshot.png"

# More scenes for the wallpaper picker (one image each).
for scene in dusk glacier graphite; do
  pack="/usr/share/wallpapers/Crestline${scene^}/contents"
  mkdir -p "$pack/images"
  for size in 3840x2160 2560x1440 1920x1080; do
    rsvg-convert -w "${size%x*}" -h "${size#*x}" "$src/wallpaper-$scene.svg" -o "$pack/images/$size.png"
  done
  cp "$pack/images/1920x1080.png" "$pack/screenshot.png"
done

rsvg-convert -w 128 -h 128 /usr/share/pixmaps/crestline-logo.svg \
  -o /usr/share/plymouth/themes/crestline/logo.png

# Crestline tiles for every installed app without a hand-made icon.
python3 /usr/libexec/crestline/generate-app-tiles.py
gtk-update-icon-cache -f -q /usr/share/icons/Crestline

# Login screen: Fedora's vendor defaults point at its own wallpaper; point them at Crestline's.
if [[ -f /usr/lib/plasmalogin/defaults.conf ]]; then
  sed -i 's#/usr/share/wallpapers/Fedora/#/usr/share/wallpapers/Crestline/#g' /usr/lib/plasmalogin/defaults.conf
fi

echo "==> Branding rendered"
