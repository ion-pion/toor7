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

