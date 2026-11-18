#!/usr/bin/env python3
"""Gives every installed app a Crestline icon tile.

For each app that Crestline has no hand-made icon for, take the app's own artwork and place it on a
Crestline rounded-square tile, written as an SVG into the Crestline icon theme. The artwork stays the
app's own; only the frame is Crestline's, which gives every icon the same shape. (KDE prefers SVG icons
across inherited themes, so PNG tiles lost to Breeze's SVGs.)

Two modes:
  generate-app-tiles.py            apps in /usr/share/applications -> /usr/share/icons/Crestline
                                   (run while building the image)
  generate-app-tiles.py --flatpak  system Flatpak apps -> /usr/local/share/icons/Crestline (writable on
                                   Fedora Atomic; KDE merges it into the Crestline theme). Removes tiles
                                   of apps that are no longer installed. Run by crestline-app-tiles.path
                                   whenever Flatpak apps change.

Run as root. Needs rsvg-convert.
"""

import argparse
import base64
import configparser
import glob
import os
import subprocess
import sys
import tempfile

SYSTEM_THEME = "/usr/share/icons/Crestline"
FLATPAK_THEME = "/usr/local/share/icons/Crestline"
FLATPAK_EXPORTS = "/var/lib/flatpak/exports/share"
ART_SIZE = 256  # the app artwork is embedded as a PNG this size
MARKER = "<!-- crestline: generated tile -->"

# Tile: a soft white rounded square filling the icon, the app's art at 62% in the middle. The
# shape is macOS 26's icon tile: continuous corners at 22.37% of the side, no margin, no edge
# (dev/icons/squircle.py prints this path; keep the two in step).
TILE_PATH = (
    "M 22.907 0 L 41.093 0 c 8.018 0 12.027 0 15.09 1.56 a 14.317 14.317 0 0 1 6.257 6.257 "
    "c 1.56 3.063 1.56 7.072 1.56 15.09 L 64 41.093 c 0 8.018 0 12.027 -1.56 15.09 "
    "a 14.317 14.317 0 0 1 -6.257 6.257 c -3.063 1.56 -7.072 1.56 -15.09 1.56 L 22.907 64 "
    "c -8.018 0 -12.027 0 -15.09 -1.56 a 14.317 14.317 0 0 1 -6.257 -6.257 "
    "c -1.56 -3.063 -1.56 -7.072 -1.56 -15.09 L 0 22.907 c 0 -8.018 0 -12.027 1.56 -15.09 "
    "a 14.317 14.317 0 0 1 6.257 -6.257 c 3.063 -1.56 7.072 -1.56 15.09 -1.56 Z"
)
TILE = MARKER + """
<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" viewBox="0 0 64 64" width="64" height="64">
  <defs>
    <linearGradient id="t" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#ffffff"/>
      <stop offset="1" stop-color="#e6e9f3"/>
    </linearGradient>
  </defs>
  <path d=\"""" + TILE_PATH + """\" fill="url(#t)"/>
  <image x="12" y="12" width="40" height="40" xlink:href="{href}"/>
</svg>
"""


def app_icon_names(applications_dir):
    names = set()
    for path in glob.glob(f"{applications_dir}/*.desktop"):
        parser = configparser.RawConfigParser(strict=False, interpolation=None)
        try:
            parser.read(path, encoding="utf-8")
            entry = parser["Desktop Entry"]
        except (configparser.Error, KeyError, UnicodeDecodeError):
            continue
        if entry.get("NoDisplay", "false").lower() == "true":
            continue
        icon = entry.get("Icon", "").strip()
        if icon and "/" not in icon:
            names.add(icon)
    return names


def find_source(name, hicolor_roots):
    """Best available artwork for `name`: Breeze SVG, then hicolor SVG, then the largest hicolor PNG."""
    # Breeze apps first; some app icons live in Breeze's other contexts (actions, preferences, ...).
    candidates = sorted(
        glob.glob(f"/usr/share/icons/breeze/apps/*/{name}.svg") + glob.glob(f"/usr/share/icons/breeze/*/*/{name}.svg"),
        key=lambda p: int(p.split("/")[-2]) if p.split("/")[-2].isdigit() else 0,
        reverse=True,
    )
    for root in hicolor_roots:
        candidates += glob.glob(f"{root}/scalable/apps/{name}.svg")
        for size in (512, 256, 128, 96, 64, 48):
            candidates += glob.glob(f"{root}/{size}x{size}/apps/{name}.png")
    candidates += glob.glob(f"/usr/share/pixmaps/{name}.svg") + glob.glob(f"/usr/share/pixmaps/{name}.png")
    for candidate in candidates:
        if os.path.isfile(candidate):
            return os.path.realpath(candidate)
    return None


def is_generated(path):
    with open(path, encoding="utf-8", errors="replace") as f:
        return MARKER in f.read(200)


def write_tile(name, source, out_dir, tmp):
    # Qt's SVG renderer only draws raster images inside <image>, so embed the art as a PNG.
    art = os.path.join(tmp, f"{name}.png")
    subprocess.run(
        ["rsvg-convert", "-w", str(ART_SIZE), "-h", str(ART_SIZE), "-a", source, "-o", art]
        if source.endswith(".svg")
        else ["cp", source, art],
        check=True,
    )
    with open(art, "rb") as f:
        href = "data:image/png;base64," + base64.b64encode(f.read()).decode()
    with open(f"{out_dir}/{name}.svg", "w") as f:
        f.write(TILE.format(href=href))


def main():
    parser = argparse.ArgumentParser(description="Generate Crestline icon tiles for installed apps.")
    parser.add_argument("--flatpak", action="store_true", help="tile system Flatpak apps into /usr/local")
    args = parser.parse_args()

    if subprocess.run(["which", "rsvg-convert"], capture_output=True).returncode != 0:
        sys.exit("rsvg-convert is required")

    if args.flatpak:
        theme = FLATPAK_THEME
        names = app_icon_names(f"{FLATPAK_EXPORTS}/applications")
        hicolor_roots = [f"{FLATPAK_EXPORTS}/icons/hicolor", "/usr/share/icons/hicolor"]
    else:
        theme = SYSTEM_THEME
        names = app_icon_names("/usr/share/applications")
        hicolor_roots = ["/usr/share/icons/hicolor"]

    out_dir = f"{theme}/apps/scalable"
    os.makedirs(out_dir, exist_ok=True)
    if args.flatpak:
        # KDE reads the theme's layout from index.theme in each place the theme lives.
        index = f"{theme}/index.theme"
        if not os.path.lexists(index):
            os.symlink(f"{SYSTEM_THEME}/index.theme", index)

    made, skipped, removed = [], [], []
    with tempfile.TemporaryDirectory() as tmp:
        for name in sorted(names):
            system_icon = f"{SYSTEM_THEME}/apps/scalable/{name}.svg"
            if os.path.exists(system_icon) and (args.flatpak or not is_generated(system_icon)):
                continue  # hand-made, or (for Flatpaks) already tiled in the image
            source = find_source(name, hicolor_roots)
            if not source:
                skipped.append(name)
                continue
            write_tile(name, source, out_dir, tmp)
            made.append(name)

    if args.flatpak:
        # Drop tiles for Flatpak apps that have been uninstalled.
        for path in glob.glob(f"{out_dir}/*.svg"):
            name = os.path.basename(path)[: -len(".svg")]
            if name not in names and is_generated(path):
                os.remove(path)
                removed.append(name)

    subprocess.run(["gtk-update-icon-cache", "-f", "-q", theme], check=False)
    summary = f"==> App tiles ({'Flatpak' if args.flatpak else 'system'}): {len(made)} generated"
    if removed:
        summary += f", {len(removed)} removed"
    print(f"{summary}, {len(skipped)} without artwork: {' '.join(skipped)}")


if __name__ == "__main__":
    main()
