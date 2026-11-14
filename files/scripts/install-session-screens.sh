#!/usr/bin/env bash
# macOS-style session screens, in Plasma's desktop shell package:
# - Shut Down / Restart / Log Out ask with a small alert card
#   (files/system/usr/share/crestline/logout/LogoutControls.qml) over a lightly dimmed desktop,
#   instead of a full-screen dark page.
# - The lock screen's password field is a translucent pill with a round unlock button beside it.
#   Only their looks change; typing, unlocking and everything else stay Plasma's.
# Each Plasma file is checked against the version this was written for. If an update changed one,
# that screen stays KDE's (with a warning in the build log) rather than risking a broken one.
set -euo pipefail

shell=/usr/share/plasma/shells/org.kde.plasma.desktop/contents
crestline_qml=/usr/share/crestline/logout

# --- Shut Down / Restart / Log Out
if sha256sum --check --status <<SUMS
6ed15b0ea18d118e8862ad0fd01038ab62afc41d96946fff2075dfd8f656d201  $shell/logout/LogoutControls.qml
3f9d6449c070a2dd29db40288255bac78951124f40fac2da71aa8f3956a79110  $shell/logout/Logout.qml
SUMS
then
  install -m 644 "$crestline_qml/LogoutControls.qml" "$shell/logout/LogoutControls.qml"
  # macOS barely dims the screen behind its alerts; Plasma's backdrop is 85% black.
  sed -i 's/^        opacity: 0\.85$/        opacity: 0.3 \/\/ Crestline: a light dim behind the alert/' "$shell/logout/Logout.qml"
  grep -q 'opacity: 0.3 // Crestline' "$shell/logout/Logout.qml"
  echo "==> Logout prompt installed"
else
  echo "WARNING: Plasma's logout prompt changed; keeping KDE's. Update $crestline_qml/LogoutControls.qml," \
    "the backdrop patch and the checksums in install-session-screens.sh." >&2
fi
rm -rf "$crestline_qml" # only needed here

# --- Lock screen
if echo "487ce6e0c5903bb11a7b92ffb2470ad48503c7850a2da9d406edead37c898707  $shell/lockscreen/MainBlock.qml" \
    | sha256sum --check --status; then
  python3 - "$shell/lockscreen/MainBlock.qml" <<'PY'
import sys
path = sys.argv[1]
src = open(path).read()
patches = [  # (exact text, replacement)
    ('''            focus: true

            // In Qt this is implicitly active''',
     '''            focus: true

            // Crestline: a translucent pill with white text, like macOS's lock screen
            implicitHeight: 32
            leftPadding: 14
            color: "white"
            placeholderTextColor: Qt.rgba(1, 1, 1, 0.6)
            Kirigami.Theme.inherit: false
            Kirigami.Theme.textColor: "white" // the show-password eye
            background: Rectangle {
                radius: height / 2
                color: Qt.rgba(1, 1, 1, 0.18)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, passwordBox.activeFocus ? 0.5 : 0.28)
            }

            // In Qt this is implicitly active'''),
    ('''            icon.name: LayoutMirroring.enabled ? "go-previous" : "go-next"
''',
     '''            icon.name: LayoutMirroring.enabled ? "go-previous" : "go-next"
            // Crestline: a round translucent button to match the field
            icon.color: "white"
            background: Rectangle {
                radius: width / 2
                color: Qt.rgba(1, 1, 1, loginButton.hovered || loginButton.activeFocus ? 0.3 : 0.18)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.28)
            }
'''),
]
for old, new in patches:
    if src.count(old) != 1:
        sys.exit("install-session-screens.sh: lock screen anchor not found once in MainBlock.qml:\n" + old)
    src = src.replace(old, new)
open(path, "w").write(src)
PY
  echo "==> Lock screen styled"
else
  echo "WARNING: Plasma's lock screen changed; keeping KDE's password field. Update the patch and checksum" \
    "in install-session-screens.sh." >&2
fi
