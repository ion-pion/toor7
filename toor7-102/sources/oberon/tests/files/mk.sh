# mk.sh TEST MODULES...: compiles modules of 101 on Linux together with TEST.c
cd /home/claude/a; t=$1; shift; mkdir -p bx; cp Mesh8.Mod bx/; for m in "$@"; do for d in /home/claude/ob/k/101 /home/claude/k100/pixipogo /home/claude/ion-pion/toor7/toor7-77/sources/ilyrium; do [ -f $d/$m.Mod ] && cp $d/$m.Mod bx/ && break; done; done; cd bx
/home/claude/k99/native/OLLX.ELF Mesh8.Mod $(for m in "$@"; do echo $m.Mod; done) | grep -v "ll$"
o=""; for m in "$@"; do sed -i 's/^define i32 @main()/define internal i32 @main.'$m'()/' $m.ll; clang -O2 -Wno-override-module -mcmodel=large -c $m.ll -o $m.o || exit 1; o="$o $m.o"; done
clang -O2 -w -mcmodel=large -no-pie -Wl,--wrap=fopen,--wrap=remove,--wrap=fclose,--wrap=fputc ../$t.c $o ../disk.o -lm -o ../$t
