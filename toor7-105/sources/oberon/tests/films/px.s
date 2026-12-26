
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
