/* mesh8.s (15 dec 2026, formerly plasa7.s): Mesh8 for the fairies of Toor7 - the network as cells of the cube, system call 13.
   rdi = kind (0 open, 1 state, 2 send, 3 receive, 4 close, 5 reason), rsi = cell, rdx = the place, r10 = how much.
   Pion & Claude, 14.12.2026 */
	.text
	.globl	"Mesh8.init", "Mesh8.Open", "Mesh8.State", "Mesh8.Send", "Mesh8.Receive", "Mesh8.Close", "Mesh8.Reason"
"Mesh8.init":
	ret
"Mesh8.Open":                         /* (address: ptr rdi, len esi) -> cell */
	movq	%rdi, %rdx
	movl	%esi, %r10d
	cmpl	$200, %r10d
	jle	1f
	movl	$200, %r10d
1:	xorl	%esi, %esi
	xorl	%edi, %edi
	movl	$13, %eax
	syscall
	ret
"Mesh8.State":                            /* (c) */
	movslq	%edi, %rsi
	movl	$1, %edi
	movl	$13, %eax
	syscall
	ret
"Mesh8.Send":                          /* (c, ptr, len, n): n bytes, at most len */
	movl	%ecx, %r10d
	cmpl	%edx, %r10d
	jle	1f
	movl	%edx, %r10d
1:	movq	%rsi, %rdx
	movslq	%edi, %rsi
	movl	$2, %edi
	movl	$13, %eax
	syscall
	ret
"Mesh8.Receive":                         /* (c, ptr, len) */
	movl	%edx, %r10d
	movq	%rsi, %rdx
	movslq	%edi, %rsi
	movl	$3, %edi
	movl	$13, %eax
	syscall
	ret
"Mesh8.Close":                          /* (c) */
	movslq	%edi, %rsi
	movl	$4, %edi
	movl	$13, %eax
	syscall
	ret
"Mesh8.Reason":                            /* (c, ptr, len) */
	movl	%edx, %r10d
	movq	%rsi, %rdx
	movslq	%edi, %rsi
	movl	$5, %edi
	movl	$13, %eax
	syscall
	ret
	.globl	"Mesh8.Dice"
"Mesh8.Dice":                              /* (ptr rdi, len esi): random bytes */
	pushq	%rbx
	movq	%rdi, %r8
	movl	%esi, %r9d
	movl	$1, %eax
	cpuid
	xorl	%r10d, %r10d
	btl	$30, %ecx                          /* RDRAND? */
	jnc	1f
	movl	$1, %r10d
1:	rdtsc
	shlq	$32, %rdx
	orq	%rdx, %rax
	movq	%rax, %r11                         /* the state of the mix */
2:	testl	%r9d, %r9d
	jz	9f
	testl	%r10d, %r10d
	jz	3f
	rdrand	%rax
	jnc	3f
	jmp	4f
3:	rdtsc                                  /* without RDRAND: TSC + xorshift */
	xorq	%rax, %r11
	movq	%r11, %rax
	shlq	$13, %rax
	xorq	%rax, %r11
	movq	%r11, %rax
	shrq	$7, %rax
	xorq	%rax, %r11
	movq	%r11, %rax
	shlq	$17, %rax
	xorq	%rax, %r11
	movq	%r11, %rax
4:	movb	%al, (%r8)
	incq	%r8
	decl	%r9d
	jmp	2b
9:	popq	%rbx
	ret

/* ---- Toor7-90: folders and whole files ---- */
	.globl	"Mesh8.Entry", "Mesh8.OpenFile", "Mesh8.Fetch", "Mesh8.CloseFile"
"Mesh8.Entry":                        /* (folder ptr rdi, len esi, k edx, name ptr rcx, len r8d) */
	movq	%rdi, %rsi
	movslq	%edx, %rdx
	movq	%rcx, %r10
	movslq	%r8d, %r8
	movl	$1, %edi
	movl	$14, %eax
	syscall
	ret
"Mesh8.OpenFile":                     /* (name ptr rdi, len esi) */
	xorl	%esi, %esi
	movl	$3, %eax
	syscall
	ret
"Mesh8.Fetch":                        /* (h edi, b ptr rsi, len edx, at ecx, n r8d) */
	testl	%ecx, %ecx
	js	8f
	subl	%ecx, %edx                         /* the room left after "at" */
	jle	8f
	cmpl	%edx, %r8d
	jle	1f
	movl	%edx, %r8d
1:	movslq	%edi, %rdi
	movslq	%ecx, %rcx
	addq	%rcx, %rsi
	movslq	%r8d, %rdx
	movl	$2, %eax
	syscall
	ret
8:	xorl	%eax, %eax
	ret
"Mesh8.CloseFile":
	movslq	%edi, %rdi
	movl	$4, %eax
	syscall
	ret

/* ---- Toor7-98 ---- */
	.globl	"Mesh8.MakeDir"
"Mesh8.MakeDir":                      /* (name ptr rdi, len esi) */
	movq	%rdi, %rsi
	movl	$4, %edi
	movl	$14, %eax
	syscall
	ret

/* ---- Toor7-100: a big file, read from any place ---- */
	.globl	"Mesh8.OpenBig", "Mesh8.Jump", "Mesh8.Size"
"Mesh8.OpenBig":                      /* (name ptr rdi, len esi) */
	movq	%rdi, %rsi
	xorl	%edx, %edx
	movl	$6, %edi
	movl	$14, %eax
	syscall
	ret
"Mesh8.Jump":                         /* (h edi, at esi) */
	movslq	%esi, %rdx
	movslq	%edi, %rsi
	movl	$2, %edi
	movl	$14, %eax
	syscall
	ret
"Mesh8.Size":                         /* (h edi) */
	movslq	%edi, %rsi
	movl	$3, %edi
	movl	$14, %eax
	syscall
	ret

/* ---- Toor7-103: the films, the second time (AvcB2, AvcP2): the arithmetic decoder and the coefficients of a block, taking a block from another
   picture, the inverse transforms, guessing from the neighbours, softening the edges of a whole square (SSE2). Nothing is checked here: the Oberon
   that calls them keeps the places inside its arrays. An open array comes as address + length. ----
   The arithmetic decoder (CABAC): the window cb_v holds, from its bit 62 down, the 9 bits of the offset and then cb_n bits that follow; the range has
   9 bits. A context is one byte: state * 2 + the likelier bit. */
	.data
	.balign	64
cb_v:	.quad	0
cb_p:	.quad	0                                  /* the next byte to take */
cb_e:	.quad	0                                  /* the end of the piece + 8 */
cb_b:	.quad	0                                  /* its beginning */
cb_r:	.long	510
cb_n:	.long	0
cb_x:	.long	0                                  /* 1: it read far past the end */
	.balign	64
cb_s:	.skip	512                                /* the contexts */
cb_t:	.skip	1280                               /* 0: what the other bit takes of the range (range / 64, context); 512: the next contexts (+128: the likelier); 768: how far to move */
	/* the coefficients: 8 nodes: the context of "more than 1", of "more still", the next node after a 1, after a bigger one; then the same for the DC of the colours */
	.byte	1, 2, 3, 4, 0, 0, 0, 0,  5, 5, 5, 5, 6, 7, 8, 9,  1, 2, 3, 3, 4, 5, 6, 7,  4, 4, 4, 4, 5, 6, 7, 7
	.byte	1, 2, 3, 4, 0, 0, 0, 0,  5, 5, 5, 5, 6, 7, 8, 8,  1, 2, 3, 3, 4, 5, 6, 7,  4, 4, 4, 4, 5, 6, 7, 7
cb_m:	.skip	128                                /* the contexts of the map of an 8x8: is it there (64), is it the last (64) */
	.balign	4
cb_c:	.long	105, 227, 16, 0,  120, 237, 15, 0,  134, 247, 16, 0,  149, 257, 4, 0,  152, 266, 15, 0,  402, 426, 64, 0   /* for each kind of block: the map, the sizes, how many */
	.text
	.globl	"Mesh8.CabTab", "Mesh8.CabNew", "Mesh8.CabGo", "Mesh8.Bin", "Mesh8.Pass", "Mesh8.End", "Mesh8.CabAt", "Mesh8.CabBad", "Mesh8.Some"

"Mesh8.CabTab":                       /* (i, v): the tables, a byte at a time: 0 .. 1279 as above, 1344 .. 1471 the map of an 8x8 */
	leaq	cb_t(%rip), %rax
	movslq	%edi, %rdi
	movb	%sil, (%rax,%rdi)
	ret

"Mesh8.CabNew":                       /* (tab rdi, len, at edx, qp ecx): 472 contexts from pairs (m, n) */
	movslq	%edx, %rdx
	addq	%rdx, %rdi
	movl	%ecx, %r8d
	leaq	cb_s(%rip), %r9
	xorl	%edx, %edx
1:	movsbl	(%rdi,%rdx,2), %eax
	movsbl	1(%rdi,%rdx,2), %ecx
	imull	%r8d, %eax
	sarl	$4, %eax
	addl	%ecx, %eax
	movl	$1, %ecx
	cmpl	%ecx, %eax
	cmovll	%ecx, %eax
	movl	$126, %ecx
	cmpl	%ecx, %eax
	cmovgl	%ecx, %eax
	subl	$64, %eax                          /* 0 ..: the likelier bit is 1; below: 0 */
	js	2f
	leal	1(%rax,%rax), %eax
	jmp	3f
2:	notl	%eax
	addl	%eax, %eax
3:	movb	%al, (%r9,%rdx)
	incl	%edx
	cmpl	$472, %edx
	jb	1b
	ret

"Mesh8.CabGo":                        /* (r rdi, len, at edx, n ecx): from the byte r[at]; the piece ends at r[n], 16 bytes of 0 follow */
	movq	%rdi, cb_b(%rip)
	movslq	%ecx, %rcx
	leaq	8(%rdi,%rcx), %rax
	movq	%rax, cb_e(%rip)
	movslq	%edx, %rdx
	addq	%rdx, %rdi
	movq	(%rdi), %rax
	bswapq	%rax
	shrq	$1, %rax
	movq	%rax, cb_v(%rip)
	addq	$7, %rdi
	movq	%rdi, cb_p(%rip)
	movl	$47, cb_n(%rip)
	movl	$510, cb_r(%rip)
	movl	$0, cb_x(%rip)
	ret

/* in registers: r8 the window, r9d the range, r10d the bits that follow, r11 the next byte, r12 the tables */
	.macro	CABIN
	movq	cb_v(%rip), %r8
	movl	cb_r(%rip), %r9d
	movl	cb_n(%rip), %r10d
	movq	cb_p(%rip), %r11
	.endm
	.macro	CABOUT
	movq	%r8, cb_v(%rip)
	movl	%r9d, cb_r(%rip)
	movl	%r10d, cb_n(%rip)
	movq	%r11, cb_p(%rip)
	.endm
/* at least "n" bits must follow; changes rcx, rdi */
	.macro	FEED	n
	cmpl	$\n, %r10d
	jge	77f
	leal	10(%r10), %ecx
	movq	(%r11), %rdi
	bswapq	%rdi
	shrq	%cl, %rdi
	orq	%rdi, %r8
	movl	$54, %ecx
	subl	%r10d, %ecx
	shrl	$3, %ecx
	addq	%rcx, %r11
	leal	(%r10,%rcx,8), %r10d
	cmpq	cb_e(%rip), %r11
	jbe	77f
	movq	cb_e(%rip), %r11
	incl	cb_x(%rip)
77:
	.endm
/* a bit with the context at (rsi): eax; changes rcx, rdx, rdi, rbp */
	.macro	BIN
	movzbl	(%rsi), %eax
	movl	%r9d, %ecx
	andl	$0xC0, %ecx
	leal	(%rax,%rcx,2), %ecx
	movzbl	(%r12,%rcx), %edx                  /* what the other bit takes */
	subl	%edx, %r9d
	movq	%r9, %rdi
	shlq	$54, %rdi
	movq	%r8, %rbp
	subq	%rdi, %rbp                         /* below: the likelier one */
	cmovaeq	%rbp, %r8
	cmovael	%edx, %r9d
	sbbl	%ecx, %ecx
	notl	%ecx
	xorl	%ecx, %eax
	movslq	%eax, %rdx
	movzbl	640(%r12,%rdx), %edx
	movb	%dl, (%rsi)
	movzbl	768(%r12,%r9), %ecx
	shll	%cl, %r9d
	shlq	%cl, %r8
	subl	%ecx, %r10d
	andl	$1, %eax
	.endm
/* a bit without context: CF = 0: it is 1; ecx = 0 if it is 1, -1 if 0; changes rdi, rbp */
	.macro	EVEN
	movq	%r9, %rdi
	shlq	$53, %rdi
	movq	%r8, %rbp
	subq	%rdi, %rbp
	cmovaeq	%rbp, %r8
	sbbl	%ecx, %ecx
	addq	%r8, %r8
	decl	%r10d
	.endm

"Mesh8.Bin":                          /* (c edi) */
	pushq	%rbp
	pushq	%r12
	leaq	cb_s(%rip), %rsi
	movslq	%edi, %rdi
	addq	%rdi, %rsi
	leaq	cb_t(%rip), %r12
	CABIN
	BIN
	FEED	16
	CABOUT
	popq	%r12
	popq	%rbp
	ret

"Mesh8.Pass":
	pushq	%rbp
	CABIN
	EVEN
	leal	1(%rcx), %eax
	FEED	16
	CABOUT
	popq	%rbp
	ret

"Mesh8.End":                          /* the bit that ends the slice, or begins raw points */
	CABIN
	subl	$2, %r9d
	movq	%r9, %rdi
	shlq	$54, %rdi
	xorl	%eax, %eax
	cmpq	%rdi, %r8
	jae	2f
	cmpl	$256, %r9d
	jae	1f
	addl	%r9d, %r9d
	addq	%r8, %r8
	decl	%r10d
	FEED	16
1:	CABOUT
	ret
2:	incl	%eax
	CABOUT
	ret

"Mesh8.CabAt":                        /* after End() = TRUE: the byte that follows */
	movq	cb_p(%rip), %rax
	subq	cb_b(%rip), %rax
	shll	$3, %eax
	subl	cb_n(%rip), %eax
	addl	$14, %eax                          /* 7 bits more are taken at the end, then to a whole byte */
	shrl	$3, %eax
	ret

"Mesh8.CabBad":
	xorl	%eax, %eax
	cmpl	$8, cb_x(%rip)
	seta	%al
	ret

/* Some(VAR q; at; zz; zat; dq; dat; cat): the coefficients of a block into q[at ..], already multiplied with dq; the answer: how many are not 0.
   cat: 0 the DC of a 16x16, 3 the DC of a colour (these as INTEGERs, not multiplied); 1 the rest of a 16x16, 2 a 4x4, 4 the rest of a colour, 5 an 8x8
   (as words of 16 bits, two in an INTEGER) */
	.set	S_IX, 0                            /* 65 x 8: where the coefficients are */
	.set	S_ZZ, 520
	.set	S_DQ, 528
	.set	S_Q, 536
	.set	S_N, 544
	.set	S_CAT, 548
	.set	S_ADD, 552
	.set	S_SH, 556
	.set	S_ALL, 568
"Mesh8.Some":                         /* q rdi, len, at edx, zz rcx, len, zat r9d; 8 dq, 16 len, 24 dat, 32 cat */
	movq	8(%rsp), %rax
	movslq	24(%rsp), %r10
	leaq	(%rax,%r10,4), %rax                /* dq */
	movl	32(%rsp), %r10d                    /* cat */
	pushq	%rbx
	pushq	%rbp
	pushq	%r12
	pushq	%r13
	pushq	%r14
	pushq	%r15
	subq	$S_ALL, %rsp
	movq	%rax, S_DQ(%rsp)
	movslq	%edx, %rdx
	leaq	(%rdi,%rdx,4), %rdi
	movq	%rdi, S_Q(%rsp)
	movslq	%r9d, %r9
	leaq	(%rcx,%r9,4), %rcx                 /* zz */
	movl	%r10d, S_CAT(%rsp)
	leaq	cb_c(%rip), %r13
	shll	$4, %r10d
	addq	%r10, %r13                         /* what belongs to this kind */
	leaq	cb_s(%rip), %r14
	leaq	cb_t(%rip), %r12
	movq	%rsp, %rbx
	pxor	%xmm0, %xmm0
	movdqu	%xmm0, (%rdi)                      /* first all 0 */
	cmpl	$48, %r10d
	je	1f
	movdqu	%xmm0, 16(%rdi)
	cmpl	$80, %r10d
	je	20f
	testl	%r10d, %r10d
	jnz	1f
	movdqu	%xmm0, 32(%rdi)
	movdqu	%xmm0, 48(%rdi)
1:	movslq	(%r13), %rsi                       /* the map: the contexts stand in order, "the last" 61 further */
	addq	%r14, %rsi
	leaq	(,%rsi,4), %rax
	subq	%rax, %rcx
	movq	%rcx, S_ZZ(%rsp)                   /* so that zz can be asked with the address of the context */
	movslq	8(%r13), %r15
	leaq	-1(%rsi,%r15), %r15                /* the last place: nothing is said of it */
	CABIN
	.balign	16
2:	FEED	14
	BIN
	testl	%eax, %eax
	jz	3f
	movq	%rsi, (%rbx)
	addq	$8, %rbx
	addq	$61, %rsi
	BIN
	subq	$61, %rsi
	testl	%eax, %eax
	jnz	5f
3:	incq	%rsi
	cmpq	%r15, %rsi
	jb	2b
	movq	%rsi, (%rbx)
	addq	$8, %rbx
	jmp	5f
20:	movdqu	%xmm0, 32(%rdi)                    /* an 8x8: the contexts from tables */
	movdqu	%xmm0, 48(%rdi)
	movdqu	%xmm0, 64(%rdi)
	movdqu	%xmm0, 80(%rdi)
	movdqu	%xmm0, 96(%rdi)
	movdqu	%xmm0, 112(%rdi)
	movq	%rcx, S_ZZ(%rsp)
	movq	%r13, S_ADD(%rsp)
	leaq	402(%r14), %r14
	xorl	%r13d, %r13d
	leaq	cb_m(%rip), %r15
	CABIN
	.balign	16
4:	FEED	14
	movzbl	(%r15,%r13), %esi
	addq	%r14, %rsi
	BIN
	testl	%eax, %eax
	jz	41f
	movq	%r13, (%rbx)
	addq	$8, %rbx
	movzbl	64(%r15,%r13), %esi
	leaq	15(%r14,%rsi), %rsi
	BIN
	testl	%eax, %eax
	jnz	42f
41:	incl	%r13d
	cmpl	$63, %r13d
	jb	4b
	movq	%r13, (%rbx)
	addq	$8, %rbx
42:	movq	S_ADD(%rsp), %r13
	leaq	cb_s(%rip), %r14
5:	movslq	4(%r13), %r13                      /* the sizes, from the last one back */
	addq	%r14, %r13
	movq	%rbx, %rax
	subq	%rsp, %rax
	shrl	$3, %eax
	movl	%eax, S_N(%rsp)
	xorl	%r14d, %r14d                       /* the node */
	movl	S_CAT(%rsp), %eax
	cmpl	$3, %eax
	je	60f
	testl	%eax, %eax
	je	60f
	movl	$8, S_ADD(%rsp)
	movl	$4, S_SH(%rsp)
	cmpl	$5, %eax
	jne	6f
	movl	$32, S_ADD(%rsp)
	movl	$6, S_SH(%rsp)
	.balign	16
6:	FEED	16
	movzbl	1280(%r12,%r14), %esi
	addq	%r13, %rsi
	BIN
	movl	$1, %r15d
	testl	%eax, %eax
	jnz	8f
	movzbl	1296(%r12,%r14), %r14d
7:	EVEN                                       /* the sign */
	notl	%ecx
	xorl	%ecx, %r15d
	subl	%ecx, %r15d
	subq	$8, %rbx
	movq	(%rbx), %rcx
	movq	S_ZZ(%rsp), %rdx
	movslq	(%rdx,%rcx,4), %rdi
	movq	S_DQ(%rsp), %rdx
	imull	(%rdx,%rdi,4), %r15d
	addl	S_ADD(%rsp), %r15d
	movl	S_SH(%rsp), %ecx
	sarl	%cl, %r15d
	movq	S_Q(%rsp), %rdx
	movw	%r15w, (%rdx,%rdi,2)
	cmpq	%rsp, %rbx
	ja	6b
	jmp	99f
8:	movzbl	1288(%r12,%r14), %esi
	addq	%r13, %rsi
	movzbl	1304(%r12,%r14), %r14d
	incl	%r15d
9:	FEED	10
	BIN
	testl	%eax, %eax
	jz	7b
	incl	%r15d
	cmpl	$15, %r15d
	jb	9b
	call	cb_big
	jmp	7b

	.balign	16
	/* the same for the DCs: INTEGERs as they are */
60:	FEED	16
	movzbl	1280(%r12,%r14), %esi
	addq	%r13, %rsi
	BIN
	movl	$1, %r15d
	testl	%eax, %eax
	jnz	80f
	movzbl	1296(%r12,%r14), %r14d
70:	EVEN
	notl	%ecx
	xorl	%ecx, %r15d
	subl	%ecx, %r15d
	subq	$8, %rbx
	movq	(%rbx), %rcx
	movq	S_ZZ(%rsp), %rdx
	movslq	(%rdx,%rcx,4), %rdi
	movq	S_Q(%rsp), %rdx
	movl	%r15d, (%rdx,%rdi,4)
	cmpq	%rsp, %rbx
	ja	60b
	jmp	99f
80:	movzbl	1288(%r12,%r14), %esi
	cmpl	$3, S_CAT(%rsp)
	jne	81f
	movzbl	1320(%r12,%r14), %esi              /* the DC of the colours has one context less */
81:	addq	%r13, %rsi
	movzbl	1304(%r12,%r14), %r14d
	incl	%r15d
90:	FEED	10
	BIN
	testl	%eax, %eax
	jz	70b
	incl	%r15d
	cmpl	$15, %r15d
	jb	90b
	call	cb_big
	jmp	70b

99:	FEED	16
	CABOUT
	movl	S_N(%rsp), %eax
	addq	$S_ALL, %rsp
	popq	%r15
	popq	%r14
	popq	%r13
	popq	%r12
	popq	%rbp
	popq	%rbx
	ret

cb_big:                                    /* r15d := 15 + a number without contexts (Exp-Golomb) */
	xorl	%edx, %edx
1:	FEED	10
	EVEN
	testl	%ecx, %ecx
	js	2f
	movl	$1, %eax
	movl	%edx, %ecx
	shll	%cl, %eax
	addl	%eax, %r15d
	incl	%edx
	cmpl	$24, %edx
	jb	1b
	addl	$99, cb_x(%rip)                    /* impossible */
	xorl	%edx, %edx
2:	decl	%edx
	js	3f
	FEED	10
	EVEN
	leal	1(%rcx), %eax
	movl	%edx, %ecx
	shll	%cl, %eax
	addl	%eax, %r15d
	jmp	2b
3:	FEED	10
	ret

/* ---------- a block from another picture ---------- */
	.section .rodata
	.balign	16
fm_16:	.word	16, 16, 16, 16, 16, 16, 16, 16
fm_32:	.word	32, 32, 32, 32, 32, 32, 32, 32
fm_8:	.word	8, 8, 8, 8, 8, 8, 8, 8
fm_4:	.word	4, 4, 4, 4, 4, 4, 4, 4
fm_2:	.word	2, 2, 2, 2, 2, 2, 2, 2
fm_1b:	.byte	1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1
	.text
	.globl	"Mesh8.Half", "Mesh8.Join", "Mesh8.Eighth", "Mesh8.One", "Mesh8.Two", "Mesh8.Edge"

/* x0 := x0 + x1 - 5 (x2 + x3) + 20 (x4 + x5), 8 words */
	.macro	SIX
	paddw	%xmm1, %xmm0
	paddw	%xmm3, %xmm2
	paddw	%xmm5, %xmm4
	psllw	$2, %xmm4
	psubw	%xmm2, %xmm4
	movdqa	%xmm4, %xmm1
	psllw	$2, %xmm1
	paddw	%xmm1, %xmm4
	paddw	%xmm4, %xmm0
	.endm
	.macro	WORDS
	punpcklbw %xmm7, %xmm0
	punpcklbw %xmm7, %xmm1
	punpcklbw %xmm7, %xmm2
	punpcklbw %xmm7, %xmm3
	punpcklbw %xmm7, %xmm4
	punpcklbw %xmm7, %xmm5
	.endm
/* a line of 8 or 4 points: r10d says how many are left */
	.macro	PUT	x, to
	cmpl	$4, %r10d
	je	71f
	movq	\x, (\to)
	jmp	72f
71:	movd	\x, (\to)
72:
	.endm

/* Half(VAR d; da, ds; s; sa, ss, w, h, kind): the points between: kind 0 with the next one, 1 with the one below, 2 the middle of four. w = 4, 8, 16 */
"Mesh8.Half":                         /* rdi d, len, edx da, ecx ds, r8 s, len; 8 sa, 16 ss, 24 w, 32 h, 40 kind */
	pushq	%rbx
	movslq	%edx, %rdx
	addq	%rdx, %rdi
	movslq	%ecx, %rbx                         /* rbx: the step in d */
	movslq	16(%rsp), %rax
	leaq	(%r8,%rax), %rcx
	movslq	24(%rsp), %r8                      /* r8: the step in s */
	movl	32(%rsp), %r10d
	movl	40(%rsp), %r11d
	movl	48(%rsp), %eax
	pxor	%xmm7, %xmm7
	movdqa	fm_16(%rip), %xmm6
	cmpl	$1, %eax
	je	3f
	ja	5f
1:	movq	%rcx, %rsi                         /* across: a column of 8 points */
	movq	%rdi, %rdx
	movl	%r11d, %eax
	cmpl	$4, %r10d
	je	12f
2:	movq	-2(%rsi), %xmm0
	movq	3(%rsi), %xmm1
	movq	-1(%rsi), %xmm2
	movq	2(%rsi), %xmm3
	movq	(%rsi), %xmm4
	movq	1(%rsi), %xmm5
	WORDS
	SIX
	paddw	%xmm6, %xmm0
	psraw	$5, %xmm0
	packuswb %xmm0, %xmm0
	movq	%xmm0, (%rdx)
	addq	%r8, %rsi
	addq	%rbx, %rdx
	decl	%eax
	jnz	2b
	addq	$8, %rcx
	addq	$8, %rdi
	subl	$8, %r10d
	jg	1b
	popq	%rbx
	ret
12:	movq	-2(%rsi), %xmm0
	movd	3(%rsi), %xmm1
	movd	-1(%rsi), %xmm2
	movd	2(%rsi), %xmm3
	movd	(%rsi), %xmm4
	movd	1(%rsi), %xmm5
	WORDS
	SIX
	paddw	%xmm6, %xmm0
	psraw	$5, %xmm0
	packuswb %xmm0, %xmm0
	movd	%xmm0, (%rdx)
	addq	%r8, %rsi
	addq	%rbx, %rdx
	decl	%eax
	jnz	12b
	popq	%rbx
	ret
3:	movq	%rcx, %rsi                         /* down: the five lines above stay in x0 .. x4 */
	subq	%r8, %rsi
	subq	%r8, %rsi
	movq	%rdi, %rdx
	movl	%r11d, %eax
	movq	(%rsi), %xmm8
	movq	(%rsi,%r8), %xmm9
	leaq	(%rsi,%r8,2), %rsi
	movq	(%rsi), %xmm10
	movq	(%rsi,%r8), %xmm11
	leaq	(%rsi,%r8,2), %rsi
	movq	(%rsi), %xmm12
	addq	%r8, %rsi
	punpcklbw %xmm7, %xmm8
	punpcklbw %xmm7, %xmm9
	punpcklbw %xmm7, %xmm10
	punpcklbw %xmm7, %xmm11
	punpcklbw %xmm7, %xmm12
4:	movq	(%rsi), %xmm1
	punpcklbw %xmm7, %xmm1
	movdqa	%xmm8, %xmm0
	movdqa	%xmm9, %xmm8
	movdqa	%xmm9, %xmm2
	movdqa	%xmm10, %xmm9
	movdqa	%xmm10, %xmm4
	movdqa	%xmm11, %xmm10
	movdqa	%xmm11, %xmm5
	movdqa	%xmm12, %xmm11
	movdqa	%xmm12, %xmm3
	movdqa	%xmm1, %xmm12
	SIX
	paddw	%xmm6, %xmm0
	psraw	$5, %xmm0
	packuswb %xmm0, %xmm0
	PUT	%xmm0, %rdx
	addq	%r8, %rsi
	addq	%rbx, %rdx
	decl	%eax
	jnz	4b
	addq	$8, %rcx
	addq	$8, %rdi
	subl	$8, %r10d
	jg	3b
	popq	%rbx
	ret
5:	subq	$352, %rsp                         /* the middle: first across (21 lines of 8 words at most), then down */
6:	movq	%rcx, %rsi
	subq	%r8, %rsi
	subq	%r8, %rsi
	movq	%rsp, %rdx
	leal	5(%r11), %eax
7:	movq	-2(%rsi), %xmm0
	movq	3(%rsi), %xmm1
	movq	-1(%rsi), %xmm2
	movq	2(%rsi), %xmm3
	movq	(%rsi), %xmm4
	movq	1(%rsi), %xmm5
	WORDS
	SIX
	movdqu	%xmm0, (%rdx)
	addq	%r8, %rsi
	addq	$16, %rdx
	decl	%eax
	jnz	7b
	movq	%rsp, %rsi
	movq	%rdi, %rdx
	movl	%r11d, %eax
	movdqa	fm_32(%rip), %xmm6
	movdqu	(%rsi), %xmm8
	movdqu	16(%rsi), %xmm9
	movdqu	32(%rsi), %xmm10
	movdqu	48(%rsi), %xmm11
	movdqu	64(%rsi), %xmm12
8:	movdqu	80(%rsi), %xmm1                    /* ((a - b) / 4 - b + c) / 4 + c = (a - 5 b + 20 c) / 16, rounded down at every step */
	movdqa	%xmm8, %xmm0
	movdqa	%xmm9, %xmm8
	movdqa	%xmm9, %xmm2
	movdqa	%xmm10, %xmm9
	movdqa	%xmm10, %xmm4
	movdqa	%xmm11, %xmm10
	paddw	%xmm1, %xmm0
	paddw	%xmm12, %xmm2
	paddw	%xmm11, %xmm4
	movdqa	%xmm12, %xmm11
	movdqa	%xmm1, %xmm12
	psubw	%xmm2, %xmm0
	psraw	$2, %xmm0
	psubw	%xmm2, %xmm0
	paddsw	%xmm4, %xmm0
	psraw	$2, %xmm0
	paddw	%xmm4, %xmm0
	paddw	%xmm6, %xmm0
	psraw	$6, %xmm0
	packuswb %xmm0, %xmm0
	PUT	%xmm0, %rdx
	addq	$16, %rsi
	addq	%rbx, %rdx
	decl	%eax
	jnz	8b
	addq	$8, %rcx
	addq	$8, %rdi
	subl	$8, %r10d
	jg	6b
	addq	$352, %rsp
	popq	%rbx
	ret

/* Join(VAR d; da, ds; s; sa, ss; t; ta, ts, w, h): d := the mean of s and t, rounded up; the same place twice = a copy. w = 2, 4, 8 or 16 */
"Mesh8.Join":                         /* rdi d, esi, edx da, ecx ds, r8 s, r9d, 8 sa, 16 ss, 24 t, 32, 40 ta, 48 ts, 56 w, 64 h */
	movslq	%edx, %rdx
	addq	%rdx, %rdi
	movslq	%ecx, %rcx
	movslq	8(%rsp), %rax
	addq	%rax, %r8
	movslq	16(%rsp), %rsi
	movslq	40(%rsp), %rax
	movq	24(%rsp), %r9
	addq	%rax, %r9
	movslq	48(%rsp), %rdx
	movl	56(%rsp), %eax
	movl	64(%rsp), %r10d
	cmpq	%r8, %r9
	je	10f
	cmpl	$8, %eax
	je	2f
	jb	3f
1:	movdqu	(%r8), %xmm0
	movdqu	(%r9), %xmm1
	pavgb	%xmm1, %xmm0
	movdqu	%xmm0, (%rdi)
	addq	%rsi, %r8
	addq	%rdx, %r9
	addq	%rcx, %rdi
	decl	%r10d
	jnz	1b
	ret
2:	movq	(%r8), %xmm0
	movq	(%r9), %xmm1
	pavgb	%xmm1, %xmm0
	movq	%xmm0, (%rdi)
	addq	%rsi, %r8
	addq	%rdx, %r9
	addq	%rcx, %rdi
	decl	%r10d
	jnz	2b
	ret
3:	cmpl	$4, %eax
	jb	5f
4:	movd	(%r8), %xmm0
	movd	(%r9), %xmm1
	pavgb	%xmm1, %xmm0
	movd	%xmm0, (%rdi)
	addq	%rsi, %r8
	addq	%rdx, %r9
	addq	%rcx, %rdi
	decl	%r10d
	jnz	4b
	ret
5:	movzwl	(%r8), %eax
	movd	%eax, %xmm0
	movzwl	(%r9), %eax
	movd	%eax, %xmm1
	pavgb	%xmm1, %xmm0
	movd	%xmm0, %eax
	movw	%ax, (%rdi)
	addq	%rsi, %r8
	addq	%rdx, %r9
	addq	%rcx, %rdi
	decl	%r10d
	jnz	5b
	ret
10:	cmpl	$8, %eax                           /* a copy */
	je	12f
	jb	13f
11:	movdqu	(%r8), %xmm0
	movdqu	(%r8,%rsi), %xmm1
	leaq	(%r8,%rsi,2), %r8
	movdqu	%xmm0, (%rdi)
	movdqu	%xmm1, (%rdi,%rcx)
	leaq	(%rdi,%rcx,2), %rdi
	subl	$2, %r10d
	jnz	11b
	ret
12:	movq	(%r8), %rax
	movq	%rax, (%rdi)
	addq	%rsi, %r8
	addq	%rcx, %rdi
	decl	%r10d
	jnz	12b
	ret
13:	cmpl	$4, %eax
	jb	15f
14:	movl	(%r8), %eax
	movl	%eax, (%rdi)
	addq	%rsi, %r8
	addq	%rcx, %rdi
	decl	%r10d
	jnz	14b
	ret
15:	movzwl	(%r8), %eax
	movw	%ax, (%rdi)
	addq	%rsi, %r8
	addq	%rcx, %rdi
	decl	%r10d
	jnz	15b
	ret

/* Eighth(VAR d; da, ds; s; sa, ss, w, h, fx, fy): the colours, between four points; w = 2, 4 or 8 */
"Mesh8.Eighth":                       /* rdi d, esi, edx da, ecx ds, r8 s, r9d; 8 sa, 16 ss, 24 w, 32 h, 40 fx, 48 fy */
	movslq	%edx, %rdx
	addq	%rdx, %rdi
	movslq	%ecx, %rsi                         /* rsi: the step in d */
	movslq	8(%rsp), %rax
	leaq	(%r8,%rax), %rcx
	movslq	16(%rsp), %r8
	movl	40(%rsp), %eax
	movl	48(%rsp), %edx
	pxor	%xmm8, %xmm8
	testl	%eax, %eax
	jz	20f
	testl	%edx, %edx
	jz	10f
	movl	%eax, %r9d
	imull	%edx, %r9d                         /* fx fy */
	movd	%r9d, %xmm7
	leal	(,%rdx,8), %r10d
	subl	%r9d, %r10d                        /* (8 - fx) fy */
	movd	%r10d, %xmm6
	leal	(,%rax,8), %r11d
	subl	%r9d, %r11d                        /* fx (8 - fy) */
	movd	%r11d, %xmm5
	movl	$64, %eax
	subl	%r9d, %eax
	subl	%r10d, %eax
	subl	%r11d, %eax
	movd	%eax, %xmm4
	pshuflw	$0, %xmm4, %xmm4
	punpcklqdq %xmm4, %xmm4
	pshuflw	$0, %xmm5, %xmm5
	punpcklqdq %xmm5, %xmm5
	pshuflw	$0, %xmm6, %xmm6
	punpcklqdq %xmm6, %xmm6
	pshuflw	$0, %xmm7, %xmm7
	punpcklqdq %xmm7, %xmm7
	movdqa	fm_32(%rip), %xmm9
	movl	24(%rsp), %eax
	movl	32(%rsp), %r10d
	movq	(%rcx), %xmm2                      /* the line, and the line moved by one point */
	movq	1(%rcx), %xmm3
	punpcklbw %xmm8, %xmm2
	punpcklbw %xmm8, %xmm3
1:	addq	%r8, %rcx
	movdqa	%xmm2, %xmm0
	movdqa	%xmm3, %xmm1
	pmullw	%xmm4, %xmm0
	pmullw	%xmm5, %xmm1
	paddw	%xmm1, %xmm0
	movq	(%rcx), %xmm2
	movq	1(%rcx), %xmm3
	punpcklbw %xmm8, %xmm2
	punpcklbw %xmm8, %xmm3
	movdqa	%xmm2, %xmm1
	pmullw	%xmm6, %xmm1
	paddw	%xmm1, %xmm0
	movdqa	%xmm3, %xmm1
	pmullw	%xmm7, %xmm1
	paddw	%xmm1, %xmm0
	paddw	%xmm9, %xmm0
	psrlw	$6, %xmm0
	packuswb %xmm0, %xmm0
	cmpl	$4, %eax
	je	2f
	jb	3f
	movq	%xmm0, (%rdi)
	jmp	4f
2:	movd	%xmm0, (%rdi)
	jmp	4f
3:	movd	%xmm0, %edx
	movw	%dx, (%rdi)
4:	addq	%rsi, %rdi
	decl	%r10d
	jnz	1b
	ret
10:	movl	$1, %r9d                           /* only across, or only down: two points, the second r9 further */
	jmp	21f
20:	movl	%edx, %eax
	movq	%r8, %r9
	testl	%edx, %edx
	jz	30f
21:	movd	%eax, %xmm5
	negl	%eax
	addl	$8, %eax
	movd	%eax, %xmm4
	pshuflw	$0, %xmm4, %xmm4
	punpcklqdq %xmm4, %xmm4
	pshuflw	$0, %xmm5, %xmm5
	punpcklqdq %xmm5, %xmm5
	movdqa	fm_4(%rip), %xmm9
	movl	24(%rsp), %eax
	movl	32(%rsp), %r10d
22:	movq	(%rcx), %xmm0
	movq	(%rcx,%r9), %xmm1
	punpcklbw %xmm8, %xmm0
	punpcklbw %xmm8, %xmm1
	pmullw	%xmm4, %xmm0
	pmullw	%xmm5, %xmm1
	paddw	%xmm1, %xmm0
	paddw	%xmm9, %xmm0
	psrlw	$3, %xmm0
	packuswb %xmm0, %xmm0
	addq	%r8, %rcx
	cmpl	$4, %eax
	je	23f
	jb	24f
	movq	%xmm0, (%rdi)
	jmp	25f
23:	movd	%xmm0, (%rdi)
	jmp	25f
24:	movd	%xmm0, %edx
	movw	%dx, (%rdi)
25:	addq	%rsi, %rdi
	decl	%r10d
	jnz	22b
	ret
30:	movl	24(%rsp), %edx                     /* a copy */
	movl	32(%rsp), %r10d
	cmpl	$4, %edx
	je	32f
	jb	33f
31:	movq	(%rcx), %rax
	movq	%rax, (%rdi)
	addq	%r8, %rcx
	addq	%rsi, %rdi
	decl	%r10d
	jnz	31b
	ret
32:	movl	(%rcx), %eax
	movl	%eax, (%rdi)
	addq	%r8, %rcx
	addq	%rsi, %rdi
	decl	%r10d
	jnz	32b
	ret
33:	movzwl	(%rcx), %eax
	movw	%ax, (%rdi)
	addq	%r8, %rcx
	addq	%rsi, %rdi
	decl	%r10d
	jnz	33b
	ret

/* Edge(VAR d; s; base, st, W, H, x, y, w, h): d (32 a line) := the w x h block at (x, y) of a picture W x H that begins at s[base]; past its edge = the nearest points */
"Mesh8.Edge":                         /* rdi d, len, rdx s, len, r8d base, r9d st; 8 W, 16 H, 24 x, 32 y, 40 w, 48 h */
	pushq	%rbx
	pushq	%rbp
	pushq	%r12
	pushq	%r13
	pushq	%r14
	movslq	%r8d, %r8
	addq	%r8, %rdx                          /* the picture */
	movslq	%r9d, %r9
	movslq	48(%rsp), %rbx                     /* W */
	decq	%rbx
	movslq	56(%rsp), %rbp                     /* H */
	decq	%rbp
	movslq	64(%rsp), %r12                     /* x */
	movslq	72(%rsp), %r13                     /* y */
	movl	80(%rsp), %r14d                    /* w */
	movl	88(%rsp), %r11d                    /* h */
1:	movq	%r13, %rax                         /* the line */
	testq	%rax, %rax
	jns	2f
	xorl	%eax, %eax
2:	cmpq	%rbp, %rax
	cmovgq	%rbp, %rax
	imulq	%r9, %rax
	addq	%rdx, %rax
	testq	%r12, %r12
	js	4f
	leaq	-1(%r12,%r14), %rcx
	cmpq	%rbx, %rcx
	jg	4f
	leaq	23(%r12), %rcx                     /* may 24 points be read? */
	cmpq	%rbx, %rcx
	jg	4f
	movdqu	(%rax,%r12), %xmm0                 /* only above or below */
	movq	16(%rax,%r12), %xmm1
	movdqu	%xmm0, (%rdi)
	movq	%xmm1, 16(%rdi)
	jmp	8f
4:	xorl	%esi, %esi
	movq	%r12, %rcx
5:	movq	%rcx, %r8
	testq	%r8, %r8
	jns	6f
	xorl	%r8d, %r8d
6:	cmpq	%rbx, %r8
	cmovgq	%rbx, %r8
	movzbl	(%rax,%r8), %r10d
	movb	%r10b, (%rdi,%rsi)
	incq	%rcx
	incl	%esi
	cmpl	%r14d, %esi
	jl	5b
8:	addq	$32, %rdi
	incq	%r13
	decl	%r11d
	jnz	1b
	popq	%r14
	popq	%r13
	popq	%r12
	popq	%rbp
	popq	%rbx
	ret

/* One(VAR y; at, st, w, h, w0, o, lg): the block, with a weight: (y w0 + half) / 2^lg + o. w = 2, 4, 8, 16 */
"Mesh8.One":                          /* rdi y, len, edx at, ecx st, r8d w, r9d h; 8 w0, 16 o, 24 lg */
	movslq	%edx, %rdx
	addq	%rdx, %rdi
	movslq	%ecx, %rsi
	movd	8(%rsp), %xmm4
	pshuflw	$0, %xmm4, %xmm4
	punpcklqdq %xmm4, %xmm4
	movd	16(%rsp), %xmm5
	pshuflw	$0, %xmm5, %xmm5
	punpcklqdq %xmm5, %xmm5
	movl	24(%rsp), %ecx
	movd	%ecx, %xmm6
	movl	$1, %eax
	shll	%cl, %eax
	shrl	$1, %eax
	movd	%eax, %xmm7
	pshuflw	$0, %xmm7, %xmm7
	punpcklqdq %xmm7, %xmm7
	pxor	%xmm8, %xmm8
	cmpl	$16, %r8d
	jne	2f
1:	movdqu	(%rdi), %xmm0
	movdqa	%xmm0, %xmm1
	punpcklbw %xmm8, %xmm0
	punpckhbw %xmm8, %xmm1
	pmullw	%xmm4, %xmm0
	pmullw	%xmm4, %xmm1
	paddsw	%xmm7, %xmm0
	paddsw	%xmm7, %xmm1
	psraw	%xmm6, %xmm0
	psraw	%xmm6, %xmm1
	paddw	%xmm5, %xmm0
	paddw	%xmm5, %xmm1
	packuswb %xmm1, %xmm0
	movdqu	%xmm0, (%rdi)
	addq	%rsi, %rdi
	decl	%r9d
	jnz	1b
	ret
2:	movq	(%rdi), %xmm0
	punpcklbw %xmm8, %xmm0
	pmullw	%xmm4, %xmm0
	paddsw	%xmm7, %xmm0
	psraw	%xmm6, %xmm0
	paddw	%xmm5, %xmm0
	packuswb %xmm0, %xmm0
	cmpl	$4, %r8d
	je	3f
	jb	4f
	movq	%xmm0, (%rdi)
	jmp	5f
3:	movd	%xmm0, (%rdi)
	jmp	5f
4:	movd	%xmm0, %eax
	movw	%ax, (%rdi)
5:	addq	%rsi, %rdi
	decl	%r9d
	jnz	2b
	ret

/* Two(VAR y; at, st; t; ta, w, h, w0, w1, o, lg): (y w0 + t w1 + 2^lg) / 2^(lg + 1) + o; t has 16 a line */
"Mesh8.Two":                          /* rdi y, len, edx at, ecx st, r8 t, len; 8 ta, 16 w, 24 h, 32 w0, 40 w1, 48 o, 56 lg */
	movslq	%edx, %rdx
	addq	%rdx, %rdi
	movslq	%ecx, %rsi
	movslq	8(%rsp), %rax
	addq	%rax, %r8
	movl	16(%rsp), %r9d
	movl	24(%rsp), %r10d
	movd	32(%rsp), %xmm4
	pshuflw	$0, %xmm4, %xmm4
	punpcklqdq %xmm4, %xmm4
	movd	40(%rsp), %xmm3
	pshuflw	$0, %xmm3, %xmm3
	punpcklqdq %xmm3, %xmm3
	movd	48(%rsp), %xmm5
	pshuflw	$0, %xmm5, %xmm5
	punpcklqdq %xmm5, %xmm5
	movl	56(%rsp), %ecx
	movl	$1, %eax
	shll	%cl, %eax
	incl	%ecx
	movd	%ecx, %xmm6
	movd	%eax, %xmm7
	pshuflw	$0, %xmm7, %xmm7
	punpcklqdq %xmm7, %xmm7
	pxor	%xmm8, %xmm8
	cmpl	$16, %r9d
	jne	2f
1:	movdqu	(%rdi), %xmm0
	movdqu	(%r8), %xmm2
	movdqa	%xmm0, %xmm1
	movdqa	%xmm2, %xmm9
	punpcklbw %xmm8, %xmm0
	punpckhbw %xmm8, %xmm1
	punpcklbw %xmm8, %xmm2
	punpckhbw %xmm8, %xmm9
	pmullw	%xmm4, %xmm0
	pmullw	%xmm4, %xmm1
	pmullw	%xmm3, %xmm2
	pmullw	%xmm3, %xmm9
	paddw	%xmm2, %xmm0
	paddw	%xmm9, %xmm1
	paddsw	%xmm7, %xmm0
	paddsw	%xmm7, %xmm1
	psraw	%xmm6, %xmm0
	psraw	%xmm6, %xmm1
	paddw	%xmm5, %xmm0
	paddw	%xmm5, %xmm1
	packuswb %xmm1, %xmm0
	movdqu	%xmm0, (%rdi)
	addq	%rsi, %rdi
	addq	$16, %r8
	decl	%r10d
	jnz	1b
	ret
2:	movq	(%rdi), %xmm0
	movq	(%r8), %xmm2
	punpcklbw %xmm8, %xmm0
	punpcklbw %xmm8, %xmm2
	pmullw	%xmm4, %xmm0
	pmullw	%xmm3, %xmm2
	paddw	%xmm2, %xmm0
	paddsw	%xmm7, %xmm0
	psraw	%xmm6, %xmm0
	paddw	%xmm5, %xmm0
	packuswb %xmm0, %xmm0
	cmpl	$4, %r9d
	je	3f
	jb	4f
	movq	%xmm0, (%rdi)
	jmp	5f
3:	movd	%xmm0, (%rdi)
	jmp	5f
4:	movd	%xmm0, %eax
	movw	%ax, (%rdi)
5:	addq	%rsi, %rdi
	addq	$16, %r8
	decl	%r10d
	jnz	2b
	ret

/* ---------- the inverse transforms: the coefficients are words, turned (column after column) ---------- */
	.globl	"Mesh8.Add4", "Mesh8.Add8", "Mesh8.AddDC", "Mesh8.Guess", "Mesh8.Guess16", "Mesh8.GuessC", "Mesh8.Lut"
"Mesh8.Add4":                         /* (VAR y rdi; len; at edx, st ecx; q r8; len; qa 8): y + the transform of q[qa .. qa + 7] */
	movslq	%edx, %rdx
	addq	%rdx, %rdi
	movslq	%ecx, %rcx
	movslq	8(%rsp), %rax
	movq	(%r8,%rax,4), %xmm0
	movq	8(%r8,%rax,4), %xmm1
	movq	16(%r8,%rax,4), %xmm2
	movq	24(%r8,%rax,4), %xmm3
	.macro	FOUR                               /* x0 .. x3 -> x0, x5, x6, x4 */
	movdqa	%xmm0, %xmm4
	paddw	%xmm2, %xmm0                       /* a */
	psubw	%xmm2, %xmm4                       /* b */
	movdqa	%xmm1, %xmm5
	psraw	$1, %xmm5
	psubw	%xmm3, %xmm5                       /* d */
	psraw	$1, %xmm3
	paddw	%xmm3, %xmm1                       /* e */
	movdqa	%xmm4, %xmm6
	psubw	%xmm5, %xmm6                       /* b - d */
	paddw	%xmm4, %xmm5                       /* b + d */
	movdqa	%xmm0, %xmm4
	paddw	%xmm1, %xmm0                       /* a + e */
	psubw	%xmm1, %xmm4                       /* a - e */
	.endm
	FOUR
	punpcklwd %xmm5, %xmm0                     /* turned */
	punpcklwd %xmm4, %xmm6
	movdqa	%xmm0, %xmm2
	punpckldq %xmm6, %xmm0
	punpckhdq %xmm6, %xmm2
	pshufd	$0xEE, %xmm0, %xmm1
	pshufd	$0xEE, %xmm2, %xmm3
	paddw	fm_32(%rip), %xmm0
	FOUR
	punpcklqdq %xmm5, %xmm0
	punpcklqdq %xmm4, %xmm6
	psraw	$6, %xmm0
	psraw	$6, %xmm6
	leaq	(%rdi,%rcx,2), %rsi
	pxor	%xmm7, %xmm7
	movd	(%rdi), %xmm1
	movd	(%rdi,%rcx), %xmm2
	movd	(%rsi), %xmm3
	movd	(%rsi,%rcx), %xmm4
	punpckldq %xmm2, %xmm1
	punpckldq %xmm4, %xmm3
	punpcklbw %xmm7, %xmm1
	punpcklbw %xmm7, %xmm3
	paddw	%xmm1, %xmm0
	paddw	%xmm3, %xmm6
	packuswb %xmm6, %xmm0
	movd	%xmm0, (%rdi)
	pshufd	$0x55, %xmm0, %xmm1
	movd	%xmm1, (%rdi,%rcx)
	pshufd	$0xAA, %xmm0, %xmm2
	movd	%xmm2, (%rsi)
	pshufd	$0xFF, %xmm0, %xmm3
	movd	%xmm3, (%rsi,%rcx)
	ret

/* x0 .. x7 -> the same places; changes x8 .. x15 */
	.macro	EIGHT
	movdqa	%xmm0, %xmm8
	paddw	%xmm4, %xmm0                       /* a0 */
	psubw	%xmm4, %xmm8                       /* a4 */
	movdqa	%xmm2, %xmm9
	psraw	$1, %xmm9
	psubw	%xmm6, %xmm9                       /* a2 */
	psraw	$1, %xmm6
	paddw	%xmm2, %xmm6                       /* a6 */
	movdqa	%xmm0, %xmm10
	paddw	%xmm6, %xmm10                      /* b0 */
	psubw	%xmm6, %xmm0                       /* b6 */
	movdqa	%xmm8, %xmm11
	paddw	%xmm9, %xmm11                      /* b2 */
	psubw	%xmm9, %xmm8                       /* b4 */
	movdqa	%xmm5, %xmm12                      /* a1 = s5 - s3 - s7 - s7 / 2 */
	psubw	%xmm3, %xmm12
	psubw	%xmm7, %xmm12
	movdqa	%xmm7, %xmm9
	psraw	$1, %xmm9
	psubw	%xmm9, %xmm12
	movdqa	%xmm1, %xmm13                      /* a3 = s1 + s7 - s3 - s3 / 2 */
	paddw	%xmm7, %xmm13
	psubw	%xmm3, %xmm13
	movdqa	%xmm3, %xmm9
	psraw	$1, %xmm9
	psubw	%xmm9, %xmm13
	psubw	%xmm1, %xmm7                       /* a5 = s7 - s1 + s5 + s5 / 2 */
	paddw	%xmm5, %xmm7
	movdqa	%xmm5, %xmm9
	psraw	$1, %xmm9
	paddw	%xmm9, %xmm7
	paddw	%xmm5, %xmm3                       /* a7 = s3 + s5 + s1 + s1 / 2 */
	paddw	%xmm1, %xmm3
	psraw	$1, %xmm1
	paddw	%xmm1, %xmm3
	movdqa	%xmm3, %xmm1                       /* b1 = a1 + a7 / 4 */
	psraw	$2, %xmm1
	paddw	%xmm12, %xmm1
	psraw	$2, %xmm12                         /* b7 = a7 - a1 / 4 */
	psubw	%xmm12, %xmm3
	movdqa	%xmm7, %xmm5                       /* b3 = a3 + a5 / 4 */
	psraw	$2, %xmm5
	paddw	%xmm13, %xmm5
	psraw	$2, %xmm13                         /* b5 = a3 / 4 - a5 */
	psubw	%xmm7, %xmm13
	movdqa	%xmm10, %xmm7                      /* 7 = b0 - b7 */
	psubw	%xmm3, %xmm7
	movdqa	%xmm0, %xmm4                       /* 4 = b6 - b1 */
	psubw	%xmm1, %xmm4
	movdqa	%xmm0, %xmm9                       /* 3 = b6 + b1 */
	paddw	%xmm1, %xmm9
	movdqa	%xmm10, %xmm0                      /* 0 = b0 + b7 */
	paddw	%xmm3, %xmm0
	movdqa	%xmm9, %xmm3
	movdqa	%xmm11, %xmm6                      /* 6 = b2 - b5 */
	psubw	%xmm13, %xmm6
	movdqa	%xmm11, %xmm1                      /* 1 = b2 + b5 */
	paddw	%xmm13, %xmm1
	movdqa	%xmm8, %xmm2                       /* 2 = b4 + b3 */
	paddw	%xmm5, %xmm2
	psubw	%xmm5, %xmm8                       /* 5 = b4 - b3 */
	movdqa	%xmm8, %xmm5
	.endm

"Mesh8.Add8":                         /* the same for an 8x8: q[qa .. qa + 31] */
	movslq	%edx, %rdx
	addq	%rdx, %rdi
	movslq	%ecx, %rcx
	movslq	8(%rsp), %rax
	leaq	(%r8,%rax,4), %rsi
	movdqu	(%rsi), %xmm0
	movdqu	16(%rsi), %xmm1
	movdqu	32(%rsi), %xmm2
	movdqu	48(%rsi), %xmm3
	movdqu	64(%rsi), %xmm4
	movdqu	80(%rsi), %xmm5
	movdqu	96(%rsi), %xmm6
	movdqu	112(%rsi), %xmm7
	EIGHT
	movdqa	%xmm0, %xmm8                       /* turned */
	punpcklwd %xmm1, %xmm0
	punpckhwd %xmm1, %xmm8
	movdqa	%xmm2, %xmm9
	punpcklwd %xmm3, %xmm2
	punpckhwd %xmm3, %xmm9
	movdqa	%xmm4, %xmm10
	punpcklwd %xmm5, %xmm4
	punpckhwd %xmm5, %xmm10
	movdqa	%xmm6, %xmm11
	punpcklwd %xmm7, %xmm6
	punpckhwd %xmm7, %xmm11
	movdqa	%xmm0, %xmm12
	punpckldq %xmm2, %xmm0
	punpckhdq %xmm2, %xmm12
	movdqa	%xmm4, %xmm13
	punpckldq %xmm6, %xmm4
	punpckhdq %xmm6, %xmm13
	movdqa	%xmm8, %xmm14
	punpckldq %xmm9, %xmm8
	punpckhdq %xmm9, %xmm14
	movdqa	%xmm10, %xmm15
	punpckldq %xmm11, %xmm10
	punpckhdq %xmm11, %xmm15
	movdqa	%xmm0, %xmm1
	punpcklqdq %xmm4, %xmm0
	punpckhqdq %xmm4, %xmm1
	movdqa	%xmm12, %xmm2
	punpcklqdq %xmm13, %xmm2
	movdqa	%xmm12, %xmm3
	punpckhqdq %xmm13, %xmm3
	movdqa	%xmm8, %xmm4
	punpcklqdq %xmm10, %xmm4
	movdqa	%xmm8, %xmm5
	punpckhqdq %xmm10, %xmm5
	movdqa	%xmm14, %xmm6
	punpcklqdq %xmm15, %xmm6
	movdqa	%xmm14, %xmm7
	punpckhqdq %xmm15, %xmm7
	paddw	fm_32(%rip), %xmm0
	EIGHT
	pxor	%xmm8, %xmm8
	.macro	TWOROWS	a, b
	psraw	$6, \a
	psraw	$6, \b
	movq	(%rdi), %xmm9
	movq	(%rdi,%rcx), %xmm10
	punpcklbw %xmm8, %xmm9
	punpcklbw %xmm8, %xmm10
	paddw	%xmm9, \a
	paddw	%xmm10, \b
	packuswb \b, \a
	movq	\a, (%rdi)
	psrldq	$8, \a
	movq	\a, (%rdi,%rcx)
	leaq	(%rdi,%rcx,2), %rdi
	.endm
	TWOROWS	%xmm0, %xmm1
	TWOROWS	%xmm2, %xmm3
	TWOROWS	%xmm4, %xmm5
	TWOROWS	%xmm6, %xmm7
	ret

"Mesh8.AddDC":                        /* (VAR y rdi; len; at edx, st ecx, n r8d, dc r9d): only the first coefficient; n = 4 or 8 */
	movslq	%edx, %rdx
	addq	%rdx, %rdi
	movslq	%ecx, %rcx
	addl	$32, %r9d
	sarl	$6, %r9d
	movd	%r9d, %xmm1
	pshuflw	$0, %xmm1, %xmm1
	punpcklqdq %xmm1, %xmm1
	pxor	%xmm2, %xmm2
	psubw	%xmm1, %xmm2
	packuswb %xmm1, %xmm1                      /* what is added, what is taken away (one of them is 0) */
	packuswb %xmm2, %xmm2
	leaq	(%rdi,%rcx,2), %rsi
	cmpl	$4, %r8d
	jne	1f
	movd	(%rdi), %xmm3
	movd	(%rdi,%rcx), %xmm4
	movd	(%rsi), %xmm5
	movd	(%rsi,%rcx), %xmm6
	punpckldq %xmm4, %xmm3
	punpckldq %xmm6, %xmm5
	punpcklqdq %xmm5, %xmm3
	paddusb	%xmm1, %xmm3
	psubusb	%xmm2, %xmm3
	movd	%xmm3, (%rdi)
	pshufd	$0x55, %xmm3, %xmm4
	movd	%xmm4, (%rdi,%rcx)
	pshufd	$0xAA, %xmm3, %xmm5
	movd	%xmm5, (%rsi)
	pshufd	$0xFF, %xmm3, %xmm6
	movd	%xmm6, (%rsi,%rcx)
	ret
1:	movl	$4, %eax
2:	movq	(%rdi), %xmm3
	movq	(%rdi,%rcx), %xmm4
	paddusb	%xmm1, %xmm3
	paddusb	%xmm1, %xmm4
	psubusb	%xmm2, %xmm3
	psubusb	%xmm2, %xmm4
	movq	%xmm3, (%rdi)
	movq	%xmm4, (%rdi,%rcx)
	leaq	(%rdi,%rcx,2), %rdi
	decl	%eax
	jnz	2b
	ret

/* ---------- guessing from the neighbours ---------- */
	.data
	.balign	16
fm_lut:	.skip	768                                /* the directions 3 .. 8 of a 4x4 (64 each), then of an 8x8: which mean each point takes */
	.text
"Mesh8.Lut":                          /* (i, v) */
	leaq	fm_lut(%rip), %rax
	movslq	%edi, %rdi
	movb	%sil, (%rax,%rdi)
	ret

/* Guess(VAR y; at, st, n, mode, how): a block of n x n (4, 8). how: 1 there is something at the left, 2 above, 4 above and further right, 8 the corner.
   e[1 .. n] = the left side from below, e[n + 1] = the corner, then the top (2 n); for an 8x8 they are softened first */
"Mesh8.Guess":                        /* rdi y, len, edx at, ecx st, r8d n, r9d mode; 8 how */
	movl	8(%rsp), %eax                      /* how */
	pushq	%rbx
	pushq	%rbp
	subq	$200, %rsp                         /* 0 .. 47 e; 48 .. 79 the means of 2; 80 .. 111 the means of 3; 112 .. e as it came */
	movslq	%edx, %rdx
	addq	%rdx, %rdi
	movslq	%ecx, %rcx
	movslq	%r8d, %r8
	movq	%rdi, %rsi
	subq	%rcx, %rsi                         /* the line above */
	movl	%eax, %ebx
	testl	$1, %ebx
	jz	2f
	leaq	-1(%rdi), %r10
	leaq	(%rsp,%r8), %r11
	movl	%r8d, %edx
1:	movzbl	(%r10), %eax
	movb	%al, (%r11)
	addq	%rcx, %r10
	decq	%r11
	decl	%edx
	jnz	1b
	jmp	3f
2:	movabsq	$0x8080808080808080, %rax
	movq	%rax, (%rsp)
	movq	%rax, 8(%rsp)
3:	movb	$0x80, %al
	testl	$8, %ebx
	jz	4f
	movb	-1(%rsi), %al
4:	movb	%al, 1(%rsp,%r8)
	cmpl	$8, %r8d
	je	50f
	/* 4x4 */
	testl	$2, %ebx
	jz	6f
	movl	(%rsi), %eax
	movl	%eax, 6(%rsp)
	testl	$4, %ebx
	jz	5f
	movl	4(%rsi), %eax
	movl	%eax, 10(%rsp)
	jmp	7f
5:	shrl	$24, %eax
	imull	$0x01010101, %eax, %eax
	movl	%eax, 10(%rsp)
	jmp	7f
6:	movl	$0x80808080, 6(%rsp)
	movl	$0x80808080, 10(%rsp)
7:	leaq	(%rdi,%rcx,2), %rdx
	cmpl	$1, %r9d
	ja	9f
	je	8f
	movl	6(%rsp), %eax                      /* down */
	movl	%eax, (%rdi)
	movl	%eax, (%rdi,%rcx)
	movl	%eax, (%rdx)
	movl	%eax, (%rdx,%rcx)
	jmp	99f
8:	movzbl	4(%rsp), %eax                      /* across */
	imull	$0x01010101, %eax, %eax
	movl	%eax, (%rdi)
	movzbl	3(%rsp), %eax
	imull	$0x01010101, %eax, %eax
	movl	%eax, (%rdi,%rcx)
	movzbl	2(%rsp), %eax
	imull	$0x01010101, %eax, %eax
	movl	%eax, (%rdx)
	movzbl	1(%rsp), %eax
	imull	$0x01010101, %eax, %eax
	movl	%eax, (%rdx,%rcx)
	jmp	99f
9:	cmpl	$2, %r9d
	jne	20f
	pxor	%xmm2, %xmm2                       /* the mean */
	movd	1(%rsp), %xmm0
	psadbw	%xmm2, %xmm0
	movd	%xmm0, %eax
	movd	6(%rsp), %xmm1
	psadbw	%xmm2, %xmm1
	movd	%xmm1, %r10d
	movl	%ebx, %r11d
	andl	$3, %r11d
	cmpl	$3, %r11d
	jne	10f
	leal	4(%rax,%r10), %eax
	shrl	$3, %eax
	jmp	13f
10:	testl	%r11d, %r11d
	jnz	11f
	movl	$128, %eax
	jmp	13f
11:	testl	$1, %r11d
	jnz	12f
	movl	%r10d, %eax
12:	addl	$2, %eax
	shrl	$2, %eax
13:	imull	$0x01010101, %eax, %eax
	movl	%eax, (%rdi)
	movl	%eax, (%rdi,%rcx)
	movl	%eax, (%rdx)
	movl	%eax, (%rdx,%rcx)
	jmp	99f
20:	movb	1(%rsp), %al                       /* a direction: the means of 2 and of 3 neighbours, then a table */
	movb	%al, (%rsp)
	movb	13(%rsp), %al
	movb	%al, 14(%rsp)
	movdqu	(%rsp), %xmm0
	movdqu	1(%rsp), %xmm1
	movdqu	2(%rsp), %xmm2
	movdqa	%xmm0, %xmm3
	pavgb	%xmm1, %xmm0
	movdqa	%xmm3, %xmm4
	pxor	%xmm2, %xmm4
	pand	fm_1b(%rip), %xmm4
	pavgb	%xmm2, %xmm3
	psubb	%xmm4, %xmm3
	pavgb	%xmm1, %xmm3
	movdqu	%xmm0, 48(%rsp)
	movdqu	%xmm3, 80(%rsp)
	leaq	fm_lut(%rip), %rsi
	subl	$3, %r9d
	shll	$6, %r9d
	addq	%r9, %rsi
	movl	$4, %edx
21:	.irp	k, 0, 1, 2, 3
	movzbl	\k(%rsi), %eax
	movzbl	48(%rsp,%rax), %eax
	movb	%al, \k(%rdi)
	.endr
	addq	$8, %rsi
	addq	%rcx, %rdi
	decl	%edx
	jnz	21b
	jmp	99f
	/* 8x8 */
50:	testl	$2, %ebx
	jz	52f
	movq	(%rsi), %rax
	movq	%rax, 10(%rsp)
	testl	$4, %ebx
	jz	51f
	movq	8(%rsi), %rax
	movq	%rax, 18(%rsp)
	jmp	53f
51:	shrq	$56, %rax
	movabsq	$0x0101010101010101, %r10
	imulq	%r10, %rax
	movq	%rax, 18(%rsp)
	jmp	53f
52:	movabsq	$0x8080808080808080, %rax
	movq	%rax, 10(%rsp)
	movq	%rax, 18(%rsp)
53:	movb	1(%rsp), %al                       /* softened: each becomes (before + 2 itself + after + 2) / 4 */
	movb	%al, (%rsp)
	movb	25(%rsp), %al
	movb	%al, 26(%rsp)
	movdqu	(%rsp), %xmm0
	movdqu	1(%rsp), %xmm1
	movdqu	2(%rsp), %xmm2
	movdqu	16(%rsp), %xmm3
	movdqu	17(%rsp), %xmm4
	movdqu	18(%rsp), %xmm5
	movdqu	%xmm0, 112(%rsp)
	movdqu	%xmm3, 128(%rsp)
	movdqa	%xmm0, %xmm6
	pxor	%xmm2, %xmm6
	pand	fm_1b(%rip), %xmm6
	pavgb	%xmm2, %xmm0
	psubb	%xmm6, %xmm0
	pavgb	%xmm1, %xmm0
	movdqa	%xmm3, %xmm6
	pxor	%xmm5, %xmm6
	pand	fm_1b(%rip), %xmm6
	pavgb	%xmm5, %xmm3
	psubb	%xmm6, %xmm3
	pavgb	%xmm4, %xmm3
	movl	%ebx, %eax
	andl	$11, %eax
	movdqu	%xmm0, 1(%rsp)
	movdqu	%xmm3, 17(%rsp)
	cmpl	$11, %eax
	je	60f
	/* something is missing: 8 (the end of the left side), 9 (the corner), 10 (the beginning of the top) once more */
	movzbl	120(%rsp), %eax                    /* what came: e8, e9, e10 */
	movzbl	121(%rsp), %r10d
	movzbl	122(%rsp), %r11d
	testl	$8, %ebx
	jnz	55f
	movb	$0x80, 9(%rsp)
	movzbl	123(%rsp), %edx                    /* no corner: e10 := (3 e10 + e11 + 2) / 4, e8 := (3 e8 + e7 + 2) / 4 */
	leal	(%r11,%r11,2), %esi
	leal	2(%rsi,%rdx), %edx
	shrl	$2, %edx
	movb	%dl, 10(%rsp)
	movzbl	119(%rsp), %edx
	leal	(%rax,%rax,2), %esi
	leal	2(%rsi,%rdx), %edx
	shrl	$2, %edx
	movb	%dl, 8(%rsp)
	jmp	57f
55:	testl	$1, %ebx                           /* the corner alone, or with one side: that side counts once, the corner three times */
	jnz	56f
	testl	$2, %ebx
	jz	56f
	leal	(%r10,%r10,2), %edx
	leal	2(%rdx,%r11), %edx
	shrl	$2, %edx
	movb	%dl, 9(%rsp)
	jmp	57f
56:	testl	$1, %ebx
	jz	561f
	leal	(%r10,%r10,2), %edx
	leal	2(%rdx,%rax), %edx
	shrl	$2, %edx
	movb	%dl, 9(%rsp)
	jmp	57f
561:	movb	%r10b, 9(%rsp)
57:	testl	$1, %ebx                           /* what is not there stays 128 */
	jnz	58f
	movabsq	$0x8080808080808080, %rax
	movq	%rax, 1(%rsp)
58:	testl	$2, %ebx
	jnz	60f
	movabsq	$0x8080808080808080, %rax
	movq	%rax, 10(%rsp)
	movq	%rax, 18(%rsp)
60:	leaq	(%rcx,%rcx,2), %r11
	leaq	(%rdi,%rcx,4), %rdx
	cmpl	$1, %r9d
	ja	62f
	je	61f
	movq	10(%rsp), %rax                     /* down */
	jmp	67f
61:	movabsq	$0x0101010101010101, %r10          /* across */
	leaq	8(%rsp), %rsi
	movl	$8, %edx
611:	movzbl	(%rsi), %eax
	imulq	%r10, %rax
	movq	%rax, (%rdi)
	addq	%rcx, %rdi
	decq	%rsi
	decl	%edx
	jnz	611b
	jmp	99f
62:	cmpl	$2, %r9d
	jne	70f
	pxor	%xmm2, %xmm2                       /* the mean */
	movq	1(%rsp), %xmm0
	psadbw	%xmm2, %xmm0
	movd	%xmm0, %eax
	movq	10(%rsp), %xmm1
	psadbw	%xmm2, %xmm1
	movd	%xmm1, %r10d
	andl	$3, %ebx
	cmpl	$3, %ebx
	jne	63f
	leal	8(%rax,%r10), %eax
	shrl	$4, %eax
	jmp	66f
63:	testl	%ebx, %ebx
	jnz	64f
	movl	$128, %eax
	jmp	66f
64:	testl	$1, %ebx
	jnz	65f
	movl	%r10d, %eax
65:	addl	$4, %eax
	shrl	$3, %eax
66:	movabsq	$0x0101010101010101, %r10
	imulq	%r10, %rax
67:	movq	%rax, (%rdi)
	movq	%rax, (%rdi,%rcx)
	movq	%rax, (%rdi,%rcx,2)
	movq	%rax, (%rdi,%r11)
	movq	%rax, (%rdx)
	movq	%rax, (%rdx,%rcx)
	movq	%rax, (%rdx,%rcx,2)
	movq	%rax, (%rdx,%r11)
	jmp	99f
70:	movb	1(%rsp), %al
	movb	%al, (%rsp)
	movb	25(%rsp), %al
	movb	%al, 26(%rsp)
	movdqu	(%rsp), %xmm0
	movdqu	1(%rsp), %xmm1
	movdqu	2(%rsp), %xmm2
	movdqu	16(%rsp), %xmm3
	movdqu	17(%rsp), %xmm4
	movdqu	18(%rsp), %xmm5
	movdqa	%xmm0, %xmm6
	pavgb	%xmm1, %xmm0
	movdqa	%xmm6, %xmm7
	pxor	%xmm2, %xmm7
	pand	fm_1b(%rip), %xmm7
	pavgb	%xmm2, %xmm6
	psubb	%xmm7, %xmm6
	pavgb	%xmm1, %xmm6
	movdqu	%xmm0, 48(%rsp)
	movdqu	%xmm6, 80(%rsp)
	movdqa	%xmm3, %xmm6
	pavgb	%xmm4, %xmm3
	movdqa	%xmm6, %xmm7
	pxor	%xmm5, %xmm7
	pand	fm_1b(%rip), %xmm7
	pavgb	%xmm5, %xmm6
	psubb	%xmm7, %xmm6
	pavgb	%xmm4, %xmm6
	movdqu	%xmm3, 64(%rsp)
	movdqu	%xmm6, 96(%rsp)
	leaq	fm_lut(%rip), %rsi
	subl	$3, %r9d
	shll	$6, %r9d
	leaq	384(%rsi,%r9), %rsi
	movl	$8, %edx
71:	.irp	k, 0, 1, 2, 3, 4, 5, 6, 7
	movzbl	\k(%rsi), %eax
	movzbl	48(%rsp,%rax), %eax
	movb	%al, \k(%rdi)
	.endr
	addq	$8, %rsi
	addq	%rcx, %rdi
	decl	%edx
	jnz	71b
99:	addq	$200, %rsp
	popq	%rbp
	popq	%rbx
	ret

	.section .rodata
	.balign	16
fm_up:	.word	0, 1, 2, 3, 4, 5, 6, 7
	.text
/* Guess16(VAR y; at, st, mode, how): 16x16: 0 down, 1 across, 2 the mean, 3 a plane; how as above */
"Mesh8.Guess16":                      /* rdi y, len, edx at, ecx st, r8d mode, r9d how */
	movslq	%edx, %rdx
	addq	%rdx, %rdi
	movslq	%ecx, %rcx
	movq	%rdi, %rsi
	subq	%rcx, %rsi
	cmpl	$1, %r8d
	je	10f
	ja	20f
	testl	$2, %r9d
	jz	9f
	movdqu	(%rsi), %xmm0
1:	movl	$8, %eax
2:	movdqu	%xmm0, (%rdi)
	movdqu	%xmm0, (%rdi,%rcx)
	leaq	(%rdi,%rcx,2), %rdi
	decl	%eax
	jnz	2b
9:	ret
10:	testl	$1, %r9d
	jz	9b
	movl	$16, %eax
11:	movzbl	-1(%rdi), %edx
	movd	%edx, %xmm0
	punpcklbw %xmm0, %xmm0
	pshuflw	$0, %xmm0, %xmm0
	punpcklqdq %xmm0, %xmm0
	movdqu	%xmm0, (%rdi)
	addq	%rcx, %rdi
	decl	%eax
	jnz	11b
	ret
20:	cmpl	$2, %r8d
	jne	30f
	xorl	%eax, %eax                         /* the sum, how many sides */
	xorl	%r10d, %r10d
	testl	$2, %r9d
	jz	21f
	movdqu	(%rsi), %xmm0
	pxor	%xmm1, %xmm1
	psadbw	%xmm1, %xmm0
	pshufd	$2, %xmm0, %xmm1
	paddw	%xmm1, %xmm0
	movd	%xmm0, %eax
	incl	%r10d
21:	testl	$1, %r9d
	jz	23f
	incl	%r10d
	leaq	-1(%rdi), %rsi
	movl	$16, %r8d
22:	movzbl	(%rsi), %edx
	addl	%edx, %eax
	addq	%rcx, %rsi
	decl	%r8d
	jnz	22b
23:	testl	%r10d, %r10d
	jnz	24f
	movl	$128, %eax
	jmp	26f
24:	cmpl	$2, %r10d
	je	25f
	addl	$8, %eax
	shrl	$4, %eax
	jmp	26f
25:	addl	$16, %eax
	shrl	$5, %eax
26:	movd	%eax, %xmm0
	punpcklbw %xmm0, %xmm0
	pshuflw	$0, %xmm0, %xmm0
	punpcklqdq %xmm0, %xmm0
	jmp	1b
30:	andl	$3, %r9d
	cmpl	$3, %r9d
	jne	9b
	movl	$8, %r8d
	movl	$5, %r9d
fm_plane:                                  /* r8 = half of the side; r9 = the factor (5 or 34) */
	pushq	%rbx
	pushq	%rbp
	pushq	%r12
	pushq	%r13
	leaq	-1(%rsi,%r8), %r10                 /* the middle of the top; of the left side */
	movq	%r8, %rax
	decq	%rax
	imulq	%rcx, %rax
	leaq	-1(%rdi,%rax), %r11
	movq	%r10, %rbx
	movq	%r11, %rbp
	xorl	%r12d, %r12d                       /* across, down */
	xorl	%r13d, %r13d
	movl	$1, %edx
31:	incq	%r10
	decq	%rbx
	addq	%rcx, %r11
	subq	%rcx, %rbp
	movzbl	(%r10), %eax
	movzbl	(%rbx), %esi
	subl	%esi, %eax
	imull	%edx, %eax
	addl	%eax, %r12d
	movzbl	(%r11), %eax
	movzbl	(%rbp), %esi
	subl	%esi, %eax
	imull	%edx, %eax
	addl	%eax, %r13d
	incl	%edx
	cmpl	%r8d, %edx
	jbe	31b
	movzbl	(%r10), %eax                       /* the two ends */
	movzbl	(%r11), %edx
	addl	%edx, %eax
	shll	$4, %eax
	imull	%r9d, %r12d
	addl	$32, %r12d
	sarl	$6, %r12d
	imull	%r9d, %r13d
	addl	$32, %r13d
	sarl	$6, %r13d
	leal	(%r12,%r13), %edx
	leal	-1(%r8), %esi
	imull	%esi, %edx
	subl	%edx, %eax
	addl	$16, %eax                          /* at the first point */
	movd	%eax, %xmm0
	pshuflw	$0, %xmm0, %xmm0
	punpcklqdq %xmm0, %xmm0
	movd	%r12d, %xmm1
	pshuflw	$0, %xmm1, %xmm1
	punpcklqdq %xmm1, %xmm1
	movdqa	%xmm1, %xmm2
	psllw	$3, %xmm2                          /* eight points further */
	pmullw	fm_up(%rip), %xmm1
	paddw	%xmm1, %xmm0
	paddw	%xmm0, %xmm2
	movd	%r13d, %xmm3
	pshuflw	$0, %xmm3, %xmm3
	punpcklqdq %xmm3, %xmm3
	leal	(%r8,%r8), %eax
	cmpl	$8, %r8d
	jne	33f
32:	movdqa	%xmm0, %xmm4
	movdqa	%xmm2, %xmm5
	psraw	$5, %xmm4
	psraw	$5, %xmm5
	packuswb %xmm5, %xmm4
	movdqu	%xmm4, (%rdi)
	paddw	%xmm3, %xmm0
	paddw	%xmm3, %xmm2
	addq	%rcx, %rdi
	decl	%eax
	jnz	32b
	jmp	34f
33:	movdqa	%xmm0, %xmm4
	psraw	$5, %xmm4
	packuswb %xmm4, %xmm4
	movq	%xmm4, (%rdi)
	paddw	%xmm3, %xmm0
	addq	%rcx, %rdi
	decl	%eax
	jnz	33b
34:	popq	%r13
	popq	%r12
	popq	%rbp
	popq	%rbx
	ret

"Mesh8.GuessC":                       /* the same for a colour, 8x8: 0 the means, 1 across, 2 down, 3 a plane */
	movslq	%edx, %rdx
	addq	%rdx, %rdi
	movslq	%ecx, %rcx
	movq	%rdi, %rsi
	subq	%rcx, %rsi
	cmpl	$1, %r8d
	jb	20f
	je	10f
	cmpl	$2, %r8d
	jne	30f
	testl	$2, %r9d
	jz	9f
	movq	(%rsi), %rax
	movl	$8, %edx
1:	movq	%rax, (%rdi)
	addq	%rcx, %rdi
	decl	%edx
	jnz	1b
9:	ret
10:	testl	$1, %r9d
	jz	9b
	movabsq	$0x0101010101010101, %r10
	movl	$8, %edx
11:	movzbl	-1(%rdi), %eax
	imulq	%r10, %rax
	movq	%rax, (%rdi)
	addq	%rcx, %rdi
	decl	%edx
	jnz	11b
	ret
30:	andl	$3, %r9d
	cmpl	$3, %r9d
	jne	9b
	movl	$4, %r8d
	movl	$34, %r9d
	jmp	fm_plane
20:	pushq	%rbx                               /* four means: x4, x5 the top halves; r10, r11 the left halves (sums) */
	pushq	%rbp
	xorl	%r10d, %r10d
	xorl	%r11d, %r11d
	xorl	%eax, %eax
	xorl	%ebx, %ebx
	testl	$2, %r9d
	jz	21f
	pxor	%xmm2, %xmm2
	movd	(%rsi), %xmm0
	movd	4(%rsi), %xmm1
	psadbw	%xmm2, %xmm0
	psadbw	%xmm2, %xmm1
	movd	%xmm0, %eax                        /* the top: eax, ebx */
	movd	%xmm1, %ebx
21:	testl	$1, %r9d
	jz	24f
	leaq	-1(%rdi), %rsi
	movl	$4, %edx
22:	movzbl	(%rsi), %ebp
	addl	%ebp, %r10d
	addq	%rcx, %rsi
	decl	%edx
	jnz	22b
	movl	$4, %edx
23:	movzbl	(%rsi), %ebp
	addl	%ebp, %r11d
	addq	%rcx, %rsi
	decl	%edx
	jnz	23b
24:	andl	$3, %r9d
	jz	27f
	cmpl	$3, %r9d
	je	26f
	cmpl	$1, %r9d
	je	25f
	leal	2(%rax), %r10d                     /* only the top */
	shrl	$2, %r10d
	leal	2(%rbx), %r11d
	shrl	$2, %r11d
	movl	%r10d, %eax
	movl	%r11d, %ebx
	movl	%r10d, %edx
	movl	%r11d, %ebp
	jmp	28f
25:	leal	2(%r10), %eax                      /* only the left side */
	shrl	$2, %eax
	movl	%eax, %ebx
	leal	2(%r11), %edx
	shrl	$2, %edx
	movl	%edx, %ebp
	jmp	28f
26:	leal	4(%r11,%rbx), %ebp                 /* both: 3 = the right half of the top, the lower half of the left side */
	shrl	$3, %ebp
	leal	2(%r11), %edx                      /* 2 = the lower half of the left side */
	shrl	$2, %edx
	leal	4(%rax,%r10), %eax                 /* 0 = both */
	shrl	$3, %eax
	addl	$2, %ebx                           /* 1 = the right half of the top */
	shrl	$2, %ebx
	jmp	28f
27:	movl	$128, %eax
	movl	%eax, %ebx
	movl	%eax, %edx
	movl	%eax, %ebp
28:	imull	$0x01010101, %eax, %eax
	imull	$0x01010101, %ebx, %ebx
	imull	$0x01010101, %edx, %edx
	imull	$0x01010101, %ebp, %ebp
	shlq	$32, %rbx
	orq	%rbx, %rax
	shlq	$32, %rbp
	orq	%rbp, %rdx
	leaq	(%rcx,%rcx,2), %r11
	movq	%rax, (%rdi)
	movq	%rax, (%rdi,%rcx)
	movq	%rax, (%rdi,%rcx,2)
	movq	%rax, (%rdi,%r11)
	leaq	(%rdi,%rcx,4), %rdi
	movq	%rdx, (%rdi)
	movq	%rdx, (%rdi,%rcx)
	movq	%rdx, (%rdi,%rcx,2)
	movq	%rdx, (%rdi,%r11)
	popq	%rbp
	popq	%rbx
	ret

/* ---------- softening the edges of a row of squares ----------
   Smooth(VAR y; inf, nzm, mv, rf, par). For each square: inf: bit 0 guessed from its neighbours (intra), 1 its transform is 8x8, 2 one motion and no
   coefficients, 3 the left edge is softened, 4 the upper one, 5 .. 10 qp, 11 .. 15 and 16 .. 20 the offsets of the limits + 12, 21 nothing is softened,
   22 .. 26 and 27 .. 31 the qp offsets of the two colours + 12; nzm: which of its 16 blocks have coefficients. mv: the motions, rf: which pictures.
   par: 0 .. 2 where the row begins in y: light, U, V; 3 the line of the light; 4 how many squares; 5 the first one in inf and nzm; 6 its first 4x4 in mv,
   7 from there to the second list; 8 its first 8x8 in rf, 9 to the second list; 10, 11 the lines of mv and of rf; 12: 1 = two lists are in use */
	.data
	.balign	16
sm_b1:	.skip	128 + 32                           /* an upright edge, turned: 8 lines of 16 */
sm_t:	.skip	96
sm_al:	.quad	0, 0
sm_be:	.quad	0, 0
sm_tc:	.quad	0, 0
sm_y:	.quad	0
sm_u:	.quad	0
sm_v:	.quad	0
sm_i:	.quad	0
sm_n:	.quad	0
sm_m:	.quad	0
sm_r:	.quad	0
sm_st:	.quad	0                                  /* the lines, in bytes */
sm_sc:	.quad	0
sm_sm:	.quad	0
sm_sr:	.quad	0
sm_m1:	.quad	0                                  /* to the second list */
sm_r1:	.quad	0
sm_x:	.long	0
sm_w:	.long	0
sm_two:	.long	0
sm_a:	.long	0
sm_b:	.long	0
sm_qp:	.long	0
sm_qn:	.long	0, 0                               /* qp at the left, above */
sm_s:	.long	0, 0, 0, 0, 0, 0, 0, 0             /* the edges: bits 0 .. 3: strength 1, 4 .. 7: 2, 8 .. 11: 3, 12: 4 */
	.section .rodata
	.balign	16
sm_nib:	.long	0, 0xFF, 0xFF00, 0xFFFF, 0xFF0000, 0xFF00FF, 0xFFFF00, 0xFFFFFF, 0xFF000000, 0xFF0000FF, 0xFF00FF00, 0xFF00FFFF, 0xFFFF0000, 0xFFFF00FF, 0xFFFFFF00, 0xFFFFFFFF
sm_3:	.word	3, 3, 3, 3, 3, 3, 3, 3
sm_6:	.word	6, 6, 6, 6, 6, 6, 6, 6
sm_alt:	.byte	0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 4, 4, 5, 6, 7, 8, 9, 10, 12, 13, 15, 17, 20, 22, 25, 28, 32, 36, 40, 45, 50, 56, 63, 71, 80, 90, 101, 113, 127, 144, 162, 182, 203, 226, 255, 255
sm_bet:	.byte	0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10, 11, 11, 12, 12, 13, 13, 14, 14, 15, 15, 16, 16, 17, 17, 18, 18
sm_tct:	.fill	51, 1, 0
	.byte	0, 0, 1,  0, 0, 1,  0, 0, 1,  0, 0, 1,  0, 1, 1,  0, 1, 1
	.byte	1, 1, 1,  1, 1, 1,  1, 1, 1,  1, 1, 1,  1, 1, 2,  1, 1, 2,  1, 1, 2,  1, 1, 2,  1, 2, 3,  1, 2, 3
	.byte	2, 2, 3,  2, 2, 4,  2, 3, 4,  2, 3, 4,  3, 3, 5,  3, 4, 6,  3, 4, 6,  4, 5, 7,  4, 5, 8,  4, 6, 9
	.byte	5, 7, 10,  6, 8, 11,  6, 8, 13,  7, 10, 14,  8, 11, 16,  9, 12, 18,  10, 13, 20,  11, 15, 23,  13, 17, 25
sm_qct:	.byte	0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29
	.byte	29, 30, 31, 32, 32, 33, 34, 34, 35, 35, 36, 36, 37, 37, 37, 38, 38, 38, 39, 39, 39, 39
	.text
	.globl	"Mesh8.Smooth"

/* a byte in each of the 16 places */
	.macro	SPLAT	r, x
	movd	\r, \x
	punpcklbw \x, \x
	pshuflw	$0, \x, \x
	punpcklqdq \x, \x
	.endm
/* v := 0 where |a - b| <= lim (bytes); t is changed */
	.macro	FAR	a, b, lim, v, t
	movdqa	\a, \v
	psubusb	\b, \v
	movdqa	\b, \t
	psubusb	\a, \t
	por	\t, \v
	psubusb	\lim, \v
	.endm
/* like: \v := -1 for each 4x4 whose motions at \v and \w differ by less than a point; t is changed; x15 = 3s, x14 = 6s, x13 = 0 */
	.macro	LIKE	w, v
	psubw	\w, \v
	paddw	%xmm15, \v
	psubusw	%xmm14, \v
	pcmpeqd	%xmm13, \v
	.endm

"Mesh8.Smooth":                       /* rdi y, len, rdx inf, len, r8 nzm, len; 8 mv, 16, 24 rf, 32, 40 par, 48 */
	movq	8(%rsp), %rsi
	movq	24(%rsp), %rcx
	movq	40(%rsp), %rax
	pushq	%rbx
	pushq	%rbp
	pushq	%r12
	pushq	%r13
	pushq	%r14
	pushq	%r15
	movslq	(%rax), %r9
	addq	%rdi, %r9
	movq	%r9, sm_y(%rip)
	movslq	4(%rax), %r9
	addq	%rdi, %r9
	movq	%r9, sm_u(%rip)
	movslq	8(%rax), %r9
	addq	%rdi, %r9
	movq	%r9, sm_v(%rip)
	movslq	12(%rax), %r9
	movq	%r9, sm_st(%rip)
	shrq	$1, %r9
	movq	%r9, sm_sc(%rip)
	movl	16(%rax), %r9d
	movl	%r9d, sm_w(%rip)
	movslq	20(%rax), %r9
	leaq	(%rdx,%r9,4), %r10
	movq	%r10, sm_i(%rip)
	leaq	(%r8,%r9,4), %r10
	movq	%r10, sm_n(%rip)
	movslq	24(%rax), %r9
	leaq	(%rsi,%r9,4), %r10
	movq	%r10, sm_m(%rip)
	movslq	28(%rax), %r9
	shlq	$2, %r9
	movq	%r9, sm_m1(%rip)
	movslq	32(%rax), %r9
	leaq	(%rcx,%r9,4), %r10
	movq	%r10, sm_r(%rip)
	movslq	36(%rax), %r9
	shlq	$2, %r9
	movq	%r9, sm_r1(%rip)
	movslq	40(%rax), %r9
	shlq	$2, %r9
	movq	%r9, sm_sm(%rip)
	movslq	44(%rax), %r9
	shlq	$2, %r9
	movq	%r9, sm_sr(%rip)
	movl	48(%rax), %r9d
	movl	%r9d, sm_two(%rip)
	movl	$0, sm_x(%rip)

sm_mb:                                     /* one square */
	movslq	sm_x(%rip), %rax
	movq	sm_i(%rip), %r12
	leaq	(%r12,%rax,4), %r12
	movl	(%r12), %ebx
	btl	$21, %ebx
	jc	90f
	movl	%ebx, %eax
	shrl	$5, %eax
	andl	$63, %eax
	movl	%eax, sm_qp(%rip)
	movl	%ebx, %eax
	shrl	$11, %eax
	andl	$31, %eax
	subl	$12, %eax
	movl	%eax, sm_a(%rip)
	movl	%ebx, %eax
	shrl	$16, %eax
	andl	$31, %eax
	subl	$12, %eax
	movl	%eax, sm_b(%rip)
	pxor	%xmm0, %xmm0
	movdqu	%xmm0, sm_s(%rip)
	movdqu	%xmm0, 16+sm_s(%rip)
	xorl	%r14d, %r14d                       /* what stands at the left, above (0 = not softened) */
	xorl	%r15d, %r15d
	testl	$8, %ebx
	jz	1f
	movl	-4(%r12), %r14d
	movl	%r14d, %eax
	shrl	$5, %eax
	andl	$63, %eax
	movl	%eax, sm_qn(%rip)
	orl	$0x80000000, %r14d                 /* never 0 */
1:	testl	$16, %ebx
	jz	2f
	movslq	sm_w(%rip), %rax
	negq	%rax
	movl	(%r12,%rax,4), %r15d
	movl	%r15d, %eax
	shrl	$5, %eax
	andl	$63, %eax
	movl	%eax, 4+sm_qn(%rip)
	orl	$0x80000000, %r15d
2:	testl	$1, %ebx
	jz	5f
	movl	$0xF00, %ecx                       /* guessed: 3 inside, 4 round it */
	testl	%r14d, %r14d
	jz	3f
	movl	$0x1000, sm_s(%rip)
3:	testl	%r15d, %r15d
	jz	4f
	movl	$0x1000, 16+sm_s(%rip)
4:	movl	%ecx, 8+sm_s(%rip)
	movl	%ecx, 24+sm_s(%rip)
	testl	$2, %ebx
	jnz	40f
	movl	%ecx, 4+sm_s(%rip)
	movl	%ecx, 12+sm_s(%rip)
	movl	%ecx, 20+sm_s(%rip)
	movl	%ecx, 28+sm_s(%rip)
	jmp	40f
5:	/* the coefficients on both sides of each edge: r10d upright, r11d lying (bit row * 4 + column) */
	movslq	sm_x(%rip), %rax
	movq	sm_n(%rip), %r13
	leaq	(%r13,%rax,4), %r13
	movl	(%r13), %eax
	movl	%eax, %r10d
	addl	%r10d, %r10d
	andl	$0xEEEE, %r10d
	orl	%eax, %r10d
	movl	%eax, %r11d
	shll	$4, %r11d
	orl	%eax, %r11d
	andl	$0xFFFF, %r11d
	testl	%r14d, %r14d
	jz	6f
	movl	-4(%r13), %ecx
	shrl	$3, %ecx
	andl	$0x1111, %ecx
	orl	%ecx, %r10d
6:	testl	%r15d, %r15d
	jz	7f
	movslq	sm_w(%rip), %rcx
	negq	%rcx
	movl	(%r13,%rcx,4), %ecx
	shrl	$12, %ecx
	andl	$15, %ecx
	orl	%ecx, %r11d
7:	/* the motions: r8d upright, r9d lying: where they differ */
	movslq	sm_x(%rip), %rax
	movq	%rax, %rdi
	shlq	$4, %rdi
	addq	sm_m(%rip), %rdi                   /* its motions */
	leaq	(,%rax,8), %rsi
	addq	sm_r(%rip), %rsi                   /* its pictures */
	xorl	%r8d, %r8d
	xorl	%r9d, %r9d
	movdqa	sm_3(%rip), %xmm15
	movdqa	sm_6(%rip), %xmm14
	pxor	%xmm13, %xmm13
	movq	sm_sm(%rip), %rdx
	cmpl	$0, sm_two(%rip)
	jne	20f
	/* one list */
	xorl	%ecx, %ecx
8:	movdqu	-4(%rsi), %xmm4                    /* left, 0, 1 */
	pshufd	$0xA5, %xmm4, %xmm5
	pshufd	$0x94, %xmm4, %xmm4
	pcmpeqd	%xmm5, %xmm4                       /* the same picture? */
	.rept	2
	movdqu	-4(%rdi), %xmm0
	movdqu	(%rdi), %xmm1
	LIKE	%xmm1, %xmm0
	pand	%xmm4, %xmm0
	movmskps %xmm0, %eax
	xorl	$15, %eax
	shll	%cl, %eax
	orl	%eax, %r8d
	addl	$4, %ecx
	addq	%rdx, %rdi
	.endr
	addq	sm_sr(%rip), %rsi
	cmpl	$16, %ecx
	jb	8b
	subq	%rdx, %rdi                         /* the last line; back up */
	subq	sm_sr(%rip), %rsi
	xorl	%ecx, %ecx
	leaq	(%rdx,%rdx,2), %rax
	subq	%rax, %rdi                         /* the first line */
	subq	sm_sr(%rip), %rsi
	movq	%rdx, %rbp
	negq	%rbp
	movq	sm_sr(%rip), %rdx
	negq	%rdx
	testl	%r15d, %r15d
	jz	9f
	movq	(%rsi,%rdx), %xmm4
	movq	(%rsi), %xmm5
	pcmpeqd	%xmm5, %xmm4
	pshufd	$0x50, %xmm4, %xmm4
	movdqu	(%rdi,%rbp), %xmm0
	movdqu	(%rdi), %xmm1
	LIKE	%xmm1, %xmm0
	pand	%xmm4, %xmm0
	movmskps %xmm0, %r9d
	xorl	$15, %r9d
9:	testl	$4, %ebx
	jnz	30f                                /* one motion: nothing inside */
	negq	%rbp
	addq	%rbp, %rdi
	negq	%rbp
	movdqu	(%rdi,%rbp), %xmm0
	movdqu	(%rdi), %xmm1
	LIKE	%xmm1, %xmm0
	movmskps %xmm0, %eax
	xorl	$15, %eax
	shll	$4, %eax
	orl	%eax, %r9d
	subq	%rbp, %rdi
	subq	%rdx, %rsi
	movq	(%rsi,%rdx), %xmm4
	movq	(%rsi), %xmm5
	pcmpeqd	%xmm5, %xmm4
	pshufd	$0x50, %xmm4, %xmm4
	movdqu	(%rdi,%rbp), %xmm0
	movdqu	(%rdi), %xmm1
	LIKE	%xmm1, %xmm0
	pand	%xmm4, %xmm0
	movmskps %xmm0, %eax
	xorl	$15, %eax
	shll	$8, %eax
	orl	%eax, %r9d
	subq	%rbp, %rdi
	movdqu	(%rdi,%rbp), %xmm0
	movdqu	(%rdi), %xmm1
	LIKE	%xmm1, %xmm0
	movmskps %xmm0, %eax
	xorl	$15, %eax
	shll	$12, %eax
	orl	%eax, %r9d
	jmp	31f

/* two lists: xmm0, xmm1 the motions on one side, xmm2, xmm3 on the other (list 0, 1); xmm4, xmm5 and xmm6, xmm7 the pictures. eax := where they differ */
	.macro	APART
	movdqa	%xmm0, %xmm8                       /* straight: 0 with 0, 1 with 1 */
	movdqa	%xmm1, %xmm9
	LIKE	%xmm2, %xmm8
	LIKE	%xmm3, %xmm9
	pand	%xmm9, %xmm8
	movdqa	%xmm4, %xmm9
	pcmpeqd	%xmm6, %xmm9
	pand	%xmm9, %xmm8
	movdqa	%xmm5, %xmm9
	pcmpeqd	%xmm7, %xmm9
	pand	%xmm9, %xmm8
	/* crossed */
	LIKE	%xmm3, %xmm0
	LIKE	%xmm2, %xmm1
	pand	%xmm1, %xmm0
	pcmpeqd	%xmm7, %xmm4
	pcmpeqd	%xmm6, %xmm5
	pand	%xmm4, %xmm0
	pand	%xmm5, %xmm0
	por	%xmm8, %xmm0
	movmskps %xmm0, %eax
	xorl	$15, %eax
	.endm
20:	movq	sm_m1(%rip), %rbp
	movq	sm_r1(%rip), %rax
	xorl	%ecx, %ecx
21:	movdqu	-4(%rsi), %xmm4
	movdqu	-4(%rsi,%rax), %xmm5
	pshufd	$0xA5, %xmm4, %xmm6
	pshufd	$0x94, %xmm4, %xmm4
	pshufd	$0xA5, %xmm5, %xmm7
	pshufd	$0x94, %xmm5, %xmm5
	movdqa	%xmm4, %xmm10
	movdqa	%xmm5, %xmm11
	movdqu	-4(%rdi), %xmm0
	movdqu	-4(%rdi,%rbp), %xmm1
	movdqu	(%rdi), %xmm2
	movdqu	(%rdi,%rbp), %xmm3
	APART
	shll	%cl, %eax
	orl	%eax, %r8d
	addl	$4, %ecx
	addq	%rdx, %rdi
	movdqa	%xmm10, %xmm4
	movdqa	%xmm11, %xmm5
	movdqu	-4(%rdi), %xmm0
	movdqu	-4(%rdi,%rbp), %xmm1
	movdqu	(%rdi), %xmm2
	movdqu	(%rdi,%rbp), %xmm3
	APART
	shll	%cl, %eax
	orl	%eax, %r8d
	addl	$4, %ecx
	addq	%rdx, %rdi
	movq	sm_r1(%rip), %rax
	addq	sm_sr(%rip), %rsi
	cmpl	$16, %ecx
	jb	21b
	leaq	(,%rdx,4), %rcx                    /* back to the first line */
	subq	%rcx, %rdi
	subq	sm_sr(%rip), %rsi
	subq	sm_sr(%rip), %rsi
	xorl	%ecx, %ecx                         /* the lying edges: 0 .. 3 */
	testl	%r15d, %r15d
	jnz	22f
	testl	$4, %ebx
	jnz	30f
	addl	$4, %ecx
	addq	%rdx, %rdi
22:	movq	sm_r1(%rip), %rax
	movq	(%rsi), %xmm6
	movq	(%rsi,%rax), %xmm7
	pshufd	$0x50, %xmm6, %xmm6
	pshufd	$0x50, %xmm7, %xmm7
	movdqa	%xmm6, %xmm4
	movdqa	%xmm7, %xmm5
	testl	$4, %ecx
	jnz	23f                                /* 1, 3: the same 8x8 on both sides */
	movq	%rsi, %r10
	subq	sm_sr(%rip), %r10
	movq	(%r10), %xmm4
	movq	(%r10,%rax), %xmm5
	pshufd	$0x50, %xmm4, %xmm4
	pshufd	$0x50, %xmm5, %xmm5
23:	movq	%rdi, %r10
	subq	%rdx, %r10
	movdqu	(%r10), %xmm0
	movdqu	(%r10,%rbp), %xmm1
	movdqu	(%rdi), %xmm2
	movdqu	(%rdi,%rbp), %xmm3
	APART
	shll	%cl, %eax
	orl	%eax, %r9d
	testl	$4, %ebx
	jnz	24f
	addq	%rdx, %rdi
	testl	$4, %ecx
	jz	25f
	addq	sm_sr(%rip), %rsi
25:	addl	$4, %ecx
	cmpl	$16, %ecx
	jb	22b
24:	movslq	sm_x(%rip), %rax                   /* r10 was used: once more */
	movl	(%r13), %eax
	movl	%eax, %r10d
	addl	%r10d, %r10d
	andl	$0xEEEE, %r10d
	orl	%eax, %r10d
	testl	%r14d, %r14d
	jz	29f
	movl	-4(%r13), %ecx
	shrl	$3, %ecx
	andl	$0x1111, %ecx
	orl	%ecx, %r10d
29:	testl	$4, %ebx
	jz	31f
30:	andl	$0x1111, %r8d                      /* one motion: only the edges round it */
	andl	$0x000F, %r9d
31:	/* now the eight edges */
	movl	%r10d, %eax
	notl	%eax
	andl	%eax, %r8d                         /* 1 only where it is not 2 */
	movl	%r11d, %eax
	notl	%eax
	andl	%eax, %r9d
	leaq	sm_s(%rip), %rdi
	xorl	%ecx, %ecx
32:	movl	%r8d, %eax                         /* upright: the bits e, e + 4, e + 8, e + 12 */
	shrl	%cl, %eax
	andl	$0x1111, %eax
	imull	$0x1248, %eax, %eax
	shrl	$12, %eax
	andl	$15, %eax
	movl	%r10d, %edx
	shrl	%cl, %edx
	andl	$0x1111, %edx
	imull	$0x1248, %edx, %edx
	shrl	$8, %edx
	andl	$0xF0, %edx
	orl	%edx, %eax
	movl	%eax, (%rdi,%rcx,4)
	leal	(,%rcx,4), %esi
	movl	%ecx, %ebp
	movl	%esi, %ecx
	movl	%r9d, %eax
	shrl	%cl, %eax
	andl	$15, %eax
	movl	%r11d, %edx
	shrl	%cl, %edx
	andl	$15, %edx
	shll	$4, %edx
	orl	%edx, %eax
	movl	%ebp, %ecx
	movl	%eax, 16(%rdi,%rcx,4)
	incl	%ecx
	cmpl	$4, %ecx
	jb	32b
	testl	$2, %ebx                           /* an 8x8 transform: no edges at 4, 12 */
	jz	33f
	xorl	%eax, %eax
	movl	%eax, 4(%rdi)
	movl	%eax, 12(%rdi)
	movl	%eax, 20(%rdi)
	movl	%eax, 28(%rdi)
33:	testl	%r14d, %r14d                       /* the edges round it: none, or 4 if the other side is guessed */
	jnz	34f
	movl	$0, (%rdi)
	jmp	35f
34:	testl	$1, %r14d
	jz	35f
	movl	$0x1000, (%rdi)
35:	testl	%r15d, %r15d
	jnz	36f
	movl	$0, 16(%rdi)
	jmp	40f
36:	testl	$1, %r15d
	jz	40f
	movl	$0x1000, 16(%rdi)

40:	/* the edges: r15d = 0 .. 3 upright, 4 .. 7 lying */
	xorl	%r15d, %r15d
41:	leaq	sm_s(%rip), %rax
	movl	(%rax,%r15,4), %r14d
	testl	%r14d, %r14d
	jz	80f
	movl	%r15d, %edx
	andl	$3, %edx                           /* e */
	movl	sm_qp(%rip), %eax
	jnz	42f
	leaq	sm_qn(%rip), %rcx
	movl	%r15d, %esi
	shrl	$2, %esi
	movl	(%rcx,%rsi,4), %ecx
	leal	1(%rax,%rcx), %eax
	shrl	$1, %eax
42:	call	sm_par                             /* r8d alpha, r9d beta, r10 the row of tc */
	testl	%r8d, %r8d
	jz	50f
	testl	%r9d, %r9d
	jz	50f
	leal	-1(%r8), %eax
	SPLAT	%eax, %xmm14
	leal	-1(%r9), %eax
	SPLAT	%eax, %xmm8
	movslq	sm_x(%rip), %rdi                   /* the point after the edge */
	shlq	$4, %rdi
	addq	sm_y(%rip), %rdi
	movl	%r15d, %edx
	andl	$3, %edx
	shll	$2, %edx
	testl	$4, %r15d
	jz	44f
	movq	sm_st(%rip), %rcx                  /* lying */
	imulq	%rcx, %rdx
	addq	%rdx, %rdi
	testl	$0x1000, %r14d
	jnz	43f
	call	sm_lim
	movd	%eax, %xmm6
	punpcklbw %xmm6, %xmm6
	punpcklwd %xmm6, %xmm6
	call	sf_weak
	jmp	50f
43:	movl	%r8d, %eax
	call	sf_strong
	jmp	50f
44:	addq	%rdx, %rdi                         /* upright: turned, softened, turned back */
	movq	%rdi, %rbp
	movq	sm_st(%rip), %rax
	leaq	-4(%rdi), %rsi
	leaq	sm_b1(%rip), %rdx
	movl	$16, %r11d
	call	fm_turn
	leaq	-4(%rbp,%rax,8), %rsi
	leaq	8+sm_b1(%rip), %rdx
	call	fm_turn
	leaq	64+sm_b1(%rip), %rdi
	movl	$16, %ecx
	testl	$0x1000, %r14d
	jnz	46f
	call	sm_lim
	movd	%eax, %xmm6
	punpcklbw %xmm6, %xmm6
	punpcklwd %xmm6, %xmm6
	call	sf_weak
	testl	%eax, %eax
	jz	50f
	movdqa	32+sm_b1(%rip), %xmm0              /* p1 p0 q0 q1: four bytes in each line */
	movdqa	64+sm_b1(%rip), %xmm2
	movdqa	%xmm0, %xmm1
	movdqa	%xmm2, %xmm3
	punpcklbw 48+sm_b1(%rip), %xmm0
	punpckhbw 48+sm_b1(%rip), %xmm1
	punpcklbw 80+sm_b1(%rip), %xmm2
	punpckhbw 80+sm_b1(%rip), %xmm3
	movdqa	%xmm0, %xmm4
	punpcklwd %xmm2, %xmm0
	punpckhwd %xmm2, %xmm4
	movdqa	%xmm1, %xmm5
	punpcklwd %xmm3, %xmm1
	punpckhwd %xmm3, %xmm5
	movq	sm_st(%rip), %rax
	leaq	-2(%rbp), %rdi
	.irp	x, %xmm0, %xmm4, %xmm1, %xmm5
	movd	\x, (%rdi)
	pshufd	$0x55, \x, %xmm6
	movd	%xmm6, (%rdi,%rax)
	leaq	(%rdi,%rax,2), %rdi
	pshufd	$0xAA, \x, %xmm6
	movd	%xmm6, (%rdi)
	pshufd	$0xFF, \x, %xmm6
	movd	%xmm6, (%rdi,%rax)
	leaq	(%rdi,%rax,2), %rdi
	.endr
	jmp	50f
46:	movl	%r8d, %eax
	call	sf_strong
	leaq	sm_b1(%rip), %rsi
	movl	$16, %eax
	leaq	-4(%rbp), %rdx
	movq	sm_st(%rip), %r11
	call	fm_turn
	leaq	8+sm_b1(%rip), %rsi
	leaq	-4(%rbp,%r11,8), %rdx
	call	fm_turn

50:	/* the colours: only the edges 0 and 2 */
	testl	$1, %r15d
	jnz	80f
	xorl	%r13d, %r13d                       /* U, V */
51:	movl	(%r12), %ecx                       /* the qp of the colour here and beyond the edge */
	movl	%ecx, %eax
	shrl	$22, %eax
	testl	%r13d, %r13d
	jz	52f
	shrl	$5, %eax
52:	andl	$31, %eax
	subl	$12, %eax
	movl	%eax, %edx                         /* the offset */
	movl	sm_qp(%rip), %ecx
	addl	%edx, %ecx
	call	sm_qc
	movl	%ecx, %eax
	testl	$3, %r15d
	jnz	53f
	leaq	sm_qn(%rip), %rcx
	movl	%r15d, %esi
	shrl	$2, %esi
	movl	(%rcx,%rsi,4), %ecx
	addl	%edx, %ecx
	call	sm_qc
	leal	1(%rax,%rcx), %eax
	shrl	$1, %eax
53:	call	sm_par
	leaq	sm_al(%rip), %rsi
	xorl	%ecx, %ecx                         /* alpha or beta 0: nothing is softened there (0 as the limit of |p0 - q0| + tc -1) */
	testl	%r8d, %r8d
	jz	54f
	testl	%r9d, %r9d
	jz	54f
	movabsq	$0x0101010101010101, %rcx
	leal	-1(%r8), %eax
	imulq	%rcx, %rax
	movq	%rax, (%rsi,%r13,8)
	leal	-1(%r9), %eax
	imulq	%rcx, %rax
	movq	%rax, 16(%rsi,%r13,8)
	testl	$0x1000, %r14d
	jnz	55f
	call	sm_lim
	movd	%eax, %xmm0
	punpcklbw %xmm0, %xmm0
	movq	%xmm0, 32(%rsi,%r13,8)
	jmp	56f
54:	movq	$-1, 32(%rsi,%r13,8)
	jmp	56f
55:	movq	$0, 32(%rsi,%r13,8)
56:	incl	%r13d
	cmpl	$2, %r13d
	jb	51b
	movdqa	sm_tc(%rip), %xmm6
	pcmpeqb	%xmm0, %xmm0
	pcmpeqb	%xmm6, %xmm0
	pmovmskb %xmm0, %eax
	cmpl	$0xFFFF, %eax
	je	80f
	movdqa	sm_al(%rip), %xmm14
	movdqa	sm_be(%rip), %xmm8
	movslq	sm_x(%rip), %rax
	shlq	$3, %rax
	movq	sm_u(%rip), %rdi
	movq	sm_v(%rip), %rsi
	addq	%rax, %rdi
	addq	%rax, %rsi
	movq	sm_sc(%rip), %rcx
	movl	%r15d, %edx
	andl	$3, %edx
	addl	%edx, %edx
	testl	$4, %r15d
	jz	60f
	imulq	%rcx, %rdx                         /* lying: U in the low half, V in the high one */
	addq	%rdx, %rdi
	addq	%rdx, %rsi
	movq	%rdi, %r10
	subq	%rcx, %r10
	movq	%rsi, %r11
	subq	%rcx, %r11
	movq	(%r10), %xmm2                      /* p0 */
	movhps	(%r11), %xmm2
	movq	(%rdi), %xmm3                      /* q0 */
	movhps	(%rsi), %xmm3
	movq	(%rdi,%rcx), %xmm4                 /* q1 */
	movhps	(%rsi,%rcx), %xmm4
	subq	%rcx, %r10
	subq	%rcx, %r11
	movq	(%r10), %xmm1                      /* p1 */
	movhps	(%r11), %xmm1
	call	sf_colour
	movq	%xmm2, (%r10,%rcx)
	movhps	%xmm2, (%r11,%rcx)
	movq	%xmm3, (%rdi)
	movhps	%xmm3, (%rsi)
	jmp	80f
60:	leaq	-2(%rdi,%rdx), %rdi                /* upright: four bytes of 8 lines of each */
	leaq	-2(%rsi,%rdx), %rsi
	leaq	(%rcx,%rcx,2), %rdx
	leaq	(%rdi,%rcx,4), %r10
	leaq	(%rsi,%rcx,4), %r11
	.macro	COLUMNS	a, b, x, y                 /* 8 lines of 4 -> x: the columns 0, 1 (8 bytes each); y: 2, 3 */
	movd	(\a), \x
	movd	(\a,%rcx), %xmm0
	punpcklbw %xmm0, \x
	movd	(\a,%rcx,2), \y
	movd	(\a,%rdx), %xmm0
	punpcklbw %xmm0, \y
	punpcklwd \y, \x
	movd	(\b), \y
	movd	(\b,%rcx), %xmm0
	punpcklbw %xmm0, \y
	movd	(\b,%rcx,2), %xmm0
	movd	(\b,%rdx), %xmm5
	punpcklbw %xmm5, %xmm0
	punpcklwd %xmm0, \y
	movdqa	\x, %xmm0
	punpckldq \y, \x
	punpckhdq \y, %xmm0
	movdqa	%xmm0, \y
	.endm
	COLUMNS	%rdi, %r10, %xmm1, %xmm3
	COLUMNS	%rsi, %r11, %xmm2, %xmm4
	movdqa	%xmm1, %xmm0                       /* p1 p0 of U, of V; q0 q1 of U, of V */
	punpcklqdq %xmm2, %xmm1                    /* p1 */
	punpckhqdq %xmm2, %xmm0                    /* p0 */
	movdqa	%xmm3, %xmm5
	punpcklqdq %xmm4, %xmm3                    /* q0 */
	punpckhqdq %xmm4, %xmm5                    /* q1 */
	movdqa	%xmm0, %xmm2
	movdqa	%xmm5, %xmm4
	call	sf_colour
	movdqa	%xmm2, %xmm0                       /* p0 q0 back, two bytes in each line */
	punpcklbw %xmm3, %xmm0
	punpckhbw %xmm3, %xmm2
	.macro	PAIRS	a, b, x
	pextrw	$0, \x, %eax
	movw	%ax, 1(\a)
	pextrw	$1, \x, %eax
	movw	%ax, 1(\a,%rcx)
	pextrw	$2, \x, %eax
	movw	%ax, 1(\a,%rcx,2)
	pextrw	$3, \x, %eax
	movw	%ax, 1(\a,%rdx)
	pextrw	$4, \x, %eax
	movw	%ax, 1(\b)
	pextrw	$5, \x, %eax
	movw	%ax, 1(\b,%rcx)
	pextrw	$6, \x, %eax
	movw	%ax, 1(\b,%rcx,2)
	pextrw	$7, \x, %eax
	movw	%ax, 1(\b,%rdx)
	.endm
	PAIRS	%rdi, %r10, %xmm0
	PAIRS	%rsi, %r11, %xmm2
80:	incl	%r15d
	cmpl	$8, %r15d
	jb	41b
90:	movl	sm_x(%rip), %eax
	incl	%eax
	movl	%eax, sm_x(%rip)
	cmpl	sm_w(%rip), %eax
	jl	sm_mb
	popq	%r15
	popq	%r14
	popq	%r13
	popq	%r12
	popq	%rbp
	popq	%rbx
	ret

sm_qc:                                     /* ecx := the qp of a colour for the qp ecx (0 .. 51) */
	testl	%ecx, %ecx
	jns	1f
	xorl	%ecx, %ecx
1:	cmpl	$51, %ecx
	jbe	2f
	movl	$51, %ecx
2:	leaq	sm_qct(%rip), %rsi
	movzbl	(%rsi,%rcx), %ecx
	ret

sm_par:                                    /* eax qp -> r8d alpha, r9d beta, r10 = where its three tc begin */
	movl	%eax, %ecx
	addl	sm_a(%rip), %eax
	jns	1f
	xorl	%eax, %eax
1:	cmpl	$51, %eax
	jbe	2f
	movl	$51, %eax
2:	addl	sm_b(%rip), %ecx
	jns	3f
	xorl	%ecx, %ecx
3:	cmpl	$51, %ecx
	jbe	4f
	movl	$51, %ecx
4:	leaq	sm_alt(%rip), %rsi
	movzbl	(%rsi,%rax), %r8d
	movzbl	52(%rsi,%rcx), %r9d                /* sm_bet follows */
	leaq	(%rax,%rax,2), %rax
	leaq	104(%rsi,%rax), %r10               /* sm_tct */
	ret

sm_lim:                                    /* r14d the edge, r10 the three tc -> eax: four limits of 8 bits, -1 = leave it; changes rcx, rdx, r11 */
	pushq	%rcx
	pushq	%rsi
	leaq	sm_nib(%rip), %rsi
	movl	%r14d, %ecx
	andl	$15, %ecx
	movl	(%rsi,%rcx,4), %eax
	movl	%eax, %r11d
	movzbl	(%r10), %edx
	imull	$0x01010101, %edx, %edx
	andl	%edx, %eax
	movl	%r14d, %ecx
	shrl	$4, %ecx
	andl	$15, %ecx
	movl	(%rsi,%rcx,4), %ecx
	orl	%ecx, %r11d
	movzbl	1(%r10), %edx
	imull	$0x01010101, %edx, %edx
	andl	%edx, %ecx
	orl	%ecx, %eax
	movl	%r14d, %ecx
	shrl	$8, %ecx
	andl	$15, %ecx
	movl	(%rsi,%rcx,4), %ecx
	orl	%ecx, %r11d
	movzbl	2(%r10), %edx
	imull	$0x01010101, %edx, %edx
	andl	%edx, %ecx
	orl	%ecx, %eax
	notl	%r11d
	orl	%r11d, %eax
	popq	%rsi
	popq	%rcx
	ret

/* 8 x 8 points turned: from rsi (a line every rax) to rdx (a line every r11); changes rcx, rsi, rdx, x0 .. x7 */
fm_turn:
	leaq	(%rax,%rax,2), %rcx
	movq	(%rsi), %xmm0
	movq	(%rsi,%rax), %xmm1
	movq	(%rsi,%rax,2), %xmm2
	movq	(%rsi,%rcx), %xmm3
	leaq	(%rsi,%rax,4), %rsi
	movq	(%rsi), %xmm4
	movq	(%rsi,%rax), %xmm5
	movq	(%rsi,%rax,2), %xmm6
	movq	(%rsi,%rcx), %xmm7
	punpcklbw %xmm1, %xmm0
	punpcklbw %xmm3, %xmm2
	punpcklbw %xmm5, %xmm4
	punpcklbw %xmm7, %xmm6
	movdqa	%xmm0, %xmm1
	punpcklwd %xmm2, %xmm0
	punpckhwd %xmm2, %xmm1
	movdqa	%xmm4, %xmm5
	punpcklwd %xmm6, %xmm4
	punpckhwd %xmm6, %xmm5
	movdqa	%xmm0, %xmm2
	punpckldq %xmm4, %xmm0
	punpckhdq %xmm4, %xmm2
	movdqa	%xmm1, %xmm3
	punpckldq %xmm5, %xmm1
	punpckhdq %xmm5, %xmm3
	leaq	(%r11,%r11,2), %rcx
	movq	%xmm0, (%rdx)
	movhps	%xmm0, (%rdx,%r11)
	movq	%xmm2, (%rdx,%r11,2)
	movhps	%xmm2, (%rdx,%rcx)
	leaq	(%rdx,%r11,4), %rdx
	movq	%xmm1, (%rdx)
	movhps	%xmm1, (%rdx,%r11)
	movq	%xmm3, (%rdx,%r11,2)
	movhps	%xmm3, (%rdx,%rcx)
	ret

/* 16 points of the light, the usual way: rdi = the first line after the edge, rcx = the line; x14 alpha - 1, x8 beta - 1, x6 tc (-1 = leave it).
   eax = 0: nothing was changed */
sf_weak:
	movq	%rdi, %rsi                         /* rsi = the line p2 */
	subq	%rcx, %rsi
	subq	%rcx, %rsi
	subq	%rcx, %rsi
	pxor	%xmm15, %xmm15
	movdqu	(%rsi,%rcx), %xmm1                 /* p1 */
	movdqu	(%rsi,%rcx,2), %xmm2               /* p0 */
	movdqu	(%rdi), %xmm3                      /* q0 */
	movdqu	(%rdi,%rcx), %xmm4                 /* q1 */
	/* which points: |p0 - q0| < al, |p1 - p0| < be, |q1 - q0| < be, tc >= 0 */
	FAR	%xmm2, %xmm3, %xmm14, %xmm9, %xmm10
	FAR	%xmm1, %xmm2, %xmm8, %xmm10, %xmm11
	por	%xmm10, %xmm9
	FAR	%xmm4, %xmm3, %xmm8, %xmm10, %xmm11
	por	%xmm10, %xmm9
	pcmpeqb	%xmm15, %xmm9
	pcmpeqb	%xmm10, %xmm10
	movdqa	%xmm6, %xmm11
	pcmpgtb	%xmm10, %xmm11
	pand	%xmm11, %xmm9
	pmovmskb %xmm9, %eax
	testl	%eax, %eax
	jz	9f                                 /* nothing to soften */
	pand	%xmm9, %xmm6
	movdqu	(%rsi), %xmm0                      /* p2 */
	movdqu	(%rdi,%rcx,2), %xmm5               /* q2 */
	/* x10: |p2 - p0| < be */
	FAR	%xmm0, %xmm2, %xmm8, %xmm10, %xmm11
	pcmpeqb	%xmm15, %xmm10
	pand	%xmm9, %xmm10
	/* x11: |q2 - q0| < be */
	FAR	%xmm5, %xmm3, %xmm8, %xmm11, %xmm12
	pcmpeqb	%xmm15, %xmm11
	pand	%xmm9, %xmm11
	movdqa	%xmm2, %xmm12
	pavgb	%xmm3, %xmm12                      /* (p0 + q0 + 1) / 2 */
	movdqa	%xmm0, %xmm7                       /* p1 := (p2 + that) / 2, at most tc away */
	pxor	%xmm12, %xmm7
	pand	fm_1b(%rip), %xmm7
	pavgb	%xmm12, %xmm0
	psubb	%xmm7, %xmm0
	movdqa	%xmm6, %xmm7
	pand	%xmm10, %xmm7
	movdqa	%xmm1, %xmm15
	psubusb	%xmm7, %xmm15
	pmaxub	%xmm15, %xmm0
	movdqa	%xmm1, %xmm15
	paddusb	%xmm7, %xmm15
	pminub	%xmm15, %xmm0
	movdqu	%xmm0, (%rsi,%rcx)
	movdqa	%xmm5, %xmm7                       /* q1 the same way */
	pxor	%xmm12, %xmm7
	pand	fm_1b(%rip), %xmm7
	pavgb	%xmm12, %xmm5
	psubb	%xmm7, %xmm5
	movdqa	%xmm6, %xmm7
	pand	%xmm11, %xmm7
	movdqa	%xmm4, %xmm15
	psubusb	%xmm7, %xmm15
	pmaxub	%xmm15, %xmm5
	movdqa	%xmm4, %xmm15
	paddusb	%xmm7, %xmm15
	pminub	%xmm15, %xmm5
	movdqu	%xmm5, (%rdi,%rcx)
	psubb	%xmm10, %xmm6                      /* tc + 1 for each side that is even */
	psubb	%xmm11, %xmm6
	call	sf_delta
	movdqu	%xmm2, (%rsi,%rcx,2)
	movdqu	%xmm3, (%rdi)
	movl	$1, %eax
9:	ret

/* x1 p1, x2 p0, x3 q0, x4 q1, x6 the limit: p0, q0 := p0 + d, q0 - d; d = ((q0 - p0) 4 + p1 - q1 + 4) / 8, between -limit and limit. Changes x0, x4 .. x7, x10, x12, x13, x15 */
sf_delta:
	pxor	%xmm15, %xmm15
	movdqa	%xmm3, %xmm0                       /* in words, the low half */
	punpcklbw %xmm15, %xmm0
	movdqa	%xmm2, %xmm5
	punpcklbw %xmm15, %xmm5
	psubw	%xmm5, %xmm0
	psllw	$2, %xmm0
	movdqa	%xmm1, %xmm5
	punpcklbw %xmm15, %xmm5
	paddw	%xmm5, %xmm0
	movdqa	%xmm4, %xmm5
	punpcklbw %xmm15, %xmm5
	psubw	%xmm5, %xmm0
	movdqa	%xmm3, %xmm7                       /* the high half */
	punpckhbw %xmm15, %xmm7
	movdqa	%xmm2, %xmm5
	punpckhbw %xmm15, %xmm5
	psubw	%xmm5, %xmm7
	psllw	$2, %xmm7
	punpckhbw %xmm15, %xmm1
	paddw	%xmm1, %xmm7
	punpckhbw %xmm15, %xmm4
	psubw	%xmm4, %xmm7
	paddw	fm_4(%rip), %xmm0
	paddw	fm_4(%rip), %xmm7
	psraw	$3, %xmm0
	psraw	$3, %xmm7
	movdqa	%xmm0, %xmm5                       /* the part above 0, the part below, in bytes; none larger than the limit */
	packuswb %xmm7, %xmm5
	pxor	%xmm4, %xmm4
	psubw	%xmm0, %xmm4
	psubw	%xmm7, %xmm15
	packuswb %xmm15, %xmm4
	pminub	%xmm6, %xmm5
	pminub	%xmm6, %xmm4
	paddusb	%xmm5, %xmm2
	psubusb	%xmm4, %xmm2
	psubusb	%xmm5, %xmm3
	paddusb	%xmm4, %xmm3
	ret

/* 8 points of U and 8 of V: x1 p1, x2 p0, x3 q0, x4 q1; x14 alpha - 1, x8 beta - 1, x6 tc; r14d bit 12: the strong way. New p0, q0 in x2, x3 */
sf_colour:
	pxor	%xmm15, %xmm15
	FAR	%xmm2, %xmm3, %xmm14, %xmm9, %xmm10
	FAR	%xmm1, %xmm2, %xmm8, %xmm10, %xmm11
	por	%xmm10, %xmm9
	FAR	%xmm4, %xmm3, %xmm8, %xmm10, %xmm11
	por	%xmm10, %xmm9
	pcmpeqb	%xmm15, %xmm9
	pcmpeqb	%xmm10, %xmm10
	movdqa	%xmm6, %xmm11
	pcmpgtb	%xmm10, %xmm11
	pand	%xmm11, %xmm9
	testl	$0x1000, %r14d
	jnz	1f
	psubb	%xmm10, %xmm6                      /* tc + 1 */
	pand	%xmm9, %xmm6
	jmp	sf_delta
1:	movdqa	%xmm2, %xmm5                       /* p0 := (2 p1 + p0 + q1 + 2) / 4, q0 := (2 q1 + q0 + p1 + 2) / 4 */
	pxor	%xmm4, %xmm5
	pand	fm_1b(%rip), %xmm5
	movdqa	%xmm2, %xmm0
	pavgb	%xmm4, %xmm0
	psubb	%xmm5, %xmm0
	pavgb	%xmm1, %xmm0
	movdqa	%xmm3, %xmm5
	pxor	%xmm1, %xmm5
	pand	fm_1b(%rip), %xmm5
	pavgb	%xmm3, %xmm1
	psubb	%xmm5, %xmm1
	pavgb	%xmm4, %xmm1
	pand	%xmm9, %xmm0
	pand	%xmm9, %xmm1
	movdqa	%xmm9, %xmm5
	pandn	%xmm2, %xmm5
	por	%xmm0, %xmm5
	movdqa	%xmm5, %xmm2
	pandn	%xmm3, %xmm9
	por	%xmm9, %xmm1
	movdqa	%xmm1, %xmm3
	ret

/* the edge of a square with guesses, 16 points of the light: rdi, rcx, x14, x8 as in sf_weak; eax = alpha */
sf_strong:
	shrl	$2, %eax
	incl	%eax
	/* alpha / 4 + 2, less 1 */
	SPLAT	%eax, %xmm13
	leaq	(,%rcx,4), %rsi
	negq	%rsi
	addq	%rdi, %rsi                         /* p3 */
	leaq	(%rcx,%rcx,2), %rdx
	leaq	sm_t(%rip), %r11
	movdqu	(%rsi,%rcx,2), %xmm1               /* p1 */
	movdqu	(%rsi,%rdx), %xmm2                 /* p0 */
	movdqu	(%rdi), %xmm3                      /* q0 */
	movdqu	(%rdi,%rcx), %xmm4                 /* q1 */
	pxor	%xmm15, %xmm15
	FAR	%xmm2, %xmm3, %xmm14, %xmm9, %xmm10
	FAR	%xmm1, %xmm2, %xmm8, %xmm10, %xmm11
	por	%xmm10, %xmm9
	FAR	%xmm4, %xmm3, %xmm8, %xmm10, %xmm11
	por	%xmm10, %xmm9
	pcmpeqb	%xmm15, %xmm9                      /* x9: which points */
	pmovmskb %xmm9, %eax
	testl	%eax, %eax
	jz	9f
	movdqu	(%rsi,%rcx), %xmm0                 /* p2 */
	movdqu	(%rdi,%rcx,2), %xmm5               /* q2 */
	FAR	%xmm2, %xmm3, %xmm13, %xmm12, %xmm11
	FAR	%xmm0, %xmm2, %xmm8, %xmm10, %xmm11
	por	%xmm12, %xmm10
	pcmpeqb	%xmm15, %xmm10
	pand	%xmm9, %xmm10                      /* x10: even on the side of p, and close */
	FAR	%xmm5, %xmm3, %xmm8, %xmm11, %xmm7
	por	%xmm12, %xmm11
	pcmpeqb	%xmm15, %xmm11
	pand	%xmm9, %xmm11                      /* x11: on the side of q */
	movdqa	%xmm9, (%r11)
	movdqa	%xmm10, 16(%r11)
	movdqa	%xmm11, 32(%r11)
	/* p0 := (2 p1 + p0 + q1 + 2) / 4 and q0 := (2 q1 + q0 + p1 + 2) / 4 where not even */
	movdqa	%xmm2, %xmm6
	pxor	%xmm4, %xmm6
	pand	fm_1b(%rip), %xmm6
	movdqa	%xmm2, %xmm7
	pavgb	%xmm4, %xmm7
	psubb	%xmm6, %xmm7
	pavgb	%xmm1, %xmm7
	movdqa	%xmm7, 48(%r11)
	movdqa	%xmm3, %xmm6
	pxor	%xmm1, %xmm6
	pand	fm_1b(%rip), %xmm6
	movdqa	%xmm3, %xmm7
	pavgb	%xmm1, %xmm7
	psubb	%xmm6, %xmm7
	pavgb	%xmm4, %xmm7
	movdqa	%xmm7, 64(%r11)
	/* one side: x0 p2, x1 p1, x2 p0, x3 q0, x4 q1, p3 in memory -> x8, x12, x13: p0, p1, p2 */
	.macro	SIDE	p3, p2, p1, p0, q0, q1, un, d0, d1, d2     /* one half, in words */
	movdqa	\p0, \d0
	\un	%xmm15, \d0
	movdqa	\q0, %xmm6
	\un	%xmm15, %xmm6
	paddw	%xmm6, \d0
	movdqa	\p1, %xmm6
	\un	%xmm15, %xmm6
	paddw	%xmm6, \d0                         /* s = p1 + p0 + q0 */
	movdqa	\p2, %xmm7
	\un	%xmm15, %xmm7
	movdqa	\d0, \d1
	paddw	%xmm7, \d1                         /* p2 + s */
	movdqu	\p3, \d2
	\un	%xmm15, \d2
	paddw	%xmm7, \d2
	paddw	\d2, \d2                           /* 2 (p3 + p2) */
	paddw	\d1, \d2
	paddw	\d1, \d0
	movdqa	\q1, %xmm6
	\un	%xmm15, %xmm6
	paddw	%xmm6, \d0
	paddw	fm_4(%rip), \d0
	paddw	fm_2(%rip), \d1
	paddw	fm_4(%rip), \d2
	psrlw	$3, \d0
	psrlw	$2, \d1
	psrlw	$3, \d2
	.endm
	/* new := even ? this : other */
	.macro	PICK	new, mask, other
	pand	\mask, \new
	movdqa	\mask, %xmm6
	pandn	\other, %xmm6
	por	%xmm6, \new
	.endm
	SIDE	(%rsi), %xmm0, %xmm1, %xmm2, %xmm3, %xmm4, punpcklbw, %xmm8, %xmm12, %xmm13
	SIDE	(%rsi), %xmm0, %xmm1, %xmm2, %xmm3, %xmm4, punpckhbw, %xmm9, %xmm10, %xmm11
	packuswb %xmm9, %xmm8
	packuswb %xmm10, %xmm12
	packuswb %xmm11, %xmm13
	movdqa	16(%r11), %xmm10
	movdqa	48(%r11), %xmm7                    /* p0: even: the long mean; else the short one; else as it was */
	PICK	%xmm8, %xmm10, %xmm7
	movdqa	(%r11), %xmm9
	PICK	%xmm8, %xmm9, %xmm2
	PICK	%xmm12, %xmm10, %xmm1
	PICK	%xmm13, %xmm10, %xmm0
	movdqa	%xmm8, 48(%r11)                    /* p0, kept until q is done */
	movdqa	%xmm12, 80(%r11)
	movdqu	%xmm13, (%rsi,%rcx)
	SIDE	(%rdi,%rdx), %xmm5, %xmm4, %xmm3, %xmm2, %xmm1, punpcklbw, %xmm8, %xmm12, %xmm13
	SIDE	(%rdi,%rdx), %xmm5, %xmm4, %xmm3, %xmm2, %xmm1, punpckhbw, %xmm9, %xmm10, %xmm11
	packuswb %xmm9, %xmm8
	packuswb %xmm10, %xmm12
	packuswb %xmm11, %xmm13
	movdqa	32(%r11), %xmm10
	movdqa	64(%r11), %xmm7
	PICK	%xmm8, %xmm10, %xmm7
	movdqa	(%r11), %xmm9
	PICK	%xmm8, %xmm9, %xmm3
	PICK	%xmm12, %xmm10, %xmm4
	PICK	%xmm13, %xmm10, %xmm5
	movdqa	48(%r11), %xmm0
	movdqa	80(%r11), %xmm1
	movdqu	%xmm0, (%rsi,%rdx)
	movdqu	%xmm1, (%rsi,%rcx,2)
	movdqu	%xmm8, (%rdi)
	movdqu	%xmm12, (%rdi,%rcx)
	movdqu	%xmm13, (%rdi,%rcx,2)
	movl	$1, %eax
9:	ret

/* ---------- two processors: a number both may look at, a short rest ---------- */
	.globl	"Mesh8.Look", "Mesh8.Tell", "Mesh8.Wink"
"Mesh8.Look":                         /* (a rdi, len, i edx): a[i], now */
	movslq	%edx, %rdx
	movl	(%rdi,%rdx,4), %eax
	ret
"Mesh8.Tell":                         /* (VAR a rdi, len, i edx, v ecx): a[i] := v, after all that was written before */
	movslq	%edx, %rdx
	movl	%ecx, (%rdi,%rdx,4)
	ret
"Mesh8.Wink":
	pause
	ret

/* ---------- the picture of a film on the screen (Movie2) ----------
   Canvas(VAR p): the points are put into p. Stage(w): straight into what the kernel shows (the screen of the program, 0x8040000000), if its lines have w points.
   Rows makes a line of the film out of two (words, 7 bits after the point), Tint makes points of the screen from such lines. */
	.data
	.balign	8
cv_p:	.quad	0
	.balign	16
cv_l:	.skip	32
	.text
	.globl	"Mesh8.Canvas", "Mesh8.Stage", "Mesh8.Dark", "Mesh8.Now", "Mesh8.Ring", "Mesh8.Rows", "Mesh8.Tint", "Mesh8.Turn8", "Mesh8.Next"
"Mesh8.Canvas":                       /* (VAR p rdi) */
	movq	%rdi, cv_p(%rip)
	ret
"Mesh8.Stage":                        /* (w edi): TRUE: the canvas is the screen of the program */
	movabsq	$0x8040000000, %rax
	cmpl	%edi, 4(%rax)
	jne	9f
	movabsq	$fb_copy, %rcx
	cmpq	$0, (%rcx)                         /* it was never opened */
	je	9f
	addq	$32, %rax
	movq	%rax, cv_p(%rip)
	movl	$1, %eax
	ret
9:	xorl	%eax, %eax
	ret
"Mesh8.Dark":                         /* (at edi, n esi): n black points */
	testl	%esi, %esi
	jle	9f
	movslq	%edi, %rax
	movq	cv_p(%rip), %rdi
	leaq	(%rdi,%rax,4), %rdi
	movl	%esi, %ecx
	xorl	%eax, %eax
	rep stosl
9:	ret
"Mesh8.Ring":                         /* the rows under the picture (the samples of the sound) from the copy to the screen of the program; Screen.Show does it with the picture */
	movabsq	$0x8040000000, %rdx
	movabsq	$fb_copy, %rsi
	movq	(%rsi), %rsi
	testq	%rsi, %rsi
	jz	9f
	movl	8(%rdx), %eax
	subl	$fb_rows, %eax
	js	9f
	movl	4(%rdx), %ecx
	imulq	%rcx, %rax
	leaq	(%rsi,%rax,4), %rsi
	leaq	32(%rdx,%rax,4), %rdi
	imull	$fb_rows, %ecx
	shrl	$1, %ecx
	rep movsq
9:	ret
"Mesh8.Now":                          /* (x0 edi, y0 esi, x1 edx, y1 ecx, hide r8d): this part of the screen of the program is new; the kernel puts it on the glass at once.
                                      hide: without the arrow of the mouse. (An older kernel does not know this call: it sees the new number in a moment) */
	pushq	%rbx
	movl	%esi, %eax
	shll	$16, %eax
	orl	%edi, %eax
	movl	%eax, %ebx
	shll	$16, %ecx
	orl	%edx, %ecx
	pushq	%rcx
	pushq	%r8
	call	"Mesh8.Ring"
	popq	%r10
	popq	%rdx
	movl	%ebx, %esi
	movabsq	$0x8040000000, %rax
	incl	12(%rax)
	movl	$16, %edi
	movl	$11, %eax
	syscall
	popq	%rbx
	ret

/* Next(VAR a; i, n): a[i], and at once a[i] + n in its place, whoever else does the same */
"Mesh8.Next":                         /* rdi a, len, edx i, ecx n */
	movslq	%edx, %rdx
	movl	%ecx, %eax
	lock xaddl %eax, (%rdi,%rdx,4)
	ret

/* Turn8(VAR d; da, ds; s; sa, ss, n, db): n blocks of 8 x 8 side by side (from s[sa], a line every ss) turned (lines become columns): the first at d[da],
   a line every ds, the next ones db further. The steps may be below 0 */
"Mesh8.Turn8":                        /* rdi d, len, edx da, ecx ds, r8 s, r9d len; 8 sa, 16 ss, 24 n, 32 db */
	pushq	%rbx
	pushq	%rbp
	pushq	%r12
	pushq	%r13
	movslq	%edx, %rdx
	leaq	(%rdi,%rdx), %rbx
	movslq	%ecx, %r11
	movslq	40(%rsp), %rax
	leaq	(%r8,%rax), %rbp
	movslq	48(%rsp), %rax
	movl	56(%rsp), %r12d
	movslq	64(%rsp), %r13
1:	movq	%rbp, %rsi
	movq	%rbx, %rdx
	call	fm_turn
	addq	$8, %rbp
	addq	%r13, %rbx
	decl	%r12d
	jnz	1b
	popq	%r13
	popq	%r12
	popq	%rbp
	popq	%rbx
	ret

/* ---------- a piece of work for the second processor (Toor7-103) ----------
   TwinGo(p): p (a procedure without parameters that calls nothing of the system) begins there, on a stack of its own; 1 = it goes, else: there is no second one.
   TwinState(): 0 none, 1 it rests, 2 it works, 3 it fell. TwinStop: it stops where it is */
	.bss
	.balign	64
tn_s:	.skip	131072
tn_top:
tn_p:	.skip	8
	.text
	.globl	"Mesh8.TwinGo", "Mesh8.TwinState", "Mesh8.TwinStop"
"Mesh8.TwinGo":                       /* (p rdi) */
	movq	%rdi, tn_p(%rip)
	xorl	%esi, %esi
	leaq	tn_begin(%rip), %rdx
	leaq	tn_top(%rip), %r10
1:	xorl	%r8d, %r8d
	movl	$15, %edi
	movl	$14, %eax
	syscall
	ret
"Mesh8.TwinState":
	movl	$1, %esi
	xorl	%edx, %edx
	xorl	%r10d, %r10d
	jmp	1b
"Mesh8.TwinStop":
	movl	$2, %esi
	xorl	%edx, %edx
	xorl	%r10d, %r10d
	jmp	1b
tn_begin:
	call	*tn_p(%rip)
	movl	$5, %eax                           /* any call: it is done */
	syscall
1:	jmp	1b
/* Rows(VAR d; to; s; a, b, f, n): words d[to ..] := s[a + i] (128 - f) + s[b + i] f, i < n (rounded up to 8); "to" in INTEGERs */
"Mesh8.Rows":                         /* rdi d, esi, edx to, rcx s, r8d, r9d a, 8 b, 16 f, 24 n */
	movslq	%edx, %rdx
	leaq	(%rdi,%rdx,4), %rdi
	movslq	%r9d, %r9
	movslq	8(%rsp), %r8
	addq	%rcx, %r9
	addq	%rcx, %r8
	movl	16(%rsp), %eax
	movl	24(%rsp), %edx
	movd	%eax, %xmm5
	pshuflw	$0, %xmm5, %xmm5
	punpcklqdq %xmm5, %xmm5
	negl	%eax
	addl	$128, %eax
	movd	%eax, %xmm4
	pshuflw	$0, %xmm4, %xmm4
	punpcklqdq %xmm4, %xmm4
	pxor	%xmm7, %xmm7
	xorl	%eax, %eax
1:	movq	(%r9,%rax), %xmm0
	movq	(%r8,%rax), %xmm1
	punpcklbw %xmm7, %xmm0
	punpcklbw %xmm7, %xmm1
	pmullw	%xmm4, %xmm0
	pmullw	%xmm5, %xmm1
	paddw	%xmm1, %xmm0
	movdqu	%xmm0, (%rdi,%rax,2)
	addq	$8, %rax
	cmpl	%edx, %eax
	jl	1b
	ret

/* Tint(at; t; n): n points of the screen at canvas[at ..], from the lines in t. t, in INTEGERs:
   0 words: 8 of each: the lowest light, its factor, the factors red of V, green of U, green of V, blue of U; 24 .. 31 nothing;
   32: the light, 1080: U, 1624: V (words, 7 bits after the point); 2168: for each point, where in the light (bytes); 4216: the two weights;
   6264: for each two points, where in the colours; 7288: their weights */
"Mesh8.Tint":                         /* edi at, rsi t, edx, ecx n */
	movl	%ecx, %r9d
	movq	%rsi, %rcx
	movslq	%edi, %rdx
	movq	cv_p(%rip), %rdi
	leaq	(%rdi,%rdx,4), %rdi
	pushq	%rbx
	pushq	%rbp
	leaq	32*4(%rcx), %r10                   /* the light */
	leaq	1080*4(%rcx), %r11                 /* U */
	leaq	1624*4(%rcx), %rbp                 /* V */
	pxor	%xmm15, %xmm15
	movdqu	(%rcx), %xmm8
	movdqu	16(%rcx), %xmm9
	movdqu	32(%rcx), %xmm10
	movdqu	48(%rcx), %xmm11
	movdqu	64(%rcx), %xmm12
	movdqu	80(%rcx), %xmm13
	pcmpeqw	%xmm14, %xmm14
	psrlw	$15, %xmm14
	psllw	$7, %xmm14                         /* 128 */
	xorl	%esi, %esi
1:	movslq	2168*4(%rcx,%rsi,4), %rax          /* the light of 8 points */
	movslq	2168*4+4(%rcx,%rsi,4), %rdx
	movslq	2168*4+8(%rcx,%rsi,4), %r8
	movslq	2168*4+12(%rcx,%rsi,4), %rbx
	movd	(%r10,%rax), %xmm0
	movd	(%r10,%rdx), %xmm1
	movd	(%r10,%r8), %xmm2
	movd	(%r10,%rbx), %xmm3
	punpckldq %xmm1, %xmm0
	punpckldq %xmm3, %xmm2
	punpcklqdq %xmm2, %xmm0
	movdqu	4216*4(%rcx,%rsi,4), %xmm1
	pmaddwd	%xmm1, %xmm0
	psrld	$14, %xmm0
	movslq	2168*4+16(%rcx,%rsi,4), %rax
	movslq	2168*4+20(%rcx,%rsi,4), %rdx
	movslq	2168*4+24(%rcx,%rsi,4), %r8
	movslq	2168*4+28(%rcx,%rsi,4), %rbx
	movd	(%r10,%rax), %xmm4
	movd	(%r10,%rdx), %xmm1
	movd	(%r10,%r8), %xmm2
	movd	(%r10,%rbx), %xmm3
	punpckldq %xmm1, %xmm4
	punpckldq %xmm3, %xmm2
	punpcklqdq %xmm2, %xmm4
	movdqu	4216*4+16(%rcx,%rsi,4), %xmm1
	pmaddwd	%xmm1, %xmm4
	psrld	$14, %xmm4
	packssdw %xmm4, %xmm0
	psubw	%xmm8, %xmm0
	psllw	$7, %xmm0
	pmulhw	%xmm9, %xmm0                       /* 5 bits after the point */
	paddw	fm_16(%rip), %xmm0
	movslq	6264*4(%rcx,%rsi,2), %rax          /* the colours of 4 pairs */
	movslq	6264*4+4(%rcx,%rsi,2), %rdx
	movslq	6264*4+8(%rcx,%rsi,2), %r8
	movslq	6264*4+12(%rcx,%rsi,2), %rbx
	movd	(%r11,%rax), %xmm4
	movd	(%r11,%rdx), %xmm1
	movd	(%r11,%r8), %xmm2
	movd	(%r11,%rbx), %xmm3
	punpckldq %xmm1, %xmm4
	punpckldq %xmm3, %xmm2
	punpcklqdq %xmm2, %xmm4
	movd	(%rbp,%rax), %xmm5
	movd	(%rbp,%rdx), %xmm1
	movd	(%rbp,%r8), %xmm2
	movd	(%rbp,%rbx), %xmm3
	punpckldq %xmm1, %xmm5
	punpckldq %xmm3, %xmm2
	punpcklqdq %xmm2, %xmm5
	movdqu	7288*4(%rcx,%rsi,2), %xmm1
	pmaddwd	%xmm1, %xmm4
	pmaddwd	%xmm1, %xmm5
	psrld	$14, %xmm4
	psrld	$14, %xmm5
	packssdw %xmm4, %xmm4
	packssdw %xmm5, %xmm5
	punpcklwd %xmm4, %xmm4                     /* every one for two points */
	punpcklwd %xmm5, %xmm5
	psubw	%xmm14, %xmm4
	psubw	%xmm14, %xmm5
	psllw	$8, %xmm4
	psllw	$8, %xmm5
	movdqa	%xmm5, %xmm1                       /* red */
	pmulhw	%xmm10, %xmm1
	paddw	%xmm0, %xmm1
	psraw	$5, %xmm1
	movdqa	%xmm4, %xmm2                       /* green */
	pmulhw	%xmm11, %xmm2
	pmulhw	%xmm12, %xmm5
	paddw	%xmm0, %xmm2
	paddw	%xmm5, %xmm2
	psraw	$5, %xmm2
	pmulhw	%xmm13, %xmm4                      /* blue */
	paddw	%xmm0, %xmm4
	psraw	$5, %xmm4
	packuswb %xmm1, %xmm1
	packuswb %xmm2, %xmm2
	packuswb %xmm4, %xmm4
	punpcklbw %xmm2, %xmm4
	punpcklbw %xmm15, %xmm1
	movdqa	%xmm4, %xmm3
	punpcklwd %xmm1, %xmm4
	punpckhwd %xmm1, %xmm3
	leal	8(%rsi), %eax
	cmpl	%r9d, %eax
	jg	3f
	movdqu	%xmm4, (%rdi,%rsi,4)
	movdqu	%xmm3, 16(%rdi,%rsi,4)
	addq	$8, %rsi
	cmpl	%r9d, %esi
	jl	1b
	jmp	5f
3:	movl	%r9d, %eax                         /* the last ones, less than 8 */
	subl	%esi, %eax
	leaq	(%rdi,%rsi,4), %rdx
	cmpl	$4, %eax
	jl	4f
	movdqu	%xmm4, (%rdx)
	addq	$16, %rdx
	movdqa	%xmm3, %xmm4
	subl	$4, %eax
4:	testl	%eax, %eax
	jle	5f
	movd	%xmm4, (%rdx)
	psrldq	$4, %xmm4
	addq	$4, %rdx
	decl	%eax
	jmp	4b
5:
	popq	%rbp
	popq	%rbx
	ret


/* ---- Toor7-101: files that are written, renamed, taken away; how much room there is; a word for the kernel; SHA-256 ---- */
	.globl	"Mesh8.Bytes"
	.globl	"Mesh8.Info", "Mesh8.Create", "Mesh8.Append", "Mesh8.Store", "Mesh8.Rename", "Mesh8.Delete", "Mesh8.Room", "Mesh8.OnDisk", "Mesh8.Word", "Mesh8.Disk"
"Mesh8.Info":                         /* (name ptr rdi, len esi): size * 2 (+ 1: a folder), -1 */
	movq	%rdi, %rsi
	xorl	%edi, %edi
	movl	$14, %eax
	syscall
	cmpq	$0x7ffffffe, %rax                  /* over 1 GB: "very big" */
	jle	1f
	andl	$1, %eax
	orl	$0x7ffffffe, %eax
1:	ret
"Mesh8.Bytes":                        /* (name ptr rdi, len esi): the size of a file, -1: no such file, or a folder, or over 2 GB */
	movq	%rdi, %rsi
	xorl	%edi, %edi
	movl	$14, %eax
	syscall
	testq	%rax, %rax
	js	8f
	testb	$1, %al
	jnz	8f
	shrq	$1, %rax
	cmpq	$0x7fffffff, %rax
	ja	8f
	ret
8:	movl	$-1, %eax
	ret
"Mesh8.Create":                       /* (name ptr rdi, len esi) */
	movl	$1, %edx
	jmp	1f
"Mesh8.Append":
	movl	$2, %edx
1:	movq	%rdi, %rsi
	movl	$6, %edi
	movl	$14, %eax
	syscall
	ret
"Mesh8.Store":                        /* (h edi, b ptr rsi, len edx, at ecx, n r8d): how many went */
	testl	%ecx, %ecx
	js	8f
	subl	%ecx, %edx
	jle	8f
	cmpl	%edx, %r8d
	jle	1f
	movl	%edx, %r8d
1:	movslq	%edi, %rdi
	movslq	%ecx, %rcx
	addq	%rcx, %rsi
	movslq	%r8d, %rdx
	movl	$1, %eax
	syscall
	ret
8:	xorl	%eax, %eax
	ret
"Mesh8.Rename":                       /* (old ptr rdi, len esi, new ptr rdx, len ecx) */
	movq	%rdi, %rsi
	movq	%rdx, %r10
	xorl	%edx, %edx
	movl	$9, %edi
	jmp	2f
"Mesh8.Delete":                       /* (name ptr rdi, len esi) */
	movq	%rdi, %rsi
	movl	$5, %edi
2:	movl	$14, %eax
	syscall
	testq	%rax, %rax
	setns	%al
	movzbl	%al, %eax
	ret
"Mesh8.Room":                         /* KB free, -1: this kernel does not say it */
	movl	$12, %edi
	movl	$14, %eax
	syscall
	ret
"Mesh8.OnDisk":                       /* 1: the files are on the internal disk, 0: on the stick, -1: not said */
	movl	$13, %edi
	movl	$14, %eax
	syscall
	ret
"Mesh8.Disk":                         /* (k edi, name ptr rsi, len edx): how many MB; -1 */
	movb	$0, (%rsi)
	movq	%rsi, %r10
	movslq	%edx, %r8
	movslq	%edi, %rsi
	xorl	%edx, %edx
	movl	$14, %edi
	movl	$14, %eax
	syscall
	ret
"Mesh8.Word":                         /* (s ptr rdi, len esi): a word of the kernel, as typed on F1 */
	movslq	%esi, %rdx
	movq	%rdi, %rsi
	movl	$8, %edi
	movl	$15, %eax
	syscall
	ret

/* ---- Toor7-101: a second line of work (a coroutine, as Wirth's Modula-2 had): long work written straight, that rests now and then so that the
   screen and the sound go on. Side(k, p, s): p will run beside us as line k (0, 1), on the stack s; Turn(k): it goes on until it Rests or ends
   (0: it has ended); Rest: back to the one who called Turn. ---- */
	.bss
	.balign	16
side_sp:	.skip	16
side_main:	.skip	8
side_cur:	.skip	8                       /* k + 1; 0: nobody */
	.text
	.globl	"Mesh8.Side", "Mesh8.Turn", "Mesh8.Rest", "Mesh8.Quit"
"Mesh8.Side":                         /* (k edi, p rsi, s ptr rdx, len ecx) */
	andl	$1, %edi
	movslq	%ecx, %rcx
	leaq	(%rdx,%rcx), %rax
	andq	$-16, %rax
	leaq	9f(%rip), %rdx
	movq	%rdx, -16(%rax)                    /* where the first Turn arrives */
	movq	%rsi, -24(%rax)                    /* rbx = p; then rbp, r12 .. r15 */
	leaq	-64(%rax), %rax
	leaq	side_sp(%rip), %rdx
	movq	%rax, (%rdx,%rdi,8)
	ret
"Mesh8.Quit":                         /* (k edi): it will not go on */
	andl	$1, %edi
	leaq	side_sp(%rip), %rdx
	movq	$0, (%rdx,%rdi,8)
	ret
"Mesh8.Turn":                         /* (k edi): 1: it rested, 0: it has ended (or never began) */
	andl	$1, %edi
	leaq	side_sp(%rip), %rdx
	movq	(%rdx,%rdi,8), %rax
	testq	%rax, %rax
	jz	8f
	cmpq	$0, side_cur(%rip)                 /* not from within the other one */
	jne	7f
	pushq	%rbx
	pushq	%rbp
	pushq	%r12
	pushq	%r13
	pushq	%r14
	pushq	%r15
	movq	%rsp, side_main(%rip)
	incq	%rdi
	movq	%rdi, side_cur(%rip)
	movq	%rax, %rsp
	jmp	6f
"Mesh8.Rest":
	movq	side_cur(%rip), %rdi
	testq	%rdi, %rdi
	jz	8f
	pushq	%rbx
	pushq	%rbp
	pushq	%r12
	pushq	%r13
	pushq	%r14
	pushq	%r15
	leaq	side_sp(%rip), %rdx
	movq	%rsp, -8(%rdx,%rdi,8)
	movq	$0, side_cur(%rip)
	movq	side_main(%rip), %rsp
6:	popq	%r15
	popq	%r14
	popq	%r13
	popq	%r12
	popq	%rbp
	popq	%rbx
7:	movl	$1, %eax
	ret
8:	xorl	%eax, %eax
	ret
9:	subq	$8, %rsp                           /* the side begins: rbx = p */
	callq	*%rbx
	movq	side_cur(%rip), %rdi
	leaq	side_sp(%rip), %rdx
	movq	$0, -8(%rdx,%rdi,8)                /* it has ended */
	movq	$0, side_cur(%rip)
	movq	side_main(%rip), %rsp
	popq	%r15
	popq	%r14
	popq	%r13
	popq	%r12
	popq	%rbp
	popq	%rbx
	xorl	%eax, %eax
	ret

/* SHA-256 (FIPS 180-4): n blocks of 64 bytes, b[at ..], into the state h[0 .. 7]. Nothing is checked here (see Sum1.Mod) */
	.section .rodata
	.balign	16
sha_k:	.long	0x428a2f98,0x71374491,0xb5c0fbcf,0xe9b5dba5,0x3956c25b,0x59f111f1,0x923f82a4,0xab1c5ed5
	.long	0xd807aa98,0x12835b01,0x243185be,0x550c7dc3,0x72be5d74,0x80deb1fe,0x9bdc06a7,0xc19bf174
	.long	0xe49b69c1,0xefbe4786,0x0fc19dc6,0x240ca1cc,0x2de92c6f,0x4a7484aa,0x5cb0a9dc,0x76f988da
	.long	0x983e5152,0xa831c66d,0xb00327c8,0xbf597fc7,0xc6e00bf3,0xd5a79147,0x06ca6351,0x14292967
	.long	0x27b70a85,0x2e1b2138,0x4d2c6dfc,0x53380d13,0x650a7354,0x766a0abb,0x81c2c92e,0x92722c85
	.long	0xa2bfe8a1,0xa81a664b,0xc24b8b70,0xc76c51a3,0xd192e819,0xd6990624,0xf40e3585,0x106aa070
	.long	0x19a4c116,0x1e376c08,0x2748774c,0x34b0bcb5,0x391c0cb3,0x4ed8aa4a,0x5b9cca4f,0x682e6ff3
	.long	0x748f82ee,0x78a5636f,0x84c87814,0x8cc70208,0x90befffa,0xa4506ceb,0xbef9a3f7,0xc67178f2
	.text
	.globl	"Mesh8.Blocks"
"Mesh8.Blocks":                       /* (h ptr rdi, len esi, b ptr rdx, len ecx, at r8d, n r9d) */
	testl	%r9d, %r9d
	jle	9f
	pushq	%rbx
	pushq	%rbp
	pushq	%r12
	pushq	%r13
	pushq	%r14
	pushq	%r15
	subq	$280, %rsp                         /* w[0..63], h at 256, b at 264, n at 272 */
	movslq	%r8d, %r8
	addq	%r8, %rdx
	movq	%rdi, 256(%rsp)
	movq	%rdx, 264(%rsp)
	movl	%r9d, 272(%rsp)
1:	movq	264(%rsp), %rsi
	xorl	%ecx, %ecx
2:	movl	(%rsi,%rcx,4), %eax
	bswapl	%eax
	movl	%eax, (%rsp,%rcx,4)
	incl	%ecx
	cmpl	$16, %ecx
	jl	2b
3:	movl	-60(%rsp,%rcx,4), %eax             /* w[i - 15] */
	movl	%eax, %edx
	movl	%eax, %ebx
	rorl	$7, %eax
	rorl	$18, %edx
	shrl	$3, %ebx
	xorl	%edx, %eax
	xorl	%ebx, %eax
	movl	-8(%rsp,%rcx,4), %edx              /* w[i - 2] */
	movl	%edx, %ebx
	movl	%edx, %ebp
	rorl	$17, %edx
	rorl	$19, %ebx
	shrl	$10, %ebp
	xorl	%ebx, %edx
	xorl	%ebp, %edx
	addl	%edx, %eax
	addl	-64(%rsp,%rcx,4), %eax
	addl	-28(%rsp,%rcx,4), %eax
	movl	%eax, (%rsp,%rcx,4)
	incl	%ecx
	cmpl	$64, %ecx
	jl	3b
	movq	256(%rsp), %rdi
	movl	(%rdi), %r8d
	movl	4(%rdi), %r9d
	movl	8(%rdi), %r10d
	movl	12(%rdi), %r11d
	movl	16(%rdi), %r12d
	movl	20(%rdi), %r13d
	movl	24(%rdi), %r14d
	movl	28(%rdi), %r15d
	xorl	%ecx, %ecx
	leaq	sha_k(%rip), %rsi
4:	movl	%r12d, %eax                        /* S1(e) */
	movl	%r12d, %edx
	rorl	$6, %eax
	rorl	$11, %edx
	xorl	%edx, %eax
	rorl	$14, %edx
	xorl	%edx, %eax
	movl	%r13d, %edx                        /* ch = ((f ^ g) & e) ^ g */
	xorl	%r14d, %edx
	andl	%r12d, %edx
	xorl	%r14d, %edx
	addl	%edx, %eax
	addl	%r15d, %eax
	addl	(%rsi,%rcx,4), %eax
	addl	(%rsp,%rcx,4), %eax                /* t1 */
	movl	%r8d, %edx                         /* S0(a) */
	movl	%r8d, %ebx
	rorl	$2, %edx
	rorl	$13, %ebx
	xorl	%ebx, %edx
	rorl	$9, %ebx
	xorl	%ebx, %edx
	movl	%r8d, %ebx                         /* maj = ((a | b) & c) | (a & b) */
	movl	%r8d, %ebp
	orl	%r9d, %ebx
	andl	%r9d, %ebp
	andl	%r10d, %ebx
	orl	%ebp, %ebx
	addl	%ebx, %edx                         /* t2 */
	movl	%r14d, %r15d
	movl	%r13d, %r14d
	movl	%r12d, %r13d
	leal	(%r11,%rax), %r12d
	movl	%r10d, %r11d
	movl	%r9d, %r10d
	movl	%r8d, %r9d
	leal	(%rax,%rdx), %r8d
	incl	%ecx
	cmpl	$64, %ecx
	jl	4b
	movq	256(%rsp), %rdi
	addl	%r8d, (%rdi)
	addl	%r9d, 4(%rdi)
	addl	%r10d, 8(%rdi)
	addl	%r11d, 12(%rdi)
	addl	%r12d, 16(%rdi)
	addl	%r13d, 20(%rdi)
	addl	%r14d, 24(%rdi)
	addl	%r15d, 28(%rdi)
	addq	$64, 264(%rsp)
	decl	272(%rsp)
	jnz	1b
	addq	$280, %rsp
	popq	%r15
	popq	%r14
	popq	%r13
	popq	%r12
	popq	%rbp
	popq	%rbx
9:	ret

/* ---- Toor7-99: the picture of the program, many points at once: into the copy that Screen.Show brings on the screen (fb_copy, from rtu1.s);
   its width and height are at 4 and 8 in .fb ---- */
	.weak	fb_copy
	.globl	"Mesh8.Paint", "Mesh8.Wash", "Mesh8.Dab", "Mesh8.Clean", "Mesh8.Tri", fb_rows
	.set	fb_rows, 20                        /* rows under the picture, for the samples of the sound; the kernel does not show them */
"Mesh8.Paint":                        /* (p rdi, len esi, n edx) */
	cmpl	%esi, %edx
	jle	1f
	movl	%esi, %edx
1:	movabsq	$0x8040000000, %rax
	movl	4(%rax), %ecx
	imull	8(%rax), %ecx
	cmpl	%ecx, %edx
	jle	2f
	movl	%ecx, %edx
2:	testl	%edx, %edx
	jle	9f
	movq	%rdi, %rsi
	movabsq	$fb_copy, %rax
	movq	(%rax), %rdi
	testq	%rdi, %rdi
	jz	9f
	movl	%edx, %ecx
	shrl	$1, %ecx
	rep movsq
	testl	$1, %edx
	jz	9f
	movsl
9:	ret
"Mesh8.Wash":                         /* (p rdi, len esi, n edx, v ecx) */
	cmpl	%esi, %edx
	jle	1f
	movl	%esi, %edx
1:	testl	%edx, %edx
	jle	9f
	movl	%ecx, %eax
	movl	%edx, %ecx
	rep stosl
9:	ret
"Mesh8.Dab":                          /* (x edi, y esi, w edx, h ecx, g r8, len r9d, at 8(rsp), c 16(rsp)) */
	pushq	%rbx
	pushq	%rbp
	pushq	%r12
	pushq	%r13
	pushq	%r14
	pushq	%r15
	movslq	56(%rsp), %rax                     /* at */
	movl	%edx, %ebx
	imull	%ecx, %ebx
	addl	%eax, %ebx
	cmpl	%r9d, %ebx
	ja	9f
	addq	%rax, %r8                          /* the sign */
	movabsq	$0x8040000000, %r9
	movl	4(%r9), %r10d                      /* the picture: width, height */
	movl	8(%r9), %r11d
	movabsq	$fb_copy, %r9
	movq	(%r9), %r9
	testq	%r9, %r9
	jz	9f
	movl	64(%rsp), %r12d                    /* the colour */
	xorl	%r13d, %r13d                       /* the row of the sign */
1:	cmpl	%ecx, %r13d
	jge	9f
	leal	(%rsi,%r13), %eax
	cmpl	%r11d, %eax                        /* outside, above or below (below zero is large) */
	jae	8f
	imull	%r10d, %eax
	movslq	%eax, %rax
	leaq	(%r9,%rax,4), %r14                 /* the row of the picture */
	xorl	%r15d, %r15d
2:	cmpl	%edx, %r15d
	jge	8f
	movzbl	(%r8,%r15), %ebp                   /* how much ink */
	testl	%ebp, %ebp
	jz	7f
	leal	(%rdi,%r15), %eax
	cmpl	%r10d, %eax
	jae	7f
	cmpl	$255, %ebp
	jne	3f
	movl	%r12d, (%r14,%rax,4)
	jmp	7f
3:	pushq	%rcx
	pushq	%rdx
	pushq	%rsi
	leaq	(%r14,%rax,4), %rsi
	movl	%ebp, %ecx                         /* 0..255 -> 0..256 */
	shrl	$7, %ecx
	addl	%ecx, %ebp
	movl	$256, %ecx
	subl	%ebp, %ecx
	movl	(%rsi), %eax                       /* red and blue together, then green */
	movl	%eax, %ebx
	andl	$0xFF00FF, %eax
	andl	$0x00FF00, %ebx
	imull	%ecx, %eax
	imull	%ecx, %ebx
	movl	%r12d, %edx
	andl	$0xFF00FF, %edx
	imull	%ebp, %edx
	addl	%edx, %eax
	movl	%r12d, %edx
	andl	$0x00FF00, %edx
	imull	%ebp, %edx
	addl	%edx, %ebx
	shrl	$8, %eax
	shrl	$8, %ebx
	andl	$0xFF00FF, %eax
	andl	$0x00FF00, %ebx
	orl	%ebx, %eax
	movl	%eax, (%rsi)
	popq	%rsi
	popq	%rdx
	popq	%rcx
7:	incl	%r15d
	jmp	2b
8:	movslq	%edx, %rax
	addq	%rax, %r8
	incl	%r13d
	jmp	1b
9:	popq	%r15
	popq	%r14
	popq	%r13
	popq	%r12
	popq	%rbp
	popq	%rbx
	ret
"Mesh8.Clean":                        /* (p rdi, len esi, at edx, n ecx): p[at .. at + n) := 0 */
	testl	%edx, %edx
	js	9f
	subl	%edx, %esi                         /* the room after "at" */
	jle	9f
	cmpl	%esi, %ecx
	jle	1f
	movl	%esi, %ecx
1:	testl	%ecx, %ecx
	jle	9f
	leaq	(%rdi,%rdx,4), %rdi
	xorl	%eax, %eax
	rep stosl
9:	ret
/* A triangle with depth. t = w0 w1 w2 z at the first point, then how much they grow at x + 1, then at y + 1 (12 REALs); k = xa xb ya yb (the box),
   the width of a row, the colour. A point is inside when no w is below 0; it is drawn if its z is larger than the one that is there.
   In whole numbers: w in parts of 2^-32, z in parts of 2^-24. */
	.section .rodata
	.align	8
w32:	.double	4294967296.0
z24:	.double	16777216.0
	.text
"Mesh8.Tri":                          /* (z rdi, len esi, p rdx, len ecx, t r8, len r9d, k 8(rsp), len 16(rsp)) */
	pushq	%rbx
	pushq	%rbp
	pushq	%r12
	pushq	%r13
	pushq	%r14
	pushq	%r15
	subq	$136, %rsp
	movq	192(%rsp), %rax                    /* k */
	movl	12(%rax), %r9d                     /* yb: the last point has to be in both */
	imull	16(%rax), %r9d
	addl	4(%rax), %r9d
	cmpl	%esi, %r9d
	jae	9f
	cmpl	%ecx, %r9d
	jae	9f
	movl	(%rax), %r9d
	orl	8(%rax), %r9d
	js	9f
	movl	8(%rax), %r9d                      /* the first point */
	imull	16(%rax), %r9d
	addl	(%rax), %r9d
	movslq	%r9d, %r9
	leaq	(%rdi,%r9,4), %rdi
	leaq	(%rdx,%r9,4), %rsi
	movq	%rdi, 80(%rsp)
	movq	%rsi, 88(%rsp)
	movslq	16(%rax), %r9
	shlq	$2, %r9
	movq	%r9, 72(%rsp)
	movl	12(%rax), %r9d
	subl	8(%rax), %r9d
	incl	%r9d
	movl	%r9d, 64(%rsp)                     /* how many rows */
	movl	4(%rax), %r9d
	subl	(%rax), %r9d
	incl	%r9d
	movl	%r9d, 68(%rsp)                     /* how many points in one */
	movl	20(%rax), %r9d
	movl	%r9d, 96(%rsp)                     /* the colour */
	movabsq	$w32, %rax
	movsd	(%rax), %xmm2
	movabsq	$z24, %rax
	movsd	(%rax), %xmm3
	xorl	%ecx, %ecx
0:	movsd	(%r8,%rcx,8), %xmm0                /* the start and the steps at y + 1 in the frame, the steps at x + 1 in r12 .. r15 */
	movl	%ecx, %eax
	andl	$3, %eax
	cmpl	$3, %eax
	je	1f
	mulsd	%xmm2, %xmm0
	jmp	2f
1:	mulsd	%xmm3, %xmm0
2:	cvttsd2si %xmm0, %rax
	movq	%rax, 104(%rsp)
	cmpl	$4, %ecx
	jl	3f
	cmpl	$8, %ecx
	jge	4f
	movq	%r13, %r12                         /* x + 1: they move one place each */
	movq	%r14, %r13
	movq	%r15, %r14
	movq	%rax, %r15
	jmp	5f
3:	movq	%rax, (%rsp,%rcx,8)
	jmp	5f
4:	movq	%rax, -32(%rsp,%rcx,8)
5:	incl	%ecx
	cmpl	$12, %ecx
	jl	0b
	movl	96(%rsp), %r11d
1:	decl	64(%rsp)
	js	9f
	movq	(%rsp), %rax                       /* w0 w1 w2 z */
	movq	8(%rsp), %rbx
	movq	16(%rsp), %rbp
	movq	24(%rsp), %r8
	movl	68(%rsp), %ecx
	xorl	%r9d, %r9d
2:	decl	%ecx                               /* before the triangle */
	js	7f
	movq	%rax, %rdx
	orq	%rbx, %rdx
	orq	%rbp, %rdx
	jns	4f
	addq	%r12, %rax
	addq	%r13, %rbx
	addq	%r14, %rbp
	addq	%r15, %r8
	incq	%r9
	jmp	2b
3:	decl	%ecx                               /* in it; at the first point after it the row is over */
	js	7f
	movq	%rax, %rdx
	orq	%rbx, %rdx
	orq	%rbp, %rdx
	js	7f
4:	movq	%r8, %rdx
	sarq	$24, %rdx
	cmpl	(%rdi,%r9,4), %edx
	jle	5f
	movl	%edx, (%rdi,%r9,4)
	movl	%r11d, (%rsi,%r9,4)
5:	addq	%r12, %rax
	addq	%r13, %rbx
	addq	%r14, %rbp
	addq	%r15, %r8
	incq	%r9
	jmp	3b
7:	movq	32(%rsp), %rax                     /* the next row */
	addq	%rax, (%rsp)
	movq	40(%rsp), %rax
	addq	%rax, 8(%rsp)
	movq	48(%rsp), %rax
	addq	%rax, 16(%rsp)
	movq	56(%rsp), %rax
	addq	%rax, 24(%rsp)
	addq	72(%rsp), %rdi
	addq	72(%rsp), %rsi
	jmp	1b
9:	addq	$136, %rsp
	popq	%r15
	popq	%r14
	popq	%r13
	popq	%r12
	popq	%rbp
	popq	%rbx
	ret
