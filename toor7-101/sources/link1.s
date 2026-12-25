/* link1.s - what call 15 (Call1.Link) and the Oberon (OBERON.ELF) need and Oberon code cannot do: the traps of a program that takes care of
   them itself, Ctrl+C for a command that runs, the children of a fairy, the line of the console. The declarations are in KLink.Mod.
   Included by kernel.S after bridge1.s (it uses the tables of the bridge). Toor7-93, Pion & Claude, 23.12.2026 */
	.text
	.globl	"KLink.init", "KLink.Name", "KLink.Child", "KLink.State", "KLink.Stop", "KLink.Trap", "KLink.Break", "KLink.Line", "KLink.Taker"
"KLink.init":
	ret
"KLink.Name":                               /* (task, k, fd): in that task the name k (0, 1, 2) is fd (300 + 2 p: pipe p to read, + 1: to write) */
	pushq	%r15
	movslq	%edi, %r15
	movl	%esi, %edi
	movl	%edx, %esi
	call	p7_al_put
	popq	%r15
	ret
"KLink.Child":                              /* (task, parent): the table of children: how it ended stays until KLink.State is asked */
	pushq	%rbx
	movl	%edi, %ebx
	call	p7_child_new
	testq	%rax, %rax
	js	1f
	leaq	p7_child_t(%rip), %rcx
	movl	%ebx, (%rcx,%rax,4)
	leaq	p7_child_p(%rip), %rcx
	movl	%esi, (%rcx,%rax,4)
	leaq	p7_child_g(%rip), %rcx
	movl	$0, (%rcx,%rax,4)
	leaq	p7_child_s(%rip), %rcx
	movl	$0, (%rcx,%rax,4)
1:	popq	%rbx
	ret
"KLink.State":                              /* (task, parent) -> -1 it runs, 0..255 the code it ended with, 256 + n stopped by n, -2 not a child (told once) */
	xorl	%ecx, %ecx
1:	leaq	p7_child_t(%rip), %rdx
	cmpl	%edi, (%rdx,%rcx,4)
	jne	2f
	leaq	p7_child_p(%rip), %rdx
	cmpl	%esi, (%rdx,%rcx,4)
	je	3f
2:	incl	%ecx
	cmpl	$32, %ecx
	jb	1b
	movl	$-2, %eax
	ret
3:	leaq	p7_child_g(%rip), %rdx
	movl	$-1, %eax
	cmpl	$0, (%rdx,%rcx,4)
	je	9f
	leaq	p7_child_t(%rip), %rdx
	movl	$-1, (%rdx,%rcx,4)
	leaq	p7_child_s(%rip), %rdx
	movl	(%rdx,%rcx,4), %edx
	movl	%edx, %eax
	andl	$0x7f, %eax
	jz	4f
	addl	$256, %eax
	ret
4:	movl	%edx, %eax
	shrl	$8, %eax
	andl	$0xff, %eax
9:	ret
"KLink.Stop":                               /* (task) */
	cmpl	$64, %edi
	jae	9f
	movslq	%edi, %rdi
	leaq	p7_sig(%rip), %rax
	movb	$15, (%rax,%rdi)
	subq	$8, %rsp
	call	"Sched1.Stop"
	addq	$8, %rsp
9:	ret

/* ---- a program that takes care of its own traps: (task, the handler, the address of its flag "a command runs"), from 512 GB; 0 = no more ---- */
"KLink.Trap":
	cmpl	$64, %edi
	jae	9f
	movslq	%edi, %rdi
	leaq	link_trap(%rip), %rax
	movl	%esi, (%rax,%rdi,4)
	leaq	link_armed(%rip), %rax
	movl	%edx, (%rax,%rdi,4)
	leaq	link_brk(%rip), %rax
	movl	$0, (%rax,%rdi,4)
9:	ret
"KLink.Break":                              /* (task): Ctrl+C for it; it is delivered at the next tick, if a command runs, and forgotten after half a second */
	cmpl	$64, %edi
	jae	9f
	movslq	%edi, %rdi
	leaq	link_trap(%rip), %rax
	cmpl	$0, (%rax,%rdi,4)
	je	9f
	movl	"Sched1.ticks"(%rip), %ecx
	orl	$1, %ecx
	leaq	link_brk(%rip), %rax
	movl	%ecx, (%rax,%rdi,4)
9:	ret
link_exc:                                   /* rdi = the frame (exc18_comun): from ring 3, of a program with a handler: the frame leads there, eax = 1 */
	xorl	%eax, %eax
	movl	144(%rdi), %ecx
	andl	$3, %ecx
	cmpl	$3, %ecx
	jne	9f
	movslq	"Sched1.current"(%rip), %rcx
	cmpq	$64, %rcx
	jae	9f
	leaq	link_trap(%rip), %rdx
	movl	(%rdx,%rcx,4), %edx
	testl	%edx, %edx
	jz	9f
	movabsq	$BASE, %rsi
	addq	%rsi, %rdx
	movq	136(%rdi), %rax                    /* where it was */
	movq	%rax, 80(%rdi)                     /* -> rsi */
	movq	%rdx, 136(%rdi)
	movq	120(%rdi), %rax                    /* the exception -> rdi */
	movq	%rax, 72(%rdi)
	movq	$0, 88(%rdi)                       /* the address it asked for -> rdx */
	cmpq	$14, %rax
	jne	1f
	movq	%cr2, %rax
	movq	%rax, 88(%rdi)
1:	movl	$1, %eax
9:	ret
link_tick:                                  /* from tim19, for the task that goes on: 512 + 8 above rsp are its registers. Is there a Ctrl+C for it? */
	movslq	"Sched1.current"(%rip), %rcx
	cmpq	$64, %rcx
	jae	9f
	leaq	link_brk(%rip), %rdx
	movl	(%rdx,%rcx,4), %eax
	testl	%eax, %eax
	jz	9f
	movl	"Sched1.ticks"(%rip), %esi
	subl	%eax, %esi
	cmpl	$500, %esi
	jg	8f                                 /* too old */
	leaq	520(%rsp), %rdi                    /* 15 registers, rip 120, cs 128 */
	movl	128(%rdi), %eax
	andl	$3, %eax
	cmpl	$3, %eax
	jne	9f                                 /* it is in the kernel now: at another tick */
	movabsq	$BASE, %rsi
	leaq	link_armed(%rip), %rax
	movl	(%rax,%rcx,4), %eax
	addq	%rsi, %rax
	cmpl	$0, (%rax)
	je	8f                                 /* no command runs */
	leaq	link_trap(%rip), %rax
	movl	(%rax,%rcx,4), %eax
	addq	%rsi, %rax
	movq	120(%rdi), %rsi
	movq	%rsi, 80(%rdi)
	movq	$100, 72(%rdi)
	movq	$0, 88(%rdi)
	movq	%rax, 120(%rdi)
8:	movl	$0, (%rdx,%rcx,4)
9:	ret
link_clean:                                 /* edi = a task that ended */
	cmpl	$64, %edi
	jae	9f
	movslq	%edi, %rdi
	leaq	link_trap(%rip), %rax
	movl	$0, (%rax,%rdi,4)
	leaq	link_brk(%rip), %rax
	movl	$0, (%rax,%rdi,4)
	leal	1(%rdi), %eax
	cmpl	link_taker(%rip), %eax
	jne	9f
	movl	$0, link_taker(%rip)               /* it took the lines of the console */
	movb	$0, p7_kb_wait(%rip)
9:	ret

/* ---- the console ---- */
"KLink.Line":                               /* (task, adr in the kernel, cap) -> the length of the line that waits, -1 none; from now on this task takes the lines */
	leal	1(%rdi), %eax
	movl	%eax, link_taker(%rip)
	movl	p7_kb_r(%rip), %ecx
	movl	p7_kb_n(%rip), %r8d
	subl	%ecx, %r8d
	jg	1f
	movb	$1, p7_kb_wait(%rip)
	movl	$-1, %eax
	ret
1:	movb	$0, p7_kb_wait(%rip)
	movl	%esi, %edi
	leaq	p7_kb_buf(%rip), %rsi
	addq	%rcx, %rsi
	decl	%r8d                               /* without the Enter */
	cmpl	%edx, %r8d
	jle	2f
	movl	%edx, %r8d
2:	movl	%r8d, %ecx
	movl	%r8d, %eax
	rep movsb
	movl	$0, p7_kb_r(%rip)
	movl	$0, p7_kb_n(%rip)
	ret
"KLink.Taker":                              /* -> the task that takes the lines, -1 none */
	movl	link_taker(%rip), %eax
	decl	%eax
	ret
	.bss
	.p2align 4
link_trap:	.zero	256
link_armed:	.zero	256
link_brk:	.zero	256
link_taker:	.zero	4
	.text
