/* metal0.S - Pixipogo Metal: oul (pornirea). Multiboot 1, apoi modul lung (64 de biti), SSE pornit,
   apoi cheama main() - programul Oberon. Ofera port serial COM1: metal_putc, metal_puts.
   metal0v (metal17): cere placa video de la incarcator (Limine/GRUB) si mapeaza 64 GB.
   Pion & Claude, 27.11.2026
   metal18 (treapta 0 spre kernel): GDT cu segmente pentru inelul 3 si TSS; exceptiile 0-19 au
   handlere proprii (exc18_N) care afiseaza numele, RIP, codul de eroare, CR2 si registrele;
   #DF (8) ruleaza pe stiva separata IST1, deci si o stiva stricata da mesaj, nu repornire.
   Restul e neschimbat fata de metal17.  Pion & Claude, 10.12.2026
   metal19 (treapta 1): multitasking preemptiv. PIT la 1000 Hz pe IRQ0 -> tim19, care salveaza
   toate registrele + FPU/SSE si poate schimba sarcina. Pixipogo (main) e sarcina 0; mai sunt
   "idle" (hlt) si "ceas" (o linie pe serial la 10 s). usleep >= 1 ms doarme in loc sa astepte.
   malloc/free/calloc/realloc/vprintf/usleep din metal17 au devenit *17, iar cele noi le pazesc.
   Functii noi: sarcina19_noua, cedeaza19, dormi19, lacat19/deschide19, sarcina19_traieste.
   metal20-23: inel 3, apeluri de sistem, memorie separata, ELF de pe stick, panourile zanelor.
   metal30: Cub (Styx in 3D) e scris in Oberon - Cub1.Mod, compilat cu OLLX - si se leaga alaturi;
   in C au ramas transportul (COM2, retea, browser, apelul 12) si Nucleu30 (ce ii da nucleul lui Cub1).
   metal31: si reteaua (placa, ARP, DHCP, TCP, colturile, browserul) e in Oberon - Retea7.Mod; in C mai e
   doar Nucleu31 (ceasul, somnul, lacatul, pagina).
   metal32: si planificatorul e in Oberon - Plan1.Mod (tabelul sarcinilor, ceasul, Cedeaza/Dormi/Iesire,
   sarcinile noi, idle); tim19 cheama direct Plan1.Ceas. Nucleu32: cli/sti/hlt/int 32 (aici) si CR3 (C).
   metal33: nucleul Tor7 - main e Tor7.Mod (Oberon), nu mai e Pixipogo; stickul (USB xHCI + FAT32) e
   Fat4.Mod (Oberon). Primul program vine de pe stick (init=, implicit INIT.ELF) si ruleaza in inelul 3.
   metal34: INIT.ELF e si in nucleu: daca lipseste de pe stick, nucleul il scrie acolo.
   metal35: Tor7 1b - fisierele scrise ajung pe stick (fat_scrie_tot la 1 s), nucleul curata sarcinile
   terminate (Plan2.Curata); modulele: Tor7b, Plan2, Cub2, Retea8, Fat4, Litere1.
   metal36: Tor7 1c - linia de comanda pe ecranul nucleului (Tor7c), Plan3 (opreste).
   metal37: Tor7 1d - apelurile de sistem (Apel1) si incarcatorul ELF (Elf1) sunt in Oberon; in C a ramas
   doar impartirea argumentelor si Nucleu36 (copierea in memoria programelor, tabelele de pagini).
   metal38: Tor7 1e - panourile zanelor (Panou1): F1..F8, swipe, celulele, cine primeste intrarea; in C
   raman pixelii (Nucleu37).
   metal39: Tor7 1f - tastatura si mouse-ul (Tastatura1): codurile de scanare, Shift/Ctrl/Alt, sagetile,
   Ctrl+Alt+Del, pachetele mouse-ului; intrare17 din runtime nu mai e folosit.
   metal40: Tor7 1g - textul (putchar) trece prin Text1: serial + jurnalul de pe F1.
   metal41: Tor7 1h - fisierele (fopen/fgetc/fputc/fclose/remove) sunt in Oberon: Fisiere1 + Fat5, direct pe stick.
   metal42: Tor7 1i - malloc/free/calloc/realloc in Oberon (Memorie1); free chiar elibereaza.
   metal43: Tor7 1j - din runtime-ul C (metal17) raman doar functiile folosite (dce.py le alege): ies GL,
   sunetul, soclurile, fisierele si malloc-ul vechi; memcpy / pe_ecran / asteptarea sunt in assembly.
   metal44: Tor7 1k - ceasul (clock_gettime), legatura ecranului (open/lseek/mmap .fb .in), IDT/PIC/APIC si
   calibrarea in assembly (baza44.s); pornirea ecranului si a tastaturii/mouse-ului in Oberon (Ecran1, Ps2a).
   metal45: Tor7 1l - actualizarile (Actualizare1, Retea9, Tor7j): zanele si nucleul se schimba prin retea sau din
   PIXIPOGO/NOU/; nucleul nou e probat 60 s, cel vechi ramane in meniul Limine.
   metal46: Toor7 1m - numele nucleului se scrie cu doi O: Toor = root (radacina) intors. Module: Toor7, Actualizare2,
   Retea10, Cub3; primul program din nucleu e Init2.
   metal47: Toor7 1n - parola la actualizari (Actualizare3, Retea11), zana actualizata isi pastreaza celula (Panou2),
   fisierele au si ora (Fat6, Fisiere2).
   metal48: Toor7 1o - runtime-ul metal17 (C) a iesit de tot: pornirea, ecranul, textul de la pornire, printf,
   intreruperile PS/2 sunt in assembly (rt48.s). In C a ramas doar lipiciul din plan48.c.
   metal49: Toor7 1p - si lipiciul a iesit din C: lipici49.s (assembly) + Lipici1.Mod (Oberon). Nucleul e acum
   doar assembly + Oberon. */
        .set MB_MAGIC, 0x1BADB002
        .set MB_FLAGS, 0x00010007          /* aliniere, harta memoriei, adrese in antet (merge si cu ELF64) */
        .section .text.boot, "ax"
        .code32
        .align 4
mb_header:
        .long MB_MAGIC
        .long MB_FLAGS
        .long -(MB_MAGIC + MB_FLAGS)
        .long mb_header                    /* header_addr */
        .long __load_start                 /* load_addr */
        .long __load_end                   /* load_end_addr */
        .long __bss_end                    /* bss_end_addr */
        .long _start32                     /* entry_addr */
        .long 0, 0, 0, 32                  /* video: liniar, rezolutia ecranului, 32 biti */

        .globl _start32
_start32:
        cli
        mov $stack_top, %esp
        mov %ebx, mb_info                  /* adresa structurii multiboot, pentru mai tarziu */
        /* tabele de pagini: primii 64 GB identic, cu pagini de 2 MB */
        mov $pml4, %edi
        mov $pdpt, %eax
        or $3, %eax
        mov %eax, (%edi)
        mov $pdpt, %edi
        mov $pd0, %eax
        mov $0, %ecx
1:      mov %eax, %edx
        or $3, %edx
        mov %edx, (%edi,%ecx,8)
        add $4096, %eax
        inc %ecx
        cmp $64, %ecx
        jne 1b
        mov $pd0, %edi
        mov $0, %ecx
2:      mov %ecx, %eax
        shl $21, %eax
        or $0x83, %eax                     /* prezent, scriere, pagina mare */
        mov %eax, (%edi,%ecx,8)
        mov %ecx, %eax
        shr $11, %eax                      /* partea de sus a adresei (peste 4 GB) */
        mov %eax, 4(%edi,%ecx,8)
        inc %ecx
        cmp $32768, %ecx
        jne 2b
        mov $pml4, %eax
        mov %eax, %cr3
        mov %cr4, %eax
        or $0x620, %eax                    /* PAE + OSFXSR + OSXMMEXCPT (SSE) */
        mov %eax, %cr4
        mov $0xC0000080, %ecx
        rdmsr
        or $0x100, %eax                    /* LME */
        wrmsr
        mov %cr0, %eax
        and $0xFFFFFFFB, %eax              /* fara emulare FPU */
        or $0x80000002, %eax               /* paginare + MP */
        mov %eax, %cr0
        lgdt gdt_ptr
        ljmp $0x08, $start64

        .code64
start64:
        mov $0x10, %ax
        mov %ax, %ds
        mov %ax, %es
        mov %ax, %ss
        xor %ax, %ax
        mov %ax, %fs
        mov %ax, %gs
        mov $stack_top, %rsp
        fninit
        call serial_init
        call tss18_porneste                /* metal18: TSS + stiva IST1 pentru #DF */
        call metal_porneste                /* metal10: fereastra pentru controlerul USB peste 4 GB */
        call plan19_porneste               /* metal19: ecran + IDT, ceas 1000 Hz, sarcini */
        call main
        call plan19_opreste                /* metal19: inapoi la o singura sarcina */
        call metal_gata                    /* metal17: fisierele ramase, pe stick */
        lea bye(%rip), %rdi
        call metal_puts
        mov $0x501, %dx                    /* iesire din QEMU (isa-debug-exit), apoi oprire */
        mov $0, %al
        out %al, %dx
3:      hlt
        jmp 3b

serial_init:
        mov $0x3F9, %dx; mov $0x00, %al; out %al, %dx
        mov $0x3FB, %dx; mov $0x80, %al; out %al, %dx
        mov $0x3F8, %dx; mov $0x01, %al; out %al, %dx     /* 115200 */
        mov $0x3F9, %dx; mov $0x00, %al; out %al, %dx
        mov $0x3FB, %dx; mov $0x03, %al; out %al, %dx     /* 8N1 */
        mov $0x3FA, %dx; mov $0xC7, %al; out %al, %dx
        ret

        .globl metal_putc                  /* void metal_putc(int c) */
metal_putc:
        mov $0x3FD, %dx
4:      in %dx, %al
        test $0x20, %al
        jz 4b
        mov %dil, %al
        mov $0x3F8, %dx
        out %al, %dx
        ret

        .globl metal_puts                  /* void metal_puts(const char *s) */
metal_puts:
        push %rbx
        mov %rdi, %rbx
5:      movzbl (%rbx), %edi
        test %edi, %edi
        jz 6f
        cmp $10, %edi
        jne 7f
        push %rdi
        mov $13, %edi
        call metal_putc
        pop %rdi
7:      call metal_putc
        inc %rbx
        jmp 5b
6:      pop %rbx
        ret

        .section .rodata
bye:    .asciz "\n[metal0: programul s-a terminat]\n"
        .section .data
        .align 16
        .globl gdt
gdt:    .quad 0                            /* 0x00 */
        .quad 0x00AF9A000000FFFF           /* 0x08 cod 64, kernel */
        .quad 0x00CF92000000FFFF           /* 0x10 date, kernel */
        .quad 0x00CFF2000000FFFF           /* 0x18 date, inel 3 (ordinea ceruta de sysret) */
        .quad 0x00AFFA000000FFFF           /* 0x20 cod 64, inel 3 */
gdt_tss:.quad 0, 0                         /* 0x28 TSS (16 octeti, completat de tss18_porneste) */
gdt_ptr:
        .word 55
        .long gdt

        .section .bss
        .align 4096
        .globl pml4
pml4:   .skip 4096
pdpt:   .skip 4096
        .globl pd0
pd0:    .skip 4096*64
        .globl mb_info
mb_info: .skip 8
        .align 16
        .skip 65536
stack_top:
	.text
/* ===================== metal48: runtime-ul nucleului, scris in assembly =====================
   Inlocuieste tot ce mai ramasese din runtime-ul metal17 (C compilat, venit din Pixipogo):
     metal_porneste  - mouse=, ecranul, fereastra pentru controlerul USB peste 4 GB
     video_porneste  - ecranul din harta multiboot (sau placa Bochs din QEMU)
     arg, fus        - valori de pe linia de pornire (nume=N, ora=+H:MM)
     irq_c           - intreruperile PS/2 (cozile rk / rm) si sfarsitul intreruperii (PIC)
     putchar17       - textul de la pornire: serial + litere 8x8 marite pe ecran, cat inca nu e ecranul grafic
     printf, vprintf17, puts, memset, strlen, strcpy
   Rutinele de intrerupere (irq_comun, irq_N) sunt cele de dinainte, mutate aici.
   Pion & Claude, 11.12.2026 */

	.text
/* ---- rutinele intreruperilor (neschimbate) ---- */
/* rutinele intreruperilor: salveaza registrele si FPU/SSE, cheama irq_c(vector) */
irq_comun:
	pushq	%rax
	pushq	%rcx
	pushq	%rdx
	pushq	%rsi
	pushq	%rdi
	pushq	%r8
	pushq	%r9
	pushq	%r10
	pushq	%r11
	subq	$520, %rsp                      # imm = 0x208
	fxsave	(%rsp)
	movq	592(%rsp), %rdi
	callq	irq_c
	fxrstor	(%rsp)
	addq	$520, %rsp                      # imm = 0x208
	popq	%r11
	popq	%r10
	popq	%r9
	popq	%r8
	popq	%rdi
	popq	%rsi
	popq	%rdx
	popq	%rcx
	popq	%rax
	addq	$8, %rsp
	iretq
	.globl	irq_0
irq_0:
	pushq	$0
	jmp	irq_comun
	.globl	irq_1
irq_1:
	pushq	$1
	jmp	irq_comun
	.globl	irq_2
irq_2:
	pushq	$2
	jmp	irq_comun
	.globl	irq_3
irq_3:
	pushq	$3
	jmp	irq_comun
	.globl	irq_4
irq_4:
	pushq	$4
	jmp	irq_comun
	.globl	irq_5
irq_5:
	pushq	$5
	jmp	irq_comun
	.globl	irq_6
irq_6:
	pushq	$6
	jmp	irq_comun
	.globl	irq_7
irq_7:
	pushq	$7
	jmp	irq_comun
	.globl	irq_9
irq_9:
	pushq	$9
	jmp	irq_comun
	.globl	irq_16
irq_16:
	pushq	$16
	jmp	irq_comun
	.globl	irq_18
irq_18:
	pushq	$18
	jmp	irq_comun
	.globl	irq_19
irq_19:
	pushq	$19
	jmp	irq_comun
	.globl	irq_8
irq_8:
	addq	$8, %rsp
	pushq	$8
	jmp	irq_comun
	.globl	irq_10
irq_10:
	addq	$8, %rsp
	pushq	$10
	jmp	irq_comun
	.globl	irq_11
irq_11:
	addq	$8, %rsp
	pushq	$11
	jmp	irq_comun
	.globl	irq_12
irq_12:
	addq	$8, %rsp
	pushq	$12
	jmp	irq_comun
	.globl	irq_13
irq_13:
	addq	$8, %rsp
	pushq	$13
	jmp	irq_comun
	.globl	irq_14
irq_14:
	addq	$8, %rsp
	pushq	$14
	jmp	irq_comun
	.globl	irq_17
irq_17:
	addq	$8, %rsp
	pushq	$17
	jmp	irq_comun
	.globl	irq_32
irq_32:
	pushq	$32
	jmp	irq_comun
	.globl	irq_33
irq_33:
	pushq	$33
	jmp	irq_comun
	.globl	irq_34
irq_34:
	pushq	$34
	jmp	irq_comun
	.globl	irq_35
irq_35:
	pushq	$35
	jmp	irq_comun
	.globl	irq_36
irq_36:
	pushq	$36
	jmp	irq_comun
	.globl	irq_37
irq_37:
	pushq	$37
	jmp	irq_comun
	.globl	irq_38
irq_38:
	pushq	$38
	jmp	irq_comun
	.globl	irq_39
irq_39:
	pushq	$39
	jmp	irq_comun
	.globl	irq_40
irq_40:
	pushq	$40
	jmp	irq_comun
	.globl	irq_41
irq_41:
	pushq	$41
	jmp	irq_comun
	.globl	irq_42
irq_42:
	pushq	$42
	jmp	irq_comun
	.globl	irq_43
irq_43:
	pushq	$43
	jmp	irq_comun
	.globl	irq_44
irq_44:
	pushq	$44
	jmp	irq_comun
	.globl	irq_45
irq_45:
	pushq	$45
	jmp	irq_comun
	.globl	irq_46
irq_46:
	pushq	$46
	jmp	irq_comun
	.globl	irq_47
irq_47:
	pushq	$47
	jmp	irq_comun



/* ---- memorie si siruri ---- */
	.globl	memset
memset:                                    /* (d, c, n) -> d */
	movq	%rdi, %r9
	movl	%esi, %eax
	movq	%rdx, %rcx
	rep stosb
	movq	%r9, %rax
	ret

	.globl	strlen
strlen:
	xorl	%eax, %eax
1:	cmpb	$0, (%rdi,%rax)
	je	2f
	incq	%rax
	jmp	1b
2:	ret

	.globl	strcpy
strcpy:                                    /* (d, s) -> d */
	movq	%rdi, %rax
	xorl	%ecx, %ecx
1:	movb	(%rsi,%rcx), %dl
	movb	%dl, (%rdi,%rcx)
	incq	%rcx
	testb	%dl, %dl
	jnz	1b
	ret

	.globl	metal_gata
	.globl	retea
metal_gata:
retea:
	ret

/* ---- intreruperile ---- */
	.globl	irq_c
irq_c:                                     /* rdi = vectorul */
	cmpq	$31, %rdi
	ja	1f
	movq	%rdi, %rsi                         /* o exceptie fara rutina proprie: oprim tot */
	leaq	exc48(%rip), %rdi
	xorl	%eax, %eax
	andq	$-16, %rsp
	call	printf
9:	cli
	hlt
	jmp	9b
1:	incl	nirq(%rip)
	cmpq	$33, %rdi                          /* IRQ1 tastatura, IRQ12 mouse */
	je	2f
	cmpq	$44, %rdi
	jne	5f
2:	movl	$4, %r8d                           /* cel mult 4 octeti deodata */
3:	inb	$0x64, %al
	testb	$1, %al
	jz	5f
	movb	%al, %cl
	inb	$0x60, %al
	testb	$0x20, %cl
	jnz	4f
	movzbl	rkw(%rip), %ecx                    /* tastatura */
	leaq	rk(%rip), %rdx
	movb	%al, (%rdx,%rcx)
	incb	rkw(%rip)
	jmp	6f
4:	movzbl	rmw(%rip), %ecx                    /* mouse: octetul si cand a venit (TSC) */
	leaq	rm(%rip), %rdx
	movb	%al, (%rdx,%rcx)
	movq	%rdi, %r9
	rdtsc
	shlq	$32, %rdx
	orq	%rdx, %rax
	movzbl	rmw(%rip), %ecx
	leaq	rmt(%rip), %rdx
	movq	%rax, (%rdx,%rcx,8)
	incb	rmw(%rip)
	movq	%r9, %rdi
6:	decl	%r8d
	jnz	3b
5:	cmpq	$40, %rdi
	jb	7f
	movb	$0x20, %al
	outb	%al, $0xA0
7:	movb	$0x20, %al
	outb	%al, $0x20
	ret

/* ---- linia de pornire ---- */
	.globl	arg
arg:                                       /* (nume, implicit): valoarea din "nume=N" (cu semn), sau implicit */
	movl	%esi, %eax
	movq	mb_info(%rip), %rcx
	testq	%rcx, %rcx
	jz	9f
	testb	$4, (%rcx)
	jz	9f
	movl	16(%rcx), %edx                     /* linia (adresa pe 32 de biti) */
	movq	%rdx, %r8                          /* inceputul liniei */
	xorl	%r10d, %r10d                       /* lungimea numelui */
1:	cmpb	$0, (%rdi,%r10)
	je	2f
	incq	%r10
	jmp	1b
2:	cmpb	$0, (%rdx)
	je	9f
	cmpq	%r8, %rdx                          /* la inceput sau dupa spatiu */
	je	3f
	cmpb	$' ', -1(%rdx)
	jne	8f
3:	xorl	%r9d, %r9d
4:	cmpq	%r10, %r9
	je	5f
	movb	(%rdx,%r9), %cl
	cmpb	(%rdi,%r9), %cl
	jne	8f
	incq	%r9
	jmp	4b
5:	cmpb	$'=', (%rdx,%r10)
	jne	8f
	leaq	1(%rdx,%r10), %rdx
	movl	$1, %r11d
	cmpb	$'-', (%rdx)
	jne	6f
	movl	$-1, %r11d
	incq	%rdx
	jmp	7f
6:	cmpb	$'+', (%rdx)
	jne	7f
	incq	%rdx
7:	xorl	%eax, %eax
71:	movzbl	(%rdx), %ecx
	subl	$'0', %ecx
	cmpl	$9, %ecx
	ja	72f
	imull	$10, %eax, %eax
	addl	%ecx, %eax
	incq	%rdx
	jmp	71b
72:	imull	%r11d, %eax
	ret
8:	incq	%rdx
	jmp	2b
9:	ret

	.globl	fus
fus:                                       /* fusul orar din "ora=+H:MM", in minute */
	movq	mb_info(%rip), %rcx
	xorl	%eax, %eax
	testq	%rcx, %rcx
	jz	9f
	testb	$4, (%rcx)
	jz	9f
	movl	16(%rcx), %edx
1:	cmpb	$0, (%rdx)
	je	9f
	cmpb	$'o', (%rdx)
	jne	2f
	cmpb	$'r', 1(%rdx)
	jne	2f
	cmpb	$'a', 2(%rdx)
	jne	2f
	cmpb	$'=', 3(%rdx)
	je	3f
2:	incq	%rdx
	jmp	1b
3:	addq	$4, %rdx
	movl	$1, %r8d
	cmpb	$'-', (%rdx)
	jne	4f
	movl	$-1, %r8d
	incq	%rdx
	jmp	5f
4:	cmpb	$'+', (%rdx)
	jne	5f
	incq	%rdx
5:	xorl	%esi, %esi                         /* ore */
6:	movzbl	(%rdx), %ecx
	subl	$'0', %ecx
	cmpl	$9, %ecx
	ja	7f
	imull	$10, %esi, %esi
	addl	%ecx, %esi
	incq	%rdx
	jmp	6b
7:	imull	$60, %esi, %esi
	cmpb	$':', (%rdx)
	jne	8f
	incq	%rdx
	xorl	%eax, %eax                         /* minute */
71:	movzbl	(%rdx), %ecx
	subl	$'0', %ecx
	cmpl	$9, %ecx
	ja	8f
	imull	$10, %eax, %eax
	addl	%ecx, %eax
	incq	%rdx
	jmp	71b
8:	addl	%esi, %eax
	imull	%r8d, %eax
9:	ret

/* ---- ecranul ---- */
	.globl	video_porneste
video_porneste:                            /* 1 daca avem ecran grafic de 32 de biti */
	movl	$1, %eax
	cmpq	$0, lfb(%rip)
	jne	9f
	movq	mb_info(%rip), %rax
	testq	%rax, %rax
	jz	5f
	testb	$16, 1(%rax)                       /* bitul 12: framebuffer */
	jz	5f
	cmpb	$1, 109(%rax)                      /* RGB */
	jne	5f
	cmpb	$32, 108(%rax)                     /* 32 de biti */
	jne	5f
	movq	88(%rax), %rcx
	testq	%rcx, %rcx
	jz	5f
	movl	100(%rax), %edx
	cmpl	$320, %edx
	jb	5f
	movl	104(%rax), %esi
	cmpl	$200, %esi
	jb	5f
	movl	96(%rax), %edi
	movq	%rcx, lfb(%rip)
	movl	%edx, lat(%rip)
	movl	%esi, ina(%rip)
	shrl	$2, %edi
	movl	%edi, pas(%rip)
	movzbl	110(%rax), %ecx                    /* pozitia rosului */
	movl	%ecx, vpoz0(%rip)
	movzbl	112(%rax), %edx
	movl	%edx, vpoz1(%rip)
	movzbl	114(%rax), %edx
	movl	%edx, vpoz2(%rip)
	xorl	%eax, %eax                         /* rosu jos (0) si albastru la 16: schimbam */
	testl	%ecx, %ecx
	jnz	1f
	cmpl	$16, %edx
	jne	1f
	movl	$1, %eax
1:	movl	%eax, rosu_jos(%rip)
	movl	$1, %eax
9:	ret
5:	movl	$0x80000000, %r8d                  /* fara harta: placa Bochs (1234:1111) din QEMU, pe magistralele 0..255 */
6:	movl	%r8d, %eax
	movw	$0xCF8, %dx
	outl	%eax, %dx
	movw	$0xCFC, %dx
	inl	%dx, %eax
	cmpl	$0x11111234, %eax
	je	7f
	addl	$0x800, %r8d                       /* urmatorul dispozitiv */
	cmpl	$0x81000000, %r8d
	jb	6b
	xorl	%eax, %eax
	ret
7:	leal	0x10(%r8), %eax                    /* BAR0 */
	movw	$0xCF8, %dx
	outl	%eax, %dx
	movw	$0xCFC, %dx
	inl	%dx, %eax
	andl	$-16, %eax
	jz	8f
	movl	%eax, %ecx
	movw	$0x1CE, %dx                        /* VBE: oprit, latime, inaltime, 32 bpp, pornit cu LFB */
	movw	$4, %ax
	outw	%ax, %dx
	incw	%dx
	xorl	%eax, %eax
	outw	%ax, %dx
	decw	%dx
	movw	$1, %ax
	outw	%ax, %dx
	incw	%dx
	movw	lat(%rip), %ax
	outw	%ax, %dx
	decw	%dx
	movw	$2, %ax
	outw	%ax, %dx
	incw	%dx
	movw	ina(%rip), %ax
	outw	%ax, %dx
	decw	%dx
	movw	$3, %ax
	outw	%ax, %dx
	incw	%dx
	movw	$32, %ax
	outw	%ax, %dx
	decw	%dx
	movw	$4, %ax
	outw	%ax, %dx
	incw	%dx
	movw	$0x41, %ax
	outw	%ax, %dx
	movl	%ecx, %eax
	movq	%rax, lfb(%rip)
	movl	lat(%rip), %eax
	movl	%eax, pas(%rip)
	movl	$1, %eax
	ret
8:	xorl	%eax, %eax
	ret

	.globl	metal_porneste
metal_porneste:                            /* inainte de main: mouse=, ecranul, fereastra USB */
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	leaq	s_mouse(%rip), %rdi
	movl	$1, %esi
	call	arg
	cmpl	$2, %eax
	jge	1f
	movl	$1, %eax
1:	movl	%eax, mouse_k(%rip)
	call	video_porneste
	testl	%eax, %eax
	jz	2f
	call	fus
	leaq	s_gol(%rip), %rcx
	cmpl	$0, rosu_jos(%rip)
	je	3f
	leaq	s_schimb(%rip), %rcx
3:	pushq	%rax                               /* argumentul 8: fus (stiva ramane aliniata la 16) */
	pushq	%rcx                               /* argumentul 7: " (schimb...)" */
	leaq	s_ecran(%rip), %rdi
	movl	lat(%rip), %esi
	movl	ina(%rip), %edx
	movl	vpoz0(%rip), %ecx
	movl	vpoz1(%rip), %r8d
	movl	vpoz2(%rip), %r9d
	xorl	%eax, %eax
	call	printf
	addq	$16, %rsp
2:	movl	$0x80000000, %ebx                  /* controlerul USB xHCI (0C0330) cu BAR peste 4 GB: il vedem la 0xFFC00000 */
4:	movl	%ebx, %eax
	movw	$0xCF8, %dx
	outl	%eax, %dx
	movw	$0xCFC, %dx
	inl	%dx, %eax
	cmpw	$-1, %ax
	je	5f
	leal	8(%rbx), %eax
	movw	$0xCF8, %dx
	outl	%eax, %dx
	movw	$0xCFC, %dx
	inl	%dx, %eax
	andl	$-256, %eax
	cmpl	$0x0C033000, %eax
	je	6f
5:	addl	$0x100, %ebx                       /* urmatoarea functie (magistralele 0..7) */
	cmpl	$0x80080000, %ebx
	jb	4b
	jmp	9f
6:	leal	0x10(%rbx), %eax
	movw	$0xCF8, %dx
	outl	%eax, %dx
	movw	$0xCFC, %dx
	inl	%dx, %eax
	movl	%eax, %r12d                        /* BAR0 */
	andl	$6, %eax
	cmpl	$4, %eax                           /* 64 de biti? */
	jne	9f
	leal	0x14(%rbx), %eax
	movw	$0xCF8, %dx
	outl	%eax, %dx
	movw	$0xCFC, %dx
	inl	%dx, %eax
	testl	%eax, %eax
	jz	9f                                 /* sub 4 GB: nimic de facut */
	shlq	$32, %rax
	movl	%r12d, %esi
	andl	$-16, %esi
	orq	%rax, %rsi                         /* adresa fizica */
	movq	%rsi, %rax
	andq	$-0x200000, %rax
	leaq	pd0(%rip), %rcx
	leaq	0x9B(%rax), %rdx                   /* 2 MB, prezent, scris, PWT+PCD */
	movq	%rdx, 16368(%rcx)
	addq	$0x20009B, %rax
	movq	%rax, 16376(%rcx)
	movl	$0xFFC00000, %eax
	invlpg	(%rax)
	movl	$0xFFE00000, %eax
	invlpg	(%rax)
	andl	$0x1FFFF0, %r12d
	orl	$0xFFC00000, %r12d
	leaq	s_usb(%rip), %rdi
	movl	%r12d, %edx
	xorl	%eax, %eax
	call	printf
9:	popq	%r13
	popq	%r12
	popq	%rbx
	ret

/* ---- textul de la pornire ---- */
	.globl	putchar17
putchar17:                                 /* serial; pana la ecranul grafic si pe ecran (litere 8x8 marite de 2 ori) */
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	movl	%edi, %ebx
	cmpl	$27, %edi                          /* ESC ... BEL: secventele terminalului nu se scriu */
	jne	1f
	movb	$1, skip_osc(%rip)
	jmp	99f
1:	cmpb	$0, skip_osc(%rip)
	je	2f
	cmpl	$7, %ebx
	jne	99f
	movb	$0, skip_osc(%rip)
	jmp	99f
2:	cmpl	$10, %ebx
	jne	3f
	movl	$13, %edi
	call	metal_putc
3:	movl	%ebx, %edi
	call	metal_putc
	cmpb	$0, ecran_activ(%rip)
	jne	99f
	movl	cinit(%rip), %eax
	testl	%eax, %eax
	jnz	5f
	movl	$1, cinit(%rip)                    /* prima data: ecranul, umplut cu fundalul */
	call	video_porneste
	testl	%eax, %eax
	jnz	4f
	movl	$2, cinit(%rip)
	jmp	99f
4:	xorl	%edi, %edi
	movl	ina(%rip), %esi
	call	sterge48
	movl	cinit(%rip), %eax
5:	cmpl	$1, %eax
	jne	99f
	cmpl	$13, %ebx
	jne	6f
	movl	$0, cx48(%rip)
	jmp	99f
6:	cmpl	$10, %ebx
	jne	7f
	movl	$0, cx48(%rip)
	incl	cy48(%rip)
	jmp	20f
7:	leal	-32(%rbx), %eax
	cmpl	$94, %eax
	ja	99f
	/* litera: 16 x 16 pixeli, randul cy * 18 + 1 */
	movl	cy48(%rip), %eax
	imull	$18, %eax, %eax
	incl	%eax                               /* y */
	movslq	pas(%rip), %r8
	movslq	%eax, %rax
	imulq	%r8, %rax
	movslq	cx48(%rip), %rcx
	shlq	$4, %rcx
	addq	%rcx, %rax
	shlq	$2, %rax
	addq	lfb(%rip), %rax                    /* stanga sus */
	shlq	$2, %r8                            /* pasul, in octeti */
	leaq	font8(%rip), %r9
	movslq	%ebx, %rcx
	leaq	(%r9,%rcx,8), %r9                  /* cele 8 randuri ale literei */
	xorl	%r10d, %r10d                       /* rand 0..15 */
8:	movl	%r10d, %ecx
	shrl	$1, %ecx
	movzbl	(%r9,%rcx), %r11d
	xorl	%ecx, %ecx                         /* coloana 0..7, cate 2 pixeli */
9:	movl	$0x140C24, %edx
	btl	%ecx, %r11d
	jnc	10f
	movl	$0xF0ECFA, %edx
10:	movl	%edx, (%rax,%rcx,8)
	movl	%edx, 4(%rax,%rcx,8)
	incl	%ecx
	cmpl	$8, %ecx
	jb	9b
	addq	%r8, %rax
	incl	%r10d
	cmpl	$16, %r10d
	jb	8b
	incl	cx48(%rip)
	movl	lat(%rip), %eax
	shrl	$4, %eax
	cmpl	%eax, cx48(%rip)
	jl	20f
	movl	$0, cx48(%rip)
	incl	cy48(%rip)
20:	movl	ina(%rip), %eax                    /* dupa ultimul rand: urcam totul cu 18 pixeli */
	xorl	%edx, %edx
	movl	$18, %ecx
	divl	%ecx
	movl	%eax, %r12d                        /* randuri de text */
	cmpl	%r12d, cy48(%rip)
	jl	99f
	leal	-1(%r12), %r13d
	imull	$18, %r13d, %r13d                  /* pixelii de mutat */
	movslq	pas(%rip), %r8
	shlq	$2, %r8
	movq	lfb(%rip), %rdi
	movq	%r8, %rax
	imulq	$18, %rax
	leaq	(%rdi,%rax), %rsi
	xorl	%r9d, %r9d
21:	cmpl	%r13d, %r9d
	jge	22f
	movslq	lat(%rip), %rcx
	shlq	$2, %rcx
	pushq	%rdi
	pushq	%rsi
	rep movsb
	popq	%rsi
	popq	%rdi
	addq	%r8, %rdi
	addq	%r8, %rsi
	incl	%r9d
	jmp	21b
22:	movl	%r13d, %edi
	movl	ina(%rip), %esi
	call	sterge48
	decl	%r12d
	movl	%r12d, cy48(%rip)
99:	movl	%ebx, %eax
	popq	%r13
	popq	%r12
	popq	%rbx
	ret

sterge48:                                  /* randurile edi .. esi-1 ale ecranului: fundal */
	movslq	pas(%rip), %r8
	shlq	$2, %r8
1:	cmpl	%esi, %edi
	jge	3f
	movslq	%edi, %rax
	imulq	%r8, %rax
	addq	lfb(%rip), %rax
	movl	lat(%rip), %ecx
2:	movl	$0x140C24, (%rax)
	addq	$4, %rax
	decl	%ecx
	jnz	2b
	incl	%edi
	jmp	1b
3:	ret

	.globl	puts
puts:                                      /* sirul + '\n' (prin putchar: serial + jurnalul nucleului) */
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

/* ---- printf ---- */
	.globl	printf
printf:                                    /* printf(fmt, ...): face va_list si cheama vprintf (cu lacat, din plan) */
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
	movl	$8, -32(%rbp)                      /* gp_offset: fmt e deja luat */
	movl	$48, -28(%rbp)                     /* fp_offset */
	leaq	-32(%rbp), %rsi
	call	vprintf
	leave
	ret

/* vprintf17(fmt, ap): %d %i %u %x %X %p %s %c %g %%, cu latime (N sau *), '-', '0', 'l'/'ll'/'z'.
   rbx fmt, r12 ap, r13 cate caractere, r14d latimea, r15d: bit0 '-', bit1 '0', bit2 lung */
	.globl	vprintf17
vprintf17:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	pushq	%r14
	pushq	%r15
	subq	$56, %rsp                          /* -96(%rbp) .. : tamponul numerelor (40 de octeti) */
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
12:	movzbl	(%rbx), %eax                       /* steaguri */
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
15:	movzbl	(%rbx), %eax                       /* latimea, cu cifre */
	subl	$'0', %eax
	cmpl	$9, %eax
	ja	16f
	imull	$10, %r14d, %r14d
	addl	%eax, %r14d
	incq	%rbx
	jmp	15b
16:	cmpb	$'.', (%rbx)                       /* precizia: o sarim */
	jne	17f
161:	incq	%rbx
	movzbl	(%rbx), %eax
	subl	$'0', %eax
	cmpl	$9, %eax
	jbe	161b
17:	movzbl	(%rbx), %eax                       /* marimea */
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
	movl	$'%', %edi                         /* '%' la sfarsit */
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
	movl	%eax, %edi                         /* %% sau necunoscut: il scriem */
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
23:	call	gp48                               /* %p: 0x + hexa */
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
	movl	%r14d, %ecx                        /* spatii in fata (aliniat la dreapta) */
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
244:	cmpl	$0, -68(%rbp)                      /* aliniat la stanga: spatii dupa */
	jle	10b
	movl	$' ', %edi
	call	pc48
	decl	-68(%rbp)
	jmp	244b
25:	call	gp48                               /* %c */
	movzbl	%al, %edi
	call	pc48
	jmp	10b
26:	call	fp48                               /* %g: numar real, cel mult 6 zecimale (fara zerourile de la coada) */
	call	real48
	jmp	10b
90:	movl	%r13d, %eax
	addq	$56, %rsp
	popq	%r15
	popq	%r14
	popq	%r13
	popq	%r12
	popq	%rbx
	popq	%rbp
	ret

pc48:                                      /* un caracter (edi) prin putchar; numaram */
	incl	%r13d
	jmp	putchar

gp48:                                      /* urmatorul argument intreg din va_list (r12) -> rax */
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

fp48:                                      /* urmatorul argument real -> xmm0 */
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

num48:                                     /* rax fara semn, r8d negativ, r9d baza; latimea r14d, steagurile r15d */
	pushq	%rbx
	pushq	%r12
	subq	$40, %rsp                          /* cifrele, de la coada */
	movq	%rax, %rcx
	xorl	%r12d, %r12d                       /* cate cifre */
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
	movl	%r14d, %ebx                        /* cat umplem */
	subl	%r12d, %ebx
	subl	%r8d, %ebx
	testl	$3, %r15d                          /* fara '-' si fara '0': spatii in fata */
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
3:	testl	$1, %r15d                          /* '0' (fara '-'): zerouri */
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
5:	testl	$1, %r15d                          /* '-': spatii dupa */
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

pc48r:                                     /* pc48 cu registrele lui num48 pastrate (r8, r9 se pierd la putchar) */
	pushq	%r8
	pushq	%r9
	subq	$8, %rsp
	call	pc48
	addq	$8, %rsp
	popq	%r9
	popq	%r8
	ret

real48:                                    /* xmm0: [-]intreg[.zecimale] */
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
1:	cvttsd2si %xmm0, %rax                      /* partea intreaga */
	cvtsi2sd %rax, %xmm1
	subsd	%xmm1, %xmm0
	mulsd	milion48(%rip), %xmm0
	addsd	jumate48(%rip), %xmm0
	cvttsd2si %xmm0, %rcx                      /* zecimalele, ca intreg din 6 cifre */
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
	movl	$6, %edx                           /* scoatem zerourile de la coada */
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
	movl	8(%rsp), %r14d                     /* cu zerouri in fata, cat sunt zecimalele */
	movl	$2, %r15d
	xorl	%r8d, %r8d
	movl	$10, %r9d
	call	num48
9:	addq	$24, %rsp
	ret

/* ---- date ---- */
	.section .rodata
exc48:	.asciz	"\nmetal11: exceptia %d - opresc\n"
s_mouse:	.asciz	"mouse"
s_gol:	.asciz	""
s_schimb:	.asciz	" (schimb rosu cu albastru)"
s_ecran:	.asciz	"metal17: ecran %d x %d, rosu la bitul %d, verde %d, albastru %d%s; fus orar %d min\n"
s_usb:	.asciz	"metal10: controlerul USB e la %p (peste 4 GB), vazut si la %x\n"
s_null:	.asciz	"(null)"
s_sunet:	.asciz	"sunet"
hexa48:	.asciz	"0123456789abcdef"
	.p2align 4
semn48:	.quad	0x8000000000000000, 0
milion48:	.double	1000000.0
jumate48:	.double	0.5
font8:
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.asciz	"\030<<\030\030\000\030"
	.asciz	"66\000\000\000\000\000"
	.asciz	"66\1776\17766"
	.asciz	"\f>\003\0360\037\f"
	.asciz	"\000c3\030\ffc"
	.asciz	"\0346\034n;3n"
	.asciz	"\006\006\003\000\000\000\000"
	.asciz	"\030\f\006\006\006\f\030"
	.asciz	"\006\f\030\030\030\f\006"
	.asciz	"\000f<\377<f\000"
	.asciz	"\000\f\f?\f\f\000"
	.ascii	"\000\000\000\000\000\f\f\006"
	.asciz	"\000\000\000?\000\000\000"
	.asciz	"\000\000\000\000\000\f\f"
	.asciz	"`0\030\f\006\003\001"
	.asciz	">cs{og>"
	.asciz	"\f\016\f\f\f\f?"
	.asciz	"\03630\034\0063?"
	.asciz	"\03630\03403\036"
	.asciz	"8<63\1770x"
	.asciz	"?\003\037003\036"
	.asciz	"\034\006\003\03733\036"
	.asciz	"?30\030\f\f\f"
	.asciz	"\03633\03633\036"
	.asciz	"\03633>0\030\016"
	.asciz	"\000\f\f\000\000\f\f"
	.ascii	"\000\f\f\000\000\f\f\006"
	.asciz	"\030\f\006\003\006\f\030"
	.asciz	"\000\000?\000\000?\000"
	.asciz	"\006\f\0300\030\f\006"
	.asciz	"\03630\030\f\000\f"
	.asciz	">c{{{\003\036"
	.asciz	"\f\03633?33"
	.asciz	"?ff>ff?"
	.asciz	"<f\003\003\003f<"
	.asciz	"\0376fff6\037"
	.asciz	"\177F\026\036\026F\177"
	.asciz	"\177F\026\036\026\006\017"
	.asciz	"<f\003\003sf|"
	.asciz	"333?333"
	.asciz	"\036\f\f\f\f\f\036"
	.asciz	"x00033\036"
	.asciz	"gf6\0366fg"
	.asciz	"\017\006\006\006Ff\177"
	.asciz	"cw\177\177kcc"
	.asciz	"cgo{scc"
	.asciz	"\0346ccc6\034"
	.asciz	"?ff>\006\006\017"
	.asciz	"\036333;\0368"
	.asciz	"?ff>6fg"
	.asciz	"\0363\007\01683\036"
	.asciz	"?-\f\f\f\f\036"
	.asciz	"333333?"
	.asciz	"33333\036\f"
	.asciz	"ccck\177wc"
	.asciz	"cc6\034\0346c"
	.asciz	"333\036\f\f\036"
	.asciz	"\177c1\030Lf\177"
	.asciz	"\036\006\006\006\006\006\036"
	.asciz	"\003\006\f\0300`@"
	.asciz	"\036\030\030\030\030\030\036"
	.asciz	"\b\0346c\000\000\000"
	.ascii	"\000\000\000\000\000\000\000\377"
	.asciz	"\f\f\030\000\000\000\000"
	.asciz	"\000\000\0360>3n"
	.asciz	"\007\006\006>ff;"
	.asciz	"\000\000\0363\0033\036"
	.asciz	"800>33n"
	.asciz	"\000\000\0363?\003\036"
	.asciz	"\0346\006\017\006\006\017"
	.ascii	"\000\000n33>0\037"
	.asciz	"\007\0066nffg"
	.asciz	"\f\000\016\f\f\f\036"
	.ascii	"0\00000033\036"
	.asciz	"\007\006f6\0366g"
	.asciz	"\016\f\f\f\f\f\036"
	.asciz	"\000\0003\177\177kc"
	.asciz	"\000\000\0373333"
	.asciz	"\000\000\036333\036"
	.ascii	"\000\000;ff>\006\017"
	.ascii	"\000\000n33>0x"
	.asciz	"\000\000;nf\006\017"
	.asciz	"\000\000>\003\0360\037"
	.asciz	"\b\f>\f\f,\030"
	.asciz	"\000\0003333n"
	.asciz	"\000\000333\036\f"
	.asciz	"\000\000ck\177\1776"
	.asciz	"\000\000c6\0346c"
	.ascii	"\000\000333>0\037"
	.asciz	"\000\000?\031\f&?"
	.asciz	"8\f\f\007\f\f8"
	.asciz	"\030\030\030\000\030\030\030"
	.asciz	"\007\f\f8\f\f\007"
	.asciz	"n;\000\000\000\000\000"
	.zero	8
	.size	font8, 1024


	.data
	.globl	lat
	.globl	ina
	.globl	pas
	.globl	mouse_k
	.globl	stdin
	.globl	stderr
	.p2align 3
lat:	.long	1280
ina:	.long	720
pas:	.long	1280
mouse_k:	.long	1
stdin:	.quad	0
stderr:	.quad	0

	.bss
	.p2align 3
vpoz0:	.long	0
vpoz1:	.long	0
vpoz2:	.long	0
cx48:	.long	0
cy48:	.long	0
cinit:	.long	0
skip_osc:	.byte	0
	.text
	.comm	ecran_activ,1,4
	.comm	fbhdr,32,16
	.comm	inbuf,4096,16
	.comm	lfb,8,8
	.comm	nirq,4,4
	.comm	ps2_gata,1,4
	.comm	rk,256,16
	.comm	rkw,1,1
	.comm	rm,256,16
	.comm	rmt,2048,16
	.comm	rmw,1,1
	.comm	rosu_jos,4,4
	.comm	tsc_ms,8,8

/* ===================== metal18: TSS si exceptii ===================== */
	.text
	.globl	tss18_porneste
tss18_porneste:                            /* scrie descriptorul TSS in GDT si il incarca */
	lea	tss18(%rip), %rax
	mov	%rax, %rdx
	shl	$16, %rdx
	mov	$0xFFFFFF0000, %rcx
	and	%rcx, %rdx                  /* baza 0..23 -> bitii 16..39 */
	or	$103, %rdx                  /* limita = 103 */
	mov	$0x890000000000, %rcx       /* prezent, TSS 64 disponibil */
	or	%rcx, %rdx
	mov	%rax, %rcx
	shr	$24, %rcx
	and	$0xFF, %rcx
	shl	$56, %rcx                   /* baza 24..31 */
	or	%rcx, %rdx
	mov	%rdx, gdt_tss(%rip)
	mov	%rax, %rcx
	shr	$32, %rcx
	mov	%rcx, gdt_tss+8(%rip)       /* baza 32..63 */
	lea	ist18_varf(%rip), %rax
	mov	%rax, tss18+36(%rip)        /* IST1 */
	lea	stack_top(%rip), %rax
	mov	%rax, tss18+4(%rip)         /* RSP0 (pentru inelul 3, mai tarziu) */
	movw	$104, tss18+102(%rip)       /* fara harta de porturi */
	mov	$0x28, %ax
	ltr	%ax
	ret

exc18_comun:                               /* stiva: vector, cod eroare, cadrul procesorului */
	cld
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
	mov	%rsp, %rdi
	and	$-16, %rsp
	call	exc20_raport                /* metal20: inel 3 -> opreste sarcina; kernel -> opreste tot */
1:	cli
	hlt
	jmp	1b

	.globl	exc18_0
exc18_0:
	pushq	$0
	pushq	$0
	jmp	exc18_comun
	.globl	exc18_1
exc18_1:
	pushq	$0
	pushq	$1
	jmp	exc18_comun
	.globl	exc18_2
exc18_2:
	pushq	$0
	pushq	$2
	jmp	exc18_comun
	.globl	exc18_3
exc18_3:
	pushq	$0
	pushq	$3
	jmp	exc18_comun
	.globl	exc18_4
exc18_4:
	pushq	$0
	pushq	$4
	jmp	exc18_comun
	.globl	exc18_5
exc18_5:
	pushq	$0
	pushq	$5
	jmp	exc18_comun
	.globl	exc18_6
exc18_6:
	pushq	$0
	pushq	$6
	jmp	exc18_comun
	.globl	exc18_7
exc18_7:
	pushq	$0
	pushq	$7
	jmp	exc18_comun
	.globl	exc18_8
exc18_8:
	pushq	$8
	jmp	exc18_comun
	.globl	exc18_9
exc18_9:
	pushq	$0
	pushq	$9
	jmp	exc18_comun
	.globl	exc18_10
exc18_10:
	pushq	$10
	jmp	exc18_comun
	.globl	exc18_11
exc18_11:
	pushq	$11
	jmp	exc18_comun
	.globl	exc18_12
exc18_12:
	pushq	$12
	jmp	exc18_comun
	.globl	exc18_13
exc18_13:
	pushq	$13
	jmp	exc18_comun
	.globl	exc18_14
exc18_14:
	pushq	$14
	jmp	exc18_comun
	.globl	exc18_16
exc18_16:
	pushq	$0
	pushq	$16
	jmp	exc18_comun
	.globl	exc18_17
exc18_17:
	pushq	$17
	jmp	exc18_comun
	.globl	exc18_18
exc18_18:
	pushq	$0
	pushq	$18
	jmp	exc18_comun
	.globl	exc18_19
exc18_19:
	pushq	$0
	pushq	$19
	jmp	exc18_comun

	.bss
	.align	16
	.globl	tss18
tss18:	.skip	112
	.align	16
	.skip	16384
ist18_varf:
	.text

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
	call	p7_fs_comutare              /* toor7-59: FS-ul programului Linux care continua */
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

/* ===================== metal21: intrarea apelurilor de sistem ===================== */
	.text
	.globl	sys21_intrare
sys21_intrare:                             /* syscall: rcx = rip-ul programului, r11 = rflags, IF=0 */
	movq	%rsp, sys21_rsp_u(%rip)     /* stiva de inel 3, pastrata o clipa (un singur procesor, IF=0) */
	movq	tss18+4(%rip), %rsp         /* stiva de kernel a sarcinii (TSS.rsp0) */
	pushq	sys21_rsp_u(%rip)
	pushq	%rcx
	pushq	%r11
	pushq	%rdi
	pushq	%rsi
	pushq	%rdx
	pushq	%r10
	pushq	%r8
	pushq	%r9
	subq	$520, %rsp                  /* 9*8 + 520 = 592: stiva ramane aliniata la 16 */
	fxsave	(%rsp)                      /* registrele SSE ale programului raman neatinse */
	sti                                 /* apelul poate fi intrerupt de ceas si poate dormi */
	cld
	movq	%r10, %rcx                  /* al 4-lea argument */
	movq	%rax, %r9                   /* numarul apelului = al 6-lea argument din C */
	call	p7_intra                    /* toor7-59: puntea7 (programele Linux) sau, pentru zane, sys21_c */
	cli
	fxrstor	(%rsp)
	addq	$520, %rsp
	popq	%r9
	popq	%r8
	popq	%r10
	popq	%rdx
	popq	%rsi
	popq	%rdi
	popq	%r11
	popq	%rcx
	popq	%rsp                        /* inapoi pe stiva de inel 3 */
	sysretq

	.bss
	.align	8
sys21_rsp_u:	.skip	8
	.text
/* ===================== metal43: bucatile din runtime rescrise in assembly =====================
   memcpy, punerea cadrului pe ecran (pe_ecran43) si asteptarea cu TSC (asteapta43) - inainte erau
   in runtime-ul metal17 (C), legate de GL, sunet si retea, pe care Tor7 nu le foloseste.
   Pion & Claude, 10.12.2026 */
	.text
	.globl	memcpy43
memcpy43:                                  /* memcpy(d, s, n): rdi, rsi, rdx */
	movq	%rdi, %rax
	movq	%rdx, %rcx
	shrq	$3, %rcx
	rep movsq
	movq	%rdx, %rcx
	andq	$7, %rcx
	rep movsb
	ret

	.globl	pe_ecran43
pe_ecran43:                                /* cadrul (lat x ina, 4 octeti) de la rdi pe ecran, rand cu rand */
	pushq	%rbx
	movq	lfb(%rip), %r8
	testq	%r8, %r8
	jz	3f
	movl	ina(%rip), %r9d                    /* randuri */
	movslq	pas(%rip), %r10
	shlq	$2, %r10                           /* pasul ecranului, in octeti */
	movl	lat(%rip), %r11d
	movl	rosu_jos(%rip), %ebx
1:	testl	%r9d, %r9d
	jz	3f
	movq	%r8, %rdx                          /* inceputul randului pe ecran */
	movl	%r11d, %ecx
2:	movl	(%rdi), %eax
	testl	%ebx, %ebx
	jz	4f
	bswapl	%eax                               /* rosu jos: 00RRGGBB -> 00BBGGRR */
	rorl	$8, %eax
4:	movl	%eax, (%rdx)
	addq	$4, %rdi
	addq	$4, %rdx
	decl	%ecx
	jnz	2b
	addq	%r10, %r8
	decl	%r9d
	jmp	1b
3:	popq	%rbx
	ret

	.globl	asteapta43
asteapta43:                                /* asteapta edi microsecunde, cu TSC (fara planificator) */
	rdtsc
	shlq	$32, %rdx
	orq	%rdx, %rax
	movq	%rax, %r8
	movl	%edi, %eax
	movq	tsc_ms(%rip), %rcx
	testq	%rcx, %rcx
	jnz	1f
	movq	$1000000, %rcx                     /* TSC necunoscut: ~1 GHz */
1:	mulq	%rcx
	movq	$1000, %rcx
	divq	%rcx
	addq	%rax, %r8                          /* tinta */
2:	pause
	rdtsc
	shlq	$32, %rdx
	orq	%rdx, %rax
	cmpq	%r8, %rax
	jb	2b
	xorl	%eax, %eax
	ret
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
	movl	%r12d, %edi                        /* toor7-60: un fir Linux? memoria e a grupului, nu se elibereaza */
	call	p7_curata
	testl	%eax, %eax
	jnz	1f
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
	call	"Apel7.InchideTot"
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
	call	"Apel7.init"
	call	"Panou2.init"
	call	"Tastatura3.init"
	call	"Tastatura3.Porneste"
	call	"Text1.init"
	call	"Fisiere3.init"
	call	"Lipici7.init"
	leaq	"Lipici7.Panouri"(%rip), %rdi      /* porneste= ruleaza din panouri, mai tarziu */
	xorl	%esi, %esi
	leaq	s_panouri(%rip), %rdx
	movl	$2, %ecx
	call	sarcina19_noua
	leaq	"Lipici7.Cub"(%rip), %rdi          /* Cub pe COM2 */
	xorl	%esi, %esi
	leaq	s_cub(%rip), %rdx
	movl	$2, %ecx
	call	sarcina19_noua
	call	"Lipici7.CuRetea"
	testb	%al, %al
	jz	2f
	leaq	"Lipici7.Retea"(%rip), %rdi        /* Cub pe cablu si in browser */
	xorl	%esi, %esi
	leaq	s_retea(%rip), %rdx
	movl	$2, %ecx
	call	sarcina19_noua
2:	leaq	"Sunet1.Ruleaza"(%rip), %rdi       /* toor7-56: sunetul (HD Audio + sintetizator, Oberon) */
	xorl	%esi, %esi
	leaq	s_sunet(%rip), %rdx
	movl	$2, %ecx
	call	sarcina19_noua
	leaq	s_salut(%rip), %rdi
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
	jmp	"Elf3.Porneste"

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
	call	"Apel7.Apel"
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
	call	"Tastatura3.Citeste"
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
2:	call	"Fisiere3.Deschide"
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
	call	"Fisiere3.Citeste"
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
	call	"Fisiere3.Scrie"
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
	call	"Fisiere3.Inchide"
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
	call	"Fisiere3.Sterge"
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
	cmpb	$0, "Lipici7.pornit"(%rip)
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
"Nucleu30.Cere":	jmp	"Retea14.Cere"   /* (colt, adrNume, off, n, tag) */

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
	call	"Elf3.Porneste"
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
	call	"Elf3.Porneste"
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
	.globl	"Nucleu41.init", "Nucleu41.InZana", floor
floor:                                     /* toor7-56: FLOOR din Oberon (Sunet1) */
	movq	%xmm0, %rax
	shrq	$52, %rax
	andl	$0x7FF, %eax
	cmpl	$1075, %eax
	jae	9f
	cvttsd2si %xmm0, %rax
	cvtsi2sd %rax, %xmm1
	ucomisd	%xmm0, %xmm1
	jbe	1f
	movabsq	$0x3FF0000000000000, %rax
	movq	%rax, %xmm2
	subsd	%xmm2, %xmm1
1:	movapd	%xmm1, %xmm0
9:	ret
	.globl	"Nucleu42.init", "Nucleu42.Fus"
"Nucleu42.init":
	ret
"Nucleu42.Fus":                            /* toor7-58: fusul orar (ora=+H:MM), in minute */
	jmp	fus
"Nucleu41.init":
	ret
"Nucleu41.InZana":                         /* toor7-56: (id) -> adresa lui .in a zanei, sau 0 */
	cmpl	$64, %edi
	jae	1f
	call	s49
	movq	O_IN(%rax), %rax
	ret
1:	xorl	%eax, %eax
	ret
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

	.include "puntea15.s"
