#!/bin/sh
# b69.sh: metal66.S (puntea15: zanele Toor7 in shell - tevi, fisiere, cod) -> Toor7-69.elf
set -e
cd /home/claude/m18
clang --target=x86_64-unknown-none -Oz -c metal66.S -o m66.o
O=/home/claude/ollx/oz
ld.lld -s -T metal0.ld m66.o $O/Toor7l.o $O/Litere2.o $O/Fat7.o $O/Fisiere3.o $O/Memorie2.o $O/Cub3.o $O/Retea14.o $O/Dns8.o $O/Teava8.o $O/Plan3.o $O/Elf3.o $O/Apel7.o $O/Panou2.o $O/Tastatura3.o $O/Text1.o $O/Ecran1.o $O/Ps2a.o $O/Actualizare4.o $O/Lipici7.o $O/Sunet1.o -o tor69.elf
python3 -c "
b=bytearray(open('tor69.elf','rb').read()); i=b.index(b'LINIE28:')+8; assert b[i]==0; b[i:i+8]=b'cubretea'
open('Toor7-69.elf','wb').write(b); print(len(b))"
