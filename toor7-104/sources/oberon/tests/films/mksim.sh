set -e
cd /home/claude/v4; for f in Avc2 AvcB2 Movie2 Mesh8; do cp /home/claude/v3/$f.Mod .; done
M="Mesh8 AvcT1 AvcB2 Avc2 AacT1 Aac1 Http11 Reel1 Box1 Synth9 OllGL6 Gl1 Mp31 Movie2 S"
/home/claude/k102/native/OLLX.ELF $(for m in $M; do echo $m.Mod; done) | grep -v "ll$" || true
python3 - <<'P'
s=open('/home/claude/v3/film.s').read()
for n in ('Now','TwinGo','TwinState','TwinStop'): s=s.replace('"Mesh8.%s"'%n,'"Mesh8x.%s"'%n)
s+='\n\t.set fb_rows, 20\n\t.globl "Mesh8.init"\n"Mesh8.init": ret\n'
open('film_t.s','w').write(s)
P
clang -c film_t.s -o film_t.o
for m in $M; do [ $m = Mesh8 ] && continue; sed -i 's/^define i32 @main()/define internal i32 @main.'$m'()/' $m.ll; clang -O2 -Wno-override-module -ffreestanding -fno-pic -mno-red-zone -mcmodel=large -c $m.ll -o $m.o & done; wait
clang -O2 -w -mcmodel=large -no-pie sim.c $(for m in $M; do [ $m = Mesh8 ] || echo $m.o; done) film_t.o -lm -lpthread -o sim 2>&1 | grep -v "ld:" || true
