# ---- metal49: raportul unei exceptii in nucleu, in assembly (pana acum: exc18.c, C) ----
/* exc18_raport(cadru): cadrul lasat de exc18_comun - r15 r14 r13 r12 r11 r10 r9 r8 rbp rdi rsi rdx rcx rbx rax
   (0..112), vec 120, err 128, rip 136, cs 144, rflags 152, rsp 160, ss 168. Scrie tot si opreste sistemul. */
	.text
	.globl	exc18_raport
exc18_raport:
	movq	%rdi, %rbx
	andq	$-16, %rsp
	movq	%cr2, %r12
	movq	120(%rbx), %rsi
	movl	%esi, %eax
	andl	$31, %eax
	leaq	nume49x(%rip), %rcx
	movq	(%rcx,%rax,8), %rdx
	addq	%rcx, %rdx
	leaq	e1(%rip), %rdi
	xorl	%eax, %eax
	call	printf
	leaq	e2(%rip), %rdi
	movq	136(%rbx), %rsi
	xorl	%eax, %eax
	call	printf
	leaq	e3(%rip), %rdi
	movl	128(%rbx), %esi
	movl	144(%rbx), %edx
	movl	152(%rbx), %ecx
	xorl	%eax, %eax
	call	printf
	leaq	e4(%rip), %rdi
	movq	160(%rbx), %rsi
	movl	168(%rbx), %edx
	xorl	%eax, %eax
	call	printf
	cmpq	$14, 120(%rbx)
	jne	1f
	movq	128(%rbx), %rax                    /* eroare de pagina: ce fel */
	leaq	p0(%rip), %rdx
	testb	$1, %al
	jz	2f
	leaq	p1(%rip), %rdx
2:	leaq	w0(%rip), %rcx
	testb	$2, %al
	jz	3f
	leaq	w1(%rip), %rcx
3:	leaq	u0(%rip), %r8
	testb	$4, %al
	jz	4f
	leaq	u1(%rip), %r8
4:	leaq	e5(%rip), %rdi
	movq	%r12, %rsi
	xorl	%eax, %eax
	call	printf
1:	leaq	e6(%rip), %rdi
	movq	112(%rbx), %rsi                    /* rax */
	movq	104(%rbx), %rdx                    /* rbx */
	movq	96(%rbx), %rcx                     /* rcx */
	movq	88(%rbx), %r8                      /* rdx */
	xorl	%eax, %eax
	call	printf
	leaq	e7(%rip), %rdi
	movq	80(%rbx), %rsi                     /* rsi */
	movq	72(%rbx), %rdx                     /* rdi */
	movq	64(%rbx), %rcx                     /* rbp */
	xorl	%eax, %eax
	call	printf
	leaq	e8(%rip), %rdi
	movq	56(%rbx), %rsi                     /* r8 */
	movq	48(%rbx), %rdx
	movq	40(%rbx), %rcx
	movq	32(%rbx), %r8                      /* r11 */
	xorl	%eax, %eax
	call	printf
	leaq	e9(%rip), %rdi
	movq	24(%rbx), %rsi                     /* r12 */
	movq	16(%rbx), %rdx
	movq	8(%rbx), %rcx
	movq	0(%rbx), %r8                       /* r15 */
	xorl	%eax, %eax
	call	printf
	leaq	e10(%rip), %rdi
	xorl	%eax, %eax
	call	printf
5:	cli
	hlt
	jmp	5b

	.section .rodata
e1:	.asciz	"\n\n=== metal18: EXCEPTIA %d  %s ===\n"
e2:	.asciz	"RIP=%p  (adresa instructiunii)\n"
e3:	.asciz	"cod eroare=%x  CS=%x  RFLAGS=%x\n"
e4:	.asciz	"RSP=%p  SS=%x\n"
e5:	.asciz	"CR2=%p  (adresa care a dat eroarea)  %s, %s, %s\n"
e6:	.asciz	"RAX=%p RBX=%p RCX=%p RDX=%p\n"
e7:	.asciz	"RSI=%p RDI=%p RBP=%p\n"
e8:	.asciz	"R8=%p R9=%p R10=%p R11=%p\n"
e9:	.asciz	"R12=%p R13=%p R14=%p R15=%p\n"
e10:	.asciz	"=== sistem oprit ===\n"
p0:	.asciz	"pagina lipseste"
p1:	.asciz	"pagina exista (protectie)"
w0:	.asciz	"la citire"
w1:	.asciz	"la scriere"
u0:	.asciz	"din kernel"
u1:	.asciz	"din inelul 3"
x0:	.asciz	"#DE impartire la zero"
x1:	.asciz	"#DB depanare"
x2:	.asciz	"NMI"
x3:	.asciz	"#BP punct de oprire"
x4:	.asciz	"#OF depasire"
x5:	.asciz	"#BR limite"
x6:	.asciz	"#UD instructiune necunoscuta"
x7:	.asciz	"#NM FPU indisponibil"
x8:	.asciz	"#DF eroare dubla"
xq:	.asciz	"?"
x10:	.asciz	"#TS TSS gresit"
x11:	.asciz	"#NP segment absent"
x12:	.asciz	"#SS eroare de stiva"
x13:	.asciz	"#GP protectie generala"
x14:	.asciz	"#PF eroare de pagina"
x16:	.asciz	"#MF eroare FPU"
x17:	.asciz	"#AC aliniere"
x18:	.asciz	"#MC verificare masina"
x19:	.asciz	"#XM eroare SSE"
x20:	.asciz	"#VE virtualizare"
x21:	.asciz	"#CP protectie control"
	.p2align 3
nume49x:
	.quad	x0-nume49x, x1-nume49x, x2-nume49x, x3-nume49x, x4-nume49x, x5-nume49x, x6-nume49x, x7-nume49x
	.quad	x8-nume49x, xq-nume49x, x10-nume49x, x11-nume49x, x12-nume49x, x13-nume49x, x14-nume49x, xq-nume49x
	.quad	x16-nume49x, x17-nume49x, x18-nume49x, x19-nume49x, x20-nume49x, x21-nume49x, xq-nume49x, xq-nume49x
	.quad	xq-nume49x, xq-nume49x, xq-nume49x, xq-nume49x, xq-nume49x, xq-nume49x, xq-nume49x, xq-nume49x
	.text
