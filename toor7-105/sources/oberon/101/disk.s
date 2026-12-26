/* ---- Toor7-101: files that are written, renamed, taken away; how much room there is; a word for the kernel; SHA-256 ---- */
	.globl	"Mesh8.Bytes"
	.globl	"Mesh8.Info", "Mesh8.Create", "Mesh8.Append", "Mesh8.Store", "Mesh8.Rename", "Mesh8.Delete", "Mesh8.Room", "Mesh8.OnDisk", "Mesh8.Word"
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

