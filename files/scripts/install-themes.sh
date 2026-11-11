#!/usr/bin/env bash
# Installs the WhiteSur KDE and icon themes into /usr/share.
# Used both by the BlueBuild image build and by scripts/try-on-fedora.sh.
set -euo pipefail

# Pin these to a commit SHA once the look is settled, so builds are reproducible.
KDE_THEME_REF="${KDE_THEME_REF:-master}"
ICON_THEME_REF="${ICON_THEME_REF:-master}"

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

echo "==> Installing WhiteSur icon theme ($ICON_THEME_REF)"
fetch WhiteSur-icon-theme "$ICON_THEME_REF"
(cd "$workdir/WhiteSur-icon-theme" && ./install.sh -d /usr/share/icons)

# Drop Apple-logo "start-here" icons: Crestline ships its own logo instead.
find /usr/share/icons/WhiteSur* -name 'start-here*' -delete 2>/dev/null || true

# Fail loudly if the installers put things somewhere other than /usr/share
# (e.g. into root's home), since the defaults in look-and-feel depend on these names.
missing=0
for path in \
  /usr/share/color-schemes/WhiteSurLiquid.colors \
  /usr/share/plasma/desktoptheme/WhiteSur-alt \
  /usr/share/plasma/desktoptheme/WhiteSur-dark \
  /usr/share/color-schemes/WhiteSurDark.colors \
  /usr/share/aurorae/themes/WhiteSur-dark \
  /usr/share/aurorae/themes/WhiteSur \
  /usr/share/icons/WhiteSur; do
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
