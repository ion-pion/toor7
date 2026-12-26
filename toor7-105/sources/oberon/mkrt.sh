#!/bin/sh
# mkrt.sh NAME pie|fairy file.s ... : a runtime for LLX -> NAME.bin (its bytes, from 0x1000) and NAME.sym (offsets).
#   pie:   Linux / Toor7-bridge programs (static-pie, relocated by the runtime through _DYNAMIC)
#   fairy: Toor7 fairies (ET_EXEC at 512 GB, like Pixipogo)
# The symbols the runtime needs from the program (main, Maths1.Sin...) become 5-byte jmp slots that llx fills: "@imp:NAME".
set -e
N=$1; K=$2; shift 2
O=""; for f in "$@"; do clang --target=x86_64-unknown-linux-gnu -I. -c $f -o ${f%.s}.o; O="$O ${f%.s}.o"; done
U=$(llvm-nm -u $O | awk 'NF==2 && $1=="U" {print $2}' | grep -v '^_DYNAMIC$\|^__ehdr_start$' | sort -u)
{ echo "	.text"; for u in $U; do echo "	.globl \"$u\""; echo "\"$u\":	.byte 0xE9"; echo "	.long 0"; done
  if [ $K = pie ]; then echo "	.data"; echo "	.p2align 3"; echo "	.globl _DYNAMIC, rt_dyn"; echo "_DYNAMIC:"; echo "rt_dyn:	.quad 7, 0, 8, 0, 0, 0"; fi
} > ${N}_imp.s
clang --target=x86_64-unknown-linux-gnu -c ${N}_imp.s -o ${N}_imp.o
if [ $K = pie ]; then B=0x1000; H=0; else B=0x8000001000; H=0x8000000000; fi
cat > ${N}.ld <<L
SECTIONS {
  . = $B;
  .text : { *(.text.intrare) *(.text*) }
  .rodata : { *(.rodata*) }
  .data : { *(.data*) }
  .bss : { *(.bss*) *(COMMON) }
  _end = .;
  __ehdr_start = $H;
  /DISCARD/ : { *(.note*) *(.comment) *(.eh_frame*) }
}
L
ld.lld -static -T ${N}.ld $O ${N}_imp.o -o ${N}.elf
llvm-objcopy -O binary ${N}.elf ${N}.bin
python3 - ${N} $H "$U" <<'P'
import sys, subprocess
n, h, U = sys.argv[1], int(sys.argv[2], 16), sys.argv[3].split()
out = []
for l in subprocess.run(['llvm-nm', n + '.elf'], capture_output=True, text=True).stdout.split('\n'):
    f = l.split()
    if len(f) != 3 or f[1] in 'Uu': continue
    a = int(f[0], 16) - h; name = f[2]
    out.append('%08x %s' % (a, '@imp:' + name if name in U else name))
open(n + '.sym', 'w').write('\n'.join(out) + '\n')
P
ls -l ${N}.bin; grep -c "" ${N}.sym
