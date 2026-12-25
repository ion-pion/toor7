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
