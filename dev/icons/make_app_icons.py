#!/usr/bin/env python3
"""Writes Crestline's hand-designed app icons into the icon theme.

Every icon shares one frame (rounded square, vertical gradient, top sheen) and draws a white glyph on
it, so the set stays consistent. Designs avoid Apple's: different colours, motifs and shapes.

    python3 dev/icons/make_app_icons.py
"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from squircle import path as squircle_path  # noqa: E402

OUT = Path(__file__).resolve().parents[2] / "files/system/usr/share/icons/Crestline/apps/scalable"

# The tile fills the whole icon, as macOS 26's icons do (the kit's Dock holds 36px icons with no
# margin), with the kit's continuous corners (docs/KIT-AUDIT.md, App icons). The glyphs were drawn
# for the earlier 56px tile inset 4px, so they are scaled up about the centre to keep their share.
TILE_PATH = squircle_path(64)
GLYPH_SCALE = 64 / 56

FRAME = """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" width="64" height="64">
  <defs>
    <linearGradient id="bg" x1="0" y1="0" x2="0.35" y2="1">
      <stop offset="0" stop-color="{top}"/>
      <stop offset="1" stop-color="{bottom}"/>
    </linearGradient>
    <linearGradient id="sheen" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#fff" stop-opacity="0.30"/>
      <stop offset="0.5" stop-color="#fff" stop-opacity="0"/>
    </linearGradient>
    <clipPath id="tile"><path d="{tile}"/></clipPath>
  </defs>
  <path d="{tile}" fill="url(#bg)"/>
  <path d="{tile}" fill="url(#sheen)"/>
  <g clip-path="url(#tile)" transform="translate(32 32) scale({scale:.4f}) translate(-32 -32)">
{glyph}
  </g>
</svg>
"""

W = "#ffffff"

# name: (file names, gradient top, gradient bottom, glyph)
ICONS = {
    "crestline-calculator": (["accessories-calculator", "org.kde.kcalc"], "#4a5068", "#23273a", f"""
  <rect x="15" y="14" width="34" height="9" rx="3" fill="{W}" fill-opacity="0.9"/>
  <g fill="{W}" fill-opacity="0.85">
    <rect x="15" y="27" width="9" height="9" rx="2.5"/><rect x="27.5" y="27" width="9" height="9" rx="2.5"/>
    <rect x="15" y="39" width="9" height="9" rx="2.5"/><rect x="27.5" y="39" width="9" height="9" rx="2.5"/>
  </g>
  <rect x="40" y="27" width="9" height="21" rx="2.5" fill="#7fa6ff"/>"""),

    "crestline-photos": (["gwenview", "org.kde.gwenview", "showfoto"], "#ffb44f", "#ef5d7a", f"""
  <circle cx="42" cy="22" r="5" fill="{W}"/>
  <path d="M12 47 L25 29 L33 39 L39 32 L52 47 Z" fill="{W}"/>"""),

    "crestline-music": (["elisa", "org.kde.elisa"], "#2fd1a8", "#167fca", f"""
  <circle cx="32" cy="32" r="18" fill="{W}"/>
  <circle cx="32" cy="32" r="13" fill="none" stroke="#167fca" stroke-opacity="0.25" stroke-width="1.2"/>
  <circle cx="32" cy="32" r="9" fill="none" stroke="#167fca" stroke-opacity="0.25" stroke-width="1.2"/>
  <circle cx="32" cy="32" r="5" fill="#22a8b6"/>
  <circle cx="32" cy="32" r="1.6" fill="{W}"/>"""),

    "crestline-mail": (["kmail", "org.kde.kmail2", "kontact"], "#8a7bff", "#5a48d6", f"""
  <rect x="13" y="19" width="38" height="27" rx="4" fill="{W}"/>
  <path d="M14.5 21 L32 34 L49.5 21" fill="none" stroke="#6a5be6" stroke-width="2.6" stroke-linejoin="round" stroke-linecap="round"/>"""),

    "crestline-calendar": (["korganizer", "org.kde.korganizer", "office-calendar"], "#6a9bff", "#3c64e0", f"""
  <rect x="14" y="16" width="36" height="32" rx="5" fill="{W}"/>
  <rect x="14" y="16" width="36" height="9" rx="5" fill="{W}" fill-opacity="0.65"/>
  <rect x="14" y="21" width="36" height="4" fill="#3c64e0" fill-opacity="0.18"/>
  <rect x="21" y="12" width="3" height="8" rx="1.5" fill="{W}"/><rect x="40" y="12" width="3" height="8" rx="1.5" fill="{W}"/>
  <g fill="#3c64e0">
    <circle cx="22" cy="31" r="2"/><circle cx="29" cy="31" r="2"/><circle cx="36" cy="31" r="2"/><circle cx="43" cy="31" r="2"/>
    <circle cx="22" cy="38" r="2"/><circle cx="29" cy="38" r="2"/><circle cx="36" cy="38" r="2"/>
  </g>
  <circle cx="43" cy="38" r="3.2" fill="#ef5d7a"/>"""),

    "crestline-contacts": (["kaddressbook", "org.kde.kaddressbook", "x-office-address-book"], "#46d494", "#1c9466", f"""
  <rect x="15" y="13" width="34" height="38" rx="6" fill="{W}"/>
  <circle cx="32" cy="28" r="6.5" fill="#1c9466"/>
  <path d="M21 45 C21 38 26 35 32 35 C38 35 43 38 43 45 Z" fill="#1c9466"/>"""),

    "crestline-text-editor": (["kwrite", "org.kde.kwrite", "kate", "org.kde.kate", "accessories-text-editor"], "#7c8db8", "#4b5a86", f"""
  <rect x="15" y="12" width="28" height="38" rx="4" fill="{W}"/>
  <g stroke="#4b5a86" stroke-opacity="0.45" stroke-width="2" stroke-linecap="round">
    <path d="M20 21 H37"/><path d="M20 27 H37"/><path d="M20 33 H31"/>
  </g>
  <path d="M47 23 L51 27 L36 42 L31 43.5 L32.5 38.5 Z" fill="#ffc861" stroke="{W}" stroke-width="1.5" stroke-linejoin="round"/>"""),

    "crestline-screenshot": (["spectacle", "org.kde.spectacle"], "#3b4160", "#1a1d30", f"""
  <rect x="14" y="16" width="36" height="28" rx="3" fill="none" stroke="{W}" stroke-width="2.6" stroke-dasharray="5 3.5"/>
  <circle cx="32" cy="30" r="6" fill="none" stroke="#7fa6ff" stroke-width="2.6"/>
  <path d="M32 21 V25 M32 35 V39 M23 30 H27 M37 30 H41" stroke="#7fa6ff" stroke-width="2.6" stroke-linecap="round"/>"""),

    "crestline-monitor": (["utilities-system-monitor", "org.kde.plasma-systemmonitor", "ksysguard"], "#1fb8a6", "#0d6f78", f"""
  <rect x="13" y="15" width="38" height="32" rx="5" fill="{W}" fill-opacity="0.16"/>
  <path d="M15 39 L23 39 L27 27 L33 44 L38 31 L41 36 L49 36" fill="none" stroke="{W}" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/>"""),

    "crestline-documents": (["okular", "org.kde.okular", "x-office-document"], "#ff8a5c", "#e04a43", f"""
  <path d="M16 12 H35 L44 21 V48 A3 3 0 0 1 41 51 H16 A3 3 0 0 1 13 48 V15 A3 3 0 0 1 16 12 Z" fill="{W}"/>
  <path d="M35 12 V21 H44" fill="#ffd3c4"/>
  <path d="M38 41 L46 49" stroke="{W}" stroke-width="7.5" stroke-linecap="round"/>
  <circle cx="32" cy="36" r="8.5" fill="{W}"/>
  <circle cx="32" cy="36" r="6.5" fill="none" stroke="#e04a43" stroke-width="3"/>
  <path d="M37 41 L45 49" stroke="#e04a43" stroke-width="3.6" stroke-linecap="round"/>"""),

    "crestline-video": (["dragonplayer", "org.kde.dragonplayer", "applications-multimedia"], "#4b3f8f", "#221b4e", f"""
  <rect x="12" y="17" width="40" height="28" rx="6" fill="{W}" fill-opacity="0.16" stroke="{W}" stroke-opacity="0.6" stroke-width="1.5"/>
  <path d="M28 24 L40 31 L28 38 Z" fill="{W}"/>
  <rect x="22" y="48" width="20" height="2.5" rx="1.25" fill="{W}" fill-opacity="0.7"/>"""),

    "crestline-help": (["help-browser", "org.kde.help", "khelpcenter"], "#a77bff", "#6a4be0", f"""
  <circle cx="32" cy="32" r="17" fill="{W}"/>
  <path d="M26.5 27 C26.5 23.5 29 21.5 32.2 21.5 C35.6 21.5 38 23.6 38 26.6 C38 31 32.5 31 32.5 36" fill="none" stroke="#6a4be0" stroke-width="3.6" stroke-linecap="round"/>
  <circle cx="32.5" cy="42" r="2.4" fill="#6a4be0"/>"""),

    "crestline-info": (["hwinfo", "org.kde.kinfocenter", "kinfocenter"], "#5d6b8f", "#2e3756", f"""
  <circle cx="32" cy="32" r="17" fill="none" stroke="{W}" stroke-width="3"/>
  <circle cx="32" cy="23.5" r="2.6" fill="{W}"/>
  <path d="M32 30 V42" stroke="{W}" stroke-width="3.8" stroke-linecap="round"/>"""),
}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, (aliases, top, bottom, glyph) in ICONS.items():
        target = OUT / f"{name}.svg"
        target.write_text(FRAME.format(top=top, bottom=bottom, glyph=glyph, tile=TILE_PATH, scale=GLYPH_SCALE))
        for alias in aliases:
            link = OUT / f"{alias}.svg"
            if link.is_symlink() or link.exists():
                link.unlink()
            link.symlink_to(target.name)
    print(f"wrote {len(ICONS)} icons to {OUT}")


if __name__ == "__main__":
    main()
