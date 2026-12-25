#!/bin/sh
# both.sh A.Mod ... Prog.Mod : builds with clang and with ll2x, runs both, compares the output
L=""; for f in "$@"; do L="$L $f"; done
OLLX_MODULE="$L" java -cp /home/claude/ollx13/clase:/home/claude/oberonc/bin Ollx 2>&1 | grep -v "Picked\|\.ll$"
LL=""; O=""; for f in "$@"; do m=${f%.Mod}; LL="$LL $m.ll"; [ $m = Arg ] && continue; sed '/^target /d' $m.ll > $m.k.ll; clang --target=x86_64-unknown-linux-gnu -fPIE -O2 -Wno-override-module -c $m.k.ll -o $m.o; O="$O $m.o"; done
clang --target=x86_64-unknown-linux-gnu -c /home/claude/ollxn/rt8.s -o rt8.o
ld.lld -pie --no-dynamic-linker -z norelro --hash-style=sysv -s -e _start $O rt8.o -o a.clang
LL=$(echo $LL | sed 's/Arg.ll//')
python3 /home/claude/x86/ll2x.py a.x $LL >/dev/null
./a.clang > o.clang 2>&1; ./a.x > o.x 2>&1
cmp -s o.clang o.x && echo SAME || { echo DIFFERENT; diff o.clang o.x | head -20; }
