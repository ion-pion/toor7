#!/bin/sh
# tests.sh: LLX against everything we have (run after bl.sh). Prints only failures and the timings.
cd /home/claude/x86; S=/home/claude/ollxn/s2; F=0
./llx /tmp/ox.elf $S/XLIO.ll $S/XLR.ll $S/XLS.ll $S/XLB.ll $S/XLM.ll $S/XLG.ll $S/XLP.ll $S/OllxN.ll >/dev/null && chmod +x /tmp/ox.elf
rm -rf /tmp/tt && mkdir /tmp/tt && cd /tmp/tt && cp /home/claude/ollxn/*.Mod /home/claude/x86/Llx1.Mod /home/claude/x86/rt.bin /home/claude/x86/rt.sym /home/claude/ily/b/Ilyrium*.Mod /home/claude/byz13/Salut13.Mod .
/tmp/ox.elf Arg.Mod XLIO.Mod XLR.Mod XLS.Mod XLB.Mod XLM.Mod XLG.Mod XLP.Mod OllxN.Mod >/dev/null
for m in XLIO XLR XLS XLB XLM XLG XLP OllxN; do cmp -s $m.ll $S/$m.ll || { echo "FAIL compiler: $m.ll"; F=1; }; done
/tmp/ox.elf Llx1.Mod >/dev/null; /tmp/ox.elf Ilyrium1.Mod Ilyrium.Mod >/dev/null; /tmp/ox.elf Salut13.Mod >/dev/null
/home/claude/x86/llx l1.elf Llx1.ll >/dev/null; chmod +x l1.elf; ./l1.elf l2.elf Llx1.ll >/dev/null; chmod +x l2.elf; ./l2.elf l3.elf Llx1.ll >/dev/null
cmp -s l2.elf l3.elf || { echo "FAIL llx fixpoint"; F=1; }
./l2.elf s.elf Salut13.ll >/dev/null; chmod +x s.elf; ./s.elf | grep -q "= 58653" || { echo "FAIL salut"; F=1; }
./l2.elf i.elf Ilyrium1.ll Ilyrium.ll >/dev/null; chmod +x i.elf; ./i.elf test | grep -q "5 of 5" || { echo "FAIL ilyrium test"; F=1; }
head -c 20000 /home/claude/x86/il/s.bin > s.bin; ./i.elf key k >/dev/null
T0=$(date +%s%N); ./i.elf enc k s.bin s.ily >/dev/null; T1=$(date +%s%N)
/home/claude/x86/il/a.clang dec k s.ily s.back >/dev/null; cmp -s s.bin s.back || { echo "FAIL ilyrium enc"; F=1; }
mkdir -p tm && cp *.Mod *.smb tm/ && cd tm; T2=$(date +%s%N); /tmp/ox.elf XLG.Mod >/dev/null; T3=$(date +%s%N); cd ..
echo "ilyrium enc 20 KB: $(( (T1-T0)/1000000 )) ms;  ollx (made by llx) compiles XLG: $(( (T3-T2)/1000000 )) ms"
[ $F = 0 ] && echo "ALL OK"
