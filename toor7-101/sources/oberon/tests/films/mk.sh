set -e
cd /home/claude/v; /home/claude/k99/native/OLLX.ELF Mesh8.Mod AvcT1.Mod AvcB1.Mod AvcP1.Mod Avc1.Mod T.Mod | grep -v "ll$" || true
for m in AvcT1 AvcB1 AvcP1 Avc1 T; do sed -i 's/^define i32 @main()/define internal i32 @main.'$m'()/' $m.ll; clang -O2 -Wno-override-module -mcmodel=large -c $m.ll -o $m.o & done; wait
clang -c mesh8.s -o mesh8.o
for h in h h3; do clang -O2 -w -mcmodel=large -no-pie $h.c AvcT1.o AvcB1.o AvcP1.o Avc1.o T.o mesh8.o -lm -o $h; done
