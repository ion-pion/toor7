#!/bin/sh
# bg1.sh: Toor7 Gate 1 -> GATE1.EFI (Gate1.Mod through OLLX + uefi3.s; no C, no Limine)
set -e
cd /home/claude/poarta
cp Uefi.Mod Gate1.Mod ../ollx/
(cd ../ollx && OLLX_MODULE="Uefi.Mod Gol.Mod" java -cp clase:/home/claude/oberonc/bin Ollx >/dev/null 2>&1 && OLLX_MODULE="Gate1.Mod" java -cp clase:/home/claude/oberonc/bin Ollx 2>&1 | grep -v "Picked\|\.ll$" || true)
sed -e '/^target /d' ../ollx/Gate1.ll > k_Gate1.ll
clang --target=x86_64-unknown-windows -ffreestanding -mno-red-zone -Oz -Wno-override-module -c k_Gate1.ll -o Gate1.o
clang --target=x86_64-unknown-windows -c uefi3.s -o uefi3.o
lld-link /nologo /subsystem:efi_application /entry:efi_main /nodefaultlib /out:GATE1.EFI Gate1.o uefi3.o
ls -l GATE1.EFI
