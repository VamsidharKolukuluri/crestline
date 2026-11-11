#!/usr/bin/env bash
# Installs the parts of the WhiteSur KDE theme Crestline uses (Plasma styles, colours, window
# decorations) into /usr/share. Icons are Crestline's own on top of Breeze, so WhiteSur's icons aren't installed.
# Used both by the BlueBuild image build and by scripts/try-on-fedora.sh.
set -euo pipefail

# Pinned commits, so every build gets the same theme; bump deliberately after checking the result.
KDE_THEME_REF="${KDE_THEME_REF:-cf4df59ce91004f7ea39358b1b8ff917d5c329f7}"  # 2026-08-07

workdir="$(mktemp -d)"
trap 'rm -rf "$workdir"' EXIT

fetch() { # fetch <repo> <ref> -> extracts into $workdir/<repo>
  mkdir -p "$workdir/$1"
  curl -fsSL "https://github.com/vinceliuice/$1/archive/$2.tar.gz" \
    | tar -xz -C "$workdir/$1" --strip-components=1
}

echo "==> Installing WhiteSur KDE theme ($KDE_THEME_REF)"
fetch WhiteSur-kde "$KDE_THEME_REF"
(cd "$workdir/WhiteSur-kde" && ./install.sh)

# WhiteSur's wallpapers recreate Apple's Big Sur artwork, and its global themes preview that look;
# Crestline has its own of both. Its Plasma styles name that wallpaper as their default, so point them
# at Crestline's.
find /usr/share/wallpapers -maxdepth 1 -name 'WhiteSur*' -exec rm -rf {} +
find /usr/share/plasma/look-and-feel -maxdepth 1 -name 'com.github.vinceliuice.WhiteSur*' -exec rm -rf {} +
# Windows are drawn by Klassy (build-klassy.sh); WhiteSur's window decorations imitate Apple's and go unused.
find /usr/share/aurorae/themes -maxdepth 1 -name 'WhiteSur*' -exec rm -rf {} +
for f in /usr/share/plasma/desktoptheme/WhiteSur*/metadata.desktop /usr/share/plasma/desktoptheme/WhiteSur*/plasmarc; do
  [[ -f "$f" ]] && sed -i 's/^defaultWallpaperTheme=.*/defaultWallpaperTheme=Crestline/' "$f"
done

# Fail loudly if the installers put things somewhere other than /usr/share
# (e.g. into root's home), since the defaults in look-and-feel depend on these names.
missing=0
for path in \
  /usr/share/plasma/desktoptheme/WhiteSur-alt \
  /usr/share/plasma/desktoptheme/WhiteSur-dark \
  /usr/share/color-schemes/WhiteSurLiquid.colors \
  /usr/share/color-schemes/WhiteSurDark.colors; do
  if [[ ! -e "$path" ]]; then
    echo "MISSING: $path" >&2
    missing=1
  fi
done

if (( missing )); then
  echo "Installed theme files found:" >&2
  ls -d /usr/share/color-schemes/WhiteSur* /usr/share/plasma/desktoptheme/WhiteSur* \
    /usr/share/aurorae/themes/WhiteSur* /usr/share/icons/WhiteSur* "$HOME"/.local/share/* 2>/dev/null >&2 || true
  exit 1
fi

echo "==> Themes installed"
