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
