#!/bin/sh
# b49.sh: metal48.S + lipici49.s + exc49.s -> metal49.S -> m49.o -> Toor7-49.elf (fara C)
set -e
cd /home/claude/m18
# metal49.S e sursa (facut o data de gen49.py din metal48.S + lipici49.s + exc49.s)
clang --target=x86_64-unknown-none -c metal49.S -o m49.o
O=/home/claude/ollx
ld.lld -T metal0.ld m49.o $O/Toor7c.o $O/Litere1.o $O/Fat6.o $O/Fisiere2.o $O/Memorie2.o $O/Cub3.o $O/Retea11.o $O/Plan3.o $O/Elf1.o $O/Apel2.o $O/Panou2.o $O/Tastatura1.o $O/Text1.o $O/Ecran1.o $O/Ps2a.o $O/Actualizare3.o $O/Lipici1.o -o tor49.elf
python3 -c "
b=bytearray(open('tor49.elf','rb').read()); i=b.index(b'LINIE28:')+8; assert b[i]==0; b[i:i+8]=b'cubretea'
open('Toor7-49.elf','wb').write(b); print(len(b))"
