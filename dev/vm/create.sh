#!/usr/bin/env bash
# Creates the Crestline dev VM: an unattended Fedora KDE install on Apple Silicon (QEMU + HVF).
# Takes 20-40 minutes depending on your connection; the VM powers off when done.
set -euo pipefail
cd "$(dirname "$0")"
source ./common.sh

if [[ -e "$VM_DIR/disk.qcow2" ]]; then
  echo "$VM_DIR/disk.qcow2 already exists. Delete $VM_DIR to start over." >&2
  exit 1
fi
mkdir -p "$VM_DIR"

base="https://dl.fedoraproject.org/pub/fedora/linux/releases/$RELEASE/Everything/aarch64/os"
echo "==> Downloading Fedora $RELEASE installer kernel"
curl -fL -C - -o "$VM_DIR/vmlinuz" "$base/images/pxeboot/vmlinuz"
curl -fL -C - -o "$VM_DIR/initrd.img" "$base/images/pxeboot/initrd.img"

[[ -e "$VM_DIR/id_ed25519" ]] || ssh-keygen -q -t ed25519 -N "" -C crestline-dev -f "$VM_DIR/id_ed25519"
sed -e "s|@SSH_PUBKEY@|$(cat "$VM_DIR/id_ed25519.pub")|" -e "s|@RELEASE@|$RELEASE|g" ks.cfg.in > "$VM_DIR/ks.cfg"

qemu-img create -q -f qcow2 "$VM_DIR/disk.qcow2" 40G
cp "$QEMU_SHARE/edk2-arm-vars.fd" "$VM_DIR/efivars.fd"

# Serve the kickstart to the installer (the host is 10.0.2.2 from inside the VM).
python3 -m http.server "$KS_PORT" --bind 127.0.0.1 --directory "$VM_DIR" >/dev/null 2>&1 &
server_pid=$!
trap 'kill $server_pid 2>/dev/null || true' EXIT

echo "==> Installing Fedora $RELEASE KDE (watch: vnc://localhost:$((5900 + VNC_DISPLAY)), log: $VM_DIR/install.log)"
qemu-system-aarch64 "${qemu_base_args[@]}" \
  -kernel "$VM_DIR/vmlinuz" -initrd "$VM_DIR/initrd.img" \
  -append "inst.ks=http://10.0.2.2:$KS_PORT/ks.cfg inst.repo=$base inst.text console=ttyAMA0" \
  -device virtio-gpu-pci -display none -vnc "127.0.0.1:$VNC_DISPLAY" \
  -serial "file:$VM_DIR/install.log"

echo "==> Install finished. Start the VM with dev/vm/run.sh"
