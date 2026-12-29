#!/usr/bin/env bash
set -euo pipefail
umask 077

fail() { echo "$*" >&2; exit 1; }
usage() { fail "Uso: $0 check | nixos | arch-install ISO DIRETÓRIO_NOVO | arch DIRETÓRIO"; }

case ${1:-} in
    check|nixos) [[ $# == 1 ]] || usage ;;
    arch-install) [[ $# == 3 && -f $2 && -r $2 ]] || usage ;;
    arch) [[ $# == 2 && -f $2/base.qcow2 ]] || usage ;;
    *) usage ;;
esac

python3 - <<'PY'
import fcntl
import os
try:
    with open("/dev/kvm", "r+b", buffering=0) as kvm:
        if fcntl.ioctl(kvm, 0xAE00, 0) != 12:  # KVM_GET_API_VERSION
            raise SystemExit("API KVM incompatível")
        os.close(fcntl.ioctl(kvm, 0xAE01, 0))  # KVM_CREATE_VM
except OSError as error:
    raise SystemExit(f"Falha ao criar VM em /dev/kvm: {error}")
print("KVM criou uma VM vazia com sucesso.")
PY

project=$(cd "$(dirname "$0")/.." && pwd)
case $1 in
    check) exit 0 ;;
    nixos) cd "$project"; exec nix build -L .#vm-test ;;
esac

[[ $(uname -m) == x86_64 ]] || fail 'O ensaio Arch requer x86_64.'
build() { (cd "$project" && nix build --no-link --print-out-paths ".#$1"); }
qemu=$(build arch-qemu)/bin
display=(-display gtk)
if [[ ${HEADLESS:-0} == 1 ]]; then
    display=(-display none -monitor stdio)
fi

if [[ $1 == arch-install ]]; then
    iso=$(realpath -- "$2")
    mkdir -- "$3"
    disk=$(realpath -- "$3")/base.qcow2
    "$qemu/qemu-img" create -f qcow2 "$disk" 32G
    boot=(-boot once=d -drive "file=${iso//,/,,},media=cdrom,format=raw,readonly=on" -nic user,model=virtio-net-pci)
else
    media=$(build arch-media)
    temp=$(mktemp -d)
    trap 'rm -rf -- "$temp"' EXIT
    disk=$temp/session.qcow2
    "$qemu/qemu-img" create -f qcow2 -F qcow2 -b "$(realpath -- "$2/base.qcow2")" "$disk"
    boot=(-drive "file=$media,media=cdrom,format=raw,readonly=on" -nic none)
fi

"$qemu/qemu-system-x86_64" -accel kvm -cpu host -smp 2 -m 4096 -vga virtio \
    -drive "file=${disk//,/,,},if=virtio,format=qcow2" "${boot[@]}" "${display[@]}"
