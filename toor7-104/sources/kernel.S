/* kernel.S - the Toor7 kernel: the egg (the start), the runtime, the scheduler glue and the panels, in
   assembly.
   Multiboot 1 (Limine, GRUB) or the handover from Toor7 Gate, then long mode (64 bits), SSE on, then it calls
   main() - the Oberon kernel (Kernel1).
   Serial port COM1: metal_putc, metal_puts. Asks the boot loader for the video card and maps 64 GB.
   GDT with segments for ring 3 and a TSS; exceptions 0-19 have their own handlers (exc18_N) that show the name,
   RIP, the error code, CR2 and the registers; #DF (8) runs on the separate stack IST1, so even a broken stack
   gives a message, not a reboot.
   Preemptive multitasking: the PIT at 1000 Hz on IRQ0 -> tim19, which saves all the registers + FPU/SSE and can
   switch the task.
   Ring 3, system calls, separate memory per program, ELF programs from the stick, the fairies' panels.
   Almost everything else is in Oberon (compiled with OLLX and linked next to this file):
   Kernel1 (main), Sched1 (the scheduler), Cube1 (the Cube, Styx in 3D), Net2 (the network: card, ARP, DHCP,
   TCP, the corners, the browser), Fat9 + Files2 (the USB xHCI stick + FAT32), Elf4 (the ELF loader), Call1 (the
   system calls), Panel1 (the panels), Keyboard1 (keyboard and mouse), Log1 (the text: serial + the log on F1),
   Memory1 (malloc/free), Screen1 + Ps2a (screen, PS/2), Update1 (updates over the network), Glue1, Sound1,
   Pipe1, Dns9, Remote1, Font1.
   What stays here: what cannot be written in Oberon - the start, the interrupts, the task switch, the page
   tables, copying into the program memory, the pixels of the panels; and bridge1.s, which translates the system
   calls of Linux programs into Toor7 calls.
   The first program comes from the stick (init=, by default INIT.ELF) and runs in ring 3; INIT.ELF is also
   inside the kernel and is written to the stick if it is missing.
   The name: Toor = root, reversed, written with two O.
   History: metal0 27.11.2026 (Pixipogo Metal) .. metal49 (the kernel became only assembly + Oberon) .. metal71
   / Toor7-76; this English edition: Toor7-77.
   Pion & Claude, 27.11.2026 / 15.12.2026 */
        .set MB_MAGIC, 0x1BADB002
        .set MB_FLAGS, 0x00010007          /* alignment, memory map, addresses in the header (works with ELF64 too) */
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
        .long 0, 0, 0, 32                  /* video: linear, the screen resolution, 32 bits */

        .globl _start32
_start32:
        cli
        mov $stack_top, %esp
        mov %ebx, mb_info                  /* the address of the multiboot structure (Limine) or of the handover (Gate) */
        mov %eax, mb_semn                  /* 0x50373750 = we came through Toor7 Gate */
        /* page tables: the first 64 GB identity mapped, with 2 MB pages */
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
        or $0x83, %eax                     /* present, write, large page */
        mov %eax, (%edi,%ecx,8)
        mov %ecx, %eax
        shr $11, %eax                      /* the upper half of the address (above 4 GB) */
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
        and $0xFFFFFFFB, %eax              /* no FPU emulation */
        or $0x80000002, %eax               /* paging + MP */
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
        call tss18_start                /* TSS + the IST1 stack for #DF */
        call metal_start                /* the window for the USB controller above 4 GB */
        call sched19_start               /* screen + IDT, 1000 Hz clock, tasks */
        call main
        call sched19_stop                /* back to a single task */
        call metal_ready                    /* the remaining files, to the stick */
        lea bye(%rip), %rdi
        call metal_puts
        mov $0x501, %dx                    /* exit from QEMU (isa-debug-exit), then halt */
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
bye:    .asciz "\n[Toor7: the program has ended]\n"
        .section .data
        .align 16
        .globl gdt
gdt:    .quad 0                            /* 0x00 */
        .quad 0x00AF9A000000FFFF           /* 0x08 code 64, kernel */
        .quad 0x00CF92000000FFFF           /* 0x10 data, kernel */
        .quad 0x00CFF2000000FFFF           /* 0x18 data, ring 3 (the order sysret wants) */
        .quad 0x00AFFA000000FFFF           /* 0x20 code 64, ring 3 */
gdt_tss:.quad 0, 0                         /* 0x28 TSS (16 bytes, filled in by tss18_start) */
gdt_tss2:.quad 0, 0                        /* 0x38 the TSS of the second processor (twin1.s) */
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
        .globl mb_semn
mb_semn: .skip 8
        .align 16
        .skip 65536
stack_top:
	.text
/* ===================== the kernel runtime, written in assembly =====================
   It replaces everything that was left of the old runtime (compiled C, inherited from Pixipogo):
     metal_start    - mouse=, the screen, the window for the USB controller above 4 GB
     video_start    - the screen from the multiboot map (or the Bochs card in QEMU)
     arg, timezone  - values from the command line (name=N, tz=+H:MM)
     irq_c          - the PS/2 interrupts (the rk / rm queues) and the end of interrupt (PIC)
     putchar17      - the boot text: serial + 8x8 letters enlarged on the screen, until the graphic screen is up
     printf, vprintf17, puts, memset, strlen, strcpy
   The interrupt routines (irq_comun, irq_N) are the ones from before, moved here.
   Pion & Claude, 11.12.2026 */

	.text
/* ---- the interrupt routines (unchanged) ---- */
/* the interrupt routines: save the registers and FPU/SSE, call irq_c(vector) */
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



/* ---- memory and strings ---- */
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

	.globl	metal_ready
	.globl	net_task
metal_ready:
net_task:
	ret

/* ---- the interrupts ---- */
	.globl	irq_c
irq_c:                                     /* rdi = the vector */
	cmpq	$31, %rdi
	ja	1f
	movq	%rdi, %rsi                         /* an exception without its own routine: we stop everything */
	leaq	exc48(%rip), %rdi
	xorl	%eax, %eax
	andq	$-16, %rsp
	call	printf
9:	cli
	hlt
	jmp	9b
1:	incl	nirq(%rip)
	cmpq	$33, %rdi                          /* IRQ1 keyboard, IRQ12 mouse */
	je	2f
	cmpq	$44, %rdi
	jne	5f
2:	movl	$4, %r8d                           /* at most 4 bytes at once */
3:	inb	$0x64, %al
	testb	$1, %al
	jz	5f
	movb	%al, %cl
	inb	$0x60, %al
	testb	$0x20, %cl
	jnz	4f
	movzbl	rkw(%rip), %ecx                    /* keyboard */
	leaq	rk(%rip), %rdx
	movb	%al, (%rdx,%rcx)
	incb	rkw(%rip)
	jmp	6f
4:	movzbl	rmw(%rip), %ecx                    /* mouse: the byte and when it came (TSC) */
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

/* ---- the command line ---- */
cmdline_find:                          /* rdx = the address of the command line or 0; from the Gate (handover+8) or multiboot (+16) */
	xorl	%edx, %edx
	movq	mb_info(%rip), %rcx
	testq	%rcx, %rcx
	jz	9f
	cmpl	$0x50373750, mb_semn(%rip)
	jne	1f
	movl	8(%rcx), %edx
	ret
1:	testb	$4, (%rcx)
	jz	9f
	movl	16(%rcx), %edx
9:	ret

	.globl	arg
arg:                                       /* (name, default): the value of "name=N" (signed), or the default */
	movl	%esi, %eax
	call	cmdline_find                   /* rdx = the line (or 0) */
	testq	%rdx, %rdx
	jz	9f
	movq	%rdx, %r8                          /* the start of the line */
	xorl	%r10d, %r10d                       /* the length of the name */
1:	cmpb	$0, (%rdi,%r10)
	je	2f
	incq	%r10
	jmp	1b
2:	cmpb	$0, (%rdx)
	je	9f
	cmpq	%r8, %rdx                          /* at the start or after a space */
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

	.globl	timezone
timezone:                                       /* the time zone from "tz=+H:MM" (or "ora=+H:MM"), in minutes */
	xorl	%eax, %eax
	call	cmdline_find
	testq	%rdx, %rdx
	jz	9f
1:	cmpb	$0, (%rdx)
	je	9f
	cmpb	$'t', (%rdx)                       /* "tz=" (English) */
	jne	10f
	cmpb	$'z', 1(%rdx)
	jne	10f
	cmpb	$'=', 2(%rdx)
	jne	10f
	addq	$3, %rdx
	jmp	31f
10:	cmpb	$'o', (%rdx)                       /* "ora=" (Romanian, still understood) */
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
31:	movl	$1, %r8d
	cmpb	$'-', (%rdx)
	jne	4f
	movl	$-1, %r8d
	incq	%rdx
	jmp	5f
4:	cmpb	$'+', (%rdx)
	jne	5f
	incq	%rdx
5:	xorl	%esi, %esi                         /* hours */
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
	xorl	%eax, %eax                         /* minutes */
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

/* ---- the screen ---- */
	.globl	video_start
video_start:                            /* 1 if we have a 32-bit graphic screen */
	movl	$1, %eax
	cmpq	$0, lfb(%rip)
	jne	9f
	movq	mb_info(%rip), %rax
	testq	%rax, %rax
	jz	5f
	cmpl	$0x50373750, mb_semn(%rip)
	je	vp7_gate
	testb	$16, 1(%rax)                       /* bit 12: framebuffer */
	jz	5f
	cmpb	$1, 109(%rax)                      /* RGB */
	jne	5f
	cmpb	$32, 108(%rax)                     /* 32 bits */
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
	movl	%edx, fwidth(%rip)
	movl	%esi, fheight(%rip)
	shrl	$2, %edi
	movl	%edi, fstep(%rip)
	movzbl	110(%rax), %ecx                    /* the position of red */
	movl	%ecx, vpoz0(%rip)
	movzbl	112(%rax), %edx
	movl	%edx, vpoz1(%rip)
	movzbl	114(%rax), %edx
	movl	%edx, vpoz2(%rip)
	xorl	%eax, %eax                         /* red low (0) and blue at 16: we swap */
	testl	%ecx, %ecx
	jnz	1f
	cmpl	$16, %edx
	jne	1f
	movl	$1, %eax
1:	movl	%eax, rosu_jos(%rip)
	movl	$1, %eax
9:	ret
vp7_gate:                                /* the screen given by the Gate: address 24, pitch 32, width 36, height 40, format 44 (0 RGBx, 1 BGRx) */
	movq	24(%rax), %rcx
	testq	%rcx, %rcx
	jz	5f
	movq	%rcx, lfb(%rip)
	movl	36(%rax), %ecx
	movl	%ecx, fwidth(%rip)
	movl	40(%rax), %ecx
	movl	%ecx, fheight(%rip)
	movl	32(%rax), %ecx
	shrl	$2, %ecx
	movl	%ecx, fstep(%rip)
	movl	$8, vpoz1(%rip)
	cmpl	$0, 44(%rax)
	jne	vp7_bgr
	movl	$0, vpoz0(%rip)
	movl	$16, vpoz2(%rip)
	movl	$1, rosu_jos(%rip)
	movl	$1, %eax
	ret
vp7_bgr:
	movl	$16, vpoz0(%rip)
	movl	$0, vpoz2(%rip)
	movl	$0, rosu_jos(%rip)
	movl	$1, %eax
	ret
5:	movl	$0x80000000, %r8d                  /* no map: the Bochs card (1234:1111) in QEMU, on buses 0..255 */
6:	movl	%r8d, %eax
	movw	$0xCF8, %dx
	outl	%eax, %dx
	movw	$0xCFC, %dx
	inl	%dx, %eax
	cmpl	$0x11111234, %eax
	je	7f
	addl	$0x800, %r8d                       /* the next device */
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
	movw	$0x1CE, %dx                        /* VBE: off, width, height, 32 bpp, on with LFB */
	movw	$4, %ax
	outw	%ax, %dx
	incw	%dx
	xorl	%eax, %eax
	outw	%ax, %dx
	decw	%dx
	movw	$1, %ax
	outw	%ax, %dx
	incw	%dx
	movw	fwidth(%rip), %ax
	outw	%ax, %dx
	decw	%dx
	movw	$2, %ax
	outw	%ax, %dx
	incw	%dx
	movw	fheight(%rip), %ax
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
	movl	fwidth(%rip), %eax
	movl	%eax, fstep(%rip)
	movl	$1, %eax
	ret
8:	xorl	%eax, %eax
	ret

	.data
	.align	4
col97:	.long	0x16042A, 0xC9A75D, 0xFFD968, 0x5A2C8E, 0xD4A017   /* Toor7-97, as Byz7: the ground, the letters, the pointer, a panel, the panel of now */
	.text
	.globl	metal_start
metal_start:                            /* before main: mouse=, the screen, the USB window */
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
	call	video_start
	testl	%eax, %eax
	jz	2f
	cmpl	$0, rosu_jos(%rip)                 /* red below: the colours of the kernel turn too */
	je	8f
	leaq	col97(%rip), %rcx
	movl	$5, %edx
7:	movl	(%rcx), %eax
	bswapl	%eax
	rorl	$8, %eax
	movl	%eax, (%rcx)
	addq	$4, %rcx
	decl	%edx
	jnz	7b
8:
	call	timezone
	leaq	s_empty(%rip), %rcx
	cmpl	$0, rosu_jos(%rip)
	je	3f
	leaq	s_switch(%rip), %rcx
3:	pushq	%rax                               /* argument 8: timezone (the stack stays aligned to 16) */
	pushq	%rcx                               /* argument 7: " (switch...)" */
	leaq	s_screen(%rip), %rdi
	movl	fwidth(%rip), %esi
	movl	fheight(%rip), %edx
	movl	vpoz0(%rip), %ecx
	movl	vpoz1(%rip), %r8d
	movl	vpoz2(%rip), %r9d
	xorl	%eax, %eax
	call	printf
	addq	$16, %rsp
2:	movl	$0x80000000, %ebx                  /* the xHCI USB controller (0C0330) with a BAR above 4 GB: we see it at 0xFFC00000 */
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
5:	addl	$0x100, %ebx                       /* the next function (buses 0..7) */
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
	cmpl	$4, %eax                           /* 64 bits? */
	jne	9f
	leal	0x14(%rbx), %eax
	movw	$0xCF8, %dx
	outl	%eax, %dx
	movw	$0xCFC, %dx
	inl	%dx, %eax
	testl	%eax, %eax
	jz	9f                                 /* below 4 GB: nothing to do */
	shlq	$32, %rax
	movl	%r12d, %esi
	andl	$-16, %esi
	orq	%rax, %rsi                         /* the physical address */
	movq	%rsi, %rax
	andq	$-0x200000, %rax
	leaq	pd0(%rip), %rcx
	leaq	0x9B(%rax), %rdx                   /* 2 MB, present, write, PWT+PCD */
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

/* ---- the boot text ---- */
	.globl	putchar17
putchar17:                                 /* serial; until the graphic screen, on the screen too (8x8 letters enlarged twice) */
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	movl	%edi, %ebx
	cmpl	$27, %edi                          /* ESC ... BEL: terminal sequences are not written */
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
	movl	$1, cinit(%rip)                    /* the first time: the screen, filled with the background */
	call	video_start
	testl	%eax, %eax
	jnz	4f
	movl	$2, cinit(%rip)
	jmp	99f
4:	xorl	%edi, %edi
	movl	fheight(%rip), %esi
	call	clear48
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
	/* a letter: 16 x 16 pixels, row cy * 18 + 1 */
	movl	cy48(%rip), %eax
	imull	$18, %eax, %eax
	incl	%eax                               /* y */
	movslq	fstep(%rip), %r8
	movslq	%eax, %rax
	imulq	%r8, %rax
	movslq	cx48(%rip), %rcx
	shlq	$4, %rcx
	addq	%rcx, %rax
	shlq	$2, %rax
	addq	lfb(%rip), %rax                    /* top left */
	shlq	$2, %r8                            /* the pitch, in bytes */
	leaq	font8(%rip), %r9
	movslq	%ebx, %rcx
	leaq	(%r9,%rcx,8), %r9                  /* the 8 rows of the letter */
	xorl	%r10d, %r10d                       /* row 0..15 */
8:	movl	%r10d, %ecx
	shrl	$1, %ecx
	movzbl	(%r9,%rcx), %r11d
	xorl	%ecx, %ecx                         /* column 0..7, 2 pixels each */
9:	movl	col97(%rip), %edx
	btl	%ecx, %r11d
	jnc	10f
	movl	col97+4(%rip), %edx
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
	movl	fwidth(%rip), %eax
	shrl	$4, %eax
	cmpl	%eax, cx48(%rip)
	jl	20f
	movl	$0, cx48(%rip)
	incl	cy48(%rip)
20:	movl	fheight(%rip), %eax                    /* after the last row: we move everything up by 18 pixels */
	xorl	%edx, %edx
	movl	$18, %ecx
	divl	%ecx
	movl	%eax, %r12d                        /* text rows */
	cmpl	%r12d, cy48(%rip)
	jl	99f
	leal	-1(%r12), %r13d
	imull	$18, %r13d, %r13d                  /* the pixels to move */
	movslq	fstep(%rip), %r8
	shlq	$2, %r8
	movq	lfb(%rip), %rdi
	movq	%r8, %rax
	imulq	$18, %rax
	leaq	(%rdi,%rax), %rsi
	xorl	%r9d, %r9d
21:	cmpl	%r13d, %r9d
	jge	22f
	movslq	fwidth(%rip), %rcx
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
	movl	fheight(%rip), %esi
	call	clear48
	decl	%r12d
	movl	%r12d, cy48(%rip)
99:	movl	%ebx, %eax
	popq	%r13
	popq	%r12
	popq	%rbx
	ret

clear48:                                  /* screen rows edi .. esi-1: background */
	movslq	fstep(%rip), %r8
	shlq	$2, %r8
1:	cmpl	%esi, %edi
	jge	3f
	movslq	%edi, %rax
	imulq	%r8, %rax
	addq	lfb(%rip), %rax
	movl	fwidth(%rip), %ecx
2:	movl	col97(%rip), %r9d
	movl	%r9d, (%rax)
	addq	$4, %rax
	decl	%ecx
	jnz	2b
	incl	%edi
	jmp	1b
3:	ret

	.globl	puts
puts:                                      /* the string + '\n' (through putchar: serial + the kernel log) */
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
printf:                                    /* printf(fmt, ...): makes a va_list and calls vprintf (with the lock, from the scheduler) */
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
	movl	$8, -32(%rbp)                      /* gp_offset: fmt is already taken */
	movl	$48, -28(%rbp)                     /* fp_offset */
	leaq	-32(%rbp), %rsi
	call	vprintf
	leave
	ret

/* vprintf17(fmt, ap): %d %i %u %x %X %p %s %c %g %%, with width (N or *), '-', '0', 'l'/'ll'/'z'. rbx fmt, r12
   ap, r13 how many characters, r14d the width, r15d: bit0 '-', bit1 '0', bit2 long */
	.globl	vprintf17
vprintf17:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	pushq	%r14
	pushq	%r15
	subq	$56, %rsp                          /* -96(%rbp) .. : the number buffer (40 bytes) */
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
12:	movzbl	(%rbx), %eax                       /* flags */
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
15:	movzbl	(%rbx), %eax                       /* the width, as digits */
	subl	$'0', %eax
	cmpl	$9, %eax
	ja	16f
	imull	$10, %r14d, %r14d
	addl	%eax, %r14d
	incq	%rbx
	jmp	15b
16:	cmpb	$'.', (%rbx)                       /* the precision: we skip it */
	jne	17f
161:	incq	%rbx
	movzbl	(%rbx), %eax
	subl	$'0', %eax
	cmpl	$9, %eax
	jbe	161b
17:	movzbl	(%rbx), %eax                       /* the size */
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
	movl	$'%', %edi                         /* '%' at the end */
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
	movl	%eax, %edi                         /* %% or unknown: we write it */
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
23:	call	gp48                               /* %p: 0x + hex */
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
	movl	%r14d, %ecx                        /* spaces in front (right aligned) */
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
244:	cmpl	$0, -68(%rbp)                      /* left aligned: spaces after */
	jle	10b
	movl	$' ', %edi
	call	pc48
	decl	-68(%rbp)
	jmp	244b
25:	call	gp48                               /* %c */
	movzbl	%al, %edi
	call	pc48
	jmp	10b
26:	call	fp48                               /* %g: a real number, at most 6 decimals (without the trailing zeros) */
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

pc48:                                      /* one character (edi) through putchar; we count */
	incl	%r13d
	jmp	putchar

gp48:                                      /* the next integer argument from the va_list (r12) -> rax */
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

fp48:                                      /* the next real argument -> xmm0 */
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

num48:                                     /* rax unsigned, r8d negative, r9d the base; the width r14d, the flags r15d */
	pushq	%rbx
	pushq	%r12
	subq	$40, %rsp                          /* the digits, from the end */
	movq	%rax, %rcx
	xorl	%r12d, %r12d                       /* how many digits */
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
	movl	%r14d, %ebx                        /* how much we pad */
	subl	%r12d, %ebx
	subl	%r8d, %ebx
	testl	$3, %r15d                          /* no '-' and no '0': spaces in front */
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
3:	testl	$1, %r15d                          /* '0' (no '-'): zeros */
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
5:	testl	$1, %r15d                          /* '-': spaces after */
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

pc48r:                                     /* pc48 with the registers of num48 kept (r8, r9 are lost in putchar) */
	pushq	%r8
	pushq	%r9
	subq	$8, %rsp
	call	pc48
	addq	$8, %rsp
	popq	%r9
	popq	%r8
	ret

real48:                                    /* xmm0: [-]integer[.decimals] */
	subq	$24, %rsp
	pxor	%xmm1, %xmm1
	ucomisd	%xmm1, %xmm0
	jae	1f
	movl	$'-', %edi
	movsd	%xmm0, (%rsp)
	call	pc48
	movsd	(%rsp), %xmm0
	movsd	sign48(%rip), %xmm1
	xorpd	%xmm1, %xmm0
1:	cvttsd2si %xmm0, %rax                      /* the integer part */
	cvtsi2sd %rax, %xmm1
	subsd	%xmm1, %xmm0
	mulsd	million48(%rip), %xmm0
	addsd	half48(%rip), %xmm0
	cvttsd2si %xmm0, %rcx                      /* the decimals, as a 6-digit integer */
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
	movl	$6, %edx                           /* we remove the trailing zeros */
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
	movl	8(%rsp), %r14d                     /* with leading zeros, as many as the decimals */
	movl	$2, %r15d
	xorl	%r8d, %r8d
	movl	$10, %r9d
	call	num48
9:	addq	$24, %rsp
	ret

/* ---- data ---- */
	.section .rodata
exc48:	.asciz	"\nToor7: exception %d - stopping\n"
s_mouse:	.asciz	"mouse"
s_empty:	.asciz	""
s_switch:	.asciz	" (swapping red and blue)"
s_screen:	.asciz	"Toor7: screen %d x %d, red at bit %d, green %d, blue %d%s; time zone %d min\n"
s_usb:	.asciz	"Toor7: the USB controller is at %p (above 4 GB), also seen at %x\n"
s_null:	.asciz	"(null)"
s_sound:	.asciz	"sound"
hexa48:	.asciz	"0123456789abcdef"
	.p2align 4
sign48:	.quad	0x8000000000000000, 0
million48:	.double	1000000.0
half48:	.double	0.5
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
	.globl	fwidth
	.globl	fheight
	.globl	fstep
	.globl	mouse_k
	.globl	stdin
	.globl	stderr
	.p2align 3
fwidth:	.long	1280
fheight:	.long	720
fstep:	.long	1280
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

/* ===================== TSS and exceptions ===================== */
	.text
	.globl	tss18_start
tss18_start:                            /* writes the TSS descriptor into the GDT and loads it */
	lea	tss18(%rip), %rax
	mov	%rax, %rdx
	shl	$16, %rdx
	mov	$0xFFFFFF0000, %rcx
	and	%rcx, %rdx                  /* base 0..23 -> bits 16..39 */
	or	$103, %rdx                  /* limit = 103 */
	mov	$0x890000000000, %rcx       /* present, available 64-bit TSS */
	or	%rcx, %rdx
	mov	%rax, %rcx
	shr	$24, %rcx
	and	$0xFF, %rcx
	shl	$56, %rcx                   /* base 24..31 */
	or	%rcx, %rdx
	mov	%rdx, gdt_tss(%rip)
	mov	%rax, %rcx
	shr	$32, %rcx
	mov	%rcx, gdt_tss+8(%rip)       /* base 32..63 */
	lea	ist18_top(%rip), %rax
	mov	%rax, tss18+36(%rip)        /* IST1 */
	lea	stack_top(%rip), %rax
	mov	%rax, tss18+4(%rip)         /* RSP0 (for ring 3, later) */
	movw	$104, tss18+102(%rip)       /* no IO port map */
	mov	$0x28, %ax
	ltr	%ax
	ret

exc18_comun:                               /* stack: vector, error code, the processor frame */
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
	str	%ax                         /* Toor7-103: on the second processor? (twin1.s) */
	cmpw	$0x38, %ax
	je	tw_exc
	mov	%rsp, %rdi
	call	link_exc                    /* Toor7-93: a program that takes care of its own traps (the Oberon) goes on at its handler */
	test	%eax, %eax
	jnz	2f
	mov	%rsp, %rdi
	and	$-16, %rsp
	call	exc20_report                /* ring 3 -> stops the task; kernel -> stops everything */
1:	cli
	hlt
	jmp	1b
2:	popq	%r15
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
	addq	$16, %rsp
	iretq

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
ist18_top:
	.text

# ---- the report of an exception in the kernel, in assembly (it was exc18.c, C) ----
/* exc18_report(frame): the frame left by exc18_comun - r15 r14 r13 r12 r11 r10 r9 r8 rbp rdi rsi rdx rcx rbx
   rax (0..112), vec 120, err 128, rip 136, cs 144, rflags 152, rsp 160, ss 168. Writes everything and stops the
   system. */
	.text
	.globl	exc18_report
exc18_report:
	movq	%rdi, %rbx
	andq	$-16, %rsp
	movq	%cr2, %r12
	movq	120(%rbx), %rsi
	movl	%esi, %eax
	andl	$31, %eax
	leaq	name49x(%rip), %rcx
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
	movq	128(%rbx), %rax                    /* page fault: what kind */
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
	cmpq	$8, 120(%rbx)                      /* a double fault has only a small stack: no drawing */
	je	5f
	movl	$0, panel49(%rip)                  /* Toor7-88: the report on the screen too (before, only on the serial port) */
	call	"Kernel1.Draw"
5:	cli
	hlt
	jmp	5b

	.section .rodata
e1:	.asciz	"\n\n=== Toor7: EXCEPTION %d  %s ===\n"
e2:	.asciz	"RIP=%p  (address of the instruction)\n"
e3:	.asciz	"error code=%x  CS=%x  RFLAGS=%x\n"
e4:	.asciz	"RSP=%p  SS=%x\n"
e5:	.asciz	"CR2=%p  (the faulting address)  %s, %s, %s\n"
e6:	.asciz	"RAX=%p RBX=%p RCX=%p RDX=%p\n"
e7:	.asciz	"RSI=%p RDI=%p RBP=%p\n"
e8:	.asciz	"R8=%p R9=%p R10=%p R11=%p\n"
e9:	.asciz	"R12=%p R13=%p R14=%p R15=%p\n"
e10:	.asciz	"=== system stopped ===\n"
p0:	.asciz	"page not present"
p1:	.asciz	"page present (protection)"
w0:	.asciz	"on read"
w1:	.asciz	"on write"
u0:	.asciz	"from the kernel"
u1:	.asciz	"from ring 3"
x0:	.asciz	"#DE divide by zero"
x1:	.asciz	"#DB debug"
x2:	.asciz	"NMI"
x3:	.asciz	"#BP breakpoint"
x4:	.asciz	"#OF overflow"
x5:	.asciz	"#BR bound range"
x6:	.asciz	"#UD invalid opcode"
x7:	.asciz	"#NM FPU not available"
x8:	.asciz	"#DF double fault"
xq:	.asciz	"?"
x10:	.asciz	"#TS invalid TSS"
x11:	.asciz	"#NP segment not present"
x12:	.asciz	"#SS stack fault"
x13:	.asciz	"#GP general protection"
x14:	.asciz	"#PF page fault"
x16:	.asciz	"#MF FPU error"
x17:	.asciz	"#AC alignment check"
x18:	.asciz	"#MC machine check"
x19:	.asciz	"#XM SSE error"
x20:	.asciz	"#VE virtualization"
x21:	.asciz	"#CP control protection"
	.p2align 3
name49x:
	.quad	x0-name49x, x1-name49x, x2-name49x, x3-name49x, x4-name49x, x5-name49x, x6-name49x, x7-name49x
	.quad	x8-name49x, xq-name49x, x10-name49x, x11-name49x, x12-name49x, x13-name49x, x14-name49x, xq-name49x
	.quad	x16-name49x, x17-name49x, x18-name49x, x19-name49x, x20-name49x, x21-name49x, xq-name49x, xq-name49x
	.quad	xq-name49x, xq-name49x, xq-name49x, xq-name49x, xq-name49x, xq-name49x, xq-name49x, xq-name49x
	.text

/* ===================== switching the tasks =====================
   The decision is in Oberon (Sched1.Tick); here the registers are only saved and put back. */
	.text
	.globl	tim19
tim19:                                     /* vector 32: the clock (IRQ0) or yield19 (int $32) */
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
	call	p7_watchdog                   /* the watchdog - kernel locked for 3 s? write on the screen where */
	movq	%rsp, %rdi
	movq	%rsp, %rax
	shrq	$32, %rax
	jnz	tim32_too_high              /* the stacks are below 4 GB: the scheduler keeps the addresses in INTEGER */
	call	"Sched1.Tick"                /* Oberon: returns the stack of the task that continues */
	movl	%eax, %eax                  /* INTEGER -> a 64-bit address */
	movq	%rax, %rsp
	call	p7_fs_switch              /* the FS of the Linux program that continues */
	call	link_tick                 /* Toor7-93: Ctrl+C for a command of the Oberon */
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

	.globl	task19_start
task19_start:                           /* the first start of a new task */
	movq	%r13, %rdi
	call	*%r12
	call	exit19
1:	hlt
	jmp	1b

/* THE WATCHDOG. At every clock tick (not on yields): if the kernel has held Sched1.Lock for 3 s, something got
   stuck with switching off - we write to the log the task and the address (rip) where the processor was, draw
   the screen and go on (only once). On the laptop we have no serial port: this is how we see where. */
p7_watchdog:
	cmpb	$0, "Sched1.yielding"(%rip)
	jne	9f
	cmpb	$0, pz_ready(%rip)
	jne	9f
	cmpl	$0, "Sched1.noSwitch"(%rip)
	je	1f
	incl	pz_lock(%rip)
	cmpl	$3000, pz_lock(%rip)
	jb	9f
	movb	$1, pz_ready(%rip)
	leaq	s_pz(%rip), %rdi
	movl	"Sched1.current"(%rip), %esi
	movq	640(%rsp), %rdx                    /* the interrupted rip (the processor frame, above the registers) */
	movl	648(%rsp), %ecx
	andl	$3, %ecx
	movl	"Sched1.noSwitch"(%rip), %r8d
	xorl	%eax, %eax
	call	printf
	subq	$8, %rsp
	call	"Kernel1.Draw"
	addq	$8, %rsp
	ret
1:	movl	$0, pz_lock(%rip)
9:	ret

tim32_too_high:                            /* should never happen */
	cli
2:	hlt
	jmp	2b

/* ---- KSched: what cannot be written in Oberon ---- */
	.globl	"KSched.Cli"
"KSched.Cli":                            /* returns rflags, then cli */
	pushfq
	popq	%rax
	cli
	ret
	.globl	"KSched.Flags"
"KSched.Flags":                          /* sti only if IF was on in rflags (edi) */
	testl	$0x200, %edi
	jz	3f
	sti
3:	ret
	.globl	"KSched.Int32"
"KSched.Int32":
	int	$32
	ret
	.globl	"KSched.Hlt"
"KSched.Hlt":
	sti
	hlt
	ret
	.globl	"KSched.Rest"
"KSched.Rest":                           /* (deep): idle; Toor7-87: hlt only where we know it wakes up */
	testb	$1, %dil
	jnz	"KSched.Hlt"
	sti
	movl	$200, %eax
1:	pause
	decl	%eax
	jnz	1b
	ret
	.globl	"KSched.Virtual"
"KSched.Virtual":                        /* CPUID 1, ECX bit 31: a hypervisor */
	pushq	%rbx
	movl	$1, %eax
	xorl	%ecx, %ecx
	cpuid
	movl	%ecx, %eax
	shrl	$31, %eax
	popq	%rbx
	ret

/* ===================== the entry of the system calls ===================== */
	.text
	.globl	sys21_entry
sys21_entry:                             /* syscall: rcx = the program's rip, r11 = rflags, IF=0 */
	movq	%rsp, sys21_rsp_u(%rip)     /* the ring 3 stack, kept for a moment (a single processor, IF=0) */
	movq	tss18+4(%rip), %rsp         /* the kernel stack of the task (TSS.rsp0) */
	pushq	sys21_rsp_u(%rip)
	pushq	%rcx
	pushq	%r11
	pushq	%rdi
	pushq	%rsi
	pushq	%rdx
	pushq	%r10
	pushq	%r8
	pushq	%r9
	subq	$520, %rsp                  /* 9*8 + 520 = 592: the stack stays aligned to 16 */
	fxsave	(%rsp)                      /* the program's SSE registers stay untouched */
	sti                                 /* the call can be interrupted by the clock and can sleep */
	cld
	movq	%r10, %rcx                  /* the 4th argument */
	movq	%rax, %r9                   /* the call number = the 6th C argument */
	movl	%eax, "Watch1.call"(%rip)   /* for the line in the corner (Watch1) */
	call	p7_enter                    /* the bridge (Linux programs) or, for fairies, sys21_c */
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
	popq	%rsp                        /* back on the ring 3 stack */
	sysretq

	.bss
	.align	8
sys21_rsp_u:	.skip	8
	.text
/* ===================== pieces of the runtime rewritten in assembly =====================
   memcpy, putting a frame on the screen (to_screen43) and waiting with the TSC (wait43) - they were in the old
   C runtime, tied to GL, sound and network, which Toor7 does not use.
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

	.globl	to_screen43
to_screen43:                                /* the frame (w x h, 4 bytes) from rdi to the screen, row by row */
	pushq	%rbx
	movq	lfb(%rip), %r8
	testq	%r8, %r8
	jz	3f
	movl	fheight(%rip), %r9d                    /* rows */
	movslq	fstep(%rip), %r10
	shlq	$2, %r10                           /* the screen pitch, in bytes */
	movl	fwidth(%rip), %r11d
	movl	rosu_jos(%rip), %ebx
1:	testl	%r9d, %r9d
	jz	3f
	movq	%r8, %rdx                          /* the start of the row on the screen */
	movl	%r11d, %ecx
	testl	%ebx, %ebx                         /* Toor7-89: no swapping of colours: the row in one piece */
	jnz	2f
	movq	%rdi, %rsi
	movq	%rdx, %rdi
	rep movsl
	movq	%rsi, %rdi
	jmp	5f
2:	movl	(%rdi), %eax
	testl	%ebx, %ebx
	jz	4f
	bswapl	%eax                               /* red low: 00RRGGBB -> 00BBGGRR */
	rorl	$8, %eax
4:	movl	%eax, (%rdx)
	addq	$4, %rdi
	addq	$4, %rdx
	decl	%ecx
	jnz	2b
5:	addq	%r10, %r8
	decl	%r9d
	jmp	1b
3:	popq	%rbx
	ret

	.globl	wait43
wait43:                                /* waits edi microseconds, with the TSC (no scheduler) */
	rdtsc
	shlq	$32, %rdx
	orq	%rdx, %rax
	movq	%rax, %r8
	movl	%edi, %eax
	movq	tsc_ms(%rip), %rcx
	testq	%rcx, %rcx
	jnz	1f
	movq	$1000000, %rcx                     /* TSC unknown: ~1 GHz */
1:	mulq	%rcx
	movq	$1000, %rcx
	divq	%rcx
	addq	%rax, %r8                          /* the target */
2:	pause
	rdtsc
	shlq	$32, %rdx
	orq	%rdx, %rax
	cmpq	%r8, %rax
	jb	2b
	xorl	%eax, %eax
	ret
/* ===================== the clock, the screen link and starting the board, in assembly =====================
   They were in the old C runtime: clock_gettime, getenv, open/lseek/mmap/close/munmap (".fb", ".in"), the
   interrupt table (IDT), PIC, APIC, the TSC calibration and the "write-combining" screen. What can be written
   in Oberon is now in Oberon: Screen1.Mod (what open(".fb") does) and Ps2a.Mod (keyboard + mouse). Here stay
   only the instructions Oberon does not have (lidt, rdmsr/wrmsr, rdtsc, invlpg, sti) - KBase.
   Pion & Claude, 11.12.2026 */
	.text
	.globl	getenv
getenv:                                    /* only EULA_ECRAN exists: "/metal/screen" (the program adds ".fb" / ".in") */
	xorl	%eax, %eax
	cmpb	$'E', (%rdi)
	jne	1f
	cmpb	$'U', 1(%rdi)
	jne	1f
	cmpb	$'E', 5(%rdi)
	jne	1f
	leaq	screen44(%rip), %rax
1:	ret

	.globl	open
open:                                      /* "...fb" -> Screen1.Start (3), "...in" -> 4, otherwise -1 */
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
	call	"Screen1.init"
	call	"Screen1.Start"
	movslq	%eax, %rax
	popq	%rbp
	ret
9:	movq	$-1, %rax
	ret

	.globl	lseek
lseek:                                     /* the size: .fb = 32 + w*h*4, .in = 4096 */
	cmpl	$3, %edi
	jne	1f
	movslq	fwidth(%rip), %rax
	movslq	fheight(%rip), %rcx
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
clock_gettime:                             /* (clock, ts): seconds + nanoseconds since the calibration */
	pushq	%rbx
	movq	%rsi, %rbx
	call	input
	call	"KBase.Calibrate"
	rdtsc
	shlq	$32, %rdx
	orq	%rdx, %rax
	subq	tsc0(%rip), %rax
	imulq	$1000, %rax, %rax
	xorl	%edx, %edx
	divq	tsc_ms(%rip)                       /* microseconds */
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

/* ---- KBase: what the assembly gives Screen1 and Ps2a ---- */
	.globl	"KBase.Calibrate"
"KBase.Calibrate":                     /* the TSC against PIT channel 2 (~10 ms), only once */
	cmpq	$0, tsc_ms(%rip)
	jne	2f
	inb	$0x61, %al
	andb	$0xFC, %al
	orb	$1, %al
	outb	%al, $0x61
	movb	$0xB0, %al
	outb	%al, $0x43
	movb	$0x9C, %al                         /* 11932 = 0x2E9C PIT ticks = 10 ms */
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
	divq	%rcx                               /* ticks per ms */
	cmpq	$1000, %rax
	ja	3f
	movl	$1000, %eax
3:	movq	%rax, tsc_ms(%rip)
2:	ret

	.globl	"KBase.Video"
"KBase.Video":                          /* the graphic screen (video_start from the runtime) */
	pushq	%rbp
	movq	%rsp, %rbp
	call	video_start
	testl	%eax, %eax
	setne	%al
	popq	%rbp
	ret

	.globl	"KBase.Wc"
"KBase.Wc":                             /* the screen memory: PAT entry 1 = WC, the 2 MB pages with PWT */
	movq	lfb(%rip), %rdi
	testq	%rdi, %rdi
	jz	2f
	movslq	fstep(%rip), %rax
	movslq	fheight(%rip), %rcx
	imulq	%rax, %rcx
	leaq	(%rdi,%rcx,4), %rsi                /* the end of the screen */
	movabsq	$0x1000000000, %rax
	cmpq	%rax, %rsi
	ja	2f                                 /* above 64 GB it is not in pd0 */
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

	.globl	"KBase.Interrupts"
"KBase.Interrupts":                    /* IDT: exceptions 0..19 (without 15), IRQ 32..47; PIC; APIC; sti */
	pushq	%rbx
	leaq	idt(%rip), %r8
	leaq	vectors44(%rip), %r9
	xorl	%ecx, %ecx
1:	movq	(%r9,%rcx,8), %rax                 /* the routine address (0 = skip) */
	testq	%rax, %rax
	jz	2f
	movzbl	8*48(%r9,%rcx), %ebx               /* the vector number */
	shlq	$4, %rbx
	movq	%rax, %rdx
	andq	$0xFFFF, %rdx
	movl	%eax, %esi
	andl	$0xFFFF0000, %esi
	shlq	$32, %rsi
	orq	%rsi, %rdx
	movabsq	$0x8E0000080000, %rsi              /* selector 8, interrupt gate, present */
	orq	%rsi, %rdx
	movq	%rdx, (%r8,%rbx)
	shrq	$32, %rax
	movq	%rax, 8(%r8,%rbx)
2:	incl	%ecx
	cmpl	$48, %ecx
	jb	1b
	movb	$1, idt+132(%rip)                  /* #DF on IST1 */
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
	movb	$0xF9, %al                         /* open: IRQ1 (keyboard), IRQ2 (cascade) */
	outb	%al, $0x21
	movb	$0xEF, %al                         /* open: IRQ12 (mouse) */
	outb	%al, $0xA1
	movl	$0x1B, %ecx                        /* APIC: on, LINT0 = ExtINT (the PIC goes through it), TPR 0 */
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

	.globl	"KBase.Cli"
"KBase.Cli":
	cli
	ret
	.globl	"KBase.AdrFbhdr"
"KBase.AdrFbhdr":
	leaq	fbhdr(%rip), %rax
	ret
	.globl	"KBase.AdrInbuf"
"KBase.AdrInbuf":
	leaq	inbuf(%rip), %rax
	ret
	.globl	"KBase.AdrActive"
"KBase.AdrActive":
	leaq	ecran_activ(%rip), %rax
	ret
	.globl	"KBase.AdrPs2"
"KBase.AdrPs2":
	leaq	ps2_gata(%rip), %rax
	ret
	.globl	"KBase.Width"
"KBase.Width":
	movl	fwidth(%rip), %eax
	ret
	.globl	"KBase.Height"
"KBase.Height":
	movl	fheight(%rip), %eax
	ret

	.section .rodata
screen44:
	.asciz	"/metal/screen"
	.p2align 3
vectors44:                                 /* 48 routines, then 48 vector numbers */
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
	.globl	"KBase.init"
"KBase.init":
	ret
/* the variables that were in the runtime's open() */
	.local	idt
	.comm	idt,4096,16
	.local	tsc0
	.comm	tsc0,8,8
	.local	rkr
	.comm	rkr,1,1
	.local	rmr
	.comm	rmr,1,1


/* ===================== the kernel glue, in assembly (it was plan48.c, C) =====================
   What it does, in short:
   - the table of ring 3 programs (tasks49): their memory, the page tables (CR3), the cell on the screen
   - starting the scheduler (sched19_start): memory, the screen, the tasks idle / clock / panels / cube / net
   - malloc / free / calloc / realloc over Memory1 (Oberon), printf with the lock, usleep
   - the memory spaces of the programs (at 512 GB, 2 MB pages), syscall (STAR/LSTAR), splitting the arguments
   - the report of an exception in ring 3
   - the pixels of the panels (the fairies' cells on the screen, the pointer, the dots), the screen and the
   input of every fairy
   - fopen / fgetc / fputc / fclose / remove over Files2 (Oberon), with the lock
   - the Cube arena (112 MB), KCube / KNet / KStart / KTasks / KSpace / KPixels / KRuntime: what the kernel
   gives the Oberon modules
   The tasks "panels", "cube" (COM2) and "net", and the command line, are in Oberon: Glue1.Mod.
   Pion & Claude, 11.12.2026 */

	.set	MAX49, 64
	.set	S49, 128                           /* the size of an entry in tasks49 */
	.set	O_MEM, 0                           /* the malloc block with the program memory (0 = a kernel task) */
	.set	O_FIZ, 8                           /* its memory, aligned to 2 MB */
	.set	O_TAB, 16                          /* the block with the page tables */
	.set	O_CR3, 24
	.set	O_SIZE, 32                          /* how much memory it has, from 512 GB */
	.set	O_KIND, 40                          /* the wanted cell: 0 whole, 1 half, 2 quarter */
	.set	O_PANEL, 44                          /* the panel (0 = no cell) */
	.set	O_CX, 48
	.set	O_CY, 52
	.set	O_CW, 56
	.set	O_CH, 60
	.set	O_FBM, 64                          /* the block with the fairy's screen */
	.set	O_FB, 72                           /* .fb (header + pixels) */
	.set	O_IN, 80                           /* .in (64 numbers) */
	.set	O_FBL, 88                          /* the size of .fb */
	.set	BASE, 0x8000000000                 /* 512 GB */
	.set	PAGE, 0x200000                      /* 2 MB */
	.set	BACKGR, 0x0E0E16

	.text
/* ---------- the old links to the scheduler ---------- */
	.globl	lock19, unlock19, yield19, sleep19, exit19, task19_alive
lock19:	jmp	"Sched1.Lock"
unlock19:	jmp	"Sched1.Unlock"
yield19:	jmp	"Sched1.Yield"
exit19:	jmp	"Sched1.Exit"
task19_alive:
	jmp	"Sched1.Alive"                   /* returns BOOLEAN in al */
sleep19:                                   /* (ms): sleeps; before the scheduler, it waits */
	pushq	%rbx
	movl	%edi, %ebx
	call	"Sched1.Active"
	testb	%al, %al
	jnz	1f
	imull	$1000, %ebx, %edi
	call	wait43
	popq	%rbx
	ret
1:	movl	%ebx, %edi
	popq	%rbx
	jmp	"Sched1.Sleep"

/* the entry of task id in the table -> rax (0 if id is not valid) */
s49:	xorl	%eax, %eax
	cmpl	$MAX49, %edi
	jae	1f
	movslq	%edi, %rax
	shlq	$7, %rax
	leaq	tasks49(%rip), %r11
	addq	%r11, %rax
1:	ret

/* the current task -> rax (its entry) */
cur49:	subq	$8, %rsp
	call	"Sched1.Current"
	addq	$8, %rsp
	movl	%eax, %edi
	jmp	s49

/* ---------- KSched: CR3 and TSS on a switch, the cleaning ---------- */
	.globl	"KSched.Space", "KSched.Clean", "KSched.init"
"KSched.init":
	ret
"KSched.Space":                         /* (id, top): called from Sched1.Tick, with interrupts off */
	call	s49
	movq	O_CR3(%rax), %rcx
	testq	%rcx, %rcx
	jz	1f
	movl	%esi, %edx                         /* TSS.rsp0 = the top of the task's kernel stack */
	movq	%rdx, tss18+4(%rip)
	jmp	2f
1:	leaq	pml4(%rip), %rcx
2:	cmpq	cr3_49(%rip), %rcx
	je	3f
	movq	%rcx, cr3_49(%rip)
	movq	%rcx, %cr3
3:	ret

"KSched.Clean":                         /* (id): from idle, with the lock held: the program memory, the files, the Cube */
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	movl	%edi, %r12d
	cmpl	%edi, tw_task(%rip)                /* Toor7-103: the second processor works in its memory: that ends first */
	jne	2f
	call	"KTwin.Drop"
	movl	%r12d, %edi
2:	call	s49
	movq	%rax, %rbx
	movl	%r12d, %edi                        /* a Linux thread? the memory belongs to the group, it is not freed */
	call	p7_clean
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
	movq	%rax, O_SIZE(%rbx)
	movq	%rax, O_FBM(%rbx)
	movq	%rax, O_FB(%rbx)
	movq	%rax, O_IN(%rbx)
	movl	%r12d, %edi
	call	"Call1.CloseAll"
	leal	16(%r12), %edi                     /* the fairy's fids in the Cube */
	call	"Cube1.Forget"
	popq	%r13
	popq	%r12
	popq	%rbx
	ret

/* ---------- a new task ----------
   create49(rip rdi, cs esi, ss edx, rsp_u rcx, r12 r8, r13 r9, [rsp+8] name, [rsp+16] quantum, [rsp+24] u,
   [rsp+32] slot)
   Sched1.New makes the stack and the frame; here we put what has 64 bits. u (struct u49): mem, phys, tab, cr3,
   size, rdi, rsi */
create49:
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
	call	"Sched1.Lock"
	movl	40(%rbp), %edi                     /* slot */
	movl	-52(%rbp), %esi
	movl	-56(%rbp), %edx
	movl	16(%rbp), %ecx                     /* name (below 2 GB) */
	movl	24(%rbp), %r8d                     /* quantum */
	call	"Sched1.New"
	movl	%eax, %r15d                        /* id */
	testl	%eax, %eax
	jns	1f
	call	"Sched1.Unlock"
	movl	$-1, %eax
	jmp	9f
1:	movl	%r15d, %edi
	call	"Sched1.Frame"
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
	movq	%rax, %rdi                         /* the entry cleared */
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
	movq	%rax, O_SIZE(%r12)
	movq	40(%rsi), %rax
	movq	%rax, 72(%rbx)                     /* reg[9] = rdi: the start of the free memory */
	movq	48(%rsi), %rax
	movq	%rax, 80(%rbx)                     /* reg[10] = rsi: where the stack starts */
3:	movl	%r15d, %edi
	call	"Sched1.Start"
	call	"Sched1.Unlock"
	movl	%r15d, %eax
9:	addq	$24, %rsp
	popq	%r15
	popq	%r14
	popq	%r13
	popq	%r12
	popq	%rbx
	popq	%rbp
	ret

/* task19_new(fn, arg, name, quantum): a kernel task (started through task19_start: rdi = arg, call fn) */
	.globl	task19_new
task19_new:
	movl	$-1, %eax
	jmp	new49
new49:                                     /* eax = the slot (-1 anywhere) */
	subq	$8, %rsp
	pushq	%rax                               /* slot */
	pushq	$0                                 /* u */
	pushq	%rcx                               /* quantum */
	pushq	%rdx                               /* name */
	movq	%rdi, %r8                          /* r12 = fn */
	movq	%rsi, %r9                          /* r13 = arg */
	leaq	task19_start(%rip), %rdi
	movl	$0x08, %esi
	movl	$0x10, %edx
	xorl	%ecx, %ecx
	call	create49
	addq	$40, %rsp
	ret

idle49:	jmp	"Sched1.Idle"
clock49:	jmp	"Sched1.BackgroundClock"

/* ---------- start / stop ---------- */
	.globl	sched19_start, sched19_stop
sched19_start:
	pushq	%rbx
	subq	$16, %rsp
	call	memory49
	leaq	s_fb(%rip), %rdi                   /* the screen + IDT + PIC (Screen1) */
	xorl	%esi, %esi
	call	open
	sidt	(%rsp)
	cmpw	$4095, (%rsp)
	je	1f
	leaq	s_noidt(%rip), %rdi
	call	metal_puts
	jmp	9f
1:	leaq	pml4(%rip), %rax
	movq	%rax, cr3_49(%rip)
	call	"Sched1.init"
	leaq	idle49(%rip), %rdi                 /* slot 1: idle */
	xorl	%esi, %esi
	leaq	s_idle(%rip), %rdx
	movl	$1, %ecx
	movl	$1, %eax
	call	new49
	leaq	s_main(%rip), %rdi
	leaq	nirq(%rip), %rsi
	call	"Sched1.StartClock"
	leaq	clock49(%rip), %rdi
	xorl	%esi, %esi
	leaq	s_clock(%rip), %rdx
	movl	$1, %ecx
	call	task19_new
	call	sys49_start
	call	"Cube1.init"
	call	"Call1.init"
	call	"Panel1.init"
	call	"Keyboard1.init"
	call	"Keyboard1.Start"
	call	"Log1.init"
	call	"Files2.init"
	call	"Glue1.init"
	leaq	"Glue1.Panels"(%rip), %rdi      /* start= runs from the panels task, later */
	xorl	%esi, %esi
	leaq	s_panels(%rip), %rdx
	movl	$2, %ecx
	call	task19_new
	leaq	"Glue1.Cube"(%rip), %rdi          /* the Cube on COM2 */
	xorl	%esi, %esi
	leaq	s_cube(%rip), %rdx
	movl	$2, %ecx
	call	task19_new
	call	"Glue1.WithNet"
	testb	%al, %al
	jz	2f
	leaq	"Glue1.Net"(%rip), %rdi        /* the Cube on the wire and in the browser */
	xorl	%esi, %esi
	leaq	s_net(%rip), %rdx
	movl	$2, %ecx
	call	task19_new
2:	leaq	"Sound1.Run"(%rip), %rdi       /* the sound (HD Audio + synthesizer, Oberon) */
	xorl	%esi, %esi
	leaq	s_sound(%rip), %rdx
	movl	$2, %ecx
	call	task19_new
	leaq	s_hello(%rip), %rdi
	call	metal_puts
9:	addq	$16, %rsp
	popq	%rbx
	ret
sched19_stop:
	jmp	"Sched1.StopClock"

/* ---------- memory (Memory1, in Oberon) ---------- */
memory49:                                 /* once: the memory zone from the multiboot map */
	cmpb	$0, ready49(%rip)
	jne	9f
	pushq	%rbx
	cmpl	$0x50373750, mb_semn(%rip)
	jne	m49_mb
	movq	mb_info(%rip), %rax                /* the Gate already chose the zone: first page 12, count 16 */
	movl	12(%rax), %ecx
	movl	%ecx, "Memory1.zPage"(%rip)
	movl	16(%rax), %ecx
	movl	%ecx, "Memory1.zPages"(%rip)
	jmp	m49_zona
m49_mb:	movl	mb_info(%rip), %edi
	leaq	__bss_end(%rip), %rsi
	addq	$4095, %rsi
	shrq	$12, %rsi
	call	"Memory1.Zone"
m49_zona:
	movl	"Memory1.zPages"(%rip), %eax
	cmpl	$4096, %eax                        /* below 16 MB: no memory */
	jl	8f
	movl	"Memory1.zPage"(%rip), %ecx
	shlq	$12, %rcx
	movq	%rcx, base49(%rip)
	movl	%eax, %edx
	shlq	$12, %rdx
	addq	%rcx, %rdx
	movq	%rdx, cap49(%rip)
	shll	$6, %eax
	movl	%eax, %edi
	call	"Memory1.Start"
	movb	$1, ready49(%rip)
	movq	cap49(%rip), %rsi
	subq	base49(%rip), %rsi
	shrq	$20, %rsi
	movq	base49(%rip), %rdx
	leaq	s_mem(%rip), %rdi
	xorl	%eax, %eax
	call	printf
8:	popq	%rbx
9:	ret

	.globl	malloc, free, calloc, realloc
malloc:                                    /* (n) -> the address or 0; pieces of 64 bytes */
	pushq	%rbx
	movq	%rdi, %rbx
	cmpb	$0, ready49(%rip)
	jne	1f
	call	"Sched1.Lock"
	call	memory49
	call	"Sched1.Unlock"
	cmpb	$0, ready49(%rip)
	je	8f
1:	movabsq	$0x7FFFFFF0-64, %rax
	cmpq	%rax, %rbx
	ja	8f
	call	"Sched1.Lock"
	leaq	63(%rbx), %rdi
	shrq	$6, %rdi
	call	"Memory1.Alloc"
	movl	%eax, %ebx
	call	"Sched1.Unlock"
	testl	%ebx, %ebx
	js	8f
	movslq	%ebx, %rax
	shlq	$6, %rax
	addq	base49(%rip), %rax
	popq	%rbx
	ret
8:	xorl	%eax, %eax
	popq	%rbx
	ret

al49:                                      /* rdi in the zone of Memory1? -> rax = the granule, or -1 */
	movq	$-1, %rax
	cmpb	$0, ready49(%rip)
	je	1f
	cmpq	base49(%rip), %rdi
	jb	1f
	cmpq	cap49(%rip), %rdi
	jae	1f
	movq	%rdi, %rax
	subq	base49(%rip), %rax
	shrq	$6, %rax
1:	ret

free:
	call	al49
	testq	%rax, %rax
	js	1f
	pushq	%rax
	call	"Sched1.Lock"
	popq	%rdi
	subq	$8, %rsp
	call	"Memory1.Free"
	call	"Sched1.Unlock"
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
	call	"Sched1.Lock"
	movl	%ebx, %edi
	call	"Memory1.Size"
	movslq	%eax, %rbx
	shlq	$6, %rbx                           /* how much the block has */
	call	"Sched1.Unlock"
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
vprintf:                                   /* no switching in the middle of a line */
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	movq	%rdi, %r12
	movq	%rsi, %r13
	call	"Sched1.Lock"
	movq	%r12, %rdi
	movq	%r13, %rsi
	call	vprintf17
	movl	%eax, %ebx
	call	"Sched1.Unlock"
	movl	%ebx, %eax
	popq	%r13
	popq	%r12
	popq	%rbx
	ret

	.globl	usleep
usleep:                                    /* >= 1 ms with the scheduler running: sleeps; otherwise waits */
	pushq	%rbx
	movl	%edi, %ebx
	cmpl	$1000, %ebx
	jb	1f
	call	"Sched1.Active"
	testb	%al, %al
	jz	1f
	call	"Sched1.Locked"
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
	call	sleep19
	xorl	%eax, %eax
	popq	%rbx
	ret
1:	movl	%ebx, %edi
	call	wait43
	popq	%rbx
	ret

/* ---------- the memory space of a program ----------
   space49(size rdi, u rsi): size bytes (a multiple of 2 MB) at 512 GB + its tables. PML4[0] = the kernel's.
   u: mem 0, phys 8, tab 16, cr3 24, size 32, rdi 40, rsi 48. Returns 1 / 0. */
space49:
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	pushq	%r14
	pushq	%r15
	movq	%rdi, %r12                         /* size */
	movq	%rsi, %r13                         /* u */
	leaq	PAGE(%r12), %rdi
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
	leaq	PAGE-1(%r14), %rbx
	andq	$-PAGE, %rbx                        /* phys */
	movq	%rbx, %rdi                         /* the program memory: zero */
	xorl	%eax, %eax
	movq	%r12, %rcx
	rep stosb
	leaq	4095(%r15), %rdx
	andq	$-4096, %rdx                       /* the tables: p4, p3, p2, pd_fb, pd_in */
	movq	%rdx, %rdi
	xorl	%eax, %eax
	movl	$5*4096, %ecx
	rep stosb
	leaq	3*4096+7(%rdx), %rax               /* p3[1]: 513 GB, the fairy's screen */
	movq	%rax, 4096+8(%rdx)
	leaq	4*4096+7(%rdx), %rax               /* p3[2]: 514 GB, the fairy's input */
	movq	%rax, 4096+16(%rdx)
	movq	pml4(%rip), %rax                   /* p4[0]: the kernel, without U/S */
	movq	%rax, (%rdx)
	leaq	4096+7(%rdx), %rax                 /* p4[1]: the program */
	movq	%rax, 8(%rdx)
	leaq	2*4096+7(%rdx), %rax               /* p3[0] */
	movq	%rax, 4096(%rdx)
	xorl	%ecx, %ecx                         /* p2: large pages, user */
	movq	%rbx, %rax
	orq	$0x87, %rax
2:	movq	%rcx, %rsi
	shlq	$21, %rsi
	cmpq	%r12, %rsi
	jae	3f
	movq	%rax, 2*4096(%rdx,%rcx,8)
	addq	$PAGE, %rax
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

free49:                                    /* (u): the memory and the tables */
	pushq	%rbx
	movq	%rdi, %rbx
	movq	0(%rbx), %rdi
	call	free
	movq	16(%rbx), %rdi
	call	free
	popq	%rbx
	ret

/* task20_user(code, len, name, quantum): position independent code, 4 MB, in ring 3 (the old test) */
	.globl	task20_user
task20_user:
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
	cmpl	$2*PAGE-65536, %r13d
	ja	8f
	movl	$2*PAGE, %edi
	movq	%rsp, %rsi
	call	space49
	testl	%eax, %eax
	jz	8f
	movq	8(%rsp), %rdi                      /* the code, at 512 GB */
	movq	%r12, %rsi
	movl	%r13d, %ecx
	rep movsb
	movabsq	$BASE, %rax
	leal	15(%r13), %ecx
	andl	$-16, %ecx
	addq	%rax, %rcx
	movq	%rcx, 40(%rsp)                     /* rdi: heap */
	leaq	2*PAGE-65536(%rax), %rcx
	movq	%rcx, 48(%rsp)                     /* rsi: stack */
	pushq	$-1                                /* slot */
	leaq	8(%rsp), %rax
	pushq	%rax                               /* u */
	pushq	%r15                               /* quantum */
	pushq	%r14                               /* name */
	movabsq	$BASE, %rdi
	movl	$0x23, %esi
	movl	$0x1B, %edx
	leaq	2*PAGE-8(%rdi), %rcx
	xorl	%r8d, %r8d
	xorl	%r9d, %r9d
	call	create49
	addq	$32, %rsp
	testl	%eax, %eax
	jns	9f
	movq	%rsp, %rdi
	call	free49
8:	movl	$-1, %eax
9:	addq	$64, %rsp
	popq	%r15
	popq	%r14
	popq	%r13
	popq	%r12
	popq	%rbx
	ret

	.globl	task22_file, task23_file
task22_file:                          /* (name, quantum): an ELF from the stick (Elf4, Oberon) */
task23_file:
	jmp	"Elf4.Start"

/* ---------- exceptions ---------- */
	.globl	exc20_report
exc20_report:                              /* (frame): from the kernel -> the full report; from ring 3 -> we stop the task */
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	movq	%rdi, %rbx
	movq	144(%rbx), %rax                    /* cs */
	andl	$3, %eax
	cmpl	$3, %eax
	je	1f
	movl	$0, panel49(%rip)                  /* an error in the kernel: it shows on the screen */
	movq	%rbx, %rdi
	call	exc18_report
	call	"Kernel1.Draw"                 /* we draw the report now (after this nothing works any more) */
1:	movq	%cr2, %r13
	call	"Sched1.Current"
	movl	%eax, %r12d
	movl	%eax, %edi
	call	"Sched1.Name"
	movl	%eax, %esi
	testl	%esi, %esi
	jnz	2f
	leaq	s_question(%rip), %rsi
2:	leaq	s_exc1(%rip), %rdi
	movl	%r12d, %edx
	movl	120(%rbx), %ecx                    /* vec */
	xorl	%eax, %eax
	call	printf
	leaq	s_exc2(%rip), %rdi
	movq	136(%rbx), %rsi                    /* rip */
	movabsq	$BASE, %rax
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
	call	"Sched1.Exit"
	popq	%r13
	popq	%r12
	popq	%rbx
	ret

/* ---------- system calls ---------- */
sys49_start:
	movl	$0xC0000080, %ecx                  /* EFER.SCE */
	rdmsr
	orl	$1, %eax
	wrmsr
	movl	$0xC0000081, %ecx                  /* STAR: kernel 0x08, ring 3 0x18/0x20 */
	xorl	%eax, %eax
	movl	$0x00130008, %edx                  /* Toor7-88: 0x13, not 0x10. sysret makes SS = this + 8; Intel (and QEMU) put the 3 of
	                                      ring 3 in it by themselves, AMD does not: SS stayed 0x18, and the first clock tick that
	                                      met a program in ring 3 ended in #GP(0x18) at iretq - the laptop froze */
	wrmsr
	movl	$0xC0000082, %ecx                  /* LSTAR */
	leaq	sys21_entry(%rip), %rax
	movq	%rax, %rdx
	shrq	$32, %rdx
	wrmsr
	movl	$0xC0000084, %ecx                  /* SFMASK: IF, DF, TF */
	movl	$0x700, %eax
	xorl	%edx, %edx
	wrmsr
	ret

	.globl	sys21_c
sys21_c:                                   /* (a1..a5, nr): the addresses in the program (512 GB ...) become offsets, with their bit in m */
	pushq	%rbx
	subq	$48, %rsp
	movq	%rdi, 0(%rsp)
	movq	%rsi, 8(%rsp)
	movq	%rdx, 16(%rsp)
	movq	%rcx, 24(%rsp)
	movq	%r8, 32(%rsp)
	movq	%r9, 40(%rsp)                      /* nr */
	xorl	%ebx, %ebx                         /* m */
	movabsq	$BASE, %r10
	movabsq	$BASE+0x80000000, %r11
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
	pushq	%rbx                               /* m (the 7th) */
	subq	$8, %rsp
	movq	%rbx, (%rsp)
	call	"Call1.Call"
	addq	$16, %rsp
	movslq	%eax, %rax
	addq	$48, %rsp
	popq	%rbx
	ret

/* ---------- the command line ---------- */
	.globl	line28
line28:                                   /* the boot loader's line (if it has '=' or "cub"), otherwise the one written in the kernel */
	call	cmdline_find
	movl	%edx, %eax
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
8:	leaq	line28b+8(%rip), %rax
9:	ret

/* ---------- the pixels of the panels ---------- */
pixel49:                                   /* eax = the color from the fairy's frame, with red/blue swapped if needed */
	andl	$0xFFFFFF, %eax
	cmpl	$0, rosu_jos(%rip)
	je	1f
	bswap	%eax
	rorl	$8, %eax
1:	ret

zone49:                                    /* (x0, y0, x1, y1): the background, then the cells of the current panel */
	cmpq	$0, lfb(%rip)
	je	99f
	cmpl	$0, panel49(%rip)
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
	call	"Sched1.Lock"                      /* idle cannot free a fairy while we draw it */
	xorl	%eax, %eax                         /* we clip to the screen */
	cmpl	%eax, -48(%rbp)
	jge	1f
	movl	%eax, -48(%rbp)
1:	cmpl	%eax, -52(%rbp)
	jge	2f
	movl	%eax, -52(%rbp)
2:	movl	fwidth(%rip), %eax
	cmpl	%eax, -56(%rbp)
	jle	3f
	movl	%eax, -56(%rbp)
3:	movl	fheight(%rip), %eax
	cmpl	%eax, -60(%rbp)
	jle	4f
	movl	%eax, -60(%rbp)
4:	/* Toor7-89: is the whole zone inside one living cell? Then no background under it: before, every frame was first wiped
	   to the background and then drawn, and on the real screen the wiping was seen as a dark band running over the picture */
	movl	-52(%rbp), %r12d                   /* the background: from the first row ... */
	xorl	%r14d, %r14d                       /* q */
41:	movl	panel49(%rip), %edi
	movl	%r14d, %esi
	call	"Panel1.Cell"
	cmpl	$2, %eax
	jl	42f
	movl	%eax, %r13d
	movl	%r13d, %edi
	call	"Sched1.Alive"
	testb	%al, %al
	jz	42f
	movl	%r13d, %edi
	call	s49
	movq	%rax, %rbx
	cmpq	$0, O_FB(%rbx)
	je	42f
	movl	O_PANEL(%rbx), %eax
	cmpl	panel49(%rip), %eax
	jne	42f
	movl	O_CX(%rbx), %eax
	cmpl	-48(%rbp), %eax
	jg	42f
	addl	O_CW(%rbx), %eax
	cmpl	-56(%rbp), %eax
	jl	42f
	movl	O_CY(%rbx), %eax
	cmpl	-52(%rbp), %eax
	jg	42f
	addl	O_CH(%rbx), %eax
	cmpl	-60(%rbp), %eax
	jl	42f
	movl	%r13d, %edi                        /* ... or only the rows that carry its sound (not shown) */
	call	"Sound1.Hidden"
	movq	O_FB(%rbx), %rcx                   /* Toor7-99: shown = min(the cell, the picture without the rows of the sound) */
	movl	8(%rcx), %ecx
	subl	%eax, %ecx
	cmpl	O_CH(%rbx), %ecx
	jle	43f
	movl	O_CH(%rbx), %ecx
43:	movl	O_CY(%rbx), %r12d
	addl	%ecx, %r12d
	cmpl	-52(%rbp), %r12d
	jge	5f
	movl	-52(%rbp), %r12d
	jmp	5f
42:	incl	%r14d
	cmpl	$4, %r14d
	jl	41b
5:	cmpl	-60(%rbp), %r12d
	jge	7f
	movslq	%r12d, %rax
	movslq	fstep(%rip), %rcx
	imulq	%rcx, %rax
	shlq	$2, %rax
	addq	lfb(%rip), %rax
	movl	-48(%rbp), %ecx
6:	cmpl	-56(%rbp), %ecx
	jge	61f
	movl	$BACKGR, (%rax,%rcx,4)
	incl	%ecx
	jmp	6b
61:	incl	%r12d
	jmp	5b
7:	movl	$0, -64(%rbp)                      /* q = 0..3 */
8:	movl	panel49(%rip), %edi
	movl	-64(%rbp), %esi
	call	"Panel1.Cell"
	testl	%eax, %eax
	jz	20f
	movl	%eax, %r13d
	cmpl	$2, %r13d
	jl	20f
	movl	%r13d, %edi
	call	"Sched1.Alive"
	testb	%al, %al
	jz	20f
	movl	%r13d, %edi
	call	s49
	movq	%rax, %rbx
	cmpq	$0, O_FB(%rbx)
	je	20f
	movl	O_PANEL(%rbx), %eax
	cmpl	panel49(%rip), %eax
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
	movl	%r13d, %edi                        /* Toor7-85: the rows under the picture that carry sound are not shown */
	call	"Sound1.Hidden"
	movq	O_FB(%rbx), %rcx
	movl	8(%rcx), %ecx
	subl	%eax, %ecx
	cmpl	O_CH(%rbx), %ecx
	jle	44f
	movl	O_CH(%rbx), %ecx
44:	addl	O_CY(%rbx), %ecx
	cmpl	-68(%rbp), %ecx
	jge	13f
	movl	%ecx, -68(%rbp)
13:	cmpl	-68(%rbp), %r12d
	jge	20f
	movslq	%r12d, %rax                        /* the row on the screen */
	movslq	fstep(%rip), %rcx
	imulq	%rcx, %rax
	shlq	$2, %rax
	addq	lfb(%rip), %rax
	movq	%rax, %r8
	movl	%r12d, %eax                        /* the row in the cell: (y - cy) * cw - cx */
	subl	O_CY(%rbx), %eax
	imull	O_CW(%rbx), %eax
	subl	O_CX(%rbx), %eax
	movslq	%eax, %rax
	shlq	$2, %rax
	movq	O_FB(%rbx), %r9
	leaq	32(%r9,%rax), %r9
	movl	%r14d, %ecx
	cmpl	$0, rosu_jos(%rip)                 /* Toor7-89: the colours are in the right order: the row in one piece */
	jne	14f
	movslq	%r14d, %rdx
	leaq	(%r9,%rdx,4), %rsi
	leaq	(%r8,%rdx,4), %rdi
	movl	%r15d, %ecx
	subl	%r14d, %ecx
	jle	15f
	shrl	$1, %ecx                           /* by 8 bytes, then the odd pixel */
	rep movsq
	movl	%r15d, %ecx
	subl	%r14d, %ecx
	andl	$1, %ecx
	rep movsl
	jmp	15f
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
	call	"Sched1.Unlock"
	addq	$40, %rsp
	popq	%r15
	popq	%r14
	popq	%r13
	popq	%r12
	popq	%rbx
	popq	%rbp
99:	ret

cursor49:                                  /* (x, y): a small arrow, white with a black outline */
	movl	%edi, curx49(%rip)
	movl	%esi, cury49(%rip)
	leaq	shape49(%rip), %r8
	xorl	%r9d, %r9d                         /* the row */
1:	cmpl	$12, %r9d
	jge	9f
	movq	(%r8,%r9,8), %r10                  /* the string of the row */
	addq	%r8, %r10
	xorl	%r11d, %r11d                       /* the column */
2:	movzbl	(%r10,%r11), %edx
	testl	%edx, %edx
	jz	5f
	leal	(%rdi,%r11), %eax                  /* px */
	leal	(%rsi,%r9), %ecx                   /* py */
	testl	%eax, %eax
	js	4f
	testl	%ecx, %ecx
	js	4f
	cmpl	fwidth(%rip), %eax
	jge	4f
	cmpl	fheight(%rip), %ecx
	jge	4f
	movslq	%ecx, %rcx
	movslq	fstep(%rip), %rdx
	imulq	%rdx, %rcx
	movslq	%eax, %rax
	addq	%rax, %rcx
	shlq	$2, %rcx
	addq	lfb(%rip), %rcx
	movl	col97+8(%rip), %eax
	cmpb	$'X', (%r10,%r11)
	jne	3f
	movl	col97(%rip), %eax
3:	movl	%eax, (%rcx)
4:	incl	%r11d
	jmp	2b
5:	incl	%r9d
	jmp	1b
9:	ret

dots49:                                  /* (n): the dots at the bottom - which panel you are on */
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	movl	%edi, %ebx
	movl	fwidth(%rip), %r12d                   /* x0 = w/2 - n*10 */
	shrl	$1, %r12d
	imull	$10, %ebx, %eax
	subl	%eax, %r12d
	movl	fheight(%rip), %r13d
	subl	$18, %r13d                         /* y */
	xorl	%r8d, %r8d                         /* i */
1:	cmpl	%ebx, %r8d
	jge	9f
	movl	col97+12(%rip), %r11d
	cmpl	panel49(%rip), %r8d
	jne	2f
	movl	col97+16(%rip), %r11d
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
	cmpl	fwidth(%rip), %eax
	jge	6f
	cmpl	fheight(%rip), %ecx
	jge	6f
	movslq	%ecx, %rcx
	movslq	fstep(%rip), %rdx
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

/* screen49(kind): the screen system call - kind 0 = .fb (the ENF1 header + the pixels), kind 1 = .in (64
   numbers); returns the size; the program sees the memory at 513 GB (.fb) and 514 GB (.in) */
screen49:
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	pushq	%r14
	pushq	%r15
	subq	$16, %rsp                          /* Toor7-99: (%rsp) = the rows under the picture that the program asks for */
	movl	%edi, %r12d
	andl	$0xFF, %r12d
	shrl	$8, %edi
	andl	$63, %edi
	movl	%edi, (%rsp)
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
2:	call	"Sched1.Lock"
	call	"Sched1.Current"
	movl	%eax, %edi
	movl	O_KIND(%rbx), %esi
	leaq	g49(%rip), %rdx                    /* Panel1 chooses the cell: [panel, x, y, w, h] */
	call	"Panel1.Place"
	testl	%eax, %eax
	js	7f
	movl	g49+16(%rip), %eax                 /* len = 32 + w*h*4 */
	addl	(%rsp), %eax
	imull	g49+12(%rip), %eax
	movslq	%eax, %r13
	leaq	32(,%r13,4), %r13
	leaq	PAGE-1(%r13), %r14
	shrq	$21, %r14                          /* pag */
	leaq	2(%r14), %rdi
	shlq	$21, %rdi
	call	malloc
	testq	%rax, %rax
	jz	7f
	movq	%rax, O_FBM(%rbx)
	leaq	PAGE-1(%rax), %r15
	andq	$-PAGE, %r15                        /* phys */
	movq	%r15, %rdi
	xorl	%eax, %eax
	leaq	1(%r14), %rcx
	shlq	$21, %rcx
	rep stosb
	movl	$0x31464E45, (%r15)                /* "ENF1" */
	movl	g49+12(%rip), %eax
	movl	%eax, 4(%r15)
	movl	g49+16(%rip), %eax
	addl	(%rsp), %eax
	movl	%eax, 8(%r15)
	movl	$1, 16(%r15)
	movl	g49+12(%rip), %ecx                 /* the pixels: the violet of Byz7 */
	imull	g49+16(%rip), %ecx
	leaq	32(%r15), %rdi
	movl	$0x16042A, %eax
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
	addq	$PAGE, %rax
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
	movl	%eax, O_PANEL(%rbx)
	movl	g49+4(%rip), %eax
	movl	%eax, O_CX(%rbx)
	movl	g49+8(%rip), %eax
	movl	%eax, O_CY(%rbx)
	movl	g49+12(%rip), %eax
	movl	%eax, O_CW(%rbx)
	movl	g49+16(%rip), %eax
	movl	%eax, O_CH(%rbx)
	call	"Sched1.Unlock"
	movq	%r13, %rax
	jmp	9f
7:	call	"Sched1.Unlock"
8:	movq	$-1, %rax
9:	addq	$16, %rsp
	popq	%r15
	popq	%r14
	popq	%r13
	popq	%r12
	popq	%rbx
	ret

/* ---------- the input: keyboard and mouse; on a fairy's panel they go to the fairy under the cursor ---------- */
	.globl	input
input:
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	call	"Sched1.Lock"
	call	"Keyboard1.Read"
	movl	inbuf(%rip), %eax
	movl	%eax, mb49(%rip)
	movl	inbuf+4(%rip), %eax
	movl	%eax, mx49(%rip)
	movl	inbuf+8(%rip), %eax
	movl	%eax, my49(%rip)
	cmpl	$0, panel49(%rip)
	je	9f
	movl	mx49(%rip), %edi
	movl	my49(%rip), %esi
	call	"Panel1.Target"
	testl	%eax, %eax
	jz	5f
	movl	%eax, %edi
	movl	%eax, %r12d
	call	s49
	movq	O_IN(%rax), %rdx
	testq	%rdx, %rdx
	jz	5f
	movl	mb49(%rip), %ecx
	andl	$1, %ecx
	movl	%ecx, (%rdx)                       /* in[0] = the button */
	movl	mx49(%rip), %ecx
	subl	O_CX(%rax), %ecx
	movl	%ecx, 4(%rdx)                      /* in[1] = x in the cell */
	movl	my49(%rip), %ecx
	subl	O_CY(%rax), %ecx
	movl	%ecx, 8(%rdx)                      /* in[2] */
	movl	inbuf+12(%rip), %ecx               /* the new clicks */
	subl	frozen49+12(%rip), %ecx
	jle	3f
	addl	%ecx, 12(%rdx)
3:	movq	%rdx, %rdi                         /* the new keys, all of them (Toor7-84: the key queue) */
	movl	frozen49+64(%rip), %esi
	movl	%r12d, %edx
	call	"Keyboard1.Forward"
5:	xorl	%ecx, %ecx                         /* the kernel keeps what it saw before */
6:	movl	frozen49(,%rcx,4), %eax
	movl	%eax, inbuf(,%rcx,4)
	incl	%ecx
	cmpl	$17, %ecx
	jb	6b
9:	call	"Sched1.Unlock"
	popq	%r13
	popq	%r12
	popq	%rbx
	ret

/* memcpy: an ordinary copy, or a kernel frame (fbhdr+32) - then it puts it on the screen if panel 0 is shown */
	.globl	memcpy, to_screen
memcpy:
	leaq	fbhdr+32(%rip), %rax
	cmpq	%rax, %rdi
	jne	memcpy43
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	movq	%rdi, %r12
	movq	%rsi, %r13
	call	"Sched1.Lock"                      /* the panel must not change while we draw */
	movq	%r13, last49(%rip)
	cmpl	$0, panel49(%rip)
	jne	1f
	cmpq	$0, lfb(%rip)
	je	1f
	movq	%r13, %rdi
	call	to_screen43
1:	call	"Sched1.Unlock"
	movq	%r12, %rax
	popq	%r13
	popq	%r12
	popq	%rbx
	ret
to_screen:
	pushq	%rbx
	movq	%rdi, %rbx
	call	"Sched1.Lock"
	cmpl	$0, panel49(%rip)
	jne	1f
	movq	%rbx, %rdi
	call	to_screen43
1:	call	"Sched1.Unlock"
	popq	%rbx
	ret

/* putchar: the text goes through Log1 (serial + the log on F1); before the graphic screen, on the screen too */
	.globl	putchar
putchar:
	pushq	%rbx
	movl	%edi, %ebx
	call	"Sched1.Lock"
	cmpb	$0, ecran_activ(%rip)
	jne	1f
	movl	%ebx, %edi
	call	putchar17
	movl	%ebx, %edi
	xorl	%esi, %esi
	jmp	2f
1:	movl	%ebx, %edi
	movl	$1, %esi
2:	call	"Log1.Char"
	call	"Sched1.Unlock"
	movl	%ebx, %eax
	popq	%rbx
	ret

/* ---------- the files (Files2, Oberon); FILE* = the handle 1..40 ---------- */
	.globl	fopen, fgetc, fputc, fclose, fflush, remove
names49:                                  /* rdi -> the copy of the name in name49 (below 2 GB) */
	leaq	name49(%rip), %rax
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
fopen:                                     /* (name, mode) */
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	movq	%rdi, %r12
	movzbl	(%rsi), %r13d                      /* 'r', 'w' or 'a' */
	call	names49
	call	"Sched1.Lock"
	leaq	name49(%rip), %rdi
	xorl	%esi, %esi
	cmpl	$'w', %r13d
	je	1f
	cmpl	$'a', %r13d
	jne	2f
1:	movl	$1, %esi
2:	call	"Files2.Open"
	movl	%eax, %ebx
	testl	%ebx, %ebx
	jz	3f
	cmpl	$'w', %r13d
	jne	3f
	movq	%r12, %rdi                         /* every new file gets a place in the cube */
	call	cub24_new
3:	call	"Sched1.Unlock"
	movslq	%ebx, %rax
	popq	%r13
	popq	%r12
	popq	%rbx
	ret
lower49:	leaq	-1(%rdi), %rax                     /* is the handle 1..40? (CF = 1 if so) */
	cmpq	$40, %rax
	ret
fgetc:
	call	lower49
	jae	8f
	pushq	%rbx
	movl	%edi, %ebx
	call	"Sched1.Lock"
	movl	%ebx, %edi
	call	"Files2.Read"
	movl	%eax, %ebx
	call	"Sched1.Unlock"
	movl	%ebx, %eax
	popq	%rbx
	ret
8:	movl	$-1, %eax
	ret
fputc:                                     /* (c, f) */
	movq	%rdi, %r10
	movq	%rsi, %rdi
	call	lower49
	jae	8f
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	movl	%edi, %r12d
	movl	%r10d, %r13d
	call	"Sched1.Lock"
	movl	%r12d, %edi
	movl	%r13d, %esi
	call	"Files2.Write"
	movl	%eax, %ebx
	call	"Sched1.Unlock"
	movl	%ebx, %eax
	popq	%r13
	popq	%r12
	popq	%rbx
	ret
8:	movl	$-1, %eax
	ret
fclose:
	call	lower49
	jae	8f
	pushq	%rbx
	movl	%edi, %ebx
	call	"Sched1.Lock"
	movl	%ebx, %edi
	call	"Files2.Close"
	call	"Sched1.Unlock"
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
	call	names49
	call	"Sched1.Lock"
	leaq	name49(%rip), %rdi
	call	"Files2.Delete"
	movzbl	%al, %ebx
	call	"Sched1.Unlock"
	xorl	%eax, %eax
	testl	%ebx, %ebx
	jnz	1f
	movl	$-1, %eax
1:	popq	%rbx
	ret

/* ---------- the Cube: the arena (112 MB, first fit), the new files, forgetting the fairies ---------- */
	.set	ARENA, 112 << 20
alloc49:                                   /* (n) -> the address (below 2 GB) or 0; blocks [size, free] of 16 bytes */
	addl	$15, %edi
	andl	$-16, %edi
	leaq	arena49(%rip), %rsi
	cmpb	$0, arenag49(%rip)
	jne	1f
	movl	$ARENA-16, (%rsi)
	movl	$1, 4(%rsi)
	movb	$1, arenag49(%rip)
1:	leaq	ARENA(%rsi), %r8                   /* the end */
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
	movl	%edi, %ecx                         /* we split it */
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
free_arena49:                              /* (a) */
	testl	%edi, %edi
	jz	9f
	movl	%edi, %eax
	movl	$1, -12(%rax)
	leaq	arena49(%rip), %rdx
	leaq	ARENA(%rdx), %r8
1:	cmpq	%r8, %rdx                          /* we join the neighbouring free places */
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

	.globl	cub24_new
cub24_new:                                 /* (name): a new file made by a program gets a place in the cube */
	cmpb	$0, "Glue1.started"(%rip)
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
	call	"Sched1.Lock"
	leaq	cubn49(%rip), %rdi
	call	"Cube1.New"
	call	"Sched1.Unlock"
	addq	$8, %rsp
9:	ret

/* ---------- KCube: what the kernel gives the Cube ---------- */
	.globl	"KCube.init", "KCube.Alloc", "KCube.Free", "KCube.Fairy", "KCube.FairyInfo", "KCube.Screen", "KCube.Request"
"KCube.init":	ret
"KCube.Alloc":                           /* Toor7-86: with the lock held here, so no caller can forget it (Update1 did) */
	pushq	%rbx
	movl	%edi, %ebx
	call	"Sched1.Lock"
	movl	%ebx, %edi
	call	alloc49
	movl	%eax, %ebx
	call	"Sched1.Unlock"
	movl	%ebx, %eax
	popq	%rbx
	ret
"KCube.Free":
	pushq	%rbx
	movl	%edi, %ebx
	call	"Sched1.Lock"
	movl	%ebx, %edi
	call	free_arena49
	call	"Sched1.Unlock"
	popq	%rbx
	ret
"KCube.Fairy":                           /* (id, adr): the fairy's name; 0 nothing, 1 a program (ring 3), 2 a kernel task */
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	movl	%edi, %ebx
	movl	%esi, %r12d
	cmpl	$2, %ebx
	jl	8f
	cmpl	$MAX49, %ebx
	jge	8f
	call	"Sched1.Alive"
	testb	%al, %al
	jz	8f
	movl	%ebx, %edi
	call	"Sched1.Name"
	movl	%eax, %eax
	testl	%eax, %eax
	jz	8f
	xorl	%ecx, %ecx                         /* at most 39 letters */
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
"KCube.FairyInfo":                       /* (id, adr): [state, switches, panel, w, h] */
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	movl	%edi, %ebx
	movl	%esi, %r12d
	call	"Sched1.State"
	movl	%eax, (%r12)
	movl	%ebx, %edi
	call	"Sched1.Switches"
	movl	%eax, 4(%r12)
	movl	%ebx, %edi
	call	s49
	testq	%rax, %rax
	jz	1f
	movl	O_PANEL(%rax), %ecx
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
"KCube.Screen":                          /* (adr): [width, height, seconds since boot] */
	pushq	%rbx
	movl	%edi, %ebx
	movl	fwidth(%rip), %eax
	movl	%eax, (%rbx)
	movl	fheight(%rip), %eax
	movl	%eax, 4(%rbx)
	call	"Sched1.Ticks"
	xorl	%edx, %edx
	movl	$1000, %ecx
	divl	%ecx
	movl	%eax, 8(%rbx)
	movl	$1, %eax
	popq	%rbx
	ret
"KCube.Request":	jmp	"Net2.Request"   /* (corner, nameAdr, off, n, tag) */

/* ---------- KNet: what the kernel gives the network ---------- */
	.globl	"KNet.init", "KNet.Ms", "KNet.Sleep", "KNet.Lock", "KNet.Unlock", "KNet.Page", "KNet.PageLen", "KNet.Files", "KNet.FilesLen"
"KNet.init":	ret
"KNet.Ms":	jmp	"Sched1.Ticks"
"KNet.Sleep":                          /* (ms), at least 1 */
	cmpl	$1, %edi
	jge	1f
	movl	$1, %edi
1:	jmp	sleep19
"KNet.Lock":	jmp	"Sched1.Lock"
"KNet.Unlock":	jmp	"Sched1.Unlock"
"KNet.Page":
	leaq	page49(%rip), %rax
	ret
"KNet.PageLen":
	movl	$page49_end-page49, %eax
	ret
"KNet.Files":
	leaq	files91(%rip), %rax
	ret
"KNet.FilesLen":
	movl	$files91_end-files91, %eax
	ret

/* ---------- KStart / KTasks: what the kernel gives Kernel1 ---------- */
	.globl	"KStart.init", "KStart.Start", "KStart.CmdLine", "KStart.Show", "KStart.Panel", "KStart.Shown"
	.globl	"KTasks.init", "KTasks.Program", "KTasks.Panels"
"KStart.init":
"KTasks.init":
	ret
"KStart.Start":                       /* (nameAdr, quantum): "NAME.ELF@full" from the stick; a missing INIT.ELF is written from the kernel */
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	pushq	%r14
	pushq	%r15
	movl	%edi, %r12d
	movl	%esi, %r13d
	call	"Elf4.Start"
	movl	%eax, %ebx
	cmpl	$-1, %ebx
	jne	9f
	leaq	s_init(%rip), %rsi                 /* is it "INIT.ELF" or "INIT.ELF@..."? */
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
3:	call	"Sched1.Lock"
	leaq	s_init(%rip), %rdi
	leaq	s_w(%rip), %rsi
	call	fopen
	movq	%rax, %rbx
	testq	%rax, %rax
	jz	5f
	leaq	init49(%rip), %r14
4:	leaq	init49_end(%rip), %rax
	cmpq	%rax, %r14
	jae	41f
	movsbl	(%r14), %edi
	movq	%rbx, %rsi
	call	fputc
	incq	%r14
	jmp	4b
41:	movq	%rbx, %rdi
	call	fclose
5:	call	"Sched1.Unlock"
	leaq	s_initwritten(%rip), %rdi
	movl	$init49_end-init49, %esi
	xorl	%eax, %eax
	call	printf
	movl	%r12d, %edi                        /* the same name (with @panel) */
	movl	%r13d, %esi
	call	"Elf4.Start"
	movl	%eax, %ebx
9:	movl	%ebx, %eax
	popq	%r15
	popq	%r14
	popq	%r13
	popq	%r12
	popq	%rbx
	ret
"KStart.CmdLine":	jmp	line28
"KStart.Show":	jmp	"Panel1.Switch"
"KStart.Panel":
	call	s49
	testq	%rax, %rax
	jz	1f
	movl	O_PANEL(%rax), %eax
1:	ret
"KStart.Shown":
	movl	panel49(%rip), %eax
	ret
"KTasks.Program":                        /* is task id a (living) ring 3 program? */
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
	jmp	"Sched1.Alive"
8:	xorl	%eax, %eax
	popq	%rbx
	ret
"KTasks.Panels":	jmp	"Panel1.Last"

/* ---------- KSpace: the memory of the ring 3 programs (at 512 GB), for Elf4 and Call1 ---------- */
	.globl	"KSpace.init", "KSpace.Size", "KSpace.FromProgram", "KSpace.ToProgram", "KSpace.Space"
	.globl	"KSpace.ToSpace", "KSpace.Free", "KSpace.Create", "KSpace.Kind", "KSpace.Screen"
	.globl	"KSpace.Key", "KSpace.Rect"
"KSpace.init":	ret
"KSpace.Size":
	cmpl	$2, %edi
	jl	8f
	call	s49
	testq	%rax, %rax
	jz	8f
	cmpq	$0, O_MEM(%rax)
	je	8f
	movl	O_SIZE(%rax), %eax
	ret
8:	xorl	%eax, %eax
	ret
good49:                                     /* (off esi, n edx) in the current task's memory? -> rax = the address, or 0 */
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
	cmpq	O_SIZE(%rbx), %rdx
	ja	9f
	movq	O_FIZ(%rbx), %rax
	addq	%rcx, %rax
9:	popq	%r13
	popq	%r12
	popq	%rbx
	ret
"KSpace.FromProgram":                     /* (dst, off, n) */
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	movl	%edi, %ebx
	movl	%edx, %r13d
	call	good49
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
"KSpace.ToProgram":                      /* (off, src, n) */
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	movl	%esi, %ebx
	movl	%edx, %r13d
	movl	%edi, %esi
	call	good49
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
"KSpace.Space":                         /* (size) -> k (0..7) or -1 */
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	movl	%edi, %r12d
	testl	%r12d, %r12d
	jle	8f
	testl	$PAGE-1, %r12d
	jnz	8f
	call	"Sched1.Lock"
	xorl	%ebx, %ebx
1:	cmpl	$8, %ebx
	jge	7f
	leaq	used49(%rip), %rax
	cmpb	$0, (%rax,%rbx)
	je	2f
	incl	%ebx
	jmp	1b
2:	movslq	%r12d, %rdi
	movq	%rbx, %rsi
	shlq	$6, %rsi
	leaq	spaces49(%rip), %rax
	addq	%rax, %rsi
	call	space49
	testl	%eax, %eax
	jz	7f
	leaq	used49(%rip), %rax
	movb	$1, (%rax,%rbx)
	call	"Sched1.Unlock"
	movl	%ebx, %eax
	jmp	9f
7:	call	"Sched1.Unlock"
8:	movl	$-1, %eax
9:	popq	%r13
	popq	%r12
	popq	%rbx
	ret
spk49:                                     /* is k (edi) used? -> rax = spaces49[k], or 0 (touches only rax, r10, r11) */
	xorl	%eax, %eax
	cmpl	$8, %edi
	jae	1f
	leaq	used49(%rip), %r10
	movslq	%edi, %r11
	cmpb	$0, (%r10,%r11)
	je	1f
	shlq	$6, %r11
	leaq	spaces49(%rip), %rax
	addq	%r11, %rax
1:	ret
	.globl	"KSound.init", "KSound.FairyIn", "KSound.FairyFb", floor
floor:                                     /* FLOOR for Oberon (Sound1) */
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
	.globl	"KZone.init", "KZone.TimeZone"
"KZone.init":
	ret
"KZone.TimeZone":                            /* the time zone (tz=+H:MM), in minutes */
	jmp	timezone
"KSound.init":
	ret
"KSound.FairyIn":                         /* (id) -> the address of the fairy's .in, or 0 */
	cmpl	$64, %edi
	jae	1f
	call	s49
	movq	O_IN(%rax), %rax
	ret
1:	xorl	%eax, %eax
	ret
"KSound.FairyFb":                         /* (id) -> the address of the fairy's .fb (header + pixels), or 0 */
	cmpl	$64, %edi
	jae	1f
	call	s49
	movq	O_FB(%rax), %rax
	ret
1:	xorl	%eax, %eax
	ret
"KSpace.ToSpace":                       /* (k, off, src, n) */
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
"KSpace.Free":                     /* (k) */
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	movl	%edi, %ebx
	call	spk49
	testq	%rax, %rax
	jz	1f
	movq	%rax, %r12
	call	"Sched1.Lock"
	movq	%r12, %rdi
	call	free49
	leaq	used49(%rip), %rax
	movslq	%ebx, %rbx
	movb	$0, (%rax,%rbx)
	call	"Sched1.Unlock"
1:	popq	%r13
	popq	%r12
	popq	%rbx
	ret
"KSpace.Create":                        /* (k, entry, heap, nameAdr, quantum) -> id */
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
	movabsq	$BASE, %rax
	movl	%r13d, %ecx
	addq	%rax, %rcx
	movq	%rcx, 40(%r9)                      /* rdi: heap */
	movq	32(%r9), %rcx
	leaq	-0x100000(%rax,%rcx), %rdx
	movq	%rdx, 48(%r9)                      /* rsi: the stack (the last MB) */
	pushq	$-1                                /* slot */
	pushq	%r9                                /* u */
	pushq	%r15                               /* quantum */
	pushq	%r14                               /* name */
	movl	%r12d, %edi
	addq	%rax, %rdi                         /* rip */
	movl	$0x23, %esi
	movl	$0x1B, %edx
	movq	32(%r9), %rcx
	leaq	-8(%rax,%rcx), %rcx                /* rsp */
	xorl	%r8d, %r8d
	xorl	%r9d, %r9d
	call	create49
	addq	$32, %rsp
	testl	%eax, %eax
	js	9f
	leaq	used49(%rip), %rcx              /* the memory belongs to the task now */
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
"KSpace.Kind":                            /* (id, kind) */
	call	s49
	testq	%rax, %rax
	jz	1f
	movl	%esi, O_KIND(%rax)
1:	ret
"KSpace.Screen":	jmp	screen49
"KSpace.Key":                          /* the next key from the rk queue, or -1 */
	movzbl	key49(%rip), %ecx
	cmpb	rkw(%rip), %cl
	je	1f
	leaq	rk(%rip), %rax
	movzbl	(%rax,%rcx), %eax
	incb	key49(%rip)
	ret
1:	movl	$-1, %eax
	ret
"KSpace.Rect":                     /* (x, y, w, h, color) */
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
2:	cmpl	fwidth(%rip), %r9d
	jle	3f
	movl	fwidth(%rip), %r9d
3:	cmpl	fheight(%rip), %r10d
	jle	4f
	movl	fheight(%rip), %r10d
4:	cmpl	%r10d, %esi
	jge	9f
	movslq	%esi, %rax
	movslq	fstep(%rip), %rcx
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

/* ---------- KPixels: the pixels of the panels, the queues, the fairies' headers ---------- */
	.globl	"KPixels.init", "KPixels.Width", "KPixels.Height", "KPixels.Screen", "KPixels.SetPanel", "KPixels.Zone"
	.globl	"KPixels.Dots", "KPixels.Pointer", "KPixels.Freeze", "KPixels.ShowPanel0", "KPixels.AdrRk"
	.globl	"KPixels.AdrRkw", "KPixels.AdrRm", "KPixels.AdrRmw", "KPixels.Frame", "KPixels.HasInput"
"KPixels.init":	ret
	.globl	"KPixels.Put"
"KPixels.Put":                            /* (x, y, c): one pixel straight on the real screen; no check, the caller stays inside */
	movq	lfb(%rip), %rax
	testq	%rax, %rax
	jz	1f
	movslq	fstep(%rip), %rcx
	movslq	%esi, %rsi
	imulq	%rcx, %rsi
	movslq	%edi, %rdi
	addq	%rdi, %rsi
	movl	%edx, (%rax,%rsi,4)
1:	ret
"KPixels.Width":
	movl	fwidth(%rip), %eax
	ret
"KPixels.Height":
	movl	fheight(%rip), %eax
	ret
"KPixels.Screen":
	cmpq	$0, lfb(%rip)
	setne	%al
	ret
"KPixels.SetPanel":
	movl	%edi, panel49(%rip)
	ret
	.globl	"KPixels.Hide"
"KPixels.Hide":                           /* (on) Toor7-103 */
	andl	$1, %edi
	movl	%edi, hide49(%rip)
	ret
"KPixels.Zone":                           /* (x0, y0, x1, y1): the zone, and the pointer if it was there */
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	pushq	%r14
	pushq	%r15
	movl	%edi, %ebx
	movl	%esi, %r12d
	movl	%edx, %r13d
	movl	%ecx, %r14d
	call	zone49
	cmpl	$0, panel49(%rip)
	je	9f
	cmpl	$0, hide49(%rip)
	jne	9f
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
"KPixels.Dots":                         /* (n, active) */
	cmpq	$0, lfb(%rip)
	je	1f
	jmp	dots49
1:	ret
"KPixels.Pointer":                        /* the pointer at the mouse's new place */
	cmpq	$0, lfb(%rip)
	je	9f
	cmpl	$0, panel49(%rip)
	je	9f
	movl	mx49(%rip), %eax
	cmpl	curx49(%rip), %eax
	jne	1f
	movl	my49(%rip), %eax
	cmpl	cury49(%rip), %eax
	je	9f
1:	subq	$8, %rsp
	movl	$0, hide49(%rip)
	movl	curx49(%rip), %edi
	movl	cury49(%rip), %esi
	leal	8(%rdi), %edx
	leal	12(%rsi), %ecx
	call	zone49
	movl	mx49(%rip), %edi
	movl	my49(%rip), %esi
	call	cursor49
	addq	$8, %rsp
9:	ret
"KPixels.Freeze":                        /* what the kernel sees while it is on another panel */
	xorl	%ecx, %ecx
1:	movl	inbuf(,%rcx,4), %eax
	movl	%eax, frozen49(,%rcx,4)
	incl	%ecx
	cmpl	$17, %ecx
	jb	1b
	ret
"KPixels.ShowPanel0":                   /* the kernel's last frame, on the screen again */
	movq	last49(%rip), %rsi
	testq	%rsi, %rsi
	jz	1f
	cmpq	$0, lfb(%rip)
	je	1f
	leaq	fbhdr+32(%rip), %rdi
	movslq	fwidth(%rip), %rdx
	movslq	fheight(%rip), %rax
	imulq	%rax, %rdx
	shlq	$2, %rdx
	jmp	memcpy
1:	ret
"KPixels.AdrRk":
	leaq	rk(%rip), %rax
	ret
"KPixels.AdrRkw":
	leaq	rkw(%rip), %rax
	ret
"KPixels.AdrRm":
	leaq	rm(%rip), %rax
	ret
"KPixels.AdrRmw":
	leaq	rmw(%rip), %rax
	ret
"KPixels.Frame":                          /* the frame number in the fairy's header, or -1 */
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
"KPixels.HasInput":
	call	s49
	testq	%rax, %rax
	jz	1f
	cmpq	$0, O_IN(%rax)
	setne	%al
	ret
1:	xorl	%eax, %eax
	ret

/* ---------- KRuntime: what Keyboard1 needs ---------- */
	.globl	"KRuntime.init", "KRuntime.Ready", "KRuntime.AdrInbuf", "KRuntime.AdrRmt", "KRuntime.Rkr", "KRuntime.Rmr"
	.globl	"KRuntime.Tsc", "KRuntime.TscMs", "KRuntime.MouseK", "KRuntime.Cli", "KRuntime.Flags", "KRuntime.Reboot", "KRuntime.Acpi"
"KRuntime.init":	ret
"KRuntime.Ready":
	cmpb	$1, ps2_gata(%rip)
	sete	%al
	ret
"KRuntime.AdrInbuf":
	leaq	inbuf(%rip), %rax
	ret
"KRuntime.AdrRmt":
	leaq	rmt(%rip), %rax
	ret
"KRuntime.Rkr":
	movzbl	rkr(%rip), %eax
	ret
"KRuntime.Rmr":
	movzbl	rmr(%rip), %eax
	ret
"KRuntime.Tsc":
	rdtsc
	ret
"KRuntime.TscMs":                          /* TSC ticks per ms, at most 0x7FFFFFFF / 30 */
	movq	tsc_ms(%rip), %rax
	cmpq	$0x7FFFFFFF/30, %rax
	jbe	1f
	movl	$0x7FFFFFFF/30, %eax
1:	ret
"KRuntime.MouseK":
	movl	mouse_k(%rip), %eax
	ret
"KRuntime.Cli":
	pushfq
	popq	%rax
	cli
	ret
"KRuntime.Flags":
	testl	$0x200, %edi
	jz	1f
	sti
1:	ret
"KRuntime.Acpi":                       /* the record of the Gate, +48 (64 bits): the ACPI tables; 0 = above 4 GB, or another loader */
	xorl	%eax, %eax
	cmpl	$0x50373750, mb_semn(%rip)
	jne	1f
	movq	mb_info(%rip), %rcx
	cmpl	$0, 52(%rcx)
	jne	1f
	movl	48(%rcx), %eax
1:	ret
"KRuntime.Reboot":                     /* Ctrl+Alt+Del: the 8042 resets the board; if not, an empty IDT + int3 */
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

/* ---------- KGlue: what the kernel gives Glue1 ---------- */
	.globl	"KGlue.init", "KGlue.Input", "KGlue.HasPix"
"KGlue.init":	ret
"KGlue.Input":	jmp	input
"KGlue.HasPix":                         /* has the kernel already drawn a frame? */
	cmpq	$0, last49(%rip)
	setne	%al
	ret

/* ---------- data ---------- */
	.section .rodata
s_fb:	.asciz	"toor7.fb"
s_noidt:	.asciz	"Toor7: no IDT, running without the scheduler\n"
s_idle:	.asciz	"idle"
s_main:	.asciz	"main"
s_clock:	.asciz	"clock"
s_panels:	.asciz	"panels"
s_cube:	.asciz	"cube"
s_net:	.asciz	"net"
s_hello:	.asciz	"Toor7-103: no C - assembly (boot, glue) + Oberon (the rest)\n"
s_mem:	.asciz	"Memory1: %d MB, from %p (malloc and free in Oberon)\n"
s_question:	.asciz	"?"
s_exc1:	.asciz	"\nToor7: program '%s' (task %d, ring 3) raised exception %d - stopping it\n"
s_exc2:	.asciz	"  RIP=%p (in the program: +%x)  error code=%x"
s_exc3:	.asciz	"  CR2=%p"
s_exc4:	.asciz	"\n  the rest of the system keeps running\n"
s_init:	.asciz	"INIT.ELF"
s_w:	.asciz	"w"
s_initwritten:	.asciz	"Toor7: INIT.ELF was not on the stick; wrote it from the kernel (%d bytes)\n"
	.p2align 3
shape49:                                   /* the pointer: 12 rows (offsets from shape49) */
	.quad	f0-shape49, f1-shape49, f2-shape49, f3-shape49, f4-shape49, f5-shape49
	.quad	f6-shape49, f7-shape49, f8-shape49, f9-shape49, f10-shape49, f11-shape49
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
init49:	.incbin	"INIT97.ELF"               /* INIT.ELF inside the kernel (Init3, English) */
init49_end:
page49:	.incbin	"cube31.html"               /* Cube page for the browser (English) */
page49_end:
	.byte	0
files91:	.incbin	"files1.html"              /* the page of the files of the house (Toor7-91) */
files91_end:
	.byte	0

	.data
hide49:	.long	0
curx49:	.long	-100                       /* where the pointer is drawn */
cury49:	.long	-100
	.globl	line28b
line28b:	.ascii	"CMDLINE:"                /* the line written in the kernel (after "CMDLINE:"), if the boot loader gives none */
	.zero	120

	.bss
	.p2align 4
tasks49:	.zero	MAX49*S49
spaces49:	.zero	8*64
used49:	.zero	8
g49:	.zero	20
	.p2align 3
cr3_49:	.zero	8
base49:	.zero	8
cap49:	.zero	8
last49:	.zero	8
panel49:	.zero	4
pz_lock:	.zero	4
pz_ready:	.zero	1
	.pushsection .rodata
s_pz:	.asciz	"\nWATCHDOG: stuck 3 s - task %d, rip %lx, ring %d, lock %d\n"
	.popsection
mx49:	.zero	4
my49:	.zero	4
mb49:	.zero	4
frozen49:	.zero	17*4
ready49:	.zero	1
key49:	.zero	1
arenag49:	.zero	1
name49:	.zero	256
cubn49:	.zero	64
	.p2align 4
arena49:	.zero	ARENA
	.text

	.include "twin1.s"
	.include "bridge1.s"
	.include "link1.s"
