#!/usr/bin/env bash
# Mission Control (KWin's Overview, Grid and Present Windows) names each window by its title alone,
# "Home" rather than "Home — Dolphin", the way the title bar and Cmd+Tab already do. Qt appends the
# app's name to every window title; this strips it in the thumbnail caption.
# Patches the window-thumbnail delegate of KWin's shared effects QML. The files are checked against
# the version this was written for; if a KWin update changed them, Mission Control stays KDE's with
# a warning in the build log.
set -euo pipefail

dir=/usr/lib64/qt6/qml/org/kde/kwin/private/effects
delegate=$dir/WindowHeapDelegate.qml

if ! sha256sum --check --status <<SUMS
4c84fc5abce3fa312c986efa33428f3073a8c907109364a68ca4ace8f31c8168  $delegate
81e09cdc401c4f03c27c554aa7c10ebb15222c55ad68dff3b37602b0d23b4865  $dir/qmldir
SUMS
then
  echo "WARNING: KWin's window-overview QML changed; keeping KDE's. Update the patch and checksums in install-mission-control.sh." >&2
  exit 0
fi

# The module's qmldir tells Qt to prefer the copies compiled into the plugin, so the files on disk
# are never read. Without that line Qt loads the files here, patched.
sed -i '/^prefer :\/qt\/qml\/org\/kde\/kwin\/private\/effects\/$/d' "$dir/qmldir"
if grep -q '^prefer ' "$dir/qmldir"; then
  echo "install-mission-control.sh: the prefer line is still in $dir/qmldir" >&2
  exit 1
fi

python3 - "$delegate" <<'PY'
import sys
path = sys.argv[1]
src = open(path).read()
old = '''                text: thumb.window.caption
'''
new = '''                // Crestline: the title without the app name Qt appends ("Home", not "Home — Dolphin"),
                // as in the title bar and Cmd+Tab: the last " — " part goes if it's short enough to be a name.
                text: {
                    const caption = thumb.window.caption;
                    const i = caption.lastIndexOf(" \\u2014 ");
                    return (i > 0 && caption.length - i - 3 <= 40) ? caption.substring(0, i) : caption;
                }
'''
if src.count(old) != 1:
    sys.exit("install-mission-control.sh: caption anchor not found once in WindowHeapDelegate.qml")
open(path, "w").write(src.replace(old, new))
PY
echo "==> Mission Control titles styled"
