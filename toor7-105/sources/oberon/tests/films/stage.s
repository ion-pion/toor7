
/* ---------- the picture of a film on the screen (Movie2) ----------
   Canvas(VAR p): the points are put into p. Stage(w): straight into what the kernel shows (the screen of the program, 0x8040000000), if its lines have w points.
   Rows makes a line of the film out of two (words, 7 bits after the point), Tint makes points of the screen from such lines. */
	.data
	.balign	8
cv_p:	.quad	0
	.balign	16
cv_l:	.skip	32
	.text
	.globl	"Mesh8.Canvas", "Mesh8.Stage", "Mesh8.Dark", "Mesh8.Now", "Mesh8.Ring", "Mesh8.Rows", "Mesh8.Tint", "Mesh8.Turn8", "Mesh8.Next"
"Mesh8.Canvas":                       /* (VAR p rdi) */
	movq	%rdi, cv_p(%rip)
	ret
"Mesh8.Stage":                        /* (w edi): TRUE: the canvas is the screen of the program */
	movabsq	$0x8040000000, %rax
	cmpl	%edi, 4(%rax)
	jne	9f
	movabsq	$fb_copy, %rcx
	cmpq	$0, (%rcx)                         /* it was never opened */
	je	9f
	addq	$32, %rax
	movq	%rax, cv_p(%rip)
	movl	$1, %eax
	ret
9:	xorl	%eax, %eax
	ret
"Mesh8.Dark":                         /* (at edi, n esi): n black points */
	testl	%esi, %esi
	jle	9f
	movslq	%edi, %rax
	movq	cv_p(%rip), %rdi
	leaq	(%rdi,%rax,4), %rdi
	movl	%esi, %ecx
	xorl	%eax, %eax
	rep stosl
9:	ret
"Mesh8.Ring":                         /* the rows under the picture (the samples of the sound) from the copy to the screen of the program; Screen.Show does it with the picture */
	movabsq	$0x8040000000, %rdx
	movabsq	$fb_copy, %rsi
	movq	(%rsi), %rsi
	testq	%rsi, %rsi
	jz	9f
	movl	8(%rdx), %eax
	subl	$fb_rows, %eax
	js	9f
	movl	4(%rdx), %ecx
	imulq	%rcx, %rax
	leaq	(%rsi,%rax,4), %rsi
	leaq	32(%rdx,%rax,4), %rdi
	imull	$fb_rows, %ecx
	shrl	$1, %ecx
	rep movsq
9:	ret
"Mesh8.Now":                          /* (x0 edi, y0 esi, x1 edx, y1 ecx, hide r8d): this part of the screen of the program is new; the kernel puts it on the glass at once.
                                      hide: without the arrow of the mouse. (An older kernel does not know this call: it sees the new number in a moment) */
	pushq	%rbx
	movl	%esi, %eax
	shll	$16, %eax
	orl	%edi, %eax
	movl	%eax, %ebx
	shll	$16, %ecx
	orl	%edx, %ecx
	pushq	%rcx
	pushq	%r8
	call	"Mesh8.Ring"
	popq	%r10
	popq	%rdx
	movl	%ebx, %esi
	movabsq	$0x8040000000, %rax
	incl	12(%rax)
	movl	$16, %edi
	movl	$11, %eax
	syscall
	popq	%rbx
	ret

/* Next(VAR a; i, n): a[i], and at once a[i] + n in its place, whoever else does the same */
"Mesh8.Next":                         /* rdi a, len, edx i, ecx n */
	movslq	%edx, %rdx
	movl	%ecx, %eax
	lock xaddl %eax, (%rdi,%rdx,4)
	ret

/* Turn8(VAR d; da, ds; s; sa, ss, n, db): n blocks of 8 x 8 side by side (from s[sa], a line every ss) turned (lines become columns): the first at d[da],
   a line every ds, the next ones db further. The steps may be below 0 */
"Mesh8.Turn8":                        /* rdi d, len, edx da, ecx ds, r8 s, r9d len; 8 sa, 16 ss, 24 n, 32 db */
	pushq	%rbx
	pushq	%rbp
	pushq	%r12
	pushq	%r13
	movslq	%edx, %rdx
	leaq	(%rdi,%rdx), %rbx
	movslq	%ecx, %r11
	movslq	40(%rsp), %rax
	leaq	(%r8,%rax), %rbp
	movslq	48(%rsp), %rax
	movl	56(%rsp), %r12d
	movslq	64(%rsp), %r13
1:	movq	%rbp, %rsi
	movq	%rbx, %rdx
	call	fm_turn
	addq	$8, %rbp
	addq	%r13, %rbx
	decl	%r12d
	jnz	1b
	popq	%r13
	popq	%r12
	popq	%rbp
	popq	%rbx
	ret

/* ---------- a piece of work for the second processor (Toor7-103) ----------
   TwinGo(p): p (a procedure without parameters that calls nothing of the system) begins there, on a stack of its own; 1 = it goes, else: there is no second one.
   TwinState(): 0 none, 1 it rests, 2 it works, 3 it fell. TwinStop: it stops where it is */
	.bss
	.balign	64
tn_s:	.skip	131072
tn_top:
tn_p:	.skip	8
	.text
	.globl	"Mesh8.TwinGo", "Mesh8.TwinState", "Mesh8.TwinStop"
"Mesh8.TwinGo":                       /* (p rdi) */
	movq	%rdi, tn_p(%rip)
	xorl	%esi, %esi
	leaq	tn_begin(%rip), %rdx
	leaq	tn_top(%rip), %r10
1:	xorl	%r8d, %r8d
	movl	$15, %edi
	movl	$14, %eax
	syscall
	ret
"Mesh8.TwinState":
	movl	$1, %esi
	xorl	%edx, %edx
	xorl	%r10d, %r10d
	jmp	1b
"Mesh8.TwinStop":
	movl	$2, %esi
	xorl	%edx, %edx
	xorl	%r10d, %r10d
	jmp	1b
tn_begin:
	call	*tn_p(%rip)
	movl	$5, %eax                           /* any call: it is done */
	syscall
1:	jmp	1b
