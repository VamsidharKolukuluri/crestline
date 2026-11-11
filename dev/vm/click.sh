#!/usr/bin/env bash
# Moves the VM's pointer to x,y (screen pixels, 1920x1080) and optionally clicks:
#   dev/vm/click.sh 960 540          # move and left-click
#   dev/vm/click.sh 960 540 move     # move only (hover)
# Uses QMP because the HMP monitor's mouse_move only sends relative motion, which the tablet ignores.
set -euo pipefail
cd "$(dirname "$0")"
source ./common.sh

python3 -I - "$VM_DIR/qmp.sock" "$1" "$2" "${3:-click}" <<'PYEOF'
import json, socket, sys, time

sock_path, x, y, action = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), sys.argv[4]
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
cmd("input-send-event", events=[abs_("x", x, 1920), abs_("y", y, 1080)])
if action == "click":
    time.sleep(0.1)
    for down in (True, False):
        cmd("input-send-event", events=[{"type": "btn", "data": {"button": "left", "down": down}}])
        time.sleep(0.05)
PYEOF
