#!/bin/sh
# ol7.sh Modul - un program Oberon devine program Linux (static-pie, fara C): OLLX -> LLVM -> + rt7.s -> MODUL.ELF
# Merge pe Toor7 (din shell: MODUL.ELF) si pe orice Linux x86-64.
set -e
O=/home/claude/ollx
M=$1
cp $M.Mod $O/ 2>/dev/null || true
(cd $O && OLLX_MODULE="$M.Mod" java -cp clase:/home/claude/oberonc/bin Ollx >/dev/null)
sed '/^target /d' $O/$M.ll > $M.k.ll
clang --target=x86_64-unknown-linux-gnu -fPIE -Oz -Wno-override-module -c $M.k.ll -o $M.o
[ rt7.o -nt rt7.s ] || clang --target=x86_64-unknown-linux-gnu -c rt7.s -o rt7.o
N=$(echo $M | tr a-z A-Z)
ld.lld -pie --no-dynamic-linker -z norelro --hash-style=sysv -s -e _start $M.o rt7.o -o $N.ELF
ls -l $N.ELF
