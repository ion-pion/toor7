#!/bin/sh
# KEYTEST.ELF: a test fairy that prints every key it takes (Toor7-84). Needs Maths1 Graphics1 Text1 Keys1 from ../pixipogo, rtu1.s and user22.ld.
set -e
P=../pixipogo; for m in Maths1 Graphics1 Text1 Keys1; do cp $P/$m.Mod .; done; cp $P/rtu1.s $P/user22.ld .
L="Maths1 Graphics1 Text1 Keys1 KeyTest"; LM=""; for m in $L; do LM="$LM $m.Mod"; done
OLLX_MODULE="$LM" java -cp /home/claude/ollx13/clase:/home/claude/oberonc/bin Ollx
O=""; for m in $L; do clang --target=x86_64-unknown-none -ffreestanding -fno-pic -mcmodel=large -mno-red-zone -O2 -Wno-override-module -c $m.ll -o $m.o; O="$O $m.o"; done
clang --target=x86_64-unknown-none -c rtu1.s -o rtu1.o
ld.lld -T user22.ld rtu1.o $O -o KEYTEST.ELF
