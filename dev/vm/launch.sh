#!/usr/bin/env bash
# Starts an app inside the VM's desktop session: dev/vm/launch.sh dolphin [args...]
set -euo pipefail
cd "$(dirname "$0")"
source ./common.sh

vm_ssh "XDG_RUNTIME_DIR=/run/user/1000 systemd-run --user --quiet --collect $(printf '%q ' "$@")"
