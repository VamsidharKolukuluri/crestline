# Shared settings for the Crestline dev VM scripts. Sourced, not run.
RELEASE="${RELEASE:-45}"
VM_DIR="${VM_DIR:-$HOME/VMs/crestline-dev}"
SSH_PORT="${SSH_PORT:-2222}"
VNC_DISPLAY="${VNC_DISPLAY:-1}" # vnc://localhost:5901
KS_PORT="${KS_PORT:-8765}"
QEMU_SHARE="$(brew --prefix qemu)/share/qemu"

qemu_base_args=(
  -machine virt -accel hvf -cpu host
  -smp 6 -m 8G
  -drive "if=pflash,format=raw,readonly=on,file=$QEMU_SHARE/edk2-aarch64-code.fd"
  -drive "if=pflash,format=raw,file=$VM_DIR/efivars.fd"
  -drive "if=virtio,format=qcow2,file=$VM_DIR/disk.qcow2"
  -netdev "user,id=net0,hostfwd=tcp:127.0.0.1:$SSH_PORT-:22"
  -device virtio-net-pci,netdev=net0
  -device qemu-xhci -device usb-kbd -device usb-tablet
)

vm_ssh() {
  ssh -q -i "$VM_DIR/id_ed25519" -p "$SSH_PORT" \
    -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 \
    crest@127.0.0.1 "$@"
}
