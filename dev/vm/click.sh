#!/usr/bin/env bash
# Moves the VM's pointer to x,y (screen pixels, 1920x1080) and optionally clicks:
#   dev/vm/click.sh 960 540          # move and left-click
#   dev/vm/click.sh 960 540 move     # move only (hover)
#   dev/vm/click.sh 960 540 right    # move and right-click
#   dev/vm/click.sh 900 1040 drag 1100 1040   # press, drag to 1100,1040, release
# Uses QMP because the HMP monitor's mouse_move only sends relative motion, which the tablet ignores.
set -euo pipefail
cd "$(dirname "$0")"
source ./common.sh

python3 -I - "$VM_DIR/qmp.sock" "$1" "$2" "${3:-click}" "${4:-0}" "${5:-0}" <<'PYEOF'
import json, socket, sys, time

sock_path, x, y, action = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), sys.argv[4]
x2, y2 = int(sys.argv[5]), int(sys.argv[6])
s = socket.socket(socket.AF_UNIX)
s.connect(sock_path)
f = s.makefile("rw")

def cmd(execute, **arguments):
    f.write(json.dumps({"execute": execute, "arguments": arguments} if arguments else {"execute": execute}) + "\n")
    f.flush()
    while True:
        reply = json.loads(f.readline())
        if "return" in reply or "error" in reply:
            if "error" in reply:
                sys.exit(f"QMP error: {reply['error']}")
            return reply

f.readline()  # greeting
cmd("qmp_capabilities")
abs_ = lambda axis, v, size: {"type": "abs", "data": {"axis": axis, "value": v * 32767 // size}}
# Glide in over a few steps like a real mouse: Qt menus ignore clicks until the pointer has moved inside them.
for step in range(10, -1, -1):
    cmd("input-send-event", events=[abs_("x", x - step * 3, 1920), abs_("y", y, 1080)])
    time.sleep(0.02)
if action in ("click", "right"):
    button = "right" if action == "right" else "left"
    time.sleep(0.1)
    for down in (True, False):
        cmd("input-send-event", events=[{"type": "btn", "data": {"button": button, "down": down}}])
        time.sleep(0.05)
if action == "drag":
    btn = lambda down: cmd("input-send-event", events=[{"type": "btn", "data": {"button": "left", "down": down}}])
    btn(True)
    steps = 20
    for i in range(1, steps + 1):
        cmd("input-send-event", events=[abs_("x", x + (x2 - x) * i // steps, 1920), abs_("y", y + (y2 - y) * i // steps, 1080)])
        time.sleep(0.03)
    btn(False)
PYEOF
