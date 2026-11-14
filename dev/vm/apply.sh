#!/usr/bin/env bash
# Copies this repo into the running dev VM, applies Crestline and logs the desktop out and back in.
# Run again after every change to see it. SKIP_SYSTEM=1 skips the system-wide install step;
# SKIP_GLASS=1 / SKIP_APPS=1 / SKIP_KLASSY=1 / SKIP_NOTIFICATIONS=1 skip rebuilding the glass effect /
# dock and Launchpad / Klassy / notification banners.
set -euo pipefail
cd "$(dirname "$0")"
source ./common.sh
repo="$(cd ../.. && pwd)"

echo "==> Copying project into the VM"
COPYFILE_DISABLE=1 tar --no-xattrs -C "$repo" --exclude .git --exclude dev -czf - . | vm_ssh 'rm -rf ~/crestline && mkdir ~/crestline && tar -xzf - -C ~/crestline'

if [[ "${SKIP_SYSTEM:-0}" != 1 ]]; then
  echo "==> Applying Crestline"
  vm_ssh "cd ~/crestline && sudo SKIP_GLASS=${SKIP_GLASS:-0} SKIP_APPS=${SKIP_APPS:-0} SKIP_KLASSY=${SKIP_KLASSY:-0} SKIP_NOTIFICATIONS=${SKIP_NOTIFICATIONS:-0} ./scripts/try-on-fedora.sh"
fi

# Ending the session also ends this SSH connection, so the log-out, settings reset and log-in
# run as a transient system service inside the VM.
reset=""
if [[ "${RESET_LAYOUT:-1}" == 1 ]]; then
  # Forget the user's desktop settings so the Crestline defaults and layout apply fresh.
  reset='rm -rf /home/crest/.config/kdedefaults /home/crest/.config/plasma-org.kde.plasma.desktop-appletsrc \
    /home/crest/.config/plasmashellrc /home/crest/.config/kdeglobals /home/crest/.config/kwinrc \
    /home/crest/.config/krunnerrc /home/crest/.config/kglobalshortcutsrc /home/crest/.config/plasmarc \
    /home/crest/.config/ksplashrc /home/crest/.config/Crestline /home/crest/.config/crestlinerc /home/crest/.config/klassy /home/crest/.cache/plasma* /home/crest/.cache/ksycoca6* /home/crest/.cache/icon-cache.kcache;'
fi

echo "==> Logging the desktop out and back in"
vm_ssh "sudo systemd-run --quiet --collect --unit=crestline-relogin-\$RANDOM bash -c '
  systemctl stop plasmalogin
  pkill -u crest -x plasmashell; pkill -u crest -x kwin_wayland; loginctl terminate-user crest
  # Wait for the desktop to exit (SSH logins as crest may come and go, so do not wait on the user).
  while pgrep -u crest -x plasmashell >/dev/null || pgrep -u crest -x kwin_wayland >/dev/null; do sleep 1; done
  $reset
  # What a new user gets from /etc/skel (the VM user was created before these existed).
  for f in kglobalshortcutsrc plasma-org.kde.plasma.desktop-appletsrc; do
    [ -e /home/crest/.config/\$f ] || install -D -o crest -g crest -m 600 /etc/skel/.config/\$f /home/crest/.config/\$f
  done
  systemctl start plasmalogin
'"

# Wait until the new desktop has been up for a few seconds.
sleep 5
for _ in $(seq 1 60); do
  if vm_ssh 'pid=$(pgrep -nx plasmashell) && [ $(( $(date +%s) - $(stat -c %Y /proc/$pid) )) -gt 12 ]' 2>/dev/null; then
    echo "==> Done. Take a look: dev/vm/screenshot.sh"
    exit 0
  fi
  sleep 3
done
echo "The desktop didn't come back within 3 minutes; check 'journalctl --user' in the VM." >&2
exit 1
