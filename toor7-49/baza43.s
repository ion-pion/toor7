/* ===================== metal43: bucatile din runtime rescrise in assembly =====================
   memcpy, punerea cadrului pe ecran (pe_ecran43) si asteptarea cu TSC (asteapta43) - inainte erau
   in runtime-ul metal17 (C), legate de GL, sunet si retea, pe care Tor7 nu le foloseste.
   Pion & Claude, 10.12.2026 */
	.text
	.globl	memcpy43
memcpy43:                                  /* memcpy(d, s, n): rdi, rsi, rdx */
	movq	%rdi, %rax
	movq	%rdx, %rcx
	shrq	$3, %rcx
	rep movsq
	movq	%rdx, %rcx
	andq	$7, %rcx
	rep movsb
	ret

	.globl	pe_ecran43
pe_ecran43:                                /* cadrul (lat x ina, 4 octeti) de la rdi pe ecran, rand cu rand */
	pushq	%rbx
	movq	lfb(%rip), %r8
	testq	%r8, %r8
	jz	3f
	movl	ina(%rip), %r9d                    /* randuri */
	movslq	pas(%rip), %r10
	shlq	$2, %r10                           /* pasul ecranului, in octeti */
	movl	lat(%rip), %r11d
	movl	rosu_jos(%rip), %ebx
1:	testl	%r9d, %r9d
	jz	3f
	movq	%r8, %rdx                          /* inceputul randului pe ecran */
	movl	%r11d, %ecx
2:	movl	(%rdi), %eax
	testl	%ebx, %ebx
	jz	4f
	bswapl	%eax                               /* rosu jos: 00RRGGBB -> 00BBGGRR */
	rorl	$8, %eax
4:	movl	%eax, (%rdx)
	addq	$4, %rdi
	addq	$4, %rdx
	decl	%ecx
	jnz	2b
	addq	%r10, %r8
	decl	%r9d
	jmp	1b
3:	popq	%rbx
	ret

	.globl	asteapta43
asteapta43:                                /* asteapta edi microsecunde, cu TSC (fara planificator) */
	rdtsc
	shlq	$32, %rdx
	orq	%rdx, %rax
	movq	%rax, %r8
	movl	%edi, %eax
	movq	tsc_ms(%rip), %rcx
	testq	%rcx, %rcx
	jnz	1f
	movq	$1000000, %rcx                     /* TSC necunoscut: ~1 GHz */
1:	mulq	%rcx
	movq	$1000, %rcx
	divq	%rcx
	addq	%rax, %r8                          /* tinta */
2:	pause
	rdtsc
	shlq	$32, %rdx
	orq	%rdx, %rax
	cmpq	%r8, %rax
	jb	2b
	xorl	%eax, %eax
	ret
