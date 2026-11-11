#!/usr/bin/env bash
# Shows "Crestline" in About This System, the boot menu and `hostnamectl`.
# ID stays "fedora" so tools that check the distro keep working.
set -euo pipefail

sed -i \
  -e 's/^NAME=.*/NAME="Crestline"/' \
  -e 's/^PRETTY_NAME=.*/PRETTY_NAME="Crestline (based on Fedora)"/' \
  /usr/lib/os-release
