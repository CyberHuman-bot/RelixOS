#!/usr/bin/env bash
# Boot the newest RelixOS ISO in QEMU, with a virtual disk to install onto.
#
#   ./run-vm.sh            boot the ISO (UEFI)
#   ./run-vm.sh --bios     boot the ISO (legacy BIOS)
#   ./run-vm.sh --disk     boot the installed system from the virtual disk (no ISO)
#   ./run-vm.sh --reset    delete the virtual disk and UEFI vars, start fresh
#
# Needs: qemu-desktop edk2-ovmf   (sudo pacman -S --needed qemu-desktop edk2-ovmf)
set -euo pipefail

ROOT=$(cd "$(dirname "$0")" && pwd)
VM=$ROOT/out/vm
DISK=$VM/disk.qcow2
VARS=$VM/OVMF_VARS.4m.fd
OVMF_CODE=/usr/share/edk2/x64/OVMF_CODE.4m.fd
OVMF_VARS=/usr/share/edk2/x64/OVMF_VARS.4m.fd

die() { printf '\e[31merror:\e[0m %s\n' "$*" >&2; exit 1; }

boot=uefi; use_iso=1
for a in "$@"; do
  case $a in
    --bios)  boot=bios ;;
    --disk)  use_iso=0 ;;
    --reset) rm -rf "$VM"; echo "VM reset."; exit 0 ;;
    *) die "unknown option $a" ;;
  esac
done

command -v qemu-system-x86_64 >/dev/null || die "QEMU missing: sudo pacman -S --needed qemu-desktop edk2-ovmf"
mkdir -p "$VM"
[[ -f $DISK ]] || qemu-img create -f qcow2 "$DISK" 30G >/dev/null

args=(
  -enable-kvm -machine q35 -cpu host -smp 4 -m 4G
  # virtio GPU with host OpenGL: MangoWC (wlroots) needs a real render node
  -device virtio-vga-gl -display gtk,gl=on
  -device virtio-net-pci,netdev=n0 -netdev user,id=n0
  -device qemu-xhci -device usb-tablet
  -audiodev pipewire,id=snd0 -device ich9-intel-hda -device hda-output,audiodev=snd0
  -drive "file=$DISK,if=virtio,format=qcow2"
)

if [[ $boot == uefi ]]; then
  [[ -f $OVMF_CODE ]] || die "UEFI firmware missing: sudo pacman -S edk2-ovmf"
  [[ -f $VARS ]] || cp "$OVMF_VARS" "$VARS"
  args+=(-drive "if=pflash,format=raw,readonly=on,file=$OVMF_CODE" -drive "if=pflash,format=raw,file=$VARS")
fi

if (( use_iso )); then
  iso=$(ls -t "$ROOT"/out/iso/relixos-*.iso 2>/dev/null | head -1)
  [[ -n $iso ]] || die "no ISO in out/iso — run ./build.sh first"
  echo "Booting $iso ($boot)"
  args+=(-cdrom "$iso" -boot order=d,menu=on)
else
  args+=(-boot order=c)
fi

exec qemu-system-x86_64 "${args[@]}"
