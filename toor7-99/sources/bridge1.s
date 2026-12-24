/* bridge1.s - the BRIDGE (English edition of puntea16.s, 15 dec 2026): Linux programs on Toor7.
   Pion: "we must be compatible with almost everything that exists. I was thinking of a program in assembly to
   handle it. In the end all programs are 1 and 0".
   A Linux static-pie ELF (Elf4) is marked "speaks Linux". When it does a syscall, sys21_entry calls p7_enter
   instead of sys21_c: the bridge looks in the table of 335 Linux calls and translates each one into Toor7
   calls, through the same sys21_c (so the same checks of the program memory):
     read write open openat close readv writev fstat stat newfstatat -> the files on the stick, the screen, the
   keyboard (1-4)
     brk mmap(anonymous) munmap mprotect -> the program memory, here (brk goes up, mmap goes down)
     clock_gettime gettimeofday time nanosleep -> time(5), sleep(6) and the board clock (Call1.Epoch)
     socket connect read/write/sendto/recvfrom/close on sockets -> THE CELLS OF THE CUBE (call 13): a Linux
   socket becomes a cell of layer z = 5; connecting is done to "a.b.c.d:port"
     arch_prctl(SET_FS) getrandom uname getcwd futex set_tid_address ... -> answered here
   NAMES (DNS): a UDP socket (SOCK_DGRAM) is a "name" socket: what the program sends to port 53 goes to Dns9
   (Oberon), which asks a cell of the cube and writes the DNS answer; recvfrom gives it back with the address of
   the "server" it sent to. So getaddrinfo/gethostbyname from musl or glibc work without real UDP.
   THREADS: clone(CLONE_VM | CLONE_THREAD ...) makes a new task in the same memory (the same page tables), with
   its own stack and FS (TLS) and all the parent's registers (as Go and other languages want); the heap, the
   sockets and the scratch area belong to the group (the leader). futex WAIT sleeps while the value has not
   changed; when a thread exits its ctid becomes 0 (pthread_join); exit_group stops the whole group; the
   cleaning does not free the memory when a thread exits (p7_clean, from KSched.Clean). gettid = the thread,
   getpid = the leader.
   EVENT LOOPS: pipes, eventfd, epoll and select. A single "is it ready?" measure (p7_done) for any fd: file,
   screen, TCP socket (cell), name socket, pipe (Pipe1, Oberon), eventfd; poll, ppoll, epoll_wait and select use
   it. fds: 0..34 Toor7 files, 200..215 sockets, 300..331 pipes (300 + 2p read, 301 + 2p write), 400..415
   eventfd, 500..507 epoll, 600..615 directories. epoll is "level-triggered" (EPOLLET changes nothing).
   FILES AND DIRECTORIES as in Linux: "/" is the root of the stick, the current directory is /PIXIPOGO until chdir
   (every program has its own, and gives it to those it starts), rename, rmdir and writing at the end of a file work,
   "." and ".." work - the kernel does them (Call1, call 14). stat/lstat/fstat/newfstatat give the size and the
   kind (file/directory); open on a directory gives an fd 600..615 from which getdents64 takes the names
   (opendir/readdir, ls); lseek and pread on files opened for reading; access, mkdir, unlink; ftruncate answered
   with 0.
   DUP: dup, dup2, dup3, fcntl(F_DUPFD): a table of names per group (16): a name leads to the real fd; every
   call with an fd (the p7_fdarg table) translates it on entry, and so do poll/select/epoll. close on a name
   removes only the name; the real fd is closed when nothing leads to it any more. So dup2(pipe, 1) works: what
   the program writes to the screen goes into the pipe. F_GETFL/F_SETFL: O_NONBLOCK on sockets, pipes, eventfd.
   VFORK, EXECVE, WAIT4: a Linux program (a shell) starts other programs, links them with pipes and files (fd 0,
   1, 2) and waits for them - without fork, without copying memory (as Linux does for processors without an
   MMU). The child after vfork runs in the same task until execve or _exit, then the parent continues where it
   left off. A pipe can be held by several programs. The default environment has PATH=/PIXIPOGO.
   THE CONSOLE: fd 0 of a Linux program reads the lines typed on the kernel panel (Kernel1 gives them through
   KConsole.Give, with Enter at the end); while it waits, the kernel shows "$ " and the line. ioctl on 0, 1, 2
   (when they are not pipes or files): it is a terminal (TCGETS, TCSETS, TIOCGWINSZ 100 x 30, TIOCGPGRP) - so a
   shell knows it is interactive and writes the prompt. The last unfinished line written to the screen (the
   prompt) is remembered and shown next to what you type; Ctrl+D = end (read gives 0); Ctrl+C = Interrupt: the
   programs started (the children in the table) stop, wait4 gives them state 2 (SIGINT). exit_group tells the
   kernel code 0: the real code is kept by the bridge (wait4, the shell shows it with $?), so the terminal does
   not fill with "ended with code N" after every command.
   TOOR7 FAIRIES IN THE SHELL: a native Toor7 program (Oberon with rtu1, Toor7 calls, not Linux) started by the
   shell gets fds 0, 1, 2 like a Linux program: write(1) / read(0) go to the pipe or file prepared by the shell
   ("NATIVE.ELF | wc", "NATIVE.ELF > A.TXT"); exit(code) reaches wait4. The bridge does not make it Linux: its
   other calls go straight to the kernel, as before. When it ends, its pipes are freed (Pipe1.ForgetGroup) and
   its name table is cleared. The arguments from execve do not stay for the next one.
   What it does not know: -ENOSYS, and a line on the serial port ("bridge1: Linux call N not there yet"). Not
   yet: fork with copying, signals, mmap of files.
   History: puntea7 .. puntea16, 14.12.2026. Pion & Claude, 14.12.2026 / 15.12.2026 */

	.text
	.globl	p7_enter, "KLinux.Linux", "KLinux.init", p7_fs_switch

"KLinux.init":
	ret

/* ---- KLinux.Linux(id, heap, top): heap < 0 = the task does not speak Linux ---- */
"KLinux.Linux":
	cmpl	$64, %edi
	jae	9f
	movslq	%edi, %rdi
	leaq	p7_kind(%rip), %rax
	testl	%esi, %esi
	js	8f
	movb	$1, (%rax,%rdi)
	movb	$1, p7_anytime(%rip)
	leaq	p7_vf_on(%rip), %rax
	movb	$0, (%rax,%rdi)
	leaq	p7_kind(%rip), %rax
	leaq	p7_leader(%rip), %rax
	movb	%dil, (%rax,%rdi)
	leaq	p7_thread(%rip), %rax
	movb	$0, (%rax,%rdi)
	leaq	p7_ctid(%rip), %rax
	movq	$0, (%rax,%rdi,8)
	movabsq	$BASE, %rcx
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
	addq	$0x100000-8192+3072, %rax          /* the scratch area: in the page of the start stack (Elf4) */
	leaq	p7_scr(%rip), %r8
	movq	%rax, (%r8,%rdi,8)
	leaq	p7_fs(%rip), %r8
	movq	$0, (%r8,%rdi,8)
	xorl	%ecx, %ecx                         /* the sockets left from an old task with the same id */
	leaq	p7_sk_fairy(%rip), %r8
1:	cmpl	%edi, (%r8,%rcx,4)
	jne	2f
	movl	$-1, (%r8,%rcx,4)
2:	incl	%ecx
	cmpl	$16, %ecx
	jb	1b
	movq	%rdi, %r8                          /* the dup names and directories left from an old task */
	shlq	$6, %r8
	leaq	p7_al_from(%rip), %rdx
	addq	%r8, %rdx
	leaq	p7_al_to(%rip), %r9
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
	movq	%rdi, %r8                          /* a Toor7 fairy: the name table empty */
	shlq	$6, %r8
	leaq	p7_al_from(%rip), %rdx
	addq	%r8, %rdx
	leaq	p7_al_to(%rip), %r9
	addq	%r8, %r9
	xorl	%ecx, %ecx
83:	movl	$-1, (%rdx,%rcx,4)
	movl	$-1, (%r9,%rcx,4)
	incl	%ecx
	cmpl	$16, %ecx
	jb	83b
9:	ret

/* ---- at every task switch (tim19): the FS of the Linux program that continues ---- */
p7_fs_switch:
	cmpb	$0, p7_anytime(%rip)
	je	9f
	call	"Sched1.Current"
	cmpl	$64, %eax
	jae	9f
	movslq	%eax, %rax
	leaq	p7_kind(%rip), %rcx
	cmpb	$0, (%rcx,%rax)
	je	9f
	leaq	p7_fs(%rip), %rcx
	movq	(%rcx,%rax,8), %rax
	movq	%rax, %rdx
	shrq	$32, %rdx
	movl	$0xC0000100, %ecx
	wrmsr
9:	ret

/* ---- the entry: (a1 rdi, a2 rsi, a3 rdx, a4 rcx, a5 r8, nr r9) ---- */
p7_enter:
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
	movq	648(%rsp), %rax                    /* the 6th argument (the program's r9, kept by sys21_entry) */
	movq	%rax, 48(%rsp)
	cmpb	$0, p7_anytime(%rip)
	je	p7_toor7
	call	"Sched1.Current"
	cmpl	$64, %eax
	jae	p7_toor7
	movslq	%eax, %r15                         /* the task (the thread) */
	leaq	p7_kind(%rip), %rcx
	cmpb	$0, (%rcx,%r15)
	je	p7_native
	movq	%r15, 56(%rsp)                     /* the thread; r15 = the group leader (heap, sockets) */
	leaq	p7_leader(%rip), %rcx
	movzbl	(%rcx,%r15), %r15d
	movq	0(%rsp), %r12                      /* a1 */
	movq	8(%rsp), %r13                      /* a2 */
	movq	16(%rsp), %r14                     /* a3 */
	movq	24(%rsp), %rbx                     /* a4 */
	movq	32(%rsp), %rbp                     /* a5 */
	movq	40(%rsp), %rax                     /* the Linux number */
	cmpq	$440, %rax
	jae	h_nosys
	leaq	p7_fdarg(%rip), %rcx               /* the calls with an fd in a1: the names made by dup -> the real fd */
	cmpb	$0, (%rcx,%rax)
	je	1f
	movl	%r12d, %edi
	call	p7_fdt
	movslq	%eax, %r12
	movq	40(%rsp), %rax
1:	leaq	p7_tab(%rip), %rcx
	jmp	*(%rcx,%rax,8)
p7_native:                                  /* a Toor7 fairy (r15 = it): fd 0, 1, 2 through the name table, the exit code */
	movq	40(%rsp), %rax
	testq	%rax, %rax
	jnz	1f
	movl	0(%rsp), %ecx                      /* exit(code): we remember it for wait4 */
	andl	$0xff, %ecx
	leaq	p7_code(%rip), %rdx
	movl	%ecx, (%rdx,%r15,4)
	leaq	p7_codok(%rip), %rdx
	movb	$1, (%rdx,%r15)
	jmp	p7_toor7
1:	cmpq	$2, %rax                           /* write(h, ...) / read(h, ...) with h = 0, 1, 2 */
	ja	p7_toor7
	movl	0(%rsp), %edi
	cmpl	$3, %edi
	jae	p7_toor7
	call	p7_al_find
	testq	%rax, %rax
	js	p7_toor7                           /* no name: the screen / the keyboard, as before */
	call	p7_al_slot
	movslq	(%r9), %r12
	testq	%r12, %r12
	js	8f
	leaq	-300(%r12), %rax
	cmpq	$32, %rax
	jb	2f
	movq	%r12, 0(%rsp)                      /* a file (or another fd 0..2): the kernel, with the real handle */
	jmp	p7_toor7
2:	movq	%r12, %rdi                         /* a pipe */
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
p7_toor7:                                  /* a Toor7 fairy: as before */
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

	.macro	T nr                           /* a Toor7 call: the arguments in rdi rsi rdx rcx r8 */
	movl	$\nr, %r9d
	call	sys21_c
	.endm

	.macro	RET v
	movq	$\v, %rax
	jmp	p7_ret
	.endm

/* ---- helpers that are called (call): they keep rbx rbp r12-r15 ---- */
p7_sleep:                                  /* (ms in edi) */
	T 6
	ret

p7_good:                                    /* rdi = the address, rsi = the length: CF = 0 if it is inside the 2 GB program */
	movabsq	$BASE, %rax
	cmpq	%rax, %rdi
	jb	8f
	movabsq	$BASE+0x80000000, %rax
	movq	%rdi, %rcx
	addq	%rsi, %rcx
	jc	8f
	cmpq	%rax, %rcx
	ja	8f
	clc
	ret
8:	stc
	ret

p7_slot:                                   /* edi = fd -> rax = the socket slot (0..15) or -1 */
	movl	%edi, %eax
	subl	$200, %eax
	cmpl	$16, %eax
	jae	8f
	leaq	p7_sk_fairy(%rip), %rcx
	cmpl	%r15d, (%rcx,%rax,4)
	jne	8f
	ret
8:	movq	$-1, %rax
	ret

p7_rd:                                     /* (fd rdi, buf rsi, n rdx) -> rax: a read that waits */
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	pushq	%r14
	pushq	%rbp
	movq	%rdi, %r12
	movq	%rsi, %r13
	movq	%rdx, %r14
	call	p7_other_rd
	cmpq	$-1000, %rax
	jne	9f
	movq	%r12, %rdi
	call	p7_slot
	testq	%rax, %rax
	jns	5f
	testq	%r12, %r12                         /* the keyboard = the line typed in the kernel console */
	jz	20f
1:	movq	%r12, %rdi                         /* a file or the keyboard */
	movq	%r13, %rsi
	movq	%r14, %rdx
	T 2
	testq	%rax, %rax
	js	7f
	jnz	9f
	testq	%r12, %r12                         /* the keyboard is empty: we wait, like Linux */
	jnz	9f
	testq	%r14, %r14
	jz	9f
	movl	$10, %edi
	call	p7_sleep
	jmp	1b
20:	xorl	%eax, %eax
	testq	%r14, %r14
	jz	9f
	movq	%r13, %rdi
	movq	%r14, %rsi
	call	p7_good
	jc	7f
21:	cmpb	$0, p7_kb_eof(%rip)                /* Ctrl+D */
	je	24f
	movb	$0, p7_kb_eof(%rip)
	movb	$0, p7_kb_wait(%rip)
	xorl	%eax, %eax
	jmp	9f
24:	movl	p7_kb_r(%rip), %eax
	movl	p7_kb_n(%rip), %ecx
	cmpl	%ecx, %eax
	jb	22f
	movb	$1, p7_kb_wait(%rip)             /* the kernel shows "$ " and gives us the line on Enter */
	movl	$10, %edi
	call	p7_sleep
	jmp	21b
22:	movb	$0, p7_kb_wait(%rip)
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
5:	leaq	p7_sk_kind(%rip), %rcx
	cmpl	$2, (%rcx,%rax,4)
	jne	51f
	movq	%rax, %rbx                         /* a name socket: the answer of Dns9 */
	movl	$2000, %ebp
52:	movq	%r13, %rdi
	movq	%r14, %rsi
	call	p7_good
	jc	7f
	movl	%ebx, %edi
	movq	%r13, %rsi
	movabsq	$BASE, %rax
	subq	%rax, %rsi
	movl	%r14d, %edx
	movl	%r15d, %ecx
	call	"Dns9.Receive"
	movslq	%eax, %rax
	cmpq	$-11, %rax
	jne	9f
	leaq	p7_sk_nb(%rip), %rcx
	cmpl	$0, (%rcx,%rbx,4)
	jne	9f
	decl	%ebp
	jz	9f
	movl	$5, %edi
	call	p7_sleep
	jmp	52b
51:	leaq	p7_sk_cell(%rip), %rcx              /* a TCP socket: the cube cell */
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
	call	p7_sleep
	jmp	6b
4:	movq	$-104, %rax                        /* ECONNRESET */
	jmp	9f
7:	movq	$-9, %rax                          /* EBADF */
	jmp	9f
8:	xorl	%eax, %eax                         /* end */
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
	call	p7_other_wr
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
	cmpq	$-28, %rax                         /* the stick is full: ENOSPC */
	je	9f
	movq	$-9, %rax
	jmp	9f
30:	cmpq	$1, %r12                           /* on the screen: we remember the unfinished line (the prompt) */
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
5:	leaq	p7_sk_kind(%rip), %rcx
	cmpl	$2, (%rcx,%rax,4)
	jne	51f
	movq	%rax, %rbx                         /* a name socket: the question goes to Dns9 */
	movq	%r13, %rdi
	movq	%r14, %rsi
	call	p7_good
	jc	7f
	movl	%ebx, %edi
	movq	%r13, %rsi
	movabsq	$BASE, %rax
	subq	%rax, %rsi
	movl	%r14d, %edx
	movl	%r15d, %ecx
	call	"Dns9.Send"
	movslq	%eax, %rax
	jmp	9f
51:	leaq	p7_sk_cell(%rip), %rcx
	movl	(%rcx,%rax,4), %ebx
	testl	%ebx, %ebx
	js	7f
	xorl	%ebp, %ebp                         /* sent */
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
	call	p7_sleep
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

p7_ms_real:                                /* rax = milliseconds since 1970 (the board clock + time()) */
	cmpq	$0, p7_ep(%rip)
	jne	1f
	call	"Call1.Epoch"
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

p7_ts:                                     /* rdi = timespec (or timeval if esi = 1), rax = ms */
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

p7_fill:                                  /* (rdi = the address, rsi = n): random bytes (RDRAND, otherwise the TSC) */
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

p7_stat_fill:                             /* rdi = struct stat, esi = st_mode */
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

/* ---- the Linux calls (jmp, with a1..a5 in r12 r13 r14 rbx rbp, the task in r15) ---- */
h_nosys:
	cmpl	$40, p7_told(%rip)
	jae	1f
	incl	p7_told(%rip)
	leaq	s_p7_no(%rip), %rdi
	movq	40(%rsp), %rsi
	xorl	%eax, %eax
	call	printf
1:	RET -38
h_zero:	RET 0
h_zeroid:	RET 0
h_espipe:	RET -29
h_enomem:	RET -12
h_ioctl:                                   /* (fd, request, arg): the real 0, 1, 2 = a terminal */
	cmpq	$0x7C07, %r13                      /* Toor7's own question (its shell): was Ctrl+C pressed, with nothing to stop? */
	jne	80f
	movzbl	p7_intr(%rip), %eax
	movb	$0, p7_intr(%rip)
	jmp	p7_ret
80:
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
	call	p7_good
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
	call	p7_good
	jc	98f
	movw	$30, 0(%r14)                       /* rows */
	movw	$100, 2(%r14)                      /* columns */
	movl	$0, 4(%r14)
	jmp	90f
3:	movq	%r14, %rdi
	movl	$4, %esi
	call	p7_good
	jc	98f
	leal	1(%r15), %eax
	movl	%eax, (%r14)
90:	RET 0
98:	RET -14

/* ---- KConsole: the console (for Kernel1) ---- */
	.globl	"KConsole.init", "KConsole.Linux", "KConsole.Waits", "KConsole.Give", "KConsole.Prompt", "KConsole.Interrupt"
"KConsole.Prompt":                         /* (adr, cap) -> how many letters: the unfinished line on the screen */
	movl	%edi, %edi
	movl	p7_pr_n(%rip), %eax
	cmpl	%esi, %eax
	jbe	1f
	movl	%esi, %eax
1:	movl	%eax, %ecx
	leaq	p7_pr(%rip), %rsi
	rep movsb
	ret
"KConsole.Interrupt":                      /* Ctrl+C: stops the children that are running; how many */
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	xorl	%r12d, %r12d                       /* how many */
	xorl	%ebx, %ebx
1:	leaq	p7_child_t(%rip), %rax
	movl	(%rax,%rbx,4), %r13d
	cmpl	$64, %r13d
	jae	2f                                 /* free (-1) or exited before execve (100+) */
	leaq	p7_child_g(%rip), %rax
	cmpl	$0, (%rax,%rbx,4)
	jne	2f
	leaq	p7_sig(%rip), %rax
	movb	$2, (%rax,%r13)
	movl	%r13d, %edi
	call	"Sched1.Stop"
	incl	%r12d
2:	incl	%ebx
	cmpl	$32, %ebx
	jb	1b
	testl	%r12d, %r12d
	jnz	3f
	movb	$1, p7_intr(%rip)                  /* no child to stop: the shell itself is asked to stop what it does */
3:	movl	%r12d, %eax
	popq	%r13
	popq	%r12
	popq	%rbx
	ret
"KConsole.init":
	ret
"KConsole.Linux":                          /* (id) -> is it a Linux program? */
	xorl	%eax, %eax
	cmpl	$64, %edi
	jae	9f
	movslq	%edi, %rdi
	leaq	p7_kind(%rip), %rcx
	movzbl	(%rcx,%rdi), %eax
9:	ret
"KConsole.Waits":                       /* is a Linux program waiting for a line (and does not have one already)? */
	xorl	%eax, %eax
	cmpb	$0, p7_kb_wait(%rip)
	je	9f
	movl	p7_kb_r(%rip), %ecx
	cmpl	p7_kb_n(%rip), %ecx
	jb	9f
	movl	$1, %eax
9:	ret
"KConsole.Give":                             /* (adr, n): the line + Enter; n < 0: end (Ctrl+D) */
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
	movl	$0, p7_pr_n(%rip)                  /* Toor7-89: Enter ends the line of the prompt too (an empty Enter left it, and they piled up) */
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
h_sendto:                                  /* (fd, buf, n, flags, address, len) */
	testq	%rbp, %rbp
	jz	h_write
	movq	%r12, %rdi
	call	p7_slot
	testq	%rax, %rax
	js	h_write
	leaq	p7_sk_kind(%rip), %rcx
	cmpl	$2, (%rcx,%rax,4)
	jne	h_write
	movq	%rax, %rdi                         /* we remember whom it sent to (for recvfrom) */
	call	p7_keep_address
h_write:
	movq	%r12, %rdi
	movq	%r13, %rsi
	movq	%r14, %rdx
	call	p7_wr
	jmp	p7_ret
h_recvfrom:                                /* (fd, buf, n, flags, address, len) */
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
	testq	%rbp, %rbp                         /* the address it "came" from: the one it sent to */
	jz	2f
	movq	%rax, %rsi
	shlq	$4, %rsi
	leaq	p7_sa(%rip), %rcx
	addq	%rcx, %rsi
	movq	%rbp, %rdi
	movl	$16, %ecx
	rep movsb
2:	movq	64(%rsp), %rax                     /* len (the 6th): 48 + 16 from the two pushes */
	testq	%rax, %rax
	jz	1f
	movl	$16, (%rax)
1:	popq	%rax
	popq	%rax
	jmp	p7_ret

p7_keep_address:                            /* rdi = the socket slot; rbp = sockaddr_in (16 bytes) */
	shlq	$4, %rdi
	leaq	p7_sa(%rip), %rcx
	addq	%rcx, %rdi
	movq	%rbp, %rsi
	movl	$16, %ecx
	rep movsb
	ret

h_recvmsg:                                 /* (fd, msghdr, flags): into the first iov; the name as for recvfrom */
	movq	%r13, %rdi
	movl	$56, %esi
	call	p7_good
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

h_sendmsg:                                 /* (fd, msghdr, flags): the address (for name sockets), then the iovs */
	movq	%r13, %rdi
	movl	$56, %esi
	call	p7_good
	jc	8f
	cmpq	$0, (%r13)
	je	1f
	movq	%r12, %rdi
	call	p7_slot
	testq	%rax, %rax
	js	1f
	leaq	p7_sk_kind(%rip), %rcx
	cmpl	$2, (%rcx,%rax,4)
	jne	1f
	movq	%rax, %rdi
	movq	(%r13), %rbp
	call	p7_keep_address
1:	movq	24(%r13), %r14                     /* like writev */
	movq	16(%r13), %r13
	jmp	h_writev
8:	RET -14

h_bind:	RET 0
h_sockname:                                /* (fd, address, len): 0.0.0.0:0 */
	testq	%r13, %r13
	jz	1f
	movq	$2, (%r13)
	movq	$0, 8(%r13)
	testq	%r14, %r14
	jz	1f
	movl	$16, (%r14)
1:	RET 0

h_ppoll:                                   /* (fds, n, timespec, mask): like poll, the time in a timespec */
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
	call	p7_good
	jc	98f
	T 5
	movl	%eax, %ebp                         /* the start */
90:	xorl	%ebx, %ebx                         /* how many are ready */
	movq	$0, 24(%rsp)                       /* i */
91:	movq	24(%rsp), %rax
	cmpq	%r13, %rax
	jae	96f
	leaq	(%r12,%rax,8), %rax
	movq	%rax, 32(%rsp)
	movslq	(%rax), %rdi
	movzwl	4(%rax), %esi
	call	p7_done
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
	call	p7_sleep
	jmp	90b
97:	movl	%ebx, %eax
	jmp	p7_ret
98:	RET -14

p7_done:                                   /* (fd rdi, events esi) -> eax: what is ready (POLLIN 1, OUT 4, ERR 8, HUP 16) */
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	movl	%esi, %r13d
	call	p7_fdt                             /* the real fd (dup) */
	movslq	%eax, %r12
	orl	$0x18, %r13d                       /* ERR and HUP are always reported */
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
	jb	9f                                 /* an epoll inside another epoll: never ready */
	jmp	60f
30:	movq	%r12, %rdi                         /* a pipe */
	subq	$300, %rdi
	shrq	$1, %rdi
	movl	%r15d, %esi
	call	"Pipe1.State"
	testl	$1, %r12d
	jnz	32f
	testl	$1, %eax                           /* the read end */
	jz	31f
	orl	$1, %ebx
31:	testl	$4, %eax
	jz	9f
	orl	$0x10, %ebx
	jmp	9f
32:	testl	$2, %eax                           /* the write end */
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
50:	movq	%r12, %rdi                         /* a socket? */
	call	p7_slot
	testq	%rax, %rax
	js	60f
	leaq	p7_sk_kind(%rip), %rcx
	cmpl	$2, (%rcx,%rax,4)
	jne	52f
	movl	%eax, %edi                         /* a name socket: does Dns9 have an answer? */
	movl	%r15d, %esi
	call	"Dns9.Ready"
	movl	$4, %ebx
	testl	%eax, %eax
	jz	9f
	orl	$1, %ebx
	jmp	9f
52:	leaq	p7_sk_cell(%rip), %rcx              /* TCP: does the cell have data? is it closed? */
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
60:	movl	$5, %ebx                           /* a file, the screen, the keyboard: ready */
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

h_mmap:                                    /* (adr, len, prot, flags, fd) */
	testl	$0x20, %ebx                        /* only MAP_ANONYMOUS */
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
	movq	%rax, %rdi                         /* cleared (brk may have used it before) */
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
	movq	%rax, %rdi                         /* a new piece: cleared */
	movq	%r12, %rcx
	subq	%rax, %rcx
	xorl	%eax, %eax
	rep stosb
1:	movq	%r12, (%rdx,%r15,8)
	movq	%r12, %rax
	jmp	p7_ret

h_yield:
	xorl	%edi, %edi
	call	p7_sleep
	RET 0

h_nanosleep:                               /* (requested, remaining) */
	movq	%r12, %rdi
h_sleep_ts:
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
	call	p7_sleep
	RET 0
h_clock_nanosleep:                         /* (clock, flags, requested, remaining) */
	movq	%r14, %rdi
	jmp	h_sleep_ts

h_clock_gettime:                           /* (clock, ts) */
	movq	%r13, %rdi
	movl	$16, %esi
	call	p7_good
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

h_arch_prctl:                              /* (code, adr) */
	cmpq	$0x1002, %r12                      /* ARCH_SET_FS: the thread's */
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

h_futex:                                   /* (adr, op, val, ...): WAIT sleeps 1 ms while *adr = val (a "spurious" wake-up is allowed) */
	movl	%r13d, %eax
	andl	$127, %eax
	cmpl	$0, %eax                           /* FUTEX_WAIT */
	je	1f
	cmpl	$9, %eax                           /* FUTEX_WAIT_BITSET */
	jne	3f
1:	movq	%r12, %rdi
	movl	$4, %esi
	call	p7_good
	jc	4f
	cmpl	%r14d, (%r12)
	je	2f
	RET -11
2:	movl	$1, %edi
	call	p7_sleep
	RET 0
3:	cmpl	$1, %eax                           /* WAKE: the waiters look by themselves */
	je	5f
	cmpl	$10, %eax
	jne	6f
5:	movq	%r14, %rax
	jmp	p7_ret
6:	RET 0
4:	RET -14

h_getrandom:                               /* (buf, n, flags) */
	movq	%r12, %rdi
	movq	%r13, %rsi
	call	p7_good
	jc	8f
	movq	%r12, %rdi
	movq	%r13, %rsi
	call	p7_fill
	movq	%r13, %rax
	jmp	p7_ret
8:	RET -14

h_uname:
	movq	%r12, %rdi
	movl	$390, %esi
	call	p7_good
	jc	8f
	movq	%r12, %rdi
	leaq	p7_uts(%rip), %rsi
	movl	$390, %ecx
	rep movsb
	RET 0
8:	RET -14

h_getcwd:                                  /* (buf, n) -> the length, with its 0 */
	movl	$11, %edi
	xorl	%esi, %esi
	xorl	%edx, %edx
	movq	%r12, %rcx
	movq	%r13, %r8
	T 14
	testq	%rax, %rax
	js	8f
	incq	%rax
	jmp	p7_ret
8:	RET -34

h_chdir:                                   /* (path) */
	movl	$8, %edi
	movq	%r12, %rsi
	T 14
	testq	%rax, %rax
	js	97f
	RET 0
97:	RET -2

h_renameat:                                /* (dirfd, old, dirfd, new) */
	movq	%r13, %r12
	movq	%rbx, %r13
h_rename:                                  /* (old, new) */
	movq	%r12, %rdi
	call	p7_info
	testq	%rax, %rax
	js	97f
	movl	$9, %edi
	movq	%r12, %rsi
	xorl	%edx, %edx
	movq	%r13, %rcx
	T 14
	testq	%rax, %rax
	js	96f
	RET 0
96:	RET -1
97:	RET -2

h_exit:                                    /* a thread: only itself (ctid = 0); the leader: the whole group */
	leaq	p7_vf_on(%rip), %rax
	cmpb	$0, (%rax,%r15)
	jne	p7_vf_exit
	movq	56(%rsp), %rax
	leaq	p7_thread(%rip), %rcx
	cmpb	$0, (%rcx,%rax)
	je	h_exit_group
	call	p7_ctid0
	movq	%r12, %rdi
	T 0
	RET 0
h_exit_group:
	leaq	p7_vf_on(%rip), %rax
	cmpb	$0, (%rax,%r15)
	jne	p7_vf_exit
	leaq	p7_code(%rip), %rax                 /* the code, for the parent's wait4 */
	movl	%r12d, %ecx
	andl	$0xff, %ecx
	movl	%ecx, (%rax,%r15,4)
	leaq	p7_codok(%rip), %rax
	movb	$1, (%rax,%r15)
	call	p7_ctid0
	xorl	%ebx, %ebx                         /* stops the other threads of the group */
1:	cmpq	56(%rsp), %rbx
	je	2f
	leaq	p7_kind(%rip), %rcx
	cmpb	$0, (%rcx,%rbx)
	je	2f
	leaq	p7_leader(%rip), %rcx
	movzbl	(%rcx,%rbx), %eax
	cmpl	%r15d, %eax
	jne	2f
	movl	%ebx, %edi
	call	"Sched1.Stop"
2:	incl	%ebx
	cmpl	$64, %ebx
	jb	1b
	xorl	%edi, %edi                         /* the real code is in p7_code (wait4) */
	T 0
	RET 0

p7_ctid0:                                  /* the current thread (56(%rsp) of the caller): *ctid = 0 */
	movq	64(%rsp), %rax
	leaq	p7_ctid(%rip), %rcx
	movq	(%rcx,%rax,8), %rdi
	testq	%rdi, %rdi
	jz	1f
	pushq	%rdi
	movl	$4, %esi
	call	p7_good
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

h_affinity:                                /* sched_getaffinity(pid, len, mask): one processor */
	cmpq	$8, %r13
	jb	8f
	movq	%r14, %rdi
	movl	$8, %esi
	call	p7_good
	jc	8f
	movq	$1, (%r14)
	RET 8
8:	RET -22

h_clone:                                   /* (flags, stack, ptid, ctid, tls): threads, or CLONE_VFORK (posix_spawn) */
	testl	$0x4000, %r12d
	jz	70f
	movq	%r13, %rbp
	jmp	p7_vf_enter
70:
	movl	%r12d, %eax
	andl	$0x10100, %eax                     /* CLONE_VM | CLONE_THREAD */
	cmpl	$0x10100, %eax
	je	1f
	/* fork: not yet */
	RET -38
1:	movq	704(%rsp), %rax                    /* the program's rip (rcx at syscall; sys21_entry: X + 56) */
	movq	%rax, 24(%rsp)
	call	"Sched1.Lock"
	movq	56(%rsp), %rdi
	call	"Sched1.Name"
	movl	%eax, %eax
	movq	%rax, 32(%rsp)
	movq	56(%rsp), %rdi
	call	s49                                /* the leader's memory: O_MEM .. O_SIZE */
	leaq	p7_u(%rip), %rdi
	movq	%rax, %rsi
	movl	$40, %ecx
	rep movsb                                  /* rdi = p7_u + 40 now */
	movq	$0, (%rdi)                         /* rdi, rsi of the thread: 0 */
	movq	$0, 8(%rdi)
	movq	24(%rsp), %rdi                     /* rip */
	movl	$0x23, %esi
	movl	$0x1B, %edx
	movq	%r13, %rcx                         /* the thread's stack */
	xorl	%r8d, %r8d
	xorl	%r9d, %r9d
	pushq	$-1                                /* slot */
	leaq	p7_u(%rip), %rax
	pushq	%rax                               /* u */
	pushq	$10                                /* quantum */
	pushq	56(%rsp)                           /* the name (32 + 24) */
	call	create49
	addq	$32, %rsp
	testl	%eax, %eax
	js	9f
	movslq	%eax, %rax
	movq	%rax, 40(%rsp)                     /* the new thread */
	movl	%eax, %edi
	call	"Sched1.Frame"
	movl	%eax, %eax
	leaq	512(%rax), %rax                    /* the thread's registers = the parent's at the syscall (Go: r9, r12, r13 ...) */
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
	leaq	p7_kind(%rip), %rcx
	movb	$1, (%rcx,%rdx)
	leaq	p7_thread(%rip), %rcx
	movb	$1, (%rcx,%rdx)
	leaq	p7_leader(%rip), %rcx
	movb	%r15b, (%rcx,%rdx)
	leaq	p7_fs(%rip), %rcx                  /* TLS: CLONE_SETTLS, otherwise the parent's */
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
	leaq	1(%rdx), %rax                      /* the tid seen by the program */
	testl	$0x100000, %r12d                   /* CLONE_PARENT_SETTID */
	jz	4f
	movl	%eax, (%r14)
4:	testl	$0x1000000, %r12d                  /* CLONE_CHILD_SETTID */
	jz	5f
	movl	%eax, (%rbx)
5:	pushq	%rax
	pushq	%rax
	call	"Sched1.Unlock"
	popq	%rax
	popq	%rax
	jmp	p7_ret
9:	call	"Sched1.Unlock"
	RET -11

	.globl	p7_clean
p7_clean:
	pushq	%rbx
	xorl	%eax, %eax
	cmpl	$64, %edi
	jae	9f
	movslq	%edi, %rbx
	call	link_clean                         /* Toor7-93: link1.s */
	movq	%rbx, %rdi
	call	p7_child_clean
	leaq	p7_thread(%rip), %rcx
	cmpb	$0, (%rcx,%rbx)
	je	1f
	movb	$0, (%rcx,%rbx)
	leaq	p7_kind(%rip), %rcx
	movb	$0, (%rcx,%rbx)
	movl	$1, %eax
	jmp	9f
1:	leaq	p7_kind(%rip), %rcx
	cmpb	$0, (%rcx,%rbx)
	je	81f
	movb	$0, (%rcx,%rbx)
	movl	%ebx, %edi
	call	"Pipe1.ForgetGroup"
	movq	%rbx, %r8
	shlq	$6, %r8
	leaq	p7_al_from(%rip), %rdx
	addq	%r8, %rdx
	leaq	p7_al_to(%rip), %r9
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
81:	movl	%ebx, %edi                         /* a Toor7 fairy: the pipes the shell gave it */
	call	"Pipe1.ForgetGroup"
	movq	%rbx, %r8
	shlq	$6, %r8
	leaq	p7_al_from(%rip), %rdx
	addq	%r8, %rdx
	leaq	p7_al_to(%rip), %r9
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

h_socket:                                  /* (domain, type, proto): only AF_INET + SOCK_STREAM */
	cmpq	$2, %r12
	jne	8f
	movl	%r13d, %eax
	andl	$15, %eax
	cmpl	$1, %eax                           /* SOCK_STREAM: a TCP cell */
	je	3f
	cmpl	$2, %eax                           /* SOCK_DGRAM: a name socket (Dns9) */
	jne	8f
3:	movl	%eax, %r14d
	xorl	%ecx, %ecx
	leaq	p7_sk_fairy(%rip), %rdx
1:	cmpl	$-1, (%rdx,%rcx,4)
	je	2f
	incl	%ecx
	cmpl	$16, %ecx
	jb	1b
	/* EMFILE */
	RET -24
2:	movl	%r15d, (%rdx,%rcx,4)
	leaq	p7_sk_cell(%rip), %rdx
	movl	$-1, (%rdx,%rcx,4)
	leaq	p7_sk_kind(%rip), %rdx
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

h_connect:                                 /* (fd, sockaddr_in, len): "a.b.c.d:port" -> a cell of the cube */
	movq	%r12, %rdi
	call	p7_slot
	testq	%rax, %rax
	js	7f
	movq	%rax, %rbp                         /* the socket slot */
	cmpw	$2, (%r13)
	jne	6f
	leaq	p7_sk_kind(%rip), %rcx
	cmpl	$2, (%rcx,%rbp,4)
	jne	10f
	movq	%rbp, %rdi                         /* a name socket: only remembers the address */
	pushq	%rbp
	movq	%r13, %rbp
	call	p7_keep_address
	popq	%rbp
	RET 0
10:
	leaq	p7_scr(%rip), %rcx
	movq	(%rcx,%r15,8), %rdi                /* the scratch area, in the program memory */
	movq	%rdi, %r14
	xorl	%ecx, %ecx
1:	movzbl	4(%r13,%rcx), %eax                 /* the 4 bytes of the address */
	call	p7_decimal
	cmpl	$3, %ecx
	je	2f
	movb	$'.', (%rdi)
	incq	%rdi
	incl	%ecx
	jmp	1b
2:	movb	$':', (%rdi)
	incq	%rdi
	movzbl	2(%r13), %eax                      /* the port, most significant byte first */
	shll	$8, %eax
	movzbl	3(%r13), %edx
	orl	%edx, %eax
	call	p7_decimal
	movb	$0, (%rdi)
	movq	%rdi, %rcx
	subq	%r14, %rcx                         /* the length */
	xorl	%edi, %edi                         /* net: open */
	xorl	%esi, %esi
	movq	%r14, %rdx
	T 13
	testq	%rax, %rax
	js	5f
	movq	%rax, %rbx                         /* the cell */
	leaq	p7_sk_cell(%rip), %rcx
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
	call	p7_sleep
	jmp	3b
4:	RET 0
5:	leaq	p7_sk_cell(%rip), %rcx
	movl	(%rcx,%rbp,4), %esi
	testl	%esi, %esi
	js	1f
	movl	$4, %edi
	T 13
	leaq	p7_sk_cell(%rip), %rcx
	movl	$-1, (%rcx,%rbp,4)
	/* ECONNREFUSED */
1:	RET -111
6:	RET -97
7:	RET -9

p7_decimal:                                /* eax (< 100000) in decimal at rdi; keeps rcx */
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


/* ---- pipes, eventfd, epoll, select ---- */
p7_other_rd:                                 /* (fd, buf, n) -> rax; -1000 = not a pipe / eventfd */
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
10:	movq	$-9, %rax                          /* a pipe: only the read end */
	testl	$1, %r12d
	jnz	99f
	movq	%r13, %rdi
	movq	%r14, %rsi
	call	p7_good
	movq	$-14, %rax
	jc	99f
	movl	$100000, %ebp
11:	movq	%r12, %rdi
	subq	$300, %rdi
	shrq	$1, %rdi
	movq	%r13, %rsi
	movabsq	$BASE, %rax
	subq	%rax, %rsi
	movl	%r14d, %edx
	movl	%r15d, %ecx
	call	"Pipe1.Read"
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
	call	p7_sleep
	jmp	11b
20:	movq	%r12, %rbx                         /* eventfd: 8 bytes, the counter */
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
	call	p7_good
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
	call	p7_sleep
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

p7_other_wr:                                 /* (fd, buf, n) -> rax; -1000 = not a pipe / eventfd */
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
10:	movq	$-9, %rax                          /* a pipe: only the write end */
	testl	$1, %r12d
	jz	99f
	movq	%r13, %rdi
	movq	%r14, %rsi
	call	p7_good
	movq	$-14, %rax
	jc	99f
	xorl	%ebx, %ebx                         /* sent */
	movl	$100000, %ebp
11:	cmpq	%r14, %rbx
	jae	18f
	movq	%r12, %rdi
	subq	$300, %rdi
	shrq	$1, %rdi
	leaq	(%r13,%rbx), %rsi
	movabsq	$BASE, %rax
	subq	%rax, %rsi
	movl	%r14d, %edx
	subl	%ebx, %edx
	movl	%r15d, %ecx
	call	"Pipe1.Write"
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
	call	p7_sleep
	jmp	11b
17:	testq	%rbx, %rbx
	jz	99f
18:	movq	%rbx, %rax
	testq	%rax, %rax
	jnz	99f
	movq	$-11, %rax
	jmp	99f
20:	movq	%r12, %rbx                         /* eventfd: the counter grows */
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
	call	p7_good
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

p7_other_close:                            /* (fd) -> rax: 0 = closed here, 1 = not ours */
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
10:	pushq	%rdi                               /* a pipe: one end (a single push: the stack aligned for Oberon) */
	leaq	p7_tv_nb(%rip), %rcx
	leaq	-300(%rdi), %rdx
	movl	$0, (%rcx,%rdx,4)
	movl	%edi, %esi
	andl	$1, %esi
	subq	$300, %rdi
	shrq	$1, %rdi
	movl	%r15d, %edx
	call	"Pipe1.Close"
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
h_pipe2:                                   /* (fds[2], flags) */
	movq	%r12, %rdi
	movl	$8, %esi
	call	p7_good
	jc	8f
	movl	%r15d, %edi
	call	"Pipe1.New"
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
h_eventfd2:                                /* (initial, flags) */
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

p7_epk:                                     /* r12 = epfd -> rax = k (0..7) of the group, or -1 */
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

h_epoll_ctl:                               /* (epfd, op, fd, event) */
	movl	%r14d, %edi
	call	p7_fdt
	movslq	%eax, %r14
	call	p7_epk
	testq	%rax, %rax
	js	97f
	shlq	$5, %rax
	movq	%rax, %rbp                         /* the start of the entries */
	movq	$-1, %rdx                          /* the entry with fd */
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
	call	p7_good
	jc	98f
	movq	24(%rsp), %rdx
	leaq	p7_ep_fd(%rip), %rsi
	cmpq	$1, %r13                           /* ADD */
	jne	5f
	testq	%rdx, %rdx
	jns	95f
	xorl	%ecx, %ecx                         /* a free entry */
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
	leaq	p7_ep_yes(%rip), %rdx
	movq	%rcx, (%rdx,%rax,8)
	RET 0
	/* EEXIST */
95:	RET -17
	/* ENOENT */
96:	RET -2
97:	RET -9
98:	RET -14
99:	RET -22

h_epoll_wait:                              /* (epfd, events, count, ms) */
	call	p7_epk
	testq	%rax, %rax
	js	97f
	shlq	$5, %rax
	movq	%rax, 40(%rsp)                     /* the entries of this epoll */
	testq	%r14, %r14
	jle	99f
	movq	%r13, %rdi
	imulq	$12, %r14, %rsi
	call	p7_good
	jc	98f
	T 5
	movl	%eax, %ebp                         /* the start */
90:	movq	$0, 24(%rsp)                       /* count */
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
	call	p7_done
	testl	%eax, %eax
	jz	95f
	movq	24(%rsp), %rdx                     /* struct epoll_event (12 bytes, packed) */
	imulq	$12, %rdx, %rdx
	addq	%r13, %rdx
	movl	%eax, (%rdx)
	movq	32(%rsp), %rcx
	addq	40(%rsp), %rcx
	leaq	p7_ep_yes(%rip), %rax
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
	call	p7_sleep
	jmp	90b
97:	RET -9
98:	RET -14
99:	RET -22

h_pselect:                                 /* (n, read, write, except, timespec, mask) */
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
h_select:                                  /* (n, read, write, except, timeval) */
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
1:	movq	%rax, 48(%rsp)                     /* ms (-1 = no end) */
	cmpq	$1024, %r12
	jbe	2f
	movl	$1024, %r12d
2:	movq	%r12, %rax                         /* the bytes of the sets, rounded to 8 */
	addq	$63, %rax
	shrq	$6, %rax
	shlq	$3, %rax
	movq	%rax, 40(%rsp)
	movq	56(%rsp), %rdi                     /* what was asked, kept (the thread's p7_sel) */
	shlq	$8, %rdi
	leaq	p7_sel(%rip), %rax
	addq	%rax, %rdi
	movq	%rdi, 32(%rsp)
	xorl	%eax, %eax
	movl	$256, %ecx
	rep stosb
	movq	%r13, %rsi
	movq	32(%rsp), %rdi
	call	p7_sel_take
	jc	98f
	movq	%r14, %rsi
	movq	32(%rsp), %rdi
	addq	$128, %rdi
	call	p7_sel_take
	jc	98f
	testq	%rbx, %rbx
	jz	3f
	movq	%rbx, %rdi
	movq	40(%rsp), %rsi
	call	p7_good
	jc	98f
3:	T 5
	movl	%eax, %ebp
90:	movq	%r13, %rdi                         /* the program's sets: emptied, then what is ready */
	call	p7_sel_empty
	movq	%r14, %rdi
	call	p7_sel_empty
	movq	%rbx, %rdi
	call	p7_sel_empty
	movq	$0, 24(%rsp)                       /* count */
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
	call	p7_done
	popq	%rsi
	popq	%rcx
	testl	$1, %esi
	jz	94f
	testl	$0x19, %eax                        /* to read: data, end or error */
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
	call	p7_sleep
	jmp	90b
98:	RET -14

p7_sel_take:                                 /* rsi = the program's set (or 0), rdi = the copy; 40(%rsp+8) bytes; CF = 1 bad */
	testq	%rsi, %rsi
	jz	9f
	pushq	%rdi
	pushq	%rsi
	movq	%rsi, %rdi
	movq	64(%rsp), %rsi                     /* 40 + 8 (ret) + 16 (push) */
	call	p7_good
	popq	%rsi
	popq	%rdi
	jc	8f
	movq	48(%rsp), %rcx                     /* 40 + 8 */
	rep movsb
9:	clc
	ret
8:	stc
	ret

p7_sel_empty:                                /* rdi = the program's set (or 0): emptied */
	testq	%rdi, %rdi
	jz	9f
	movq	48(%rsp), %rcx                     /* 40 + 8 (ret) */
	xorl	%eax, %eax
	rep stosb
9:	ret


/* ==== files and directories as in Linux (Toor7 call 14, Call1), dup ==== */

p7_fdt:                                    /* edi = the program's fd -> eax = the real fd (names made by dup) */
	movl	%edi, %eax
	movq	%r15, %r8
	shlq	$6, %r8
	leaq	p7_al_from(%rip), %rdx
	addq	%r8, %rdx
	xorl	%ecx, %ecx
1:	cmpl	%edi, (%rdx,%rcx,4)
	je	2f
	incl	%ecx
	cmpl	$16, %ecx
	jb	1b
	ret
2:	leaq	p7_al_to(%rip), %rdx
	addq	%r8, %rdx
	movl	(%rdx,%rcx,4), %eax
	ret

p7_al_find:                                 /* edi = fd -> rax = its slot in the dup table, -1 = none */
	movq	$-1, %rax
	testl	%edi, %edi
	js	9f
	movq	%r15, %r8
	shlq	$6, %r8
	leaq	p7_al_from(%rip), %rdx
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

p7_al_target:                               /* edi = a real fd -> eax = how many names lead to it */
	xorl	%eax, %eax
	movq	%r15, %r8
	shlq	$6, %r8
	leaq	p7_al_to(%rip), %rdx
	addq	%r8, %rdx
	xorl	%ecx, %ecx
1:	cmpl	%edi, (%rdx,%rcx,4)
	jne	2f
	incl	%eax
2:	incl	%ecx
	cmpl	$16, %ecx
	jb	1b
	ret

p7_al_put:                                /* (from edi, to esi) -> rax = the slot, -24 = full */
	movq	%r15, %r8
	shlq	$6, %r8
	leaq	p7_al_from(%rip), %rdx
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
	leaq	p7_al_to(%rip), %rdx
	addq	%r8, %rdx
	movl	%esi, (%rdx,%rcx,4)
	movl	%ecx, %eax
	ret

p7_al_slot:                                 /* eax = the slot -> rdx = &from, r9 = &to of the slot */
	movq	%r15, %r8
	shlq	$6, %r8
	leaq	p7_al_from(%rip), %rdx
	addq	%r8, %rdx
	leaq	(%rdx,%rax,4), %rdx
	leaq	p7_al_to(%rip), %r9
	addq	%r8, %r9
	leaq	(%r9,%rax,4), %r9
	ret

p7_close_real:                           /* edi = a real fd -> rax: 0 or -9 */
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	movslq	%edi, %r12
	testq	%r12, %r12
	js	7f
	leaq	p7_vf_on(%rip), %rax               /* in the vfork child only the files it opened are closed */
	cmpb	$0, (%rax,%r15)
	je	71f
	leal	-3(%r12), %ecx
	cmpl	$32, %ecx
	jae	70f
	leaq	p7_vf_new(%rip), %rax
	btrl	%ecx, (%rax,%r15,4)
	jc	71f
70:	xorl	%eax, %eax
	jmp	9f
71:	cmpq	$600, %r12
	jb	1f
	cmpq	$616, %r12
	jae	1f
	leaq	-600(%r12), %rax                   /* a directory */
	leaq	p7_dr_g(%rip), %rcx
	cmpl	%r15d, (%rcx,%rax,4)
	jne	7f
	movl	$-1, (%rcx,%rax,4)
	xorl	%eax, %eax
	jmp	9f
1:	movq	%r12, %rdi
	call	p7_other_close
	testq	%rax, %rax
	jz	9f
	movq	%r12, %rdi
	call	p7_slot
	testq	%rax, %rax
	js	5f
	movq	%rax, %rbx
	leaq	p7_sk_kind(%rip), %rcx
	cmpl	$2, (%rcx,%rbx,4)
	jne	4f
	movl	%ebx, %edi
	movl	%r15d, %esi
	call	"Dns9.Close"
	jmp	2f
4:	leaq	p7_sk_cell(%rip), %rcx
	movl	(%rcx,%rbx,4), %esi
	testl	%esi, %esi
	js	2f
	movl	$4, %edi
	T 13
2:	leaq	p7_sk_fairy(%rip), %rcx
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

p7_close:                                /* edi = the program's fd -> rax: 0 or -9 (close) */
	pushq	%rbx
	pushq	%rbp
	pushq	%r12
	movl	%edi, %r12d
	call	p7_al_find
	testq	%rax, %rax
	js	5f
	movq	%rax, %rbx                         /* a name made by dup (or a closed one, kept for dup) */
	call	p7_al_slot
	movl	(%r9), %ebp                        /* what it leads to */
	cmpl	$-2, %ebp
	je	97f
	movl	$-1, (%rdx)
	movl	$-1, (%r9)
	movl	%ebp, %edi
	call	p7_al_target
	testl	%eax, %eax
	jnz	90f                                /* other names still use it */
	movl	%ebp, %edi
	call	p7_al_find
	testq	%rax, %rax
	js	90f
	call	p7_al_slot
	cmpl	$-2, (%r9)
	jne	90f
	movl	$-1, (%rdx)                        /* the program had closed it: now we close it for real */
	movl	$-1, (%r9)
	movl	%ebp, %edi
	call	p7_close_real
90:	xorl	%eax, %eax
	jmp	99f
97:	movq	$-9, %rax
	jmp	99f
5:	movl	%r12d, %edi
	call	p7_al_target
	testl	%eax, %eax
	jz	6f
	movl	%r12d, %edi                        /* other names lead to it: we keep it open, its name is no longer valid */
	movl	$-2, %esi
	call	p7_al_put
	xorl	%eax, %eax
	jmp	99f
6:	leaq	p7_vf_on(%rip), %rax               /* the vfork child: the parent's fd only disappears from the child's table */
	cmpb	$0, (%rax,%r15)
	je	61f
	leal	-3(%r12), %ecx
	cmpl	$32, %ecx
	jae	62f
	leaq	p7_vf_new(%rip), %rax
	btl	%ecx, (%rax,%r15,4)
	jc	61f
62:	movl	%r12d, %edi
	movl	$-2, %esi
	call	p7_al_put
	xorl	%eax, %eax
	jmp	99f
61:	movl	%r12d, %edi
	call	p7_close_real
99:	popq	%r12
	popq	%rbp
	popq	%rbx
	ret

h_close:
	movl	%r12d, %edi
	call	p7_close
	jmp	p7_ret

h_dup:                                     /* (fd, already translated) -> a new name, 700 + the slot */
	testl	%r12d, %r12d
	js	97f
	movl	$0x7fffffff, %edi
	movl	%r12d, %esi
	call	p7_al_put
	testq	%rax, %rax
	js	p7_ret
	movl	%eax, %ebx
	call	p7_al_slot
	leal	700(%rbx), %eax
	movl	%eax, (%rdx)
	jmp	p7_ret
97:	RET -9

h_dup3:                                    /* (old, new, flags) */
	movq	0(%rsp), %rax
	cmpq	%rax, %r13
	jne	h_dup2
	RET -22
h_dup2:                                    /* (old - translated, new) */
	testl	%r12d, %r12d
	js	97f
	testl	%r13d, %r13d
	js	97f
	movq	0(%rsp), %rax
	cmpq	%rax, %r13
	je	8f
	cmpq	%r12, %r13
	jne	2f
	movl	%r13d, %edi                        /* old is the real fd "new" itself: the new name no longer leads elsewhere */
	call	p7_al_find
	testq	%rax, %rax
	js	8f
	call	p7_al_slot
	cmpl	$-2, (%r9)
	jne	4f
	movl	$-1, (%rdx)                        /* it was "closed": it is valid again */
	movl	$-1, (%r9)
	jmp	8f
4:	movl	%r13d, %edi                        /* it led elsewhere (e.g. dup2(pipe, 1), then dup2(copy, 1)): we remove it */
	call	p7_close
	jmp	8f
2:	movl	%r13d, %edi                        /* new is closed first (as in Linux) */
	call	p7_close
	movl	%r13d, %edi
	call	p7_al_find
	testq	%rax, %rax
	js	3f
	call	p7_al_slot                          /* it was a "closed" one kept: we reuse it */
	movl	%r12d, (%r9)
	jmp	8f
3:	movl	%r13d, %edi
	movl	%r12d, %esi
	call	p7_al_put
	testq	%rax, %rax
	js	p7_ret
8:	movq	%r13, %rax
	jmp	p7_ret
97:	RET -9

p7_nb_slot:                                 /* rdi = fd -> rax = the address of the "no wait" flag (0 = none) */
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

h_fcntl:                                   /* (fd - translated, command, arg) */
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
	/* F_GETFD, F_SETFD, locks: fine */
	RET 0
3:	movq	%r12, %rdi                         /* F_GETFL */
	call	p7_nb_slot
	movl	$2, %ecx
	testq	%rax, %rax
	jz	1f
	cmpl	$0, (%rax)
	je	1f
	orl	$0x800, %ecx
1:	movl	%ecx, %eax
	jmp	p7_ret
4:	movq	%r12, %rdi                         /* F_SETFL: only O_NONBLOCK matters */
	call	p7_nb_slot
	testq	%rax, %rax
	jz	2f
	xorl	%ecx, %ecx
	testl	$0x800, %r14d
	setnz	%cl
	movl	%ecx, (%rax)
2:	RET 0
97:	RET -9

p7_info:                                   /* rdi = the path (in the program) -> rax = size * 2 + dir, -1 = does not exist */
	pushq	%rbx
	movq	%rdi, %rsi
	xorl	%edi, %edi
	T 14
	popq	%rbx
	ret

p7_stat_info:                              /* rdi = struct stat, rsi = info */
	pushq	%rbx
	movq	%rsi, %rbx
	movl	$0x81A4, %esi                      /* a file, rw-r--r-- */
	testl	$1, %ebx
	jz	1f
	movl	$0x41ED, %esi                      /* a directory, rwxr-xr-x */
1:	pushq	%rdi
	call	p7_stat_fill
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
	call	p7_good
	jc	98f
	testq	%r12, %r12
	js	97f
	movq	%r13, %rdi
	movl	$0x2190, %esi                      /* 0, 1, 2: a terminal */
	cmpq	$3, %r12
	jb	80f
	cmpq	$35, %r12
	jb	10f
	movl	$0xC1FF, %esi                      /* a socket */
	cmpq	$216, %r12
	jb	80f
	movl	$0x1180, %esi                      /* a pipe */
	cmpq	$332, %r12
	jb	80f
	movl	$0x0180, %esi                      /* eventfd, epoll */
	cmpq	$508, %r12
	jb	80f
	movl	$0x41ED, %esi                      /* a directory */
	cmpq	$616, %r12
	jb	80f
	jmp	97f
10:	movl	$3, %edi                           /* a file: its size */
	movq	%r12, %rsi
	T 14
	testq	%rax, %rax
	js	97f
	addq	%rax, %rax
	movq	%r13, %rdi
	movq	%rax, %rsi
	call	p7_stat_info
	RET 0
80:	call	p7_stat_fill
	RET 0
97:	RET -9
98:	RET -14

h_newfstatat:                              /* (dirfd, path, stat, flags) */
	testl	$0x1000, %ebx                      /* AT_EMPTY_PATH */
	jz	1f
	movq	%r14, %r13
	jmp	h_fstat
1:	movq	%r13, %r12
	movq	%r14, %r13
h_stat:                                    /* (path, stat) - and lstat */
	movq	%r13, %rdi
	movl	$144, %esi
	call	p7_good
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

h_faccessat:                               /* (dirfd, path, mode, flags) */
	movq	%r13, %r12
h_access:                                  /* (path, mode) */
	movq	%r12, %rdi
	call	p7_info
	testq	%rax, %rax
	js	97f
	RET 0
97:	RET -2

h_mkdirat:                                 /* (dirfd, path, mode) */
	movq	%r13, %r12
h_mkdir:                                   /* (path, mode) */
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

h_unlinkat:                                /* (dirfd, path, flags) */
	movq	%r13, %r12
	testl	$0x200, %r14d                      /* AT_REMOVEDIR */
	jnz	h_rmdir
h_unlink:                                  /* (path) */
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
h_rmdir:                                   /* (path): only when it is empty */
	movq	%r12, %rdi
	call	p7_info
	testq	%rax, %rax
	js	97f
	testl	$1, %eax
	jz	96f
	movl	$10, %edi
	movq	%r12, %rsi
	T 14
	testq	%rax, %rax
	js	95f
	RET 0
95:	RET -39
96:	RET -20
97:	RET -2
h_readlink:	RET -22

h_openat:                                  /* (dirfd, path, flags, mode) */
	movq	%r13, %r12
	movq	%r14, %r13
	movq	%rbx, %r14
h_open:                                    /* (path, flags, mode) */
	movq	%r12, %rdi
	call	p7_info
	movq	%rax, %rbp
	testq	%rbp, %rbp
	js	20f
	testl	$1, %ebp
	jz	10f
	testl	$0x43, %r13d                       /* a directory: only for reading */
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
	leaq	p7_dr_path(%rip), %rdi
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
10:	testl	$0x10000, %r13d                    /* O_DIRECTORY, but it is a file */
	jz	11f
	RET -20
11:	testl	$0x80, %r13d                       /* O_EXCL + O_CREAT, but it exists */
	jz	12f
	testl	$0x40, %r13d
	jz	12f
	RET -17
12:	testl	$0x400, %r13d                      /* O_APPEND on a file that exists: at its end */
	jz	30f
	testl	$3, %r13d
	jz	30f
	movl	$2, %edx
	jmp	31f
20:	testl	$0x40, %r13d                       /* does not exist: only O_CREAT makes it */
	jnz	30f
	RET -2
30:	xorl	%edx, %edx
	testl	$0x241, %r13d                      /* O_WRONLY, O_CREAT, O_TRUNC: a new file (O_RDWR alone = read) */
	setnz	%dl
31:	movl	$6, %edi
	movq	%r12, %rsi
	T 14
	testq	%rax, %rax
	js	39f
	leaq	p7_vf_on(%rip), %rcx               /* opened by the vfork child */
	cmpb	$0, (%rcx,%r15)
	je	p7_ret
	leal	-3(%rax), %ecx
	cmpl	$32, %ecx
	jae	p7_ret
	leaq	p7_vf_new(%rip), %rdx
	btsl	%ecx, (%rdx,%r15,4)
	jmp	p7_ret
39:	RET -2

h_lseek:                                   /* (fd, offset, whence) */
	cmpq	$600, %r12
	jb	1f
	cmpq	$616, %r12
	jae	1f
	leaq	-600(%r12), %rax                   /* a directory: only back to the start */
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

h_pread:                                   /* (fd, buf, n, offset): reads from there, the position stays */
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

h_getdents64:                              /* (fd, buf, count): the names in the directory, as struct linux_dirent64 */
	movq	%r12, %rax
	subq	$600, %rax
	cmpq	$16, %rax
	jae	97f
	leaq	p7_dr_g(%rip), %rcx
	cmpl	%r15d, (%rcx,%rax,4)
	jne	97f
	movq	%rax, %r12                         /* the directory slot */
	movq	%r13, %rdi
	movq	%r14, %rsi
	call	p7_good
	jc	98f
	leaq	p7_scr(%rip), %rcx                 /* the directory path in the scratch area (program memory), for the kernel */
	movq	(%rcx,%r15,8), %rdi
	movq	%r12, %rsi
	shlq	$8, %rsi
	leaq	p7_dr_path(%rip), %rax
	addq	%rax, %rsi
	movl	$256, %ecx
	rep movsb
	leaq	p7_dr_k(%rip), %rcx
	movl	(%rcx,%r12,4), %ebp                /* which name comes next */
	xorl	%ebx, %ebx                         /* how much we wrote */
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
3:	leal	27(%rcx), %edx                     /* 19 + name + 0, rounded to 8 */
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


/* ==== vfork + execve + wait4 (a shell starts programs), without copying memory ====
   vfork: the program continues as the "child" in the same task and the same memory (like the real vfork); its
   registers at vfork and its name table (dup) are kept. What the child closes is not really closed (only in its
   table).
   execve in the child: we start the new program (Elf4, with argv and env), give it fds 0, 1, 2 the way the
   child sees them (pipes, files), then the "parent" returns from vfork with its pid.
   _exit in the child: the parent returns the same way. wait4: waits for a child (the code comes from
   exit_group, or 11 = it crashed). */

h_vfork:
	xorl	%ebp, %ebp
p7_vf_enter:                               /* rbp = the child's new stack (clone with CLONE_VFORK), 0 = the same */
	leaq	p7_vf_on(%rip), %rax
	cmpb	$0, (%rax,%r15)
	jne	96f
	movb	$1, (%rax,%r15)
	movq	%r15, %rdi
	shlq	$7, %rdi
	leaq	p7_vf_r(%rip), %rax
	addq	%rax, %rdi
	xorl	%ecx, %ecx
1:	leaq	p7_vf_slot(%rip), %rax              /* the program's registers, from the syscall frame */
	movl	(%rax,%rcx,4), %eax
	movq	(%rsp,%rax), %rdx
	movq	%rdx, (%rdi,%rcx,8)
	incl	%ecx
	cmpl	$15, %ecx
	jb	1b
	movq	%r15, %rdi                         /* the parent's name table (dup) */
	shlq	$7, %rdi
	leaq	p7_vf_al(%rip), %rax
	addq	%rax, %rdi
	movq	%r15, %rsi
	shlq	$6, %rsi
	leaq	p7_al_from(%rip), %rax
	addq	%rax, %rsi
	movl	$64, %ecx
	rep movsb
	movq	%r15, %rsi
	shlq	$6, %rsi
	leaq	p7_al_to(%rip), %rax
	addq	%rax, %rsi
	movl	$64, %ecx
	rep movsb
	leaq	p7_vf_new(%rip), %rax
	movl	$0, (%rax,%r15,4)
	testq	%rbp, %rbp
	jz	2f
	movq	%rbp, 712(%rsp)                    /* the child on its own stack */
2:	RET 0
96:	RET -11

p7_vf_back:                              /* rax = what the parent gets from vfork */
	movq	%rax, %rbx
	leaq	p7_vf_new(%rip), %rax              /* the files opened by the child and not passed on: they are closed */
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
	movq	%r15, %rsi                         /* the parent's name table, back */
	shlq	$7, %rsi
	leaq	p7_vf_al(%rip), %rax
	addq	%rax, %rsi
	movq	%r15, %rdi
	shlq	$6, %rdi
	leaq	p7_al_from(%rip), %rax
	addq	%rax, %rdi
	movl	$64, %ecx
	rep movsb
	movq	%r15, %rdi
	shlq	$6, %rdi
	leaq	p7_al_to(%rip), %rax
	addq	%rax, %rdi
	movl	$64, %ecx
	rep movsb
	movq	%r15, %rsi                         /* the registers from vfork, into the current syscall frame */
	shlq	$7, %rsi
	leaq	p7_vf_r(%rip), %rax
	addq	%rax, %rsi
	xorl	%ecx, %ecx
3:	leaq	p7_vf_slot(%rip), %rax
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

p7_child_new:                                /* -> rax = a free slot in the children table, -1 */
	leaq	p7_child_t(%rip), %rcx
	xorl	%eax, %eax
1:	cmpl	$-1, (%rcx,%rax,4)
	je	9f
	incl	%eax
	cmpl	$32, %eax
	jb	1b
	movq	$-1, %rax
9:	ret

p7_ex_put:                                /* strings from the program (rsi = a pointer table) to p7_exb + rdx -> eax = how many */
	xorl	%eax, %eax
	testq	%rsi, %rsi
	jz	9f
	leaq	p7_exb(%rip), %rdi
	movabsq	$BASE, %r10
	movabsq	$BASE+0x80000000, %r11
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

h_execve:                                  /* (path, argv, envp) */
	leaq	p7_vf_on(%rip), %rax
	cmpb	$0, (%rax,%r15)
	je	95f                                /* without vfork: not yet */
	movq	%r12, %rdi
	call	p7_info
	testq	%rax, %rax
	js	97f
	testl	$1, %eax
	jnz	94f
	xorl	%edx, %edx
	movq	%r13, %rsi
	call	p7_ex_put
	movl	%eax, %ebx                         /* argc */
	movq	%r14, %rsi
	call	p7_ex_put
	movq	%rdx, %rbp                         /* how many bytes */
	testl	%ebx, %ebx
	jz	93f
	call	"Sched1.Lock"                      /* the new program does not start until it has its fds */
	leaq	p7_exb(%rip), %rdi
	movl	%ebp, %esi
	movl	%ebx, %edx
	call	"Elf4.Args"
	movl	$7, %edi
	movq	%r12, %rsi
	T 14
	testq	%rax, %rax
	js	90f
	movq	%rax, %r14                         /* the new task */
	movl	%r15d, %edi                        /* it begins in the same directory */
	movl	%r14d, %esi
	call	"Call1.Inherit"
	xorl	%edi, %edi                         /* if it was a Toor7 fairy, it did not take the arguments: we clear them */
	xorl	%esi, %esi
	xorl	%edx, %edx
	call	"Elf4.Args"
	xorl	%r13d, %r13d                       /* fds 0, 1, 2 the way the child sees them */
3:	movl	%r13d, %edi
	call	p7_fdt
	movslq	%eax, %rbp
	cmpq	%r13, %rbp
	je	6f
	testq	%rbp, %rbp
	js	6f
	leaq	-300(%rbp), %rax                   /* a pipe: the new program holds the end too */
	cmpq	$32, %rax
	jae	4f
	movq	%rax, %rdi
	shrq	$1, %rdi
	movl	%eax, %esi
	andl	$1, %esi
	movl	%r14d, %edx
	call	"Pipe1.Give"
	jmp	5f
4:	cmpq	$3, %rbp
	jb	5f
	cmpq	$35, %rbp
	jae	6f
	movl	%ebp, %edi                         /* a file: it passes to the new program */
	movl	%r14d, %esi
	call	"Call1.Give"
	leal	-3(%rbp), %ecx
	leaq	p7_vf_new(%rip), %rax
	btrl	%ecx, (%rax,%r15,4)
5:	movq	%r15, %rbx                         /* name k -> fd, in the new program's table */
	movq	%r14, %r15
	movl	%r13d, %edi
	movl	%ebp, %esi
	call	p7_al_put
	movq	%rbx, %r15
6:	incl	%r13d
	cmpl	$3, %r13d
	jb	3b
	call	p7_child_new
	testq	%rax, %rax
	js	7f
	leaq	p7_child_t(%rip), %rcx
	movl	%r14d, (%rcx,%rax,4)
	leaq	p7_child_p(%rip), %rcx
	movl	%r15d, (%rcx,%rax,4)
	leaq	p7_child_g(%rip), %rcx
	movl	$0, (%rcx,%rax,4)
	leaq	p7_child_s(%rip), %rcx
	movl	$0, (%rcx,%rax,4)
7:	call	"Sched1.Unlock"
	leaq	1(%r14), %rax
	jmp	p7_vf_back
90:	movq	%rax, %rbx                         /* Elf4: -1 does not exist, -4 no memory / tasks, otherwise not a good ELF */
	call	"Sched1.Unlock"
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

p7_vf_exit:                              /* _exit in the child (before execve): the parent gets an "ended" pid */
	call	p7_child_new
	testq	%rax, %rax
	js	1f
	leaq	p7_child_t(%rip), %rcx
	leal	100(%rax), %edx
	movl	%edx, (%rcx,%rax,4)
	leaq	p7_child_p(%rip), %rcx
	movl	%r15d, (%rcx,%rax,4)
	leaq	p7_child_g(%rip), %rcx
	movl	$1, (%rcx,%rax,4)
	movl	%r12d, %edx
	andl	$0xff, %edx
	shll	$8, %edx
	leaq	p7_child_s(%rip), %rcx
	movl	%edx, (%rcx,%rax,4)
	leaq	101(%rax), %rax
	jmp	p7_vf_back
1:	movq	$-11, %rax
	jmp	p7_vf_back

h_wait4:                                   /* (pid, status, options, rusage) */
1:	xorl	%ebx, %ebx                         /* do I have children? */
	movq	$-1, %rbp                          /* one that ended */
	xorl	%ecx, %ecx
2:	leaq	p7_child_t(%rip), %rax
	movl	(%rax,%rcx,4), %edx
	cmpl	$-1, %edx
	je	4f
	leaq	p7_child_p(%rip), %rax
	cmpl	%r15d, (%rax,%rcx,4)
	jne	4f
	testl	%r12d, %r12d
	jle	3f
	leal	1(%rdx), %eax
	cmpl	%r12d, %eax
	jne	4f
3:	movl	$1, %ebx
	leaq	p7_child_g(%rip), %rax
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
	call	p7_sleep
	jmp	1b
5:	testq	%r13, %r13
	jz	6f
	movq	%r13, %rdi
	movl	$4, %esi
	call	p7_good
	jc	6f
	leaq	p7_child_s(%rip), %rax
	movl	(%rax,%rbp,4), %eax
	movl	%eax, (%r13)
6:	leaq	p7_child_t(%rip), %rax
	movl	(%rax,%rbp,4), %edx
	movl	$-1, (%rax,%rbp,4)
	leal	1(%rdx), %eax
	jmp	p7_ret
97:	RET 0
98:	RET -10

p7_child_clean:                             /* edi = the task that ended: its child is "done"; its children (if it is a leader) are forgotten */
	leaq	p7_sig(%rip), %rax                 /* stopped with Ctrl+C: the state = the signal */
	movzbl	(%rax,%rdi), %r8d
	testl	%r8d, %r8d
	jz	7f
	movb	$0, (%rax,%rdi)
	jmp	2f
7:
	leaq	p7_codok(%rip), %rax
	movl	$0x0B, %r8d                        /* it crashed (SIGSEGV) */
	cmpb	$0, (%rax,%rdi)
	je	1f
	leaq	p7_code(%rip), %rax
	movl	(%rax,%rdi,4), %r8d
	shll	$8, %r8d
1:	leaq	p7_kind(%rip), %rax
	cmpb	$0, (%rax,%rdi)
	jne	2f
	leaq	p7_codok(%rip), %rax
	cmpb	$0, (%rax,%rdi)
	jne	2f
	xorl	%r8d, %r8d                         /* a Toor7 fairy: 0 */
2:	leaq	p7_codok(%rip), %rax
	movb	$0, (%rax,%rdi)
	xorl	%ecx, %ecx
3:	leaq	p7_child_t(%rip), %rax
	cmpl	%edi, (%rax,%rcx,4)
	jne	4f
	leaq	p7_child_g(%rip), %rdx
	cmpl	$0, (%rdx,%rcx,4)
	jne	4f
	movl	$1, (%rdx,%rcx,4)
	leaq	p7_child_s(%rip), %rdx
	movl	%r8d, (%rdx,%rcx,4)
4:	leaq	p7_child_p(%rip), %rax
	cmpl	%edi, (%rax,%rcx,4)
	jne	5f
	leaq	p7_child_t(%rip), %rax
	movl	$-1, (%rax,%rcx,4)
	leaq	p7_child_p(%rip), %rax
	movl	$-1, (%rax,%rcx,4)
5:	incl	%ecx
	cmpl	$32, %ecx
	jb	3b
	ret

	.section .rodata
	.align	4
p7_vf_slot:                                 /* where the program's registers are in the syscall frame: rip rflags rsp rdi rsi rdx r10 r8 r9 r15 r14 r13 r12
   rbp rbx */
	.long	704, 696, 712, 688, 680, 672, 664, 656, 648, 72, 80, 88, 96, 104, 112
	.align	8
p7_fdarg:                                  /* 1 = a1 is an fd (translated through the dup table) */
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
	.quad	h_zero
	.quad	h_nosys
	.quad	h_getcwd
	.quad	h_chdir
	.quad	h_nosys
	.quad	h_rename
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
	.quad	h_renameat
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
	.quad	h_renameat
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
s_p7_no:	.asciz	"bridge1: Linux call %d not there yet\n"
	.align	8
p7_uts:                                    /* struct utsname: 6 x 65 */
	.ascii	"Toor7"
	.fill	60, 1, 0
	.ascii	"toor7"
	.fill	60, 1, 0
	.ascii	"92"
	.fill	63, 1, 0
	.ascii	"Toor7 (Oberon + assembly)"
	.fill	40, 1, 0
	.ascii	"x86_64"
	.fill	59, 1, 0
	.fill	65, 1, 0

	.data
	.align	4
p7_sk_fairy:	.fill	16, 4, -1                  /* the Linux sockets: the task that has it (-1 = free) */
p7_sk_cell:	.fill	16, 4, -1                  /* the cube cell (-1 = not connected yet) */
p7_sk_kind:	.fill	16, 4, 0                   /* 1 TCP, 2 name (UDP -> Dns9) */
p7_sk_nb:	.fill	16, 4, 0                   /* SOCK_NONBLOCK */
p7_sa:	.fill	16 * 16, 1, 0                  /* the address the name socket sent to */
p7_ev_g:	.fill	16, 4, -1
p7_ev_nb:	.fill	16, 4, 0
p7_ev_sem:	.fill	16, 4, 0
p7_tv_nb:	.fill	32, 4, 0
p7_ep_g:	.fill	8, 4, -1
p7_ep_fd:	.fill	8 * 32, 4, -1
p7_ep_ev:	.fill	8 * 32, 4, 0
p7_al_from:	.fill	64 * 16, 4, -1             /* dup: the name (the program's), -1 = free */
p7_al_to:	.fill	64 * 16, 4, -1             /* ... and the real fd it leads to (-2 = closed, kept for other names) */
p7_dr_g:	.fill	16, 4, -1                  /* the open directories (fd 600..615): the group */
p7_dr_k:	.fill	16, 4, 0                   /* which name comes next */
p7_child_t:	.fill	32, 4, -1                  /* the children (execve): the task (100+ = it exited before execve), -1 = free */
p7_child_p:	.fill	32, 4, -1                  /* ... the parent (the group) */
p7_child_g:	.fill	32, 4, 0                   /* ... it ended */
p7_child_s:	.fill	32, 4, 0                   /* ... the state for wait4 */
	.bss
	.align	8
p7_brk:	.skip	64 * 8
p7_brk0:	.skip	64 * 8
p7_mtop:	.skip	64 * 8
p7_scr:	.skip	64 * 8
p7_fs:	.skip	64 * 8
p7_ep:	.skip	8
p7_told:	.skip	4
p7_kind:	.skip	64
p7_leader:	.skip	64
p7_thread:	.skip	64
	.align	8
p7_ctid:	.skip	64 * 8
p7_u:	.skip	64
p7_ev_c:	.skip	16 * 8
p7_ep_yes:	.skip	8 * 32 * 8
p7_sel:	.skip	64 * 256
p7_dr_path:	.skip	16 * 256                 /* the path of every open directory */
p7_vf_r:	.skip	64 * 128                 /* vfork: the parent's registers */
p7_vf_al:	.skip	64 * 128                 /* vfork: its name table (dup) */
p7_vf_new:	.skip	64 * 4                   /* vfork: the files opened by the child (bit fd - 3) */
p7_code:	.skip	64 * 4                       /* the exit code */
p7_exb:	.skip	1700                         /* argv + env for execve */
p7_vf_on:	.skip	64
p7_codok:	.skip	64
p7_kb_buf:	.skip	512                      /* the line from the keyboard */
p7_kb_r:	.skip	4
p7_kb_n:	.skip	4
p7_kb_wait:	.skip	1
p7_pr:	.skip	128                          /* the unfinished line on the screen (the prompt) */
p7_pr_n:	.skip	4
p7_sig:	.skip	64                           /* the signal the task was stopped with (Ctrl+C = 2) */
p7_kb_eof:	.skip	1
p7_anytime:	.skip	1
p7_intr:	.skip	1                            /* Ctrl+C for the shell itself */
	.text

/* ---- KLinux.Create2(k, entry, stack, nameAdr, quantum): like KSpace.Create, but rsp = 512 GB + stack ---- */
	.globl	"KLinux.Create2"
"KLinux.Create2":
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
	movabsq	$BASE, %rax
	pushq	$-1                                /* slot */
	pushq	%r9                                /* u */
	pushq	%r15                               /* quantum */
	pushq	%r14                               /* name */
	movl	%r12d, %edi
	addq	%rax, %rdi                         /* rip */
	movl	$0x23, %esi
	movl	$0x1B, %edx
	movl	%r13d, %ecx
	addq	%rax, %rcx                         /* rsp: the Linux start stack (argc) */
	xorl	%r8d, %r8d
	xorl	%r9d, %r9d
	call	create49
	addq	$32, %rsp
	testl	%eax, %eax
	js	9f
	leaq	used49(%rip), %rcx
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
