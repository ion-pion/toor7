/* ---- Toor7-100: the fast parts of the films (AvcP1, Movie1), 8 and 16 points at once (SSE2). Nothing is checked here: the Oberon that calls them
   keeps the places inside its arrays. An open array comes as address + length. ---- */
	.section .rodata
	.balign	16
fm_16:	.word	16, 16, 16, 16, 16, 16, 16, 16
fm_32:	.word	32, 32, 32, 32, 32, 32, 32, 32
fm_4:	.word	4, 4, 4, 4, 4, 4, 4, 4
fm_1b:	.byte	1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1
	.text
	.globl	"Mesh8.Half", "Mesh8.Join", "Mesh8.Eighth", "Mesh8.Soft", "Mesh8.Rows", "Mesh8.Tint"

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

/* Half(VAR d; da; s; sa, ss, w, h, kind): the points between: kind 0 with the next one, 1 with the one below, 2 the middle of four. d has 16 a line */
"Mesh8.Half":                         /* rdi d, esi, edx da, rcx s, r8d, r9d sa, 8 ss, 16 w, 24 h, 32 kind */
	movslq	%edx, %rdx
	addq	%rdx, %rdi
	movslq	%r9d, %r9
	addq	%r9, %rcx
	movslq	8(%rsp), %r8
	movl	16(%rsp), %r10d
	movl	24(%rsp), %r11d
	movl	32(%rsp), %eax
	pxor	%xmm7, %xmm7
	movdqa	fm_16(%rip), %xmm6
	cmpl	$1, %eax
	je	3f
	ja	5f
1:	movq	%rcx, %rsi                         /* across: a column of 8 points */
	movq	%rdi, %rdx
	movl	%r11d, %eax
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
	addq	$16, %rdx
	decl	%eax
	jnz	2b
	addq	$8, %rcx
	addq	$8, %rdi
	subl	$8, %r10d
	jg	1b
	ret
3:	movq	%rcx, %rsi                         /* down */
	subq	%r8, %rsi
	subq	%r8, %rsi
	leaq	(%rsi,%r8,2), %r9
	addq	%r8, %r9                           /* r9 = three lines below rsi */
	movq	%rdi, %rdx
	movl	%r11d, %eax
4:	movq	(%rsi), %xmm0
	movq	(%r9,%r8,2), %xmm1
	movq	(%rsi,%r8), %xmm2
	movq	(%r9,%r8), %xmm3
	movq	(%rsi,%r8,2), %xmm4
	movq	(%r9), %xmm5
	WORDS
	SIX
	paddw	%xmm6, %xmm0
	psraw	$5, %xmm0
	packuswb %xmm0, %xmm0
	movq	%xmm0, (%rdx)
	addq	%r8, %rsi
	addq	%r8, %r9
	addq	$16, %rdx
	decl	%eax
	jnz	4b
	addq	$8, %rcx
	addq	$8, %rdi
	subl	$8, %r10d
	jg	3b
	ret
5:	subq	$360, %rsp                         /* the middle: first across (21 lines of 8 words at most), then down */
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
8:	movdqu	(%rsi), %xmm0                      /* ((a - b) / 4 - b + c) / 4 + c = (a - 5 b + 20 c) / 16, rounded down at every step */
	movdqu	80(%rsi), %xmm1
	movdqu	16(%rsi), %xmm2
	movdqu	64(%rsi), %xmm3
	movdqu	32(%rsi), %xmm4
	movdqu	48(%rsi), %xmm5
	paddw	%xmm1, %xmm0
	paddw	%xmm3, %xmm2
	paddw	%xmm5, %xmm4
	psubw	%xmm2, %xmm0
	psraw	$2, %xmm0
	psubw	%xmm2, %xmm0
	paddsw	%xmm4, %xmm0
	psraw	$2, %xmm0
	paddw	%xmm4, %xmm0
	paddw	%xmm6, %xmm0
	psraw	$6, %xmm0
	packuswb %xmm0, %xmm0
	movq	%xmm0, (%rdx)
	addq	$16, %rsi
	addq	$16, %rdx
	decl	%eax
	jnz	8b
	addq	$8, %rcx
	addq	$8, %rdi
	subl	$8, %r10d
	jg	6b
	addq	$360, %rsp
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

/* Eighth(VAR d; da; s; sa, ss, w, h, fx, fy): the colours, between four points; d has 16 a line; w = 2, 4 or 8 */
"Mesh8.Eighth":                       /* rdi d, esi, edx da, rcx s, r8d, r9d sa, 8 ss, 16 w, 24 h, 32 fx, 40 fy */
	movslq	%edx, %rdx
	addq	%rdx, %rdi
	movslq	%r9d, %r9
	addq	%r9, %rcx
	movslq	8(%rsp), %r8
	movl	32(%rsp), %eax
	movl	40(%rsp), %edx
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
	pxor	%xmm8, %xmm8
	movdqa	fm_32(%rip), %xmm9
	movl	16(%rsp), %eax
	movl	24(%rsp), %r10d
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
4:	addq	$16, %rdi
	decl	%r10d
	jnz	1b
	ret

/* 8 x 8 points turned: from rsi (a line every rax) to rdx (a line every r11) */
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

/* Soft(VAR y; at, a, l, al, be, tc, n): softens an edge (not the strong way). a: the step over the edge, l: along it (one of them is 1);
   tc: four limits of 8 bits, the first quarter lowest, -1 = leave it; n = 16: light, 8: a colour */
"Mesh8.Soft":                         /* rdi y, esi, edx at, ecx a, r8d l, r9d al, 8 be, 16 tc, 24 n */
	pushq	%rbx
	pushq	%rbp
	subq	$136, %rsp                         /* 8 lines of 16: the edge turned */
	movslq	%edx, %rdx
	addq	%rdx, %rdi
	movslq	%ecx, %rcx
	movslq	%r8d, %r8
	decl	%r9d
	movd	%r9d, %xmm7
	punpcklbw %xmm7, %xmm7
	pshuflw	$0, %xmm7, %xmm7
	punpcklqdq %xmm7, %xmm7
	movdqa	%xmm7, %xmm14                      /* al - 1 */
	movl	160(%rsp), %eax
	decl	%eax
	movd	%eax, %xmm8
	punpcklbw %xmm8, %xmm8
	pshuflw	$0, %xmm8, %xmm8
	punpcklqdq %xmm8, %xmm8                    /* be - 1 */
	movd	168(%rsp), %xmm6
	movl	176(%rsp), %ebx
	punpcklbw %xmm6, %xmm6
	cmpl	$16, %ebx
	jne	1f
	punpcklwd %xmm6, %xmm6
	jmp	2f
1:	pcmpeqb	%xmm0, %xmm0                       /* 8 points; the other 8 are left alone */
	punpcklqdq %xmm0, %xmm6
2:	movdqa	%xmm6, %xmm13
	movq	%rdi, %rbp
	cmpl	$1, %r8d
	je	3f
	leaq	-4(%rdi), %rsi                     /* an upright edge: turned first */
	movq	%r8, %rax
	movq	%rsp, %rdx
	movl	$16, %r11d
	call	fm_turn
	cmpl	$16, %ebx
	jne	21f
	leaq	-4(%rbp,%r8,8), %rsi
	movq	%r8, %rax
	leaq	8(%rsp), %rdx
	call	fm_turn
21:	leaq	64(%rsp), %rdi
	movl	$16, %ecx
3:	movq	%rdi, %rsi                         /* rsi = the line p2 */
	subq	%rcx, %rsi
	subq	%rcx, %rsi
	subq	%rcx, %rsi
	pxor	%xmm15, %xmm15
	movdqu	(%rsi,%rcx), %xmm1                 /* p1 */
	movdqu	(%rsi,%rcx,2), %xmm2               /* p0 */
	movdqu	(%rdi), %xmm3                      /* q0 */
	movdqu	(%rdi,%rcx), %xmm4                 /* q1 */
	movdqa	%xmm2, %xmm9                       /* which points: |p0 - q0| < al, |p1 - p0| < be, |q1 - q0| < be, tc >= 0 */
	psubusb	%xmm3, %xmm9
	movdqa	%xmm3, %xmm10
	psubusb	%xmm2, %xmm10
	por	%xmm10, %xmm9
	psubusb	%xmm14, %xmm9
	movdqa	%xmm1, %xmm10
	psubusb	%xmm2, %xmm10
	movdqa	%xmm2, %xmm11
	psubusb	%xmm1, %xmm11
	por	%xmm11, %xmm10
	psubusb	%xmm8, %xmm10
	por	%xmm10, %xmm9
	movdqa	%xmm4, %xmm10
	psubusb	%xmm3, %xmm10
	movdqa	%xmm3, %xmm11
	psubusb	%xmm4, %xmm11
	por	%xmm11, %xmm10
	psubusb	%xmm8, %xmm10
	por	%xmm10, %xmm9
	pcmpeqb	%xmm15, %xmm9
	movdqa	%xmm13, %xmm6
	pcmpeqb	%xmm10, %xmm10
	movdqa	%xmm6, %xmm11
	pcmpgtb	%xmm10, %xmm11
	pand	%xmm11, %xmm9
	pmovmskb %xmm9, %eax
	testl	%eax, %eax
	jz	9f                                 /* nothing to soften */
	pand	%xmm9, %xmm6
	cmpl	$16, %ebx
	jne	4f
	movdqu	(%rsi), %xmm0                      /* p2 */
	movdqu	(%rdi,%rcx,2), %xmm5               /* q2 */
	movdqa	%xmm0, %xmm10                      /* x10: |p2 - p0| < be */
	psubusb	%xmm2, %xmm10
	movdqa	%xmm2, %xmm11
	psubusb	%xmm0, %xmm11
	por	%xmm11, %xmm10
	psubusb	%xmm8, %xmm10
	pcmpeqb	%xmm15, %xmm10
	pand	%xmm9, %xmm10
	movdqa	%xmm5, %xmm11                      /* x11: |q2 - q0| < be */
	psubusb	%xmm3, %xmm11
	movdqa	%xmm3, %xmm12
	psubusb	%xmm5, %xmm12
	por	%xmm12, %xmm11
	psubusb	%xmm8, %xmm11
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
	pxor	%xmm15, %xmm15
	jmp	5f
4:	psubb	%xmm9, %xmm6                       /* a colour: tc + 1 */
5:	movdqa	%xmm3, %xmm0                       /* d := ((q0 - p0) 4 + p1 - q1 + 4) / 8, between -tc and tc; in words, low half */
	punpcklbw %xmm15, %xmm0
	movdqa	%xmm2, %xmm5
	punpcklbw %xmm15, %xmm5
	movdqa	%xmm0, %xmm7
	psubw	%xmm5, %xmm7
	psllw	$2, %xmm7
	movdqa	%xmm1, %xmm10
	punpcklbw %xmm15, %xmm10
	paddw	%xmm10, %xmm7
	movdqa	%xmm4, %xmm10
	punpcklbw %xmm15, %xmm10
	psubw	%xmm10, %xmm7
	paddw	fm_4(%rip), %xmm7
	psraw	$3, %xmm7
	movdqa	%xmm6, %xmm10
	punpcklbw %xmm15, %xmm10
	pminsw	%xmm10, %xmm7
	pxor	%xmm11, %xmm11
	psubw	%xmm10, %xmm11
	pmaxsw	%xmm11, %xmm7
	paddw	%xmm7, %xmm5                       /* p0, q0 of the low half */
	psubw	%xmm7, %xmm0
	punpckhbw %xmm15, %xmm3                    /* the high half */
	punpckhbw %xmm15, %xmm2
	punpckhbw %xmm15, %xmm1
	punpckhbw %xmm15, %xmm4
	punpckhbw %xmm15, %xmm6
	movdqa	%xmm3, %xmm7
	psubw	%xmm2, %xmm7
	psllw	$2, %xmm7
	paddw	%xmm1, %xmm7
	psubw	%xmm4, %xmm7
	paddw	fm_4(%rip), %xmm7
	psraw	$3, %xmm7
	pminsw	%xmm6, %xmm7
	pxor	%xmm11, %xmm11
	psubw	%xmm6, %xmm11
	pmaxsw	%xmm11, %xmm7
	paddw	%xmm7, %xmm2
	psubw	%xmm7, %xmm3
	packuswb %xmm2, %xmm5
	packuswb %xmm3, %xmm0
	movdqu	%xmm5, (%rsi,%rcx,2)
	movdqu	%xmm0, (%rdi)
	cmpl	$1, %r8d
	je	9f
	movq	%rsp, %rsi                         /* turned back */
	movl	$16, %eax
	leaq	-4(%rbp), %rdx
	movq	%r8, %r11
	call	fm_turn
	cmpl	$16, %ebx
	jne	9f
	leaq	8(%rsp), %rsi
	movl	$16, %eax
	leaq	-4(%rbp,%r8,8), %rdx
	movq	%r8, %r11
	call	fm_turn
9:	addq	$136, %rsp
	popq	%rbp
	popq	%rbx
	ret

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

/* Tint(VAR p; at; t; n): n points (a multiple of 8) of the screen at p[at ..], from the lines in t. t, in INTEGERs:
   0 words: 8 of each: the lowest light, its factor, the factors red of V, green of U, green of V, blue of U; 24 .. 31 nothing;
   32: the light, 1080: U, 1624: V (words, 7 bits after the point); 2168: for each point, where in the light (bytes); 4216: the two weights;
   6264: for each two points, where in the colours; 7288: their weights */
"Mesh8.Tint":                         /* rdi p, esi, edx at, rcx t, r8d, r9d n */
	movslq	%edx, %rdx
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
	movdqu	%xmm4, (%rdi,%rsi,4)
	movdqu	%xmm3, 16(%rdi,%rsi,4)
	addq	$8, %rsi
	cmpl	%r9d, %esi
	jl	1b
	popq	%rbp
	popq	%rbx
	ret

