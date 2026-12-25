#!/bin/sh
# bg1i.sh: Toor7 Gate 1i -> GATE1i.EFI (OLLX = the native compiler; clang and lld-link only assemble and link). Fonts.Mod is the one of the Oberon.
set -e
O=${OLLX:-../native/OLLX.ELF}
$O Uefi.Mod Kern.Mod Fonts.Mod Pen1.Mod Gate1i.Mod | grep -v '\.ll$' || true
L=""; for m in Kern Fonts Pen1 Gate1i; do sed -e '/^target /d' $m.ll > k_$m.ll
clang --target=x86_64-unknown-windows -ffreestanding -mno-red-zone -Oz -Wno-override-module -c k_$m.ll -o $m.o; L="$L $m.o"; done
clang --target=x86_64-unknown-windows -c uefi8.s -o gate_asm.o
lld-link /nologo /subsystem:efi_application /entry:efi_main /nodefaultlib /timestamp:0 /out:GATE1i.EFI $L gate_asm.o
ls -l GATE1i.EFI
