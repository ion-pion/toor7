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
