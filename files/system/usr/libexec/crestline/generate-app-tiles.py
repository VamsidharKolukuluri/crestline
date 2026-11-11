#!/usr/bin/env python3
"""Gives every installed app a Crestline icon tile.

For each app in /usr/share/applications that Crestline has no hand-made icon for, take the app's own
artwork (Breeze, then the app's hicolor icon) and place it on a Crestline rounded-square tile, written
as an SVG into the Crestline icon theme. (KDE prefers SVG icons, so PNG tiles lost to Breeze's SVGs.) The artwork stays the app's own; only the frame is Crestline's,
which gives every icon the same shape.

Run as root after the apps and icon themes are installed. Needs rsvg-convert.
"""

import base64
import configparser
import glob
import os
import subprocess
import sys
import tempfile

THEME = "/usr/share/icons/Crestline"
ART_SIZE = 256  # the app artwork is embedded as a PNG this size
MARKER = "<!-- crestline: generated tile -->"

# Tile: a soft white rounded square with a hairline edge, the app's art at 72% in the middle.
TILE = MARKER + """
<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" viewBox="0 0 64 64" width="64" height="64">
  <defs>
    <linearGradient id="t" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#ffffff"/>
      <stop offset="1" stop-color="#e6e9f3"/>
    </linearGradient>
  </defs>
  <rect x="4" y="4" width="56" height="56" rx="13" fill="url(#t)"/>
  <rect x="4.5" y="4.5" width="55" height="55" rx="12.5" fill="none" stroke="#1d2340" stroke-opacity="0.10"/>
  <image x="9" y="9" width="46" height="46" xlink:href="{href}"/>
</svg>
"""


def app_icon_names():
    names = set()
    for path in glob.glob("/usr/share/applications/*.desktop"):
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


def find_source(name):
    """Best available artwork for `name`: Breeze SVG, then hicolor SVG, then the largest hicolor PNG."""
    # Breeze apps first; some app icons live in Breeze's other contexts (actions, preferences, ...).
    candidates = sorted(
        glob.glob(f"/usr/share/icons/breeze/apps/*/{name}.svg") + glob.glob(f"/usr/share/icons/breeze/*/*/{name}.svg"),
        key=lambda p: int(p.split("/")[-2]) if p.split("/")[-2].isdigit() else 0,
        reverse=True,
    )
    candidates += glob.glob(f"/usr/share/icons/hicolor/scalable/apps/{name}.svg")
    for size in (512, 256, 128, 96, 64, 48):
        candidates += glob.glob(f"/usr/share/icons/hicolor/{size}x{size}/apps/{name}.png")
    candidates += glob.glob(f"/usr/share/pixmaps/{name}.svg") + glob.glob(f"/usr/share/pixmaps/{name}.png")
    for candidate in candidates:
        if os.path.isfile(candidate):
            return os.path.realpath(candidate)
    return None


def has_handmade(name):
    path = f"{THEME}/apps/scalable/{name}.svg"
    if not os.path.exists(path):
        return False
    with open(path, encoding="utf-8", errors="replace") as f:
        return MARKER not in f.read(200)


def main():
    if subprocess.run(["which", "rsvg-convert"], capture_output=True).returncode != 0:
        sys.exit("rsvg-convert is required")

    made, skipped = [], []
    with tempfile.TemporaryDirectory() as tmp:
        for name in sorted(app_icon_names()):
            if has_handmade(name):
                continue
            source = find_source(name)
            if not source:
                skipped.append(name)
                continue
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
            os.makedirs(f"{THEME}/apps/scalable", exist_ok=True)
            with open(f"{THEME}/apps/scalable/{name}.svg", "w") as f:
                f.write(TILE.format(href=href))
            made.append(name)

    print(f"==> App tiles: {len(made)} generated, {len(skipped)} without artwork: {' '.join(skipped)}")


if __name__ == "__main__":
    main()
