#!/usr/bin/env bash
# Puts Crestline's device trees for Snapdragon X laptops next to the kernel's own, on aarch64 images.
# Fedora's kernel ships no tree for the Samsung Galaxy Book4 Edge 15 (Snapdragon X / X Plus,
# NP750XQA and NP750XQB); Crestline carries one compiled from the community's out-of-tree source
# (see dev/snapdragon/). The copy under /usr/lib/modules/<kernel>/dtb/ travels with the kernel
# into /boot/ostree/ on every deployment; `crestline-snapdragon-setup` points GRUB at it.
# A no-op on x86_64, where the kernel has no dtb directory.
set -euo pipefail

src=/usr/share/crestline/snapdragon
shopt -s nullglob
installed=0
for dtbdir in /usr/lib/modules/*/dtb; do
  [[ -d $dtbdir ]] || continue
  mkdir -p "$dtbdir/qcom"
  for dtb in "$src"/*.dtb; do
    install -m 644 "$dtb" "$dtbdir/qcom/$(basename "$dtb")"
    installed=$((installed + 1))
  done
done
echo "==> Snapdragon device trees: $installed installed ($(uname -m))"
