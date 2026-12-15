#!/bin/sh
# build.sh - INIT.ELF, the first ring 3 program of Toor7, without C: rtu1.s (assembly) + Maths1, Font1, Init3 (Oberon).
# OLLX compiles the modules (Maths1 first, the program last), clang only assembles the .ll files and rtu1.s, ld.lld links.
set -e
cd "$(dirname "$0")"
OLLX_MODULE="Maths1.Mod Font1.Mod Init3.Mod" java -cp /home/claude/ollx12/clase:/home/claude/oberonc/bin Ollx
for m in Maths1 Font1 Init3; do
  clang --target=x86_64-unknown-none -ffreestanding -fno-pic -mcmodel=large -mno-red-zone -O2 -Wno-override-module -c $m.ll -o $m.o
done
clang --target=x86_64-unknown-none -c rtu1.s -o rtu1.o
ld.lld -T user22.ld rtu1.o Maths1.o Font1.o Init3.o -o INIT.ELF
