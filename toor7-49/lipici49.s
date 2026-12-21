/* ===================== metal49: lipiciul nucleului, in assembly (pana acum: plan48.c, C) =====================
   Ce face, pe scurt:
   - tabelul programelor de inel 3 (sarcini49): memoria lor, tabelele de pagini (CR3), celula de pe ecran
   - pornirea planificatorului (plan19_porneste): memoria, ecranul, sarcinile idle / ceas / panouri / cub / retea
   - malloc / free / calloc / realloc peste Memorie2 (Oberon), printf cu lacat, usleep
   - spatiile de memorie ale programelor (la 512 GB, pagini de 2 MB), syscall (STAR/LSTAR), impartirea argumentelor
   - raportul unei exceptii din inelul 3
   - pixelii panourilor (celulele zanelor pe ecran, sageata, punctele), ecranul si intrarea fiecarei zane
   - fopen / fgetc / fputc / fclose / remove peste Fisiere2 (Oberon), cu lacat
   - arena lui Cub (112 MB), Nucleu30 / 31 / 33 / 35 / 36 / 37 / 38: ce le da nucleul modulelor Oberon
   Sarcinile "panouri", "cub" (COM2) si "retea", plus linia de pornire, sunt in Oberon: Lipici1.Mod.
   Pion & Claude, 11.12.2026 */

	.set	MAX49, 64
	.set	S49, 128                           /* marimea unei intrari din sarcini49 */
	.set	O_MEM, 0                           /* blocul malloc cu memoria programului (0 = sarcina de kernel) */
	.set	O_FIZ, 8                           /* memoria lui, aliniata la 2 MB */
	.set	O_TAB, 16                          /* blocul cu tabelele de pagini */
	.set	O_CR3, 24
	.set	O_MAR, 32                          /* cata memorie are, de la 512 GB */
	.set	O_FEL, 40                          /* celula dorita: 0 tot, 1 jumatate, 2 sfert */
	.set	O_PAN, 44                          /* panoul (0 = fara celula) */
	.set	O_CX, 48
	.set	O_CY, 52
	.set	O_CW, 56
	.set	O_CH, 60
	.set	O_FBM, 64                          /* blocul cu ecranul zanei */
	.set	O_FB, 72                           /* .fb (antet + pixeli) */
	.set	O_IN, 80                           /* .in (64 de numere) */
	.set	O_FBL, 88                          /* marimea lui .fb */
	.set	BAZA, 0x8000000000                 /* 512 GB */
	.set	PAG, 0x200000                      /* 2 MB */
	.set	FOND, 0x0E0E16

	.text
/* ---------- legaturile vechi spre Plan3 ---------- */
	.globl	lacat19, deschide19, cedeaza19, dormi19, iesire19, sarcina19_traieste
lacat19:	jmp	"Plan3.Lacat"
deschide19:	jmp	"Plan3.Deschide"
cedeaza19:	jmp	"Plan3.Cedeaza"
iesire19:	jmp	"Plan3.Iesire"
sarcina19_traieste:
	jmp	"Plan3.Traieste"                   /* intoarce BOOLEAN in al */
dormi19:                                   /* (ms): doarme; inainte de planificator, asteapta */
	pushq	%rbx
	movl	%edi, %ebx
	call	"Plan3.Activ"
	testb	%al, %al
	jnz	1f
	imull	$1000, %ebx, %edi
	call	asteapta43
	popq	%rbx
	ret
1:	movl	%ebx, %edi
	popq	%rbx
	jmp	"Plan3.Dormi"

/* intrarea sarcinii id in tabel -> rax (0 daca id nu e bun) */
s49:	xorl	%eax, %eax
	cmpl	$MAX49, %edi
	jae	1f
	movslq	%edi, %rax
	shlq	$7, %rax
	leaq	sarcini49(%rip), %r11
	addq	%r11, %rax
1:	ret

/* sarcina curenta -> rax (intrarea ei) */
cur49:	subq	$8, %rsp
	call	"Plan3.Curenta"
	addq	$8, %rsp
	movl	%eax, %edi
	jmp	s49

/* ---------- Nucleu32: CR3 si TSS la comutare, curatenia ---------- */
	.globl	"Nucleu32.Spatiu", "Nucleu32.Curata", "Nucleu32.init"
"Nucleu32.init":
	ret
"Nucleu32.Spatiu":                         /* (id, varf): chemata din Plan3.Ceas, cu intreruperile oprite */
	call	s49
	movq	O_CR3(%rax), %rcx
	testq	%rcx, %rcx
	jz	1f
	movl	%esi, %edx                         /* TSS.rsp0 = varful stivei de kernel a sarcinii */
	movq	%rdx, tss18+4(%rip)
	jmp	2f
1:	leaq	pml4(%rip), %rcx
2:	cmpq	cr3_49(%rip), %rcx
	je	3f
	movq	%rcx, cr3_49(%rip)
	movq	%rcx, %cr3
3:	ret

"Nucleu32.Curata":                         /* (id): din idle, cu lacatul pus: memoria programului, fisierele, Cub */
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	movl	%edi, %r12d
	call	s49
	movq	%rax, %rbx
	cmpq	$0, O_MEM(%rbx)
	je	1f
	movq	O_MEM(%rbx), %rdi
	call	free
	movq	O_TAB(%rbx), %rdi
	call	free
	movq	O_FBM(%rbx), %rdi
	call	free
1:	xorl	%eax, %eax
	movq	%rax, O_MEM(%rbx)
	movq	%rax, O_TAB(%rbx)
	movq	%rax, O_CR3(%rbx)
	movq	%rax, O_MAR(%rbx)
	movq	%rax, O_FBM(%rbx)
	movq	%rax, O_FB(%rbx)
	movq	%rax, O_IN(%rbx)
	movl	%r12d, %edi
	call	"Apel2.InchideTot"
	leal	16(%r12), %edi                     /* fid-urile zanei in Cub */
	call	"Cub3.Uita"
	popq	%r13
	popq	%r12
	popq	%rbx
	ret

/* ---------- o sarcina noua ----------
   creeaza49(rip rdi, cs esi, ss edx, rsp_u rcx, r12 r8, r13 r9, [rsp+8] nume, [rsp+16] cuanta, [rsp+24] u, [rsp+32] loc)
   Plan3.Noua face stiva si cadrul; aici punem ce are 64 de biti. u (struct u49): mem, fiz, tab, cr3, marime, rdi, rsi */
creeaza49:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	pushq	%r14
	pushq	%r15
	subq	$24, %rsp
	movq	%rdi, -48(%rbp)                    /* rip */
	movl	%esi, -52(%rbp)                    /* cs */
	movl	%edx, -56(%rbp)                    /* ss */
	movq	%rcx, %r14                         /* rsp_u */
	movq	%r8, %r12
	movq	%r9, %r13
	call	"Plan3.Lacat"
	movl	40(%rbp), %edi                     /* loc */
	movl	-52(%rbp), %esi
	movl	-56(%rbp), %edx
	movl	16(%rbp), %ecx                     /* nume (sub 2 GB) */
	movl	24(%rbp), %r8d                     /* cuanta */
	call	"Plan3.Noua"
	movl	%eax, %r15d                        /* id */
	testl	%eax, %eax
	jns	1f
	call	"Plan3.Deschide"
	movl	$-1, %eax
	jmp	9f
1:	movl	%r15d, %edi
	call	"Plan3.Cadru"
	movl	%eax, %ebx
	addq	$512, %rbx                         /* r15, r14, r13, r12 ... rax, rip, cs, rflags, rsp, ss */
	movq	-48(%rbp), %rax
	movq	%rax, 120(%rbx)                    /* reg[15] = rip */
	testq	%r14, %r14
	jz	2f
	movq	%r14, 144(%rbx)                    /* reg[18] = rsp */
2:	movq	%r12, 24(%rbx)                     /* reg[3] = r12 */
	movq	%r13, 16(%rbx)                     /* reg[2] = r13 */
	movl	%r15d, %edi
	call	s49
	movq	%rax, %rdi                         /* intrarea curata */
	movq	%rax, %r12
	xorl	%eax, %eax
	movl	$S49, %ecx
	rep stosb
	movq	32(%rbp), %rsi                     /* u */
	testq	%rsi, %rsi
	jz	3f
	movq	0(%rsi), %rax
	movq	%rax, O_MEM(%r12)
	movq	8(%rsi), %rax
	movq	%rax, O_FIZ(%r12)
	movq	16(%rsi), %rax
	movq	%rax, O_TAB(%r12)
	movq	24(%rsi), %rax
	movq	%rax, O_CR3(%r12)
	movq	32(%rsi), %rax
	movq	%rax, O_MAR(%r12)
	movq	40(%rsi), %rax
	movq	%rax, 72(%rbx)                     /* reg[9] = rdi: inceputul memoriei libere */
	movq	48(%rsi), %rax
	movq	%rax, 80(%rbx)                     /* reg[10] = rsi: unde incepe stiva */
3:	movl	%r15d, %edi
	call	"Plan3.Porneste"
	call	"Plan3.Deschide"
	movl	%r15d, %eax
9:	addq	$24, %rsp
	popq	%r15
	popq	%r14
	popq	%r13
	popq	%r12
	popq	%rbx
	popq	%rbp
	ret

/* sarcina19_noua(fn, arg, nume, cuanta): o sarcina de kernel (pornita prin sarcina19_start: rdi = arg, call fn) */
	.globl	sarcina19_noua
sarcina19_noua:
	movl	$-1, %eax
	jmp	nou49
nou49:                                     /* eax = locul (-1 oriunde) */
	subq	$8, %rsp
	pushq	%rax                               /* loc */
	pushq	$0                                 /* u */
	pushq	%rcx                               /* cuanta */
	pushq	%rdx                               /* nume */
	movq	%rdi, %r8                          /* r12 = fn */
	movq	%rsi, %r9                          /* r13 = arg */
	leaq	sarcina19_start(%rip), %rdi
	movl	$0x08, %esi
	movl	$0x10, %edx
	xorl	%ecx, %ecx
	call	creeaza49
	addq	$40, %rsp
	ret

idle49:	jmp	"Plan3.Idle"
ceas49:	jmp	"Plan3.CeasDeFundal"

/* ---------- pornire / oprire ---------- */
	.globl	plan19_porneste, plan19_opreste
plan19_porneste:
	pushq	%rbx
	subq	$16, %rsp
	call	memorie49
	leaq	s_fb(%rip), %rdi                   /* ecranul + IDT + PIC (Ecran1) */
	xorl	%esi, %esi
	call	open
	sidt	(%rsp)
	cmpw	$4095, (%rsp)
	je	1f
	leaq	s_faraidt(%rip), %rdi
	call	metal_puts
	jmp	9f
1:	leaq	pml4(%rip), %rax
	movq	%rax, cr3_49(%rip)
	call	"Plan3.init"
	leaq	idle49(%rip), %rdi                 /* locul 1: idle */
	xorl	%esi, %esi
	leaq	s_idle(%rip), %rdx
	movl	$1, %ecx
	movl	$1, %eax
	call	nou49
	leaq	s_main(%rip), %rdi
	leaq	nirq(%rip), %rsi
	call	"Plan3.PornesteCeasul"
	leaq	ceas49(%rip), %rdi
	xorl	%esi, %esi
	leaq	s_ceas(%rip), %rdx
	movl	$1, %ecx
	call	sarcina19_noua
	call	sys49_porneste
	call	"Cub3.init"
	call	"Apel2.init"
	call	"Panou2.init"
	call	"Tastatura1.init"
	call	"Tastatura1.Porneste"
	call	"Text1.init"
	call	"Fisiere2.init"
	call	"Lipici1.init"
	leaq	"Lipici1.Panouri"(%rip), %rdi      /* porneste= ruleaza din panouri, mai tarziu */
	xorl	%esi, %esi
	leaq	s_panouri(%rip), %rdx
	movl	$2, %ecx
	call	sarcina19_noua
	leaq	"Lipici1.Cub"(%rip), %rdi          /* Cub pe COM2 */
	xorl	%esi, %esi
	leaq	s_cub(%rip), %rdx
	movl	$2, %ecx
	call	sarcina19_noua
	call	"Lipici1.CuRetea"
	testb	%al, %al
	jz	2f
	leaq	"Lipici1.Retea"(%rip), %rdi        /* Cub pe cablu si in browser */
	xorl	%esi, %esi
	leaq	s_retea(%rip), %rdx
	movl	$2, %ecx
	call	sarcina19_noua
2:	leaq	s_salut(%rip), %rdi
	call	metal_puts
9:	addq	$16, %rsp
	popq	%rbx
	ret
plan19_opreste:
	jmp	"Plan3.OpresteCeasul"

/* ---------- memoria (Memorie2, in Oberon) ---------- */
memorie49:                                 /* o data: zona de memorie din harta multiboot */
	cmpb	$0, gata49(%rip)
	jne	9f
	pushq	%rbx
	movl	mb_info(%rip), %edi
	leaq	__bss_end(%rip), %rsi
	addq	$4095, %rsi
	shrq	$12, %rsi
	call	"Memorie2.Zona"
	movl	"Memorie2.zPagini"(%rip), %eax
	cmpl	$4096, %eax                        /* sub 16 MB: fara memorie */
	jl	8f
	movl	"Memorie2.zPagina"(%rip), %ecx
	shlq	$12, %rcx
	movq	%rcx, baza49(%rip)
	movl	%eax, %edx
	shlq	$12, %rdx
	addq	%rcx, %rdx
	movq	%rdx, cap49(%rip)
	shll	$6, %eax
	movl	%eax, %edi
	call	"Memorie2.Porneste"
	movb	$1, gata49(%rip)
	movq	cap49(%rip), %rsi
	subq	baza49(%rip), %rsi
	shrq	$20, %rsi
	movq	baza49(%rip), %rdx
	leaq	s_mem(%rip), %rdi
	xorl	%eax, %eax
	call	printf
8:	popq	%rbx
9:	ret

	.globl	malloc, free, calloc, realloc
malloc:                                    /* (n) -> adresa sau 0; bucati de 64 de octeti */
	pushq	%rbx
	movq	%rdi, %rbx
	cmpb	$0, gata49(%rip)
	jne	1f
	call	"Plan3.Lacat"
	call	memorie49
	call	"Plan3.Deschide"
	cmpb	$0, gata49(%rip)
	je	8f
1:	movabsq	$0x7FFFFFF0-64, %rax
	cmpq	%rax, %rbx
	ja	8f
	call	"Plan3.Lacat"
	leaq	63(%rbx), %rdi
	shrq	$6, %rdi
	call	"Memorie2.Aloca"
	movl	%eax, %ebx
	call	"Plan3.Deschide"
	testl	%ebx, %ebx
	js	8f
	movslq	%ebx, %rax
	shlq	$6, %rax
	addq	baza49(%rip), %rax
	popq	%rbx
	ret
8:	xorl	%eax, %eax
	popq	%rbx
	ret

al49:                                      /* rdi in zona lui Memorie2? -> rax = granula, sau -1 */
	movq	$-1, %rax
	cmpb	$0, gata49(%rip)
	je	1f
	cmpq	baza49(%rip), %rdi
	jb	1f
	cmpq	cap49(%rip), %rdi
	jae	1f
	movq	%rdi, %rax
	subq	baza49(%rip), %rax
	shrq	$6, %rax
1:	ret

free:
	call	al49
	testq	%rax, %rax
	js	1f
	pushq	%rax
	call	"Plan3.Lacat"
	popq	%rdi
	subq	$8, %rsp
	call	"Memorie2.Elibereaza"
	call	"Plan3.Deschide"
	addq	$8, %rsp
1:	ret

calloc:                                    /* (a, b) */
	pushq	%rbx
	imulq	%rsi, %rdi
	movq	%rdi, %rbx
	call	malloc
	testq	%rax, %rax
	jz	1f
	movq	%rax, %rdi
	xorl	%esi, %esi
	movq	%rbx, %rdx
	call	memset
1:	popq	%rbx
	ret

realloc:                                   /* (p, n) */
	testq	%rdi, %rdi
	jnz	1f
	movq	%rsi, %rdi
	jmp	malloc
1:	pushq	%rbx
	pushq	%r12
	pushq	%r13
	movq	%rdi, %r12
	movq	%rsi, %r13
	call	al49
	testq	%rax, %rax
	js	8f
	movq	%rax, %rbx
	call	"Plan3.Lacat"
	movl	%ebx, %edi
	call	"Memorie2.Marime"
	movslq	%eax, %rbx
	shlq	$6, %rbx                           /* cat are blocul */
	call	"Plan3.Deschide"
	cmpq	%rbx, %r13
	jbe	7f
	movq	%r13, %rdi
	call	malloc
	testq	%rax, %rax
	jz	9f
	movq	%rax, %r13
	movq	%rax, %rdi
	movq	%r12, %rsi
	movq	%rbx, %rdx
	call	memcpy43
	movq	%r12, %rdi
	call	free
	movq	%r13, %rax
	jmp	9f
7:	movq	%r12, %rax
	jmp	9f
8:	xorl	%eax, %eax
9:	popq	%r13
	popq	%r12
	popq	%rbx
	ret

	.globl	vprintf
vprintf:                                   /* fara comutare in mijlocul unui rand */
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	movq	%rdi, %r12
	movq	%rsi, %r13
	call	"Plan3.Lacat"
	movq	%r12, %rdi
	movq	%r13, %rsi
	call	vprintf17
	movl	%eax, %ebx
	call	"Plan3.Deschide"
	movl	%ebx, %eax
	popq	%r13
	popq	%r12
	popq	%rbx
	ret

	.globl	usleep
usleep:                                    /* >= 1 ms cu planificatorul pornit: doarme; altfel asteapta */
	pushq	%rbx
	movl	%edi, %ebx
	cmpl	$1000, %ebx
	jb	1f
	call	"Plan3.Activ"
	testb	%al, %al
	jz	1f
	call	"Plan3.Blocat"
	testb	%al, %al
	jnz	1f
	pushfq
	popq	%rax
	testl	$0x200, %eax
	jz	1f
	leal	999(%rbx), %eax
	xorl	%edx, %edx
	movl	$1000, %ecx
	divl	%ecx
	movl	%eax, %edi
	call	dormi19
	xorl	%eax, %eax
	popq	%rbx
	ret
1:	movl	%ebx, %edi
	call	asteapta43
	popq	%rbx
	ret

/* ---------- spatiul de memorie al unui program ----------
   spatiu49(marime rdi, u rsi): marime octeti (multiplu de 2 MB) la 512 GB + tabelele lui. PML4[0] = al kernelului.
   u: mem 0, fiz 8, tab 16, cr3 24, marime 32, rdi 40, rsi 48. Intoarce 1 / 0. */
spatiu49:
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	pushq	%r14
	pushq	%r15
	movq	%rdi, %r12                         /* marime */
	movq	%rsi, %r13                         /* u */
	leaq	PAG(%r12), %rdi
	call	malloc
	testq	%rax, %rax
	jz	8f
	movq	%rax, %r14                         /* m */
	movl	$6*4096, %edi
	call	malloc
	testq	%rax, %rax
	jnz	1f
	movq	%r14, %rdi
	call	free
	jmp	8f
1:	movq	%rax, %r15                         /* t */
	leaq	PAG-1(%r14), %rbx
	andq	$-PAG, %rbx                        /* fiz */
	movq	%rbx, %rdi                         /* memoria programului: zero */
	xorl	%eax, %eax
	movq	%r12, %rcx
	rep stosb
	leaq	4095(%r15), %rdx
	andq	$-4096, %rdx                       /* tabelele: p4, p3, p2, pd_fb, pd_in */
	movq	%rdx, %rdi
	xorl	%eax, %eax
	movl	$5*4096, %ecx
	rep stosb
	leaq	3*4096+7(%rdx), %rax               /* p3[1]: 513 GB, ecranul zanei */
	movq	%rax, 4096+8(%rdx)
	leaq	4*4096+7(%rdx), %rax               /* p3[2]: 514 GB, intrarea zanei */
	movq	%rax, 4096+16(%rdx)
	movq	pml4(%rip), %rax                   /* p4[0]: kernelul, fara U/S */
	movq	%rax, (%rdx)
	leaq	4096+7(%rdx), %rax                 /* p4[1]: programul */
	movq	%rax, 8(%rdx)
	leaq	2*4096+7(%rdx), %rax               /* p3[0] */
	movq	%rax, 4096(%rdx)
	xorl	%ecx, %ecx                         /* p2: pagini mari, utilizator */
	movq	%rbx, %rax
	orq	$0x87, %rax
2:	movq	%rcx, %rsi
	shlq	$21, %rsi
	cmpq	%r12, %rsi
	jae	3f
	movq	%rax, 2*4096(%rdx,%rcx,8)
	addq	$PAG, %rax
	incq	%rcx
	jmp	2b
3:	movq	%r14, 0(%r13)
	movq	%rbx, 8(%r13)
	movq	%r15, 16(%r13)
	movq	%rdx, 24(%r13)
	movq	%r12, 32(%r13)
	movl	$1, %eax
	jmp	9f
8:	xorl	%eax, %eax
9:	popq	%r15
	popq	%r14
	popq	%r13
	popq	%r12
	popq	%rbx
	ret

elib49:                                    /* (u): memoria si tabelele */
	pushq	%rbx
	movq	%rdi, %rbx
	movq	0(%rbx), %rdi
	call	free
	movq	16(%rbx), %rdi
	call	free
	popq	%rbx
	ret

/* sarcina20_utilizator(cod, lung, nume, cuanta): cod independent de pozitie, 4 MB, in inelul 3 (proba21) */
	.globl	sarcina20_utilizator
sarcina20_utilizator:
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	pushq	%r14
	pushq	%r15
	subq	$64, %rsp                          /* u */
	movq	%rdi, %r12
	movl	%esi, %r13d
	movq	%rdx, %r14
	movl	%ecx, %r15d
	cmpl	$2*PAG-65536, %r13d
	ja	8f
	movl	$2*PAG, %edi
	movq	%rsp, %rsi
	call	spatiu49
	testl	%eax, %eax
	jz	8f
	movq	8(%rsp), %rdi                      /* codul, la 512 GB */
	movq	%r12, %rsi
	movl	%r13d, %ecx
	rep movsb
	movabsq	$BAZA, %rax
	leal	15(%r13), %ecx
	andl	$-16, %ecx
	addq	%rax, %rcx
	movq	%rcx, 40(%rsp)                     /* rdi: heap */
	leaq	2*PAG-65536(%rax), %rcx
	movq	%rcx, 48(%rsp)                     /* rsi: stiva */
	pushq	$-1                                /* loc */
	leaq	8(%rsp), %rax
	pushq	%rax                               /* u */
	pushq	%r15                               /* cuanta */
	pushq	%r14                               /* nume */
	movabsq	$BAZA, %rdi
	movl	$0x23, %esi
	movl	$0x1B, %edx
	leaq	2*PAG-8(%rdi), %rcx
	xorl	%r8d, %r8d
	xorl	%r9d, %r9d
	call	creeaza49
	addq	$32, %rsp
	testl	%eax, %eax
	jns	9f
	movq	%rsp, %rdi
	call	elib49
8:	movl	$-1, %eax
9:	addq	$64, %rsp
	popq	%r15
	popq	%r14
	popq	%r13
	popq	%r12
	popq	%rbx
	ret

	.globl	sarcina22_fisier, sarcina23_fisier
sarcina22_fisier:                          /* (nume, cuanta): ELF de pe stick (Elf1, Oberon) */
sarcina23_fisier:
	jmp	"Elf1.Porneste"

/* ---------- exceptii ---------- */
	.globl	exc20_raport
exc20_raport:                              /* (cadru): din kernel -> raportul complet (metal18); din inelul 3 -> oprim sarcina */
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	movq	%rdi, %rbx
	movq	144(%rbx), %rax                    /* cs */
	andl	$3, %eax
	cmpl	$3, %eax
	je	1f
	movl	$0, panou49(%rip)                  /* eroare in kernel: se vede pe ecran */
	movq	%rbx, %rdi
	call	exc18_raport
1:	movq	%cr2, %r13
	call	"Plan3.Curenta"
	movl	%eax, %r12d
	movl	%eax, %edi
	call	"Plan3.Nume"
	movl	%eax, %esi
	testl	%esi, %esi
	jnz	2f
	leaq	s_intrebare(%rip), %rsi
2:	leaq	s_exc1(%rip), %rdi
	movl	%r12d, %edx
	movl	120(%rbx), %ecx                    /* vec */
	xorl	%eax, %eax
	call	printf
	leaq	s_exc2(%rip), %rdi
	movq	136(%rbx), %rsi                    /* rip */
	movabsq	$BAZA, %rax
	movq	%rsi, %rdx
	subq	%rax, %rdx
	movl	128(%rbx), %ecx                    /* err */
	xorl	%eax, %eax
	call	printf
	cmpq	$14, 120(%rbx)
	jne	3f
	leaq	s_exc3(%rip), %rdi
	movq	%r13, %rsi
	xorl	%eax, %eax
	call	printf
3:	leaq	s_exc4(%rip), %rdi
	xorl	%eax, %eax
	call	printf
	call	"Plan3.Iesire"
	popq	%r13
	popq	%r12
	popq	%rbx
	ret

/* ---------- apeluri de sistem ---------- */
sys49_porneste:
	movl	$0xC0000080, %ecx                  /* EFER.SCE */
	rdmsr
	orl	$1, %eax
	wrmsr
	movl	$0xC0000081, %ecx                  /* STAR: kernel 0x08, inel 3 0x18/0x20 */
	xorl	%eax, %eax
	movl	$0x00100008, %edx
	wrmsr
	movl	$0xC0000082, %ecx                  /* LSTAR */
	leaq	sys21_intrare(%rip), %rax
	movq	%rax, %rdx
	shrq	$32, %rdx
	wrmsr
	movl	$0xC0000084, %ecx                  /* SFMASK: IF, DF, TF */
	movl	$0x700, %eax
	xorl	%edx, %edx
	wrmsr
	ret

	.globl	sys21_c
sys21_c:                                   /* (a1..a5, nr): adresele din program (512 GB ...) devin deplasari, cu bitul in m */
	pushq	%rbx
	subq	$48, %rsp
	movq	%rdi, 0(%rsp)
	movq	%rsi, 8(%rsp)
	movq	%rdx, 16(%rsp)
	movq	%rcx, 24(%rsp)
	movq	%r8, 32(%rsp)
	movq	%r9, 40(%rsp)                      /* nr */
	xorl	%ebx, %ebx                         /* m */
	movabsq	$BAZA, %r10
	movabsq	$BAZA+0x80000000, %r11
	xorl	%ecx, %ecx
1:	movq	(%rsp,%rcx,8), %rax
	cmpq	%r10, %rax
	jb	2f
	cmpq	%r11, %rax
	jae	2f
	subq	%r10, %rax
	movq	%rax, (%rsp,%rcx,8)
	btsl	%ecx, %ebx
2:	incl	%ecx
	cmpl	$5, %ecx
	jb	1b
	movl	40(%rsp), %edi
	movl	0(%rsp), %esi
	movl	8(%rsp), %edx
	movl	16(%rsp), %ecx
	movl	24(%rsp), %r8d
	movl	32(%rsp), %r9d
	pushq	%rbx                               /* m (al 7-lea) */
	subq	$8, %rsp
	movq	%rbx, (%rsp)
	call	"Apel2.Apel"
	addq	$16, %rsp
	movslq	%eax, %rax
	addq	$48, %rsp
	popq	%rbx
	ret

/* ---------- linia de pornire ---------- */
	.globl	linia28
linia28:                                   /* linia Limine (daca are '=' sau "cub"), altfel cea scrisa in nucleu */
	movq	mb_info(%rip), %rcx
	testq	%rcx, %rcx
	jz	8f
	testb	$4, (%rcx)
	jz	8f
	movl	16(%rcx), %eax
	testl	%eax, %eax
	jz	8f
	cmpb	$0, (%rax)
	je	8f
	movq	%rax, %rdx
1:	movb	(%rdx), %cl
	testb	%cl, %cl
	jz	8f
	cmpb	$'=', %cl
	je	9f
	cmpb	$'c', %cl
	jne	2f
	cmpb	$'u', 1(%rdx)
	jne	2f
	cmpb	$'b', 2(%rdx)
	je	9f
2:	incq	%rdx
	jmp	1b
8:	leaq	linie28+8(%rip), %rax
9:	ret

/* ---------- pixelii panourilor ---------- */
pixel49:                                   /* eax = culoarea din cadrul zanei, cu rosu/albastru schimbate daca trebuie */
	andl	$0xFFFFFF, %eax
	cmpl	$0, rosu_jos(%rip)
	je	1f
	bswap	%eax
	rorl	$8, %eax
1:	ret

zona49:                                    /* (x0, y0, x1, y1): fondul, apoi celulele panoului curent */
	cmpq	$0, lfb(%rip)
	je	99f
	cmpl	$0, panou49(%rip)
	je	99f
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	pushq	%r14
	pushq	%r15
	subq	$40, %rsp
	movl	%edi, -48(%rbp)
	movl	%esi, -52(%rbp)
	movl	%edx, -56(%rbp)
	movl	%ecx, -60(%rbp)
	call	"Plan3.Lacat"                      /* idle nu poate elibera o zana in timp ce o desenam */
	xorl	%eax, %eax                         /* taiem la ecran */
	cmpl	%eax, -48(%rbp)
	jge	1f
	movl	%eax, -48(%rbp)
1:	cmpl	%eax, -52(%rbp)
	jge	2f
	movl	%eax, -52(%rbp)
2:	movl	lat(%rip), %eax
	cmpl	%eax, -56(%rbp)
	jle	3f
	movl	%eax, -56(%rbp)
3:	movl	ina(%rip), %eax
	cmpl	%eax, -60(%rbp)
	jle	4f
	movl	%eax, -60(%rbp)
4:	movl	-52(%rbp), %r12d                   /* fondul */
5:	cmpl	-60(%rbp), %r12d
	jge	7f
	movslq	%r12d, %rax
	movslq	pas(%rip), %rcx
	imulq	%rcx, %rax
	shlq	$2, %rax
	addq	lfb(%rip), %rax
	movl	-48(%rbp), %ecx
6:	cmpl	-56(%rbp), %ecx
	jge	61f
	movl	$FOND, (%rax,%rcx,4)
	incl	%ecx
	jmp	6b
61:	incl	%r12d
	jmp	5b
7:	movl	$0, -64(%rbp)                      /* q = 0..3 */
8:	movl	panou49(%rip), %edi
	movl	-64(%rbp), %esi
	call	"Panou2.Celula"
	testl	%eax, %eax
	jz	20f
	movl	%eax, %r13d
	cmpl	$2, %r13d
	jl	20f
	movl	%r13d, %edi
	call	"Plan3.Traieste"
	testb	%al, %al
	jz	20f
	movl	%r13d, %edi
	call	s49
	movq	%rax, %rbx
	cmpq	$0, O_FB(%rbx)
	je	20f
	movl	O_PAN(%rbx), %eax
	cmpl	panou49(%rip), %eax
	jne	20f
	movl	O_CX(%rbx), %r14d                  /* a0 = max(x0, cx), a1 = min(x1, cx+cw) */
	cmpl	-48(%rbp), %r14d
	jge	9f
	movl	-48(%rbp), %r14d
9:	movl	O_CX(%rbx), %r15d
	addl	O_CW(%rbx), %r15d
	cmpl	-56(%rbp), %r15d
	jle	10f
	movl	-56(%rbp), %r15d
10:	movl	O_CY(%rbx), %r12d                  /* b0 */
	cmpl	-52(%rbp), %r12d
	jge	11f
	movl	-52(%rbp), %r12d
11:	movl	O_CY(%rbx), %eax                   /* b1 */
	addl	O_CH(%rbx), %eax
	cmpl	-60(%rbp), %eax
	jle	12f
	movl	-60(%rbp), %eax
12:	movl	%eax, -68(%rbp)
13:	cmpl	-68(%rbp), %r12d
	jge	20f
	movslq	%r12d, %rax                        /* randul de pe ecran */
	movslq	pas(%rip), %rcx
	imulq	%rcx, %rax
	shlq	$2, %rax
	addq	lfb(%rip), %rax
	movq	%rax, %r8
	movl	%r12d, %eax                        /* randul din celula: (y - cy) * cw - cx */
	subl	O_CY(%rbx), %eax
	imull	O_CW(%rbx), %eax
	subl	O_CX(%rbx), %eax
	movslq	%eax, %rax
	shlq	$2, %rax
	movq	O_FB(%rbx), %r9
	leaq	32(%r9,%rax), %r9
	movl	%r14d, %ecx
14:	cmpl	%r15d, %ecx
	jge	15f
	movslq	%ecx, %rdx
	movl	(%r9,%rdx,4), %eax
	call	pixel49
	movl	%eax, (%r8,%rdx,4)
	incl	%ecx
	jmp	14b
15:	incl	%r12d
	jmp	13b
20:	incl	-64(%rbp)
	cmpl	$4, -64(%rbp)
	jl	8b
	call	"Plan3.Deschide"
	addq	$40, %rsp
	popq	%r15
	popq	%r14
	popq	%r13
	popq	%r12
	popq	%rbx
	popq	%rbp
99:	ret

cursor49:                                  /* (x, y): o sageata mica, alb cu contur negru */
	movl	%edi, curx49(%rip)
	movl	%esi, cury49(%rip)
	leaq	forma49(%rip), %r8
	xorl	%r9d, %r9d                         /* randul */
1:	cmpl	$12, %r9d
	jge	9f
	movq	(%r8,%r9,8), %r10                  /* sirul randului */
	addq	%r8, %r10
	xorl	%r11d, %r11d                       /* coloana */
2:	movzbl	(%r10,%r11), %edx
	testl	%edx, %edx
	jz	5f
	leal	(%rdi,%r11), %eax                  /* px */
	leal	(%rsi,%r9), %ecx                   /* py */
	testl	%eax, %eax
	js	4f
	testl	%ecx, %ecx
	js	4f
	cmpl	lat(%rip), %eax
	jge	4f
	cmpl	ina(%rip), %ecx
	jge	4f
	movslq	%ecx, %rcx
	movslq	pas(%rip), %rdx
	imulq	%rdx, %rcx
	movslq	%eax, %rax
	addq	%rax, %rcx
	shlq	$2, %rcx
	addq	lfb(%rip), %rcx
	movl	$0xFFFFFF, %eax
	cmpb	$'X', (%r10,%r11)
	jne	3f
	xorl	%eax, %eax
3:	movl	%eax, (%rcx)
4:	incl	%r11d
	jmp	2b
5:	incl	%r9d
	jmp	1b
9:	ret

puncte49:                                  /* (n): punctele de jos - pe ce panou esti */
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	movl	%edi, %ebx
	movl	lat(%rip), %r12d                   /* x0 = lat/2 - n*10 */
	shrl	$1, %r12d
	imull	$10, %ebx, %eax
	subl	%eax, %r12d
	movl	ina(%rip), %r13d
	subl	$18, %r13d                         /* y */
	xorl	%r8d, %r8d                         /* i */
1:	cmpl	%ebx, %r8d
	jge	9f
	movl	$0x505060, %r11d
	cmpl	panou49(%rip), %r8d
	jne	2f
	movl	$0xFFFFFF, %r11d
2:	movl	$-4, %r9d                          /* dy */
3:	cmpl	$4, %r9d
	jg	8f
	movl	$-4, %r10d                         /* dx */
4:	cmpl	$4, %r10d
	jg	7f
	movl	%r10d, %eax
	imull	%eax, %eax
	movl	%r9d, %ecx
	imull	%ecx, %ecx
	addl	%ecx, %eax
	cmpl	$16, %eax
	jg	6f
	imull	$20, %r8d, %eax                    /* px = x0 + i*20 + 10 + dx */
	addl	%r12d, %eax
	addl	$10, %eax
	addl	%r10d, %eax
	leal	(%r13,%r9), %ecx                   /* py */
	testl	%eax, %eax
	js	6f
	testl	%ecx, %ecx
	js	6f
	cmpl	lat(%rip), %eax
	jge	6f
	cmpl	ina(%rip), %ecx
	jge	6f
	movslq	%ecx, %rcx
	movslq	pas(%rip), %rdx
	imulq	%rdx, %rcx
	movslq	%eax, %rax
	addq	%rax, %rcx
	shlq	$2, %rcx
	addq	lfb(%rip), %rcx
	movl	%r11d, (%rcx)
6:	incl	%r10d
	jmp	4b
7:	incl	%r9d
	jmp	3b
8:	incl	%r8d
	jmp	1b
9:	popq	%r13
	popq	%r12
	popq	%rbx
	ret

/* ecran49(fel): apelul de sistem ecran - fel 0 = .fb (antetul ENF1 + pixelii), fel 1 = .in (64 de numere);
   intoarce marimea; memoria se vede in program la 513 GB (.fb) si 514 GB (.in) */
ecran49:
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	pushq	%r14
	pushq	%r15
	movl	%edi, %r12d
	call	cur49
	movq	%rax, %rbx
	cmpq	$0, O_TAB(%rbx)
	je	8f
	cmpq	$0, lfb(%rip)
	je	8f
	cmpl	$1, %r12d
	jne	1f
	cmpq	$0, O_IN(%rbx)
	je	8f
	movl	$4096, %eax
	jmp	9f
1:	testl	%r12d, %r12d
	jne	8f
	cmpq	$0, O_FB(%rbx)
	je	2f
	movq	O_FBL(%rbx), %rax
	jmp	9f
2:	call	"Plan3.Lacat"
	call	"Plan3.Curenta"
	movl	%eax, %edi
	movl	O_FEL(%rbx), %esi
	leaq	g49(%rip), %rdx                    /* Panou2 alege celula: [panou, x, y, lat, ina] */
	call	"Panou2.Loc"
	testl	%eax, %eax
	js	7f
	movl	g49+12(%rip), %eax                 /* lung = 32 + w*h*4 */
	imull	g49+16(%rip), %eax
	movslq	%eax, %r13
	leaq	32(,%r13,4), %r13
	leaq	PAG-1(%r13), %r14
	shrq	$21, %r14                          /* pag */
	leaq	2(%r14), %rdi
	shlq	$21, %rdi
	call	malloc
	testq	%rax, %rax
	jz	7f
	movq	%rax, O_FBM(%rbx)
	leaq	PAG-1(%rax), %r15
	andq	$-PAG, %r15                        /* fiz */
	movq	%r15, %rdi
	xorl	%eax, %eax
	leaq	1(%r14), %rcx
	shlq	$21, %rcx
	rep stosb
	movl	$0x31464E45, (%r15)                /* "ENF1" */
	movl	g49+12(%rip), %eax
	movl	%eax, 4(%r15)
	movl	g49+16(%rip), %eax
	movl	%eax, 8(%r15)
	movl	$1, 16(%r15)
	movl	g49+12(%rip), %ecx                 /* pixelii: 0x202030 */
	imull	g49+16(%rip), %ecx
	leaq	32(%r15), %rdi
	movl	$0x202030, %eax
	rep stosl
	movq	O_TAB(%rbx), %rdx
	addq	$4095, %rdx
	andq	$-4096, %rdx                       /* tb */
	xorl	%ecx, %ecx
	movq	%r15, %rax
	orq	$0x87, %rax
3:	cmpq	%r14, %rcx
	jae	4f
	movq	%rax, 3*4096(%rdx,%rcx,8)          /* pd_fb[k] */
	addq	$PAG, %rax
	incq	%rcx
	jmp	3b
4:	movq	%rax, 4*4096(%rdx)                 /* pd_in[0] */
	movq	%r15, O_FB(%rbx)
	movq	%r14, %rax
	shlq	$21, %rax
	addq	%r15, %rax
	movq	%rax, O_IN(%rbx)
	movq	%r13, O_FBL(%rbx)
	movl	g49(%rip), %eax
	movl	%eax, O_PAN(%rbx)
	movl	g49+4(%rip), %eax
	movl	%eax, O_CX(%rbx)
	movl	g49+8(%rip), %eax
	movl	%eax, O_CY(%rbx)
	movl	g49+12(%rip), %eax
	movl	%eax, O_CW(%rbx)
	movl	g49+16(%rip), %eax
	movl	%eax, O_CH(%rbx)
	call	"Plan3.Deschide"
	movq	%r13, %rax
	jmp	9f
7:	call	"Plan3.Deschide"
8:	movq	$-1, %rax
9:	popq	%r15
	popq	%r14
	popq	%r13
	popq	%r12
	popq	%rbx
	ret

/* ---------- intrarea: tastatura si mouse-ul; pe panoul unei zane, merg la zana de sub cursor ---------- */
	.globl	intrare
intrare:
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	call	"Plan3.Lacat"
	call	"Tastatura1.Citeste"
	movl	inbuf(%rip), %eax
	movl	%eax, mb49(%rip)
	movl	inbuf+4(%rip), %eax
	movl	%eax, mx49(%rip)
	movl	inbuf+8(%rip), %eax
	movl	%eax, my49(%rip)
	cmpl	$0, panou49(%rip)
	je	9f
	movl	mx49(%rip), %edi
	movl	my49(%rip), %esi
	call	"Panou2.Tinta"
	testl	%eax, %eax
	jz	5f
	movl	%eax, %edi
	call	s49
	movq	O_IN(%rax), %rdx
	testq	%rdx, %rdx
	jz	5f
	movl	mb49(%rip), %ecx
	andl	$1, %ecx
	movl	%ecx, (%rdx)                       /* in[0] = butonul */
	movl	mx49(%rip), %ecx
	subl	O_CX(%rax), %ecx
	movl	%ecx, 4(%rdx)                      /* in[1] = x in celula */
	movl	my49(%rip), %ecx
	subl	O_CY(%rax), %ecx
	movl	%ecx, 8(%rdx)                      /* in[2] */
	movl	inbuf+12(%rip), %ecx               /* clicurile noi */
	subl	ingh49+12(%rip), %ecx
	jle	3f
	addl	%ecx, 12(%rdx)
3:	movl	inbuf+64(%rip), %ecx               /* tastele noi */
	subl	ingh49+64(%rip), %ecx
	jle	5f
	movl	inbuf+60(%rip), %ebx
	movl	%ebx, 60(%rdx)
	addl	%ecx, 64(%rdx)
5:	xorl	%ecx, %ecx                         /* nucleul ramane cu ce vedea inainte */
6:	movl	ingh49(,%rcx,4), %eax
	movl	%eax, inbuf(,%rcx,4)
	incl	%ecx
	cmpl	$17, %ecx
	jb	6b
9:	call	"Plan3.Deschide"
	popq	%r13
	popq	%r12
	popq	%rbx
	ret

/* memcpy: o copie oarecare, sau un cadru al nucleului (fbhdr+32) - atunci il pune pe ecran daca se vede panoul 0 */
	.globl	memcpy, pe_ecran
memcpy:
	leaq	fbhdr+32(%rip), %rax
	cmpq	%rax, %rdi
	jne	memcpy43
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	movq	%rdi, %r12
	movq	%rsi, %r13
	call	"Plan3.Lacat"                      /* sa nu se schimbe panoul in timp ce desenam */
	movq	%r13, ultim49(%rip)
	cmpl	$0, panou49(%rip)
	jne	1f
	cmpq	$0, lfb(%rip)
	je	1f
	movq	%r13, %rdi
	call	pe_ecran43
1:	call	"Plan3.Deschide"
	movq	%r12, %rax
	popq	%r13
	popq	%r12
	popq	%rbx
	ret
pe_ecran:
	pushq	%rbx
	movq	%rdi, %rbx
	call	"Plan3.Lacat"
	cmpl	$0, panou49(%rip)
	jne	1f
	movq	%rbx, %rdi
	call	pe_ecran43
1:	call	"Plan3.Deschide"
	popq	%rbx
	ret

/* putchar: textul trece prin Text1 (serial + jurnalul de pe F1); inainte de ecranul grafic si pe ecran */
	.globl	putchar
putchar:
	pushq	%rbx
	movl	%edi, %ebx
	call	"Plan3.Lacat"
	cmpb	$0, ecran_activ(%rip)
	jne	1f
	movl	%ebx, %edi
	call	putchar17
	movl	%ebx, %edi
	xorl	%esi, %esi
	jmp	2f
1:	movl	%ebx, %edi
	movl	$1, %esi
2:	call	"Text1.Caracter"
	call	"Plan3.Deschide"
	movl	%ebx, %eax
	popq	%rbx
	ret

/* ---------- fisierele (Fisiere2, Oberon); FILE* = manerul 1..40 ---------- */
	.globl	fopen, fgetc, fputc, fclose, fflush, remove
numele49:                                  /* rdi -> copia numelui in nume49 (sub 2 GB) */
	leaq	nume49(%rip), %rax
	xorl	%ecx, %ecx
1:	movb	(%rdi,%rcx), %dl
	movb	%dl, (%rax,%rcx)
	testb	%dl, %dl
	jz	2f
	incl	%ecx
	cmpl	$255, %ecx
	jb	1b
	movb	$0, (%rax,%rcx)
2:	ret
fopen:                                     /* (nume, mod) */
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	movq	%rdi, %r12
	movzbl	(%rsi), %r13d                      /* 'r', 'w' sau 'a' */
	call	numele49
	call	"Plan3.Lacat"
	leaq	nume49(%rip), %rdi
	xorl	%esi, %esi
	cmpl	$'w', %r13d
	je	1f
	cmpl	$'a', %r13d
	jne	2f
1:	movl	$1, %esi
2:	call	"Fisiere2.Deschide"
	movl	%eax, %ebx
	testl	%ebx, %ebx
	jz	3f
	cmpl	$'w', %r13d
	jne	3f
	movq	%r12, %rdi                         /* orice fisier nou primeste un loc in cub */
	call	cub24_nou
3:	call	"Plan3.Deschide"
	movslq	%ebx, %rax
	popq	%r13
	popq	%r12
	popq	%rbx
	ret
mic49:	leaq	-1(%rdi), %rax                     /* manerul e 1..40? (CF = 1 daca da) */
	cmpq	$40, %rax
	ret
fgetc:
	call	mic49
	jae	8f
	pushq	%rbx
	movl	%edi, %ebx
	call	"Plan3.Lacat"
	movl	%ebx, %edi
	call	"Fisiere2.Citeste"
	movl	%eax, %ebx
	call	"Plan3.Deschide"
	movl	%ebx, %eax
	popq	%rbx
	ret
8:	movl	$-1, %eax
	ret
fputc:                                     /* (c, f) */
	movq	%rdi, %r10
	movq	%rsi, %rdi
	call	mic49
	jae	8f
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	movl	%edi, %r12d
	movl	%r10d, %r13d
	call	"Plan3.Lacat"
	movl	%r12d, %edi
	movl	%r13d, %esi
	call	"Fisiere2.Scrie"
	movl	%eax, %ebx
	call	"Plan3.Deschide"
	movl	%ebx, %eax
	popq	%r13
	popq	%r12
	popq	%rbx
	ret
8:	movl	$-1, %eax
	ret
fclose:
	call	mic49
	jae	8f
	pushq	%rbx
	movl	%edi, %ebx
	call	"Plan3.Lacat"
	movl	%ebx, %edi
	call	"Fisiere2.Inchide"
	call	"Plan3.Deschide"
	xorl	%eax, %eax
	popq	%rbx
	ret
8:	movl	$-1, %eax
	ret
fflush:
	xorl	%eax, %eax
	ret
remove:
	pushq	%rbx
	call	numele49
	call	"Plan3.Lacat"
	leaq	nume49(%rip), %rdi
	call	"Fisiere2.Sterge"
	movzbl	%al, %ebx
	call	"Plan3.Deschide"
	xorl	%eax, %eax
	testl	%ebx, %ebx
	jnz	1f
	movl	$-1, %eax
1:	popq	%rbx
	ret

/* ---------- Cub: arena (112 MB, primul loc liber), fisierele noi, uitarea zanelor ---------- */
	.set	ARENA, 112 << 20
aloca49:                                   /* (n) -> adresa (sub 2 GB) sau 0; blocuri [marime, liber] de 16 octeti */
	addl	$15, %edi
	andl	$-16, %edi
	leaq	arena49(%rip), %rsi
	cmpb	$0, arenag49(%rip)
	jne	1f
	movl	$ARENA-16, (%rsi)
	movl	$1, 4(%rsi)
	movb	$1, arenag49(%rip)
1:	leaq	ARENA(%rsi), %r8                   /* sfarsitul */
	movq	%rsi, %rdx
2:	cmpq	%r8, %rdx
	jae	8f
	movl	(%rdx), %eax
	cmpl	$0, 4(%rdx)
	je	4f
	cmpl	%edi, %eax
	jb	4f
	leal	64(%rdi), %ecx
	cmpl	%ecx, %eax
	jb	3f
	movl	%edi, %ecx                         /* il impartim */
	leaq	16(%rdx,%rcx), %r9
	subl	%edi, %eax
	subl	$16, %eax
	movl	%eax, (%r9)
	movl	$1, 4(%r9)
	movl	%edi, (%rdx)
3:	movl	$0, 4(%rdx)
	leaq	16(%rdx), %rax
	ret
4:	leaq	16(%rdx,%rax), %rdx
	jmp	2b
8:	xorl	%eax, %eax
	ret
elib_arena49:                              /* (a) */
	testl	%edi, %edi
	jz	9f
	movl	%edi, %eax
	movl	$1, -12(%rax)
	leaq	arena49(%rip), %rdx
	leaq	ARENA(%rdx), %r8
1:	cmpq	%r8, %rdx                          /* unim locurile libere vecine */
	jae	9f
	movl	(%rdx), %eax
	leaq	16(%rdx,%rax), %rcx
	cmpl	$0, 4(%rdx)
	je	2f
	cmpq	%r8, %rcx
	jae	2f
	cmpl	$0, 4(%rcx)
	je	2f
	movl	(%rcx), %esi
	leal	16(%rax,%rsi), %eax
	movl	%eax, (%rdx)
	jmp	1b
2:	movq	%rcx, %rdx
	jmp	1b
9:	ret

	.globl	cub24_nou
cub24_nou:                                 /* (nume): un fisier nou facut de un program primeste un loc in cub */
	cmpb	$0, "Lipici1.pornit"(%rip)
	je	9f
	leaq	cubn49(%rip), %rax
	xorl	%ecx, %ecx
1:	movb	(%rdi,%rcx), %dl
	movb	%dl, (%rax,%rcx)
	testb	%dl, %dl
	jz	2f
	incl	%ecx
	cmpl	$63, %ecx
	jb	1b
	movb	$0, (%rax,%rcx)
2:	subq	$8, %rsp
	call	"Plan3.Lacat"
	leaq	cubn49(%rip), %rdi
	call	"Cub3.Nou"
	call	"Plan3.Deschide"
	addq	$8, %rsp
9:	ret

/* ---------- Nucleu30: ce ii da nucleul lui Cub ---------- */
	.globl	"Nucleu30.init", "Nucleu30.Aloca", "Nucleu30.Elibereaza", "Nucleu30.Zana", "Nucleu30.ZanaInfo", "Nucleu30.Ecran", "Nucleu30.Cere"
"Nucleu30.init":	ret
"Nucleu30.Aloca":	jmp	aloca49
"Nucleu30.Elibereaza":	jmp	elib_arena49
"Nucleu30.Zana":                           /* (id, adr): numele zanei; 0 nimic, 1 program (inel 3), 2 sarcina de nucleu */
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	movl	%edi, %ebx
	movl	%esi, %r12d
	cmpl	$2, %ebx
	jl	8f
	cmpl	$MAX49, %ebx
	jge	8f
	call	"Plan3.Traieste"
	testb	%al, %al
	jz	8f
	movl	%ebx, %edi
	call	"Plan3.Nume"
	movl	%eax, %eax
	testl	%eax, %eax
	jz	8f
	xorl	%ecx, %ecx                         /* cel mult 39 de litere */
1:	movb	(%rax,%rcx), %dl
	movb	%dl, (%r12,%rcx)
	testb	%dl, %dl
	jz	2f
	incl	%ecx
	cmpl	$39, %ecx
	jb	1b
	movb	$0, (%r12,%rcx)
2:	movl	%ebx, %edi
	call	s49
	cmpq	$0, O_MEM(%rax)
	movl	$1, %eax
	jne	9f
	movl	$2, %eax
	jmp	9f
8:	xorl	%eax, %eax
9:	popq	%r13
	popq	%r12
	popq	%rbx
	ret
"Nucleu30.ZanaInfo":                       /* (id, adr): [stare, comutari, panou, lat, ina] */
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	movl	%edi, %ebx
	movl	%esi, %r12d
	call	"Plan3.Stare"
	movl	%eax, (%r12)
	movl	%ebx, %edi
	call	"Plan3.Comutari"
	movl	%eax, 4(%r12)
	movl	%ebx, %edi
	call	s49
	testq	%rax, %rax
	jz	1f
	movl	O_PAN(%rax), %ecx
	movl	%ecx, 8(%r12)
	movl	O_CW(%rax), %ecx
	movl	%ecx, 12(%r12)
	movl	O_CH(%rax), %ecx
	movl	%ecx, 16(%r12)
1:	movl	$1, %eax
	popq	%r13
	popq	%r12
	popq	%rbx
	ret
"Nucleu30.Ecran":                          /* (adr): [latime, inaltime, secunde de la pornire] */
	pushq	%rbx
	movl	%edi, %ebx
	movl	lat(%rip), %eax
	movl	%eax, (%rbx)
	movl	ina(%rip), %eax
	movl	%eax, 4(%rbx)
	call	"Plan3.Batai"
	xorl	%edx, %edx
	movl	$1000, %ecx
	divl	%ecx
	movl	%eax, 8(%rbx)
	movl	$1, %eax
	popq	%rbx
	ret
"Nucleu30.Cere":	jmp	"Retea11.Cere"   /* (colt, adrNume, off, n, tag) */

/* ---------- Nucleu31: ce ii da nucleul retelei ---------- */
	.globl	"Nucleu31.init", "Nucleu31.Ms", "Nucleu31.Dormi", "Nucleu31.Lacat", "Nucleu31.Deschide", "Nucleu31.Pagina", "Nucleu31.PaginaLung"
"Nucleu31.init":	ret
"Nucleu31.Ms":	jmp	"Plan3.Batai"
"Nucleu31.Dormi":                          /* (ms), cel putin 1 */
	cmpl	$1, %edi
	jge	1f
	movl	$1, %edi
1:	jmp	dormi19
"Nucleu31.Lacat":	jmp	"Plan3.Lacat"
"Nucleu31.Deschide":	jmp	"Plan3.Deschide"
"Nucleu31.Pagina":
	leaq	pagina49(%rip), %rax
	ret
"Nucleu31.PaginaLung":
	movl	$pagina49_sf-pagina49, %eax
	ret

/* ---------- Nucleu33 / 35: ce ii da nucleul lui Toor7 ---------- */
	.globl	"Nucleu33.init", "Nucleu33.Porneste", "Nucleu33.Linie", "Nucleu33.Arata", "Nucleu33.Panou", "Nucleu33.Vazut"
	.globl	"Nucleu35.init", "Nucleu35.Program", "Nucleu35.Panouri"
"Nucleu33.init":
"Nucleu35.init":
	ret
"Nucleu33.Porneste":                       /* (adrNume, cuanta): "NUME.ELF@tot" de pe stick; INIT.ELF lipsa e scris din nucleu */
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	pushq	%r14
	pushq	%r15
	movl	%edi, %r12d
	movl	%esi, %r13d
	call	"Elf1.Porneste"
	movl	%eax, %ebx
	cmpl	$-1, %ebx
	jne	9f
	leaq	s_init(%rip), %rsi                 /* e "INIT.ELF" sau "INIT.ELF@..."? */
	xorl	%ecx, %ecx
1:	movb	(%rsi,%rcx), %al
	testb	%al, %al
	jz	2f
	cmpb	(%r12,%rcx), %al
	jne	9f
	incl	%ecx
	jmp	1b
2:	movb	(%r12,%rcx), %al
	testb	%al, %al
	jz	3f
	cmpb	$'@', %al
	jne	9f
3:	call	"Plan3.Lacat"
	leaq	s_init(%rip), %rdi
	leaq	s_w(%rip), %rsi
	call	fopen
	movq	%rax, %rbx
	testq	%rax, %rax
	jz	5f
	leaq	init49(%rip), %r14
4:	leaq	init49_sf(%rip), %rax
	cmpq	%rax, %r14
	jae	41f
	movsbl	(%r14), %edi
	movq	%rbx, %rsi
	call	fputc
	incq	%r14
	jmp	4b
41:	movq	%rbx, %rdi
	call	fclose
5:	call	"Plan3.Deschide"
	leaq	s_initscris(%rip), %rdi
	movl	$init49_sf-init49, %esi
	xorl	%eax, %eax
	call	printf
	movl	%r12d, %edi                        /* acelasi nume (cu @panou) */
	movl	%r13d, %esi
	call	"Elf1.Porneste"
	movl	%eax, %ebx
9:	movl	%ebx, %eax
	popq	%r15
	popq	%r14
	popq	%r13
	popq	%r12
	popq	%rbx
	ret
"Nucleu33.Linie":	jmp	linia28
"Nucleu33.Arata":	jmp	"Panou2.Schimba"
"Nucleu33.Panou":
	call	s49
	testq	%rax, %rax
	jz	1f
	movl	O_PAN(%rax), %eax
1:	ret
"Nucleu33.Vazut":
	movl	panou49(%rip), %eax
	ret
"Nucleu35.Program":                        /* sarcina id e un program de inel 3 (viu)? */
	pushq	%rbx
	movl	%edi, %ebx
	cmpl	$2, %ebx
	jl	8f
	call	s49
	testq	%rax, %rax
	jz	8f
	cmpq	$0, O_MEM(%rax)
	je	8f
	movl	%ebx, %edi
	popq	%rbx
	jmp	"Plan3.Traieste"
8:	xorl	%eax, %eax
	popq	%rbx
	ret
"Nucleu35.Panouri":	jmp	"Panou2.Ultimul"

/* ---------- Nucleu36: memoria programelor de inel 3 (la 512 GB), pentru Elf1 si Apel2 ---------- */
	.globl	"Nucleu36.init", "Nucleu36.Marime", "Nucleu36.DinProgram", "Nucleu36.InProgram", "Nucleu36.Spatiu"
	.globl	"Nucleu36.InSpatiu", "Nucleu36.Elibereaza", "Nucleu36.Creeaza", "Nucleu36.Fel", "Nucleu36.Ecran"
	.globl	"Nucleu36.Tasta", "Nucleu36.Dreptunghi"
"Nucleu36.init":	ret
"Nucleu36.Marime":
	cmpl	$2, %edi
	jl	8f
	call	s49
	testq	%rax, %rax
	jz	8f
	cmpq	$0, O_MEM(%rax)
	je	8f
	movl	O_MAR(%rax), %eax
	ret
8:	xorl	%eax, %eax
	ret
bun49:                                     /* (off esi, n edx) in memoria sarcinii curente? -> rax = adresa, sau 0 */
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	movl	%esi, %r12d
	movl	%edx, %r13d
	call	cur49
	movq	%rax, %rbx
	xorl	%eax, %eax
	cmpq	$0, O_MEM(%rbx)
	je	9f
	testl	%r12d, %r12d
	js	9f
	testl	%r13d, %r13d
	js	9f
	movslq	%r12d, %rcx
	movslq	%r13d, %rdx
	addq	%rcx, %rdx
	cmpq	O_MAR(%rbx), %rdx
	ja	9f
	movq	O_FIZ(%rbx), %rax
	addq	%rcx, %rax
9:	popq	%r13
	popq	%r12
	popq	%rbx
	ret
"Nucleu36.DinProgram":                     /* (dst, off, n) */
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	movl	%edi, %ebx
	movl	%edx, %r13d
	call	bun49
	testq	%rax, %rax
	jz	1f
	movq	%rax, %rsi
	movl	%ebx, %edi
	movl	%r13d, %ecx
	rep movsb
1:	popq	%r13
	popq	%r12
	popq	%rbx
	ret
"Nucleu36.InProgram":                      /* (off, src, n) */
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	movl	%esi, %ebx
	movl	%edx, %r13d
	movl	%edi, %esi
	call	bun49
	testq	%rax, %rax
	jz	1f
	movq	%rax, %rdi
	movl	%ebx, %esi
	movl	%r13d, %ecx
	rep movsb
1:	popq	%r13
	popq	%r12
	popq	%rbx
	ret
"Nucleu36.Spatiu":                         /* (marime) -> k (0..7) sau -1 */
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	movl	%edi, %r12d
	testl	%r12d, %r12d
	jle	8f
	testl	$PAG-1, %r12d
	jnz	8f
	call	"Plan3.Lacat"
	xorl	%ebx, %ebx
1:	cmpl	$8, %ebx
	jge	7f
	leaq	folosit49(%rip), %rax
	cmpb	$0, (%rax,%rbx)
	je	2f
	incl	%ebx
	jmp	1b
2:	movslq	%r12d, %rdi
	movq	%rbx, %rsi
	shlq	$6, %rsi
	leaq	spatii49(%rip), %rax
	addq	%rax, %rsi
	call	spatiu49
	testl	%eax, %eax
	jz	7f
	leaq	folosit49(%rip), %rax
	movb	$1, (%rax,%rbx)
	call	"Plan3.Deschide"
	movl	%ebx, %eax
	jmp	9f
7:	call	"Plan3.Deschide"
8:	movl	$-1, %eax
9:	popq	%r13
	popq	%r12
	popq	%rbx
	ret
spk49:                                     /* k (edi) folosit? -> rax = spatii49[k], sau 0 (atinge doar rax, r10, r11) */
	xorl	%eax, %eax
	cmpl	$8, %edi
	jae	1f
	leaq	folosit49(%rip), %r10
	movslq	%edi, %r11
	cmpb	$0, (%r10,%r11)
	je	1f
	shlq	$6, %r11
	leaq	spatii49(%rip), %rax
	addq	%r11, %rax
1:	ret
"Nucleu36.InSpatiu":                       /* (k, off, src, n) */
	call	spk49
	testq	%rax, %rax
	jz	1f
	testl	%esi, %esi
	js	1f
	testl	%ecx, %ecx
	js	1f
	movslq	%esi, %r8
	movslq	%ecx, %r9
	leaq	(%r8,%r9), %r10
	cmpq	32(%rax), %r10
	ja	1f
	movq	8(%rax), %rdi
	addq	%r8, %rdi
	movl	%edx, %esi
	movq	%r9, %rcx
	rep movsb
1:	ret
"Nucleu36.Elibereaza":                     /* (k) */
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	movl	%edi, %ebx
	call	spk49
	testq	%rax, %rax
	jz	1f
	movq	%rax, %r12
	call	"Plan3.Lacat"
	movq	%r12, %rdi
	call	elib49
	leaq	folosit49(%rip), %rax
	movslq	%ebx, %rbx
	movb	$0, (%rax,%rbx)
	call	"Plan3.Deschide"
1:	popq	%r13
	popq	%r12
	popq	%rbx
	ret
"Nucleu36.Creeaza":                        /* (k, intrare, heap, adrNume, cuanta) -> id */
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	pushq	%r14
	pushq	%r15
	movl	%edi, %ebx
	movl	%esi, %r12d
	movl	%edx, %r13d
	movl	%ecx, %r14d
	movl	%r8d, %r15d
	call	spk49
	testq	%rax, %rax
	jz	8f
	movq	%rax, %r9                          /* u */
	movabsq	$BAZA, %rax
	movl	%r13d, %ecx
	addq	%rax, %rcx
	movq	%rcx, 40(%r9)                      /* rdi: heap */
	movq	32(%r9), %rcx
	leaq	-0x100000(%rax,%rcx), %rdx
	movq	%rdx, 48(%r9)                      /* rsi: stiva (ultimul MB) */
	pushq	$-1                                /* loc */
	pushq	%r9                                /* u */
	pushq	%r15                               /* cuanta */
	pushq	%r14                               /* nume */
	movl	%r12d, %edi
	addq	%rax, %rdi                         /* rip */
	movl	$0x23, %esi
	movl	$0x1B, %edx
	movq	32(%r9), %rcx
	leaq	-8(%rax,%rcx), %rcx                /* rsp */
	xorl	%r8d, %r8d
	xorl	%r9d, %r9d
	call	creeaza49
	addq	$32, %rsp
	testl	%eax, %eax
	js	9f
	leaq	folosit49(%rip), %rcx              /* memoria e acum a sarcinii */
	movslq	%ebx, %rbx
	movb	$0, (%rcx,%rbx)
	jmp	9f
8:	movl	$-1, %eax
9:	popq	%r15
	popq	%r14
	popq	%r13
	popq	%r12
	popq	%rbx
	ret
"Nucleu36.Fel":                            /* (id, fel) */
	call	s49
	testq	%rax, %rax
	jz	1f
	movl	%esi, O_FEL(%rax)
1:	ret
"Nucleu36.Ecran":	jmp	ecran49
"Nucleu36.Tasta":                          /* urmatoarea tasta din coada rk, sau -1 */
	movzbl	tasta49(%rip), %ecx
	cmpb	rkw(%rip), %cl
	je	1f
	leaq	rk(%rip), %rax
	movzbl	(%rax,%rcx), %eax
	incb	tasta49(%rip)
	ret
1:	movl	$-1, %eax
	ret
"Nucleu36.Dreptunghi":                     /* (x, y, w, h, culoare) */
	cmpq	$0, lfb(%rip)
	je	9f
	leal	(%rdi,%rdx), %r9d                  /* x1 */
	leal	(%rsi,%rcx), %r10d                 /* y1 */
	testl	%edi, %edi
	jns	1f
	xorl	%edi, %edi
1:	testl	%esi, %esi
	jns	2f
	xorl	%esi, %esi
2:	cmpl	lat(%rip), %r9d
	jle	3f
	movl	lat(%rip), %r9d
3:	cmpl	ina(%rip), %r10d
	jle	4f
	movl	ina(%rip), %r10d
4:	cmpl	%r10d, %esi
	jge	9f
	movslq	%esi, %rax
	movslq	pas(%rip), %rcx
	imulq	%rcx, %rax
	shlq	$2, %rax
	addq	lfb(%rip), %rax
	movl	%edi, %ecx
5:	cmpl	%r9d, %ecx
	jge	6f
	movslq	%ecx, %rdx
	movl	%r8d, (%rax,%rdx,4)
	incl	%ecx
	jmp	5b
6:	incl	%esi
	jmp	4b
9:	ret

/* ---------- Nucleu37: pixelii panourilor, cozile, antetele zanelor ---------- */
	.globl	"Nucleu37.init", "Nucleu37.Latime", "Nucleu37.Inaltime", "Nucleu37.Ecran", "Nucleu37.PunePanou", "Nucleu37.Zona"
	.globl	"Nucleu37.Puncte", "Nucleu37.Sageata", "Nucleu37.Inghata", "Nucleu37.ArataPanoul0", "Nucleu37.AdrRk"
	.globl	"Nucleu37.AdrRkw", "Nucleu37.AdrRm", "Nucleu37.AdrRmw", "Nucleu37.Cadru", "Nucleu37.AreIntrare"
"Nucleu37.init":	ret
"Nucleu37.Latime":
	movl	lat(%rip), %eax
	ret
"Nucleu37.Inaltime":
	movl	ina(%rip), %eax
	ret
"Nucleu37.Ecran":
	cmpq	$0, lfb(%rip)
	setne	%al
	ret
"Nucleu37.PunePanou":
	movl	%edi, panou49(%rip)
	ret
"Nucleu37.Zona":                           /* (x0, y0, x1, y1): zona, si sageata daca era acolo */
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	pushq	%r14
	pushq	%r15
	movl	%edi, %ebx
	movl	%esi, %r12d
	movl	%edx, %r13d
	movl	%ecx, %r14d
	call	zona49
	cmpl	$0, panou49(%rip)
	je	9f
	movl	curx49(%rip), %eax
	leal	8(%rax), %ecx
	cmpl	%ebx, %ecx
	jl	9f
	cmpl	%r13d, %eax
	jge	9f
	movl	cury49(%rip), %edx
	leal	12(%rdx), %ecx
	cmpl	%r12d, %ecx
	jl	9f
	cmpl	%r14d, %edx
	jge	9f
	movl	%eax, %edi
	movl	%edx, %esi
	call	cursor49
9:	popq	%r15
	popq	%r14
	popq	%r13
	popq	%r12
	popq	%rbx
	ret
"Nucleu37.Puncte":                         /* (n, activ) */
	cmpq	$0, lfb(%rip)
	je	1f
	jmp	puncte49
1:	ret
"Nucleu37.Sageata":                        /* sageata la locul nou al mouse-ului */
	cmpq	$0, lfb(%rip)
	je	9f
	cmpl	$0, panou49(%rip)
	je	9f
	movl	mx49(%rip), %eax
	cmpl	curx49(%rip), %eax
	jne	1f
	movl	my49(%rip), %eax
	cmpl	cury49(%rip), %eax
	je	9f
1:	subq	$8, %rsp
	movl	curx49(%rip), %edi
	movl	cury49(%rip), %esi
	leal	8(%rdi), %edx
	leal	12(%rsi), %ecx
	call	zona49
	movl	mx49(%rip), %edi
	movl	my49(%rip), %esi
	call	cursor49
	addq	$8, %rsp
9:	ret
"Nucleu37.Inghata":                        /* ce vede nucleul cat timp e pe alt panou */
	xorl	%ecx, %ecx
1:	movl	inbuf(,%rcx,4), %eax
	movl	%eax, ingh49(,%rcx,4)
	incl	%ecx
	cmpl	$17, %ecx
	jb	1b
	ret
"Nucleu37.ArataPanoul0":                   /* ultimul cadru al nucleului, iar pe ecran */
	movq	ultim49(%rip), %rsi
	testq	%rsi, %rsi
	jz	1f
	cmpq	$0, lfb(%rip)
	je	1f
	leaq	fbhdr+32(%rip), %rdi
	movslq	lat(%rip), %rdx
	movslq	ina(%rip), %rax
	imulq	%rax, %rdx
	shlq	$2, %rdx
	jmp	memcpy
1:	ret
"Nucleu37.AdrRk":
	leaq	rk(%rip), %rax
	ret
"Nucleu37.AdrRkw":
	leaq	rkw(%rip), %rax
	ret
"Nucleu37.AdrRm":
	leaq	rm(%rip), %rax
	ret
"Nucleu37.AdrRmw":
	leaq	rmw(%rip), %rax
	ret
"Nucleu37.Cadru":                          /* numarul cadrului din antetul zanei, sau -1 */
	call	s49
	testq	%rax, %rax
	jz	1f
	movq	O_FB(%rax), %rax
	testq	%rax, %rax
	jz	1f
	movl	12(%rax), %eax
	ret
1:	movl	$-1, %eax
	ret
"Nucleu37.AreIntrare":
	call	s49
	testq	%rax, %rax
	jz	1f
	cmpq	$0, O_IN(%rax)
	setne	%al
	ret
1:	xorl	%eax, %eax
	ret

/* ---------- Nucleu38: ce ii trebuie lui Tastatura1 ---------- */
	.globl	"Nucleu38.init", "Nucleu38.Gata", "Nucleu38.AdrInbuf", "Nucleu38.AdrRmt", "Nucleu38.Rkr", "Nucleu38.Rmr"
	.globl	"Nucleu38.Tsc", "Nucleu38.TscMs", "Nucleu38.MouseK", "Nucleu38.Cli", "Nucleu38.Flags", "Nucleu38.Reporneste"
"Nucleu38.init":	ret
"Nucleu38.Gata":
	cmpb	$1, ps2_gata(%rip)
	sete	%al
	ret
"Nucleu38.AdrInbuf":
	leaq	inbuf(%rip), %rax
	ret
"Nucleu38.AdrRmt":
	leaq	rmt(%rip), %rax
	ret
"Nucleu38.Rkr":
	movzbl	rkr(%rip), %eax
	ret
"Nucleu38.Rmr":
	movzbl	rmr(%rip), %eax
	ret
"Nucleu38.Tsc":
	rdtsc
	ret
"Nucleu38.TscMs":                          /* tacti TSC pe ms, cel mult 0x7FFFFFFF / 30 */
	movq	tsc_ms(%rip), %rax
	cmpq	$0x7FFFFFFF/30, %rax
	jbe	1f
	movl	$0x7FFFFFFF/30, %eax
1:	ret
"Nucleu38.MouseK":
	movl	mouse_k(%rip), %eax
	ret
"Nucleu38.Cli":
	pushfq
	popq	%rax
	cli
	ret
"Nucleu38.Flags":
	testl	$0x200, %edi
	jz	1f
	sti
1:	ret
"Nucleu38.Reporneste":                     /* Ctrl+Alt+Del: 8042 reseteaza placa; daca nu, IDT gol + int3 */
	movl	$99999, %ecx
1:	inb	$0x64, %al
	testb	$2, %al
	jz	2f
	decl	%ecx
	jnz	1b
2:	movb	$0xFE, %al
	outb	%al, $0x64
	subq	$16, %rsp
	movq	$0, (%rsp)
	movq	$0, 8(%rsp)
	lidt	(%rsp)
	int3
3:	hlt
	jmp	3b

/* ---------- Nucleu40: ce ii da nucleul lui Lipici1 ---------- */
	.globl	"Nucleu40.init", "Nucleu40.Intrare", "Nucleu40.ArePix"
"Nucleu40.init":	ret
"Nucleu40.Intrare":	jmp	intrare
"Nucleu40.ArePix":                         /* nucleul a desenat deja un cadru? */
	cmpq	$0, ultim49(%rip)
	setne	%al
	ret

/* ---------- date ---------- */
	.section .rodata
s_fb:	.asciz	"metal19.fb"
s_faraidt:	.asciz	"metal19: IDT lipseste, merg fara planificator\n"
s_idle:	.asciz	"idle"
s_main:	.asciz	"main"
s_ceas:	.asciz	"ceas"
s_panouri:	.asciz	"panouri"
s_cub:	.asciz	"cub"
s_retea:	.asciz	"retea"
s_salut:	.asciz	"metal49: Toor7 1p - fara C: assembly (pornirea, lipiciul) + Oberon (restul)\n"
s_mem:	.asciz	"Memorie2: %d MB, de la %p (malloc si free in Oberon)\n"
s_intrebare:	.asciz	"?"
s_exc1:	.asciz	"\nmetal20: programul '%s' (sarcina %d, inelul 3) a facut exceptia %d - il opresc\n"
s_exc2:	.asciz	"  RIP=%p (in program: +%x)  cod eroare=%x"
s_exc3:	.asciz	"  CR2=%p"
s_exc4:	.asciz	"\n  restul sistemului merge mai departe\n"
s_init:	.asciz	"INIT.ELF"
s_w:	.asciz	"w"
s_initscris:	.asciz	"metal34: INIT.ELF nu era pe stick; l-am scris din nucleu (%d octeti)\n"
	.p2align 3
forma49:                                   /* sageata: 12 randuri (deplasari fata de forma49) */
	.quad	f0-forma49, f1-forma49, f2-forma49, f3-forma49, f4-forma49, f5-forma49
	.quad	f6-forma49, f7-forma49, f8-forma49, f9-forma49, f10-forma49, f11-forma49
f0:	.asciz	"X"
f1:	.asciz	"XX"
f2:	.asciz	"X.X"
f3:	.asciz	"X..X"
f4:	.asciz	"X...X"
f5:	.asciz	"X....X"
f6:	.asciz	"X.....X"
f7:	.asciz	"X..XXXX"
f8:	.asciz	"X.X"
f9:	.asciz	"XX"
f10:	.asciz	"X"
f11:	.asciz	""
init49:	.incbin	"INIT46.ELF"               /* INIT.ELF din nucleu (Init2) */
init49_sf:
pagina49:	.incbin	"cub29.html"               /* pagina Cub pentru browser */
pagina49_sf:
	.byte	0

	.data
curx49:	.long	-100                       /* unde e desenata sageata */
cury49:	.long	-100
	.globl	linie28
linie28:	.ascii	"LINIE28:"                 /* linia scrisa in nucleu (dupa "LINIE28:"), daca Limine nu da una */
	.zero	120

	.bss
	.p2align 4
sarcini49:	.zero	MAX49*S49
spatii49:	.zero	8*64
folosit49:	.zero	8
g49:	.zero	20
	.p2align 3
cr3_49:	.zero	8
baza49:	.zero	8
cap49:	.zero	8
ultim49:	.zero	8
panou49:	.zero	4
mx49:	.zero	4
my49:	.zero	4
mb49:	.zero	4
ingh49:	.zero	17*4
gata49:	.zero	1
tasta49:	.zero	1
arenag49:	.zero	1
nume49:	.zero	256
cubn49:	.zero	64
	.p2align 4
arena49:	.zero	ARENA
	.text
