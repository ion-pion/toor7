/* ===================== metal44: ceasul, legatura ecranului si pornirea placii in assembly =====================
   Inainte erau in runtime-ul metal17 (C): clock_gettime, getenv, open/lseek/mmap/close/munmap (".fb", ".in"),
   tabelul intreruperilor (IDT), PIC, APIC, calibrarea TSC si ecranul "write-combining".
   Ce se poate scrie in Oberon e acum in Oberon: Ecran1.Mod (ce face open(".fb")) si Ps2_1.Mod (tastatura + mouse).
   Aici raman doar instructiunile pe care Oberon nu le are (lidt, rdmsr/wrmsr, rdtsc, invlpg, sti) - Nucleu39.
   Pion & Claude, 11.12.2026 */
	.text
	.globl	getenv
getenv:                                    /* doar EULA_ECRAN exista: "/metal/ecran" */
	xorl	%eax, %eax
	cmpb	$'E', (%rdi)
	jne	1f
	cmpb	$'U', 1(%rdi)
	jne	1f
	cmpb	$'E', 5(%rdi)
	jne	1f
	leaq	ecran44(%rip), %rax
1:	ret

	.globl	open
open:                                      /* "...fb" -> Ecran1.Porneste (3), "...in" -> 4, altfel -1 */
	movq	%rdi, %rsi
1:	cmpb	$0, (%rsi)
	je	2f
	incq	%rsi
	jmp	1b
2:	subq	%rdi, %rsi
	cmpq	$3, %rsi
	jb	9f
	addq	%rdi, %rsi
	cmpb	$'.', -3(%rsi)
	jne	9f
	cmpb	$'i', -2(%rsi)
	jne	3f
	cmpb	$'n', -1(%rsi)
	jne	9f
	movl	$4, %eax
	ret
3:	cmpb	$'f', -2(%rsi)
	jne	9f
	cmpb	$'b', -1(%rsi)
	jne	9f
	pushq	%rbp
	movq	%rsp, %rbp
	call	"Ecran1.init"
	call	"Ecran1.Porneste"
	movslq	%eax, %rax
	popq	%rbp
	ret
9:	movq	$-1, %rax
	ret

	.globl	lseek
lseek:                                     /* marimea: .fb = 32 + lat*ina*4, .in = 4096 */
	cmpl	$3, %edi
	jne	1f
	movslq	lat(%rip), %rax
	movslq	ina(%rip), %rcx
	imulq	%rcx, %rax
	leaq	32(,%rax,4), %rax
	ret
1:	movl	$4096, %eax
	cmpl	$4, %edi
	je	2f
	movq	$-1, %rax
2:	ret

	.globl	mmap
mmap:                                      /* fd in r8: 3 -> fbhdr, 4 -> inbuf */
	leaq	fbhdr(%rip), %rax
	cmpl	$3, %r8d
	je	1f
	leaq	inbuf(%rip), %rax
	cmpl	$4, %r8d
	je	1f
	movq	$-1, %rax
1:	ret

	.globl	close
	.globl	munmap
close:
munmap:
	xorl	%eax, %eax
	ret

	.globl	clock_gettime
clock_gettime:                             /* (ceas, ts): secunde + nanosecunde de la calibrare */
	pushq	%rbx
	movq	%rsi, %rbx
	call	intrare
	call	"Nucleu39.Calibreaza"
	rdtsc
	shlq	$32, %rdx
	orq	%rdx, %rax
	subq	tsc0(%rip), %rax
	imulq	$1000, %rax, %rax
	xorl	%edx, %edx
	divq	tsc_ms(%rip)                       /* microsecunde */
	movq	%rax, %rcx
	xorl	%edx, %edx
	movl	$1000000, %r8d
	divq	%r8
	movq	%rax, (%rbx)
	imulq	$1000, %rdx, %rdx
	movq	%rdx, 8(%rbx)
	xorl	%eax, %eax
	popq	%rbx
	ret

/* ---- Nucleu39: ce ii da assembly-ul lui Ecran1 si Ps2_1 ---- */
	.globl	"Nucleu39.Calibreaza"
"Nucleu39.Calibreaza":                     /* TSC fata de PIT canalul 2 (~10 ms), o singura data */
	cmpq	$0, tsc_ms(%rip)
	jne	2f
	inb	$0x61, %al
	andb	$0xFC, %al
	orb	$1, %al
	outb	%al, $0x61
	movb	$0xB0, %al
	outb	%al, $0x43
	movb	$0x9C, %al                         /* 11932 = 0x2E9C tacti PIT = 10 ms */
	outb	%al, $0x42
	movb	$0x2E, %al
	outb	%al, $0x42
	rdtsc
	shlq	$32, %rdx
	orq	%rdx, %rax
	movq	%rax, %rsi
1:	inb	$0x61, %al
	testb	$0x20, %al
	jz	1b
	rdtsc
	shlq	$32, %rdx
	orq	%rdx, %rax
	movq	%rax, tsc0(%rip)
	subq	%rsi, %rax
	xorl	%edx, %edx
	movl	$10, %ecx
	divq	%rcx                               /* tacti pe ms */
	cmpq	$1000, %rax
	ja	3f
	movl	$1000, %eax
3:	movq	%rax, tsc_ms(%rip)
2:	ret

	.globl	"Nucleu39.Video"
"Nucleu39.Video":                          /* ecranul grafic (video_porneste din runtime) */
	pushq	%rbp
	movq	%rsp, %rbp
	call	video_porneste
	testl	%eax, %eax
	setne	%al
	popq	%rbp
	ret

	.globl	"Nucleu39.Wc"
"Nucleu39.Wc":                             /* memoria ecranului: PAT intrarea 1 = WC, paginile de 2 MB cu PWT */
	movq	lfb(%rip), %rdi
	testq	%rdi, %rdi
	jz	2f
	movslq	pas(%rip), %rax
	movslq	ina(%rip), %rcx
	imulq	%rax, %rcx
	leaq	(%rdi,%rcx,4), %rsi                /* sfarsitul ecranului */
	movabsq	$0x1000000000, %rax
	cmpq	%rax, %rsi
	ja	2f                                 /* peste 64 GB nu e in pd0 */
	movl	$0x277, %ecx
	rdmsr
	andl	$0xFFFF00FF, %eax
	orl	$0x100, %eax
	wrmsr
	movq	%rdi, %rax
	andq	$-0x200000, %rax
	shrq	$21, %rdi
	leaq	pd0(%rip), %rcx
	leaq	(%rcx,%rdi,8), %rcx
1:	cmpq	%rsi, %rax
	jae	3f
	movq	(%rcx), %rdx
	andq	$-25, %rdx
	orq	$8, %rdx
	movq	%rdx, (%rcx)
	invlpg	(%rax)
	addq	$0x200000, %rax
	addq	$8, %rcx
	jmp	1b
3:	wbinvd
2:	ret

	.globl	"Nucleu39.Intreruperi"
"Nucleu39.Intreruperi":                    /* IDT: exceptiile 0..19 (fara 15), IRQ 32..47; PIC; APIC; sti */
	pushq	%rbx
	leaq	idt(%rip), %r8
	leaq	vectori44(%rip), %r9
	xorl	%ecx, %ecx
1:	movq	(%r9,%rcx,8), %rax                 /* adresa rutinei (0 = sarim) */
	testq	%rax, %rax
	jz	2f
	movzbl	8*48(%r9,%rcx), %ebx               /* numarul vectorului */
	shlq	$4, %rbx
	movq	%rax, %rdx
	andq	$0xFFFF, %rdx
	movl	%eax, %esi
	andl	$0xFFFF0000, %esi
	shlq	$32, %rsi
	orq	%rsi, %rdx
	movabsq	$0x8E0000080000, %rsi              /* selector 8, poarta de intrerupere, prezenta */
	orq	%rsi, %rdx
	movq	%rdx, (%r8,%rbx)
	shrq	$32, %rax
	movq	%rax, 8(%r8,%rbx)
2:	incl	%ecx
	cmpl	$48, %ecx
	jb	1b
	movb	$1, idt+132(%rip)                  /* #DF pe IST1 */
	subq	$16, %rsp
	movw	$4095, (%rsp)
	leaq	idt(%rip), %rax
	movq	%rax, 2(%rsp)
	lidt	(%rsp)
	addq	$16, %rsp
	movb	$0x11, %al                         /* PIC: IRQ 0..15 -> 32..47 */
	outb	%al, $0x20
	outb	%al, $0xA0
	movb	$0x20, %al
	outb	%al, $0x21
	movb	$0x28, %al
	outb	%al, $0xA1
	movb	$4, %al
	outb	%al, $0x21
	movb	$2, %al
	outb	%al, $0xA1
	movb	$1, %al
	outb	%al, $0x21
	outb	%al, $0xA1
	movb	$0xF9, %al                         /* deschise: IRQ1 (tastatura), IRQ2 (cascada) */
	outb	%al, $0x21
	movb	$0xEF, %al                         /* deschis: IRQ12 (mouse) */
	outb	%al, $0xA1
	movl	$0x1B, %ecx                        /* APIC: pornit, LINT0 = ExtINT (PIC trece prin el), TPR 0 */
	rdmsr
	testl	$0x800, %eax
	jz	3f
	andl	$0xFFFFF000, %eax
	orl	$0x100, 0xF0(%rax)
	movl	$0x700, 0x350(%rax)
	movl	$0, 0x80(%rax)
3:	sti
	popq	%rbx
	ret

	.globl	"Nucleu39.Cli"
"Nucleu39.Cli":
	cli
	ret
	.globl	"Nucleu39.AdrFbhdr"
"Nucleu39.AdrFbhdr":
	leaq	fbhdr(%rip), %rax
	ret
	.globl	"Nucleu39.AdrInbuf"
"Nucleu39.AdrInbuf":
	leaq	inbuf(%rip), %rax
	ret
	.globl	"Nucleu39.AdrActiv"
"Nucleu39.AdrActiv":
	leaq	ecran_activ(%rip), %rax
	ret
	.globl	"Nucleu39.AdrPs2"
"Nucleu39.AdrPs2":
	leaq	ps2_gata(%rip), %rax
	ret
	.globl	"Nucleu39.Latime"
"Nucleu39.Latime":
	movl	lat(%rip), %eax
	ret
	.globl	"Nucleu39.Inaltime"
"Nucleu39.Inaltime":
	movl	ina(%rip), %eax
	ret

	.section .rodata
ecran44:
	.asciz	"/metal/ecran"
	.p2align 3
vectori44:                                 /* 48 de rutine, apoi 48 de numere de vector */
	.quad	exc18_0, exc18_1, exc18_2, exc18_3, exc18_4, exc18_5, exc18_6, exc18_7
	.quad	exc18_8, exc18_9, exc18_10, exc18_11, exc18_12, exc18_13, exc18_14, 0
	.quad	exc18_16, exc18_17, exc18_18, exc18_19
	.quad	tim19, irq_33, irq_34, irq_35, irq_36, irq_37, irq_38, irq_39
	.quad	irq_40, irq_41, irq_42, irq_43, irq_44, irq_45, irq_46, irq_47
	.quad	0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
	.byte	0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19
	.byte	32,33,34,35,36,37,38,39,40,41,42,43,44,45,46,47
	.byte	0,0,0,0,0,0,0,0,0,0,0,0
	.text
	.globl	"Nucleu39.init"
"Nucleu39.init":
	ret
/* variabilele care erau in open() din runtime */
	.local	idt
	.comm	idt,4096,16
	.local	tsc0
	.comm	tsc0,8,8
	.local	rkr
	.comm	rkr,1,1
	.local	rmr
	.comm	rmr,1,1
