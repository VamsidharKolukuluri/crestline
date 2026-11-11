#!/usr/bin/env python3
"""Writes Crestline's folder and Trash icons into the icon theme (places/scalable).

Folders share one shape (blue-to-violet folder, lighter front panel) with a white glyph per kind.
The theme only uses these from 32px up; smaller places icons (sidebars) stay Breeze's monochrome ones.

    python3 dev/icons/make_places_icons.py
"""

from pathlib import Path

OUT = Path(__file__).resolve().parents[2] / "files/system/usr/share/icons/Crestline/places/scalable"

FOLDER = """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" width="64" height="64">
  <defs>
    <linearGradient id="back" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#5b7ff0"/>
      <stop offset="1" stop-color="#4a5fd8"/>
    </linearGradient>
    <linearGradient id="front" x1="0" y1="0" x2="0.4" y2="1">
      <stop offset="0" stop-color="#8fb0ff"/>
      <stop offset="1" stop-color="#7a7cf2"/>
    </linearGradient>
  </defs>
  <path d="M8 15 A4 4 0 0 1 12 11 H25 L30 16 H52 A4 4 0 0 1 56 20 V48 A4 4 0 0 1 52 52 H12 A4 4 0 0 1 8 48 Z" fill="url(#back)"/>
  <path d="M6 24 A4 4 0 0 1 10 20 H54 A4 4 0 0 1 58 24 V48 A5 5 0 0 1 53 53 H11 A5 5 0 0 1 6 48 Z" fill="url(#front)"/>
  <path d="M6.5 24 A3.5 3.5 0 0 1 10 20.5 H54 A3.5 3.5 0 0 1 57.5 24" fill="none" stroke="#fff" stroke-opacity="0.45"/>
{glyph}
</svg>
"""

G = 'fill="none" stroke="#ffffff" stroke-opacity="0.92" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"'
F = 'fill="#ffffff" fill-opacity="0.92"'

# name: (glyph, aliases)
FOLDERS = {
    "folder": ("", ["folder-blue", "inode-directory"]),
    "folder-documents": (f'<path {G} d="M26 29 H38 M26 35 H38 M26 41 H33"/>', ["folder-text"]),
    "folder-download": (f'<path {G} d="M32 28 V40 M27 35 L32 40 L37 35 M25 44 H39"/>', ["folder-downloads"]),
    "folder-music": (f'<path {G} d="M36 28 V40 M36 28 L29 30 V42"/><circle cx="27" cy="42" r="2.6" {F}/><circle cx="34" cy="40" r="2.6" {F}/>', ["folder-sound"]),
    "folder-pictures": (f'<circle cx="37" cy="30" r="2.6" {F}/><path {F} d="M24 44 L30 35 L34 40 L37 37 L42 44 Z"/>', ["folder-images", "folder-image"]),
    "folder-videos": (f'<path {F} d="M29 29 L39 36 L29 43 Z"/>', ["folder-video"]),
    "folder-desktop": (f'<rect x="24" y="28" width="16" height="11" rx="1.8" {G}/><path {G} d="M29 44 H35 M32 39 V44"/>', ["user-desktop"]),
    "folder-templates": (f'<rect x="25" y="28" width="6" height="6" rx="1.2" {F}/><rect x="33" y="28" width="6" height="6" rx="1.2" {F}/><rect x="25" y="36" width="14" height="6" rx="1.2" {F}/>', ["folder-templates"]),
    "folder-publicshare": (f'<circle cx="27" cy="36" r="2.6" {F}/><circle cx="37" cy="30" r="2.6" {F}/><circle cx="37" cy="42" r="2.6" {F}/><path {G} d="M29 35 L35 31 M29 37 L35 41"/>', ["folder-public"]),
    "user-home": (f'<path {G} d="M24 36 L32 29 L40 36 M26.5 34 V43 H37.5 V34"/>', ["folder-home"]),
}

TRASH = """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" width="64" height="64">
  <defs>
    <linearGradient id="glass" x1="0" y1="0" x2="1" y2="0">
      <stop offset="0" stop-color="#e9eefc"/>
      <stop offset="0.45" stop-color="#ffffff"/>
      <stop offset="1" stop-color="#d7deef"/>
    </linearGradient>
  </defs>
  <path d="M15 18 H49 L45.5 54 A3 3 0 0 1 42.5 56.5 H21.5 A3 3 0 0 1 18.5 54 Z" fill="url(#glass)" fill-opacity="0.82" stroke="#9aa6c6" stroke-width="1.2"/>
  <g stroke="#9aa6c6" stroke-opacity="0.55" stroke-width="1.4" stroke-linecap="round">
    <path d="M25 24 L26 51"/><path d="M32 24 V51"/><path d="M39 24 L38 51"/>
  </g>
  <rect x="12.5" y="13.5" width="39" height="6" rx="3" fill="#f4f6fd" stroke="#9aa6c6" stroke-width="1.2"/>
  <path d="M19 21 L21 50" stroke="#fff" stroke-opacity="0.9" stroke-width="2" stroke-linecap="round"/>
{contents}
</svg>
"""

# Papers spilling over the rim (drawn over the lid).
PAPER = """  <path d="M18 17 L23 4 L32 8 L28 18 Z" fill="#fdfdfd" stroke="#b8c0d8"/>
  <path d="M33 17 L42 5 L49 12 L41 19 Z" fill="#eef2ff" stroke="#b8c0d8"/>
  <circle cx="31" cy="12" r="5.5" fill="#ffe3a6" stroke="#d9b56b"/>"""


def write(name, svg, aliases=()):
    target = OUT / f"{name}.svg"
    target.write_text(svg)
    for alias in aliases:
        if alias == name:
            continue
        link = OUT / f"{alias}.svg"
        if link.is_symlink() or link.exists():
            link.unlink()
        link.symlink_to(target.name)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, (glyph, aliases) in FOLDERS.items():
        write(name, FOLDER.format(glyph=("  " + glyph) if glyph else ""), aliases)
    write("user-trash", TRASH.format(contents=""), ["trashcan_empty"])
    write("user-trash-full", TRASH.format(contents=PAPER), ["trashcan_full"])
    print(f"wrote {len(FOLDERS) + 2} icons to {OUT}")


if __name__ == "__main__":
    main()
