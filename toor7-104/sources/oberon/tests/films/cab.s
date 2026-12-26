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
