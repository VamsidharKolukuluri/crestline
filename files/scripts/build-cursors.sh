#!/usr/bin/env bash
# Crestline's pointers, as a cursor theme. The shapes are Crestline's own SVGs drawn to the macOS 27
# kit's pointer metrics (files/system/usr/share/crestline/cursors: a 32px canvas, black with a white
# outline, the beachball for waiting); this renders them at four sizes with rsvg-convert and packs
# them with xcursorgen, with the X cursor names and aliases from cursors.json. Shapes not drawn fall
# back to Breeze's through the theme's Inherits line.
set -euo pipefail

src=/usr/share/crestline/cursors
theme=/usr/share/icons/Crestline-cursors
manifest="$src/cursors.json"

if ! command -v xcursorgen >/dev/null; then
  echo "==> Installing xcursorgen"
  dnf install -y -q xcursorgen
fi

workdir="$(mktemp -d)"
trap 'rm -rf "$workdir"' EXIT
rm -rf "$theme"
mkdir -p "$theme/cursors"

python3 - "$manifest" "$src" "$workdir" "$theme/cursors" <<'PY'
import json, os, subprocess, sys
manifest, src, work, out = sys.argv[1:5]
m = json.load(open(manifest))
canvas = m["canvas"]
for name, c in m["cursors"].items():
    lines = []
    for size in m["sizes"]:
        scale = size / canvas
        for frame in c["frames"]:
            png = os.path.join(work, f"{frame}-{size}.png")
            subprocess.run(["rsvg-convert", "-w", str(size), "-h", str(size), os.path.join(src, frame + ".svg"), "-o", png], check=True)
            hx, hy = (round(c["hotspot"][0] * scale), round(c["hotspot"][1] * scale))
            delay = f" {m['frame_delay_ms']}" if len(c["frames"]) > 1 else ""
            lines.append(f"{size} {hx} {hy} {png}{delay}")
    cfg = os.path.join(work, name + ".cursor")
    open(cfg, "w").write("\n".join(lines) + "\n")
    subprocess.run(["xcursorgen", cfg, os.path.join(out, name)], check=True)
    for alias in c["aliases"]:
        target = os.path.join(out, alias)
        if os.path.lexists(target):
            os.remove(target)
        os.symlink(name, target)
print(f"==> {len(m['cursors'])} pointers packed")
PY

cat > "$theme/index.theme" <<'EOF'
[Icon Theme]
Name=Crestline
Comment=Crestline's pointers: the macOS 27 kit's metrics, drawn fresh
Inherits=breeze_cursors
EOF
cat > "$theme/cursor.theme" <<'EOF'
[Icon Theme]
Name=Crestline
Inherits=breeze_cursors
EOF

ls "$theme/cursors/default" "$theme/cursors/pointer" "$theme/cursors/text" "$theme/cursors/wait" >/dev/null
echo "==> Cursor theme installed"
