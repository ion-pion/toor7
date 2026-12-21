#!/bin/sh
# regress.sh: builds Pixipogo and the Toor7 kernel with this OLLX and compares with the OLLX 12 results
rm -rf /tmp/pxt && cp -r /home/claude/pxe /tmp/pxt && cd /tmp/pxt && rm -f *.ll *.o *.smb PIXIPOGO.ELF
sed -i 's#/home/claude/ollx12/clase#/home/claude/ollx13/clase#' build.sh
sh build.sh >/tmp/pxt.log 2>&1; cmp PIXIPOGO.ELF /home/claude/pxe/PIXIPOGO.ELF && echo "PIXIPOGO identical"
for f in /tmp/pxt/PIXIPOGO.ELF /home/claude/pxe/PIXIPOGO.ELF; do llvm-objcopy --strip-all $f /tmp/$(basename $(dirname $f)).s.elf 2>/dev/null || objcopy --strip-all $f /tmp/$(basename $(dirname $f)).s.elf; done
cmp /tmp/pxt.s.elf /tmp/pxe.s.elf && echo "PIXIPOGO code identical (stripped)"
