#!/bin/sh
# build.sh - the Oberon of Toor7 from its sources, on Linux: sh build.sh  -> out/ (the files for PIXIPOGO/ on the stick)
# On Toor7 the same is done from Build.Tool. clang is needed only as an assembler, for the runtime (kern1.s, rto1.s); without it the
# rto.bin + rto.sym that are here are used.
set -e
cd "$(dirname "$0")"; H=$(pwd); rm -rf b out; mkdir b out; cp src/* b/; cp ../llx/rt.bin ../llx/rt.sym b/; cp ../native/OLLX.ELF ../llx/LLX.ELF b/; cp rto.s rto.bin rto.sym b/; cp mkrt.sh b/
for m in Mesh8 Tcp3 Tls8 Cert4 Roots2 Cipher3 Hash5 Big4 Aes1 Mp31 CriV1 CriS1 Pic6; do cp ../pixipogo/$m.Mod b/; done; cp ../pixipogo/mesh8.s b/; cd b; chmod +x *.ELF
no() { grep -v "$1" || true; }
# 1. the compiler, the back end and OMAKE (source -> object file), with the tools we have, then once more with the new ones
C="XLIO XLR XLS XLB XLM XLG XLP"; m() { for x in $*; do echo $x.Mod; done; }; l() { for x in $*; do echo $x.ll; done; }
tools() { ./$1 $(m Arg $C OllxN) | no 'll$'; ./$1 $(m Arg Llx2 LlxN) | no 'll$'; ./$1 $(m Arg $C Llx2 Obj7 OmakeN) | no 'll$'
  ./$2 OLLX.new $(l $C OllxN) | tail -1; ./$2 LLX.new $(l Llx2 LlxN) | tail -1; ./$2 OMAKE.ELF $(l $C Llx2 Obj7 OmakeN) | tail -1; mv OLLX.new OLLX3.ELF; mv LLX.new LLX3.ELF; chmod +x *.ELF; }
tools OLLX.ELF LLX.ELF; cp OLLX3.ELF a1; cp LLX3.ELF a2; tools OLLX3.ELF LLX3.ELF; cmp a1 OLLX3.ELF; cmp a2 LLX3.ELF; echo "OLLX and LLX make themselves again, the same"
# 2. OBERON.ELF: the loader with its runtime
if command -v clang >/dev/null; then sh mkrt.sh rto fairy rto.s >/dev/null; fi
./OLLX3.ELF Maths1.Mod Kern.Mod Mesh8.Mod Modules.Mod | no 'll$'; ./LLX3.ELF -o OBERON.ELF Kern.smb Mesh8.smb Maths1.ll Modules.ll
# 3. the modules
./OMAKE.ELF $(cat ../modules.txt) | no 'Mod$'
cp ../src/*.Mod Mesh8.Mod ../src/*.Tool ../src/*.Text ../src/*.cri *.Obj Kern.smb Mesh8.smb Maths1.smb Modules.smb OBERON.ELF rto.bin rto.sym ../out/; cp OLLX3.ELF ../out/OLLX.ELF; cp LLX3.ELF ../out/LLX.ELF
ls ../out | wc -l
