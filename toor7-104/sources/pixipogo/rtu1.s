/* rtu1.s - the library of ring 3 programs on Toor7, assembly only (it replaced rtu23.c). It gives what the code
   made by OLLX calls: memory (malloc, free...), strings, files (fopen, fgetc, fputc), the fairy's screen
   (getenv, open, lseek, mmap), the clock, printf, and mathematics: fabs, sqrt, floor, ceil here; sin, cos, tan,
   exp, log, pow, atan, atan2 in the Oberon module Maths1.
   The Toor7 system calls: rax = the number, rdi, rsi, rdx, r10, r8; the result in rax.
     0 exit, 1 write(h, buf, n), 2 read(h, buf, n), 3 open(name, mode), 4 close(h), 5 time (ms), 6 sleep(ms), 11
   the fairy's screen (0 = .fb, 1 = .in) -> the length
   The program starts at _start(heap, end), put by the kernel in rdi/rsi.
   Pion & Claude, 14.12.2026 / 15.12.2026 */

	.section .text.intrare, "ax"
	.globl	_start
_start:
	addq	$15, %rdi
	andq	$-16, %rdi
	movq	%rdi, prim(%rip)
	movq	%rsi, %rax                         /* the first block: the whole heap, free */
	subq	%rdi, %rax
	subq	$32, %rax
	movq	%rax, (%rdi)
	movq	$0, 8(%rdi)
	movl	$1, 16(%rdi)
	andq	$-16, %rsp
	call	main
	movl	%eax, %edi
	jmp	exit

	.text
/* ---------------- memory: blocks with a 32-byte header [size, next, free] ---------------- */
	.globl	malloc, free, calloc, realloc
malloc:
	addq	$15, %rdi
	andq	$-16, %rdi
	movq	prim(%rip), %rax
1:	testq	%rax, %rax
	jz	9f
	cmpl	$0, 16(%rax)
	je	2f
	movq	(%rax), %rcx
	cmpq	%rdi, %rcx
	jb	2f
	leaq	64(%rdi), %rdx                     /* is enough left to split it? */
	cmpq	%rdx, %rcx
	jb	3f
	leaq	32(%rax,%rdi), %rdx                /* the rest becomes a free block */
	subq	%rdi, %rcx
	subq	$32, %rcx
	movq	%rcx, (%rdx)
	movq	8(%rax), %rcx
	movq	%rcx, 8(%rdx)
	movl	$1, 16(%rdx)
	movq	%rdx, 8(%rax)
	movq	%rdi, (%rax)
3:	movl	$0, 16(%rax)
	addq	$32, %rax
	ret
2:	movq	8(%rax), %rax
	jmp	1b
9:	xorl	%eax, %eax
	ret

free:                                      /* I free it, then join the free neighbours */
	testq	%rdi, %rdi
	jz	9f
	movl	$1, -16(%rdi)
	movq	prim(%rip), %rax
1:	testq	%rax, %rax
	jz	9f
2:	cmpl	$0, 16(%rax)
	je	3f
	movq	8(%rax), %rdx
	testq	%rdx, %rdx
	jz	3f
	cmpl	$0, 16(%rdx)
	je	3f
	movq	(%rdx), %rcx
	addq	$32, %rcx
	addq	%rcx, (%rax)
	movq	8(%rdx), %rcx
	movq	%rcx, 8(%rax)
	jmp	2b
3:	movq	8(%rax), %rax
	jmp	1b
9:	ret

calloc:
	movq	%rdi, %rax
	imulq	%rsi, %rax
	pushq	%rax
	movq	%rax, %rdi
	call	malloc
	popq	%rcx
	testq	%rax, %rax
	jz	1f
	movq	%rax, %rdx
	movq	%rax, %rdi
	xorl	%eax, %eax
	rep stosb
	movq	%rdx, %rax
	cmpl	$0, fb_wait(%rip)                  /* Toor7-99: the first piece asked for after .in was opened is the copy of the picture (Screen.Open) */
	je	1f
	movl	$0, fb_wait(%rip)
	movq	%rax, fb_copy(%rip)
1:	ret
	.globl	fb_copy
	.data
	.p2align 3
fb_copy: .quad	0
fb_wait: .long	0
	.text

realloc:
	testq	%rdi, %rdi
	jnz	1f
	movq	%rsi, %rdi
	jmp	malloc
1:	movq	-32(%rdi), %rax
	cmpq	%rsi, %rax
	jb	2f
	movq	%rdi, %rax
	ret
2:	pushq	%rbx
	pushq	%r12
	pushq	%r13
	movq	%rdi, %rbx
	movq	%rax, %r12
	movq	%rsi, %rdi
	call	malloc
	movq	%rax, %r13
	testq	%rax, %rax
	jz	3f
	movq	%rax, %rdi
	movq	%rbx, %rsi
	movq	%r12, %rcx
	rep movsb
	movq	%rbx, %rdi
	call	free
3:	movq	%r13, %rax
	popq	%r13
	popq	%r12
	popq	%rbx
	ret

	.globl	memset, memcpy, memmove
memset:
	movq	%rdi, %r8
	movl	%esi, %eax
	movq	%rdx, %rcx
	rep stosb
	movq	%r8, %rax
	ret
memcpy:
	movq	%rdi, %rax
	movq	%rdx, %rcx
	rep movsb
	ret
memmove:
	movq	%rdi, %rax
	movq	%rdx, %rcx
	cmpq	%rsi, %rdi
	jbe	1f
	leaq	-1(%rdi,%rdx), %rdi                /* back, from the start */
	leaq	-1(%rsi,%rdx), %rsi
	std
	rep movsb
	cld
	ret
1:	rep movsb
	ret

/* ---------------- strings ---------------- */
	.globl	strlen, strcpy, strcat, strcmp, getenv
strlen:
	xorl	%eax, %eax
1:	cmpb	$0, (%rdi,%rax)
	je	2f
	incq	%rax
	jmp	1b
2:	ret
strcpy:
	movq	%rdi, %rax
	xorl	%ecx, %ecx
1:	movb	(%rsi,%rcx), %dl
	movb	%dl, (%rdi,%rcx)
	incq	%rcx
	testb	%dl, %dl
	jnz	1b
	ret
strcat:
	pushq	%rdi
	pushq	%rsi
	subq	$8, %rsp
	call	strlen
	addq	$8, %rsp
	popq	%rsi
	movq	(%rsp), %rdi
	addq	%rax, %rdi
	call	strcpy
	popq	%rax
	ret
strcmp:
1:	movzbl	(%rdi), %eax
	movzbl	(%rsi), %ecx
	testl	%eax, %eax
	jz	2f
	cmpl	%ecx, %eax
	jne	2f
	incq	%rdi
	incq	%rsi
	jmp	1b
2:	subl	%ecx, %eax
	ret
getenv:                                    /* only EULA_ECRAN: "/fairy" */
	leaq	s_eula(%rip), %rsi
1:	movb	(%rsi), %al
	cmpb	(%rdi), %al
	jne	9f
	testb	%al, %al
	jz	2f
	incq	%rsi
	incq	%rdi
	jmp	1b
2:	leaq	s_fairy(%rip), %rax
	ret
9:	xorl	%eax, %eax
	ret

/* ---------------- files: FILE = [h, writing, n, pos] + 512 bytes ---------------- */
	.globl	fflush, fputc, putchar, puts, fgetc, fopen, fclose, remove
fflush:
	testq	%rdi, %rdi
	jnz	1f
	leaq	f_out(%rip), %rdi
1:	cmpl	$0, 4(%rdi)
	je	9f
	movl	8(%rdi), %edx
	testl	%edx, %edx
	jz	9f
	pushq	%rdi
	leaq	16(%rdi), %rsi
	movslq	(%rdi), %rdi
	movl	$1, %eax
	syscall
	popq	%rdi
	movl	$0, 8(%rdi)
9:	xorl	%eax, %eax
	ret
fputc:                                     /* (c, f) */
	movslq	8(%rsi), %rax
	movb	%dil, 16(%rsi,%rax)
	incl	%eax
	movl	%eax, 8(%rsi)
	movzbl	%dil, %edi
	pushq	%rdi
	cmpl	$512, %eax
	je	2f
	leaq	f_out(%rip), %rcx
	cmpq	%rcx, %rsi
	jne	3f
	cmpl	$10, (%rsp)
	jne	3f
2:	movq	%rsi, %rdi
	call	fflush
3:	popq	%rax
	ret
putchar:
	leaq	f_out(%rip), %rsi
	jmp	fputc
puts:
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
fgetc:
	cmpl	$0, 4(%rdi)
	jne	8f
	movl	12(%rdi), %eax
	cmpl	8(%rdi), %eax
	jl	2f
	pushq	%rdi                               /* the buffer is empty: I read the next piece */
	leaq	16(%rdi), %rsi
	movslq	(%rdi), %rdi
	movl	$16384, %edx                       /* Toor7-90: 16 KB at a time, not 512 bytes: pictures and books open sooner */
	movl	$2, %eax
	syscall
	popq	%rdi
	testq	%rax, %rax
	jle	8f
	movl	%eax, 8(%rdi)
	movl	$0, 12(%rdi)
2:	movslq	12(%rdi), %rax
	movzbl	16(%rdi,%rax), %ecx
	incl	12(%rdi)
	movl	%ecx, %eax
	ret
8:	movl	$-1, %eax
	ret
fopen:                                     /* (name, mode) */
	pushq	%rbx
	pushq	%r12
	subq	$8, %rsp
	xorl	%r12d, %r12d
	movb	(%rsi), %al
	cmpb	$'w', %al
	je	1f
	cmpb	$'a', %al
	jne	2f
1:	movl	$1, %r12d
2:	movl	%r12d, %esi
	movl	$3, %eax
	syscall
	testl	%eax, %eax
	js	8f
	movl	%eax, %ebx
	movl	$16400, %edi
	call	malloc
	testq	%rax, %rax
	jz	7f
	movl	%ebx, (%rax)
	movl	%r12d, 4(%rax)
	movq	$0, 8(%rax)
	jmp	9f
7:	movslq	%ebx, %rdi
	movl	$4, %eax
	syscall
8:	xorl	%eax, %eax
9:	addq	$8, %rsp
	popq	%r12
	popq	%rbx
	ret
fclose:
	testq	%rdi, %rdi
	jz	8f
	pushq	%rdi
	call	fflush
	movq	(%rsp), %rdi
	movslq	(%rdi), %rdi
	movl	$4, %eax
	syscall
	popq	%rdi
	subq	$8, %rsp
	call	free
	addq	$8, %rsp
	xorl	%eax, %eax
	ret
8:	movl	$-1, %eax
	ret
remove:                                    /* (name): Toor7-98; until now it did nothing. 0, or -1 */
	movq	%rdi, %rsi
	movl	$5, %edi
	movl	$14, %eax
	syscall
	ret

/* ---------------- the fairy's screen: 100 = .fb, 101 = .in ---------------- */
	.globl	open, close, lseek, mmap, munmap
	.weak	fb_rows
open:
	pushq	%rdi
	call	strlen
	popq	%rdi
	cmpq	$3, %rax
	jb	8f
	leaq	(%rdi,%rax), %rdx
	cmpb	$'.', -3(%rdx)
	jne	8f
	xorl	%esi, %esi
	cmpb	$'f', -2(%rdx)
	jne	1f
	cmpb	$'b', -1(%rdx)
	je	2f
	jmp	8f
1:	cmpb	$'i', -2(%rdx)
	jne	8f
	cmpb	$'n', -1(%rdx)
	jne	8f
	movl	$1, %esi
2:	pushq	%rsi
	movq	%rsi, %rdi
	testl	%esi, %esi
	jnz	3f
	movq	$fb_rows, %rdi                     /* Toor7-99: .fb: so many rows more, under the picture, not shown (mesh8.s of Pixipogo; the others: 0) */
	shlq	$8, %rdi
3:	xorl	%esi, %esi
	xorl	%edx, %edx
	movl	$11, %eax
	syscall
	popq	%rsi
	testq	%rax, %rax
	js	8f
	leaq	ecran_lung(%rip), %rcx
	movq	%rax, (%rcx,%rsi,8)
	leal	100(%rsi), %eax
	ret
8:	movl	$-1, %eax
	ret
close:
munmap:
	xorl	%eax, %eax
	ret
lseek:
	leal	-100(%rdi), %ecx
	cmpl	$1, %ecx
	ja	8f
	leaq	ecran_lung(%rip), %rax
	movq	(%rax,%rcx,8), %rax
	ret
8:	movq	$-1, %rax
	ret
mmap:                                      /* the handle in r8 */
	leal	-100(%r8), %ecx
	cmpl	$1, %ecx
	ja	8f
	leaq	ecran_lung(%rip), %rax
	cmpq	$0, (%rax,%rcx,8)
	jle	8f
	movabsq	$0x8040000000, %rax
	testl	%ecx, %ecx
	jz	1f
	movl	$1, fb_wait(%rip)
	movabsq	$0x8080000000, %rax
1:	ret
8:	movq	$-1, %rax
	ret

/* the network is not in ring 3 yet */
	.globl	socket, setsockopt, bind, listen, accept4, recv, send, poll
socket:
setsockopt:
bind:
listen:
accept4:
recv:
send:
	movq	$-1, %rax
	ret
poll:
	xorl	%eax, %eax
	ret

/* ---------------- time ---------------- */
	.globl	clock_gettime, usleep, exit, abort
clock_gettime:                             /* (clock, ts) */
	movq	%rsi, %r8
	movl	$5, %eax
	syscall
	xorl	%edx, %edx
	movl	$1000, %ecx
	divq	%rcx
	movq	%rax, (%r8)
	imulq	$1000000, %rdx, %rdx
	movq	%rdx, 8(%r8)
	xorl	%eax, %eax
	ret
usleep:
	movl	%edi, %eax
	addq	$999, %rax
	xorl	%edx, %edx
	movl	$1000, %ecx
	divq	%rcx
	movq	%rax, %rdi
	movl	$6, %eax
	syscall
	xorl	%eax, %eax
	ret
abort:
	movl	$134, %edi
exit:
	pushq	%rdi
	xorl	%edi, %edi
	call	fflush
	popq	%rdi
	xorl	%eax, %eax
	syscall
1:	jmp	1b

/* ---------------- mathematics: the simple ones here, the rest in Maths1 (Oberon) ---------------- */
	.globl	fabs, sqrt, floor, ceil, sin, cos, tan, exp, log, pow, atan, atan2
fabs:
	andpd	fara_semn(%rip), %xmm0
	ret
sqrt:
	sqrtsd	%xmm0, %xmm0
	ret
floor:
	movq	%xmm0, %rax
	shrq	$52, %rax
	andl	$0x7FF, %eax
	cmpl	$1075, %eax                        /* |x| >= 2^52, inf or NaN: already an integer */
	jae	9f
	cvttsd2si %xmm0, %rax
	cvtsi2sd %rax, %xmm1
	ucomisd	%xmm0, %xmm1
	jbe	1f
	subsd	unu(%rip), %xmm1
1:	movapd	%xmm1, %xmm0
9:	ret
ceil:
	xorpd	semn48(%rip), %xmm0
	subq	$8, %rsp
	call	floor
	addq	$8, %rsp
	xorpd	semn48(%rip), %xmm0
	ret
sin:	jmp	"Maths1.Sin"
cos:	jmp	"Maths1.Cos"
tan:	jmp	"Maths1.Tan"
exp:	jmp	"Maths1.Exp"
log:	jmp	"Maths1.Ln"
pow:	jmp	"Maths1.Pow"
atan:	jmp	"Maths1.Atan"
atan2:	jmp	"Maths1.Atan2"

/* ---- printf ---- */
	.globl	printf
printf:                                    /* printf(fmt, ...): makes a va_list and calls vprintf */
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
	movl	$8, -32(%rbp)                      /* gp_offset: fmt is already taken */
	movl	$48, -28(%rbp)                     /* fp_offset */
	leaq	-32(%rbp), %rsi
	call	vprintf
	leave
	ret

/* vprintf(fmt, ap): %d %i %u %x %X %p %s %c %g %%, with width (N or *), '-', '0', 'l'/'ll'/'z'. rbx fmt, r12
   ap, r13 how many characters, r14d the width, r15d: bit0 '-', bit1 '0', bit2 long */
	.globl	vprintf
vprintf:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	pushq	%r14
	pushq	%r15
	subq	$56, %rsp                          /* -96(%rbp) .. : the number buffer (40 bytes) */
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
12:	movzbl	(%rbx), %eax                       /* flags */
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
15:	movzbl	(%rbx), %eax                       /* the width, as digits */
	subl	$'0', %eax
	cmpl	$9, %eax
	ja	16f
	imull	$10, %r14d, %r14d
	addl	%eax, %r14d
	incq	%rbx
	jmp	15b
16:	cmpb	$'.', (%rbx)                       /* the precision: we skip it */
	jne	17f
161:	incq	%rbx
	movzbl	(%rbx), %eax
	subl	$'0', %eax
	cmpl	$9, %eax
	jbe	161b
17:	movzbl	(%rbx), %eax                       /* the size */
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
	movl	$'%', %edi                         /* '%' at the end */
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
	movl	%eax, %edi                         /* %% or unknown: we write it */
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
23:	call	gp48                               /* %p: 0x + hex */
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
	movl	%r14d, %ecx                        /* spaces in front (right aligned) */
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
244:	cmpl	$0, -68(%rbp)                      /* left aligned: spaces after */
	jle	10b
	movl	$' ', %edi
	call	pc48
	decl	-68(%rbp)
	jmp	244b
25:	call	gp48                               /* %c */
	movzbl	%al, %edi
	call	pc48
	jmp	10b
26:	call	fp48                               /* %g: a real number, at most 6 decimals (without the trailing zeros) */
	movl	%r14d, lat_r(%rip)                 /* first into a buffer, so that I can apply the width (%*g) */
	movl	%r15d, fl_r(%rip)
	movl	$0, n_r(%rip)
	movb	$1, mod_r(%rip)
	call	real48
	movb	$0, mod_r(%rip)
	movl	lat_r(%rip), %eax
	subl	n_r(%rip), %eax
	movl	%eax, -68(%rbp)                    /* how many spaces */
	testl	$1, fl_r(%rip)
	jnz	262f
261:	cmpl	$0, -68(%rbp)
	jle	262f
	movl	$' ', %edi
	call	pc48
	decl	-68(%rbp)
	jmp	261b
262:	xorl	%eax, %eax
	movl	%eax, -72(%rbp)
263:	movl	-72(%rbp), %eax
	cmpl	n_r(%rip), %eax
	jge	264f
	leaq	tampon_r(%rip), %rcx
	movzbl	(%rcx,%rax), %edi
	incl	-72(%rbp)
	call	pc48
	jmp	263b
264:	testl	$1, fl_r(%rip)
	jz	10b
265:	cmpl	$0, -68(%rbp)
	jle	10b
	movl	$' ', %edi
	call	pc48
	decl	-68(%rbp)
	jmp	265b
90:	movl	%r13d, %eax
	addq	$56, %rsp
	popq	%r15
	popq	%r14
	popq	%r13
	popq	%r12
	popq	%rbx
	popq	%rbp
	ret

pc48:                                      /* one character (edi) through putchar; we count */
	incl	%r13d
	cmpb	$0, mod_r(%rip)
	jne	1f
	jmp	putchar
1:	movslq	n_r(%rip), %rax                    /* into the buffer (at most 63) */
	cmpl	$63, %eax
	jae	2f
	leaq	tampon_r(%rip), %rcx
	movb	%dil, (%rcx,%rax)
	incl	n_r(%rip)
2:	ret

gp48:                                      /* the next integer argument from the va_list (r12) -> rax */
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

fp48:                                      /* the next real argument -> xmm0 */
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

num48:                                     /* rax unsigned, r8d negative, r9d the base; the width r14d, the flags r15d */
	pushq	%rbx
	pushq	%r12
	subq	$40, %rsp                          /* the digits, from the end */
	movq	%rax, %rcx
	xorl	%r12d, %r12d                       /* how many digits */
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
	movl	%r14d, %ebx                        /* how much we pad */
	subl	%r12d, %ebx
	subl	%r8d, %ebx
	testl	$3, %r15d                          /* no '-' and no '0': spaces in front */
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
3:	testl	$1, %r15d                          /* '0' (no '-'): zeros */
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
5:	testl	$1, %r15d                          /* '-': spaces after */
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

pc48r:                                     /* pc48 with the registers of num48 kept (r8, r9 are lost in putchar) */
	pushq	%r8
	pushq	%r9
	subq	$8, %rsp
	call	pc48
	addq	$8, %rsp
	popq	%r9
	popq	%r8
	ret

real48:                                    /* xmm0: [-]integer[.decimals] */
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
1:	cvttsd2si %xmm0, %rax                      /* the integer part */
	cvtsi2sd %rax, %xmm1
	subsd	%xmm1, %xmm0
	mulsd	milion48(%rip), %xmm0
	addsd	jumate48(%rip), %xmm0
	cvttsd2si %xmm0, %rcx                      /* the decimals, as a 6-digit integer */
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
	movl	$6, %edx                           /* we remove the trailing zeros */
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
	movl	8(%rsp), %r14d                     /* with leading zeros, as many as the decimals */
	movl	$2, %r15d
	xorl	%r8d, %r8d
	movl	$10, %r9d
	call	num48
9:	addq	$24, %rsp
	ret

/* ---------------- data ---------------- */
	.section .rodata
s_null:	.asciz	"(null)"
hexa48:	.asciz	"0123456789abcdef"
s_eula:	.asciz	"EULA_ECRAN"
s_fairy:	.asciz	"/fairy"
	.balign	16
semn48:	.quad	0x8000000000000000, 0
fara_semn: .quad 0x7FFFFFFFFFFFFFFF, 0
milion48:	.double	1000000.0
jumate48:	.double	0.5
unu:	.double	1.0

	.data
	.balign	16
	.globl	stdin, stdout, stderr
stdin:	.quad	f_in
stdout:	.quad	f_out
stderr:	.quad	f_out
f_in:	.long	0, 0, 0, 0
	.space	512
f_out:	.long	1, 1, 0, 0
	.space	512

	.bss
	.balign	8
prim:	.quad	0
ecran_lung: .quad 0, 0
lat_r:	.long	0
fl_r:	.long	0
n_r:	.long	0
mod_r:	.byte	0
tampon_r: .space 64
