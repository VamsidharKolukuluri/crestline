#!/usr/bin/env bash
# Rebuilds Crestline's device trees for the Samsung Galaxy Book4 Edge 15 from source.
#
# Fedora's kernel carries no tree for this laptop (Snapdragon X X1-26-100 / X Plus X1P-42-100,
# NP750XQB / NP750XQA). The source is the community port's patch against Linux 7.3
# (0001-...patch here, BSD-3-Clause, from Omarchy's linux-omarchy-aarch64 package, itself from
# ciscobugger/book4-edge-linux), compiled against the same kernel version Fedora Kinoite ships so
# the bindings match. The result lands in files/system/usr/share/crestline/snapdragon/ and is
# committed; install-snapdragon.sh copies it beside the kernel's own trees in the aarch64 image.
#
# Needs: curl, tar with xz, cpp (gcc), dtc (the "dtc" package: dtc, fdtoverlay). Any architecture.
#   dev/snapdragon/build-dtb.sh [kernel version, default 7.3.4]
set -euo pipefail

KVER=${1:-7.3.4}
here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)
out=$repo/files/system/usr/share/crestline/snapdragon
work=${WORK:-$(mktemp -d)}
name=x1p42100-samsung-galaxy-book4-edge-15

cd "$work"
if [[ ! -d linux-$KVER/arch/arm64/boot/dts/qcom ]]; then
  echo "==> Fetching the device tree sources of Linux $KVER"
  [[ -f linux-$KVER.tar.xz ]] || curl -fsSL -o "linux-$KVER.tar.xz" "https://cdn.kernel.org/pub/linux/kernel/v${KVER%%.*}.x/linux-$KVER.tar.xz"
  tar -xJf "linux-$KVER.tar.xz" --wildcards \
    "linux-$KVER/arch/arm64/boot/dts/qcom/*" \
    "linux-$KVER/include/dt-bindings/*" \
    "linux-$KVER/include/uapi/linux/input-event-codes.h" \
    "linux-$KVER/scripts/dtc/include-prefixes/*"
fi
cd "linux-$KVER"
if [[ ! -f arch/arm64/boot/dts/qcom/$name.dts ]]; then
  echo "==> Applying the Galaxy Book4 Edge 15 patch"
  patch -p1 < "$here/0001-arm64-dts-qcom-Add-the-Samsung-Galaxy-Book4-Edge-15.patch"
fi

compile() { # compile <source under arch/arm64/boot/dts/qcom> <output>
  cpp -nostdinc -I include -I scripts/dtc/include-prefixes -undef -D__DTS__ -x assembler-with-cpp \
    "arch/arm64/boot/dts/qcom/$1" -o "$work/$1.pre"
  dtc -I dts -O dtb -@ -q -o "$2" "$work/$1.pre"
}
mkdir -p "$out"
echo "==> Compiling $name.dtb"
compile "$name.dts" "$out/$name.dtb"
echo "==> Compiling the EL2 variant (boots the kernel as the hypervisor; some firmware needs it)"
compile x1-el2.dtso "$work/x1-el2.dtbo"
fdtoverlay -i "$out/$name.dtb" -o "$out/$name-el2.dtb" "$work/x1-el2.dtbo"
fdtget "$out/$name.dtb" / model compatible
sha256sum "$out"/*.dtb
