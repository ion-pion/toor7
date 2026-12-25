set -e
cd /home/claude/v; /home/claude/k99/native/OLLX.ELF AacT1.Mod Aac1.Mod | grep -v "ll$" || true
for m in AacT1 Aac1; do sed -i 's/^define i32 @main()/define internal i32 @main.'$m'()/' $m.ll; clang -O2 -Wno-override-module -mcmodel=large -c $m.ll -o $m.o; done
clang -O2 -mcmodel=large -no-pie ha.c AacT1.o Aac1.o -lm -o ha
