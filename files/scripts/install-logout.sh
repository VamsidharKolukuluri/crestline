#!/usr/bin/env bash
# Gives the Shut Down / Restart / Log Out prompt Crestline's macOS-style alert
# (files/system/usr/share/crestline/logout/LogoutControls.qml) and a lighter backdrop, in place of
# Plasma's full-screen dark page. Both Plasma files are checked against the versions this was written
# for; if a Plasma update changed them, KDE's prompt stays (with a warning in the build log) rather
# than risking a broken one.
set -euo pipefail

dir=/usr/share/plasma/shells/org.kde.plasma.desktop/contents/logout
crestline_qml=/usr/share/crestline/logout

if ! sha256sum --check --status <<SUMS
6ed15b0ea18d118e8862ad0fd01038ab62afc41d96946fff2075dfd8f656d201  $dir/LogoutControls.qml
3f9d6449c070a2dd29db40288255bac78951124f40fac2da71aa8f3956a79110  $dir/Logout.qml
SUMS
then
  echo "WARNING: Plasma's logout prompt changed; keeping KDE's. Update $crestline_qml/LogoutControls.qml," \
    "Logout.qml's backdrop patch and the checksums in install-logout.sh." >&2
  rm -rf "$crestline_qml"
  exit 0
fi

install -m 644 "$crestline_qml/LogoutControls.qml" "$dir/LogoutControls.qml"
# macOS barely dims the screen behind its alerts; Plasma's backdrop is 85% black.
sed -i 's/^        opacity: 0\.85$/        opacity: 0.3 \/\/ Crestline: a light dim behind the alert/' "$dir/Logout.qml"
grep -q 'opacity: 0.3 // Crestline' "$dir/Logout.qml"
rm -rf "$crestline_qml" # only needed here

echo "==> Logout prompt installed"
