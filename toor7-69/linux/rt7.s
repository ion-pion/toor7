/* rt7.s (14 dec 2026): RUNTIME 7 - tot ce ii trebuie unui program Oberon (OLLX) ca sa fie un program Linux, in assembly,
   fara biblioteca C. Merge pe Toor7 (prin punte) si pe orice Linux x86-64. Programul iese static-pie, de cativa KB.
     _start: argc/argv/envp, se reaseaza singur (R_X86_64_RELATIVE), cheama main, goleste iesirea, exit_group.
     printf (doar %s %d %*d %c %g %*g %%), puts, putchar, fflush: iesirea are un tampon de 4 KB (se goleste la Enter).
     fopen fgetc fputc fclose remove: 16 fisiere cu tampon de 4 KB; stdin.   calloc / malloc: brk (memoria vine curata).
     clock_gettime, usleep, getenv, floor.
   Doar apeluri de sistem Linux: read write open close brk exit_group clock_gettime nanosleep unlink.
   Pion & Claude, 14.12.2026 */

	.text
	.globl	_start, printf, puts, putchar, fflush, fopen, fgetc, fputc, fclose, remove, calloc, malloc
	.globl	clock_gettime, usleep, getenv, floor, stdin

_start:
	xorl	%ebp, %ebp
	movq	(%rsp), %rax                       /* argc */
	leaq	16(%rsp,%rax,8), %rax              /* envp */
	movq	%rax, rt_env(%rip)
	andq	$-16, %rsp
	call	rt_reaseaza
	call	main
	movl	%eax, %ebx
	call	rt_gol
	movl	%ebx, %edi
	movl	$231, %eax
	syscall
	hlt

rt_reaseaza:                               /* R_X86_64_RELATIVE din _DYNAMIC (programul e static-pie) */
	leaq	__ehdr_start(%rip), %r8            /* unde a fost pus */
	leaq	_DYNAMIC(%rip), %rcx
	xorl	%esi, %esi                         /* DT_RELA */
	xorl	%edx, %edx                         /* DT_RELASZ */
1:	movq	(%rcx), %rax
	testq	%rax, %rax
	jz	3f
	cmpq	$7, %rax
	jne	2f
	movq	8(%rcx), %rsi
2:	cmpq	$8, %rax
	jne	21f
	movq	8(%rcx), %rdx
21:	addq	$16, %rcx
	jmp	1b
3:	testq	%rsi, %rsi
	jz	9f
	addq	%r8, %rsi
	addq	%rsi, %rdx
4:	cmpq	%rdx, %rsi
	jae	9f
	cmpl	$8, 8(%rsi)                        /* R_X86_64_RELATIVE */
	jne	5f
	movq	(%rsi), %rax
	movq	16(%rsi), %rdi
	addq	%r8, %rdi
	movq	%rdi, (%r8,%rax)
5:	addq	$24, %rsi
	jmp	4b
9:	ret

/* ---- iesirea (fd 1), cu tampon ---- */
rt_c:                                      /* dil = litera */
	movl	rt_on(%rip), %eax
	leaq	rt_ob(%rip), %rcx
	movb	%dil, (%rcx,%rax)
	incl	%eax
	movl	%eax, rt_on(%rip)
	cmpb	$10, %dil
	je	rt_gol
	cmpl	$4096, %eax
	jae	rt_gol
	ret
rt_gol:
	movl	rt_on(%rip), %edx
	testl	%edx, %edx
	jz	9f
	movl	$1, %edi
	leaq	rt_ob(%rip), %rsi
	movl	$1, %eax
	syscall
	movl	$0, rt_on(%rip)
9:	xorl	%eax, %eax
	ret
fflush:	jmp	rt_gol
putchar:
	pushq	%rdi
	call	rt_c
	popq	%rax
	ret
rt_sir:                                    /* rsi = sir C */
	pushq	%rbx
	movq	%rsi, %rbx
1:	movzbl	(%rbx), %edi
	testl	%edi, %edi
	jz	9f
	call	rt_c
	incq	%rbx
	jmp	1b
9:	popq	%rbx
	ret
puts:
	movq	%rdi, %rsi
	call	rt_sir
	movl	$10, %edi
	call	rt_c
	xorl	%eax, %eax
	ret
rt_nr:                                     /* rdi = numar (cu semn), esi = latime */
	pushq	%rbx
	pushq	%r12
	subq	$40, %rsp
	movq	%rdi, %rax
	movl	%esi, %r12d
	leaq	32(%rsp), %rbx                     /* cifrele, de la dreapta */
	xorl	%ecx, %ecx                         /* minus */
	testq	%rax, %rax
	jns	1f
	negq	%rax
	movl	$1, %ecx
1:	movl	$10, %r8d
2:	xorl	%edx, %edx
	divq	%r8
	addb	$'0', %dl
	decq	%rbx
	movb	%dl, (%rbx)
	testq	%rax, %rax
	jnz	2b
	testl	%ecx, %ecx
	jz	3f
	decq	%rbx
	movb	$'-', (%rbx)
3:	leaq	32(%rsp), %rax
	subq	%rbx, %rax                         /* cate */
	subl	%eax, %r12d
4:	testl	%r12d, %r12d                       /* spatii in fata */
	jle	5f
	movl	$' ', %edi
	call	rt_c
	decl	%r12d
	jmp	4b
5:	leaq	32(%rsp), %rax
	cmpq	%rax, %rbx
	jae	9f
	movzbl	(%rbx), %edi
	call	rt_c
	incq	%rbx
	jmp	5b
9:	addq	$40, %rsp
	popq	%r12
	popq	%rbx
	ret
rt_real:                                   /* xmm0, esi = latime: 6 cifre dupa virgula, fara zerourile de la coada */
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	movsd	%xmm0, %xmm1
	xorpd	%xmm2, %xmm2
	ucomisd	%xmm2, %xmm1
	jae	1f
	movl	$'-', %edi
	call	rt_c
	movsd	rt_minus0(%rip), %xmm2
	xorpd	%xmm2, %xmm1
1:	addsd	rt_jum(%rip), %xmm1               /* rotunjire la a 6-a cifra */
	cvttsd2si %xmm1, %r12                      /* partea intreaga */
	cvtsi2sd %r12, %xmm2
	subsd	%xmm2, %xmm1
	mulsd	rt_mil(%rip), %xmm1
	cvttsd2si %xmm1, %r13                      /* 6 cifre */
	movq	%r12, %rdi
	xorl	%esi, %esi
	call	rt_nr
	testq	%r13, %r13
	jz	9f
	movl	$6, %ebx                           /* fara zerouri la coada */
2:	movq	%r13, %rax
	xorl	%edx, %edx
	movl	$10, %ecx
	divq	%rcx
	testq	%rdx, %rdx
	jnz	3f
	movq	%rax, %r13
	decl	%ebx
	jmp	2b
3:	movl	$'.', %edi
	call	rt_c
4:	decl	%ebx                               /* zerourile din fata: ebx cifre in total */
	jz	5f
	leaq	rt_p10(%rip), %rax
	movq	(%rax,%rbx,8), %rcx
	cmpq	%rcx, %r13
	jae	5f
	movl	$'0', %edi
	pushq	%rbx
	call	rt_c
	popq	%rbx
	jmp	4b
5:	movq	%r13, %rdi
	xorl	%esi, %esi
	call	rt_nr
9:	popq	%r13
	popq	%r12
	popq	%rbx
	ret

printf:                                    /* (format, ...): %s %d %*d %c %g %*g %% */
	pushq	%rbp
	movq	%rsp, %rbp
	subq	$208, %rsp
	movq	%rsi, 8(%rsp)                      /* argumentele intregi: 8(%rsp) .. 40(%rsp) */
	movq	%rdx, 16(%rsp)
	movq	%rcx, 24(%rsp)
	movq	%r8, 32(%rsp)
	movq	%r9, 40(%rsp)
	movsd	%xmm0, 48(%rsp)                    /* realele: 48 .. */
	movsd	%xmm1, 56(%rsp)
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	pushq	%r14
	movq	%rdi, %rbx                         /* formatul */
	movl	$1, %r12d                          /* urmatorul argument intreg */
	xorl	%r13d, %r13d                       /* urmatorul real */
1:	movzbl	(%rbx), %edi
	testl	%edi, %edi
	jz	9f
	incq	%rbx
	cmpl	$'%', %edi
	je	2f
	call	rt_c
	jmp	1b
2:	xorl	%r14d, %r14d                       /* latimea */
	movzbl	(%rbx), %eax
	cmpl	$'*', %eax
	jne	3f
	incq	%rbx
	call	rt_arg
	movl	%eax, %r14d
3:	movzbl	(%rbx), %eax
	incq	%rbx
	cmpl	$'s', %eax
	jne	4f
	call	rt_arg
	movq	%rax, %rsi
	call	rt_sir
	jmp	1b
4:	cmpl	$'d', %eax
	jne	5f
	call	rt_arg
	movslq	%eax, %rdi
	movl	%r14d, %esi
	call	rt_nr
	jmp	1b
5:	cmpl	$'c', %eax
	jne	6f
	call	rt_arg
	movl	%eax, %edi
	call	rt_c
	jmp	1b
6:	cmpl	$'g', %eax
	jne	7f
	movsd	32+48(%rsp,%r13,8), %xmm0          /* 32 = cele 4 pushq */
	incl	%r13d
	movl	%r14d, %esi
	call	rt_real
	jmp	1b
7:	movl	%eax, %edi                         /* %% si altele: litera asa cum e */
	call	rt_c
	jmp	1b
9:	popq	%r14
	popq	%r13
	popq	%r12
	popq	%rbx
	leave
	xorl	%eax, %eax
	ret
rt_arg:                                    /* urmatorul argument intreg al lui printf (r12), din registre sau din stiva */
	cmpl	$6, %r12d
	jae	1f
	movq	8+32(%rsp,%r12,8), %rax            /* 8 = adresa de intoarcere, 32 = pushq */
	incl	%r12d
	ret
1:	leaq	-6(%r12), %rax                     /* pe stiva apelantului: 16(%rbp) .. */
	movq	16(%rbp,%rax,8), %rax
	incl	%r12d
	ret

/* ---- fisierele: FILE* = adresa unei intrari (fd, fel, poz, cati, 4096 octeti) ---- */
	.set	F_FD, 0
	.set	F_FEL, 4                           /* 1 citire, 2 scriere */
	.set	F_POZ, 8
	.set	F_N, 12
	.set	F_B, 16
	.set	F_LUNG, 4112
fopen:                                     /* (nume, mod) */
	pushq	%rbx
	leaq	rt_fis(%rip), %rbx
	movl	$16, %ecx
1:	cmpl	$0, F_FEL(%rbx)
	je	2f
	addq	$F_LUNG, %rbx
	decl	%ecx
	jnz	1b
	xorl	%eax, %eax
	popq	%rbx
	ret
2:	movzbl	(%rsi), %eax
	xorl	%esi, %esi                         /* O_RDONLY */
	movl	$1, %r8d
	cmpl	$'r', %eax
	je	3f
	movl	$0x241, %esi                       /* O_WRONLY | O_CREAT | O_TRUNC */
	cmpl	$'a', %eax
	jne	21f
	movl	$0x441, %esi                       /* O_WRONLY | O_CREAT | O_APPEND */
21:	movl	$2, %r8d
3:	movl	$0644, %edx
	movl	$2, %eax
	syscall
	testl	%eax, %eax
	js	8f
	movl	%eax, F_FD(%rbx)
	movl	%r8d, F_FEL(%rbx)
	movl	$0, F_POZ(%rbx)
	movl	$0, F_N(%rbx)
	movq	%rbx, %rax
	popq	%rbx
	ret
8:	xorl	%eax, %eax
	popq	%rbx
	ret
fgetc:                                     /* (f) */
	movl	F_POZ(%rdi), %eax
	cmpl	F_N(%rdi), %eax
	jb	2f
	pushq	%rdi                               /* tamponul e gol: citim */
	movl	F_FD(%rdi), %eax
	leaq	F_B(%rdi), %rsi
	movl	%eax, %edi
	movl	$4096, %edx
	xorl	%eax, %eax
	syscall
	popq	%rdi
	testl	%eax, %eax
	jle	8f
	movl	%eax, F_N(%rdi)
	xorl	%eax, %eax
	movl	%eax, F_POZ(%rdi)
2:	movzbl	F_B(%rdi,%rax), %ecx
	incl	%eax
	movl	%eax, F_POZ(%rdi)
	movl	%ecx, %eax
	ret
8:	movl	$-1, %eax
	ret
rt_fgol:                                   /* rdi = f: scrie ce e in tampon */
	movl	F_POZ(%rdi), %edx
	testl	%edx, %edx
	jz	9f
	pushq	%rdi
	movl	F_FD(%rdi), %eax
	leaq	F_B(%rdi), %rsi
	movl	%eax, %edi
	movl	$1, %eax
	syscall
	popq	%rdi
	movl	$0, F_POZ(%rdi)
9:	ret
fputc:                                     /* (c, f) */
	movl	F_POZ(%rsi), %eax
	movb	%dil, F_B(%rsi,%rax)
	incl	%eax
	movl	%eax, F_POZ(%rsi)
	movzbl	%dil, %ecx
	cmpl	$4096, %eax
	jb	9f
	pushq	%rcx
	movq	%rsi, %rdi
	call	rt_fgol
	popq	%rcx
9:	movl	%ecx, %eax
	ret
fclose:                                    /* (f) */
	testq	%rdi, %rdi
	jz	9f
	cmpl	$2, F_FEL(%rdi)
	jne	1f
	call	rt_fgol
1:	movl	F_FD(%rdi), %eax
	movl	$0, F_FEL(%rdi)
	cmpl	$2, %eax                           /* stdin, stdout, stderr raman deschise */
	jbe	9f
	pushq	%rdi
	movl	%eax, %edi
	movl	$3, %eax
	syscall
	popq	%rdi
9:	xorl	%eax, %eax
	ret
remove:
	movl	$87, %eax
	syscall
	ret

/* ---- memoria: brk ---- */
calloc:
	imulq	%rsi, %rdi
malloc:                                    /* (n): memoria noua de la brk e deja 0 */
	addq	$15, %rdi
	andq	$-16, %rdi
	movq	rt_brk(%rip), %rax
	testq	%rax, %rax
	jnz	1f
	pushq	%rdi
	xorl	%edi, %edi
	movl	$12, %eax
	syscall
	popq	%rdi
	movq	%rax, rt_brk(%rip)
	movq	%rax, rt_varf(%rip)
1:	movq	rt_brk(%rip), %rax
	leaq	(%rax,%rdi), %rdx
	cmpq	rt_varf(%rip), %rdx
	jbe	2f
	pushq	%rax                               /* mai cerem, cate 1 MB */
	pushq	%rdx
	leaq	0xFFFFF(%rdx), %rdi
	andq	$-0x100000, %rdi
	movl	$12, %eax
	syscall
	popq	%rdx
	movq	%rax, rt_varf(%rip)
	popq	%rax
	cmpq	%rax, %rdx
	jb	2f
	cmpq	rt_varf(%rip), %rdx
	jbe	2f
	xorl	%eax, %eax                         /* nu mai e memorie */
	ret
2:	movq	%rdx, rt_brk(%rip)
	ret

/* ---- timp, mediu, floor ---- */
clock_gettime:
	movl	$228, %eax
	syscall
	ret
usleep:                                    /* (microsecunde) */
	subq	$24, %rsp
	movl	%edi, %eax
	xorl	%edx, %edx
	movl	$1000000, %ecx
	divl	%ecx
	movq	%rax, (%rsp)
	imulq	$1000, %rdx, %rdx
	movq	%rdx, 8(%rsp)
	movq	%rsp, %rdi
	xorl	%esi, %esi
	movl	$35, %eax
	syscall
	addq	$24, %rsp
	xorl	%eax, %eax
	ret
getenv:                                    /* (nume) */
	movq	rt_env(%rip), %r8
1:	movq	(%r8), %rsi
	testq	%rsi, %rsi
	jz	8f
	xorl	%ecx, %ecx
2:	movzbl	(%rdi,%rcx), %eax
	testl	%eax, %eax
	jz	3f
	cmpb	(%rsi,%rcx), %al
	jne	4f
	incq	%rcx
	jmp	2b
3:	cmpb	$'=', (%rsi,%rcx)
	jne	4f
	leaq	1(%rsi,%rcx), %rax
	ret
4:	addq	$8, %r8
	jmp	1b
8:	xorl	%eax, %eax
	ret
floor:
	cvttsd2si %xmm0, %rax
	cvtsi2sd %rax, %xmm1
	ucomisd	%xmm0, %xmm1
	jbe	1f
	subsd	rt_unu(%rip), %xmm1
1:	movsd	%xmm1, %xmm0
	ret

	.section .rodata
	.align	8
rt_jum:	.double	0.0000005
rt_mil:	.double	1000000.0
rt_unu:	.double	1.0
rt_minus0:	.quad	0x8000000000000000
rt_p10:	.quad	1, 10, 100, 1000, 10000, 100000, 1000000
	.data
	.align	8
stdin:	.quad	rt_fin
	.bss
	.align	16
rt_env:	.skip	8
rt_brk:	.skip	8
rt_varf:	.skip	8
rt_on:	.skip	4
	.align	16
rt_ob:	.skip	4096
rt_fin:	.skip	4112                         /* stdin: fd 0, citire */
rt_fis:	.skip	16 * 4112
