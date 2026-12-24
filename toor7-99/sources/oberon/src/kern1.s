/* kern1.s - the bodies of Kern.Mod (23 Dec 2026, Toor7-93): what the Oberon of Toor7 needs from the machine. After rto1.s (rtu1.s without its
   own memory and with its text going to kern_out). Toor7 calls: rax = the number, rdi rsi rdx r10 r8. Oberon passes ARRAY OF CHAR as address, length.
   Pion & Claude */
	.set	BASE, 0x8000000000
	.macro	SYS nr
	movl	$\nr, %eax
	syscall
	.endm

	.text
/* ==== memory: blocks with a 32-byte header [size, next, free (4), kind (4), link]; kind 1 = made by NEW (Collect may take it), 2 = marked ==== */
	.globl	malloc, free, calloc, realloc
malloc:                                     /* the search goes on where the last one ended */
	addq	$15, %rdi
	andq	$-16, %rdi
	jnz	1f
	movl	$16, %edi
1:	movq	rover(%rip), %rax
	movl	$2, %r8d                           /* from the rover to the end, then from the start */
2:	testq	%rax, %rax
	jz	5f
	cmpl	$0, 16(%rax)
	je	4f
	movq	(%rax), %rcx
	cmpq	%rdi, %rcx
	jb	4f
	leaq	64(%rdi), %rdx                     /* is enough left to split it? */
	cmpq	%rdx, %rcx
	jb	3f
	leaq	32(%rax,%rdi), %rdx                /* the rest becomes a free block */
	subq	%rdi, %rcx
	subq	$32, %rcx
	movq	%rcx, (%rdx)
	movq	8(%rax), %rcx
	movq	%rcx, 8(%rdx)
	movl	$1, 16(%rdx)
	movl	$0, 20(%rdx)
	movq	%rdx, 8(%rax)
	movq	%rdi, (%rax)
3:	movl	$0, 16(%rax)
	movl	$0, 20(%rax)
	movq	8(%rax), %rcx
	testq	%rcx, %rcx
	jnz	6f
	movq	prim(%rip), %rcx
6:	movq	%rcx, rover(%rip)
	movq	(%rax), %rcx
	addq	%rcx, kern_used(%rip)
	addq	$32, %rax
	ret
4:	movq	8(%rax), %rax
	jmp	2b
5:	decl	%r8d
	jz	9f
	movq	prim(%rip), %rax
	jmp	2b
9:	xorl	%eax, %eax
	ret
free:
	testq	%rdi, %rdi
	jz	9f
	movl	$1, -16(%rdi)
	movq	-24(%rdi), %rax                    /* with the block after it, if that is free too */
	testq	%rax, %rax
	jz	9f
	cmpl	$0, 16(%rax)
	je	9f
	movq	(%rax), %rcx
	addq	$32, %rcx
	addq	%rcx, -32(%rdi)
	movq	8(%rax), %rcx
	movq	%rcx, -24(%rdi)
	leaq	-32(%rdi), %rcx
	movq	%rcx, rover(%rip)
9:	ret
calloc:                                     /* (1, size) is NEW */
	pushq	%rdi
	movq	%rdi, %rax
	imulq	%rsi, %rax
	pushq	%rax
	subq	$8, %rsp
	movq	%rax, %rdi
	call	malloc
	testq	%rax, %rax
	jnz	4f
	cmpq	$0, kern_gc(%rip)                  /* full: what nobody uses goes away now, and once more */
	je	4f
	cmpl	$0, kern_ingc(%rip)
	jne	4f
	movl	$1, kern_ingc(%rip)
	call	*kern_gc(%rip)
	movl	$0, kern_ingc(%rip)
	movq	8(%rsp), %rdi
	call	malloc
4:	addq	$8, %rsp
	popq	%rcx
	popq	%rdx
	testq	%rax, %rax
	jz	1f
	cmpq	$1, %rdx
	jne	2f
	movl	$1, -12(%rax)
2:	movq	%rax, %rdx
	movq	%rax, %rdi
	xorl	%eax, %eax
	rep stosb
	movq	%rdx, %rax
	ret
1:	cmpq	$1, %rdx                           /* no room for NEW: a trap that says so, not a NIL */
	jne	3f
	movl	$1, kern_full(%rip)
	ud2
3:	ret
realloc:
	xorl	%eax, %eax
	ret

	.globl	"Kern.Adr", "Kern.Heap"
"Kern.Adr":
	movl	%edi, %eax                         /* (the upper half is 80H) */
	ret
"Kern.Heap":
	movl	prim(%rip), %eax
	ret
	.globl	"Kern.Used", "Kern.Free", "Kern.Mark", "Kern.Sweep", "Kern.MarkStack", "Kern.SetCollector"
"Kern.SetCollector":
	movq	%rdi, kern_gc(%rip)
	movl	$0, kern_ingc(%rip)
	ret
"Kern.Used":
	movl	kern_used(%rip), %eax
	ret
"Kern.Free":
	xorl	%eax, %eax
	movq	prim(%rip), %rcx
1:	testq	%rcx, %rcx
	jz	9f
	cmpl	$0, 16(%rcx)
	je	2f
	addq	(%rcx), %rax
2:	movq	8(%rcx), %rcx
	jmp	1b
9:	ret
/* a pointer of Oberon leads 8 bytes into the block (the type is in front): block + 40. Is it one? the bitmap has a bit for every block made by NEW */
kern_bits:                                  /* the bitmap, new (at the first Mark after a Sweep) */
	movq	kern_map(%rip), %rdi
	movl	$KMAP/8, %ecx
	xorl	%eax, %eax
	rep stosq
	movq	prim(%rip), %rcx
	movq	%rcx, %r8
1:	testq	%rcx, %rcx
	jz	9f
	cmpl	$0, 16(%rcx)
	jne	2f
	cmpl	$1, 20(%rcx)
	jne	2f
	movq	%rcx, %rax
	subq	%r8, %rax
	shrq	$4, %rax
	movq	kern_map(%rip), %rdx
	btsq	%rax, (%rdx)
2:	movq	8(%rcx), %rcx
	jmp	1b
9:	movl	$1, kern_mapped(%rip)
	ret
kern_words:                                 /* rsi .. rdx: every 8 bytes that point to an unmarked block put it on the list rbx (through its link) */
	movq	prim(%rip), %r8
	movq	kern_end(%rip), %r9
	movq	kern_map(%rip), %r10
	jmp	2f
1:	movq	(%rsi), %rax
	addq	$8, %rsi
	movq	%rax, %rcx
	andl	$15, %ecx
	cmpl	$8, %ecx
	jne	2f
	subq	$40, %rax
	cmpq	%r8, %rax
	jb	2f
	cmpq	%r9, %rax
	jae	2f
	movq	%rax, %rcx
	subq	%r8, %rcx
	shrq	$4, %rcx
	btq	%rcx, (%r10)
	jnc	2f
	cmpl	$1, 20(%rax)
	jne	2f
	movl	$2, 20(%rax)
	movq	%rbx, 24(%rax)
	movq	%rax, %rbx
2:	leaq	8(%rsi), %rax
	cmpq	%rdx, %rax
	jbe	1b
	ret
"Kern.Mark":                                /* (from, to), from 512 GB */
	pushq	%rbx
	movl	%edi, %edi
	movl	%esi, %esi
	pushq	%rdi
	pushq	%rsi
	cmpl	$0, kern_mapped(%rip)
	jne	1f
	call	kern_bits
1:	popq	%rdx
	popq	%rsi
	movabsq	$BASE, %rax
	addq	$7, %rsi
	andq	$-8, %rsi
	addq	%rax, %rsi
	addq	%rax, %rdx
	xorl	%ebx, %ebx
	call	kern_words
kern_follow:                                /* (rbx was pushed) */
2:	testq	%rbx, %rbx                         /* what the found blocks point to */
	jz	9f
	movq	%rbx, %rsi
	movq	24(%rbx), %rbx
	movq	(%rsi), %rdx
	addq	$32, %rsi
	addq	%rsi, %rdx
	call	kern_words
	jmp	2b
9:	popq	%rbx
	ret
"Kern.MarkStack":                           /* the procedures that run now: their variables, from here to the start of the stack */
	pushq	%rbx
	cmpl	$0, kern_mapped(%rip)
	jne	1f
	call	kern_bits
1:	pushq	%rbp
	pushq	%r12
	pushq	%r13
	pushq	%r14
	pushq	%r15
	movq	%rsp, %rsi
	movq	kern_top(%rip), %rdx
	xorl	%ebx, %ebx
	call	kern_words
	addq	$40, %rsp
	jmp	kern_follow
	.globl	"Kern.Runs"
"Kern.Runs":                                /* (from, to): does a procedure that lies there run now (is there a way back to it on the stack)? */
	movabsq	$BASE, %rax
	movl	%edi, %edi
	movl	%esi, %esi
	addq	%rax, %rdi
	addq	%rax, %rsi
	movq	%rbp, %rdx                         /* along the frames: only true ways back, not what old calls left on the stack */
	movq	kern_top(%rip), %rcx
	subq	$16, %rcx
1:	cmpq	%rcx, %rdx
	ja	8f
	cmpq	%rsp, %rdx
	jb	8f
	movq	8(%rdx), %rax
	cmpq	%rdi, %rax
	jb	2f
	cmpq	%rsi, %rax
	jae	2f
	movl	$1, %eax
	ret
2:	movq	(%rdx), %rax
	cmpq	%rdx, %rax
	jbe	8f
	movq	%rax, %rdx
	jmp	1b
8:	xorl	%eax, %eax
	ret
"Kern.Sweep":
	xorl	%eax, %eax
	movq	prim(%rip), %rcx
	xorl	%edx, %edx                         /* the block before, if it is free */
1:	testq	%rcx, %rcx
	jz	9f
	movq	8(%rcx), %r8
	cmpl	$0, 16(%rcx)
	jne	3f
	cmpl	$1, 20(%rcx)
	jb	4f
	je	2f
	movl	$1, 20(%rcx)                       /* it was marked: it stays */
4:	xorl	%edx, %edx
	movq	%r8, %rcx
	jmp	1b
2:	movl	$1, 16(%rcx)                       /* nobody leads to it */
	movl	$0, 20(%rcx)
	addq	(%rcx), %rax
3:	testq	%rdx, %rdx
	jz	5f
	movq	(%rcx), %r9                        /* joined with the free one before */
	addq	$32, %r9
	addq	%r9, (%rdx)
	movq	%r8, 8(%rdx)
	movq	%r8, %rcx
	jmp	1b
5:	movq	%rcx, %rdx
	movq	%r8, %rcx
	jmp	1b
9:	movq	prim(%rip), %rcx
	movq	%rcx, rover(%rip)
	movl	$0, kern_mapped(%rip)
	movq	$0, kern_used(%rip)
	ret

/* ==== commands and traps ==== */
	.globl	"Kern.Call", "Kern.CallAt", "Kern.Trap", "Kern.Get", "Kern.limit", "Kern.init"
"Kern.init":
	cmpl	$0, kern_ready(%rip)
	jne	9f
	movl	$1, kern_ready(%rip)
	movl	$7, %edi                           /* Link1: my traps come to kern_trap; Ctrl+C only while kern_armed # 0 */
	leaq	kern_trap(%rip), %rsi
	leaq	kern_armed(%rip), %rdx
	SYS 15
9:	ret
"Kern.CallAt":
	movl	%edi, %edi
	movabsq	$BASE, %rax
	addq	%rax, %rdi
"Kern.Call":
	pushq	%rbp
	movq	%rsp, %rbp                         /* a frame, for Kern.Runs and for the list of who called whom */
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	pushq	%r14
	pushq	%r15
	pushq	kern_sp(%rip)
	movslq	kern_armed(%rip), %rax
	pushq	%rax
	movq	%rsp, kern_sp(%rip)
	call	*%rdi                              /* 8 pushes + the return address: the stack is not aligned to 16 here, */
	xorl	%eax, %eax                         /* and no code of ours needs it (rtu1.s, LLX) */
1:	popq	%rcx
	movl	%ecx, kern_armed(%rip)
	popq	kern_sp(%rip)
	popq	%r15
	popq	%r14
	popq	%r13
	popq	%r12
	popq	%rbx
	popq	%rbp
	ret
	.globl	"Kern.Arm", "Kern.Echo", "Kern.Why"
"Kern.Why":                                 /* before the ud2 of a check (XLG): the line * 8 + the kind */
	movl	%edi, kern_why(%rip)
	ret
"Kern.Arm":
	movl	%edi, kern_armed(%rip)
	ret
"Kern.Echo":                                /* (b, len, n) */
	movq	%rdi, %rsi
	movslq	%edx, %rdx
	movl	$1, %edi
	SYS 1
	ret
kern_trap:                                  /* from the kernel: rdi = the exception (100: Ctrl+C), rsi = where, rdx = the address; rbp, rsp as they were */
	cld
	movabsq	$BASE, %rax
	subq	%rax, %rsi
	movl	%esi, kern_tr(%rip)
	subq	%rax, %rdx
	movl	%edx, kern_tr+4(%rip)
	movq	%rbp, %rcx
	subq	%rax, %rcx
	movl	%ecx, kern_tr+8(%rip)
	xorl	%ecx, %ecx
	cmpq	"Kern.limit"(%rip), %rsp
	ja	2f
	movl	$1, %ecx
2:	cmpl	$0, kern_full(%rip)
	je	3f
	movl	$2, %ecx
3:	movl	%ecx, kern_tr+12(%rip)
	movl	$0, kern_full(%rip)
	movl	kern_why(%rip), %ecx
	movl	%ecx, kern_tr+16(%rip)
	movl	$0, kern_why(%rip)
	movl	$0, kern_in(%rip)                  /* (it may have stopped in the sink) */
	movl	$0, kern_ingc(%rip)
	leaq	kern_tr+32(%rip), %r8              /* who called it: up to 12 addresses along rbp, now - the stack is used again after this */
	xorl	%ecx, %ecx
	movq	%rbp, %r9
5:	movl	$0, (%r8,%rcx,4)
	movabsq	$BASE+0x1000, %rdx
	cmpq	%rdx, %r9
	jb	7f
	leaq	16(%r9), %rdx
	cmpq	kern_top(%rip), %rdx
	ja	7f
	movl	8(%r9), %edx
	movl	%edx, (%r8,%rcx,4)
	movq	(%r9), %rdx
	cmpq	%r9, %rdx
	ja	6f
	xorl	%edx, %edx
6:	movq	%rdx, %r9
7:	incl	%ecx
	cmpl	$12, %ecx
	jb	5b
	leal	1(%rdi), %eax
	cmpl	$100, %edi
	jne	4f
	movl	$100, %eax
4:	movl	%eax, kern_tr+20(%rip)
	movq	kern_sp(%rip), %rcx
	testq	%rcx, %rcx
	jz	9f
	movq	%rcx, %rsp
	jmp	1b
9:	movl	$139, %edi                         /* a trap outside a command: the program cannot go on */
	jmp	exit
"Kern.Trap":
	xorl	%eax, %eax
	cmpl	$20, %edi
	jae	9f
	movslq	%edi, %rdi
	leaq	kern_tr(%rip), %rcx
	movl	(%rcx,%rdi,4), %eax
9:	ret
"Kern.Get":
	xorl	%eax, %eax
	cmpl	$4096, %edi
	jl	9f
	movl	%edi, %edi
	movabsq	$BASE, %rcx
	addq	%rcx, %rdi
	cmpq	kern_top(%rip), %rdi
	jae	9f
	movl	(%rdi), %eax
9:	ret

	.globl	"Kern.Time", "Kern.Sleep", "Kern.SetSink"
"Kern.Time":
	SYS 5
	ret
"Kern.Sleep":
	SYS 6
	ret
"Kern.SetSink":
	movq	%rdi, kern_sink(%rip)
	ret
kern_out:                                   /* (h, text, n): the text of Out: to the sink, or to the log of the kernel */
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	movq	%rsi, %rbx
	movslq	%edx, %r12
	cmpq	$0, kern_sink(%rip)
	je	8f
	cmpl	$0, kern_in(%rip)                  /* the sink itself writes with Out: not again */
	jne	8f
	movl	$1, kern_in(%rip)
	subq	$512, %rsp                         /* the sink may take as long as it likes: the buffer is printf's */
	cmpq	$512, %r12
	jbe	1f
	movl	$512, %r12d
1:	movq	%rsp, %rdi
	movq	%rbx, %rsi
	movq	%r12, %rcx
	rep movsb
	xorl	%r13d, %r13d
2:	cmpq	%r12, %r13
	jae	3f
	movzbl	(%rsp,%r13), %edi
	call	*kern_sink(%rip)
	incq	%r13
	jmp	2b
3:	addq	$512, %rsp
	movl	$0, kern_in(%rip)
	jmp	9f
8:	SYS 1
9:	popq	%r13
	popq	%r12
	popq	%rbx
	ret

/* ==== the screen ==== .fb = [.., w, h, frame, generation, closed ..] + 32: the pixels ==== */
	.globl	"Kern.Open", "Kern.Width", "Kern.Height", "Kern.Fill", "Kern.Dot", "Kern.Glyph", "Kern.Show", "Kern.In"
"Kern.Open":
	cmpq	$0, kern_back(%rip)                /* open already (System.Restart): the same picture */
	jne	7f
	xorl	%edi, %edi
	SYS 11
	testq	%rax, %rax
	jle	8f
	movl	$1, %edi
	SYS 11
	testq	%rax, %rax
	jle	8f
	movabsq	$0x8040000000, %rax
	movq	%rax, kern_fb(%rip)
	movl	4(%rax), %ecx
	movl	%ecx, kern_w(%rip)
	movl	8(%rax), %edx
	movl	%edx, kern_h(%rip)
	imull	%edx, %ecx
	movslq	%ecx, %rdi
	shlq	$2, %rdi
	call	malloc
	movq	%rax, kern_back(%rip)
	testq	%rax, %rax
	setnz	%al
	movzbl	%al, %eax
	ret
7:	movl	$1, %eax
	ret
8:	xorl	%eax, %eax
	ret
"Kern.Width":
	movl	kern_w(%rip), %eax
	ret
"Kern.Height":
	movl	kern_h(%rip), %eax
	ret
"Kern.Fill":                                /* (x, y, w, h, c), what falls outside is cut */
	addl	%edi, %edx                         /* x1 */
	addl	%esi, %ecx                         /* y1 */
	testl	%edi, %edi
	jns	1f
	xorl	%edi, %edi
1:	testl	%esi, %esi
	jns	2f
	xorl	%esi, %esi
2:	cmpl	kern_w(%rip), %edx
	jle	3f
	movl	kern_w(%rip), %edx
3:	cmpl	kern_h(%rip), %ecx
	jle	4f
	movl	kern_h(%rip), %ecx
4:	subl	%edi, %edx
	jle	9f
	subl	%esi, %ecx
	jle	9f
	movslq	kern_w(%rip), %r9
	movslq	%esi, %rax
	imulq	%r9, %rax
	movslq	%edi, %rdi
	addq	%rdi, %rax
	movq	kern_back(%rip), %rdi
	testq	%rdi, %rdi
	jz	9f
	leaq	(%rdi,%rax,4), %r10
	movl	%ecx, %r11d
	movl	%r8d, %eax
5:	movq	%r10, %rdi
	movl	%edx, %ecx
	rep stosl
	leaq	(%r10,%r9,4), %r10
	decl	%r11d
	jnz	5b
9:	ret
"Kern.Dot":                                 /* (x, y, c) */
	cmpl	kern_w(%rip), %edi
	jae	9f
	cmpl	kern_h(%rip), %esi
	jae	9f
	imull	kern_w(%rip), %esi
	addl	%edi, %esi
	movslq	%esi, %rsi
	movq	kern_back(%rip), %rax
	testq	%rax, %rax
	jz	9f
	movl	%edx, (%rax,%rsi,4)
9:	ret
"Kern.Glyph":                               /* (x, y, w, h, g, len, at, fg, bg): the last three on the stack; only a letter that is whole on the screen */
	pushq	%rbx
	pushq	%rbp
	pushq	%r12
	pushq	%r13
	movslq	40(%rsp), %rax                     /* at */
	addq	%rax, %r8
	movl	%edx, %r10d
	imull	%ecx, %r10d
	addl	40(%rsp), %r10d
	cmpl	%r9d, %r10d
	ja	9f
	testl	%edi, %edi
	js	9f
	testl	%esi, %esi
	js	9f
	leal	(%rdi,%rdx), %eax
	cmpl	kern_w(%rip), %eax
	jg	9f
	leal	(%rsi,%rcx), %eax
	cmpl	kern_h(%rip), %eax
	jg	9f
	cmpq	$0, kern_back(%rip)
	je	9f
	movl	48(%rsp), %eax                     /* the 16 colours between bg and fg, made when they change */
	movl	56(%rsp), %ebx
	cmpl	kern_fg(%rip), %eax
	jne	1f
	cmpl	kern_bg(%rip), %ebx
	je	3f
1:	movl	%eax, kern_fg(%rip)
	movl	%ebx, kern_bg(%rip)
	pushq	%rcx
	pushq	%rdx
	pushq	%rdi
	xorl	%edi, %edi                         /* the level 0..15 */
2:	xorl	%r12d, %r12d                       /* the colour */
	movl	$16, %ecx                          /* the channel: 16, 8, 0 */
21:	movl	kern_fg(%rip), %eax
	shrl	%cl, %eax
	movzbl	%al, %eax
	imull	%edi, %eax
	movl	kern_bg(%rip), %ebx
	shrl	%cl, %ebx
	movzbl	%bl, %ebx
	movl	$15, %r13d
	subl	%edi, %r13d
	imull	%r13d, %ebx
	addl	%ebx, %eax
	addl	$7, %eax
	xorl	%edx, %edx
	movl	$15, %ebx
	divl	%ebx
	shll	$8, %r12d
	orl	%eax, %r12d
	subl	$8, %ecx
	jns	21b
	leaq	kern_mix(%rip), %rax
	movl	%r12d, (%rax,%rdi,4)
	incl	%edi
	cmpl	$16, %edi
	jb	2b
	popq	%rdi
	popq	%rdx
	popq	%rcx
3:	movslq	kern_w(%rip), %rbp
	movslq	%esi, %rax
	imulq	%rbp, %rax
	movslq	%edi, %rdi
	addq	%rdi, %rax
	movq	kern_back(%rip), %r10
	leaq	(%r10,%rax,4), %r10
	leaq	kern_mix(%rip), %r11
4:	xorl	%ebx, %ebx
5:	movzbl	(%r8), %eax
	incq	%r8
	andl	$15, %eax
	movl	(%r11,%rax,4), %eax
	movl	%eax, (%r10,%rbx,4)
	incl	%ebx
	cmpl	%edx, %ebx
	jb	5b
	leaq	(%r10,%rbp,4), %r10
	decl	%ecx
	jnz	4b
9:	popq	%r13
	popq	%r12
	popq	%rbp
	popq	%rbx
	ret
"Kern.Show":
	movq	kern_fb(%rip), %rax
	testq	%rax, %rax
	jz	9f
	movl	kern_h(%rip), %ecx
	subl	kern_rows(%rip), %ecx              /* the rows of the sound are not a picture */
	imull	kern_w(%rip), %ecx
	leaq	32(%rax), %rdi
	movq	kern_back(%rip), %rsi
	rep movsl
	incl	12(%rax)
9:	ret
	.globl	"Kern.Ring", "Kern.Put"
"Kern.Ring":                                /* (rows): the samples lie under the picture, as Sound1 of the kernel reads them: w * rows - 2 of them, "SUN2", how many were written */
	xorl	%eax, %eax
	movl	%eax, kern_rows(%rip)
	testl	%edi, %edi
	jle	9f
	movq	kern_fb(%rip), %rcx
	testq	%rcx, %rcx
	jz	9f
	movabsq	$0x8080000000, %rdx
	cmpl	$1398099506, 80(%rdx)              /* in[20]: the kernel plays samples */
	jne	9f
	movl	kern_h(%rip), %esi
	subl	%edi, %esi
	cmpl	$100, %esi
	jl	9f
	movl	%edi, kern_rows(%rip)
	imull	kern_w(%rip), %esi
	movslq	%esi, %rsi
	leaq	32(%rcx,%rsi,4), %rcx
	movq	%rcx, kern_ring(%rip)
	imull	kern_w(%rip), %edi
	movl	%edi, kern_nring(%rip)
	leal	-2(%rdi), %eax
	movslq	%eax, %rsi
	movl	84(%rdx), %edx                     /* in[21]: how many it has played: we go on from there */
	movl	%edx, 4(%rcx,%rsi,4)
	movl	$1398099506, (%rcx,%rsi,4)
9:	ret
"Kern.Put":                                 /* (k, v) */
	cmpl	$0, kern_rows(%rip)
	je	9f
	cmpl	kern_nring(%rip), %edi
	jae	9f
	movslq	%edi, %rdi
	movq	kern_ring(%rip), %rax
	movl	%esi, (%rax,%rdi,4)
9:	ret
"Kern.In":
	xorl	%eax, %eax
	cmpq	$0, kern_fb(%rip)
	je	9f
	cmpl	$64, %edi
	jae	9f
	movslq	%edi, %rdi
	movabsq	$0x8080000000, %rcx
	movl	(%rcx,%rdi,4), %eax
9:	ret

/* ==== files (call 14) ==== */
	.globl	"Kern.Info", "Kern.Entry", "Kern.MakeDir", "Kern.Delete", "Kern.Rename"
"Kern.Info":                                /* (name, len) */
	movq	%rdi, %rsi
	xorl	%edi, %edi
	SYS 14
	ret
"Kern.Entry":                               /* (folder, len, k, name, cap) */
	movq	%rdi, %rsi
	movl	$1, %edi
	movq	%rcx, %r10                         /* (kind, folder, k, name, cap) */
	SYS 14
	ret
"Kern.MakeDir":
	movq	%rdi, %rsi
	movl	$4, %edi
2:	SYS 14
	testq	%rax, %rax
	setns	%al
	movzbl	%al, %eax
	ret
"Kern.Delete":
	pushq	%rdi
	movq	%rdi, %rsi
	movl	$5, %edi
	SYS 14
	popq	%rsi
	testq	%rax, %rax
	jns	1f
	movl	$10, %edi                          /* a folder? */
	jmp	2b
1:	movl	$1, %eax
	ret
"Kern.Rename":                              /* (old, len, new, len) */
	movq	%rdi, %rsi
	movq	%rdx, %r10
	xorl	%edx, %edx
	movl	$9, %edi
	jmp	2b

/* ==== other programs, the console (call 15, Link1) ==== */
	.globl	"Kern.Start", "Kern.ReadPipe", "Kern.WritePipe", "Kern.ClosePipe", "Kern.State", "Kern.Stop", "Kern.Line", "Kern.Word", "Kern.Answer"
"Kern.Start":                               /* (words, len, n, count) */
	movq	%rdi, %rsi
	movq	%rcx, %r10
	xorl	%edi, %edi                         /* (0, words, n, count) */
	SYS 15
	ret
"Kern.ReadPipe":                            /* (p, b, len) */
	movq	%rdx, %r10
	movq	%rsi, %rdx
	movslq	%edi, %rsi
	movl	$1, %edi                           /* (1, p, b, len) */
	SYS 15
	ret
"Kern.WritePipe":                           /* (p, b, len, from, n) */
	movslq	%ecx, %rcx
	addq	%rcx, %rsi
	movslq	%r8d, %r10
	movq	%rsi, %rdx
	movslq	%edi, %rsi
	movl	$2, %edi                           /* (2, p, b, n) */
	SYS 15
	ret
"Kern.ClosePipe":
	movl	$5, %eax
	jmp	1f
"Kern.State":
	movl	$3, %eax
	jmp	1f
"Kern.Stop":
	movl	$4, %eax
1:	movslq	%edi, %rsi
	movl	%eax, %edi
	SYS 15
	ret
"Kern.Line":                                /* (s, len) -> is there one? */
	movq	%rsi, %rdx
	movq	%rdi, %rsi
	movl	$6, %edi
	SYS 15
	testq	%rax, %rax
	setns	%al
	movzbl	%al, %eax
	ret
"Kern.Word":                                /* (s, len) */
	movq	%rsi, %rdx
	movq	%rdi, %rsi
	movl	$8, %edi
	SYS 15
	ret
"Kern.Answer":                              /* (k, s, len) */
	movq	%rdx, %r10
	movq	%rsi, %rdx
	movslq	%edi, %rsi
	movl	$10, %edi
	SYS 15
	testq	%rax, %rax
	setns	%al
	movzbl	%al, %eax
	ret

	.data
	.balign	8
"Kern.limit":	.quad	0                       /* below this the stack is full (set at the start: 64 KB above its end) */
kern_fg:	.long	-1
kern_bg:	.long	-1
	.set	KMAP, 0x100000                     /* a bit for every 16 bytes of a heap of up to 128 MB */
	.bss
	.balign	16
kern_mix:	.space	64
rover:	.quad	0
kern_end:	.quad	0                           /* the end of the heap */
kern_top:	.quad	0                           /* the end of the program */
kern_used:	.quad	0
kern_sp:	.quad	0
kern_sink:	.quad	0
kern_gc:	.quad	0                           /* who collects when NEW finds no room */
kern_ingc:	.long	0
kern_why:	.long	0
kern_fb:	.quad	0
kern_back:	.quad	0
kern_w:	.long	0
kern_h:	.long	0
kern_rows:	.long	0                           /* the rows that carry samples, their first word, how many words */
kern_nring:	.long	0
kern_ring:	.quad	0
kern_mapped:	.long	0
kern_ready:	.long	0
kern_armed:	.long	0
kern_full:	.long	0
kern_in:	.long	0
	.balign	16
kern_tr:	.space	96
kern_map:	.quad	0                           /* the bitmap: 1 MB in front of the heap */
