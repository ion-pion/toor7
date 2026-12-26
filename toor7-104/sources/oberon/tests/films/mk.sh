set -e
cd /home/claude/v3; /home/claude/k102/native/OLLX.ELF Mesh8.Mod AvcT1.Mod AvcB2.Mod Avc2.Mod PT.Mod T.Mod | grep -v "ll$" || true
cat cab.s mc.s px.s sm.s stage.s rows.s > film.s; [ -f rows.s ] || python3 -c "
s=open('/home/claude/k102/pixipogo/mesh8.s').read(); a=s.index('/* Rows(VAR d; to; s; a'); b=s.index('\t.bss',a); open('rows.s','w').write('\t.text\n\t.globl \"Mesh8.Rows\", \"Mesh8.Tint\"\n'+s[a:b])"
 printf "\n\t.globl \"Mesh8.init\"\n\"Mesh8.init\": ret\n" > stub.s; printf "\n\t.set fb_rows, 20\n\t.data\n\t.globl fb_copy\nfb_copy: .quad 0\n" >> stub.s; cat film.s stub.s > film_t.s; clang -c film_t.s -o mesh8.o
for m in AvcT1 AvcB2 Avc2 PT T; do sed -i 's/^define i32 @main()/define internal i32 @main.'$m'()/' $m.ll; clang -O2 -Wno-override-module -ffreestanding -fno-pic -mno-red-zone -mcmodel=large -c $m.ll -o $m.o & done; wait
clang -O2 -w -mcmodel=large -no-pie h2.c AvcT1.o AvcB2.o Avc2.o PT.o T.o mesh8.o -lm -lpthread -o h2
