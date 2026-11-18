# Crestline on a Snapdragon X laptop (Samsung Galaxy Book4 Edge 15)

Status: **untested on the hardware.** Everything below is assembled from Fedora's own
Snapdragon notes and the community port of this laptop; the device tree compiles against the
kernel Crestline ships, but nobody has booted this image on a Galaxy Book4 Edge 15 yet. Expect to
iterate. Keep Windows on the disk: firmware updates come through it, and so does the
Qualcomm driver pack the setup script downloads.

## What the laptop needs that an x86 PC does not

| Need | Why | Where Crestline covers it |
|---|---|---|
| A device tree | The laptop's firmware describes the hardware in ACPI tables Linux cannot use on this SoC; the kernel needs a `.dtb` for this exact board. Fedora's kernel has none for the 15" Book4 Edge (only the 14" and 16" X Elite models are upstream). | `files/system/usr/share/crestline/snapdragon/x1p42100-samsung-galaxy-book4-edge-15.dtb` (and an `-el2` variant), compiled from the community port's source by `dev/snapdragon/build-dtb.sh`; installed beside the kernel's trees in the aarch64 image. |
| Secure Boot off | GRUB refuses the `devicetree` command under Secure Boot. | Documented; set in the laptop's firmware setup (F2 at power-on). |
| Kernel options | Fedora's documented options for Snapdragon X: `clk_ignore_unused pd_ignore_unused systemd.tpm2_wait=0`. | `crestline-snapdragon-setup` adds them with `rpm-ostree kargs`. |
| Firmware signed for this board | The audio DSP, compute DSP, GPU zap shader and video decoder need firmware Samsung signed for this board; linux-firmware cannot carry it. It ships inside Samsung's Windows Qualcomm driver pack. | `crestline-snapdragon-setup` downloads the pack (checked against its SHA-256), unpacks the ten files the device tree names into `/var/lib/firmware`, and points the kernel there with `firmware_class.path`. Nothing in the pack is executed. |

Known not to work in the community port as of November 2026: the camera, USB-C charging
(the charger controller needs Samsung's Windows-only EC driver), and speaker channel mapping may
be off. Wi-Fi, Bluetooth, display, keyboard, touchpad, the internal UFS drive and sound are
reported working on the X Plus (NP750XQA) variant; the X (X1-26-100, NP750XQB) variant is the
same board and uses the same tree.

## Install

Fedora's official path for these laptops is the Fedora 44 aarch64 **Workstation** Live ISO
(fedoraproject.org/wiki/Snapdragon_WoA_Laptop_Install); Kinoite's installer ISO has not been
reported to boot on them. So the sequence is: boot the Workstation live USB with Crestline's
device tree, then install Crestline onto the disk from that live session with `bootc`.

1. **In Windows:** install all pending Samsung and Windows updates (firmware), then shrink the
   Windows partition to leave at least 64 GB free. Reboot into firmware setup (F2) and turn
   Secure Boot off.
2. **Make two USB sticks** on another computer: the Fedora 44 Workstation aarch64 Live ISO
   written with Fedora Media Writer, and a plain FAT-formatted stick holding
   `x1p42100-samsung-galaxy-book4-edge-15.dtb` from this repo at its top level.
3. **Boot the live USB** (F10 at power-on for the boot menu). At the GRUB menu press `e`, and
   above the line starting with `linux` add a line that loads the tree from the second stick:
   ```
   search --no-floppy --file /x1p42100-samsung-galaxy-book4-edge-15.dtb --set=dt
   devicetree ($dt)/x1p42100-samsung-galaxy-book4-edge-15.dtb
   ```
   then append to the end of the `linux` line:
   ```
   clk_ignore_unused pd_ignore_unused systemd.tpm2_wait=0 modprobe.blacklist=qcom_q6v5_pas
   ```
   and press Ctrl+X. (Fedora 44's live kernel can also pick a tree itself, but only for the
   laptops it knows; this one is not among them.)
4. **In the live session**, connect to Wi-Fi, open a terminal and install Crestline onto the
   free space. The disk is `/dev/nvme0n1`; `bootc install to-disk` wipes the *whole* disk, so to
   keep Windows use the existing-filesystem route:
   ```
   sudo dnf install -y podman
   # make an ext4 root in the free space with GNOME Disks or parted, mount it at /mnt, then:
   sudo podman run --rm --privileged --pid=host --security-opt label=type:unconfined_t \
     -v /dev:/dev -v /var/lib/containers:/var/lib/containers -v /mnt:/target \
     ghcr.io/vamsidharkolukuluri/crestline-arm64:latest \
     bootc install to-filesystem --karg=clk_ignore_unused --karg=pd_ignore_unused \
       --karg=systemd.tpm2_wait=0 /target
   ```
   (The image is private at the moment: `podman login ghcr.io` with a token first.)
5. **Before rebooting**, give the new GRUB the tree too, from the live session:
   ```
   sudo mkdir -p /target/boot/dtb
   sudo cp /run/media/*/*/x1p42100-samsung-galaxy-book4-edge-15.dtb /target/boot/dtb/
   sudo grub2-editenv /target/boot/grub2/grubenv set devicetree=/dtb/x1p42100-samsung-galaxy-book4-edge-15.dtb
   ```
   Fedora's GRUB applies the `devicetree` variable to every boot entry that names no tree of its
   own, and ostree never rewrites `grubenv`, so this survives updates.
6. **Reboot into Crestline**, log in, and run the rest of the setup (firmware, options):
   ```
   sudo crestline-snapdragon-setup
   ```
   then reboot once more. Sound, the GPU's zap shader and video decoding depend on this step.

If the first boot after step 5 stalls, try the EL2 tree (`...-edge-15-el2.dtb`) in the same
places; some firmware revisions hand the kernel to EL2.

## Where the pieces come from

- Device tree source: `dev/snapdragon/0001-arm64-dts-qcom-Add-the-Samsung-Galaxy-Book4-Edge-15.patch`,
  BSD-3-Clause, by ciscobugger (book4-edge-linux) via Birk Skyum's Omarchy packaging, against
  Linux 7.3. Fedora Kinoite 43 and 44 ship kernel 7.3.4, which is what the tree is compiled
  against. When Fedora moves to a kernel whose bindings differ, rebuild with
  `dev/snapdragon/build-dtb.sh <version>` and check the result boots.
- Firmware list and the driver pack's checksum: the same port's firmware recipe
  (Samsung driver pack 2.5.30.1086 for the NP750XQB, `BASW-A4325A01_1063.zip`).
- Kernel options and the first-boot notes: Fedora's "Snapdragon WoA Laptop Install" wiki page.
- The upstream 14"/16" Galaxy Book4 Edge trees (X1E80100), for comparison: Linux 7.x
  `arch/arm64/boot/dts/qcom/x1e80100-samsung-galaxy-book4-edge*.dts`.

## The aarch64 image itself

`recipes/recipe-arm64.yml` builds `ghcr.io/<owner>/crestline-arm64` on Fedora's own Kinoite 43
image (Universal Blue, the x86_64 base, publishes no aarch64 build), with the same modules as the
x86_64 image. What it lacks against the x86_64 image is Universal Blue's extras: RPM Fusion
codecs and their update timers. It builds natively on GitHub's `ubuntu-24.04-arm` runner.
