#!/bin/sh
# build.sh - PIXIPOGO.ELF on Toor7 (English edition): OLLX 12 compiles the modules in link.txt, clang assembles, ld.lld links with rtu1 + mesh8.s
set -e
cd "$(dirname "$0")"
L=$(cat link.txt)
LM=""; for m in $L; do LM="$LM $m.Mod"; done
OLLX_MODULE="$LM" java -cp /home/claude/ollx12/clase:/home/claude/oberonc/bin Ollx | grep -v "\.ll$" || true
O=""; for m in $L; do [ -f $m.ll ] || { echo "no $m.ll"; exit 1; }; case $m in Plasa*|Mesh*) continue;; esac
  clang --target=x86_64-unknown-none -ffreestanding -fno-pic -mcmodel=large -mno-red-zone -O2 -Wno-override-module -c $m.ll -o $m.o; O="$O $m.o"; done
clang --target=x86_64-unknown-none -c mesh8.s -o mesh8.o
clang --target=x86_64-unknown-none -c rtu1.s -o rtu1.o
ld.lld -T user22.ld rtu1.o mesh8.o $O -o PIXIPOGO.ELF
ls -l PIXIPOGO.ELF
