#!/usr/bin/env bash
# The clock's calendar, macOS-style: today is a filled circle in the accent colour with a white
# number, and the chosen or hovered day a soft grey circle, instead of Plasma's grey squares.
# Months and years get a pill, since their names are wider than they are tall.
# Patches the day cell of Plasma's shared calendar QML (used by the clock's popup). The file is
# checked against the version this was written for; if a Plasma update changed it, the calendar
# stays KDE's with a warning in the build log.
set -euo pipefail

dir=/usr/lib64/qt6/qml/org/kde/plasma/workspace/calendar
cell=$dir/DayDelegate.qml

# DayDelegate.qml as shipped by plasma-workspace 6.8.2 and 6.8.3 (6.8.3 only changed how a date is
# built; the patched parts are the same).
cell_sha256="$(sha256sum "$cell" | cut -d' ' -f1)"
case "$cell_sha256" in
  7f5cbcffe5d8836c945fcbaf0cf3af61b67a2a9e88dbd001e68befee2017d5c6) ;; # 6.8.2
  0ba98ec7592911cbad2f3468d2137b8fe153bdd0bb04887683b84a0250a353ae) ;; # 6.8.3
  *) cell_sha256="" ;;
esac
if [[ -z "$cell_sha256" ]] || ! echo "fd866af8533181d19ea9006a8ad11b64e48dde25a680fe1f7519514e904c76a6  $dir/qmldir" | sha256sum --check --status; then
  echo "WARNING: Plasma's calendar module changed; keeping KDE's. Update the patch and checksums in install-calendar.sh." >&2
  exit 0
fi

# The module's qmldir tells Qt to prefer the copies of these files compiled into the plugin, so the
# ones on disk are never read. Without that line Qt loads the files here, patched.
sed -i '/^prefer :\/qt\/qml\/org\/kde\/plasma\/workspace\/calendar\/$/d' "$dir/qmldir"
if grep -q '^prefer ' "$dir/qmldir"; then
  echo "install-calendar.sh: the prefer line is still in $dir/qmldir" >&2
  exit 1
fi

python3 - "$cell" <<'PY'
import sys
path = sys.argv[1]
src = open(path).read()
patches = [  # (exact text, replacement)
    ('''        sourceComponent: PlasmaExtras.Highlight {
            hovered: true
            opacity: {
                if (dayStyle.today) {
                    return 1;
                } else if (dayStyle.selected) {
                    return 0.6;
                } else if (dayStyle.hovered) {
                    return 0.3;
                } else if (dayStyle.activeFocus) {
                    return 0.1;
                }
                return 0;
            }
        }''',
     '''        // Crestline: today is a filled circle in the accent colour, as in macOS's calendar; the chosen
        // or hovered day a soft grey one. Months and years, being wide, get a pill.
        sourceComponent: Item {
            Rectangle {
                readonly property bool day: dayStyle.dateMatchingPrecision === PlasmaCalendar.Calendar.MatchYearMonthAndDay
                anchors.centerIn: parent
                width: day ? height : parent.width * 0.8
                height: day ? Math.min(parent.width, parent.height) * 0.8 : parent.height * 0.5
                radius: height / 2
                color: dayStyle.today ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor
                opacity: {
                    if (dayStyle.today) {
                        return 1;
                    } else if (dayStyle.selected) {
                        return 0.14;
                    } else if (dayStyle.hovered) {
                        return 0.08;
                    } else if (dayStyle.activeFocus) {
                        return 0.05;
                    }
                    return 0;
                }
            }
        }'''),
    ('''            opacity: dayStyle.isCurrent ? 1.0 : 0.5
''',
     '''            opacity: dayStyle.isCurrent ? 1.0 : 0.5
            color: dayStyle.today ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor // Crestline: white on today's circle
'''),
]
for old, new in patches:
    if src.count(old) != 1:
        sys.exit("install-calendar.sh: anchor not found once in DayDelegate.qml:\n" + old)
    src = src.replace(old, new)
open(path, "w").write(src)
PY
echo "==> Calendar styled"
