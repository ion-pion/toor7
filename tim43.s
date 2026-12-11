
/* ===================== metal19/32: comutarea sarcinilor =====================
   metal32: decizia e in Oberon (Plan3.Ceas); aici doar se salveaza si se pun la loc registrele. */
	.text
	.globl	tim19
tim19:                                     /* vectorul 32: ceasul (IRQ0) sau cedeaza19 (int $32) */
	pushq	%rax
	pushq	%rbx
	pushq	%rcx
	pushq	%rdx
	pushq	%rsi
	pushq	%rdi
	pushq	%rbp
	pushq	%r8
	pushq	%r9
	pushq	%r10
	pushq	%r11
	pushq	%r12
	pushq	%r13
	pushq	%r14
	pushq	%r15
	subq	$512, %rsp
	fxsave	(%rsp)
	cld
	movq	%rsp, %rdi
	movq	%rsp, %rax
	shrq	$32, %rax
	jnz	tim32_prea_sus              /* stivele sunt sub 4 GB: Plan1 tine adresele in INTEGER */
	call	"Plan3.Ceas"                /* Oberon: intoarce stiva sarcinii care continua */
	movl	%eax, %eax                  /* INTEGER -> adresa de 64 de biti */
	movq	%rax, %rsp
	fxrstor	(%rsp)
	addq	$512, %rsp
	popq	%r15
	popq	%r14
	popq	%r13
	popq	%r12
	popq	%r11
	popq	%r10
	popq	%r9
	popq	%r8
	popq	%rbp
	popq	%rdi
	popq	%rsi
	popq	%rdx
	popq	%rcx
	popq	%rbx
	popq	%rax
	iretq

	.globl	sarcina19_start
sarcina19_start:                           /* prima pornire a unei sarcini noi */
	movq	%r13, %rdi
	call	*%r12
	call	iesire19
1:	hlt
	jmp	1b

tim32_prea_sus:                            /* n-ar trebui sa se intample niciodata */
	cli
2:	hlt
	jmp	2b

/* ---- Nucleu32: ce nu se poate scrie in Oberon ---- */
	.globl	"Nucleu32.Cli"
"Nucleu32.Cli":                            /* intoarce rflags, apoi cli */
	pushfq
	popq	%rax
	cli
	ret
	.globl	"Nucleu32.Flags"
"Nucleu32.Flags":                          /* sti doar daca IF era pornit in rflags (edi) */
	testl	$0x200, %edi
	jz	3f
	sti
3:	ret
	.globl	"Nucleu32.Int32"
"Nucleu32.Int32":
	int	$32
	ret
	.globl	"Nucleu32.Hlt"
"Nucleu32.Hlt":
	sti
	hlt
	ret
