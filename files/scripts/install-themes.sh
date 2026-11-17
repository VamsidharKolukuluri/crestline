#!/usr/bin/env bash
# Installs the parts of the WhiteSur KDE theme Crestline uses (Plasma styles, colours, window
# decorations) into /usr/share. Icons are Crestline's own on top of Breeze, so WhiteSur's icons aren't installed.
# Used both by the BlueBuild image build and by scripts/try-on-fedora.sh.
set -euo pipefail

# Pinned commits, so every build gets the same theme; bump deliberately after checking the result.
KDE_THEME_REF="${KDE_THEME_REF:-cf4df59ce91004f7ea39358b1b8ff917d5c329f7}"  # 2026-08-07

workdir="$(mktemp -d)"
trap 'rm -rf "$workdir"' EXIT

fetch() { # fetch <repo> <ref> -> extracts into $workdir/<repo>
  mkdir -p "$workdir/$1"
  curl -fsSL "https://github.com/vinceliuice/$1/archive/$2.tar.gz" \
    | tar -xz -C "$workdir/$1" --strip-components=1
}

echo "==> Installing WhiteSur KDE theme ($KDE_THEME_REF)"
fetch WhiteSur-kde "$KDE_THEME_REF"
(cd "$workdir/WhiteSur-kde" && ./install.sh)

# WhiteSur's wallpapers recreate Apple's Big Sur artwork, and its global themes preview that look;
# Crestline has its own of both. Its Plasma styles name that wallpaper as their default, so point them
# at Crestline's.
find /usr/share/wallpapers -maxdepth 1 -name 'WhiteSur*' -exec rm -rf {} +
find /usr/share/plasma/look-and-feel -maxdepth 1 -name 'com.github.vinceliuice.WhiteSur*' -exec rm -rf {} +
# Windows are drawn by Klassy (build-klassy.sh); WhiteSur's window decorations imitate Apple's and go unused.
find /usr/share/aurorae/themes -maxdepth 1 -name 'WhiteSur*' -exec rm -rf {} +
for f in /usr/share/plasma/desktoptheme/WhiteSur*/metadata.desktop /usr/share/plasma/desktoptheme/WhiteSur*/plasmarc; do
  [[ -f "$f" ]] && sed -i 's/^defaultWallpaperTheme=.*/defaultWallpaperTheme=Crestline/' "$f"
done

# Crestline's Plasma styles: WhiteSur's, but with a clear menu bar, as in macOS Tahoe: just text and
# icons over the wallpaper. While a window is maximised Plasma's adaptive opacity swaps in
# the copied solid/ background, which keeps the bar readable over the window.
make_style() { # make_style <WhiteSur variant> <Crestline id>
  local src="/usr/share/plasma/desktoptheme/$1" dst="/usr/share/plasma/desktoptheme/$2"
  rm -rf "$dst"
  cp -a "$src" "$dst"
  sed -i -e "s/\"Id\": \"$1\"/\"Id\": \"$2\"/" -e "s/\"Name\": \"$1\"/\"Name\": \"$2\"/" \
    -e '/"Name\[zh_CN\]"/d' -e '/"Description\[zh_CN\]"/d' \
    -e 's/"Description": ".*"/"Description": "Crestline, based on WhiteSur by Vince Liuice"/' "$dst/metadata.json"
  rm -f "$dst/metadata.desktop" "$dst/widgets/panel-background.svgz" "$dst/widgets/menubaritem.svgz"
  # No hairline under popup headings (notification banners, tray popups), as on macOS.
  local heading="$dst/widgets/plasmoidheading.svgz"
  zcat "$heading" | sed -E 's/(fill:#(000000|ffffff);opacity:)0\.15?"/\10"/' | gzip -9n > "$heading.new"
  mv "$heading.new" "$heading"
  # Popups (Control Center, calendar, notification banners, the app switcher) are drawn from
  # scratch to the macOS 27 kit's popover: 20px corners, 12px of padding, a near-white fill over the
  # glass (dark: near-black), a hairline edge, and a soft shadow that falls mostly downward
  # (the kit's 0 18 46 at 25%). WhiteSur's 11px-cornered frame is replaced.
  python3 - "$dst/dialogs/background.svg" "$2" "$dst/dialogs/background.svgz" <<'PY2'
import gzip, re, sys
path, theme, original = sys.argv[1:4]
dark = theme.endswith("Dark")
R = 20                 # corner radius
PAD = 12               # padding hint
fill, fill_op = ("#1e1e1e", "0.85") if dark else ("#f7f7f7", "0.72")
edge, edge_op = ("#ffffff", "0.18") if dark else ("#000000", "0.10")
parts, defs = [], []

def corner_path(name, x, y, r=R):
    # A quarter circle of radius r filling an r×r cell, curved on the outside.
    return {
        "topleft":     f"M{x+r},{y} A{r},{r} 0 0 0 {x},{y+r} L{x+r},{y+r} Z",
        "topright":    f"M{x},{y} A{r},{r} 0 0 1 {x+r},{y+r} L{x},{y+r} Z",
        "bottomleft":  f"M{x},{y} A{r},{r} 0 0 0 {x+r},{y+r} L{x+r},{y} Z",
        "bottomright": f"M{x+r},{y} A{r},{r} 0 0 1 {x},{y+r} L{x},{y} Z",
    }[name]

def corner_edge(name, x, y):
    # The hairline along the curved side only.
    return {
        "topleft":     f"M{x+R},{y+0.5} A{R-0.5},{R-0.5} 0 0 0 {x+0.5},{y+R}",
        "topright":    f"M{x},{y+0.5} A{R-0.5},{R-0.5} 0 0 1 {x+R-0.5},{y+R}",
        "bottomleft":  f"M{x+0.5},{y} A{R-0.5},{R-0.5} 0 0 0 {x+R},{y+R-0.5}",
        "bottomright": f"M{x+R-0.5},{y} A{R-0.5},{R-0.5} 0 0 1 {x},{y+R-0.5}",
    }[name]

def nine(prefix, ox, oy, painter):
    cells = {"topleft": (0, 0, R, R), "top": (R, 0, 1, R), "topright": (R + 1, 0, R, R),
             "left": (0, R, R, 1), "center": (R, R, 1, 1), "right": (R + 1, R, R, 1),
             "bottomleft": (0, R + 1, R, R), "bottom": (R, R + 1, 1, R), "bottomright": (R + 1, R + 1, R, R)}
    for name, (cx, cy, w, h) in cells.items():
        painter(prefix, name, ox + cx, oy + cy, w, h)

def frame_painter(prefix, name, x, y, w, h):
    pid = f"{prefix}{name}"
    if name in ("topleft", "topright", "bottomleft", "bottomright"):
        parts.append(f'<path id="{pid}" d="{corner_path(name, x, y)}" fill="{fill}" fill-opacity="{fill_op}"/>')
        parts.append(f'<path d="{corner_edge(name, x, y)}" fill="none" stroke="{edge}" stroke-opacity="{edge_op}" stroke-width="1"/>')
    else:
        parts.append(f'<rect id="{pid}" x="{x}" y="{y}" width="{w}" height="{h}" fill="{fill}" fill-opacity="{fill_op}"/>')
        line = {"top": (x, y + 0.5, x + w, y + 0.5), "bottom": (x, y + h - 0.5, x + w, y + h - 0.5),
                "left": (x + 0.5, y, x + 0.5, y + h), "right": (x + w - 0.5, y, x + w - 0.5, y + h)}.get(name)
        if line:
            parts.append(f'<line x1="{line[0]}" y1="{line[1]}" x2="{line[2]}" y2="{line[3]}" stroke="{edge}" stroke-opacity="{edge_op}" stroke-width="1"/>')

def mask_painter(prefix, name, x, y, w, h):
    # The mask (what KWin blurs and brightens behind) sits 1px inside the frame on every outer
    # side: the frame's antialiased rim is then over nothing, not over the lightened backdrop,
    # which showed as a bright crescent at each corner of a dark popup.
    pid = f"{prefix}{name}"
    inset = 1
    if name in ("topleft", "topright", "bottomleft", "bottomright"):
        ox = x + inset if name in ("topleft", "bottomleft") else x
        oy = y + inset if name in ("topleft", "topright") else y
        parts.append(f'<path id="{pid}" d="{corner_path(name, ox, oy, R - inset)}" fill="#000"/>')
    else:
        if name == "top":
            y, h = y + inset, h - inset
        elif name == "bottom":
            h = h - inset
        elif name == "left":
            x, w = x + inset, w - inset
        elif name == "right":
            w = w - inset
        parts.append(f'<rect id="{pid}" x="{x}" y="{y}" width="{w}" height="{h}" fill="#000"/>')

# Frame and mask share the corner radius; the mask is what KWin blurs behind.
nine("", 0, 0, frame_painter)
nine("mask-", 2 * R + 1 + 10, 0, mask_painter)

# Shadow: WhiteSur's own shadow elements and gradient definitions, which Plasma renders as
# intended (gradients written here came out as flat bands), stripped of editor attributes. They
# keep their far-off Inkscape coordinates; only the element ids matter.
src = gzip.open(original, "rt").read()
src = re.sub(r'\s(inkscape|sodipodi):[a-zA-Z-]+="[^"]*"', "", src)
defs_block = re.search(r"<defs\b[^>]*>(.*?)</defs>", src, re.S)
if not defs_block:
    sys.exit("install-themes.sh: no <defs> in WhiteSur's dialog background")
defs.append(defs_block.group(1))
shadow_parts = re.findall(r'<g\s+id="shadow-(?:top|bottom|left|right|topleft|topright|bottomleft|bottomright)"[^>]*>.*?</g>', src, re.S)
shadow_parts += re.findall(r'<rect[^>]*id="shadow-center"[^>]*/>', src)
if len(shadow_parts) != 9:
    sys.exit("install-themes.sh: expected 9 shadow elements in WhiteSur's dialog background, found %d" % len(shadow_parts))
sh_hints = re.findall(r'<rect[^>]*id="shadow-hint-[a-z]+-(?:margin|inset)"[^>]*/>', src)
if len(sh_hints) != 8:
    sys.exit("install-themes.sh: expected 8 shadow hints in WhiteSur's dialog background, found %d" % len(sh_hints))
parts.extend(shadow_parts)
parts.extend(sh_hints)

# Padding and inset hints. Plasma reads a top/bottom hint's height and a left/right hint's width.
hy = 2 * R + 1 + 10
def hint(name, x, side, size, colour):
    w, h = (size, 4) if side in ("left", "right") else (4, size)
    parts.append(f'<rect id="{name}" x="{x}" y="{hy}" width="{w}" height="{h}" fill="{colour}"/>')
for i, side in enumerate(("top", "bottom", "left", "right")):
    hint(f"hint-{side}-margin", i * 50, side, PAD, "#f0f")
    hint(f"hint-{side}-inset", 200 + i * 10, side, 0.2, "#0ff")
parts.append(f'<rect id="hint-tile-center" x="300" y="{hy}" width="5" height="5" fill="#f60"/>')
height = hy + PAD + 10
svg = (f'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="520" height="{height}" viewBox="0 0 520 {height}">\n<defs>\n'
       + "\n".join(defs) + "\n</defs>\n" + "\n".join(parts) + "\n</svg>\n")
open(path, "w").write(svg)
PY2
  rm -f "$dst/dialogs/background.svgz"
  # Every frame element is present (Plasma needs them for sizing) but nothing is painted, and
  # build-glass.sh keeps glass off Plasma's panels. The thick-hint margins set the bar's padding
  # (Panel.qml adds 4px to them).
  local svg="" el x=0
  for el in topleft top topright left center right bottomleft bottom bottomright thick-center; do
    svg+="<rect id=\"$el\" x=\"$x\" y=\"0\" width=\"8\" height=\"8\" fill=\"#000\" fill-opacity=\"0\"/>"
    x=$((x + 10))
  done
  # Menu bar titles, as the kit draws them: 9px of padding each side (18 between titles), nothing
  # on hover, and while a menu is open a 12px-radius pill behind the title (black 8%; white 20% in
  # dark mode). Plasma's app-menu applet reads the padding and the states from this file.
  local pill_fill="#000000" pill_opacity="0.08"
  if [[ "$2" == CrestlineDark ]]; then pill_fill="#ffffff"; pill_opacity="0.20"; fi
  python3 - "$dst/widgets/menubaritem.svg" "$pill_fill" "$pill_opacity" <<'PY2'
import sys
path, fill, opacity = sys.argv[1:4]
r = 12
parts = []
y = 0
for prefix, painted in (("normal", False), ("hover", False), ("pressed", True)):
    op = opacity if painted else "0"
    # A 9-slice pill: corner quarter-circles of radius r, 1px edges and centre.
    cells = {
        "topleft": (0, 0, r, r), "top": (r, 0, 1, r), "topright": (r + 1, 0, r, r),
        "left": (0, r, r, 1), "center": (r, r, 1, 1), "right": (r + 1, r, r, 1),
        "bottomleft": (0, r + 1, r, r), "bottom": (r, r + 1, 1, r), "bottomright": (r + 1, r + 1, r, r),
    }
    for name, (x, cy, w, h) in cells.items():
        cx, cy2 = x, y + cy
        if name in ("topleft", "topright", "bottomleft", "bottomright"):
            # quarter circle filling the cell, curved corner outward
            if name == "topleft":   d = f"M{cx+r},{cy2} A{r},{r} 0 0 0 {cx},{cy2+r} L{cx+r},{cy2+r} Z"
            if name == "topright":  d = f"M{cx},{cy2} A{r},{r} 0 0 1 {cx+r},{cy2+r} L{cx},{cy2+r} Z"
            if name == "bottomleft": d = f"M{cx},{cy2} A{r},{r} 0 0 0 {cx+r},{cy2+r} L{cx+r},{cy2} Z"
            if name == "bottomright": d = f"M{cx+r},{cy2} A{r},{r} 0 0 1 {cx},{cy2+r} L{cx},{cy2} Z"
            parts.append(f'<path id="{prefix}-{name}" d="{d}" fill="{fill}" fill-opacity="{op}"/>')
        else:
            parts.append(f'<rect id="{prefix}-{name}" x="{cx}" y="{cy2}" width="{w}" height="{h}" fill="{fill}" fill-opacity="{op}"/>')
    # Padding hints: 9px left and right, none above or below (the pill fills the 24px item).
    hy = y + 2 * r + 1 + 2
    parts.append(f'<rect id="{prefix}-hint-top-margin" x="0" y="{hy}" width="4" height="0.5" fill="#f0f"/>')
    parts.append(f'<rect id="{prefix}-hint-bottom-margin" x="6" y="{hy}" width="4" height="0.5" fill="#f0f"/>')
    parts.append(f'<rect id="{prefix}-hint-left-margin" x="12" y="{hy}" width="9" height="4" fill="#f0f"/>')
    parts.append(f'<rect id="{prefix}-hint-right-margin" x="24" y="{hy}" width="9" height="4" fill="#f0f"/>')
    y += 2 * r + 1 + 10
svg = f'<svg xmlns="http://www.w3.org/2000/svg" width="40" height="{y}" viewBox="0 0 40 {y}">\n' + "\n".join(parts) + "\n</svg>\n"
open(path, "w").write(svg)
PY2
  cat > "$dst/widgets/panel-background.svg" <<SVG
<svg xmlns="http://www.w3.org/2000/svg" width="240" height="40" viewBox="0 0 240 40">
  $svg
  <rect id="thick-hint-top-margin" x="20" y="30" width="4" height="2" fill="#f0f"/>
  <rect id="thick-hint-bottom-margin" x="26" y="30" width="4" height="2" fill="#f0f"/>
  <rect id="thick-hint-left-margin" x="32" y="30" width="6" height="4" fill="#f0f"/>
  <rect id="thick-hint-right-margin" x="40" y="30" width="6" height="4" fill="#f0f"/>
  <rect id="hint-top-margin" x="100" y="20" width="4" height="2" fill="#f0f"/>
  <rect id="hint-bottom-margin" x="106" y="20" width="4" height="2" fill="#f0f"/>
  <rect id="hint-left-margin" x="112" y="20" width="6" height="4" fill="#f0f"/>
  <rect id="hint-right-margin" x="124" y="20" width="6" height="4" fill="#f0f"/>
  <rect id="hint-top-inset" x="136" y="20" width="4" height="8" fill="#0f0"/>
  <rect id="hint-bottom-inset" x="142" y="20" width="4" height="8" fill="#0f0"/>
  <rect id="hint-left-inset" x="148" y="20" width="8" height="4" fill="#0f0"/>
  <rect id="hint-right-inset" x="158" y="20" width="8" height="4" fill="#0f0"/>
  <rect id="hint-tile-center" x="168" y="20" width="5" height="5" fill="#f60"/>
</svg>
SVG
}
make_style WhiteSur-alt Crestline
make_style WhiteSur-dark CrestlineDark

# Crestline's light colours: WhiteSur Liquid, but selected rows and text are a deeper Crestline
# blue with white text, as on macOS, instead of pale periwinkle with black text (4.9:1 contrast).
# Window titles (the Header colours, which Klassy's title bar and KDE's toolbars use) are the kit's:
# `#363636` active and `#b2b2b2` inactive, instead of near-black in both states.
# The negative, neutral and positive colours are macOS 26's traffic lights, measured from a real
# screen (#ff5c60, #fac800, #35c759): Klassy builds the window buttons from them, and they double
# as error, warning and success text.
awk '
  /^\[/ { sel = ($0 == "[Colors:Selection]"); tip = ($0 == "[Colors:Tooltip]"); hdr = ($0 == "[Colors:Header]"); hdri = ($0 == "[Colors:Header][Inactive]") }
  /^Name=/ { print "Name=Crestline"; next }
  hdr && /^ForegroundNormal=/ { print "ForegroundNormal=54,54,54"; next }
  hdri && /^ForegroundNormal=/ { print "ForegroundNormal=178,178,178"; next }
  /^ForegroundNegative=/ { print "ForegroundNegative=255,92,96"; next }
  /^ForegroundNeutral=/ { print "ForegroundNeutral=250,200,0"; next }
  /^ForegroundPositive=/ { print "ForegroundPositive=53,199,89"; next }
  tip && /^BackgroundNormal=/ { print "BackgroundNormal=231,231,231"; next }
  tip && /^BackgroundAlternate=/ { print "BackgroundAlternate=220,220,220"; next }
  tip && /^ForegroundNormal=/ { print "ForegroundNormal=76,76,76"; next }
  tip && /^ForegroundInactive=/ { print "ForegroundInactive=128,128,128"; next }
  sel && /^BackgroundNormal=/ { print "BackgroundNormal=52,104,235"; next }
  sel && /^BackgroundAlternate=/ { print "BackgroundAlternate=91,140,255"; next }
  sel && /^Foreground(Normal|Active)=/ { sub(/=.*/, "=255,255,255"); print; next }
  sel && /^ForegroundInactive=/ { print "ForegroundInactive=214,225,255"; next }
  sel && /^ForegroundLink=/ { print "ForegroundLink=230,236,255"; next }
  sel && /^ForegroundVisited=/ { print "ForegroundVisited=214,225,255"; next }
  sel && /^Decoration(Focus|Hover)=/ { sub(/=.*/, "=52,104,235"); print; next }
  { print }
' /usr/share/color-schemes/WhiteSurLiquid.colors > /usr/share/color-schemes/Crestline.colors

# Tooltips as the macOS 27 kit's: light grey with dark grey text (above), and in the dark scheme
# `#262626` with white text, instead of WhiteSur's near-black in both.
awk '
  /^\[/ { tip = ($0 == "[Colors:Tooltip]"); hdri = ($0 == "[Colors:Header][Inactive]") }
  hdri && /^ForegroundNormal=/ { print "ForegroundNormal=128,128,128"; next }
  /^ForegroundNegative=/ { print "ForegroundNegative=255,92,96"; next }
  /^ForegroundNeutral=/ { print "ForegroundNeutral=250,200,0"; next }
  /^ForegroundPositive=/ { print "ForegroundPositive=53,199,89"; next }
  tip && /^BackgroundNormal=/ { print "BackgroundNormal=38,38,38"; next }
  tip && /^BackgroundAlternate=/ { print "BackgroundAlternate=56,56,56"; next }
  tip && /^ForegroundNormal=/ { print "ForegroundNormal=255,255,255"; next }
  tip && /^ForegroundInactive=/ { print "ForegroundInactive=170,170,170"; next }
  { print }
' /usr/share/color-schemes/WhiteSurDark.colors > /usr/share/color-schemes/WhiteSurDark.colors.tmp
mv /usr/share/color-schemes/WhiteSurDark.colors.tmp /usr/share/color-schemes/WhiteSurDark.colors

# Fail loudly if the installers put things somewhere other than /usr/share
# (e.g. into root's home), since the defaults in look-and-feel depend on these names.
missing=0
for path in \
  /usr/share/plasma/desktoptheme/WhiteSur-alt \
  /usr/share/plasma/desktoptheme/WhiteSur-dark \
  /usr/share/plasma/desktoptheme/Crestline/widgets/panel-background.svg \
  /usr/share/plasma/desktoptheme/CrestlineDark/widgets/panel-background.svg \
  /usr/share/color-schemes/Crestline.colors \
  /usr/share/color-schemes/WhiteSurDark.colors; do
  if [[ ! -e "$path" ]]; then
    echo "MISSING: $path" >&2
    missing=1
  fi
done

if (( missing )); then
  echo "Installed theme files found:" >&2
  ls -d /usr/share/color-schemes/WhiteSur* /usr/share/plasma/desktoptheme/WhiteSur* \
    /usr/share/aurorae/themes/WhiteSur* /usr/share/icons/WhiteSur* "$HOME"/.local/share/* 2>/dev/null >&2 || true
  exit 1
fi

echo "==> Themes installed"
