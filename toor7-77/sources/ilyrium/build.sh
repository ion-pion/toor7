#!/bin/sh
# build.sh - ILYRIUM.ELF: Ilyrium1 (the cipher) + Ilyrium (the utility), Oberon -> OLLX 12 -> LLVM -> + rt8.s -> a static-pie
# Linux program without C. It runs on Toor7 (from the shell, through the bridge) and on any x86-64 Linux.
set -e
cd "$(dirname "$0")"
OLLX_MODULE="Arg.Mod Ilyrium1.Mod Ilyrium.Mod" java -cp /home/claude/ollx12/clase:/home/claude/oberonc/bin Ollx
for m in Ilyrium1 Ilyrium; do
  sed '/^target /d' $m.ll > $m.k.ll
  clang --target=x86_64-unknown-linux-gnu -fPIE -O2 -Wno-override-module -c $m.k.ll -o $m.o
done
clang --target=x86_64-unknown-linux-gnu -c rt8.s -o rt8.o
ld.lld -pie --no-dynamic-linker -z norelro --hash-style=sysv -s -e _start Ilyrium1.o Ilyrium.o rt8.o -o ILYRIUM.ELF
ls -l ILYRIUM.ELF
