#!/usr/bin/env bash
# Saves the VM's screen as a PNG: dev/vm/screenshot.sh [out.png]
set -euo pipefail
cd "$(dirname "$0")"
source ./common.sh

out="$(cd "$(dirname "${1:-screenshot.png}")" && pwd)/$(basename "${1:-screenshot.png}")"
ppm="${out%.png}.ppm"
echo "screendump $ppm" | nc -U -w 2 "$VM_DIR/monitor.sock" >/dev/null
sleep 1
sips -s format png "$ppm" --out "$out" >/dev/null
rm -f "$ppm"
echo "$out"
