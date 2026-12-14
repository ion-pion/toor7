/* puntea15.s (14 dec 2026): PUNTEA 15 = puntea 14 + ZANELE TOOR7 IN SHELL. Un program nativ Toor7 (Oberon cu rtu1,
   apelurile lui Toor7, nu Linux) pornit de shell primeste fd-urile 0, 1, 2 ca un program Linux: scrie(1) / citeste(0)
   merg in teava sau in fisierul pregatit de shell ("NATIV.ELF | wc", "NATIV.ELF > A.TXT"); iesire(cod) ajunge la wait4.
   Puntea nu-l face Linux: celelalte apeluri ale lui merg direct la nucleu, ca inainte. Cand se termina, tevile lui se
   elibereaza (Teava8.UitaGrup) si tabelul lui de nume se sterge. Argumentele de la execve nu mai raman pentru urmatorul.
   PUNTEA 14 (14 dec 2026): puntea 13, dar exit_group ii spune nucleului codul 0: codul adevarat il tine
   puntea (wait4, shell-ul il arata cu $?), iar terminalul nu se mai umple cu "s-a terminat cu codul N" dupa fiecare comanda.
   PUNTEA 13 (14 dec 2026): puntea 12 + terminalul mai bun (Nucleu45, pentru Toor7k): ultimul rand
   neterminat scris pe ecran (prompt-ul) se tine minte si Toor7k il arata langa ce scrii; Ctrl+D = sfarsit (read da 0);
   Ctrl+C = Intrerupe: programele pornite (copiii din tabel) se opresc, wait4 le da starea 2 (SIGINT).
   PUNTEA 12 (14 dec 2026): puntea 11 + CONSOLA: fd 0 al unui program Linux citeste randurile scrise pe
   panoul nucleului (Toor7j le da prin Nucleu45.Da, cu Enter la capat); cat timp asteapta, Toor7j arata "$ " si randul.
   ioctl pe 0, 1, 2 (cand nu sunt tevi sau fisiere): e un terminal (TCGETS, TCSETS, TIOCGWINSZ 100 x 30, TIOCGPGRP) - asa
   un shell stie ca e interactiv si scrie prompt-ul.
   PUNTEA 11 (14 dec 2026): puntea 10 + VFORK, EXECVE, WAIT4: un program Linux (un shell) porneste alte
   programe, le leaga cu tevi si fisiere (fd 0, 1, 2) si le asteapta - fara fork, fara sa copiem memoria (ca Linux-ul
   pentru procesoare fara MMU). Copilul de dupa vfork merge in aceeasi sarcina pana la execve sau _exit, apoi parintele
   continua de unde a ramas. Teava8: o teava poate fi tinuta de mai multe programe. Mediul implicit are PATH=/PIXIPOGO.
   PUNTEA 10 (14 dec 2026): puntea 9 + puntea 9 + FISIERE SI DOSARE ca in Linux si DUP.
   Caile: "/" e radacina stickului, dosarul curent e /PIXIPOGO (getcwd), "." si ".." merg - nucleul le face (Apel6, apelul 14).
   stat/lstat/fstat/newfstatat dau marimea si felul (fisier/dosar); open pe un dosar da un fd 600..615 din care getdents64
   scoate numele (opendir/readdir, ls); lseek si pread pe fisierele deschise pentru citit; access, mkdir, unlink.
   dup, dup2, dup3, fcntl(F_DUPFD): un tabel de nume pe grup (16): numele duce la fd-ul adevarat; fiecare apel cu un fd
   (tabelul p7_fdarg) il traduce la intrare, si poll/select/epoll la fel. close pe un nume scoate doar numele; fd-ul
   adevarat se inchide cand nu mai duce nimic la el. Asa merge dup2(teava, 1): ce scrie programul pe ecran intra in teava.
   F_GETFL/F_SETFL: O_NONBLOCK pe socluri, tevi, eventfd.
   PUNTEA 9 (14 dec 2026): puntea 8 + puntea 8 + TEVI, EVENTFD, EPOLL si SELECT (bucle de evenimente), clone cu toate
   registrele parintelui (cum vor Go si alte limbaje). O singura masura "e gata?" (p7_gata) pentru orice fd: fisier, ecran,
   soclu TCP (celula), soclu de nume (Dns8), teava (Teava7, Oberon), eventfd; poll, ppoll, epoll_wait si select o folosesc.
     fd-uri: 0..34 fisiere Toor7, 200..215 socluri, 300..331 tevi (300 + 2p citire, 301 + 2p scriere), 400..415 eventfd,
     500..507 epoll. epoll e "level-triggered" (EPOLLET nu schimba nimic).
   PUNTEA 8 (14 dec 2026): numele (DNS), poll si FIRELE (clone, futex) pentru programele Linux.
   FIRE: clone(CLONE_VM | CLONE_THREAD ...) face o sarcina noua in aceeasi memorie (aceleasi tabele de pagini), cu stiva si FS-ul
   (TLS) ei; heap-ul, soclurile si ciorna sunt ale grupului (liderul). futex WAIT doarme cat timp valoarea nu s-a schimbat, la
   iesirea unui fir ctid devine 0 (pthread_join), exit_group opreste tot grupul; curatenia nu elibereaza memoria la iesirea
   unui fir (p7_curata, din Nucleu32.Curata). gettid = firul, getpid = liderul.
   Un soclu UDP (SOCK_DGRAM) e un soclu "de nume": ce trimite programul la portul 53 merge la Dns8 (Oberon), care intreaba o
   celula a cubului si scrie raspunsul DNS; recvfrom il da inapoi cu adresa "serverului" la care a trimis. Asa merge
   getaddrinfo/gethostbyname din musl sau glibc fara UDP adevarat. poll stie de fisiere, de soclurile TCP (celula are date?
   e inchisa?) si de cele de nume. bind, getsockname, getpeername: raspunse aici.
   PUNTEA 7 (14 dec 2026): programele de Linux pe Toor7. Pion: "trebuie sa avem compatibilitate cam cu tot ce
   exista. Eu ma gandeam la un program in asembly care sa gestioneze asta. Pana la urma toate programele sunt 1 si 0".
   Un ELF static-pie de Linux (Elf2) e marcat "vorbeste Linux". Cand face syscall, sys21_intrare cheama p7_intra in loc de
   sys21_c: puntea se uita in tabelul de 335 de apeluri Linux si traduce fiecare in apelurile lui Toor7, prin acelasi
   sys21_c (deci aceleasi verificari ale memoriei programului):
     read write open openat close readv writev fstat stat newfstatat -> fisierele de pe stick, ecranul, tastatura (1-4)
     brk mmap(anonim) munmap mprotect       -> memoria programului, aici (brk urca, mmap coboara)
     clock_gettime gettimeofday time nanosleep -> timp(5), doarme(6) si ceasul placii (Apel4.Epoca)
     socket connect read/write/sendto/recvfrom/close pe socluri -> CELULELE CUBULUI (apelul 13, Plasa): un soclu
       Linux devine o celula a stratului z = 5; conectarea se face la "a.b.c.d:port"; numele prin Dns8 (puntea8)
     arch_prctl(SET_FS) getrandom uname getcwd futex set_tid_address ... -> raspunse aici
   Ce nu stie: -ENOSYS, si o linie pe serial ("puntea7: apelul Linux N nu e inca").
   Nu inca: fork/exec, semnale, mmap din fisiere, select/epoll; fisierele si celulele sunt ale firului care le-a deschis.
   Pion & Claude, 14.12.2026 */

	.text
	.globl	p7_intra, "Nucleu43.Linux", "Nucleu43.init", p7_fs_comutare

"Nucleu43.init":
	ret

/* ---- Nucleu43.Linux(id, heap, sus): heap < 0 = sarcina nu vorbeste Linux ---- */
"Nucleu43.Linux":
	cmpl	$64, %edi
	jae	9f
	movslq	%edi, %rdi
	leaq	p7_fel(%rip), %rax
	testl	%esi, %esi
	js	8f
	movb	$1, (%rax,%rdi)
	movb	$1, p7_oricand(%rip)
	leaq	p7_vf_on(%rip), %rax
	movb	$0, (%rax,%rdi)
	leaq	p7_fel(%rip), %rax
	leaq	p7_lider(%rip), %rax
	movb	%dil, (%rax,%rdi)
	leaq	p7_fir(%rip), %rax
	movb	$0, (%rax,%rdi)
	leaq	p7_ctid(%rip), %rax
	movq	$0, (%rax,%rdi,8)
	movabsq	$BAZA, %rcx
	movl	%esi, %eax
	addq	%rcx, %rax
	leaq	p7_brk(%rip), %r8
	movq	%rax, (%r8,%rdi,8)
	leaq	p7_brk0(%rip), %r8
	movq	%rax, (%r8,%rdi,8)
	movl	%edx, %eax
	addq	%rcx, %rax
	leaq	p7_mtop(%rip), %r8
	movq	%rax, (%r8,%rdi,8)
	addq	$0x100000-8192+3072, %rax          /* ciorna: in pagina stivei de pornire (Elf2) */
	leaq	p7_scr(%rip), %r8
	movq	%rax, (%r8,%rdi,8)
	leaq	p7_fs(%rip), %r8
	movq	$0, (%r8,%rdi,8)
	xorl	%ecx, %ecx                         /* soclurile ramase de la o sarcina veche cu acelasi id */
	leaq	p7_sk_zana(%rip), %r8
1:	cmpl	%edi, (%r8,%rcx,4)
	jne	2f
	movl	$-1, (%r8,%rcx,4)
2:	incl	%ecx
	cmpl	$16, %ecx
	jb	1b
	movq	%rdi, %r8                          /* numele dup si dosarele ramase de la o sarcina veche */
	shlq	$6, %r8
	leaq	p7_al_de(%rip), %rdx
	addq	%r8, %rdx
	leaq	p7_al_la(%rip), %r9
	addq	%r8, %r9
	xorl	%ecx, %ecx
3:	movl	$-1, (%rdx,%rcx,4)
	movl	$-1, (%r9,%rcx,4)
	incl	%ecx
	cmpl	$16, %ecx
	jb	3b
	leaq	p7_dr_g(%rip), %rdx
	xorl	%ecx, %ecx
4:	cmpl	%edi, (%rdx,%rcx,4)
	jne	5f
	movl	$-1, (%rdx,%rcx,4)
5:	incl	%ecx
	cmpl	$16, %ecx
	jb	4b
	ret
8:	movb	$0, (%rax,%rdi)
	movq	%rdi, %r8                          /* o zana Toor7: tabelul de nume gol */
	shlq	$6, %r8
	leaq	p7_al_de(%rip), %rdx
	addq	%r8, %rdx
	leaq	p7_al_la(%rip), %r9
	addq	%r8, %r9
	xorl	%ecx, %ecx
83:	movl	$-1, (%rdx,%rcx,4)
	movl	$-1, (%r9,%rcx,4)
	incl	%ecx
	cmpl	$16, %ecx
	jb	83b
9:	ret

/* ---- la fiecare schimbare de sarcina (tim19): FS-ul programului Linux care continua ---- */
p7_fs_comutare:
	cmpb	$0, p7_oricand(%rip)
	je	9f
	call	"Plan3.Curenta"
	cmpl	$64, %eax
	jae	9f
	movslq	%eax, %rax
	leaq	p7_fel(%rip), %rcx
	cmpb	$0, (%rcx,%rax)
	je	9f
	leaq	p7_fs(%rip), %rcx
	movq	(%rcx,%rax,8), %rax
	movq	%rax, %rdx
	shrq	$32, %rdx
	movl	$0xC0000100, %ecx
	wrmsr
9:	ret

/* ---- intrarea: (a1 rdi, a2 rsi, a3 rdx, a4 rcx, a5 r8, nr r9) ---- */
p7_intra:
	pushq	%rbx
	pushq	%rbp
	pushq	%r12
	pushq	%r13
	pushq	%r14
	pushq	%r15
	subq	$72, %rsp
	movq	%rdi, 0(%rsp)
	movq	%rsi, 8(%rsp)
	movq	%rdx, 16(%rsp)
	movq	%rcx, 24(%rsp)
	movq	%r8, 32(%rsp)
	movq	%r9, 40(%rsp)
	movq	648(%rsp), %rax                    /* al 6-lea argument (r9 al programului, pastrat de sys21_intrare) */
	movq	%rax, 48(%rsp)
	cmpb	$0, p7_oricand(%rip)
	je	p7_toor7
	call	"Plan3.Curenta"
	cmpl	$64, %eax
	jae	p7_toor7
	movslq	%eax, %r15                         /* sarcina (firul) */
	leaq	p7_fel(%rip), %rcx
	cmpb	$0, (%rcx,%r15)
	je	p7_nativ
	movq	%r15, 56(%rsp)                     /* firul; r15 = liderul grupului (heap, socluri) */
	leaq	p7_lider(%rip), %rcx
	movzbl	(%rcx,%r15), %r15d
	movq	0(%rsp), %r12                      /* a1 */
	movq	8(%rsp), %r13                      /* a2 */
	movq	16(%rsp), %r14                     /* a3 */
	movq	24(%rsp), %rbx                     /* a4 */
	movq	32(%rsp), %rbp                     /* a5 */
	movq	40(%rsp), %rax                     /* numarul Linux */
	cmpq	$440, %rax
	jae	h_nosys
	leaq	p7_fdarg(%rip), %rcx               /* apelurile cu un fd in a1: numele facute de dup -> fd-ul adevarat */
	cmpb	$0, (%rcx,%rax)
	je	1f
	movl	%r12d, %edi
	call	p7_fdt
	movslq	%eax, %r12
	movq	40(%rsp), %rax
1:	leaq	p7_tab(%rip), %rcx
	jmp	*(%rcx,%rax,8)
p7_nativ:                                  /* o zana Toor7 (r15 = ea): fd 0, 1, 2 dupa tabelul de nume, codul de iesire */
	movq	40(%rsp), %rax
	testq	%rax, %rax
	jnz	1f
	movl	0(%rsp), %ecx                      /* iesire(cod): il tinem minte pentru wait4 */
	andl	$0xff, %ecx
	leaq	p7_cod(%rip), %rdx
	movl	%ecx, (%rdx,%r15,4)
	leaq	p7_codok(%rip), %rdx
	movb	$1, (%rdx,%r15)
	jmp	p7_toor7
1:	cmpq	$2, %rax                           /* scrie(h, ...) / citeste(h, ...) cu h = 0, 1, 2 */
	ja	p7_toor7
	movl	0(%rsp), %edi
	cmpl	$3, %edi
	jae	p7_toor7
	call	p7_al_gas
	testq	%rax, %rax
	js	p7_toor7                           /* fara nume: ecranul / tastatura, ca inainte */
	call	p7_al_loc
	movslq	(%r9), %r12
	testq	%r12, %r12
	js	8f
	leaq	-300(%r12), %rax
	cmpq	$32, %rax
	jb	2f
	movq	%r12, 0(%rsp)                      /* fisier (sau alt fd 0..2): nucleul, cu manerul adevarat */
	jmp	p7_toor7
2:	movq	%r12, %rdi                         /* teava */
	movq	8(%rsp), %rsi
	movq	16(%rsp), %rdx
	cmpq	$1, 40(%rsp)
	je	3f
	call	p7_rd
	jmp	p7_ret
3:	call	p7_wr
	jmp	p7_ret
8:	movq	$-1, %rax
	jmp	p7_ret
p7_toor7:                                  /* o zana Toor7: ca inainte */
	movq	0(%rsp), %rdi
	movq	8(%rsp), %rsi
	movq	16(%rsp), %rdx
	movq	24(%rsp), %rcx
	movq	32(%rsp), %r8
	movq	40(%rsp), %r9
	call	sys21_c
p7_ret:
	addq	$72, %rsp
	popq	%r15
	popq	%r14
	popq	%r13
	popq	%r12
	popq	%rbp
	popq	%rbx
	ret

	.macro	T nr                           /* un apel Toor7: argumentele in rdi rsi rdx rcx r8 */
	movl	$\nr, %r9d
	call	sys21_c
	.endm

	.macro	RET v
	movq	$\v, %rax
	jmp	p7_ret
	.endm

/* ---- ajutoare chemate (call): pastreaza rbx rbp r12-r15 ---- */
p7_dormi:                                  /* (ms in edi) */
	T 6
	ret

p7_bun:                                    /* rdi = adresa, rsi = lungime: CF = 0 daca e in programul de 2 GB */
	movabsq	$BAZA, %rax
	cmpq	%rax, %rdi
	jb	8f
	movabsq	$BAZA+0x80000000, %rax
	movq	%rdi, %rcx
	addq	%rsi, %rcx
	jc	8f
	cmpq	%rax, %rcx
	ja	8f
	clc
	ret
8:	stc
	ret

p7_slot:                                   /* edi = fd -> rax = locul soclului (0..15) sau -1 */
	movl	%edi, %eax
	subl	$200, %eax
	cmpl	$16, %eax
	jae	8f
	leaq	p7_sk_zana(%rip), %rcx
	cmpl	%r15d, (%rcx,%rax,4)
	jne	8f
	ret
8:	movq	$-1, %rax
	ret

p7_rd:                                     /* (fd rdi, buf rsi, n rdx) -> rax: citire, care asteapta */
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	pushq	%r14
	pushq	%rbp
	movq	%rdi, %r12
	movq	%rsi, %r13
	movq	%rdx, %r14
	call	p7_alt_rd
	cmpq	$-1000, %rax
	jne	9f
	movq	%r12, %rdi
	call	p7_slot
	testq	%rax, %rax
	jns	5f
	testq	%r12, %r12                         /* puntea12: tastatura = randul scris in consola nucleului */
	jz	20f
1:	movq	%r12, %rdi                         /* fisier sau tastatura */
	movq	%r13, %rsi
	movq	%r14, %rdx
	T 2
	testq	%rax, %rax
	js	7f
	jnz	9f
	testq	%r12, %r12                         /* tastatura goala: asteptam ca Linux */
	jnz	9f
	testq	%r14, %r14
	jz	9f
	movl	$10, %edi
	call	p7_dormi
	jmp	1b
20:	xorl	%eax, %eax
	testq	%r14, %r14
	jz	9f
	movq	%r13, %rdi
	movq	%r14, %rsi
	call	p7_bun
	jc	7f
21:	cmpb	$0, p7_kb_eof(%rip)                /* Ctrl+D */
	je	24f
	movb	$0, p7_kb_eof(%rip)
	movb	$0, p7_kb_astept(%rip)
	xorl	%eax, %eax
	jmp	9f
24:	movl	p7_kb_r(%rip), %eax
	movl	p7_kb_n(%rip), %ecx
	cmpl	%ecx, %eax
	jb	22f
	movb	$1, p7_kb_astept(%rip)             /* Toor7j arata "$ " si ne da randul la Enter */
	movl	$10, %edi
	call	p7_dormi
	jmp	21b
22:	movb	$0, p7_kb_astept(%rip)
	movq	%rcx, %rdx
	subq	%rax, %rdx
	cmpq	%r14, %rdx
	jbe	23f
	movq	%r14, %rdx
23:	leaq	p7_kb_buf(%rip), %rsi
	addq	%rax, %rsi
	movq	%r13, %rdi
	movq	%rdx, %rcx
	rep movsb
	addl	%edx, p7_kb_r(%rip)
	movq	%rdx, %rax
	jmp	9f
5:	leaq	p7_sk_fel(%rip), %rcx
	cmpl	$2, (%rcx,%rax,4)
	jne	51f
	movq	%rax, %rbx                         /* soclu de nume: raspunsul lui Dns8 */
	movl	$2000, %ebp
52:	movq	%r13, %rdi
	movq	%r14, %rsi
	call	p7_bun
	jc	7f
	movl	%ebx, %edi
	movq	%r13, %rsi
	movabsq	$BAZA, %rax
	subq	%rax, %rsi
	movl	%r14d, %edx
	movl	%r15d, %ecx
	call	"Dns8.Primeste"
	movslq	%eax, %rax
	cmpq	$-11, %rax
	jne	9f
	leaq	p7_sk_nb(%rip), %rcx
	cmpl	$0, (%rcx,%rbx,4)
	jne	9f
	decl	%ebp
	jz	9f
	movl	$5, %edi
	call	p7_dormi
	jmp	52b
51:	leaq	p7_sk_cel(%rip), %rcx              /* soclu TCP: celula cubului */
	movl	(%rcx,%rax,4), %ebx
	testl	%ebx, %ebx
	js	7f
	cmpq	$16384, %r14
	jbe	6f
	movl	$16384, %r14d
6:	movl	$3, %edi
	movl	%ebx, %esi
	movq	%r13, %rdx
	movq	%r14, %rcx
	T 13
	testq	%rax, %rax
	js	7f
	jnz	9f
	movl	$1, %edi
	movl	%ebx, %esi
	T 13
	cmpq	$3, %rax
	je	8f
	cmpq	$2, %rax
	ja	4f
	testq	%rax, %rax
	jz	4f
	movl	$5, %edi
	call	p7_dormi
	jmp	6b
4:	movq	$-104, %rax                        /* ECONNRESET */
	jmp	9f
7:	movq	$-9, %rax                          /* EBADF */
	jmp	9f
8:	xorl	%eax, %eax                         /* sfarsit */
9:	popq	%rbp
	popq	%r14
	popq	%r13
	popq	%r12
	popq	%rbx
	ret

p7_wr:                                     /* (fd rdi, buf rsi, n rdx) -> rax */
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	pushq	%r14
	pushq	%rbp
	movq	%rdi, %r12
	movq	%rsi, %r13
	movq	%rdx, %r14
	call	p7_alt_wr
	cmpq	$-1000, %rax
	jne	9f
	movq	%r12, %rdi
	call	p7_slot
	testq	%rax, %rax
	jns	5f
	movq	%r12, %rdi
	movq	%r13, %rsi
	movq	%r14, %rdx
	T 1
	testq	%rax, %rax
	jns	30f
	movq	$-9, %rax
	jmp	9f
30:	cmpq	$1, %r12                           /* pe ecran: tinem minte randul neterminat (prompt-ul) */
	je	31f
	cmpq	$2, %r12
	jne	9f
31:	xorl	%ecx, %ecx
	movl	p7_pr_n(%rip), %edx
	leaq	p7_pr(%rip), %r8
32:	cmpq	%rax, %rcx
	jae	34f
	movzbl	(%r13,%rcx), %r9d
	cmpl	$10, %r9d
	jne	33f
	xorl	%edx, %edx
	jmp	35f
33:	cmpl	$32, %r9d
	jb	35f
	cmpl	$120, %edx
	jae	35f
	movb	%r9b, (%r8,%rdx)
	incl	%edx
35:	incq	%rcx
	jmp	32b
34:	movl	%edx, p7_pr_n(%rip)
	jmp	9f
5:	leaq	p7_sk_fel(%rip), %rcx
	cmpl	$2, (%rcx,%rax,4)
	jne	51f
	movq	%rax, %rbx                         /* soclu de nume: intrebarea merge la Dns8 */
	movq	%r13, %rdi
	movq	%r14, %rsi
	call	p7_bun
	jc	7f
	movl	%ebx, %edi
	movq	%r13, %rsi
	movabsq	$BAZA, %rax
	subq	%rax, %rsi
	movl	%r14d, %edx
	movl	%r15d, %ecx
	call	"Dns8.Trimite"
	movslq	%eax, %rax
	jmp	9f
51:	leaq	p7_sk_cel(%rip), %rcx
	movl	(%rcx,%rax,4), %ebx
	testl	%ebx, %ebx
	js	7f
	xorl	%ebp, %ebp                         /* trimis */
6:	cmpq	%r14, %rbp
	jae	8f
	movq	%r14, %rcx
	subq	%rbp, %rcx
	cmpq	$16384, %rcx
	jbe	1f
	movl	$16384, %ecx
1:	movl	$2, %edi
	movl	%ebx, %esi
	leaq	(%r13,%rbp), %rdx
	T 13
	testq	%rax, %rax
	js	4f
	addq	%rax, %rbp
	testq	%rax, %rax
	jnz	6b
	movl	$5, %edi
	call	p7_dormi
	jmp	6b
4:	testq	%rbp, %rbp
	jnz	8f
	movq	$-32, %rax                         /* EPIPE */
	jmp	9f
7:	movq	$-9, %rax
	jmp	9f
8:	movq	%rbp, %rax
9:	popq	%rbp
	popq	%r14
	popq	%r13
	popq	%r12
	popq	%rbx
	ret

p7_ms_real:                                /* rax = milisecunde de la 1970 (ceasul placii + timp()) */
	cmpq	$0, p7_ep(%rip)
	jne	1f
	call	"Apel7.Epoca"
	movslq	%eax, %rax
	imulq	$1000, %rax, %rax
	movq	%rax, p7_ep(%rip)
	T 5
	movslq	%eax, %rax
	subq	%rax, p7_ep(%rip)
1:	T 5
	movslq	%eax, %rax
	addq	p7_ep(%rip), %rax
	ret

p7_ts:                                     /* rdi = timespec (sau timeval daca esi = 1), rax = ms */
	movq	%rdx, %r8
	xorl	%edx, %edx
	movl	$1000, %ecx
	divq	%rcx
	movq	%rax, (%rdi)
	imulq	$1000, %rdx, %rdx
	testl	%esi, %esi
	jnz	1f
	imulq	$1000, %rdx, %rdx
1:	movq	%rdx, 8(%rdi)
	ret

p7_umple:                                  /* (rdi = adresa, rsi = n): octeti intamplatori (RDRAND, altfel TSC) */
	pushq	%rbx
	movq	%rdi, %r8
	movq	%rsi, %r9
	movl	$1, %eax
	cpuid
	xorl	%r10d, %r10d
	btl	$30, %ecx
	jnc	1f
	movl	$1, %r10d
1:	rdtsc
	shlq	$32, %rdx
	orq	%rdx, %rax
	movq	%rax, %r11
2:	testq	%r9, %r9
	jz	9f
	testl	%r10d, %r10d
	jz	3f
	rdrand	%rax
	jc	4f
3:	rdtsc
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
	decq	%r9
	jmp	2b
9:	popq	%rbx
	ret

p7_stat_umple:                             /* rdi = struct stat, esi = st_mode */
	pushq	%rdi
	movl	%esi, %edx
	movl	$144, %ecx
	xorl	%eax, %eax
	rep stosb
	popq	%rdi
	movl	%edx, 24(%rdi)
	movq	$1, 16(%rdi)                       /* st_nlink */
	movq	$4096, 56(%rdi)                    /* st_blksize */
	ret

/* ---- apelurile Linux (jmp, cu a1..a5 in r12 r13 r14 rbx rbp, sarcina in r15) ---- */
h_nosys:
	cmpl	$40, p7_spuse(%rip)
	jae	1f
	incl	p7_spuse(%rip)
	leaq	s_p7_nu(%rip), %rdi
	movq	40(%rsp), %rsi
	xorl	%eax, %eax
	call	printf
1:	RET -38
h_zero:	RET 0
h_zeroid:	RET 0
h_espipe:	RET -29
h_enomem:	RET -12
h_ioctl:                                   /* (fd, cerere, arg): 0, 1, 2 adevarate = terminal */
	cmpq	$3, %r12
	jae	95f
	cmpq	$0x5401, %r13                      /* TCGETS */
	je	1f
	cmpq	$0x5402, %r13                      /* TCSETS, TCSETSW, TCSETSF */
	jb	95f
	cmpq	$0x5404, %r13
	jbe	90f
	cmpq	$0x5413, %r13                      /* TIOCGWINSZ */
	je	2f
	cmpq	$0x540F, %r13                      /* TIOCGPGRP */
	je	3f
	cmpq	$0x5410, %r13                      /* TIOCSPGRP */
	je	90f
95:	RET -25
1:	movq	%r14, %rdi
	movl	$60, %esi
	call	p7_bun
	jc	98f
	movq	%r14, %rdi
	movl	$60, %ecx
	xorl	%eax, %eax
	rep stosb
	movl	$0x100, 0(%r14)                    /* ICRNL */
	movl	$5, 4(%r14)                        /* OPOST ONLCR */
	movl	$0xBF, 8(%r14)                     /* CS8 CREAD ... */
	movl	$0x8A3B, 12(%r14)                  /* ISIG ICANON ECHO ECHOE ECHOK ECHOCTL ECHOKE IEXTEN */
	jmp	90f
2:	movq	%r14, %rdi
	movl	$8, %esi
	call	p7_bun
	jc	98f
	movw	$30, 0(%r14)                       /* randuri */
	movw	$100, 2(%r14)                      /* coloane */
	movl	$0, 4(%r14)
	jmp	90f
3:	movq	%r14, %rdi
	movl	$4, %esi
	call	p7_bun
	jc	98f
	leal	1(%r15), %eax
	movl	%eax, (%r14)
90:	RET 0
98:	RET -14

/* ---- Nucleu45: consola (pentru Toor7j) ---- */
	.globl	"Nucleu45.init", "Nucleu45.Linux", "Nucleu45.Asteapta", "Nucleu45.Da", "Nucleu45.Prompt", "Nucleu45.Intrerupe"
"Nucleu45.Prompt":                         /* (adr, cap) -> cate litere: randul neterminat de pe ecran */
	movl	%edi, %edi
	movl	p7_pr_n(%rip), %eax
	cmpl	%esi, %eax
	jbe	1f
	movl	%esi, %eax
1:	movl	%eax, %ecx
	leaq	p7_pr(%rip), %rsi
	rep movsb
	ret
"Nucleu45.Intrerupe":                      /* Ctrl+C: opreste copiii care merg; cati */
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	xorl	%r12d, %r12d                       /* cati */
	xorl	%ebx, %ebx
1:	leaq	p7_cop_t(%rip), %rax
	movl	(%rax,%rbx,4), %r13d
	cmpl	$64, %r13d
	jae	2f                                 /* liber (-1) sau iesit inainte de execve (100+) */
	leaq	p7_cop_g(%rip), %rax
	cmpl	$0, (%rax,%rbx,4)
	jne	2f
	leaq	p7_sig(%rip), %rax
	movb	$2, (%rax,%r13)
	movl	%r13d, %edi
	call	"Plan3.Opreste"
	incl	%r12d
2:	incl	%ebx
	cmpl	$32, %ebx
	jb	1b
	movl	%r12d, %eax
	popq	%r13
	popq	%r12
	popq	%rbx
	ret
"Nucleu45.init":
	ret
"Nucleu45.Linux":                          /* (id) -> e program Linux? */
	xorl	%eax, %eax
	cmpl	$64, %edi
	jae	9f
	movslq	%edi, %rdi
	leaq	p7_fel(%rip), %rcx
	movzbl	(%rcx,%rdi), %eax
9:	ret
"Nucleu45.Asteapta":                       /* un program Linux asteapta un rand (si nu are deja unul)? */
	xorl	%eax, %eax
	cmpb	$0, p7_kb_astept(%rip)
	je	9f
	movl	p7_kb_r(%rip), %ecx
	cmpl	p7_kb_n(%rip), %ecx
	jb	9f
	movl	$1, %eax
9:	ret
"Nucleu45.Da":                             /* (adr, n): randul + Enter; n < 0: sfarsit (Ctrl+D) */
	movl	%edi, %edi
	testl	%esi, %esi
	jns	1f
	movb	$1, p7_kb_eof(%rip)
	ret
1:	cmpl	$500, %esi
	jbe	2f
	movl	$500, %esi
2:	movq	%rdi, %r8
	leaq	p7_kb_buf(%rip), %rdi
	movl	%esi, %ecx
	movq	%rsi, %rdx
	movq	%r8, %rsi
	rep movsb
	movb	$10, (%rdi)
	incl	%edx
	movl	$0, p7_kb_r(%rip)
	movl	%edx, p7_kb_n(%rip)
	ret
h_umask:	RET 18
h_getpid:
	leaq	1(%r15), %rax
	jmp	p7_ret

h_read:
	movq	%r12, %rdi
	movq	%r13, %rsi
	movq	%r14, %rdx
	call	p7_rd
	jmp	p7_ret
h_sendto:                                  /* (fd, buf, n, steaguri, adresa, lung) */
	testq	%rbp, %rbp
	jz	h_write
	movq	%r12, %rdi
	call	p7_slot
	testq	%rax, %rax
	js	h_write
	leaq	p7_sk_fel(%rip), %rcx
	cmpl	$2, (%rcx,%rax,4)
	jne	h_write
	movq	%rax, %rdi                         /* tine minte la cine a trimis (pentru recvfrom) */
	call	p7_tine_adresa
h_write:
	movq	%r12, %rdi
	movq	%r13, %rsi
	movq	%r14, %rdx
	call	p7_wr
	jmp	p7_ret
h_recvfrom:                                /* (fd, buf, n, steaguri, adresa, lung) */
	movq	%r12, %rdi
	movq	%r13, %rsi
	movq	%r14, %rdx
	call	p7_rd
	testq	%rax, %rax
	jle	p7_ret
	pushq	%rax
	pushq	%rax
	movq	%r12, %rdi
	call	p7_slot
	testq	%rax, %rax
	js	1f
	testq	%rbp, %rbp                         /* adresa de la care "a venit": cea la care a trimis */
	jz	2f
	movq	%rax, %rsi
	shlq	$4, %rsi
	leaq	p7_sa(%rip), %rcx
	addq	%rcx, %rsi
	movq	%rbp, %rdi
	movl	$16, %ecx
	rep movsb
2:	movq	64(%rsp), %rax                     /* lung (al 6-lea): 48 + 16 de la cele doua push */
	testq	%rax, %rax
	jz	1f
	movl	$16, (%rax)
1:	popq	%rax
	popq	%rax
	jmp	p7_ret

p7_tine_adresa:                            /* rdi = locul soclului; rbp = sockaddr_in (16 octeti) */
	shlq	$4, %rdi
	leaq	p7_sa(%rip), %rcx
	addq	%rcx, %rdi
	movq	%rbp, %rsi
	movl	$16, %ecx
	rep movsb
	ret

h_recvmsg:                                 /* (fd, msghdr, steaguri): in primul iov; numele ca la recvfrom */
	movq	%r13, %rdi
	movl	$56, %esi
	call	p7_bun
	jc	8f
	cmpq	$0, 24(%r13)                       /* msg_iovlen */
	je	8f
	movq	16(%r13), %rax                     /* msg_iov */
	movq	%r12, %rdi
	movq	(%rax), %rsi
	movq	8(%rax), %rdx
	call	p7_rd
	testq	%rax, %rax
	jle	p7_ret
	movq	$0, 40(%r13)                       /* msg_controllen */
	movl	$0, 48(%r13)                       /* msg_flags */
	cmpq	$0, (%r13)                         /* msg_name */
	je	p7_ret
	pushq	%rax
	pushq	%rax
	movq	%r12, %rdi
	call	p7_slot
	testq	%rax, %rax
	js	1f
	movq	%rax, %rsi
	shlq	$4, %rsi
	leaq	p7_sa(%rip), %rcx
	addq	%rcx, %rsi
	movq	(%r13), %rdi
	movl	$16, %ecx
	rep movsb
	movl	$16, 8(%r13)                       /* msg_namelen */
1:	popq	%rax
	popq	%rax
	jmp	p7_ret
8:	RET -14

h_sendmsg:                                 /* (fd, msghdr, steaguri): adresa (pentru socluri de nume), apoi iov-urile */
	movq	%r13, %rdi
	movl	$56, %esi
	call	p7_bun
	jc	8f
	cmpq	$0, (%r13)
	je	1f
	movq	%r12, %rdi
	call	p7_slot
	testq	%rax, %rax
	js	1f
	leaq	p7_sk_fel(%rip), %rcx
	cmpl	$2, (%rcx,%rax,4)
	jne	1f
	movq	%rax, %rdi
	movq	(%r13), %rbp
	call	p7_tine_adresa
1:	movq	24(%r13), %r14                     /* ca writev */
	movq	16(%r13), %r13
	jmp	h_writev
8:	RET -14

h_bind:	RET 0
h_sockname:                                /* (fd, adresa, lung): 0.0.0.0:0 */
	testq	%r13, %r13
	jz	1f
	movq	$2, (%r13)
	movq	$0, 8(%r13)
	testq	%r14, %r14
	jz	1f
	movl	$16, (%r14)
1:	RET 0

h_ppoll:                                   /* (fds, n, timespec, masca): ca poll, timpul in timespec */
	movq	$-1, %rax
	testq	%r14, %r14
	jz	1f
	movq	(%r14), %rax
	imulq	$1000, %rax, %rax
	movq	%rax, %rcx
	movq	8(%r14), %rax
	xorl	%edx, %edx
	movl	$1000000, %r8d
	divq	%r8
	addq	%rcx, %rax
1:	movq	%rax, %r14
h_poll:                                    /* (fds, n, ms) */
	movq	%r12, %rdi
	movq	%r13, %rsi
	shlq	$3, %rsi
	call	p7_bun
	jc	98f
	T 5
	movl	%eax, %ebp                         /* inceputul */
90:	xorl	%ebx, %ebx                         /* cate sunt gata */
	movq	$0, 24(%rsp)                       /* i */
91:	movq	24(%rsp), %rax
	cmpq	%r13, %rax
	jae	96f
	leaq	(%r12,%rax,8), %rax
	movq	%rax, 32(%rsp)
	movslq	(%rax), %rdi
	movzwl	4(%rax), %esi
	call	p7_gata
	movq	32(%rsp), %rcx
	movw	%ax, 6(%rcx)
	testl	%eax, %eax
	jz	95f
	incl	%ebx
95:	incq	24(%rsp)
	jmp	91b
96:	testl	%ebx, %ebx
	jnz	97f
	testl	%r14d, %r14d
	jz	97f
	js	961f
	T 5
	subl	%ebp, %eax
	cmpl	%r14d, %eax
	jge	97f
961:	movl	$1, %edi
	call	p7_dormi
	jmp	90b
97:	movl	%ebx, %eax
	jmp	p7_ret
98:	RET -14

p7_gata:                                   /* (fd rdi, evenimente esi) -> eax: ce e gata (POLLIN 1, OUT 4, ERR 8, HUP 16) */
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	movl	%esi, %r13d
	call	p7_fdt                             /* fd-ul adevarat (dup) */
	movslq	%eax, %r12
	orl	$0x18, %r13d                       /* ERR si HUP se spun mereu */
	xorl	%ebx, %ebx
	testq	%r12, %r12
	js	9f
	cmpq	$300, %r12
	jb	50f
	cmpq	$332, %r12
	jb	30f
	cmpq	$400, %r12
	jb	60f
	cmpq	$416, %r12
	jb	40f
	cmpq	$500, %r12
	jb	60f
	cmpq	$508, %r12
	jb	9f                                 /* un epoll in alt epoll: niciodata gata */
	jmp	60f
30:	movq	%r12, %rdi                         /* teava */
	subq	$300, %rdi
	shrq	$1, %rdi
	movl	%r15d, %esi
	call	"Teava8.Stare"
	testl	$1, %r12d
	jnz	32f
	testl	$1, %eax                           /* capatul de citire */
	jz	31f
	orl	$1, %ebx
31:	testl	$4, %eax
	jz	9f
	orl	$0x10, %ebx
	jmp	9f
32:	testl	$2, %eax                           /* capatul de scriere */
	jz	33f
	orl	$4, %ebx
33:	testl	$4, %eax
	jz	9f
	orl	$8, %ebx
	jmp	9f
40:	movq	%r12, %rax                         /* eventfd */
	subq	$400, %rax
	leaq	p7_ev_g(%rip), %rcx
	cmpl	%r15d, (%rcx,%rax,4)
	jne	9f
	movl	$4, %ebx
	leaq	p7_ev_c(%rip), %rcx
	cmpq	$0, (%rcx,%rax,8)
	je	9f
	orl	$1, %ebx
	jmp	9f
50:	movq	%r12, %rdi                         /* soclu? */
	call	p7_slot
	testq	%rax, %rax
	js	60f
	leaq	p7_sk_fel(%rip), %rcx
	cmpl	$2, (%rcx,%rax,4)
	jne	52f
	movl	%eax, %edi                         /* de nume: Dns8 are un raspuns? */
	movl	%r15d, %esi
	call	"Dns8.Gata"
	movl	$4, %ebx
	testl	%eax, %eax
	jz	9f
	orl	$1, %ebx
	jmp	9f
52:	leaq	p7_sk_cel(%rip), %rcx              /* TCP: celula are date? e inchisa? */
	movl	(%rcx,%rax,4), %esi
	testl	%esi, %esi
	js	9f
	movl	$7, %edi
	T 13
	movl	$4, %ebx
	testq	%rax, %rax
	jz	9f
	orl	$1, %ebx
	testq	%rax, %rax
	jns	9f
	orl	$0x10, %ebx
	jmp	9f
60:	movl	$5, %ebx                           /* fisier, ecran, tastatura: gata */
9:	andl	%r13d, %ebx
	movl	%ebx, %eax
	popq	%r13
	popq	%r12
	popq	%rbx
	ret


h_readv:                                   /* (fd, iov, cnt) */
	xorl	%ebp, %ebp                         /* total */
1:	testq	%r14, %r14
	jz	8f
	movq	8(%r13), %rdx
	testq	%rdx, %rdx
	jz	2f
	movq	%r12, %rdi
	movq	(%r13), %rsi
	pushq	%rdx
	pushq	%rdx
	call	p7_rd
	popq	%rdx
	popq	%rdx
	testq	%rax, %rax
	js	7f
	addq	%rax, %rbp
	cmpq	%rdx, %rax
	jb	8f
2:	addq	$16, %r13
	decq	%r14
	jmp	1b
7:	testq	%rbp, %rbp
	jz	9f
8:	movq	%rbp, %rax
9:	jmp	p7_ret

h_writev:
	xorl	%ebp, %ebp
1:	testq	%r14, %r14
	jz	8f
	movq	8(%r13), %rdx
	testq	%rdx, %rdx
	jz	2f
	movq	%r12, %rdi
	movq	(%r13), %rsi
	pushq	%rdx
	pushq	%rdx
	call	p7_wr
	popq	%rdx
	popq	%rdx
	testq	%rax, %rax
	js	7f
	addq	%rax, %rbp
	cmpq	%rdx, %rax
	jb	8f
2:	addq	$16, %r13
	decq	%r14
	jmp	1b
7:	testq	%rbp, %rbp
	jz	9f
8:	movq	%rbp, %rax
9:	jmp	p7_ret

h_mmap:                                    /* (adr, lung, prot, steaguri, fd) */
	testl	$0x20, %ebx                        /* doar MAP_ANONYMOUS */
	jz	7f
	movq	%r13, %rcx
	addq	$4095, %rcx
	andq	$-4096, %rcx
	leaq	p7_mtop(%rip), %rdx
	movq	(%rdx,%r15,8), %rax
	subq	%rcx, %rax
	leaq	p7_brk(%rip), %rsi
	cmpq	(%rsi,%r15,8), %rax
	jb	8f
	movq	%rax, (%rdx,%r15,8)
	movq	%rax, %rdi                         /* curat (poate a mai fost folosita de brk) */
	pushq	%rax
	xorl	%eax, %eax
	rep stosb
	popq	%rax
	jmp	p7_ret
7:	RET -19
8:	RET -12

h_brk:
	leaq	p7_brk(%rip), %rdx
	movq	(%rdx,%r15,8), %rax
	leaq	p7_brk0(%rip), %rcx
	cmpq	(%rcx,%r15,8), %r12
	jb	p7_ret
	leaq	p7_mtop(%rip), %rcx
	cmpq	(%rcx,%r15,8), %r12
	ja	p7_ret
	cmpq	%rax, %r12
	jbe	1f
	movq	%rax, %rdi                         /* bucata noua: curata */
	movq	%r12, %rcx
	subq	%rax, %rcx
	xorl	%eax, %eax
	rep stosb
1:	movq	%r12, (%rdx,%r15,8)
	movq	%r12, %rax
	jmp	p7_ret

h_yield:
	xorl	%edi, %edi
	call	p7_dormi
	RET 0

h_nanosleep:                               /* (cerut, ramas) */
	movq	%r12, %rdi
h_dormi_ts:
	movq	(%rdi), %rax
	imulq	$1000, %rax, %rax
	movq	%rax, %rcx
	movq	8(%rdi), %rax
	xorl	%edx, %edx
	movl	$1000000, %r8d
	divq	%r8
	addq	%rax, %rcx
	jnz	1f
	cmpq	$0, 8(%rdi)
	je	1f
	movl	$1, %ecx
1:	movl	%ecx, %edi
	call	p7_dormi
	RET 0
h_clock_nanosleep:                         /* (ceas, steaguri, cerut, ramas) */
	movq	%r14, %rdi
	jmp	h_dormi_ts

h_clock_gettime:                           /* (ceas, ts) */
	movq	%r13, %rdi
	movl	$16, %esi
	call	p7_bun
	jc	8f
	cmpq	$0, %r12                           /* CLOCK_REALTIME */
	je	1f
	cmpq	$5, %r12                           /* CLOCK_REALTIME_COARSE */
	je	1f
	T 5
	movl	%eax, %eax
	jmp	2f
1:	call	p7_ms_real
2:	movq	%r13, %rdi
	xorl	%esi, %esi
	call	p7_ts
	RET 0
8:	RET -14

h_gettimeofday:                            /* (tv, tz) */
	testq	%r12, %r12
	jz	1f
	call	p7_ms_real
	movq	%r12, %rdi
	movl	$1, %esi
	call	p7_ts
1:	RET 0

h_time:
	call	p7_ms_real
	xorl	%edx, %edx
	movl	$1000, %ecx
	divq	%rcx
	testq	%r12, %r12
	jz	p7_ret
	movq	%rax, (%r12)
	jmp	p7_ret

h_arch_prctl:                              /* (cod, adr) */
	cmpq	$0x1002, %r12                      /* ARCH_SET_FS: al firului */
	jne	1f
	leaq	p7_fs(%rip), %rcx
	movq	56(%rsp), %rax
	movq	%r13, (%rcx,%rax,8)
	movq	%r13, %rax
	movq	%r13, %rdx
	shrq	$32, %rdx
	movl	$0xC0000100, %ecx
	wrmsr
	RET 0
1:	cmpq	$0x1003, %r12                      /* ARCH_GET_FS */
	jne	2f
	leaq	p7_fs(%rip), %rcx
	movq	56(%rsp), %rax
	movq	(%rcx,%rax,8), %rax
	movq	%rax, (%r13)
	RET 0
2:	RET -22

h_futex:                                   /* (adr, op, val, ...): WAIT doarme 1 ms cat timp *adr = val (trezire "falsa" e voie) */
	movl	%r13d, %eax
	andl	$127, %eax
	cmpl	$0, %eax                           /* FUTEX_WAIT */
	je	1f
	cmpl	$9, %eax                           /* FUTEX_WAIT_BITSET */
	jne	3f
1:	movq	%r12, %rdi
	movl	$4, %esi
	call	p7_bun
	jc	4f
	cmpl	%r14d, (%r12)
	je	2f
	RET -11
2:	movl	$1, %edi
	call	p7_dormi
	RET 0
3:	cmpl	$1, %eax                           /* WAKE: cei care asteapta se uita singuri */
	je	5f
	cmpl	$10, %eax
	jne	6f
5:	movq	%r14, %rax
	jmp	p7_ret
6:	RET 0
4:	RET -14

h_getrandom:                               /* (buf, n, steaguri) */
	movq	%r12, %rdi
	movq	%r13, %rsi
	call	p7_bun
	jc	8f
	movq	%r12, %rdi
	movq	%r13, %rsi
	call	p7_umple
	movq	%r13, %rax
	jmp	p7_ret
8:	RET -14

h_uname:
	movq	%r12, %rdi
	movl	$390, %esi
	call	p7_bun
	jc	8f
	movq	%r12, %rdi
	leaq	p7_uts(%rip), %rsi
	movl	$390, %ecx
	rep movsb
	RET 0
8:	RET -14

h_getcwd:                                  /* (buf, n): dosarul curent e /PIXIPOGO */
	cmpq	$10, %r13
	jb	8f
	movabsq	$0x474f50495849502f, %rax          /* "/PIXIPOG" */
	movq	%rax, (%r12)
	movw	$0x004f, 8(%r12)                   /* "O\0" */
	RET 10
8:	RET -34

h_exit:                                    /* un fir: doar el (ctid = 0); liderul: tot grupul */
	leaq	p7_vf_on(%rip), %rax
	cmpb	$0, (%rax,%r15)
	jne	p7_vf_iesire
	movq	56(%rsp), %rax
	leaq	p7_fir(%rip), %rcx
	cmpb	$0, (%rcx,%rax)
	je	h_exit_group
	call	p7_ctid0
	movq	%r12, %rdi
	T 0
	RET 0
h_exit_group:
	leaq	p7_vf_on(%rip), %rax
	cmpb	$0, (%rax,%r15)
	jne	p7_vf_iesire
	leaq	p7_cod(%rip), %rax                 /* codul, pentru wait4 al parintelui */
	movl	%r12d, %ecx
	andl	$0xff, %ecx
	movl	%ecx, (%rax,%r15,4)
	leaq	p7_codok(%rip), %rax
	movb	$1, (%rax,%r15)
	call	p7_ctid0
	xorl	%ebx, %ebx                         /* opreste celelalte fire ale grupului */
1:	cmpq	56(%rsp), %rbx
	je	2f
	leaq	p7_fel(%rip), %rcx
	cmpb	$0, (%rcx,%rbx)
	je	2f
	leaq	p7_lider(%rip), %rcx
	movzbl	(%rcx,%rbx), %eax
	cmpl	%r15d, %eax
	jne	2f
	movl	%ebx, %edi
	call	"Plan3.Opreste"
2:	incl	%ebx
	cmpl	$64, %ebx
	jb	1b
	xorl	%edi, %edi                         /* codul adevarat e in p7_cod (wait4) */
	T 0
	RET 0

p7_ctid0:                                  /* firul curent (56(%rsp) al apelantului): *ctid = 0 */
	movq	64(%rsp), %rax
	leaq	p7_ctid(%rip), %rcx
	movq	(%rcx,%rax,8), %rdi
	testq	%rdi, %rdi
	jz	1f
	pushq	%rdi
	movl	$4, %esi
	call	p7_bun
	popq	%rdi
	jc	1f
	movl	$0, (%rdi)
1:	ret

h_gettid:
	movq	56(%rsp), %rax
	incq	%rax
	jmp	p7_ret
h_settid:                                  /* set_tid_address(ctid) */
	movq	56(%rsp), %rax
	leaq	p7_ctid(%rip), %rcx
	movq	%r12, (%rcx,%rax,8)
	incq	%rax
	jmp	p7_ret

h_affinity:                                /* sched_getaffinity(pid, lung, masca): un procesor */
	cmpq	$8, %r13
	jb	8f
	movq	%r14, %rdi
	movl	$8, %esi
	call	p7_bun
	jc	8f
	movq	$1, (%r14)
	RET 8
8:	RET -22

h_clone:                                   /* (steaguri, stiva, ptid, ctid, tls): fire, sau CLONE_VFORK (posix_spawn) */
	testl	$0x4000, %r12d
	jz	70f
	movq	%r13, %rbp
	jmp	p7_vf_intra
70:
	movl	%r12d, %eax
	andl	$0x10100, %eax                     /* CLONE_VM | CLONE_THREAD */
	cmpl	$0x10100, %eax
	je	1f
	/* fork: inca nu */
	RET -38
1:	movq	704(%rsp), %rax                    /* rip-ul programului (rcx la syscall; sys21_intrare: X + 56) */
	movq	%rax, 24(%rsp)
	call	"Plan3.Lacat"
	movq	56(%rsp), %rdi
	call	"Plan3.Nume"
	movl	%eax, %eax
	movq	%rax, 32(%rsp)
	movq	56(%rsp), %rdi
	call	s49                                /* memoria liderului: O_MEM .. O_MAR */
	leaq	p7_u(%rip), %rdi
	movq	%rax, %rsi
	movl	$40, %ecx
	rep movsb                                  /* rdi = p7_u + 40 acum */
	movq	$0, (%rdi)                         /* rdi, rsi ale firului: 0 */
	movq	$0, 8(%rdi)
	movq	24(%rsp), %rdi                     /* rip */
	movl	$0x23, %esi
	movl	$0x1B, %edx
	movq	%r13, %rcx                         /* stiva firului */
	xorl	%r8d, %r8d
	xorl	%r9d, %r9d
	pushq	$-1                                /* loc */
	leaq	p7_u(%rip), %rax
	pushq	%rax                               /* u */
	pushq	$10                                /* cuanta */
	pushq	56(%rsp)                           /* numele (32 + 24) */
	call	creeaza49
	addq	$32, %rsp
	testl	%eax, %eax
	js	9f
	movslq	%eax, %rax
	movq	%rax, 40(%rsp)                     /* firul nou */
	movl	%eax, %edi
	call	"Plan3.Cadru"
	movl	%eax, %eax
	leaq	512(%rax), %rax                    /* registrele firului = ale parintelui la syscall (Go: r9, r12, r13 ...) */
	movq	72(%rsp), %rcx
	movq	%rcx, 0(%rax)
	movq	80(%rsp), %rcx
	movq	%rcx, 8(%rax)
	movq	88(%rsp), %rcx
	movq	%rcx, 16(%rax)
	movq	96(%rsp), %rcx
	movq	%rcx, 24(%rax)
	movq	664(%rsp), %rcx
	movq	%rcx, 40(%rax)
	movq	648(%rsp), %rcx
	movq	%rcx, 48(%rax)
	movq	656(%rsp), %rcx
	movq	%rcx, 56(%rax)
	movq	104(%rsp), %rcx
	movq	%rcx, 64(%rax)
	movq	688(%rsp), %rcx
	movq	%rcx, 72(%rax)
	movq	680(%rsp), %rcx
	movq	%rcx, 80(%rax)
	movq	672(%rsp), %rcx
	movq	%rcx, 88(%rax)
	movq	112(%rsp), %rcx
	movq	%rcx, 104(%rax)
	movq	$0, 112(%rax)
	movq	40(%rsp), %rdx
	leaq	p7_fel(%rip), %rcx
	movb	$1, (%rcx,%rdx)
	leaq	p7_fir(%rip), %rcx
	movb	$1, (%rcx,%rdx)
	leaq	p7_lider(%rip), %rcx
	movb	%r15b, (%rcx,%rdx)
	leaq	p7_fs(%rip), %rcx                  /* TLS: CLONE_SETTLS, altfel al parintelui */
	movq	56(%rsp), %rax
	movq	(%rcx,%rax,8), %rax
	testl	$0x80000, %r12d
	jz	2f
	movq	%rbp, %rax
2:	movq	%rax, (%rcx,%rdx,8)
	leaq	p7_ctid(%rip), %rcx
	xorl	%eax, %eax
	testl	$0x200000, %r12d                   /* CLONE_CHILD_CLEARTID */
	jz	3f
	movq	%rbx, %rax
3:	movq	%rax, (%rcx,%rdx,8)
	leaq	1(%rdx), %rax                      /* tid-ul vazut de program */
	testl	$0x100000, %r12d                   /* CLONE_PARENT_SETTID */
	jz	4f
	movl	%eax, (%r14)
4:	testl	$0x1000000, %r12d                  /* CLONE_CHILD_SETTID */
	jz	5f
	movl	%eax, (%rbx)
5:	pushq	%rax
	pushq	%rax
	call	"Plan3.Deschide"
	popq	%rax
	popq	%rax
	jmp	p7_ret
9:	call	"Plan3.Deschide"
	RET -11

	.globl	p7_curata
p7_curata:
	pushq	%rbx
	xorl	%eax, %eax
	cmpl	$64, %edi
	jae	9f
	movslq	%edi, %rbx
	movq	%rbx, %rdi
	call	p7_cop_curata
	leaq	p7_fir(%rip), %rcx
	cmpb	$0, (%rcx,%rbx)
	je	1f
	movb	$0, (%rcx,%rbx)
	leaq	p7_fel(%rip), %rcx
	movb	$0, (%rcx,%rbx)
	movl	$1, %eax
	jmp	9f
1:	leaq	p7_fel(%rip), %rcx
	cmpb	$0, (%rcx,%rbx)
	je	81f
	movb	$0, (%rcx,%rbx)
	movl	%ebx, %edi
	call	"Teava8.UitaGrup"
	movq	%rbx, %r8
	shlq	$6, %r8
	leaq	p7_al_de(%rip), %rdx
	addq	%r8, %rdx
	leaq	p7_al_la(%rip), %r9
	addq	%r8, %r9
	xorl	%ecx, %ecx
13:	movl	$-1, (%rdx,%rcx,4)
	movl	$-1, (%r9,%rcx,4)
	incl	%ecx
	cmpl	$16, %ecx
	jb	13b
	leaq	p7_dr_g(%rip), %rdx
	xorl	%ecx, %ecx
14:	cmpl	%ebx, (%rdx,%rcx,4)
	jne	15f
	movl	$-1, (%rdx,%rcx,4)
15:	incl	%ecx
	cmpl	$16, %ecx
	jb	14b
	xorl	%ecx, %ecx
2:	leaq	p7_ev_g(%rip), %rdx
	cmpl	%ebx, (%rdx,%rcx,4)
	jne	3f
	movl	$-1, (%rdx,%rcx,4)
3:	cmpl	$8, %ecx
	jae	4f
	leaq	p7_ep_g(%rip), %rdx
	cmpl	%ebx, (%rdx,%rcx,4)
	jne	4f
	movl	$-1, (%rdx,%rcx,4)
4:	incl	%ecx
	cmpl	$16, %ecx
	jb	2b
81:	movl	%ebx, %edi                         /* o zana Toor7: tevile pe care i le-a dat shell-ul */
	call	"Teava8.UitaGrup"
	movq	%rbx, %r8
	shlq	$6, %r8
	leaq	p7_al_de(%rip), %rdx
	addq	%r8, %rdx
	leaq	p7_al_la(%rip), %r9
	addq	%r8, %r9
	xorl	%ecx, %ecx
83:	movl	$-1, (%rdx,%rcx,4)
	movl	$-1, (%r9,%rcx,4)
	incl	%ecx
	cmpl	$16, %ecx
	jb	83b
8:	xorl	%eax, %eax
9:	popq	%rbx
	ret

h_socket:                                  /* (domeniu, fel, proto): doar AF_INET + SOCK_STREAM */
	cmpq	$2, %r12
	jne	8f
	movl	%r13d, %eax
	andl	$15, %eax
	cmpl	$1, %eax                           /* SOCK_STREAM: o celula TCP */
	je	3f
	cmpl	$2, %eax                           /* SOCK_DGRAM: un soclu de nume (Dns8) */
	jne	8f
3:	movl	%eax, %r14d
	xorl	%ecx, %ecx
	leaq	p7_sk_zana(%rip), %rdx
1:	cmpl	$-1, (%rdx,%rcx,4)
	je	2f
	incl	%ecx
	cmpl	$16, %ecx
	jb	1b
	/* EMFILE */
	RET -24
2:	movl	%r15d, (%rdx,%rcx,4)
	leaq	p7_sk_cel(%rip), %rdx
	movl	$-1, (%rdx,%rcx,4)
	leaq	p7_sk_fel(%rip), %rdx
	movl	%r14d, (%rdx,%rcx,4)
	leaq	p7_sk_nb(%rip), %rdx
	xorl	%eax, %eax
	testl	$0x800, %r13d                      /* SOCK_NONBLOCK */
	setnz	%al
	movl	%eax, (%rdx,%rcx,4)
	leaq	200(%rcx), %rax
	jmp	p7_ret
	/* EAFNOSUPPORT */
8:	RET -97

h_connect:                                 /* (fd, sockaddr_in, lung): "a.b.c.d:port" -> o celula a cubului */
	movq	%r12, %rdi
	call	p7_slot
	testq	%rax, %rax
	js	7f
	movq	%rax, %rbp                         /* locul soclului */
	cmpw	$2, (%r13)
	jne	6f
	leaq	p7_sk_fel(%rip), %rcx
	cmpl	$2, (%rcx,%rbp,4)
	jne	10f
	movq	%rbp, %rdi                         /* soclu de nume: doar tine minte adresa */
	pushq	%rbp
	movq	%r13, %rbp
	call	p7_tine_adresa
	popq	%rbp
	RET 0
10:
	leaq	p7_scr(%rip), %rcx
	movq	(%rcx,%r15,8), %rdi                /* ciorna, in memoria programului */
	movq	%rdi, %r14
	xorl	%ecx, %ecx
1:	movzbl	4(%r13,%rcx), %eax                 /* cei 4 octeti ai adresei */
	call	p7_zecimal
	cmpl	$3, %ecx
	je	2f
	movb	$'.', (%rdi)
	incq	%rdi
	incl	%ecx
	jmp	1b
2:	movb	$':', (%rdi)
	incq	%rdi
	movzbl	2(%r13), %eax                      /* portul, cel mare primul */
	shll	$8, %eax
	movzbl	3(%r13), %edx
	orl	%edx, %eax
	call	p7_zecimal
	movb	$0, (%rdi)
	movq	%rdi, %rcx
	subq	%r14, %rcx                         /* lungimea */
	xorl	%edi, %edi                         /* plasa: deschide */
	xorl	%esi, %esi
	movq	%r14, %rdx
	T 13
	testq	%rax, %rax
	js	5f
	movq	%rax, %rbx                         /* celula */
	leaq	p7_sk_cel(%rip), %rcx
	movl	%ebx, (%rcx,%rbp,4)
	movl	$3000, %r12d                       /* ~30 s */
3:	movl	$1, %edi
	movl	%ebx, %esi
	T 13
	cmpq	$2, %rax
	je	4f
	cmpq	$1, %rax
	jne	5f
	decl	%r12d
	jz	5f
	movl	$10, %edi
	call	p7_dormi
	jmp	3b
4:	RET 0
5:	leaq	p7_sk_cel(%rip), %rcx
	movl	(%rcx,%rbp,4), %esi
	testl	%esi, %esi
	js	1f
	movl	$4, %edi
	T 13
	leaq	p7_sk_cel(%rip), %rcx
	movl	$-1, (%rcx,%rbp,4)
	/* ECONNREFUSED */
1:	RET -111
6:	RET -97
7:	RET -9

p7_zecimal:                                /* eax (< 100000) in zecimal la rdi; pastreaza rcx */
	pushq	%rcx
	pushq	%rbx
	movl	$10, %ebx
	xorl	%ecx, %ecx
1:	xorl	%edx, %edx
	divl	%ebx
	addl	$'0', %edx
	pushq	%rdx
	incl	%ecx
	testl	%eax, %eax
	jnz	1b
2:	popq	%rdx
	movb	%dl, (%rdi)
	incq	%rdi
	decl	%ecx
	jnz	2b
	popq	%rbx
	popq	%rcx
	ret


/* ---- puntea9: tevi, eventfd, epoll, select ---- */
p7_alt_rd:                                 /* (fd, buf, n) -> rax; -1000 = nu e teava / eventfd */
	pushq	%rbx
	pushq	%rbp
	pushq	%r12
	pushq	%r13
	pushq	%r14
	movq	%rdi, %r12
	movq	%rsi, %r13
	movq	%rdx, %r14
	movq	$-1000, %rax
	cmpq	$300, %r12
	jb	99f
	cmpq	$332, %r12
	jb	10f
	cmpq	$400, %r12
	jb	99f
	cmpq	$416, %r12
	jb	20f
	jmp	99f
10:	movq	$-9, %rax                          /* teava: doar capatul de citire */
	testl	$1, %r12d
	jnz	99f
	movq	%r13, %rdi
	movq	%r14, %rsi
	call	p7_bun
	movq	$-14, %rax
	jc	99f
	movl	$100000, %ebp
11:	movq	%r12, %rdi
	subq	$300, %rdi
	shrq	$1, %rdi
	movq	%r13, %rsi
	movabsq	$BAZA, %rax
	subq	%rax, %rsi
	movl	%r14d, %edx
	movl	%r15d, %ecx
	call	"Teava8.Citeste"
	movslq	%eax, %rax
	cmpq	$-11, %rax
	jne	99f
	leaq	p7_tv_nb(%rip), %rcx
	movq	%r12, %rdx
	subq	$300, %rdx
	cmpl	$0, (%rcx,%rdx,4)
	jne	99f
	decl	%ebp
	jz	99f
	movl	$1, %edi
	call	p7_dormi
	jmp	11b
20:	movq	%r12, %rbx                         /* eventfd: 8 octeti, contorul */
	subq	$400, %rbx
	leaq	p7_ev_g(%rip), %rcx
	movq	$-9, %rax
	cmpl	%r15d, (%rcx,%rbx,4)
	jne	99f
	movq	$-22, %rax
	cmpq	$8, %r14
	jb	99f
	movq	%r13, %rdi
	movl	$8, %esi
	call	p7_bun
	movq	$-14, %rax
	jc	99f
21:	leaq	p7_ev_c(%rip), %rcx
	movq	(%rcx,%rbx,8), %rax
	testq	%rax, %rax
	jnz	22f
	leaq	p7_ev_nb(%rip), %rdx
	movq	$-11, %rax
	cmpl	$0, (%rdx,%rbx,4)
	jne	99f
	movl	$1, %edi
	call	p7_dormi
	jmp	21b
22:	leaq	p7_ev_sem(%rip), %rdx
	cmpl	$0, (%rdx,%rbx,4)
	je	23f
	movl	$1, %eax
23:	subq	%rax, (%rcx,%rbx,8)
	movq	%rax, (%r13)
	movl	$8, %eax
99:	popq	%r14
	popq	%r13
	popq	%r12
	popq	%rbp
	popq	%rbx
	ret

p7_alt_wr:                                 /* (fd, buf, n) -> rax; -1000 = nu e teava / eventfd */
	pushq	%rbx
	pushq	%rbp
	pushq	%r12
	pushq	%r13
	pushq	%r14
	movq	%rdi, %r12
	movq	%rsi, %r13
	movq	%rdx, %r14
	movq	$-1000, %rax
	cmpq	$300, %r12
	jb	99f
	cmpq	$332, %r12
	jb	10f
	cmpq	$400, %r12
	jb	99f
	cmpq	$416, %r12
	jb	20f
	jmp	99f
10:	movq	$-9, %rax                          /* teava: doar capatul de scriere */
	testl	$1, %r12d
	jz	99f
	movq	%r13, %rdi
	movq	%r14, %rsi
	call	p7_bun
	movq	$-14, %rax
	jc	99f
	xorl	%ebx, %ebx                         /* trimis */
	movl	$100000, %ebp
11:	cmpq	%r14, %rbx
	jae	18f
	movq	%r12, %rdi
	subq	$300, %rdi
	shrq	$1, %rdi
	leaq	(%r13,%rbx), %rsi
	movabsq	$BAZA, %rax
	subq	%rax, %rsi
	movl	%r14d, %edx
	subl	%ebx, %edx
	movl	%r15d, %ecx
	call	"Teava8.Scrie"
	movslq	%eax, %rax
	testq	%rax, %rax
	js	17f
	addq	%rax, %rbx
	cmpq	%r14, %rbx
	jae	18f
	leaq	p7_tv_nb(%rip), %rcx
	movq	%r12, %rdx
	subq	$300, %rdx
	cmpl	$0, (%rcx,%rdx,4)
	jne	18f
	decl	%ebp
	jz	18f
	movl	$1, %edi
	call	p7_dormi
	jmp	11b
17:	testq	%rbx, %rbx
	jz	99f
18:	movq	%rbx, %rax
	testq	%rax, %rax
	jnz	99f
	movq	$-11, %rax
	jmp	99f
20:	movq	%r12, %rbx                         /* eventfd: contorul creste */
	subq	$400, %rbx
	leaq	p7_ev_g(%rip), %rcx
	movq	$-9, %rax
	cmpl	%r15d, (%rcx,%rbx,4)
	jne	99f
	movq	$-22, %rax
	cmpq	$8, %r14
	jb	99f
	movq	%r13, %rdi
	movl	$8, %esi
	call	p7_bun
	movq	$-14, %rax
	jc	99f
	movq	(%r13), %rax
	leaq	p7_ev_c(%rip), %rcx
	addq	%rax, (%rcx,%rbx,8)
	movl	$8, %eax
99:	popq	%r14
	popq	%r13
	popq	%r12
	popq	%rbp
	popq	%rbx
	ret

p7_alt_inchide:                            /* (fd) -> rax: 0 = inchis aici, 1 = nu e al nostru */
	movl	$1, %eax
	cmpq	$300, %rdi
	jb	9f
	cmpq	$332, %rdi
	jb	10f
	cmpq	$400, %rdi
	jb	9f
	cmpq	$416, %rdi
	jb	20f
	cmpq	$500, %rdi
	jb	9f
	cmpq	$508, %rdi
	jb	30f
	jmp	9f
10:	pushq	%rdi                               /* teava: un capat (o singura impingere: stiva aliniata pentru Oberon) */
	leaq	p7_tv_nb(%rip), %rcx
	leaq	-300(%rdi), %rdx
	movl	$0, (%rcx,%rdx,4)
	movl	%edi, %esi
	andl	$1, %esi
	subq	$300, %rdi
	shrq	$1, %rdi
	movl	%r15d, %edx
	call	"Teava8.Inchide"
	popq	%rdi
	xorl	%eax, %eax
	jmp	9f
20:	leaq	-400(%rdi), %rdx                   /* eventfd */
	leaq	p7_ev_g(%rip), %rcx
	cmpl	%r15d, (%rcx,%rdx,4)
	jne	9f
	movl	$-1, (%rcx,%rdx,4)
	leaq	p7_ev_c(%rip), %rcx
	movq	$0, (%rcx,%rdx,8)
	xorl	%eax, %eax
	jmp	9f
30:	leaq	-500(%rdi), %rdx                   /* epoll */
	leaq	p7_ep_g(%rip), %rcx
	cmpl	%r15d, (%rcx,%rdx,4)
	jne	9f
	movl	$-1, (%rcx,%rdx,4)
	xorl	%eax, %eax
9:	ret

h_pipe:	xorl	%r13d, %r13d
h_pipe2:                                   /* (fds[2], steaguri) */
	movq	%r12, %rdi
	movl	$8, %esi
	call	p7_bun
	jc	8f
	movl	%r15d, %edi
	call	"Teava8.Noua"
	testl	%eax, %eax
	js	7f
	movslq	%eax, %rax
	leaq	300(%rax,%rax), %rcx
	movl	%ecx, (%r12)
	incl	%ecx
	movl	%ecx, 4(%r12)
	xorl	%edx, %edx
	testl	$0x800, %r13d                      /* O_NONBLOCK */
	setnz	%dl
	leaq	p7_tv_nb(%rip), %rsi
	movl	%edx, (%rsi,%rax,8)
	movl	%edx, 4(%rsi,%rax,8)
	RET 0
7:	RET -24
8:	RET -14

h_eventfd:	xorl	%r13d, %r13d
h_eventfd2:                                /* (initial, steaguri) */
	xorl	%ecx, %ecx
	leaq	p7_ev_g(%rip), %rdx
1:	cmpl	$-1, (%rdx,%rcx,4)
	je	2f
	incl	%ecx
	cmpl	$16, %ecx
	jb	1b
	RET -24
2:	movl	%r15d, (%rdx,%rcx,4)
	movl	%r12d, %eax
	leaq	p7_ev_c(%rip), %rdx
	movq	%rax, (%rdx,%rcx,8)
	xorl	%eax, %eax
	testl	$0x800, %r13d                      /* EFD_NONBLOCK */
	setnz	%al
	leaq	p7_ev_nb(%rip), %rdx
	movl	%eax, (%rdx,%rcx,4)
	movl	%r13d, %eax
	andl	$1, %eax                           /* EFD_SEMAPHORE */
	leaq	p7_ev_sem(%rip), %rdx
	movl	%eax, (%rdx,%rcx,4)
	leaq	400(%rcx), %rax
	jmp	p7_ret

h_epoll_create:
	xorl	%ecx, %ecx
	leaq	p7_ep_g(%rip), %rdx
1:	cmpl	$-1, (%rdx,%rcx,4)
	je	2f
	incl	%ecx
	cmpl	$8, %ecx
	jb	1b
	RET -24
2:	movl	%r15d, (%rdx,%rcx,4)
	movl	%ecx, %eax
	shll	$5, %eax
	leaq	p7_ep_fd(%rip), %rdx
	xorl	%esi, %esi
3:	movl	$-1, (%rdx,%rax,4)
	incl	%eax
	incl	%esi
	cmpl	$32, %esi
	jb	3b
	leaq	500(%rcx), %rax
	jmp	p7_ret

p7_epk:                                     /* r12 = epfd -> rax = k (0..7) al grupului, sau -1 */
	movq	%r12, %rax
	subq	$500, %rax
	cmpq	$8, %rax
	jae	8f
	leaq	p7_ep_g(%rip), %rcx
	cmpl	%r15d, (%rcx,%rax,4)
	jne	8f
	ret
8:	movq	$-1, %rax
	ret

h_epoll_ctl:                               /* (epfd, op, fd, eveniment) */
	movl	%r14d, %edi
	call	p7_fdt
	movslq	%eax, %r14
	call	p7_epk
	testq	%rax, %rax
	js	97f
	shlq	$5, %rax
	movq	%rax, %rbp                         /* inceputul intrarilor */
	movq	$-1, %rdx                          /* intrarea cu fd */
	xorl	%ecx, %ecx
	leaq	p7_ep_fd(%rip), %rsi
1:	leaq	(%rbp,%rcx), %rax
	cmpl	%r14d, (%rsi,%rax,4)
	jne	2f
	movq	%rax, %rdx
2:	incl	%ecx
	cmpl	$32, %ecx
	jb	1b
	cmpq	$2, %r13                           /* DEL */
	jne	3f
	testq	%rdx, %rdx
	js	96f
	movl	$-1, (%rsi,%rdx,4)
	RET 0
3:	movq	%rbx, %rdi
	movq	%rdx, 24(%rsp)
	movl	$12, %esi
	call	p7_bun
	jc	98f
	movq	24(%rsp), %rdx
	leaq	p7_ep_fd(%rip), %rsi
	cmpq	$1, %r13                           /* ADD */
	jne	5f
	testq	%rdx, %rdx
	jns	95f
	xorl	%ecx, %ecx                         /* o intrare libera */
4:	leaq	(%rbp,%rcx), %rax
	cmpl	$-1, (%rsi,%rax,4)
	je	6f
	incl	%ecx
	cmpl	$32, %ecx
	jb	4b
	/* ENOSPC */
	RET -28
5:	cmpq	$3, %r13                           /* MOD */
	jne	99f
	testq	%rdx, %rdx
	js	96f
	movq	%rdx, %rax
6:	movl	%r14d, (%rsi,%rax,4)
	movl	(%rbx), %ecx
	leaq	p7_ep_ev(%rip), %rdx
	movl	%ecx, (%rdx,%rax,4)
	movq	4(%rbx), %rcx
	leaq	p7_ep_da(%rip), %rdx
	movq	%rcx, (%rdx,%rax,8)
	RET 0
	/* EEXIST */
95:	RET -17
	/* ENOENT */
96:	RET -2
97:	RET -9
98:	RET -14
99:	RET -22

h_epoll_wait:                              /* (epfd, evenimente, cate, ms) */
	call	p7_epk
	testq	%rax, %rax
	js	97f
	shlq	$5, %rax
	movq	%rax, 40(%rsp)                     /* intrarile acestui epoll */
	testq	%r14, %r14
	jle	99f
	movq	%r13, %rdi
	imulq	$12, %r14, %rsi
	call	p7_bun
	jc	98f
	T 5
	movl	%eax, %ebp                         /* inceputul */
90:	movq	$0, 24(%rsp)                       /* cate */
	movq	$0, 32(%rsp)                       /* j */
91:	movq	32(%rsp), %rcx
	cmpq	$32, %rcx
	jae	96f
	movq	24(%rsp), %rax
	cmpq	%r14, %rax
	jae	96f
	addq	40(%rsp), %rcx
	leaq	p7_ep_fd(%rip), %rdx
	movslq	(%rdx,%rcx,4), %rdi
	testq	%rdi, %rdi
	js	95f
	leaq	p7_ep_ev(%rip), %rdx
	movl	(%rdx,%rcx,4), %esi
	call	p7_gata
	testl	%eax, %eax
	jz	95f
	movq	24(%rsp), %rdx                     /* struct epoll_event (12 octeti, impachetat) */
	imulq	$12, %rdx, %rdx
	addq	%r13, %rdx
	movl	%eax, (%rdx)
	movq	32(%rsp), %rcx
	addq	40(%rsp), %rcx
	leaq	p7_ep_da(%rip), %rax
	movq	(%rax,%rcx,8), %rax
	movq	%rax, 4(%rdx)
	incq	24(%rsp)
95:	incq	32(%rsp)
	jmp	91b
96:	movq	24(%rsp), %rax
	testq	%rax, %rax
	jnz	p7_ret
	testl	%ebx, %ebx
	jz	p7_ret
	js	961f
	T 5
	subl	%ebp, %eax
	cmpl	%ebx, %eax
	movl	$0, %eax
	jge	p7_ret
961:	movl	$1, %edi
	call	p7_dormi
	jmp	90b
97:	RET -9
98:	RET -14
99:	RET -22

h_pselect:                                 /* (n, citire, scriere, exceptii, timespec, masca) */
	movq	$-1, %rax
	testq	%rbp, %rbp
	jz	1f
	movq	(%rbp), %rax
	imulq	$1000, %rax, %rax
	movq	%rax, %rcx
	movq	8(%rbp), %rax
	xorl	%edx, %edx
	movl	$1000000, %r8d
	divq	%r8
	addq	%rcx, %rax
	jmp	1f
h_select:                                  /* (n, citire, scriere, exceptii, timeval) */
	movq	$-1, %rax
	testq	%rbp, %rbp
	jz	1f
	movq	(%rbp), %rax
	imulq	$1000, %rax, %rax
	movq	%rax, %rcx
	movq	8(%rbp), %rax
	xorl	%edx, %edx
	movl	$1000, %r8d
	divq	%r8
	addq	%rcx, %rax
1:	movq	%rax, 48(%rsp)                     /* ms (-1 = fara sfarsit) */
	cmpq	$1024, %r12
	jbe	2f
	movl	$1024, %r12d
2:	movq	%r12, %rax                         /* octetii multimilor, rotunjiti la 8 */
	addq	$63, %rax
	shrq	$6, %rax
	shlq	$3, %rax
	movq	%rax, 40(%rsp)
	movq	56(%rsp), %rdi                     /* ce s-a cerut, pastrat (p7_sel al firului) */
	shlq	$8, %rdi
	leaq	p7_sel(%rip), %rax
	addq	%rax, %rdi
	movq	%rdi, 32(%rsp)
	xorl	%eax, %eax
	movl	$256, %ecx
	rep stosb
	movq	%r13, %rsi
	movq	32(%rsp), %rdi
	call	p7_sel_ia
	jc	98f
	movq	%r14, %rsi
	movq	32(%rsp), %rdi
	addq	$128, %rdi
	call	p7_sel_ia
	jc	98f
	testq	%rbx, %rbx
	jz	3f
	movq	%rbx, %rdi
	movq	40(%rsp), %rsi
	call	p7_bun
	jc	98f
3:	T 5
	movl	%eax, %ebp
90:	movq	%r13, %rdi                         /* multimile programului: golite, apoi ce e gata */
	call	p7_sel_gol
	movq	%r14, %rdi
	call	p7_sel_gol
	movq	%rbx, %rdi
	call	p7_sel_gol
	movq	$0, 24(%rsp)                       /* cate */
	xorl	%ecx, %ecx
91:	cmpq	%r12, %rcx
	jae	96f
	movq	32(%rsp), %rdx
	xorl	%esi, %esi
	btl	%ecx, (%rdx)
	jnc	92f
	orl	$1, %esi
92:	btl	%ecx, 128(%rdx)
	jnc	93f
	orl	$4, %esi
93:	testl	%esi, %esi
	jz	95f
	pushq	%rcx
	pushq	%rsi
	movl	%ecx, %edi
	call	p7_gata
	popq	%rsi
	popq	%rcx
	testl	$1, %esi
	jz	94f
	testl	$0x19, %eax                        /* de citit: date, sfarsit sau eroare */
	jz	94f
	btsl	%ecx, (%r13)
	incq	24(%rsp)
94:	testl	$4, %esi
	jz	95f
	testl	$4, %eax
	jz	95f
	btsl	%ecx, (%r14)
	incq	24(%rsp)
95:	incl	%ecx
	jmp	91b
96:	movq	24(%rsp), %rax
	testq	%rax, %rax
	jnz	p7_ret
	movq	48(%rsp), %rcx
	testq	%rcx, %rcx
	jz	p7_ret
	js	961f
	T 5
	subl	%ebp, %eax
	cmpl	48(%rsp), %eax
	movl	$0, %eax
	jge	p7_ret
961:	movl	$1, %edi
	call	p7_dormi
	jmp	90b
98:	RET -14

p7_sel_ia:                                 /* rsi = multimea programului (sau 0), rdi = copia; 40(%rsp+8) octeti; CF = 1 rau */
	testq	%rsi, %rsi
	jz	9f
	pushq	%rdi
	pushq	%rsi
	movq	%rsi, %rdi
	movq	64(%rsp), %rsi                     /* 40 + 8 (ret) + 16 (push) */
	call	p7_bun
	popq	%rsi
	popq	%rdi
	jc	8f
	movq	48(%rsp), %rcx                     /* 40 + 8 */
	rep movsb
9:	clc
	ret
8:	stc
	ret

p7_sel_gol:                                /* rdi = multimea programului (sau 0): golita */
	testq	%rdi, %rdi
	jz	9f
	movq	48(%rsp), %rcx                     /* 40 + 8 (ret) */
	xorl	%eax, %eax
	rep stosb
9:	ret


/* ==== PUNTEA 10: fisiere si dosare ca in Linux (apelul 14 al lui Toor7, Apel6), dup ==== */

p7_fdt:                                    /* edi = fd al programului -> eax = fd-ul adevarat (nume facute de dup) */
	movl	%edi, %eax
	movq	%r15, %r8
	shlq	$6, %r8
	leaq	p7_al_de(%rip), %rdx
	addq	%r8, %rdx
	xorl	%ecx, %ecx
1:	cmpl	%edi, (%rdx,%rcx,4)
	je	2f
	incl	%ecx
	cmpl	$16, %ecx
	jb	1b
	ret
2:	leaq	p7_al_la(%rip), %rdx
	addq	%r8, %rdx
	movl	(%rdx,%rcx,4), %eax
	ret

p7_al_gas:                                 /* edi = fd -> rax = locul lui in tabelul dup, -1 = nu e */
	movq	$-1, %rax
	testl	%edi, %edi
	js	9f
	movq	%r15, %r8
	shlq	$6, %r8
	leaq	p7_al_de(%rip), %rdx
	addq	%r8, %rdx
	xorl	%ecx, %ecx
1:	cmpl	%edi, (%rdx,%rcx,4)
	je	2f
	incl	%ecx
	cmpl	$16, %ecx
	jb	1b
	ret
2:	movl	%ecx, %eax
9:	ret

p7_al_tinta:                               /* edi = fd adevarat -> eax = cate nume duc la el */
	xorl	%eax, %eax
	movq	%r15, %r8
	shlq	$6, %r8
	leaq	p7_al_la(%rip), %rdx
	addq	%r8, %rdx
	xorl	%ecx, %ecx
1:	cmpl	%edi, (%rdx,%rcx,4)
	jne	2f
	incl	%eax
2:	incl	%ecx
	cmpl	$16, %ecx
	jb	1b
	ret

p7_al_pune:                                /* (de edi, la esi) -> rax = locul, -24 = plin */
	movq	%r15, %r8
	shlq	$6, %r8
	leaq	p7_al_de(%rip), %rdx
	addq	%r8, %rdx
	xorl	%ecx, %ecx
1:	cmpl	$-1, (%rdx,%rcx,4)
	je	2f
	incl	%ecx
	cmpl	$16, %ecx
	jb	1b
	movq	$-24, %rax
	ret
2:	movl	%edi, (%rdx,%rcx,4)
	leaq	p7_al_la(%rip), %rdx
	addq	%r8, %rdx
	movl	%esi, (%rdx,%rcx,4)
	movl	%ecx, %eax
	ret

p7_al_loc:                                 /* eax = locul -> rdx = &de, r9 = &la ale locului */
	movq	%r15, %r8
	shlq	$6, %r8
	leaq	p7_al_de(%rip), %rdx
	addq	%r8, %rdx
	leaq	(%rdx,%rax,4), %rdx
	leaq	p7_al_la(%rip), %r9
	addq	%r8, %r9
	leaq	(%r9,%rax,4), %r9
	ret

p7_inchide_real:                           /* edi = fd adevarat -> rax: 0 sau -9 */
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	movslq	%edi, %r12
	testq	%r12, %r12
	js	7f
	leaq	p7_vf_on(%rip), %rax               /* in copilul de vfork se inchid doar fisierele deschise de el */
	cmpb	$0, (%rax,%r15)
	je	71f
	leal	-3(%r12), %ecx
	cmpl	$32, %ecx
	jae	70f
	leaq	p7_vf_noi(%rip), %rax
	btrl	%ecx, (%rax,%r15,4)
	jc	71f
70:	xorl	%eax, %eax
	jmp	9f
71:	cmpq	$600, %r12
	jb	1f
	cmpq	$616, %r12
	jae	1f
	leaq	-600(%r12), %rax                   /* dosar */
	leaq	p7_dr_g(%rip), %rcx
	cmpl	%r15d, (%rcx,%rax,4)
	jne	7f
	movl	$-1, (%rcx,%rax,4)
	xorl	%eax, %eax
	jmp	9f
1:	movq	%r12, %rdi
	call	p7_alt_inchide
	testq	%rax, %rax
	jz	9f
	movq	%r12, %rdi
	call	p7_slot
	testq	%rax, %rax
	js	5f
	movq	%rax, %rbx
	leaq	p7_sk_fel(%rip), %rcx
	cmpl	$2, (%rcx,%rbx,4)
	jne	4f
	movl	%ebx, %edi
	movl	%r15d, %esi
	call	"Dns8.Inchide"
	jmp	2f
4:	leaq	p7_sk_cel(%rip), %rcx
	movl	(%rcx,%rbx,4), %esi
	testl	%esi, %esi
	js	2f
	movl	$4, %edi
	T 13
2:	leaq	p7_sk_zana(%rip), %rcx
	movl	$-1, (%rcx,%rbx,4)
	xorl	%eax, %eax
	jmp	9f
5:	xorl	%eax, %eax
	cmpq	$3, %r12
	jb	9f
	movq	%r12, %rdi
	T 4
	testq	%rax, %rax
	jns	9f
7:	movq	$-9, %rax
9:	popq	%r13
	popq	%r12
	popq	%rbx
	ret

p7_inchide:                                /* edi = fd al programului -> rax: 0 sau -9 (close) */
	pushq	%rbx
	pushq	%rbp
	pushq	%r12
	movl	%edi, %r12d
	call	p7_al_gas
	testq	%rax, %rax
	js	5f
	movq	%rax, %rbx                         /* un nume facut de dup (sau unul inchis, tinut pentru dup) */
	call	p7_al_loc
	movl	(%r9), %ebp                        /* la ce duce */
	cmpl	$-2, %ebp
	je	97f
	movl	$-1, (%rdx)
	movl	$-1, (%r9)
	movl	%ebp, %edi
	call	p7_al_tinta
	testl	%eax, %eax
	jnz	90f                                /* il mai folosesc alte nume */
	movl	%ebp, %edi
	call	p7_al_gas
	testq	%rax, %rax
	js	90f
	call	p7_al_loc
	cmpl	$-2, (%r9)
	jne	90f
	movl	$-1, (%rdx)                        /* programul il inchisese: acum il inchidem de-adevaratelea */
	movl	$-1, (%r9)
	movl	%ebp, %edi
	call	p7_inchide_real
90:	xorl	%eax, %eax
	jmp	99f
97:	movq	$-9, %rax
	jmp	99f
5:	movl	%r12d, %edi
	call	p7_al_tinta
	testl	%eax, %eax
	jz	6f
	movl	%r12d, %edi                        /* alte nume duc la el: il tinem deschis, numele lui nu mai e bun */
	movl	$-2, %esi
	call	p7_al_pune
	xorl	%eax, %eax
	jmp	99f
6:	leaq	p7_vf_on(%rip), %rax               /* copilul de vfork: fd-ul parintelui doar dispare din tabelul copilului */
	cmpb	$0, (%rax,%r15)
	je	61f
	leal	-3(%r12), %ecx
	cmpl	$32, %ecx
	jae	62f
	leaq	p7_vf_noi(%rip), %rax
	btl	%ecx, (%rax,%r15,4)
	jc	61f
62:	movl	%r12d, %edi
	movl	$-2, %esi
	call	p7_al_pune
	xorl	%eax, %eax
	jmp	99f
61:	movl	%r12d, %edi
	call	p7_inchide_real
99:	popq	%r12
	popq	%rbp
	popq	%rbx
	ret

h_close:
	movl	%r12d, %edi
	call	p7_inchide
	jmp	p7_ret

h_dup:                                     /* (fd, deja tradus) -> un nume nou, 700 + locul */
	testl	%r12d, %r12d
	js	97f
	movl	$0x7fffffff, %edi
	movl	%r12d, %esi
	call	p7_al_pune
	testq	%rax, %rax
	js	p7_ret
	movl	%eax, %ebx
	call	p7_al_loc
	leal	700(%rbx), %eax
	movl	%eax, (%rdx)
	jmp	p7_ret
97:	RET -9

h_dup3:                                    /* (vechi, nou, steaguri) */
	movq	0(%rsp), %rax
	cmpq	%rax, %r13
	jne	h_dup2
	RET -22
h_dup2:                                    /* (vechi - tradus, nou) */
	testl	%r12d, %r12d
	js	97f
	testl	%r13d, %r13d
	js	97f
	movq	0(%rsp), %rax
	cmpq	%rax, %r13
	je	8f
	cmpq	%r12, %r13
	jne	2f
	movl	%r13d, %edi                        /* vechi e chiar fd-ul adevarat "nou": numele nou nu mai duce altundeva */
	call	p7_al_gas
	testq	%rax, %rax
	js	8f
	call	p7_al_loc
	cmpl	$-2, (%r9)
	jne	4f
	movl	$-1, (%rdx)                        /* era "inchis": e iar bun */
	movl	$-1, (%r9)
	jmp	8f
4:	movl	%r13d, %edi                        /* ducea altundeva (ex. dup2(teava, 1), apoi dup2(copie, 1)): il scoatem */
	call	p7_inchide
	jmp	8f
2:	movl	%r13d, %edi                        /* nou se inchide intai (ca in Linux) */
	call	p7_inchide
	movl	%r13d, %edi
	call	p7_al_gas
	testq	%rax, %rax
	js	3f
	call	p7_al_loc                          /* era unul "inchis" tinut: il refolosim */
	movl	%r12d, (%r9)
	jmp	8f
3:	movl	%r13d, %edi
	movl	%r12d, %esi
	call	p7_al_pune
	testq	%rax, %rax
	js	p7_ret
8:	movq	%r13, %rax
	jmp	p7_ret
97:	RET -9

p7_nb_loc:                                 /* rdi = fd -> rax = adresa steagului "fara asteptare" (0 = nu are) */
	movq	%rdi, %rdx
	call	p7_slot
	testq	%rax, %rax
	js	1f
	leaq	p7_sk_nb(%rip), %rcx
	leaq	(%rcx,%rax,4), %rax
	ret
1:	leaq	-300(%rdx), %rax
	cmpq	$32, %rax
	jae	2f
	leaq	p7_tv_nb(%rip), %rcx
	leaq	(%rcx,%rax,4), %rax
	ret
2:	leaq	-400(%rdx), %rax
	cmpq	$16, %rax
	jae	3f
	leaq	p7_ev_nb(%rip), %rcx
	leaq	(%rcx,%rax,4), %rax
	ret
3:	xorl	%eax, %eax
	ret

h_fcntl:                                   /* (fd - tradus, comanda, arg) */
	testl	%r12d, %r12d
	js	97f
	cmpq	$0, %r13                           /* F_DUPFD */
	je	h_dup
	cmpq	$1030, %r13                        /* F_DUPFD_CLOEXEC */
	je	h_dup
	cmpq	$3, %r13
	je	3f
	cmpq	$4, %r13
	je	4f
	/* F_GETFD, F_SETFD, lacate: bine */
	RET 0
3:	movq	%r12, %rdi                         /* F_GETFL */
	call	p7_nb_loc
	movl	$2, %ecx
	testq	%rax, %rax
	jz	1f
	cmpl	$0, (%rax)
	je	1f
	orl	$0x800, %ecx
1:	movl	%ecx, %eax
	jmp	p7_ret
4:	movq	%r12, %rdi                         /* F_SETFL: doar O_NONBLOCK conteaza */
	call	p7_nb_loc
	testq	%rax, %rax
	jz	2f
	xorl	%ecx, %ecx
	testl	$0x800, %r14d
	setnz	%cl
	movl	%ecx, (%rax)
2:	RET 0
97:	RET -9

p7_info:                                   /* rdi = calea (in program) -> rax = marime * 2 + dosar, -1 = nu exista */
	pushq	%rbx
	movq	%rdi, %rsi
	xorl	%edi, %edi
	T 14
	popq	%rbx
	ret

p7_stat_info:                              /* rdi = struct stat, rsi = info */
	pushq	%rbx
	movq	%rsi, %rbx
	movl	$0x81A4, %esi                      /* fisier, rw-r--r-- */
	testl	$1, %ebx
	jz	1f
	movl	$0x41ED, %esi                      /* dosar, rwxr-xr-x */
1:	pushq	%rdi
	call	p7_stat_umple
	popq	%rdi
	shrq	$1, %rbx
	movq	%rbx, 48(%rdi)                     /* st_size */
	leaq	511(%rbx), %rax
	shrq	$9, %rax
	movq	%rax, 64(%rdi)                     /* st_blocks */
	movq	$1, 8(%rdi)                        /* st_ino */
	popq	%rbx
	ret

h_fstat:                                   /* (fd, stat) */
	movq	%r13, %rdi
	movl	$144, %esi
	call	p7_bun
	jc	98f
	testq	%r12, %r12
	js	97f
	movq	%r13, %rdi
	movl	$0x2190, %esi                      /* 0, 1, 2: terminal */
	cmpq	$3, %r12
	jb	80f
	cmpq	$35, %r12
	jb	10f
	movl	$0xC1FF, %esi                      /* soclu */
	cmpq	$216, %r12
	jb	80f
	movl	$0x1180, %esi                      /* teava */
	cmpq	$332, %r12
	jb	80f
	movl	$0x0180, %esi                      /* eventfd, epoll */
	cmpq	$508, %r12
	jb	80f
	movl	$0x41ED, %esi                      /* dosar */
	cmpq	$616, %r12
	jb	80f
	jmp	97f
10:	movl	$3, %edi                           /* fisier: marimea lui */
	movq	%r12, %rsi
	T 14
	testq	%rax, %rax
	js	97f
	addq	%rax, %rax
	movq	%r13, %rdi
	movq	%rax, %rsi
	call	p7_stat_info
	RET 0
80:	call	p7_stat_umple
	RET 0
97:	RET -9
98:	RET -14

h_newfstatat:                              /* (dirfd, cale, stat, steaguri) */
	testl	$0x1000, %ebx                      /* AT_EMPTY_PATH */
	jz	1f
	movq	%r14, %r13
	jmp	h_fstat
1:	movq	%r13, %r12
	movq	%r14, %r13
h_stat:                                    /* (cale, stat) - si lstat */
	movq	%r13, %rdi
	movl	$144, %esi
	call	p7_bun
	jc	98f
	movq	%r12, %rdi
	call	p7_info
	testq	%rax, %rax
	js	97f
	movq	%r13, %rdi
	movq	%rax, %rsi
	call	p7_stat_info
	RET 0
97:	RET -2
98:	RET -14

h_faccessat:                               /* (dirfd, cale, mod, steaguri) */
	movq	%r13, %r12
h_access:                                  /* (cale, mod) */
	movq	%r12, %rdi
	call	p7_info
	testq	%rax, %rax
	js	97f
	RET 0
97:	RET -2

h_mkdirat:                                 /* (dirfd, cale, mod) */
	movq	%r13, %r12
h_mkdir:                                   /* (cale, mod) */
	movq	%r12, %rdi
	call	p7_info
	testq	%rax, %rax
	jns	96f
	movl	$4, %edi
	movq	%r12, %rsi
	T 14
	testq	%rax, %rax
	js	97f
	RET 0
96:	RET -17
97:	RET -2

h_unlinkat:                                /* (dirfd, cale, steaguri) */
	testl	$0x200, %r14d                      /* AT_REMOVEDIR: dosarele nu se sterg inca */
	jnz	h_rmdir
	movq	%r13, %r12
h_unlink:                                  /* (cale) */
	movq	%r12, %rdi
	call	p7_info
	testq	%rax, %rax
	js	97f
	testl	$1, %eax
	jnz	96f
	movl	$5, %edi
	movq	%r12, %rsi
	T 14
	testq	%rax, %rax
	js	95f
	RET 0
95:	RET -5
96:	RET -21
97:	RET -2
h_rmdir:	RET -1
h_readlink:	RET -22

h_openat:                                  /* (dirfd, cale, steaguri, mod) */
	movq	%r13, %r12
	movq	%r14, %r13
	movq	%rbx, %r14
h_open:                                    /* (cale, steaguri, mod) */
	movq	%r12, %rdi
	call	p7_info
	movq	%rax, %rbp
	testq	%rbp, %rbp
	js	20f
	testl	$1, %ebp
	jz	10f
	testl	$0x43, %r13d                       /* dosar: doar pentru citit */
	jz	1f
	RET -21
1:	leaq	p7_dr_g(%rip), %rcx
	xorl	%eax, %eax
2:	cmpl	$-1, (%rcx,%rax,4)
	je	3f
	incl	%eax
	cmpl	$16, %eax
	jb	2b
	RET -24
3:	movl	%r15d, (%rcx,%rax,4)
	leaq	p7_dr_k(%rip), %rcx
	movl	$0, (%rcx,%rax,4)
	movq	%rax, %rbx
	shlq	$8, %rax
	leaq	p7_dr_cale(%rip), %rdi
	addq	%rax, %rdi
	xorl	%ecx, %ecx
4:	movb	(%r12,%rcx), %al
	movb	%al, (%rdi,%rcx)
	testb	%al, %al
	jz	5f
	incl	%ecx
	cmpl	$255, %ecx
	jb	4b
	movb	$0, (%rdi,%rcx)
5:	leaq	600(%rbx), %rax
	jmp	p7_ret
10:	testl	$0x10000, %r13d                    /* O_DIRECTORY, dar e fisier */
	jz	11f
	RET -20
11:	testl	$0x80, %r13d                       /* O_EXCL + O_CREAT, dar exista */
	jz	12f
	testl	$0x40, %r13d
	jz	12f
	RET -17
12:	testl	$0x400, %r13d                      /* O_APPEND pe un fisier care exista: nu stim inca adauga */
	jz	30f
	testl	$3, %r13d
	jz	30f
	RET -30
20:	testl	$0x40, %r13d                       /* nu exista: doar O_CREAT il face */
	jnz	30f
	RET -2
30:	xorl	%edx, %edx
	testl	$0x241, %r13d                      /* O_WRONLY, O_CREAT, O_TRUNC: fisier nou (O_RDWR singur = citire) */
	setnz	%dl
	movl	$6, %edi
	movq	%r12, %rsi
	T 14
	testq	%rax, %rax
	js	39f
	leaq	p7_vf_on(%rip), %rcx               /* deschis de copilul de vfork */
	cmpb	$0, (%rcx,%r15)
	je	p7_ret
	leal	-3(%rax), %ecx
	cmpl	$32, %ecx
	jae	p7_ret
	leaq	p7_vf_noi(%rip), %rdx
	btsl	%ecx, (%rdx,%r15,4)
	jmp	p7_ret
39:	RET -2

h_lseek:                                   /* (fd, deplasare, de unde) */
	cmpq	$600, %r12
	jb	1f
	cmpq	$616, %r12
	jae	1f
	leaq	-600(%r12), %rax                   /* dosar: doar inapoi la inceput */
	leaq	p7_dr_g(%rip), %rcx
	cmpl	%r15d, (%rcx,%rax,4)
	jne	97f
	testq	%r13, %r13
	jnz	96f
	leaq	p7_dr_k(%rip), %rcx
	movl	$0, (%rcx,%rax,4)
	RET 0
1:	cmpq	$3, %r12
	jb	95f
	cmpq	$35, %r12
	jae	95f
	movq	%r13, %rbp
	cmpq	$0, %r14
	je	3f
	cmpq	$1, %r14
	je	2f
	cmpq	$2, %r14
	jne	96f
	movl	$3, %edi                           /* SEEK_END */
	movq	%r12, %rsi
	T 14
	testq	%rax, %rax
	js	97f
	addq	%rax, %rbp
	jmp	3f
2:	movl	$2, %edi                           /* SEEK_CUR */
	movq	%r12, %rsi
	movq	$-1, %rdx
	T 14
	testq	%rax, %rax
	js	97f
	addq	%rax, %rbp
3:	testq	%rbp, %rbp
	js	96f
	movl	$2, %edi
	movq	%r12, %rsi
	movq	%rbp, %rdx
	T 14
	testq	%rax, %rax
	js	97f
	jmp	p7_ret
95:	RET -29
96:	RET -22
97:	RET -9

h_pread:                                   /* (fd, buf, n, deplasare): citeste de acolo, pozitia ramane */
	cmpq	$3, %r12
	jb	95f
	cmpq	$35, %r12
	jae	95f
	movl	$2, %edi
	movq	%r12, %rsi
	movq	$-1, %rdx
	T 14
	testq	%rax, %rax
	js	97f
	movq	%rax, %rbp
	movl	$2, %edi
	movq	%r12, %rsi
	movq	%rbx, %rdx
	T 14
	movq	%r12, %rdi
	movq	%r13, %rsi
	movq	%r14, %rdx
	call	p7_rd
	movq	%rax, %rbx
	movl	$2, %edi
	movq	%r12, %rsi
	movq	%rbp, %rdx
	T 14
	movq	%rbx, %rax
	jmp	p7_ret
95:	RET -29
97:	RET -9

h_getdents64:                              /* (fd, buf, cat): numele din dosar, ca struct linux_dirent64 */
	movq	%r12, %rax
	subq	$600, %rax
	cmpq	$16, %rax
	jae	97f
	leaq	p7_dr_g(%rip), %rcx
	cmpl	%r15d, (%rcx,%rax,4)
	jne	97f
	movq	%rax, %r12                         /* locul dosarului */
	movq	%r13, %rdi
	movq	%r14, %rsi
	call	p7_bun
	jc	98f
	leaq	p7_scr(%rip), %rcx                 /* calea dosarului in ciorna (memoria programului), pentru nucleu */
	movq	(%rcx,%r15,8), %rdi
	movq	%r12, %rsi
	shlq	$8, %rsi
	leaq	p7_dr_cale(%rip), %rax
	addq	%rax, %rsi
	movl	$256, %ecx
	rep movsb
	leaq	p7_dr_k(%rip), %rcx
	movl	(%rcx,%r12,4), %ebp                /* al catelea nume urmeaza */
	xorl	%ebx, %ebx                         /* cat am scris */
1:	movq	%r14, %r8
	subq	%rbx, %r8
	cmpq	$32, %r8
	jl	8f
	subq	$19, %r8
	leaq	19(%r13,%rbx), %rcx
	movl	%ebp, %edx
	leaq	p7_scr(%rip), %rax
	movq	(%rax,%r15,8), %rsi
	movl	$1, %edi
	T 14
	cmpq	$-2, %rax
	je	7f
	testq	%rax, %rax
	js	8f
	leaq	19(%r13,%rbx), %rdi
	xorl	%ecx, %ecx
2:	cmpb	$0, (%rdi,%rcx)
	je	3f
	incl	%ecx
	jmp	2b
3:	leal	27(%rcx), %edx                     /* 19 + nume + 0, rotunjit la 8 */
	andl	$-8, %edx
	movq	%r14, %r8
	subq	%rbx, %r8
	cmpq	%r8, %rdx
	ja	7f
	leaq	(%r13,%rbx), %rdi
	leal	20(%rcx), %r9d
4:	cmpl	%edx, %r9d
	jae	5f
	movb	$0, (%rdi,%r9)
	incl	%r9d
	jmp	4b
5:	leal	1000(%rbp), %r9d
	movq	%r9, 0(%rdi)                       /* d_ino */
	leal	1(%rbp), %r9d
	movq	%r9, 8(%rdi)                       /* d_off */
	movw	%dx, 16(%rdi)                      /* d_reclen */
	movb	$8, 18(%rdi)                       /* DT_REG */
	testl	$1, %eax
	jz	6f
	movb	$4, 18(%rdi)                       /* DT_DIR */
6:	incl	%ebp
	addq	%rdx, %rbx
	jmp	1b
7:	testq	%rbx, %rbx
	jnz	8f
	RET -22
8:	leaq	p7_dr_k(%rip), %rcx
	movl	%ebp, (%rcx,%r12,4)
	movq	%rbx, %rax
	jmp	p7_ret
97:	RET -9
98:	RET -14


/* ==== PUNTEA 11: vfork + execve + wait4 (un shell porneste programe), fara sa copiem memoria ====
   vfork: programul continua ca "copil" in aceeasi sarcina si aceeasi memorie (ca vfork-ul adevarat); registrele lui de la
   vfork si tabelul de nume (dup) se pastreaza. Ce inchide copilul nu se inchide de-adevaratelea (doar in tabelul lui).
   execve in copil: pornim programul nou (Elf3, cu argv si env), ii dam fd-urile 0, 1, 2 asa cum le vede copilul (tevi,
   fisiere), apoi "parintele" se intoarce din vfork cu pid-ul lui. _exit in copil: parintele se intoarce la fel.
   wait4: asteapta un copil (codul vine din exit_group, sau 11 = a cazut). */

h_vfork:
	xorl	%ebp, %ebp
p7_vf_intra:                               /* rbp = stiva noua a copilului (clone cu CLONE_VFORK), 0 = aceeasi */
	leaq	p7_vf_on(%rip), %rax
	cmpb	$0, (%rax,%r15)
	jne	96f
	movb	$1, (%rax,%r15)
	movq	%r15, %rdi
	shlq	$7, %rdi
	leaq	p7_vf_r(%rip), %rax
	addq	%rax, %rdi
	xorl	%ecx, %ecx
1:	leaq	p7_vf_loc(%rip), %rax              /* registrele programului, din cadrul syscall-ului */
	movl	(%rax,%rcx,4), %eax
	movq	(%rsp,%rax), %rdx
	movq	%rdx, (%rdi,%rcx,8)
	incl	%ecx
	cmpl	$15, %ecx
	jb	1b
	movq	%r15, %rdi                         /* tabelul de nume (dup) al parintelui */
	shlq	$7, %rdi
	leaq	p7_vf_al(%rip), %rax
	addq	%rax, %rdi
	movq	%r15, %rsi
	shlq	$6, %rsi
	leaq	p7_al_de(%rip), %rax
	addq	%rax, %rsi
	movl	$64, %ecx
	rep movsb
	movq	%r15, %rsi
	shlq	$6, %rsi
	leaq	p7_al_la(%rip), %rax
	addq	%rax, %rsi
	movl	$64, %ecx
	rep movsb
	leaq	p7_vf_noi(%rip), %rax
	movl	$0, (%rax,%r15,4)
	testq	%rbp, %rbp
	jz	2f
	movq	%rbp, 712(%rsp)                    /* copilul pe stiva lui */
2:	RET 0
96:	RET -11

p7_vf_inapoi:                              /* rax = ce primeste parintele din vfork */
	movq	%rax, %rbx
	leaq	p7_vf_noi(%rip), %rax              /* fisierele deschise de copil si nedate mai departe: se inchid */
	movl	(%rax,%r15,4), %r12d
	movl	$0, (%rax,%r15,4)
	xorl	%r13d, %r13d
1:	btl	%r13d, %r12d
	jnc	2f
	leal	3(%r13), %edi
	T 4
2:	incl	%r13d
	cmpl	$32, %r13d
	jb	1b
	movq	%r15, %rsi                         /* tabelul de nume al parintelui, inapoi */
	shlq	$7, %rsi
	leaq	p7_vf_al(%rip), %rax
	addq	%rax, %rsi
	movq	%r15, %rdi
	shlq	$6, %rdi
	leaq	p7_al_de(%rip), %rax
	addq	%rax, %rdi
	movl	$64, %ecx
	rep movsb
	movq	%r15, %rdi
	shlq	$6, %rdi
	leaq	p7_al_la(%rip), %rax
	addq	%rax, %rdi
	movl	$64, %ecx
	rep movsb
	movq	%r15, %rsi                         /* registrele de la vfork, in cadrul syscall-ului de acum */
	shlq	$7, %rsi
	leaq	p7_vf_r(%rip), %rax
	addq	%rax, %rsi
	xorl	%ecx, %ecx
3:	leaq	p7_vf_loc(%rip), %rax
	movl	(%rax,%rcx,4), %eax
	movq	(%rsi,%rcx,8), %rdx
	movq	%rdx, (%rsp,%rax)
	incl	%ecx
	cmpl	$15, %ecx
	jb	3b
	leaq	p7_vf_on(%rip), %rax
	movb	$0, (%rax,%r15)
	movq	%rbx, %rax
	jmp	p7_ret

p7_cop_nou:                                /* -> rax = un loc liber in tabelul copiilor, -1 */
	leaq	p7_cop_t(%rip), %rcx
	xorl	%eax, %eax
1:	cmpl	$-1, (%rcx,%rax,4)
	je	9f
	incl	%eax
	cmpl	$32, %eax
	jb	1b
	movq	$-1, %rax
9:	ret

p7_ex_pune:                                /* siruri din program (rsi = tabel de pointeri) la p7_exb + rdx -> eax = cate */
	xorl	%eax, %eax
	testq	%rsi, %rsi
	jz	9f
	leaq	p7_exb(%rip), %rdi
	movabsq	$BAZA, %r10
	movabsq	$BAZA+0x80000000, %r11
1:	cmpq	%r10, %rsi
	jb	9f
	cmpq	%r11, %rsi
	jae	9f
	movq	(%rsi), %r8
	testq	%r8, %r8
	jz	9f
	cmpq	%r10, %r8
	jb	9f
	cmpq	%r11, %r8
	jae	9f
	movq	%rdx, %r9
2:	cmpq	$1690, %rdx
	jae	8f
	movb	(%r8), %cl
	movb	%cl, (%rdi,%rdx)
	incq	%rdx
	incq	%r8
	testb	%cl, %cl
	jnz	2b
	incl	%eax
	addq	$8, %rsi
	jmp	1b
8:	movq	%r9, %rdx
9:	ret

h_execve:                                  /* (cale, argv, envp) */
	leaq	p7_vf_on(%rip), %rax
	cmpb	$0, (%rax,%r15)
	je	95f                                /* fara vfork: inca nu */
	movq	%r12, %rdi
	call	p7_info
	testq	%rax, %rax
	js	97f
	testl	$1, %eax
	jnz	94f
	xorl	%edx, %edx
	movq	%r13, %rsi
	call	p7_ex_pune
	movl	%eax, %ebx                         /* argc */
	movq	%r14, %rsi
	call	p7_ex_pune
	movq	%rdx, %rbp                         /* cati octeti */
	testl	%ebx, %ebx
	jz	93f
	call	"Plan3.Lacat"                      /* programul nou nu porneste pana nu are fd-urile */
	leaq	p7_exb(%rip), %rdi
	movl	%ebp, %esi
	movl	%ebx, %edx
	call	"Elf3.Argumente"
	movl	$7, %edi
	movq	%r12, %rsi
	T 14
	testq	%rax, %rax
	js	90f
	movq	%rax, %r14                         /* sarcina noua */
	xorl	%edi, %edi                         /* daca era o zana Toor7, argumentele nu le-a luat: le stergem */
	xorl	%esi, %esi
	xorl	%edx, %edx
	call	"Elf3.Argumente"
	xorl	%r13d, %r13d                       /* fd-urile 0, 1, 2 asa cum le vede copilul */
3:	movl	%r13d, %edi
	call	p7_fdt
	movslq	%eax, %rbp
	cmpq	%r13, %rbp
	je	6f
	testq	%rbp, %rbp
	js	6f
	leaq	-300(%rbp), %rax                   /* teava: capatul il tine si programul nou */
	cmpq	$32, %rax
	jae	4f
	movq	%rax, %rdi
	shrq	$1, %rdi
	movl	%eax, %esi
	andl	$1, %esi
	movl	%r14d, %edx
	call	"Teava8.Da"
	jmp	5f
4:	cmpq	$3, %rbp
	jb	5f
	cmpq	$35, %rbp
	jae	6f
	movl	%ebp, %edi                         /* fisier: trece la programul nou */
	movl	%r14d, %esi
	call	"Apel7.Da"
	leal	-3(%rbp), %ecx
	leaq	p7_vf_noi(%rip), %rax
	btrl	%ecx, (%rax,%r15,4)
5:	movq	%r15, %rbx                         /* numele k -> fd, in tabelul programului nou */
	movq	%r14, %r15
	movl	%r13d, %edi
	movl	%ebp, %esi
	call	p7_al_pune
	movq	%rbx, %r15
6:	incl	%r13d
	cmpl	$3, %r13d
	jb	3b
	call	p7_cop_nou
	testq	%rax, %rax
	js	7f
	leaq	p7_cop_t(%rip), %rcx
	movl	%r14d, (%rcx,%rax,4)
	leaq	p7_cop_p(%rip), %rcx
	movl	%r15d, (%rcx,%rax,4)
	leaq	p7_cop_g(%rip), %rcx
	movl	$0, (%rcx,%rax,4)
	leaq	p7_cop_s(%rip), %rcx
	movl	$0, (%rcx,%rax,4)
7:	call	"Plan3.Deschide"
	leaq	1(%r14), %rax
	jmp	p7_vf_inapoi
90:	movq	%rax, %rbx                         /* Elf3: -1 nu exista, -4 fara memorie / sarcini, altfel nu e un ELF bun */
	call	"Plan3.Deschide"
	cmpq	$-1, %rbx
	je	97f
	cmpq	$-4, %rbx
	je	92f
	RET -8
92:	RET -12
93:	RET -22
94:	RET -13
95:	RET -38
97:	RET -2

p7_vf_iesire:                              /* _exit in copil (inainte de execve): parintele primeste un pid "terminat" */
	call	p7_cop_nou
	testq	%rax, %rax
	js	1f
	leaq	p7_cop_t(%rip), %rcx
	leal	100(%rax), %edx
	movl	%edx, (%rcx,%rax,4)
	leaq	p7_cop_p(%rip), %rcx
	movl	%r15d, (%rcx,%rax,4)
	leaq	p7_cop_g(%rip), %rcx
	movl	$1, (%rcx,%rax,4)
	movl	%r12d, %edx
	andl	$0xff, %edx
	shll	$8, %edx
	leaq	p7_cop_s(%rip), %rcx
	movl	%edx, (%rcx,%rax,4)
	leaq	101(%rax), %rax
	jmp	p7_vf_inapoi
1:	movq	$-11, %rax
	jmp	p7_vf_inapoi

h_wait4:                                   /* (pid, status, optiuni, rusage) */
1:	xorl	%ebx, %ebx                         /* am copii? */
	movq	$-1, %rbp                          /* unul terminat */
	xorl	%ecx, %ecx
2:	leaq	p7_cop_t(%rip), %rax
	movl	(%rax,%rcx,4), %edx
	cmpl	$-1, %edx
	je	4f
	leaq	p7_cop_p(%rip), %rax
	cmpl	%r15d, (%rax,%rcx,4)
	jne	4f
	testl	%r12d, %r12d
	jle	3f
	leal	1(%rdx), %eax
	cmpl	%r12d, %eax
	jne	4f
3:	movl	$1, %ebx
	leaq	p7_cop_g(%rip), %rax
	cmpl	$0, (%rax,%rcx,4)
	je	4f
	movq	%rcx, %rbp
	jmp	5f
4:	incl	%ecx
	cmpl	$32, %ecx
	jb	2b
	testl	%ebx, %ebx
	jz	98f
	testl	$1, %r14d                          /* WNOHANG */
	jnz	97f
	movl	$5, %edi
	call	p7_dormi
	jmp	1b
5:	testq	%r13, %r13
	jz	6f
	movq	%r13, %rdi
	movl	$4, %esi
	call	p7_bun
	jc	6f
	leaq	p7_cop_s(%rip), %rax
	movl	(%rax,%rbp,4), %eax
	movl	%eax, (%r13)
6:	leaq	p7_cop_t(%rip), %rax
	movl	(%rax,%rbp,4), %edx
	movl	$-1, (%rax,%rbp,4)
	leal	1(%rdx), %eax
	jmp	p7_ret
97:	RET 0
98:	RET -10

p7_cop_curata:                             /* edi = sarcina terminata: copilul ei e "gata"; copiii ei (daca e lider) se uita */
	leaq	p7_sig(%rip), %rax                 /* oprit cu Ctrl+C: starea = semnalul */
	movzbl	(%rax,%rdi), %r8d
	testl	%r8d, %r8d
	jz	7f
	movb	$0, (%rax,%rdi)
	jmp	2f
7:
	leaq	p7_codok(%rip), %rax
	movl	$0x0B, %r8d                        /* a cazut (SIGSEGV) */
	cmpb	$0, (%rax,%rdi)
	je	1f
	leaq	p7_cod(%rip), %rax
	movl	(%rax,%rdi,4), %r8d
	shll	$8, %r8d
1:	leaq	p7_fel(%rip), %rax
	cmpb	$0, (%rax,%rdi)
	jne	2f
	leaq	p7_codok(%rip), %rax
	cmpb	$0, (%rax,%rdi)
	jne	2f
	xorl	%r8d, %r8d                         /* o zana Toor7: 0 */
2:	leaq	p7_codok(%rip), %rax
	movb	$0, (%rax,%rdi)
	xorl	%ecx, %ecx
3:	leaq	p7_cop_t(%rip), %rax
	cmpl	%edi, (%rax,%rcx,4)
	jne	4f
	leaq	p7_cop_g(%rip), %rdx
	cmpl	$0, (%rdx,%rcx,4)
	jne	4f
	movl	$1, (%rdx,%rcx,4)
	leaq	p7_cop_s(%rip), %rdx
	movl	%r8d, (%rdx,%rcx,4)
4:	leaq	p7_cop_p(%rip), %rax
	cmpl	%edi, (%rax,%rcx,4)
	jne	5f
	leaq	p7_cop_t(%rip), %rax
	movl	$-1, (%rax,%rcx,4)
	leaq	p7_cop_p(%rip), %rax
	movl	$-1, (%rax,%rcx,4)
5:	incl	%ecx
	cmpl	$32, %ecx
	jb	3b
	ret

	.section .rodata
	.align	4
p7_vf_loc:                                 /* unde sunt registrele programului in cadrul syscall-ului: rip rflags rsp rdi rsi rdx r10 r8 r9 r15 r14 r13 r12 rbp rbx */
	.long	704, 696, 712, 688, 680, 672, 664, 656, 648, 72, 80, 88, 96, 104, 112
	.align	8
p7_fdarg:                                  /* 1 = a1 e un fd (se traduce prin tabelul dup) */
	.byte	1,1,0,0,0,1,0,0,1,0,0,0,0,0,0,0,1,1,1,1,1,0,0,0,0,0,0,0,0,0,0,0,1,1,0,0,0,0,0,0
	.byte	0,0,1,0,1,1,1,1,1,1,0,1,1,0,1,1,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,1,0,1,1,0,1,0,0
	.byte	0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	.byte	0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	.byte	0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	.byte	0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,1,0,0,0,0,0,0,0,0,0,0,0,0,0,0,1,1,0,0,0,0,0,0
	.byte	0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,1,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	.byte	0,1,0,0,0,0,0,0,0,0,0,0,1,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	.byte	0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	.byte	0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	.byte	0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
	.align	8
p7_tab:
	.quad	h_read
	.quad	h_write
	.quad	h_open
	.quad	h_close
	.quad	h_stat
	.quad	h_fstat
	.quad	h_stat
	.quad	h_poll
	.quad	h_lseek
	.quad	h_mmap
	.quad	h_zero
	.quad	h_zero
	.quad	h_brk
	.quad	h_zero
	.quad	h_zero
	.quad	h_nosys
	.quad	h_ioctl
	.quad	h_pread
	.quad	h_nosys
	.quad	h_readv
	.quad	h_writev
	.quad	h_access
	.quad	h_pipe
	.quad	h_select
	.quad	h_yield
	.quad	h_enomem
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_zero
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_dup
	.quad	h_dup2
	.quad	h_nosys
	.quad	h_nanosleep
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_getpid
	.quad	h_nosys
	.quad	h_socket
	.quad	h_connect
	.quad	h_nosys
	.quad	h_sendto
	.quad	h_recvfrom
	.quad	h_sendmsg
	.quad	h_recvmsg
	.quad	h_zero
	.quad	h_bind
	.quad	h_nosys
	.quad	h_sockname
	.quad	h_sockname
	.quad	h_nosys
	.quad	h_zero
	.quad	h_zero
	.quad	h_clone
	.quad	h_nosys
	.quad	h_vfork
	.quad	h_execve
	.quad	h_exit
	.quad	h_wait4
	.quad	h_zero
	.quad	h_uname
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_fcntl
	.quad	h_nosys
	.quad	h_zero
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_getcwd
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_mkdir
	.quad	h_rmdir
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_unlink
	.quad	h_nosys
	.quad	h_readlink
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_umask
	.quad	h_gettimeofday
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_zeroid
	.quad	h_nosys
	.quad	h_zeroid
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_zeroid
	.quad	h_zeroid
	.quad	h_nosys
	.quad	h_getpid
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_zero
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_zero
	.quad	h_arch_prctl
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_gettid
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_zero
	.quad	h_time
	.quad	h_futex
	.quad	h_nosys
	.quad	h_affinity
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_epoll_create
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_getdents64
	.quad	h_settid
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_clock_gettime
	.quad	h_nosys
	.quad	h_clock_nanosleep
	.quad	h_exit_group
	.quad	h_epoll_wait
	.quad	h_epoll_ctl
	.quad	h_zero
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_openat
	.quad	h_mkdirat
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_newfstatat
	.quad	h_unlinkat
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_readlink
	.quad	h_nosys
	.quad	h_faccessat
	.quad	h_pselect
	.quad	h_ppoll
	.quad	h_nosys
	.quad	h_zero
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_epoll_wait
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_eventfd
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_eventfd2
	.quad	h_epoll_create
	.quad	h_dup3
	.quad	h_pipe2
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_getrandom
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_nosys
	.quad	h_faccessat
s_p7_nu:	.asciz	"puntea15: apelul Linux %d nu e inca\n"
	.align	8
p7_uts:                                    /* struct utsname: 6 x 65 */
	.ascii	"Toor7"
	.fill	60, 1, 0
	.ascii	"toor7"
	.fill	60, 1, 0
	.ascii	"7.69-cub"
	.fill	57, 1, 0
	.ascii	"Toor7 (Oberon + assembly), puntea15"
	.fill	30, 1, 0
	.ascii	"x86_64"
	.fill	59, 1, 0
	.fill	65, 1, 0

	.data
	.align	4
p7_sk_zana:	.fill	16, 4, -1                  /* soclurile Linux: sarcina care il are (-1 = liber) */
p7_sk_cel:	.fill	16, 4, -1                  /* celula cubului (-1 = inca neconectat) */
p7_sk_fel:	.fill	16, 4, 0                   /* 1 TCP, 2 de nume (UDP -> Dns8) */
p7_sk_nb:	.fill	16, 4, 0                   /* SOCK_NONBLOCK */
p7_sa:	.fill	16 * 16, 1, 0                  /* adresa la care a trimis soclul de nume */
p7_ev_g:	.fill	16, 4, -1
p7_ev_nb:	.fill	16, 4, 0
p7_ev_sem:	.fill	16, 4, 0
p7_tv_nb:	.fill	32, 4, 0
p7_ep_g:	.fill	8, 4, -1
p7_ep_fd:	.fill	8 * 32, 4, -1
p7_ep_ev:	.fill	8 * 32, 4, 0
p7_al_de:	.fill	64 * 16, 4, -1             /* dup: numele (al programului), -1 = liber */
p7_al_la:	.fill	64 * 16, 4, -1             /* ... si fd-ul adevarat la care duce (-2 = inchis, tinut pentru alte nume) */
p7_dr_g:	.fill	16, 4, -1                  /* dosare deschise (fd 600..615): grupul */
p7_dr_k:	.fill	16, 4, 0                   /* al catelea nume urmeaza */
p7_cop_t:	.fill	32, 4, -1                  /* copiii (execve): sarcina (100+ = a iesit inainte de execve), -1 = liber */
p7_cop_p:	.fill	32, 4, -1                  /* ... parintele (grupul) */
p7_cop_g:	.fill	32, 4, 0                   /* ... s-a terminat */
p7_cop_s:	.fill	32, 4, 0                   /* ... starea pentru wait4 */
	.bss
	.align	8
p7_brk:	.skip	64 * 8
p7_brk0:	.skip	64 * 8
p7_mtop:	.skip	64 * 8
p7_scr:	.skip	64 * 8
p7_fs:	.skip	64 * 8
p7_ep:	.skip	8
p7_spuse:	.skip	4
p7_fel:	.skip	64
p7_lider:	.skip	64
p7_fir:	.skip	64
	.align	8
p7_ctid:	.skip	64 * 8
p7_u:	.skip	64
p7_ev_c:	.skip	16 * 8
p7_ep_da:	.skip	8 * 32 * 8
p7_sel:	.skip	64 * 256
p7_dr_cale:	.skip	16 * 256                 /* calea fiecarui dosar deschis */
p7_vf_r:	.skip	64 * 128                 /* vfork: registrele parintelui */
p7_vf_al:	.skip	64 * 128                 /* vfork: tabelul lui de nume (dup) */
p7_vf_noi:	.skip	64 * 4                   /* vfork: fisierele deschise de copil (bitul fd - 3) */
p7_cod:	.skip	64 * 4                       /* codul de iesire */
p7_exb:	.skip	1700                         /* argv + env pentru execve */
p7_vf_on:	.skip	64
p7_codok:	.skip	64
p7_kb_buf:	.skip	512                      /* randul de la tastatura */
p7_kb_r:	.skip	4
p7_kb_n:	.skip	4
p7_kb_astept:	.skip	1
p7_pr:	.skip	128                          /* randul neterminat de pe ecran (prompt-ul) */
p7_pr_n:	.skip	4
p7_sig:	.skip	64                           /* semnalul cu care a fost oprita sarcina (Ctrl+C = 2) */
p7_kb_eof:	.skip	1
p7_oricand:	.skip	1
	.text

/* ---- Nucleu43.Creeaza2(k, intrare, stiva, adrNume, cuanta): ca Nucleu36.Creeaza, dar rsp = 512 GB + stiva ---- */
	.globl	"Nucleu43.Creeaza2"
"Nucleu43.Creeaza2":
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
	movq	$0, 40(%r9)                        /* rdi = 0 */
	movq	$0, 48(%r9)                        /* rsi = 0 */
	movabsq	$BAZA, %rax
	pushq	$-1                                /* loc */
	pushq	%r9                                /* u */
	pushq	%r15                               /* cuanta */
	pushq	%r14                               /* nume */
	movl	%r12d, %edi
	addq	%rax, %rdi                         /* rip */
	movl	$0x23, %esi
	movl	$0x1B, %edx
	movl	%r13d, %ecx
	addq	%rax, %rcx                         /* rsp: stiva de pornire a lui Linux (argc) */
	xorl	%r8d, %r8d
	xorl	%r9d, %r9d
	call	creeaza49
	addq	$32, %rsp
	testl	%eax, %eax
	js	9f
	leaq	folosit49(%rip), %rcx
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
