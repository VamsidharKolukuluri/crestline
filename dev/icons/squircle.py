#!/usr/bin/env python3
"""Prints the SVG path of Crestline's icon tile: a full-bleed rounded square with continuous
corners, the shape the kit draws its app icons in (Sketch corners at 60% smoothing, which is the
iOS/macOS 26 icon curve). The corner radius is 22.37% of the side, as Apple's icon grid.

    python3 dev/icons/squircle.py [side, default 64]

The algorithm is Figma's corner smoothing (as published in "Desperately seeking squircles" and
the figma-squircle library): each corner is a short circular arc with a cubic curve easing into
each straight edge.
"""
import math
import sys

SMOOTHING = 0.6
RADIUS_RATIO = 0.2237


def corner_params(radius, smoothing):
    p = (1 + smoothing) * radius
    arc_measure = 90 * (1 - smoothing)
    arc_section = math.sin(math.radians(arc_measure / 2)) * radius * math.sqrt(2)
    angle_alpha = (90 - arc_measure) / 2
    p3_to_p4 = radius * math.tan(math.radians(angle_alpha / 2))
    angle_beta = 45 * smoothing
    c = p3_to_p4 * math.cos(math.radians(angle_beta))
    d = c * math.tan(math.radians(angle_beta))
    b = (p - arc_section - c - d) / 3
    a = 2 * b
    return a, b, c, d, p, arc_section


def path(side, smoothing=SMOOTHING, radius_ratio=RADIUS_RATIO):
    r = side * radius_ratio
    a, b, c, d, p, s = corner_params(r, smoothing)
    w = h = side
    f = lambda v: f"{v:.3f}".rstrip("0").rstrip(".")
    return " ".join([
        f"M {f(p)} 0",
        f"L {f(w - p)} 0",
        f"c {f(a)} 0 {f(a + b)} 0 {f(a + b + c)} {f(d)}",
        f"a {f(r)} {f(r)} 0 0 1 {f(s)} {f(s)}",
        f"c {f(d)} {f(c)} {f(d)} {f(b + c)} {f(d)} {f(a + b + c)}",
        f"L {f(w)} {f(h - p)}",
        f"c 0 {f(a)} 0 {f(a + b)} {f(-d)} {f(a + b + c)}",
        f"a {f(r)} {f(r)} 0 0 1 {f(-s)} {f(s)}",
        f"c {f(-c)} {f(d)} {f(-(b + c))} {f(d)} {f(-(a + b + c))} {f(d)}",
        f"L {f(p)} {f(h)}",
        f"c {f(-a)} 0 {f(-(a + b))} 0 {f(-(a + b + c))} {f(-d)}",
        f"a {f(r)} {f(r)} 0 0 1 {f(-s)} {f(-s)}",
        f"c {f(-d)} {f(-c)} {f(-d)} {f(-(b + c))} {f(-d)} {f(-(a + b + c))}",
        f"L 0 {f(p)}",
        f"c 0 {f(-a)} 0 {f(-(a + b))} {f(d)} {f(-(a + b + c))}",
        f"a {f(r)} {f(r)} 0 0 1 {f(s)} {f(-s)}",
        f"c {f(c)} {f(-d)} {f(b + c)} {f(-d)} {f(a + b + c)} {f(-d)}",
        "Z",
    ])


if __name__ == "__main__":
    print(path(float(sys.argv[1]) if len(sys.argv) > 1 else 64))
