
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
