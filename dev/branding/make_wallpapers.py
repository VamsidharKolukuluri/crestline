#!/usr/bin/env python3
"""Generates Crestline's wallpapers: files/system/usr/share/crestline/branding/wallpaper-*.svg.

A mountain lake by day (light) and at night (dark): layered ridges that fade into haze at their feet,
the Crestline peak with a snow cap and a shadowed flank, the ridges mirrored in the lake, and fine
grain so the gradients don't band. Seeded, so every run gives the same picture.
Rerun after editing:  python3 dev/branding/make_wallpapers.py
"""
import math
import random
from pathlib import Path

W, H = 3840, 2160
SHORE = 0.80 * H  # where the land meets the lake
OUT = Path(__file__).resolve().parents[2] / "files/system/usr/share/crestline/branding"


def ridge(seed, base, amp, rough, peaks=()):
    """Ridgeline y values at 257 evenly spaced x positions (midpoint displacement plus shaped peaks)."""
    rng = random.Random(seed)
    n = 256
    ys = [0.0] * (n + 1)
    ys[0], ys[n] = rng.uniform(-1, 1), rng.uniform(-1, 1)
    step, scale = n, 1.0
    while step > 1:
        half = step // 2
        for i in range(half, n, step):
            ys[i] = (ys[i - half] + ys[i + half]) / 2 + rng.uniform(-1, 1) * scale
        step, scale = half, scale * rough
    out = []
    for i, v in enumerate(ys):
        x = i / n
        y = base - amp * v
        for px, ph, pw in peaks:  # ph: height above base as a fraction of H; pw: half width
            d = abs(x - px) / pw
            if d < 1:
                y -= ph * H * (1 - d) ** 1.35
        out.append((x * W, y))
    return out


def path(points, bottom):
    """Closed path along the ridge, smoothed slightly with quadratic curves, down to `bottom`."""
    d = [f"M0 {bottom:.0f} L{points[0][0]:.1f} {points[0][1]:.1f}"]
    for (x0, y0), (x1, y1) in zip(points, points[1:]):
        d.append(f"Q{x0:.1f} {y0:.1f} {(x0 + x1) / 2:.1f} {(y0 + y1) / 2:.1f}")
    d.append(f"L{W} {points[-1][1]:.1f} L{W} {bottom:.0f} Z")
    return " ".join(d)


# Geometry shared by both variants (farthest first). The hero peak sits a little right of centre.
HERO = (0.52, 0.30, 0.17)
LAYERS = [
    ridge(11, 0.53 * H, 0.075 * H, 0.60, peaks=[(0.18, 0.07, 0.13), (0.84, 0.06, 0.15)]),
    ridge(23, 0.61 * H, 0.070 * H, 0.58, peaks=[HERO, (0.28, 0.09, 0.11), (0.86, 0.05, 0.10)]),
    ridge(37, 0.69 * H, 0.060 * H, 0.58, peaks=[(0.10, 0.06, 0.11), (0.70, 0.07, 0.13)]),
    ridge(41, 0.76 * H, 0.040 * H, 0.56, peaks=[(0.38, 0.035, 0.13), (0.96, 0.045, 0.10)]),
]
HERO_LAYER = 1


def summit():
    pts = LAYERS[HERO_LAYER]
    return min(pts, key=lambda p: p[1])


def snow_band(seed):
    """A jagged snowline across the hero peak; clipped to the mountain it becomes the snow cap."""
    sx, sy = summit()
    line = sy + 0.075 * H
    rng = random.Random(seed)
    pts = [(sx - 0.2 * W, line)]
    x = sx - 0.2 * W
    while x < sx + 0.2 * W:
        x += rng.uniform(30, 70)
        pts.append((x, line + rng.uniform(-0.018, 0.022) * H + (x - sx) * 0.05))
    pts += [(sx + 0.2 * W, 0), (sx - 0.2 * W, 0)]
    return "M" + " L".join(f"{x:.1f} {y:.1f}" for x, y in pts) + " Z"


def shadow_face():
    """The flank away from the light (the light is to the right): left of a crease running down from
    the summit. Clipped to the mountain; its fill fades out to the left."""
    sx, sy = summit()
    crease = [(sx, sy - 4), (sx - 0.006 * W, sy + 0.05 * H), (sx + 0.002 * W, sy + 0.10 * H),
              (sx - 0.010 * W, sy + 0.17 * H), (sx - 0.004 * W, sy + 0.24 * H), (sx - 0.020 * W, SHORE)]
    pts = crease + [(sx - 0.25 * W, SHORE), (sx - 0.25 * W, sy - 4)]
    return "M" + " L".join(f"{x:.1f} {y:.1f}" for x, y in pts) + " Z"


def stars(seed, count):
    rng = random.Random(seed)
    out = []
    for _ in range(count):
        x = rng.uniform(0, W)
        y = (rng.random() ** 1.6) * 0.62 * H  # denser towards the top
        r = rng.choice([1.4, 1.8, 2.2, 2.2, 2.8, 3.4])
        o = rng.uniform(0.25, 0.9) * (1 - y / (0.75 * H))
        out.append(f'<circle cx="{x:.0f}" cy="{y:.0f}" r="{r}" opacity="{o:.2f}"/>')
    return "\n    ".join(out)


def svg(p):
    """p: the palette for one variant."""
    sx, sy = summit()
    light_x, light_y = p["light"]
    layers_svg = []
    for i, pts in enumerate(LAYERS):
        layers_svg.append(f'<path d="{path(pts, SHORE + 2)}" fill="url(#layer{i})"/>')
        if i == HERO_LAYER:
            layers_svg.append(f'<g clip-path="url(#hero)">'
                              f'<path d="{shadow_face()}" fill="url(#shade)"/>'
                              f'<path d="{snow_band(5)}" fill="url(#snow)"/></g>')

    # Each ridge runs from its own colour at the top into haze at its foot (where the next ridge
    # starts), which is what makes the layers recede.
    gradients = []
    for i, (top, foot) in enumerate(p["layers"]):
        y_top = min(y for _, y in LAYERS[i])
        y_foot = (sum(y for _, y in LAYERS[i + 1]) / len(LAYERS[i + 1]) + 0.02 * H) if i + 1 < len(LAYERS) else SHORE
        gradients.append(
            f'<linearGradient id="layer{i}" gradientUnits="userSpaceOnUse" x1="0" y1="{y_top:.0f}" x2="0" y2="{y_foot:.0f}">'
            f'<stop offset="0" stop-color="{top}"/><stop offset="1" stop-color="{foot}"/></linearGradient>')
    gradients.append(
        # Fades away from the summit, down and to the left, so the crease softens as it descends.
        f'<linearGradient id="shade" gradientUnits="userSpaceOnUse" x1="{sx:.0f}" y1="{sy:.0f}" x2="{sx - 0.17 * W:.0f}" y2="{sy + 0.35 * H:.0f}">'
        f'<stop offset="0" stop-color="{p["shadow"]}" stop-opacity="{p["shadow_opacity"]}"/>'
        f'<stop offset="1" stop-color="{p["shadow"]}" stop-opacity="0"/></linearGradient>')

    # The reflection is the land drawn upside down about the shoreline, so it shares the gradients.
    reflection = "".join(f'<path d="{path(pts, SHORE + 2)}" fill="url(#layer{i})"/>' for i, pts in enumerate(LAYERS))
    glitter = ""
    if p.get("glitter"):
        rng = random.Random(9)
        lines = []
        for k in range(46):
            y = SHORE + 24 + k * 15 + rng.uniform(-4, 4)
            spread = 60 + k * 9
            w = rng.uniform(0.25, 0.9) * spread
            x = light_x + rng.uniform(-spread, spread) * 0.5 - w / 2
            lines.append(f'<rect x="{x:.0f}" y="{y:.0f}" width="{w:.0f}" height="3" rx="1.5" opacity="{rng.uniform(0.15, 0.55) * (1 - k / 50):.2f}"/>')
        glitter = f'<g fill="{p["glitter"]}">' + "".join(lines) + "</g>"

    return f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" width="{W}" height="{H}">
  <!-- Generated by dev/branding/make_wallpapers.py; edit that and rerun. -->
  <defs>
    <linearGradient id="sky" x1="0" y1="0" x2="0" y2="1">
      {"".join(f'<stop offset="{o}" stop-color="{c}"/>' for o, c in p["sky"])}
    </linearGradient>
    <radialGradient id="halo" cx="0.5" cy="0.5" r="0.5">
      <stop offset="0" stop-color="{p["halo"]}" stop-opacity="{p["halo_opacity"]}"/>
      <stop offset="0.35" stop-color="{p["halo"]}" stop-opacity="{p["halo_opacity"] * 0.35:.2f}"/>
      <stop offset="1" stop-color="{p["halo"]}" stop-opacity="0"/>
    </radialGradient>
    <radialGradient id="wash" gradientUnits="userSpaceOnUse" cx="{light_x}" cy="{light_y}" r="{0.55 * W:.0f}">
      <stop offset="0" stop-color="{p["halo"]}" stop-opacity="{p["wash_opacity"]}"/>
      <stop offset="1" stop-color="{p["halo"]}" stop-opacity="0"/>
    </radialGradient>
    <radialGradient id="disc" cx="0.5" cy="0.5" r="0.5">
      <stop offset="0" stop-color="{p["disc"]}" stop-opacity="{p["disc_opacity"]}"/>
      <stop offset="0.82" stop-color="{p["disc"]}" stop-opacity="{p["disc_opacity"]}"/>
      <stop offset="1" stop-color="{p["disc"]}" stop-opacity="0"/>
    </radialGradient>
    <linearGradient id="snow" x1="0" y1="0" x2="1" y2="0.4">
      <stop offset="0" stop-color="{p["snow"][0]}"/><stop offset="1" stop-color="{p["snow"][1]}"/>
    </linearGradient>
    <linearGradient id="water" x1="0" y1="0" x2="0" y2="1">
      {"".join(f'<stop offset="{o}" stop-color="{c}" stop-opacity="{a}"/>' for o, c, a in p["water"])}
    </linearGradient>
    {"".join(gradients)}
    <clipPath id="hero"><path d="{path(LAYERS[HERO_LAYER], SHORE + 2)}"/></clipPath>
    <filter id="soften" x="-5%" y="-5%" width="110%" height="110%"><feGaussianBlur stdDeviation="6 3"/></filter>
    <filter id="grain" x="0" y="0" width="100%" height="100%">
      <feTurbulence type="fractalNoise" baseFrequency="0.85" numOctaves="2" seed="3"/>
      <feColorMatrix values="0 0 0 0 0.5  0 0 0 0 0.5  0 0 0 0 0.5  0 0 0 {p["grain"]} 0"/>
    </filter>
  </defs>
  <rect width="{W}" height="{H}" fill="url(#sky)"/>
  {f'<g fill="#ffffff">{stars(7, 220)}</g>' if p.get("stars") else ""}
  <circle cx="{light_x}" cy="{light_y}" r="{p["halo_r"]}" fill="url(#halo)"/>
  <circle cx="{light_x}" cy="{light_y}" r="{p["disc_r"]}" fill="url(#disc)"/>
  {"".join(layers_svg)}
  <rect x="0" y="0" width="{W}" height="{SHORE:.0f}" fill="url(#wash)"/>
  <g filter="url(#soften)" opacity="{p["reflection_opacity"]}" transform="matrix(1 0 0 -1 0 {2 * SHORE:.0f})">{reflection}</g>
  <rect x="0" y="{SHORE:.0f}" width="{W}" height="{H - SHORE:.0f}" fill="url(#water)"/>
  {glitter}
  <rect x="0" y="{SHORE - 1:.0f}" width="{W}" height="2" fill="{p["shoreline"]}" fill-opacity="0.35"/>
  <rect width="{W}" height="{H}" filter="url(#grain)"/>
</svg>
'''


LIGHT = dict(
    sky=[(0, "#8fa9ff"), (0.38, "#c3cdff"), (0.62, "#ecdcf8"), (0.80, "#fde4ee")],
    light=(int(0.70 * W), int(0.30 * H)), halo="#fff6ea", halo_opacity=0.95, halo_r=760,
    disc="#fffaf2", disc_r=88, disc_opacity=0.9,
    layers=[("#b4bdff", "#efe6fb"), ("#8390fb", "#c9baf4"), ("#6a6ae6", "#a690ec"), ("#4c49c4", "#7d62d6")],
    wash_opacity=0.24,
    snow=("#ffffff", "#e3e6ff"), shadow="#2e2386", shadow_opacity=0.30,
    water=[(0, "#d9d2ff", 0.55), (0.35, "#8f86f0", 0.55), (1, "#3f35a8", 0.85)],
    reflection_opacity=0.55, shoreline="#ffffff", grain=0.045,
)

DARK = dict(
    sky=[(0, "#05081a"), (0.45, "#11143a"), (0.68, "#251a52"), (0.80, "#3a2266")],
    stars=True,
    light=(int(0.70 * W), int(0.24 * H)), halo="#b9c8ff", halo_opacity=0.45, halo_r=520,
    disc="#e9eeff", disc_r=70, disc_opacity=0.92, glitter="#cfd9ff",
    layers=[("#252a68", "#3a2f78"), ("#2e3fa8", "#3c2f86"), ("#1d2270", "#2e2468"), ("#0e1136", "#1d1648")],
    wash_opacity=0.12,
    snow=("#dfe6ff", "#9eaaf0"), shadow="#05061a", shadow_opacity=0.45,
    water=[(0, "#2a2366", 0.5), (0.4, "#120f38", 0.75), (1, "#06061a", 0.95)],
    reflection_opacity=0.45, shoreline="#9fb0ff", grain=0.06,
)

# More scenes for the wallpaper picker: the same lake in other light.
DUSK = dict(  # a low sun going down behind the far ridges
    sky=[(0, "#3b2a6b"), (0.30, "#7a3f86"), (0.52, "#d06a7e"), (0.66, "#f39a6b"), (0.80, "#ffc98a")],
    light=(int(0.66 * W), int(0.47 * H)), halo="#ffb37a", halo_opacity=0.9, halo_r=820,
    disc="#ffe2b8", disc_r=96, disc_opacity=0.95, glitter="#ffd2a0",
    layers=[("#8a5aa8", "#e7a0a0"), ("#5b3f97", "#c9809a"), ("#3e2f7a", "#94658f"), ("#2a2160", "#5a3f7c")],
    wash_opacity=0.30,
    snow=("#ffe9e4", "#f4b8b4"), shadow="#2a1a50", shadow_opacity=0.32,
    water=[(0, "#f2a98a", 0.55), (0.4, "#8a5a9a", 0.62), (1, "#2a1f55", 0.9)],
    reflection_opacity=0.5, shoreline="#ffd9b0", grain=0.05,
)

GLACIER = dict(  # clear, cold daylight
    sky=[(0, "#6fb8e6"), (0.40, "#a9def0"), (0.66, "#dff4f5"), (0.80, "#f2fbf8")],
    light=(int(0.78 * W), int(0.20 * H)), halo="#ffffff", halo_opacity=0.8, halo_r=600,
    disc="#ffffff", disc_r=70, disc_opacity=0.9,
    layers=[("#a8d8e0", "#e6f6f4"), ("#6fb3cf", "#bfe3ea"), ("#3f8fb3", "#93cddb"), ("#22668f", "#4e9cb8")],
    wash_opacity=0.2,
    snow=("#ffffff", "#e2f3f7"), shadow="#174a6b", shadow_opacity=0.25,
    water=[(0, "#d4f1f4", 0.5), (0.35, "#79bcd2", 0.55), (1, "#1f5f86", 0.85)],
    reflection_opacity=0.55, shoreline="#ffffff", grain=0.04,
)

GRAPHITE = dict(  # a quiet, neutral night
    sky=[(0, "#101216"), (0.45, "#1d2027"), (0.68, "#2c3038"), (0.80, "#3a3f49")],
    stars=True,
    light=(int(0.74 * W), int(0.22 * H)), halo="#d8dde6", halo_opacity=0.3, halo_r=480,
    disc="#eef1f5", disc_r=60, disc_opacity=0.9, glitter="#d8dde6",
    layers=[("#3a3f49", "#4a505b"), ("#525a68", "#3d434f"), ("#2c3039", "#363b45"), ("#1b1e24", "#24282f")],
    wash_opacity=0.08,
    snow=("#e8ebf0", "#aab1bd"), shadow="#07080a", shadow_opacity=0.45,
    water=[(0, "#2c3038", 0.5), (0.4, "#16181d", 0.78), (1, "#08090b", 0.95)],
    reflection_opacity=0.4, shoreline="#aab1bd", grain=0.06,
)

if __name__ == "__main__":
    for name, palette in (("light", LIGHT), ("dark", DARK), ("dusk", DUSK), ("glacier", GLACIER),
                          ("graphite", GRAPHITE)):
        target = OUT / f"wallpaper-{name}.svg"
        target.write_text(svg(palette))
        print("wrote", target)
