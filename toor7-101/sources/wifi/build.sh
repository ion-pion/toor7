#!/bin/sh
# build.sh - WPATEST.ELF: Wpa2 (the WPA2 cryptography) + WpaTest, Oberon -> OLLX 12 -> LLVM -> + rt8.s, a Linux program without C
set -e
cd "$(dirname "$0")"
OLLX_MODULE="Wpa2.Mod WpaTest.Mod" java -cp /home/claude/ollx12/clase:/home/claude/oberonc/bin Ollx
for m in Wpa2 WpaTest; do sed '/^target /d' $m.ll > $m.k.ll; clang --target=x86_64-unknown-linux-gnu -fPIE -O2 -Wno-override-module -c $m.k.ll -o $m.o; done
clang --target=x86_64-unknown-linux-gnu -c rt8.s -o rt8.o
ld.lld -pie --no-dynamic-linker -z norelro --hash-style=sysv -s -e _start Wpa2.o WpaTest.o rt8.o -o WPATEST.ELF
ls -l WPATEST.ELF
