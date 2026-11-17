#!/usr/bin/env bash
# Applies the Crestline look to a regular Fedora KDE install (e.g. an arm64 VM in UTM on a Mac),
# so you can iterate on the design without waiting for an image build.
# Usage (inside the VM, from the repo root):  sudo ./scripts/try-on-fedora.sh
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
  echo "Run with sudo." >&2
  exit 1
fi

repo="$(cd "$(dirname "$0")/.." && pwd)"

dnf install -y plymouth-plugin-script rsms-inter-fonts jetbrains-mono-fonts librsvg2-tools curl tar
cp -rv "$repo/files/system/." /

# The prebuilt COPR package lags behind Fedora's KWin, so build the glass effect locally instead.
if rpm -q kwin-effects-glass >/dev/null 2>&1; then
  dnf remove -y kwin-effects-glass
fi
if [[ "${SKIP_GLASS:-0}" != 1 ]]; then
  KEEP_BUILD_DEPS=1 bash "$repo/files/scripts/build-glass.sh"
fi
if [[ "${SKIP_KLASSY:-0}" != 1 ]]; then
  KEEP_BUILD_DEPS=1 bash "$repo/files/scripts/build-klassy.sh"
fi
if [[ "${SKIP_APPS:-0}" != 1 ]]; then
  KEEP_BUILD_DEPS=1 bash "$repo/files/scripts/build-apps.sh"
fi
if [[ "${SKIP_NOTIFICATIONS:-0}" != 1 ]]; then
  KEEP_BUILD_DEPS=1 bash "$repo/files/scripts/build-notifications.sh"
fi

bash "$repo/files/scripts/install-themes.sh"
bash "$repo/files/scripts/install-session-screens.sh"
bash "$repo/files/scripts/install-calendar.sh"
bash "$repo/files/scripts/install-mission-control.sh"
bash "$repo/files/scripts/rename-apps.sh"
bash "$repo/files/scripts/render-branding.sh"
bash "$repo/files/scripts/build-cursors.sh"

# Tiles for Flatpak apps, now and whenever Flatpak apps change.
systemctl daemon-reload
systemctl enable --now crestline-app-tiles.path
systemctl start crestline-app-tiles.service

# Rebuilds the initramfs with the Crestline boot splash (takes a minute).
plymouth-set-default-theme -R crestline

cat <<'EOF'

Done. To apply the layout to your user:
  1. Log out and back in, or
  2. System Settings > Colors & Themes > Global Theme > Crestline
     (tick "Use desktop layout from theme") > Apply
Reboot to see the boot splash.
EOF
