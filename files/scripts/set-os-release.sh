#!/usr/bin/env bash
# Shows "Crestline" and its logo in About This Computer, the boot menu and `hostnamectl`.
# ID stays "fedora" so tools that check the distro keep working.
set -euo pipefail

os_release=/usr/lib/os-release

sed -i \
  -e 's/^NAME=.*/NAME="Crestline"/' \
  -e 's/^PRETTY_NAME=.*/PRETTY_NAME="Crestline (based on Fedora)"/' \
  "$os_release"

# Icon name for the logo (found in /usr/share/pixmaps).
if grep -q '^LOGO=' "$os_release"; then
  sed -i 's/^LOGO=.*/LOGO=crestline-logo/' "$os_release"
else
  echo 'LOGO=crestline-logo' >> "$os_release"
fi
