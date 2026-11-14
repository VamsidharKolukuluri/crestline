#!/usr/bin/env bash
# Sends keys to the VM through QEMU's monitor:
#   dev/vm/key.sh esc                   # one key (QEMU key names: ret, esc, spc, meta_l-q, ctrl-u ...)
#   dev/vm/key.sh meta_l-w esc          # several, in order
#   dev/vm/key.sh --type "ls -l"        # types text (letters, digits, space . - / , and capitals)
# Useful with screenshot.sh and click.sh for checking things unattended.
set -euo pipefail
cd "$(dirname "$0")"
source ./common.sh

send() { echo "sendkey $1" | nc -U -w 2 "$VM_DIR/monitor.sock" >/dev/null; }

if [[ "${1:-}" == "--type" ]]; then
  text="${2:-}"
  for ((i = 0; i < ${#text}; i++)); do
    ch="${text:i:1}"
    case "$ch" in
      ' ') name=spc ;; '.') name=dot ;; '-') name=minus ;; '/') name=slash ;; ',') name=comma ;;
      [A-Z]) name="shift-$(tr '[:upper:]' '[:lower:]' <<<"$ch")" ;;
      *) name="$ch" ;;
    esac
    send "$name"
    sleep 0.08
  done
else
  for key in "$@"; do
    send "$key"
    sleep 0.15
  done
fi
