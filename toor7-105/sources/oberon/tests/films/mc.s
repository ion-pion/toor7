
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
