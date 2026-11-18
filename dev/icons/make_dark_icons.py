#!/usr/bin/env python3
"""Writes the Dark Mode variants of Crestline's hand-made app icons.

macOS 26 swaps its app icons for darker ones in Dark Mode (the kit draws a Dark variant of each),
so every hand-made tile in files/system/usr/share/icons/Crestline/apps/scalable gets a twin in
Crestline-Dark/apps/scalable with the same glyph on a darker, slightly richer gradient. Aliases
(symlinks) are mirrored. Third-party apps' generated white tiles are not touched, as macOS keeps a
third-party icon as the developer drew it.

    python3 dev/icons/make_app_icons.py && python3 dev/icons/make_dark_icons.py
"""

import colorsys
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2] / "files/system/usr/share/icons"
SRC = ROOT / "Crestline/apps/scalable"
OUT = ROOT / "Crestline-Dark/apps/scalable"
LIGHTNESS = 0.55  # of the light tile's; floor below
FLOOR = 0.10
SATURATION = 1.08


def darken(hex_colour):
    r, g, b = (int(hex_colour[i : i + 2], 16) / 255 for i in (1, 3, 5))
    h, l, s = colorsys.rgb_to_hls(r, g, b)
    l = max(FLOOR, l * LIGHTNESS)
    s = min(1.0, s * SATURATION)
    r, g, b = colorsys.hls_to_rgb(h, l, s)
    return "#%02x%02x%02x" % (round(r * 255), round(g * 255), round(b * 255))


def darken_svg(svg):
    # Only the tile's own gradient (id="bg") changes; glyphs and the sheen stay.
    def fix_gradient(m):
        return re.sub(r'stop-color="(#[0-9a-fA-F]{6})"', lambda c: f'stop-color="{darken(c.group(1))}"', m.group(0))

    return re.sub(r'<linearGradient id="bg".*?</linearGradient>', fix_gradient, svg, flags=re.S)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for stale in OUT.glob("*.svg"):
        stale.unlink()
    written = aliases = 0
    for path in sorted(SRC.glob("*.svg")):
        if path.is_symlink():
            continue
        svg = path.read_text()
        if 'id="bg"' not in svg:
            continue
        (OUT / path.name).write_text(darken_svg(svg))
        written += 1
    for link in sorted(SRC.glob("*.svg")):
        if link.is_symlink() and (OUT / link.readlink().name).exists():
            (OUT / link.name).symlink_to(link.readlink().name)
            aliases += 1
    print(f"wrote {written} dark icons and {aliases} aliases to {OUT}")


if __name__ == "__main__":
    main()
