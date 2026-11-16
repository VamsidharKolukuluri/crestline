#!/usr/bin/env bash
# Gives everyday apps plain names, the way macOS does ("Files", not "Dolphin"): in the dock, Launchpad,
# the menu bar and search. The old name stays searchable (it's added to Keywords), and translations
# are left alone. Apple's own app names aren't used. Also adds a few launch flags (e.g. Terminal
# without its toolbar). Safe to run more than once; apps that aren't installed are skipped.
set -euo pipefail

python3 -I - /usr/share/applications <<'PY'
import sys
from pathlib import Path

NAMES = {
    "org.kde.dolphin": "Files",
    "org.kde.konsole": "Terminal",
    "org.kde.discover": "App Store",
    "org.kde.spectacle": "Screenshot",
    "org.kde.kcalc": "Calculator",
    "org.kde.kwrite": "Text Editor",
    "org.kde.kate": "Code Editor",
    "org.kde.gwenview": "Image Viewer",
    "org.kde.okular": "Document Viewer",
    "org.kde.elisa": "Music",
    "org.kde.dragonplayer": "Video Player",
    "org.kde.haruna": "Video Player",
    "org.kde.kamoso": "Camera",
    "org.kde.ark": "Archive Manager",
    "org.kde.filelight": "Disk Usage",
    "org.kde.partitionmanager": "Disks",
    "org.kde.kcharselect": "Characters",
    "org.kde.plasma.emojier": "Emoji",
    "org.kde.kinfocenter": "System Info",
    "org.kde.kwalletmanager": "Passwords",
    "org.kde.khelpcenter": "Help",
    "org.kde.kfind": "Find Files",
    "org.kde.krdc": "Remote Desktop",
    "org.kde.kolourpaint": "Paint",
    "org.kde.kmail2": "Mail",
    "org.kde.korganizer": "Calendar",
    "org.kde.kaddressbook": "Contacts",
    "org.kde.skanpage": "Scanner",
    "org.kde.kclock": "Clock",
    "org.kde.kweather": "Weather",
    "org.kde.akregator": "News",
    "org.kde.kmahjongg": "Mahjongg",
    "org.kde.kmines": "Mines",
    "org.kde.kpat": "Solitaire",
    "org.kde.krfb": "Screen Sharing",
    "org.kde.ktorrent": "Torrents",
    "org.kde.kleopatra": "Encryption Keys",
    "org.kde.k3b": "Disc Burner",
    "org.kde.plasma-systemmonitor": "System Monitor",
}
MARK = "X-Crestline-OriginalName="

apps = Path(sys.argv[1])
renamed = 0
for app_id, name in NAMES.items():
    path = apps / f"{app_id}.desktop"
    if not path.is_file():
        continue
    lines = path.read_text().splitlines()
    if any(l.startswith(MARK) for l in lines):
        continue  # already done
    # Only the [Desktop Entry] group; actions ([Desktop Action ...]) have their own Name keys.
    start = lines.index("[Desktop Entry]")
    end = next((i for i in range(start + 1, len(lines)) if lines[i].startswith("[")), len(lines))
    before, group, tail = lines[:start + 1], lines[start + 1:end], lines[end:]
    original = next(l.split("=", 1)[1] for l in group if l.startswith("Name="))
    out, has_keywords = list(before), False
    for l in group:
        if l.startswith("Name="):
            l = f"Name={name}"
        elif l.startswith("Name[en"):  # English variants would override the new name
            continue
        elif l.startswith("Keywords="):
            l = l.rstrip(";") + f";{original};"
            has_keywords = True
        out.append(l)
    if not has_keywords:
        out.append(f"Keywords={original};")
    out.append(MARK + original)
    path.write_text("\n".join(out + tail) + "\n")
    renamed += 1
print(f"==> Plain app names: {renamed} renamed")

# Gwenview's hidden importer entry claims the window class "gwenview", so the task manager (and with
# it the menu bar and dock) took every Image Viewer window for "Gwenview Importer". Its own binary
# is gwenview_importer.
importer = apps / "org.kde.gwenview_importer.desktop"
if importer.is_file():
    text = importer.read_text()
    if "\nStartupWMClass=gwenview\n" in text:
        importer.write_text(text.replace("\nStartupWMClass=gwenview\n", "\nStartupWMClass=gwenview_importer\n"))
        print("==> Gwenview Importer: window class corrected")

# Launch flags, so apps open looking like their macOS counterparts. Every Exec line (the app and its
# actions, e.g. New Window) gets the flag once.
FLAGS = {
    # Terminal: no toolbar. Its toolbars are also removed from Konsole's own toolbar files in
    # /usr/share/kxmlgui5/konsole, which covers plain `konsole` launches too; this flag is the fallback
    # for when a Konsole update outdates those copies.
    "org.kde.konsole": "--hide-toolbars",
}
for app_id, flag in FLAGS.items():
    path = apps / f"{app_id}.desktop"
    if not path.is_file():
        continue
    lines = path.read_text().splitlines()
    changed = False
    for i, l in enumerate(lines):
        if l.startswith("Exec=") and flag not in l:
            command, _, rest = l[len("Exec="):].partition(" ")
            lines[i] = f"Exec={command} {flag}" + (f" {rest}" if rest else "")
            changed = True
    if changed:
        path.write_text("\n".join(lines) + "\n")
        print(f"==> {app_id}: {flag}")
PY

# The app switcher (Cmd+Tab) labels each app with its name, as macOS does, not its window's title.
# KWin's switcher model only gives the window's class ("org.kde.dolphin"), so a map from class to
# the (renamed) launcher name is generated here for the switcher's QML to read.
python3 - <<'PY'
import configparser, json, pathlib
names = {}
for path in sorted(pathlib.Path("/usr/share/applications").glob("*.desktop")):
    parser = configparser.RawConfigParser(strict=False, interpolation=None)
    parser.optionxform = str
    try:
        parser.read(path, encoding="utf-8")
        entry = parser["Desktop Entry"]
    except Exception:
        continue
    name = entry.get("Name")
    if not name or entry.get("Type", "Application") != "Application":
        continue
    keys = {path.stem.lower()}
    if entry.get("StartupWMClass"):
        keys.add(entry["StartupWMClass"].lower())
    # The name before Crestline renamed it ("Dolphin"), which KDE apps still append to their
    # window titles ("Home — Dolphin"): the switcher's fallback when it has no window class.
    if entry.get("X-Crestline-OriginalName"):
        keys.add(entry["X-Crestline-OriginalName"].lower())
    for key in keys:
        names.setdefault(key, name)
out = pathlib.Path("/usr/share/kwin/tabbox/crestline/contents/ui/appnames.js")
out.write_text("// Generated by rename-apps.sh: window class -> app name, for the switcher's labels.\n"
               "var names = " + json.dumps(names, ensure_ascii=False, indent=0, sort_keys=True) + ";\n")
print(f"==> Switcher app names: {len(names)}")
PY
