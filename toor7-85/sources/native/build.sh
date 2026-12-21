#!/bin/sh
# build.sh - ollx: OLLX 13 compiled by itself into a native Linux x86-64 program (static-pie, no C, runs on Toor7 too)
# stage 1: the Java OLLX 13 compiles the sources; stage 2: ollx1 compiles them again; the .ll of both must be equal.
set -e
cd "$(dirname "$0")"
M="Arg XLIO XLR XLS XLB XLM XLG XLP OllxN"
link() {  # $1 = the output program
  O=""; for m in $M; do [ $m = Arg ] && continue; sed '/^target /d' $m.ll > $m.k.ll
    clang --target=x86_64-unknown-linux-gnu -fPIE -O2 -Wno-override-module -c $m.k.ll -o $m.o; O="$O $m.o"; done
  clang --target=x86_64-unknown-linux-gnu -c rt8.s -o rt8.o
  ld.lld -pie --no-dynamic-linker -z norelro --hash-style=sysv -s -e _start $O rt8.o -o $1
}
L=""; for m in $M; do L="$L $m.Mod"; done
rm -f *.ll *.smb
OLLX_MODULE="$L" java -cp /home/claude/ollx13/clase:/home/claude/oberonc/bin Ollx | grep -v "\.ll$" || true
mkdir -p s1 && cp *.ll s1/ && link ollx1
rm -f *.ll *.smb
./ollx1 $L | grep -v "\.ll$" || true
mkdir -p s2 && cp *.ll s2/ && link OLLX.ELF
for m in $M; do cmp -s s1/$m.ll s2/$m.ll || { echo "DIFFERENT: $m.ll"; exit 1; }; done
echo "fixpoint: the native ollx makes the same .ll as the Java OLLX 13 (all $(echo $M | wc -w) modules)"
ls -l OLLX.ELF
