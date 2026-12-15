LLX 1 - Toor7's own back end (15.12.2026). Pion & Claude.
  Llx1.Mod   the back end, in Oberon: .ll (from OLLX 13) -> x86-64 machine code -> a static-pie ELF (Linux and Toor7)
  ll2x.py    the prototype in Python that fixed the design (it writes the older, non-PIE layout)
  rt8.s + stub.s + rt.ld -> rt.bin + rt.sym: the runtime placed in front of every program; made once with:
     clang -c rt8.s; clang -c stub.s; ld.lld -static -T rt.ld rt8.o stub.o -o rt.elf
     llvm-objcopy -O binary rt.elf rt.bin; llvm-nm rt.elf | awk '{print $1, $3}' > rt.sym
  LLX.ELF    LLX built by itself
  BUILD.SH / HELLO.SH  the scripts for the Toor7 shell
How each instruction becomes code: every IR value has an 8-byte place in the frame; operands go into rax/rcx (xmm0/xmm1),
the result goes back. Calls follow the System V ABI (rdi rsi rdx rcx r8 r9, xmm0-7, the rest on the stack). Phi values are
copied on each edge. Globals are addressed rip-relative; the pointers inside globals become R_X86_64_RELATIVE entries
that rt8's rt_relocate applies at start, so the program runs wherever it is loaded (Toor7 puts it at 512 GB).
