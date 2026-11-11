#!/usr/bin/env bash
# Shuts the Crestline dev VM down cleanly.
set -euo pipefail
cd "$(dirname "$0")"
source ./common.sh

vm_ssh sudo systemctl poweroff 2>/dev/null || echo "system_powerdown" | nc -U -w 2 "$VM_DIR/monitor.sock" >/dev/null
echo "==> Shutting down"
