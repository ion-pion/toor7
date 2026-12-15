/* stub.s: the end of the runtime for LLX programs. main jumps to the program's main (llx writes the rel32);
   _DYNAMIC holds DT_RELA / DT_RELASZ, which llx fills, so rt_relocate (rt8.s) relocates the program's pointers. */
	.text
	.globl	main, rt_main
main:
rt_main:	.byte	0xE9
	.long	0
	.data
	.p2align 3
	.globl	_DYNAMIC, rt_dyn
_DYNAMIC:
rt_dyn:	.quad	7, 0, 8, 0, 0, 0
