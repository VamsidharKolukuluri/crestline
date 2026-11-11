#!/usr/bin/env bash
# Boots the Crestline dev VM in the background.
#   Screen:      vnc://localhost:5901 (Finder > Go > Connect to Server, password not needed)
#   SSH:         ssh -i ~/VMs/crestline-dev/id_ed25519 -p 2222 crest@127.0.0.1   (password: crestline)
#   Screenshot:  dev/vm/screenshot.sh out.png
#   Stop:        dev/vm/stop.sh
set -euo pipefail
cd "$(dirname "$0")"
source ./common.sh

if [[ -e "$VM_DIR/qemu.pid" ]] && kill -0 "$(cat "$VM_DIR/qemu.pid")" 2>/dev/null; then
  echo "VM is already running."
  exit 0
fi

qemu-system-aarch64 "${qemu_base_args[@]}" \
  -device virtio-gpu-pci,xres=1920,yres=1080 -display none -vnc "127.0.0.1:$VNC_DISPLAY" \
  -monitor "unix:$VM_DIR/monitor.sock,server,nowait" \
  -qmp "unix:$VM_DIR/qmp.sock,server,nowait" \
  -serial "file:$VM_DIR/console.log" \
  -daemonize -pidfile "$VM_DIR/qemu.pid"

echo "==> Booting; waiting for SSH"
for _ in $(seq 1 90); do
  if vm_ssh true 2>/dev/null; then
    echo "==> VM is up (screen: vnc://localhost:$((5900 + VNC_DISPLAY)))"
    exit 0
  fi
  sleep 2
done
echo "SSH didn't come up within 3 minutes; check $VM_DIR/console.log" >&2
exit 1
