#!/bin/sh
# bg1e.sh: Toor7 Gate 1e -> GATE1e.EFI (OLLX=path of the native compiler, ollx13 or ollx14; clang and lld-link only assemble and link)
set -e
O=${OLLX:-../native/OLLX.ELF}
$O Uefi.Mod Empty.Mod | grep -v '\.ll$' || true
$O Gate1e.Mod | grep -v '\.ll$' || true
sed -e '/^target /d' Gate1e.ll > k_Gate1e.ll
clang --target=x86_64-unknown-windows -ffreestanding -mno-red-zone -Oz -Wno-override-module -c k_Gate1e.ll -o Gate1e.o
clang --target=x86_64-unknown-windows -c uefi4.s -o gate_asm.o
lld-link /nologo /subsystem:efi_application /entry:efi_main /nodefaultlib /out:GATE1e.EFI Gate1e.o gate_asm.o
ls -l GATE1e.EFI
