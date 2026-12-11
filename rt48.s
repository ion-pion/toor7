/* ===================== metal48: runtime-ul nucleului, scris in assembly =====================
   Inlocuieste tot ce mai ramasese din runtime-ul metal17 (C compilat, venit din Pixipogo):
     metal_porneste  - mouse=, ecranul, fereastra pentru controlerul USB peste 4 GB
     video_porneste  - ecranul din harta multiboot (sau placa Bochs din QEMU)
     arg, fus        - valori de pe linia de pornire (nume=N, ora=+H:MM)
     irq_c           - intreruperile PS/2 (cozile rk / rm) si sfarsitul intreruperii (PIC)
     putchar17       - textul de la pornire: serial + litere 8x8 marite pe ecran, cat inca nu e ecranul grafic
     printf, vprintf17, puts, memset, strlen, strcpy
   Rutinele de intrerupere (irq_comun, irq_N) sunt cele de dinainte, mutate aici.
   Pion & Claude, 11.12.2026 */

	.text
/* ---- rutinele intreruperilor (neschimbate) ---- */
#include_irq

/* ---- memorie si siruri ---- */
	.globl	memset
memset:                                    /* (d, c, n) -> d */
	movq	%rdi, %r9
	movl	%esi, %eax
	movq	%rdx, %rcx
	rep stosb
	movq	%r9, %rax
	ret

	.globl	strlen
strlen:
	xorl	%eax, %eax
1:	cmpb	$0, (%rdi,%rax)
	je	2f
	incq	%rax
	jmp	1b
2:	ret

	.globl	strcpy
strcpy:                                    /* (d, s) -> d */
	movq	%rdi, %rax
	xorl	%ecx, %ecx
1:	movb	(%rsi,%rcx), %dl
	movb	%dl, (%rdi,%rcx)
	incq	%rcx
	testb	%dl, %dl
	jnz	1b
	ret

	.globl	metal_gata
	.globl	retea
metal_gata:
retea:
	ret

/* ---- intreruperile ---- */
	.globl	irq_c
irq_c:                                     /* rdi = vectorul */
	cmpq	$31, %rdi
	ja	1f
	movq	%rdi, %rsi                         /* o exceptie fara rutina proprie: oprim tot */
	leaq	exc48(%rip), %rdi
	xorl	%eax, %eax
	andq	$-16, %rsp
	call	printf
9:	cli
	hlt
	jmp	9b
1:	incl	nirq(%rip)
	cmpq	$33, %rdi                          /* IRQ1 tastatura, IRQ12 mouse */
	je	2f
	cmpq	$44, %rdi
	jne	5f
2:	movl	$4, %r8d                           /* cel mult 4 octeti deodata */
3:	inb	$0x64, %al
	testb	$1, %al
	jz	5f
	movb	%al, %cl
	inb	$0x60, %al
	testb	$0x20, %cl
	jnz	4f
	movzbl	rkw(%rip), %ecx                    /* tastatura */
	leaq	rk(%rip), %rdx
	movb	%al, (%rdx,%rcx)
	incb	rkw(%rip)
	jmp	6f
4:	movzbl	rmw(%rip), %ecx                    /* mouse: octetul si cand a venit (TSC) */
	leaq	rm(%rip), %rdx
	movb	%al, (%rdx,%rcx)
	movq	%rdi, %r9
	rdtsc
	shlq	$32, %rdx
	orq	%rdx, %rax
	movzbl	rmw(%rip), %ecx
	leaq	rmt(%rip), %rdx
	movq	%rax, (%rdx,%rcx,8)
	incb	rmw(%rip)
	movq	%r9, %rdi
6:	decl	%r8d
	jnz	3b
5:	cmpq	$40, %rdi
	jb	7f
	movb	$0x20, %al
	outb	%al, $0xA0
7:	movb	$0x20, %al
	outb	%al, $0x20
	ret

/* ---- linia de pornire ---- */
	.globl	arg
arg:                                       /* (nume, implicit): valoarea din "nume=N" (cu semn), sau implicit */
	movl	%esi, %eax
	movq	mb_info(%rip), %rcx
	testq	%rcx, %rcx
	jz	9f
	testb	$4, (%rcx)
	jz	9f
	movl	16(%rcx), %edx                     /* linia (adresa pe 32 de biti) */
	movq	%rdx, %r8                          /* inceputul liniei */
	xorl	%r10d, %r10d                       /* lungimea numelui */
1:	cmpb	$0, (%rdi,%r10)
	je	2f
	incq	%r10
	jmp	1b
2:	cmpb	$0, (%rdx)
	je	9f
	cmpq	%r8, %rdx                          /* la inceput sau dupa spatiu */
	je	3f
	cmpb	$' ', -1(%rdx)
	jne	8f
3:	xorl	%r9d, %r9d
4:	cmpq	%r10, %r9
	je	5f
	movb	(%rdx,%r9), %cl
	cmpb	(%rdi,%r9), %cl
	jne	8f
	incq	%r9
	jmp	4b
5:	cmpb	$'=', (%rdx,%r10)
	jne	8f
	leaq	1(%rdx,%r10), %rdx
	movl	$1, %r11d
	cmpb	$'-', (%rdx)
	jne	6f
	movl	$-1, %r11d
	incq	%rdx
	jmp	7f
6:	cmpb	$'+', (%rdx)
	jne	7f
	incq	%rdx
7:	xorl	%eax, %eax
71:	movzbl	(%rdx), %ecx
	subl	$'0', %ecx
	cmpl	$9, %ecx
	ja	72f
	imull	$10, %eax, %eax
	addl	%ecx, %eax
	incq	%rdx
	jmp	71b
72:	imull	%r11d, %eax
	ret
8:	incq	%rdx
	jmp	2b
9:	ret

	.globl	fus
fus:                                       /* fusul orar din "ora=+H:MM", in minute */
	movq	mb_info(%rip), %rcx
	xorl	%eax, %eax
	testq	%rcx, %rcx
	jz	9f
	testb	$4, (%rcx)
	jz	9f
	movl	16(%rcx), %edx
1:	cmpb	$0, (%rdx)
	je	9f
	cmpb	$'o', (%rdx)
	jne	2f
	cmpb	$'r', 1(%rdx)
	jne	2f
	cmpb	$'a', 2(%rdx)
	jne	2f
	cmpb	$'=', 3(%rdx)
	je	3f
2:	incq	%rdx
	jmp	1b
3:	addq	$4, %rdx
	movl	$1, %r8d
	cmpb	$'-', (%rdx)
	jne	4f
	movl	$-1, %r8d
	incq	%rdx
	jmp	5f
4:	cmpb	$'+', (%rdx)
	jne	5f
	incq	%rdx
5:	xorl	%esi, %esi                         /* ore */
6:	movzbl	(%rdx), %ecx
	subl	$'0', %ecx
	cmpl	$9, %ecx
	ja	7f
	imull	$10, %esi, %esi
	addl	%ecx, %esi
	incq	%rdx
	jmp	6b
7:	imull	$60, %esi, %esi
	cmpb	$':', (%rdx)
	jne	8f
	incq	%rdx
	xorl	%eax, %eax                         /* minute */
71:	movzbl	(%rdx), %ecx
	subl	$'0', %ecx
	cmpl	$9, %ecx
	ja	8f
	imull	$10, %eax, %eax
	addl	%ecx, %eax
	incq	%rdx
	jmp	71b
8:	addl	%esi, %eax
	imull	%r8d, %eax
9:	ret

/* ---- ecranul ---- */
	.globl	video_porneste
video_porneste:                            /* 1 daca avem ecran grafic de 32 de biti */
	movl	$1, %eax
	cmpq	$0, lfb(%rip)
	jne	9f
	movq	mb_info(%rip), %rax
	testq	%rax, %rax
	jz	5f
	testb	$16, 1(%rax)                       /* bitul 12: framebuffer */
	jz	5f
	cmpb	$1, 109(%rax)                      /* RGB */
	jne	5f
	cmpb	$32, 108(%rax)                     /* 32 de biti */
	jne	5f
	movq	88(%rax), %rcx
	testq	%rcx, %rcx
	jz	5f
	movl	100(%rax), %edx
	cmpl	$320, %edx
	jb	5f
	movl	104(%rax), %esi
	cmpl	$200, %esi
	jb	5f
	movl	96(%rax), %edi
	movq	%rcx, lfb(%rip)
	movl	%edx, lat(%rip)
	movl	%esi, ina(%rip)
	shrl	$2, %edi
	movl	%edi, pas(%rip)
	movzbl	110(%rax), %ecx                    /* pozitia rosului */
	movl	%ecx, vpoz0(%rip)
	movzbl	112(%rax), %edx
	movl	%edx, vpoz1(%rip)
	movzbl	114(%rax), %edx
	movl	%edx, vpoz2(%rip)
	xorl	%eax, %eax                         /* rosu jos (0) si albastru la 16: schimbam */
	testl	%ecx, %ecx
	jnz	1f
	cmpl	$16, %edx
	jne	1f
	movl	$1, %eax
1:	movl	%eax, rosu_jos(%rip)
	movl	$1, %eax
9:	ret
5:	movl	$0x80000000, %r8d                  /* fara harta: placa Bochs (1234:1111) din QEMU, pe magistralele 0..255 */
6:	movl	%r8d, %eax
	movw	$0xCF8, %dx
	outl	%eax, %dx
	movw	$0xCFC, %dx
	inl	%dx, %eax
	cmpl	$0x11111234, %eax
	je	7f
	addl	$0x800, %r8d                       /* urmatorul dispozitiv */
	cmpl	$0x81000000, %r8d
	jb	6b
	xorl	%eax, %eax
	ret
7:	leal	0x10(%r8), %eax                    /* BAR0 */
	movw	$0xCF8, %dx
	outl	%eax, %dx
	movw	$0xCFC, %dx
	inl	%dx, %eax
	andl	$-16, %eax
	jz	8f
	movl	%eax, %ecx
	movw	$0x1CE, %dx                        /* VBE: oprit, latime, inaltime, 32 bpp, pornit cu LFB */
	movw	$4, %ax
	outw	%ax, %dx
	incw	%dx
	xorl	%eax, %eax
	outw	%ax, %dx
	decw	%dx
	movw	$1, %ax
	outw	%ax, %dx
	incw	%dx
	movw	lat(%rip), %ax
	outw	%ax, %dx
	decw	%dx
	movw	$2, %ax
	outw	%ax, %dx
	incw	%dx
	movw	ina(%rip), %ax
	outw	%ax, %dx
	decw	%dx
	movw	$3, %ax
	outw	%ax, %dx
	incw	%dx
	movw	$32, %ax
	outw	%ax, %dx
	decw	%dx
	movw	$4, %ax
	outw	%ax, %dx
	incw	%dx
	movw	$0x41, %ax
	outw	%ax, %dx
	movl	%ecx, %eax
	movq	%rax, lfb(%rip)
	movl	lat(%rip), %eax
	movl	%eax, pas(%rip)
	movl	$1, %eax
	ret
8:	xorl	%eax, %eax
	ret

	.globl	metal_porneste
metal_porneste:                            /* inainte de main: mouse=, ecranul, fereastra USB */
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	leaq	s_mouse(%rip), %rdi
	movl	$1, %esi
	call	arg
	cmpl	$2, %eax
	jge	1f
	movl	$1, %eax
1:	movl	%eax, mouse_k(%rip)
	call	video_porneste
	testl	%eax, %eax
	jz	2f
	call	fus
	leaq	s_gol(%rip), %rcx
	cmpl	$0, rosu_jos(%rip)
	je	3f
	leaq	s_schimb(%rip), %rcx
3:	pushq	%rax                               /* argumentul 8: fus (stiva ramane aliniata la 16) */
	pushq	%rcx                               /* argumentul 7: " (schimb...)" */
	leaq	s_ecran(%rip), %rdi
	movl	lat(%rip), %esi
	movl	ina(%rip), %edx
	movl	vpoz0(%rip), %ecx
	movl	vpoz1(%rip), %r8d
	movl	vpoz2(%rip), %r9d
	xorl	%eax, %eax
	call	printf
	addq	$16, %rsp
2:	movl	$0x80000000, %ebx                  /* controlerul USB xHCI (0C0330) cu BAR peste 4 GB: il vedem la 0xFFC00000 */
4:	movl	%ebx, %eax
	movw	$0xCF8, %dx
	outl	%eax, %dx
	movw	$0xCFC, %dx
	inl	%dx, %eax
	cmpw	$-1, %ax
	je	5f
	leal	8(%rbx), %eax
	movw	$0xCF8, %dx
	outl	%eax, %dx
	movw	$0xCFC, %dx
	inl	%dx, %eax
	andl	$-256, %eax
	cmpl	$0x0C033000, %eax
	je	6f
5:	addl	$0x100, %ebx                       /* urmatoarea functie (magistralele 0..7) */
	cmpl	$0x80080000, %ebx
	jb	4b
	jmp	9f
6:	leal	0x10(%rbx), %eax
	movw	$0xCF8, %dx
	outl	%eax, %dx
	movw	$0xCFC, %dx
	inl	%dx, %eax
	movl	%eax, %r12d                        /* BAR0 */
	andl	$6, %eax
	cmpl	$4, %eax                           /* 64 de biti? */
	jne	9f
	leal	0x14(%rbx), %eax
	movw	$0xCF8, %dx
	outl	%eax, %dx
	movw	$0xCFC, %dx
	inl	%dx, %eax
	testl	%eax, %eax
	jz	9f                                 /* sub 4 GB: nimic de facut */
	shlq	$32, %rax
	movl	%r12d, %esi
	andl	$-16, %esi
	orq	%rax, %rsi                         /* adresa fizica */
	movq	%rsi, %rax
	andq	$-0x200000, %rax
	leaq	pd0(%rip), %rcx
	leaq	0x9B(%rax), %rdx                   /* 2 MB, prezent, scris, PWT+PCD */
	movq	%rdx, 16368(%rcx)
	addq	$0x20009B, %rax
	movq	%rax, 16376(%rcx)
	movl	$0xFFC00000, %eax
	invlpg	(%rax)
	movl	$0xFFE00000, %eax
	invlpg	(%rax)
	andl	$0x1FFFF0, %r12d
	orl	$0xFFC00000, %r12d
	leaq	s_usb(%rip), %rdi
	movl	%r12d, %edx
	xorl	%eax, %eax
	call	printf
9:	popq	%r13
	popq	%r12
	popq	%rbx
	ret

/* ---- textul de la pornire ---- */
	.globl	putchar17
putchar17:                                 /* serial; pana la ecranul grafic si pe ecran (litere 8x8 marite de 2 ori) */
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	movl	%edi, %ebx
	cmpl	$27, %edi                          /* ESC ... BEL: secventele terminalului nu se scriu */
	jne	1f
	movb	$1, skip_osc(%rip)
	jmp	99f
1:	cmpb	$0, skip_osc(%rip)
	je	2f
	cmpl	$7, %ebx
	jne	99f
	movb	$0, skip_osc(%rip)
	jmp	99f
2:	cmpl	$10, %ebx
	jne	3f
	movl	$13, %edi
	call	metal_putc
3:	movl	%ebx, %edi
	call	metal_putc
	cmpb	$0, ecran_activ(%rip)
	jne	99f
	movl	cinit(%rip), %eax
	testl	%eax, %eax
	jnz	5f
	movl	$1, cinit(%rip)                    /* prima data: ecranul, umplut cu fundalul */
	call	video_porneste
	testl	%eax, %eax
	jnz	4f
	movl	$2, cinit(%rip)
	jmp	99f
4:	xorl	%edi, %edi
	movl	ina(%rip), %esi
	call	sterge48
	movl	cinit(%rip), %eax
5:	cmpl	$1, %eax
	jne	99f
	cmpl	$13, %ebx
	jne	6f
	movl	$0, cx48(%rip)
	jmp	99f
6:	cmpl	$10, %ebx
	jne	7f
	movl	$0, cx48(%rip)
	incl	cy48(%rip)
	jmp	20f
7:	leal	-32(%rbx), %eax
	cmpl	$94, %eax
	ja	99f
	/* litera: 16 x 16 pixeli, randul cy * 18 + 1 */
	movl	cy48(%rip), %eax
	imull	$18, %eax, %eax
	incl	%eax                               /* y */
	movslq	pas(%rip), %r8
	movslq	%eax, %rax
	imulq	%r8, %rax
	movslq	cx48(%rip), %rcx
	shlq	$4, %rcx
	addq	%rcx, %rax
	shlq	$2, %rax
	addq	lfb(%rip), %rax                    /* stanga sus */
	shlq	$2, %r8                            /* pasul, in octeti */
	leaq	font8(%rip), %r9
	movslq	%ebx, %rcx
	leaq	(%r9,%rcx,8), %r9                  /* cele 8 randuri ale literei */
	xorl	%r10d, %r10d                       /* rand 0..15 */
8:	movl	%r10d, %ecx
	shrl	$1, %ecx
	movzbl	(%r9,%rcx), %r11d
	xorl	%ecx, %ecx                         /* coloana 0..7, cate 2 pixeli */
9:	movl	$0x140C24, %edx
	btl	%ecx, %r11d
	jnc	10f
	movl	$0xF0ECFA, %edx
10:	movl	%edx, (%rax,%rcx,8)
	movl	%edx, 4(%rax,%rcx,8)
	incl	%ecx
	cmpl	$8, %ecx
	jb	9b
	addq	%r8, %rax
	incl	%r10d
	cmpl	$16, %r10d
	jb	8b
	incl	cx48(%rip)
	movl	lat(%rip), %eax
	shrl	$4, %eax
	cmpl	%eax, cx48(%rip)
	jl	20f
	movl	$0, cx48(%rip)
	incl	cy48(%rip)
20:	movl	ina(%rip), %eax                    /* dupa ultimul rand: urcam totul cu 18 pixeli */
	xorl	%edx, %edx
	movl	$18, %ecx
	divl	%ecx
	movl	%eax, %r12d                        /* randuri de text */
	cmpl	%r12d, cy48(%rip)
	jl	99f
	leal	-1(%r12), %r13d
	imull	$18, %r13d, %r13d                  /* pixelii de mutat */
	movslq	pas(%rip), %r8
	shlq	$2, %r8
	movq	lfb(%rip), %rdi
	movq	%r8, %rax
	imulq	$18, %rax
	leaq	(%rdi,%rax), %rsi
	xorl	%r9d, %r9d
21:	cmpl	%r13d, %r9d
	jge	22f
	movslq	lat(%rip), %rcx
	shlq	$2, %rcx
	pushq	%rdi
	pushq	%rsi
	rep movsb
	popq	%rsi
	popq	%rdi
	addq	%r8, %rdi
	addq	%r8, %rsi
	incl	%r9d
	jmp	21b
22:	movl	%r13d, %edi
	movl	ina(%rip), %esi
	call	sterge48
	decl	%r12d
	movl	%r12d, cy48(%rip)
99:	movl	%ebx, %eax
	popq	%r13
	popq	%r12
	popq	%rbx
	ret

sterge48:                                  /* randurile edi .. esi-1 ale ecranului: fundal */
	movslq	pas(%rip), %r8
	shlq	$2, %r8
1:	cmpl	%esi, %edi
	jge	3f
	movslq	%edi, %rax
	imulq	%r8, %rax
	addq	lfb(%rip), %rax
	movl	lat(%rip), %ecx
2:	movl	$0x140C24, (%rax)
	addq	$4, %rax
	decl	%ecx
	jnz	2b
	incl	%edi
	jmp	1b
3:	ret

	.globl	puts
puts:                                      /* sirul + '\n' (prin putchar: serial + jurnalul nucleului) */
	pushq	%rbx
	movq	%rdi, %rbx
1:	movzbl	(%rbx), %edi
	testl	%edi, %edi
	jz	2f
	call	putchar
	incq	%rbx
	jmp	1b
2:	movl	$10, %edi
	call	putchar
	xorl	%eax, %eax
	popq	%rbx
	ret

/* ---- printf ---- */
	.globl	printf
printf:                                    /* printf(fmt, ...): face va_list si cheama vprintf (cu lacat, din plan) */
	pushq	%rbp
	movq	%rsp, %rbp
	subq	$208, %rsp
	movq	%rsi, -200(%rbp)
	movq	%rdx, -192(%rbp)
	movq	%rcx, -184(%rbp)
	movq	%r8, -176(%rbp)
	movq	%r9, -168(%rbp)
	testb	%al, %al
	jz	1f
	movaps	%xmm0, -160(%rbp)
	movaps	%xmm1, -144(%rbp)
	movaps	%xmm2, -128(%rbp)
	movaps	%xmm3, -112(%rbp)
	movaps	%xmm4, -96(%rbp)
	movaps	%xmm5, -80(%rbp)
	movaps	%xmm6, -64(%rbp)
	movaps	%xmm7, -48(%rbp)
1:	leaq	-208(%rbp), %rax
	movq	%rax, -16(%rbp)                    /* reg_save_area */
	leaq	16(%rbp), %rax
	movq	%rax, -24(%rbp)                    /* overflow_arg_area */
	movl	$8, -32(%rbp)                      /* gp_offset: fmt e deja luat */
	movl	$48, -28(%rbp)                     /* fp_offset */
	leaq	-32(%rbp), %rsi
	call	vprintf
	leave
	ret

/* vprintf17(fmt, ap): %d %i %u %x %X %p %s %c %g %%, cu latime (N sau *), '-', '0', 'l'/'ll'/'z'.
   rbx fmt, r12 ap, r13 cate caractere, r14d latimea, r15d: bit0 '-', bit1 '0', bit2 lung */
	.globl	vprintf17
vprintf17:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	pushq	%r14
	pushq	%r15
	subq	$56, %rsp                          /* -96(%rbp) .. : tamponul numerelor (40 de octeti) */
	movq	%rdi, %rbx
	movq	%rsi, %r12
	xorl	%r13d, %r13d
10:	movzbl	(%rbx), %edi
	testl	%edi, %edi
	jz	90f
	incq	%rbx
	cmpl	$'%', %edi
	je	11f
	call	pc48
	jmp	10b
11:	xorl	%r14d, %r14d
	xorl	%r15d, %r15d
12:	movzbl	(%rbx), %eax                       /* steaguri */
	cmpl	$'-', %eax
	jne	13f
	orl	$1, %r15d
	incq	%rbx
	jmp	12b
13:	cmpl	$'0', %eax
	jne	14f
	orl	$2, %r15d
	incq	%rbx
	jmp	12b
14:	cmpl	$'*', %eax
	jne	15f
	incq	%rbx
	call	gp48
	movl	%eax, %r14d
	testl	%r14d, %r14d
	jns	17f
	negl	%r14d
	orl	$1, %r15d
	jmp	17f
15:	movzbl	(%rbx), %eax                       /* latimea, cu cifre */
	subl	$'0', %eax
	cmpl	$9, %eax
	ja	16f
	imull	$10, %r14d, %r14d
	addl	%eax, %r14d
	incq	%rbx
	jmp	15b
16:	cmpb	$'.', (%rbx)                       /* precizia: o sarim */
	jne	17f
161:	incq	%rbx
	movzbl	(%rbx), %eax
	subl	$'0', %eax
	cmpl	$9, %eax
	jbe	161b
17:	movzbl	(%rbx), %eax                       /* marimea */
	cmpl	$'l', %eax
	je	171f
	cmpl	$'z', %eax
	je	171f
	cmpl	$'j', %eax
	je	171f
	cmpl	$'h', %eax
	jne	18f
	incq	%rbx
	jmp	17b
171:	orl	$4, %r15d
	incq	%rbx
	jmp	17b
18:	movzbl	(%rbx), %eax
	testl	%eax, %eax
	jnz	181f
	movl	$'%', %edi                         /* '%' la sfarsit */
	call	pc48
	jmp	90f
181:	incq	%rbx
	cmpl	$'d', %eax
	je	20f
	cmpl	$'i', %eax
	je	20f
	cmpl	$'u', %eax
	je	21f
	cmpl	$'x', %eax
	je	22f
	cmpl	$'X', %eax
	je	22f
	cmpl	$'p', %eax
	je	23f
	cmpl	$'s', %eax
	je	24f
	cmpl	$'c', %eax
	je	25f
	cmpl	$'g', %eax
	je	26f
	cmpl	$'f', %eax
	je	26f
	movl	%eax, %edi                         /* %% sau necunoscut: il scriem */
	call	pc48
	jmp	10b
20:	call	gp48                               /* %d */
	testl	$4, %r15d
	jnz	201f
	movslq	%eax, %rax
201:	xorl	%r8d, %r8d
	testq	%rax, %rax
	jns	202f
	negq	%rax
	movl	$1, %r8d
202:	movl	$10, %r9d
	call	num48
	jmp	10b
21:	call	gp48                               /* %u */
	testl	$4, %r15d
	jnz	211f
	movl	%eax, %eax
211:	xorl	%r8d, %r8d
	movl	$10, %r9d
	call	num48
	jmp	10b
22:	call	gp48                               /* %x */
	testl	$4, %r15d
	jnz	221f
	movl	%eax, %eax
221:	xorl	%r8d, %r8d
	movl	$16, %r9d
	call	num48
	jmp	10b
23:	call	gp48                               /* %p: 0x + hexa */
	pushq	%rax
	subq	$8, %rsp
	movl	$'0', %edi
	call	pc48
	movl	$'x', %edi
	call	pc48
	addq	$8, %rsp
	popq	%rax
	xorl	%r8d, %r8d
	movl	$16, %r9d
	xorl	%r14d, %r14d
	call	num48
	jmp	10b
24:	call	gp48                               /* %s */
	testq	%rax, %rax
	jnz	241f
	leaq	s_null(%rip), %rax
241:	movq	%rax, -64(%rbp)
	movq	%rax, %rdi
	call	strlen
	movl	%r14d, %ecx                        /* spatii in fata (aliniat la dreapta) */
	subl	%eax, %ecx
	movl	%ecx, -68(%rbp)
	testl	$1, %r15d
	jnz	243f
242:	cmpl	$0, -68(%rbp)
	jle	243f
	movl	$' ', %edi
	call	pc48
	decl	-68(%rbp)
	jmp	242b
243:	movq	-64(%rbp), %rax
	movzbl	(%rax), %edi
	testl	%edi, %edi
	jz	244f
	incq	-64(%rbp)
	call	pc48
	jmp	243b
244:	cmpl	$0, -68(%rbp)                      /* aliniat la stanga: spatii dupa */
	jle	10b
	movl	$' ', %edi
	call	pc48
	decl	-68(%rbp)
	jmp	244b
25:	call	gp48                               /* %c */
	movzbl	%al, %edi
	call	pc48
	jmp	10b
26:	call	fp48                               /* %g: numar real, cel mult 6 zecimale (fara zerourile de la coada) */
	call	real48
	jmp	10b
90:	movl	%r13d, %eax
	addq	$56, %rsp
	popq	%r15
	popq	%r14
	popq	%r13
	popq	%r12
	popq	%rbx
	popq	%rbp
	ret

pc48:                                      /* un caracter (edi) prin putchar; numaram */
	incl	%r13d
	jmp	putchar

gp48:                                      /* urmatorul argument intreg din va_list (r12) -> rax */
	movl	(%r12), %eax
	cmpl	$48, %eax
	jae	1f
	movq	16(%r12), %rdx
	movq	(%rdx,%rax), %rax
	addl	$8, (%r12)
	ret
1:	movq	8(%r12), %rdx
	movq	(%rdx), %rax
	addq	$8, 8(%r12)
	ret

fp48:                                      /* urmatorul argument real -> xmm0 */
	movl	4(%r12), %eax
	cmpl	$176, %eax
	jae	1f
	movq	16(%r12), %rdx
	movsd	(%rdx,%rax), %xmm0
	addl	$16, 4(%r12)
	ret
1:	movq	8(%r12), %rdx
	movsd	(%rdx), %xmm0
	addq	$8, 8(%r12)
	ret

num48:                                     /* rax fara semn, r8d negativ, r9d baza; latimea r14d, steagurile r15d */
	pushq	%rbx
	pushq	%r12
	subq	$40, %rsp                          /* cifrele, de la coada */
	movq	%rax, %rcx
	xorl	%r12d, %r12d                       /* cate cifre */
	leaq	hexa48(%rip), %r10
1:	movq	%rcx, %rax
	xorl	%edx, %edx
	movl	%r9d, %r11d
	divq	%r11
	movq	%rax, %rcx
	movb	(%r10,%rdx), %dl
	movb	%dl, (%rsp,%r12)
	incl	%r12d
	testq	%rcx, %rcx
	jnz	1b
	movl	%r14d, %ebx                        /* cat umplem */
	subl	%r12d, %ebx
	subl	%r8d, %ebx
	testl	$3, %r15d                          /* fara '-' si fara '0': spatii in fata */
	jnz	2f
21:	testl	%ebx, %ebx
	jle	2f
	movl	$' ', %edi
	call	pc48r
	decl	%ebx
	jmp	21b
2:	testl	%r8d, %r8d
	jz	3f
	movl	$'-', %edi
	call	pc48r
3:	testl	$1, %r15d                          /* '0' (fara '-'): zerouri */
	jnz	4f
	testl	$2, %r15d
	jz	4f
31:	testl	%ebx, %ebx
	jle	4f
	movl	$'0', %edi
	call	pc48r
	decl	%ebx
	jmp	31b
4:	decl	%r12d
	js	5f
	movzbl	(%rsp,%r12), %edi
	call	pc48r
	jmp	4b
5:	testl	$1, %r15d                          /* '-': spatii dupa */
	jz	6f
51:	testl	%ebx, %ebx
	jle	6f
	movl	$' ', %edi
	call	pc48r
	decl	%ebx
	jmp	51b
6:	addq	$40, %rsp
	popq	%r12
	popq	%rbx
	ret

pc48r:                                     /* pc48 cu registrele lui num48 pastrate (r8, r9 se pierd la putchar) */
	pushq	%r8
	pushq	%r9
	subq	$8, %rsp
	call	pc48
	addq	$8, %rsp
	popq	%r9
	popq	%r8
	ret

real48:                                    /* xmm0: [-]intreg[.zecimale] */
	subq	$24, %rsp
	pxor	%xmm1, %xmm1
	ucomisd	%xmm1, %xmm0
	jae	1f
	movl	$'-', %edi
	movsd	%xmm0, (%rsp)
	call	pc48
	movsd	(%rsp), %xmm0
	movsd	semn48(%rip), %xmm1
	xorpd	%xmm1, %xmm0
1:	cvttsd2si %xmm0, %rax                      /* partea intreaga */
	cvtsi2sd %rax, %xmm1
	subsd	%xmm1, %xmm0
	mulsd	milion48(%rip), %xmm0
	addsd	jumate48(%rip), %xmm0
	cvttsd2si %xmm0, %rcx                      /* zecimalele, ca intreg din 6 cifre */
	cmpq	$1000000, %rcx
	jb	2f
	subq	$1000000, %rcx
	incq	%rax
2:	movq	%rcx, (%rsp)
	xorl	%r8d, %r8d
	movl	$10, %r9d
	xorl	%r14d, %r14d
	call	num48
	movq	(%rsp), %rcx
	testq	%rcx, %rcx
	jz	9f
	movl	$6, %edx                           /* scoatem zerourile de la coada */
3:	movq	%rcx, %rax
	pushq	%rdx
	xorl	%edx, %edx
	movl	$10, %r8d
	divq	%r8
	movq	%rdx, %r8
	popq	%rdx
	testq	%r8, %r8
	jnz	4f
	movq	%rax, %rcx
	decl	%edx
	jmp	3b
4:	movq	%rcx, (%rsp)
	movl	%edx, 8(%rsp)
	movl	$'.', %edi
	call	pc48
	movq	(%rsp), %rax
	movl	8(%rsp), %r14d                     /* cu zerouri in fata, cat sunt zecimalele */
	movl	$2, %r15d
	xorl	%r8d, %r8d
	movl	$10, %r9d
	call	num48
9:	addq	$24, %rsp
	ret

/* ---- date ---- */
	.section .rodata
exc48:	.asciz	"\nmetal11: exceptia %d - opresc\n"
s_mouse:	.asciz	"mouse"
s_gol:	.asciz	""
s_schimb:	.asciz	" (schimb rosu cu albastru)"
s_ecran:	.asciz	"metal17: ecran %d x %d, rosu la bitul %d, verde %d, albastru %d%s; fus orar %d min\n"
s_usb:	.asciz	"metal10: controlerul USB e la %p (peste 4 GB), vazut si la %x\n"
s_null:	.asciz	"(null)"
hexa48:	.asciz	"0123456789abcdef"
	.p2align 4
semn48:	.quad	0x8000000000000000, 0
milion48:	.double	1000000.0
jumate48:	.double	0.5
#include_font

	.data
	.globl	lat
	.globl	ina
	.globl	pas
	.globl	mouse_k
	.globl	stdin
	.globl	stderr
	.p2align 3
lat:	.long	1280
ina:	.long	720
pas:	.long	1280
mouse_k:	.long	1
stdin:	.quad	0
stderr:	.quad	0

	.bss
	.p2align 3
vpoz0:	.long	0
vpoz1:	.long	0
vpoz2:	.long	0
cx48:	.long	0
cy48:	.long	0
cinit:	.long	0
skip_osc:	.byte	0
	.text
	.comm	ecran_activ,1,4
	.comm	fbhdr,32,16
	.comm	inbuf,4096,16
	.comm	lfb,8,8
	.comm	nirq,4,4
	.comm	ps2_gata,1,4
	.comm	rk,256,16
	.comm	rkw,1,1
	.comm	rm,256,16
	.comm	rmt,2048,16
	.comm	rmw,1,1
	.comm	rosu_jos,4,4
	.comm	tsc_ms,8,8
