/* uefi8.s - Toor7 Gate 1i (from uefi7.s; new: whole disks, files piece by piece, the clock, switching off): the thin layer between Oberon (Gate1.Mod) and the UEFI firmware.
   Only what cannot be written in Oberon lives here: the UEFI calls (Win64 ABI), 64-bit addresses and the jump
   from long mode to 32-bit protected mode, where the Toor7 kernel starts (_start32).
   Pion & Claude, 15.12.2026 */

	.text

/* common prologue/epilogue: save everything callee-saved (Win64), 32 bytes shadow + 2 stack arguments + locals */
.macro INTRA
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%rbx
	pushq	%rsi
	pushq	%rdi
	pushq	%r12
	pushq	%r13
	pushq	%r14
	pushq	%r15
	subq	$88, %rsp                  /* [rsp+0..31] shadow, [rsp+32] arg5, [rsp+40] arg6, [rsp+48..87] locals */
.endm
.macro IESI
	addq	$88, %rsp
	popq	%r15
	popq	%r14
	popq	%r13
	popq	%r12
	popq	%rdi
	popq	%rsi
	popq	%rbx
	popq	%rbp
	ret
.endm

/* ---------- entry from the firmware ---------- */
	.globl	efi_main
efi_main:                                  /* (ImageHandle, SystemTable) */
	INTRA
	movq	%rcx, image(%rip)
	movq	%rdx, systab(%rip)
	movq	96(%rdx), %rax
	movq	%rax, bs(%rip)
	movq	64(%rdx), %rax
	movq	%rax, conout(%rip)
	movq	48(%rdx), %rax
	movq	%rax, conin(%rip)
	/* no watchdog (otherwise the firmware reboots after 5 minutes in the menu) */
	xorl	%ecx, %ecx
	xorl	%edx, %edx
	xorl	%r8d, %r8d
	xorl	%r9d, %r9d
	movq	bs(%rip), %rax
	call	*256(%rax)
	/* our image -> the device we started from -> its file system */
	movq	image(%rip), %rcx
	leaq	guid_li(%rip), %rdx
	leaq	li(%rip), %r8
	movq	bs(%rip), %rax
	call	*152(%rax)
	testq	%rax, %rax
	jnz	1f
	movq	li(%rip), %rax
	movq	24(%rax), %rcx
	movq	%rcx, dev(%rip)
	leaq	guid_sfs(%rip), %rdx
	leaq	48(%rsp), %r8
	movq	bs(%rip), %rax
	call	*152(%rax)
	testq	%rax, %rax
	jnz	1f
	movq	48(%rsp), %rcx
	leaq	root(%rip), %rdx
	call	*8(%rcx)                           /* OpenVolume */
	movq	dev(%rip), %rax
	movq	%rax, dev0(%rip)
	movq	root(%rip), %rax
	movq	%rax, root0(%rip)
1:	movq	conout(%rip), %rcx
	movl	$1, %edx
	call	*64(%rcx)                          /* EnableCursor(FALSE) */
	call	main
	xorl	%eax, %eax
	IESI

	.globl	"Uefi.init"
"Uefi.init":
	ret

/* ---------- text screen ---------- */
	.globl	"Uefi.Char"
"Uefi.Char":                              /* (c) */
	INTRA
	cmpl	$10, %ecx
	jne	1f
	movl	$0x000a000d, 48(%rsp)
	movw	$0, 52(%rsp)
	jmp	2f
1:	movzbl	%cl, %ecx
	movl	%ecx, 48(%rsp)                     /* char + 0 */
2:	movq	conout(%rip), %rcx
	leaq	48(%rsp), %rdx
	call	*8(%rcx)                           /* OutputString */
	IESI

	.globl	"Uefi.Color"
"Uefi.Color":
	INTRA
	movl	%ecx, %edx
	andl	$15, %edx
	movq	conout(%rip), %rcx
	call	*40(%rcx)                          /* SetAttribute */
	IESI

	.globl	"Uefi.Clear"
"Uefi.Clear":
	INTRA
	movq	conout(%rip), %rcx
	call	*48(%rcx)                          /* ClearScreen */
	IESI

	.globl	"Uefi.Key"
"Uefi.Key":                               /* -1, a character, or 1000 + code (up 1001, down 1002) */
	INTRA
	movl	$0, 48(%rsp)
	movq	conin(%rip), %rcx
	leaq	48(%rsp), %rdx
	call	*8(%rcx)                           /* ReadKeyStroke */
	testq	%rax, %rax
	movl	$-1, %eax
	jnz	9f
	movzwl	50(%rsp), %eax                     /* UnicodeChar */
	testl	%eax, %eax
	jnz	9f
	movzwl	48(%rsp), %eax                     /* ScanCode */
	addl	$1000, %eax
9:	IESI

	.globl	"Uefi.Stall"
"Uefi.Stall":
	INTRA
	movl	%ecx, %ecx
	movq	bs(%rip), %rax
	call	*248(%rax)                         /* Stall */
	IESI

/* ---------- memory ---------- */
	.globl	"Uefi.Pages"
"Uefi.Pages":                              /* (n, type, below) -> address or 0 */
	INTRA
	movl	%r8d, %eax
	movq	%rax, 48(%rsp)                     /* at most this address (unsigned, below 4 GB) */
	movl	%ecx, %r8d                         /* pages */
	leaq	48(%rsp), %r9
	movl	$1, %ecx                           /* AllocateMaxAddress */
	movq	bs(%rip), %rax
	call	*40(%rax)
	testq	%rax, %rax
	movl	$0, %eax
	jnz	9f
	movl	48(%rsp), %eax
9:	IESI

	.globl	"Uefi.PagesAt"
"Uefi.PagesAt":                            /* (addr, n) -> BOOLEAN */
	INTRA
	movl	%ecx, %eax
	movq	%rax, 48(%rsp)
	movl	%edx, %r8d
	leaq	48(%rsp), %r9
	movl	$2, %ecx                           /* AllocateAddress */
	movl	$2, %edx                           /* EfiLoaderData */
	movq	bs(%rip), %rax
	call	*40(%rax)
	testq	%rax, %rax
	sete	%al
	movzbl	%al, %eax
	IESI

	.globl	"Uefi.MemoryMap"
"Uefi.MemoryMap":                               /* (where, max, VAR desc) -> bytes */
	INTRA
	movq	%r8, %rbx
	movl	%edx, %eax
	movq	%rax, 48(%rsp)                     /* size */
	movl	%ecx, %edx                         /* buffer */
	leaq	48(%rsp), %rcx
	leaq	56(%rsp), %r8                      /* map key */
	leaq	64(%rsp), %r9                      /* size of one entry */
	leaq	72(%rsp), %rax
	movq	%rax, 32(%rsp)                     /* version */
	movq	bs(%rip), %rax
	call	*56(%rax)                          /* GetMemoryMap */
	testq	%rax, %rax
	movl	$0, %eax
	jnz	9f
	movl	64(%rsp), %eax
	movl	%eax, (%rbx)
	movl	48(%rsp), %eax
9:	IESI

/* ---------- files on the current volume ---------- */
name16:                                    /* rcx = Oberon name (UTF-8), edx = length -> name_u (UTF-16), eax = how many */
	leaq	name_u(%rip), %rax
	xorl	%r8d, %r8d
	xorl	%r10d, %r10d
1:	cmpl	%edx, %r10d
	jae	2f
	cmpl	$255, %r8d
	jae	2f
	movzbl	(%rcx,%r10), %r9d
	incl	%r10d
	testl	%r9d, %r9d
	jz	2f
	cmpl	$'/', %r9d
	jne	3f
	movl	$'\\', %r9d
3:	cmpl	$0xc0, %r9d
	jb	5f
	cmpl	$0xe0, %r9d
	jae	4f
	andl	$0x1f, %r9d
	jmp	6f
4:	andl	$0x0f, %r9d
	shll	$6, %r9d
	movzbl	(%rcx,%r10), %r11d
	incl	%r10d
	andl	$0x3f, %r11d
	orl	%r11d, %r9d
6:	shll	$6, %r9d
	movzbl	(%rcx,%r10), %r11d
	incl	%r10d
	andl	$0x3f, %r11d
	orl	%r11d, %r9d
5:	movw	%r9w, (%rax,%r8,2)
	incl	%r8d
	jmp	1b
2:	movw	$0, (%rax,%r8,2)
	movl	%r8d, %eax
	ret

open_file:                                  /* rcx, edx = name -> rax = file or 0 */
	pushq	%rbx
	subq	$48, %rsp
	call	name16
	xorl	%eax, %eax
	movq	root(%rip), %rcx
	testq	%rcx, %rcx
	jz	9f
	movq	$0, 40(%rsp)
	leaq	40(%rsp), %rdx
	leaq	name_u(%rip), %r8
	movl	$1, %r9d                           /* read */
	movq	$0, 32(%rsp)
	call	*8(%rcx)                           /* Open */
	testq	%rax, %rax
	movl	$0, %eax
	jnz	9f
	movq	40(%rsp), %rax
9:	addq	$48, %rsp
	popq	%rbx
	ret

	.globl	"Uefi.Size"
"Uefi.Size":                              /* (name) -> bytes or -1 */
	INTRA
	call	open_file
	movl	$-1, %ebx
	testq	%rax, %rax
	jz	9f
	movq	%rax, %rsi
	movq	%rsi, %rcx
	movq	$-1, %rdx
	call	*56(%rsi)                          /* SetPosition(end) */
	movq	$0, 48(%rsp)
	movq	%rsi, %rcx
	leaq	48(%rsp), %rdx
	call	*48(%rsi)                          /* GetPosition */
	movl	48(%rsp), %ebx
	movq	%rsi, %rcx
	call	*16(%rsi)                          /* Close */
9:	movl	%ebx, %eax
	IESI

	.globl	"Uefi.Read"
"Uefi.Read":                             /* (name, where, max) -> bytes read or -1 */
	INTRA
	movl	%r8d, %r12d
	movl	%r9d, %r13d
	call	open_file
	movl	$-1, %ebx
	testq	%rax, %rax
	jz	9f
	movq	%rax, %rsi
	movq	%r13, 48(%rsp)
	movq	%rsi, %rcx
	leaq	48(%rsp), %rdx
	movq	%r12, %r8
	call	*32(%rsi)                          /* Read */
	testq	%rax, %rax
	jnz	8f
	movl	48(%rsp), %ebx
8:	movq	%rsi, %rcx
	call	*16(%rsi)                          /* Close */
9:	movl	%ebx, %eax
	IESI

/* ---------- graphics screen (GOP, in the mode the firmware left it) ---------- */
	.globl	"Uefi.Screen"
"Uefi.Screen":                               /* (VAR low, high, pitch, width, height, format) -> BOOLEAN */
	INTRA
	movq	%rcx, %r12
	movq	%rdx, %r13
	movq	%r8, %r14
	movq	%r9, %r15
	leaq	guid_gop(%rip), %rcx
	xorl	%edx, %edx
	leaq	48(%rsp), %r8
	movq	bs(%rip), %rax
	call	*320(%rax)                         /* LocateProtocol */
	testq	%rax, %rax
	movl	$0, %eax
	jnz	9f
	movq	48(%rsp), %rax
	movq	24(%rax), %rax                     /* Mode */
	movq	24(%rax), %rcx                     /* FrameBufferBase */
	movl	%ecx, (%r12)
	shrq	$32, %rcx
	movl	%ecx, (%r13)
	movq	8(%rax), %rax                      /* Info */
	movl	32(%rax), %ecx                     /* PixelsPerScanLine */
	shll	$2, %ecx
	movl	%ecx, (%r14)
	movl	4(%rax), %ecx
	movl	%ecx, (%r15)
	movq	48(%rbp), %rdx
	movl	8(%rax), %ecx
	movl	%ecx, (%rdx)
	movq	56(%rbp), %rdx
	movl	12(%rax), %ecx                     /* PixelFormat: 0 RGBx, 1 BGRx, 2 bitmask, 3 no framebuffer */
	movl	%ecx, (%rdx)
	xorl	%eax, %eax
	cmpl	$2, %ecx
	setb	%al
9:	IESI

gop:                                       /* -> rax = the graphics output protocol, 0 = there is none */
	subq	$56, %rsp
	leaq	guid_gop(%rip), %rcx
	xorl	%edx, %edx
	leaq	40(%rsp), %r8
	movq	%rdx, (%r8)
	movq	bs(%rip), %rax
	call	*320(%rax)
	testq	%rax, %rax
	movl	$0, %eax
	jnz	1f
	movq	40(%rsp), %rax
1:	addq	$56, %rsp
	ret

	.globl	"Uefi.Graphics"
"Uefi.Graphics":                             /* (VAR width, height) -> BOOLEAN */
	INTRA
	movq	%rcx, %r12
	movq	%rdx, %r13
	call	gop
	movq	%rax, gop_p(%rip)
	testq	%rax, %rax
	jz	9f
	movq	24(%rax), %rax                     /* Mode */
	movq	8(%rax), %rax                      /* Info */
	movl	4(%rax), %ecx
	movl	%ecx, (%r12)
	movl	8(%rax), %ecx
	movl	%ecx, (%r13)
	movl	$1, %eax
9:	IESI

	.globl	"Uefi.Fill"
"Uefi.Fill":                                 /* (x, y, w, h, c): Blt, EfiBltVideoFill */
	pushq	%rbp
	movq	%rsp, %rbp
	subq	$112, %rsp                         /* 32 shadow, 6 arguments, the point */
	movl	48(%rbp), %eax
	movl	%eax, 96(%rsp)
	movl	%ecx, %ecx
	movl	%edx, %edx
	movl	%r8d, %r8d
	movl	%r9d, %r9d
	movq	$0, 32(%rsp)                       /* SourceY */
	movq	%rcx, 40(%rsp)
	movq	%rdx, 48(%rsp)
	movq	%r8, 56(%rsp)
	movq	%r9, 64(%rsp)
	movq	$0, 72(%rsp)
	leaq	96(%rsp), %rdx
	xorl	%r8d, %r8d
	xorl	%r9d, %r9d                         /* SourceX */
	movq	gop_p(%rip), %rcx
	testq	%rcx, %rcx
	jz	9f
	call	*16(%rcx)
9:	movq	%rbp, %rsp
	popq	%rbp
	ret

	.globl	"Uefi.Blt"
"Uefi.Blt":                                  /* (points, len, x, y, w, h): Blt, EfiBltBufferToVideo */
	pushq	%rbp
	movq	%rsp, %rbp
	subq	$112, %rsp
	movl	48(%rbp), %r10d                    /* w */
	movl	56(%rbp), %r11d                    /* h */
	movl	%r10d, %eax
	imull	%r11d, %eax
	cmpl	%edx, %eax
	ja	9f
	movl	%r8d, %r8d
	movl	%r9d, %r9d
	movq	$0, 32(%rsp)
	movq	%r8, 40(%rsp)
	movq	%r9, 48(%rsp)
	movq	%r10, 56(%rsp)
	movq	%r11, 64(%rsp)
	shlq	$2, %r10
	movq	%r10, 72(%rsp)
	movq	%rcx, %rdx
	movl	$2, %r8d
	xorl	%r9d, %r9d
	movq	gop_p(%rip), %rcx
	testq	%rcx, %rcx
	jz	9f
	call	*16(%rcx)
9:	movq	%rbp, %rsp
	popq	%rbp
	ret

	.globl	"Uefi.Serial"
"Uefi.Serial":                               /* (c): the serial port, only where a hypervisor says it is one (a port that nobody reads can be slow) */
	INTRA
	movl	%ecx, %r12d
	movq	ser_p(%rip), %rax
	testq	%rax, %rax
	jnz	2f
	movl	$1, %eax
	cpuid
	btl	$31, %ecx
	movq	$1, ser_p(%rip)
	jnc	9f
	leaq	guid_ser(%rip), %rcx
	xorl	%edx, %edx
	leaq	48(%rsp), %r8
	movq	bs(%rip), %rax
	call	*320(%rax)
	testq	%rax, %rax
	jnz	9f
	movq	48(%rsp), %rax
	movq	%rax, ser_p(%rip)
2:	cmpq	$1, %rax
	je	9f
	movq	%rax, %rcx
	movb	%r12b, 56(%rsp)
	movq	$1, 48(%rsp)
	leaq	48(%rsp), %rdx
	leaq	56(%rsp), %r8
	call	*40(%rax)                          /* Write */
	cmpl	$10, %r12d
	jne	9f
	movq	ser_p(%rip), %rcx
	movb	$13, 56(%rsp)
	movq	$1, 48(%rsp)
	leaq	48(%rsp), %rdx
	leaq	56(%rsp), %r8
	call	*40(%rcx)
9:	IESI

	.globl	"Uefi.Modes"
"Uefi.Modes":                                /* () -> INTEGER */
	subq	$40, %rsp
	call	gop
	testq	%rax, %rax
	jz	1f
	movq	24(%rax), %rax
	movl	(%rax), %eax                       /* MaxMode */
1:	addq	$40, %rsp
	ret

	.globl	"Uefi.Mode"
"Uefi.Mode":                                 /* () -> INTEGER */
	subq	$40, %rsp
	call	gop
	movq	%rax, %rcx
	movl	$-1, %eax
	testq	%rcx, %rcx
	jz	1f
	movq	24(%rcx), %rcx
	movl	4(%rcx), %eax
1:	addq	$40, %rsp
	ret

	.globl	"Uefi.ModeInfo"
"Uefi.ModeInfo":                             /* (i, VAR width, height, format) -> BOOLEAN */
	INTRA
	movl	%ecx, %ebx
	movq	%rdx, %r12
	movq	%r8, %r13
	movq	%r9, %r14
	call	gop
	testq	%rax, %rax
	jz	9f
	movq	%rax, %rcx
	movl	%ebx, %edx
	leaq	48(%rsp), %r8                      /* SizeOfInfo */
	leaq	56(%rsp), %r9                      /* Info: the firmware gives a buffer */
	call	*(%rax)                            /* QueryMode */
	testq	%rax, %rax
	movl	$0, %eax
	jnz	9f
	movq	56(%rsp), %rcx
	movl	4(%rcx), %eax
	movl	%eax, (%r12)
	movl	8(%rcx), %eax
	movl	%eax, (%r13)
	movl	12(%rcx), %eax
	movl	%eax, (%r14)
	movq	bs(%rip), %rax
	call	*72(%rax)                          /* FreePool(Info) */
	movl	$1, %eax
9:	IESI

	.globl	"Uefi.SetMode"
"Uefi.SetMode":                              /* (i) -> BOOLEAN */
	INTRA
	movl	%ecx, %ebx
	call	gop
	testq	%rax, %rax
	jz	9f
	movq	%rax, %rcx
	movl	%ebx, %edx
	call	*8(%rax)                           /* SetMode */
	testq	%rax, %rax
	sete	%al
	movzbl	%al, %eax
9:	IESI

	.globl	"Uefi.Panel"
"Uefi.Panel":                                /* (VAR width, height) -> BOOLEAN: the preferred timing of the EDID, active or discovered */
	INTRA
	movq	%rcx, %r12
	movq	%rdx, %r13
	leaq	guid_eda(%rip), %rbx
	movl	$2, %esi
1:	movq	%rbx, %rcx
	xorl	%edx, %edx
	leaq	48(%rsp), %r8
	movq	bs(%rip), %rax
	call	*320(%rax)                         /* LocateProtocol */
	testq	%rax, %rax
	jnz	2f
	movq	48(%rsp), %rax
	cmpl	$128, (%rax)                       /* SizeOfEdid */
	jb	2f
	movq	8(%rax), %rax                      /* Edid */
	testq	%rax, %rax
	jz	2f
	cmpl	$0xffffff00, (%rax)                /* 00 FF FF FF FF FF FF 00 */
	jne	2f
	cmpw	$0, 54(%rax)                       /* the first timing: a pixel clock */
	je	2f
	movzbl	56(%rax), %ecx
	movzbl	58(%rax), %edx
	andl	$0xf0, %edx
	shll	$4, %edx
	orl	%edx, %ecx
	movzbl	59(%rax), %edi
	movzbl	61(%rax), %edx
	andl	$0xf0, %edx
	shll	$4, %edx
	orl	%edx, %edi
	cmpl	$640, %ecx
	jb	2f
	cmpl	$480, %edi
	jb	2f
	movl	%ecx, (%r12)
	movl	%edi, (%r13)
	movl	$1, %eax
	jmp	9f
2:	addq	$16, %rbx
	decl	%esi
	jnz	1b
	xorl	%eax, %eax
9:	IESI

/* ---------- another UEFI program (Limine, as fallback) ---------- */
	.globl	"Uefi.Launch"
"Uefi.Launch":                            /* (name) -> FALSE if it did not work */
	INTRA
	movq	%rcx, %r12
	movl	%edx, %r13d
	movq	%r12, %rcx
	movl	%r13d, %edx
	call	"Uefi.Size"
	testl	%eax, %eax
	jle	8f
	movl	%eax, %r14d                        /* size */
	movl	%eax, %ecx
	shrl	$12, %ecx
	incl	%ecx
	movl	$4, %edx
	movl	$-1, %r8d
	call	"Uefi.Pages"
	testl	%eax, %eax
	jz	8f
	movl	%eax, %r15d                        /* the buffer */
	movq	%r12, %rcx
	movl	%r13d, %edx
	movl	%r15d, %r8d
	movl	%r14d, %r9d
	call	"Uefi.Read"
	cmpl	%r14d, %eax
	jne	8f
	movq	%r12, %rcx
	movl	%r13d, %edx
	leaq	path_buf(%rip), %r8
	call	file_path
	testl	%eax, %eax
	jz	8f
	xorl	%ecx, %ecx                         /* BootPolicy */
	movq	image(%rip), %rdx
	leaq	path_buf(%rip), %r8
	movl	%r15d, %r9d
	movq	%r14, 32(%rsp)
	leaq	56(%rsp), %rax
	movq	%rax, 40(%rsp)
	movq	bs(%rip), %rax
	call	*200(%rax)                         /* LoadImage */
	testq	%rax, %rax
	jnz	8f
	movq	56(%rsp), %rcx
	xorl	%edx, %edx
	xorl	%r8d, %r8d
	movq	bs(%rip), %rax
	call	*208(%rax)                         /* StartImage (returns only if Limine exits) */
8:	xorl	%eax, %eax
	IESI

/* UEFI device path to a file on the current volume: device path + file node (4/4) + end */
file_path:                               /* rcx, edx = name; r8 = where -> eax = bytes (0: not possible) */
	pushq	%rsi
	pushq	%rdi
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	subq	$48, %rsp
	movq	%rcx, %r12
	movl	%edx, %r13d
	movq	%r8, %rbx
	movq	dev(%rip), %rcx
	leaq	guid_dp(%rip), %rdx
	leaq	40(%rsp), %r8
	movq	bs(%rip), %rax
	call	*152(%rax)                         /* HandleProtocol(DevicePath) */
	testq	%rax, %rax
	movl	$0, %eax
	jnz	9f
	movq	40(%rsp), %rsi
	movq	%rbx, %rdi
1:	cmpb	$0x7f, (%rsi)
	je	2f
	movzwl	2(%rsi), %ecx
	rep movsb
	jmp	1b
2:	movq	%r12, %rcx
	movl	%r13d, %edx
	call	name16                             /* eax = chars */
	leal	6(%rax,%rax), %ecx                 /* 4 + 2 * (chars + 1) */
	movb	$4, (%rdi)
	movb	$4, 1(%rdi)
	movw	%cx, 2(%rdi)
	leaq	name_u(%rip), %rsi
	leal	2(%rax,%rax), %ecx
	addq	$4, %rdi
	rep movsb
	movl	$0x0004ff7f, (%rdi)
	leaq	4(%rdi), %rax
	subq	%rbx, %rax
9:	addq	$48, %rsp
	popq	%r13
	popq	%r12
	popq	%rbx
	popq	%rdi
	popq	%rsi
	ret

	.globl	"Uefi.Path"
"Uefi.Path":                                /* (name, where) -> bytes */
	INTRA
	movl	%r8d, %r8d
	call	file_path
	IESI

/* ---------- volumes ---------- */
	.globl	"Uefi.Volumes"
"Uefi.Volumes":                              /* -> how many volumes (file systems) the firmware sees */
	movl	nvol(%rip), %eax
	ret

	.globl	"Uefi.Look"
"Uefi.Look":                                 /* make the list of volumes again (the stick, the laptop boot partition ...) -> how many */
	INTRA
	movq	vol_list(%rip), %rcx
	testq	%rcx, %rcx
	jz	1f
	movq	bs(%rip), %rax
	call	*72(%rax)                          /* FreePool: the old list */
1:	movq	$0, vol_list(%rip)
	movq	$0, nvol(%rip)
	movl	$2, %ecx                           /* ByProtocol */
	leaq	guid_sfs(%rip), %rdx
	xorl	%r8d, %r8d
	leaq	nvol(%rip), %r9
	leaq	vol_list(%rip), %rax
	movq	%rax, 32(%rsp)
	movq	bs(%rip), %rax
	call	*312(%rax)                         /* LocateHandleBuffer */
	testq	%rax, %rax
	jz	2f
	movq	$0, nvol(%rip)
	movq	$0, vol_list(%rip)
2:	movl	nvol(%rip), %eax
	IESI

	.globl	"Uefi.Wake"
"Uefi.Wake":                                 /* start the drivers of every device: a firmware in a hurry only wakes the disk it boots from */
	INTRA
	movq	$0, 48(%rsp)
	movq	$0, 56(%rsp)
	xorl	%ecx, %ecx                         /* AllHandles */
	xorl	%edx, %edx
	xorl	%r8d, %r8d
	leaq	48(%rsp), %r9
	leaq	56(%rsp), %rax
	movq	%rax, 32(%rsp)
	movq	bs(%rip), %rax
	call	*312(%rax)                         /* LocateHandleBuffer */
	testq	%rax, %rax
	jnz	9f
	movq	48(%rsp), %rsi
	movq	56(%rsp), %rdi
	xorl	%ebx, %ebx
1:	cmpq	%rsi, %rbx
	jae	2f
	movq	(%rdi,%rbx,8), %rcx
	xorl	%edx, %edx
	xorl	%r8d, %r8d
	movl	$1, %r9d                           /* and everything behind it */
	movq	bs(%rip), %rax
	call	*264(%rax)                         /* ConnectController; what has no driver only answers "not found" */
	incq	%rbx
	jmp	1b
2:	movq	%rdi, %rcx
	movq	bs(%rip), %rax
	call	*72(%rax)                          /* FreePool */
9:	IESI

	.globl	"Uefi.Volume"
"Uefi.Volume":                               /* (i) -> BOOLEAN; i < 0: the Gate's own volume. From now on files come from it */
	INTRA
	testl	%ecx, %ecx
	jns	1f
	movq	dev0(%rip), %rax
	movq	%rax, dev(%rip)
	movq	root0(%rip), %rax
	movq	%rax, root(%rip)
	movl	$1, %eax
	jmp	9f
1:	xorl	%eax, %eax
	cmpl	nvol(%rip), %ecx
	jae	9f
	movq	vol_list(%rip), %rax
	movq	(%rax,%rcx,8), %rbx
	movq	%rbx, %rcx
	leaq	guid_sfs(%rip), %rdx
	leaq	48(%rsp), %r8
	movq	bs(%rip), %rax
	call	*152(%rax)
	testq	%rax, %rax
	movl	$0, %eax
	jnz	9f
	movq	48(%rsp), %rcx
	leaq	56(%rsp), %rdx
	call	*8(%rcx)                           /* OpenVolume */
	testq	%rax, %rax
	movl	$0, %eax
	jnz	9f
	movq	%rbx, dev(%rip)
	movq	56(%rsp), %rax
	movq	%rax, root(%rip)
	movl	$1, %eax
9:	IESI

	.globl	"Uefi.Own"
"Uefi.Own":                             /* (i) -> is volume i the one the Gate started from? */
	xorl	%eax, %eax
	cmpl	nvol(%rip), %ecx
	jae	9f
	movq	vol_list(%rip), %rax
	movq	(%rax,%rcx,8), %rdx
	xorl	%eax, %eax
	cmpq	dev0(%rip), %rdx
	sete	%al
9:	ret

/* ---------- writing to the current volume (for installing) ---------- */
	.globl	"Uefi.Write"
"Uefi.Write":                               /* (name, where, n) -> BOOLEAN; also makes the folders on the path */
	INTRA
	movq	%rcx, %r12
	movl	%edx, %r13d
	movl	%r8d, %r14d                        /* buffer */
	movl	%r9d, %r15d                        /* bytes */
	movq	%r12, %rcx
	movl	%r13d, %edx
	call	name16
	movl	%eax, %ebx                         /* chars */
	movl	$1, %esi                           /* skip the leading backslash */
1:	cmpl	%ebx, %esi
	jae	3f
	leaq	name_u(%rip), %rax
	cmpw	$0x5c, (%rax,%rsi,2)
	jne	2f
	movw	$0, (%rax,%rsi,2)                  /* the folder up to here */
	movl	$0x10, %eax                        /* EFI_FILE_DIRECTORY */
	call	open_create
	testq	%rax, %rax
	jz	4f
	movq	%rax, %rcx
	call	*16(%rax)                          /* Close */
4:	leaq	name_u(%rip), %rax
	movw	$0x5c, (%rax,%rsi,2)
2:	incl	%esi
	jmp	1b
3:	xorl	%eax, %eax                         /* the file: create it, delete it (if it was old) and create it again */
	call	open_create
	testq	%rax, %rax
	jz	8f
	movq	%rax, %rcx
	call	*24(%rax)                          /* Delete */
	xorl	%eax, %eax
	call	open_create
	testq	%rax, %rax
	jz	8f
	movq	%rax, %rsi
	movq	%r15, 48(%rsp)
	movq	%rsi, %rcx
	leaq	48(%rsp), %rdx
	movq	%r14, %r8
	call	*40(%rsi)                          /* Write */
	movq	%rax, %rbx
	movq	%rsi, %rcx
	call	*80(%rsi)                          /* Flush */
	movq	%rsi, %rcx
	call	*16(%rsi)                          /* Close */
	xorl	%eax, %eax
	testq	%rbx, %rbx
	sete	%al
	jmp	9f
8:	xorl	%eax, %eax
9:	IESI

	.globl	"Uefi.List"
"Uefi.List":                                 /* (name, where, max) -> bytes: the entries of a folder, one after another (EFI_FILE_INFO; its first 4 bytes = the step to the next); -1 */
	INTRA
	movl	%r8d, %r12d                        /* buffer */
	movl	%r9d, %r13d
	xorl	%r14d, %r14d                       /* used */
	call	open_file
	movl	$-1, %ebx
	testq	%rax, %rax
	jz	9f
	movq	%rax, %rsi
1:	movl	%r13d, %eax
	subl	%r14d, %eax
	cmpl	$1024, %eax
	jl	2f
	movq	%rax, 48(%rsp)
	movq	%rsi, %rcx
	leaq	48(%rsp), %rdx
	leaq	(%r12,%r14), %r8
	call	*32(%rsi)                          /* Read: one entry */
	testq	%rax, %rax
	jnz	2f
	movl	48(%rsp), %eax
	testl	%eax, %eax
	jz	2f
	addl	$7, %eax
	andl	$-8, %eax
	movl	%eax, (%r12,%r14)
	addl	%eax, %r14d
	jmp	1b
2:	movq	%rsi, %rcx
	call	*16(%rsi)                          /* Close */
	movl	%r14d, %ebx
9:	movl	%ebx, %eax
	IESI

	.globl	"Uefi.Delete"
"Uefi.Delete":                               /* (name) -> BOOLEAN; a file or an empty folder */
	INTRA
	call	name16
	movq	root(%rip), %rcx
	movq	$0, 48(%rsp)
	leaq	48(%rsp), %rdx
	leaq	name_u(%rip), %r8
	movl	$3, %r9d                           /* read + write */
	movq	$0, 32(%rsp)
	call	*8(%rcx)                           /* Open */
	testq	%rax, %rax
	movl	$0, %eax
	jnz	9f
	movq	48(%rsp), %rcx
	call	*24(%rcx)                          /* Delete (closes it too) */
	testq	%rax, %rax
	sete	%al
	movzbl	%al, %eax
9:	IESI

	.globl	"Uefi.Room"
"Uefi.Room":                                 /* -> free MB on the current volume; -1 = read only or unknown */
	INTRA
	movq	root(%rip), %rcx
	leaq	guid_fsi(%rip), %rdx
	movq	$1024, 48(%rsp)
	leaq	48(%rsp), %r8
	leaq	path_buf(%rip), %r9
	call	*64(%rcx)                          /* GetInfo(EFI_FILE_SYSTEM_INFO) */
	testq	%rax, %rax
	movl	$-1, %eax
	jnz	9f
	leaq	path_buf(%rip), %rdx
	cmpb	$0, 8(%rdx)
	jne	9f
	movq	24(%rdx), %rax
	shrq	$20, %rax
9:	IESI

	.globl	"Uefi.Sector"
"Uefi.Sector":                               /* (where) -> the first sector of the volume at where; 0 = a fixed disk, 1 = removable, -1 = cannot */
	INTRA
	movl	%ecx, %r12d
	movq	dev(%rip), %rcx
	leaq	guid_bio(%rip), %rdx
	leaq	48(%rsp), %r8
	movq	bs(%rip), %rax
	call	*152(%rax)                         /* HandleProtocol(BlockIo) */
	movl	$-1, %ebx
	testq	%rax, %rax
	jnz	9f
	movq	48(%rsp), %rcx
	movq	8(%rcx), %rdi                      /* Media */
	cmpl	$512, 12(%rdi)
	jne	9f
	movl	(%rdi), %edx                       /* MediaId */
	xorl	%r8d, %r8d
	movl	$512, %r9d
	movq	%r12, 32(%rsp)
	call	*24(%rcx)                          /* ReadBlocks */
	testq	%rax, %rax
	jnz	9f
	movzbl	4(%rdi), %ebx                      /* RemovableMedia */
9:	movl	%ebx, %eax
	IESI

	.globl	"Uefi.Reset"
"Uefi.Reset":                                /* starts the laptop again (cold) */
	INTRA
	xorl	%ecx, %ecx
	xorl	%edx, %edx
	xorl	%r8d, %r8d
	xorl	%r9d, %r9d
	movq	systab(%rip), %rax
	movq	88(%rax), %rax
	call	*104(%rax)                         /* ResetSystem */
	IESI

	.globl	"Uefi.Free"
"Uefi.Free":                                 /* (addr, n): gives back n pages */
	INTRA
	movl	%ecx, %ecx
	movl	%edx, %edx
	movq	bs(%rip), %rax
	call	*48(%rax)
	IESI

open_create:                          /* name_u, eax = attributes -> rax = file or 0 */
	pushq	%rbx
	subq	$48, %rsp
	movq	%rax, 32(%rsp)
	movq	root(%rip), %rcx
	xorl	%eax, %eax
	testq	%rcx, %rcx
	jz	9f
	movq	$0, 40(%rsp)
	leaq	40(%rsp), %rdx
	leaq	name_u(%rip), %r8
	movabsq	$0x8000000000000003, %r9           /* create + read + write */
	call	*8(%rcx)
	testq	%rax, %rax
	movl	$0, %eax
	jnz	9f
	movq	40(%rsp), %rax
9:	addq	$48, %rsp
	popq	%rbx
	ret

/* ---------- whole disks (Gate 1i: Toor7 alone on the disk) ---------- */
	.globl	"Uefi.Disks"
"Uefi.Disks":                                /* () -> how many disks (not partitions) the firmware sees, at most 8 */
	INTRA
	movl	$0, ndisk(%rip)
	movq	$0, 48(%rsp)
	movq	$0, 56(%rsp)
	movl	$2, %ecx                           /* ByProtocol */
	leaq	guid_bio(%rip), %rdx
	xorl	%r8d, %r8d
	leaq	48(%rsp), %r9
	leaq	56(%rsp), %rax
	movq	%rax, 32(%rsp)
	movq	bs(%rip), %rax
	call	*312(%rax)                         /* LocateHandleBuffer */
	testq	%rax, %rax
	jnz	9f
	movq	48(%rsp), %rsi
	movq	56(%rsp), %rdi
	xorl	%ebx, %ebx
1:	cmpq	%rsi, %rbx
	jae	3f
	movq	(%rdi,%rbx,8), %r12
	incq	%rbx
	movq	%r12, %rcx
	leaq	guid_bio(%rip), %rdx
	leaq	64(%rsp), %r8
	movq	bs(%rip), %rax
	call	*152(%rax)                         /* HandleProtocol(BlockIo) */
	testq	%rax, %rax
	jnz	1b
	movq	64(%rsp), %rcx
	movq	8(%rcx), %rdx                      /* Media */
	cmpb	$0, 5(%rdx)                        /* MediaPresent */
	je	1b
	cmpb	$0, 6(%rdx)                        /* LogicalPartition */
	jne	1b
	movl	ndisk(%rip), %eax
	cmpl	$8, %eax
	jae	3f
	leaq	disk_h(%rip), %rdx
	movq	%r12, (%rdx,%rax,8)
	leaq	disk_b(%rip), %rdx
	movq	%rcx, (%rdx,%rax,8)
	incl	ndisk(%rip)
	jmp	1b
3:	movq	%rdi, %rcx
	movq	bs(%rip), %rax
	call	*72(%rax)                          /* FreePool */
9:	movl	ndisk(%rip), %eax
	IESI

path_of:                                     /* rcx = handle -> rax = its device path or 0, edx = its length without the end */
	pushq	%rbx
	subq	$48, %rsp
	leaq	guid_dp(%rip), %rdx
	leaq	40(%rsp), %r8
	movq	bs(%rip), %rax
	call	*152(%rax)                         /* HandleProtocol(DevicePath) */
	xorl	%edx, %edx
	testq	%rax, %rax
	movl	$0, %eax
	jnz	9f
	movq	40(%rsp), %rax
1:	cmpb	$0x7f, (%rax,%rdx)
	je	9f
	movzwl	2(%rax,%rdx), %ecx
	cmpl	$4, %ecx
	jb	9f
	addl	%ecx, %edx
	cmpl	$2000, %edx
	jb	1b
9:	addq	$48, %rsp
	popq	%rbx
	ret

	.globl	"Uefi.DiskInfo"
"Uefi.DiskInfo":                             /* (i, VAR low, high, block, flags, bus): how many sectors (64 bits), bytes in one, 1 removable + 2 read only; the kind of its line: 0 ?, 1 USB, 2 SATA, 3 NVMe, 4 a card */
	INTRA
	movq	%rdx, %r12
	movq	%r8, %r13
	movq	%r9, %r14
	movl	%ecx, %ebx
	leaq	disk_b(%rip), %rax
	movq	(%rax,%rbx,8), %rax
	movq	8(%rax), %rdi
	movq	24(%rdi), %rax                     /* LastBlock */
	incq	%rax
	movl	%eax, (%r12)
	shrq	$32, %rax
	movl	%eax, (%r13)
	movl	12(%rdi), %eax
	movl	%eax, (%r14)
	movzbl	4(%rdi), %eax
	movzbl	7(%rdi), %ecx
	leal	(%rax,%rcx,2), %eax
	movq	48(%rbp), %rdx
	movl	%eax, (%rdx)
	leaq	disk_h(%rip), %rax
	movq	(%rax,%rbx,8), %rcx
	call	path_of
	xorl	%ebx, %ebx
	testq	%rax, %rax
	jz	9f
	movq	%rax, %rsi
	leaq	(%rax,%rdx), %rdi
1:	cmpq	%rdi, %rsi
	jae	9f
	cmpb	$3, (%rsi)                         /* messaging */
	jne	4f
	movzbl	1(%rsi), %eax
	movl	$1, %ecx
	cmpl	$5, %eax                           /* USB, USB class, USB WWID */
	je	3f
	cmpl	$15, %eax
	je	3f
	cmpl	$16, %eax
	je	3f
	movl	$2, %ecx
	cmpl	$18, %eax                          /* SATA, ATAPI */
	je	3f
	cmpl	$1, %eax
	je	3f
	movl	$3, %ecx
	cmpl	$23, %eax                          /* NVMe */
	je	3f
	movl	$4, %ecx
	cmpl	$26, %eax                          /* SD, eMMC */
	je	3f
	cmpl	$29, %eax
	jne	4f
3:	cmpl	$1, %ebx                           /* once USB, always USB */
	je	4f
	movl	%ecx, %ebx
4:	movzwl	2(%rsi), %eax
	addq	%rax, %rsi
	jmp	1b
9:	movq	56(%rbp), %rdx
	movl	%ebx, (%rdx)
	IESI

	.globl	"Uefi.DiskName"
"Uefi.DiskName":                             /* (i, VAR s) -> BOOLEAN: the name the disk gives itself (ATA IDENTIFY), 40 letters */
	INTRA
	movq	%rdx, %r12
	movl	%ecx, %ebx
	leaq	disk_h(%rip), %rax
	movq	(%rax,%rbx,8), %rcx
	leaq	guid_din(%rip), %rdx
	leaq	48(%rsp), %r8
	movq	bs(%rip), %rax
	call	*152(%rax)                         /* HandleProtocol(DiskInfo) */
	testq	%rax, %rax
	jnz	8f
	movq	48(%rsp), %rcx
	leaq	path_buf(%rip), %rdx
	movl	$512, 56(%rsp)
	leaq	56(%rsp), %r8
	call	*24(%rcx)                          /* Identify */
	testq	%rax, %rax
	jnz	8f
	leaq	path_buf+54(%rip), %rsi
	xorl	%ecx, %ecx
1:	movzwl	(%rsi,%rcx), %eax                  /* the letters of a word come swapped */
	xchgb	%al, %ah
	movw	%ax, (%r12,%rcx)
	addl	$2, %ecx
	cmpl	$40, %ecx
	jb	1b
	movb	$0, 40(%r12)
	movl	$1, %eax
	jmp	9f
8:	movb	$0, (%r12)
	xorl	%eax, %eax
9:	IESI

	.globl	"Uefi.DiskOf"
"Uefi.DiskOf":                               /* (v) -> the disk that volume v is on (v < 0: the Gate's own), -1 = not known */
	INTRA
	movq	dev0(%rip), %rax
	testl	%ecx, %ecx
	js	1f
	movl	$-1, %ebx
	cmpl	nvol(%rip), %ecx
	jae	9f
	movq	vol_list(%rip), %rax
	movq	(%rax,%rcx,8), %rax
1:	movl	$-1, %ebx
	movq	%rax, %rcx
	call	path_of
	testq	%rax, %rax
	jz	9f
	movq	%rax, %r12
	movl	%edx, %r13d
	xorl	%r14d, %r14d
2:	cmpl	ndisk(%rip), %r14d
	jae	9f
	leaq	disk_h(%rip), %rax
	movq	(%rax,%r14,8), %rcx
	call	path_of
	testq	%rax, %rax
	jz	4f
	cmpl	%r13d, %edx
	ja	4f
	testl	%edx, %edx
	jz	4f
	movq	%rax, %rsi
	movq	%r12, %rdi
	movl	%edx, %ecx
	repe cmpsb
	jne	4f
	movl	%r14d, %ebx
	jmp	9f
4:	incl	%r14d
	jmp	2b
9:	movl	%ebx, %eax
	IESI

	.globl	"Uefi.Sectors"
"Uefi.Sectors":                              /* (writing, i, low, high, n, where) -> BOOLEAN: n sectors of 512 of disk i, from sector high * 2^32 + low */
	INTRA
	movl	%ecx, %r12d
	movl	%r8d, %r13d
	movl	%r9d, %eax
	shlq	$32, %rax
	orq	%rax, %r13
	movl	%edx, %edx
	leaq	disk_b(%rip), %rax
	movq	(%rax,%rdx,8), %rcx
	movq	8(%rcx), %rdi
	movl	(%rdi), %edx                       /* MediaId */
	movq	%r13, %r8
	movl	48(%rbp), %r9d
	shlq	$9, %r9
	movl	56(%rbp), %eax
	movq	%rax, 32(%rsp)
	testb	$1, %r12b
	jnz	1f
	call	*24(%rcx)                          /* ReadBlocks */
	jmp	2f
1:	call	*32(%rcx)                          /* WriteBlocks */
2:	testq	%rax, %rax
	sete	%al
	movzbl	%al, %eax
	IESI

	.globl	"Uefi.Flush"
"Uefi.Flush":                                /* (i) -> BOOLEAN: what the disk still holds in its memory is written */
	INTRA
	movl	%ecx, %ecx
	leaq	disk_b(%rip), %rax
	movq	(%rax,%rcx,8), %rcx
	call	*40(%rcx)
	testq	%rax, %rax
	sete	%al
	movzbl	%al, %eax
	IESI

	.globl	"Uefi.Drop"
"Uefi.Drop":                                 /* (i) -> BOOLEAN: the firmware forgets the partitions and the file systems of disk i */
	INTRA
	movl	%ecx, %ecx
	leaq	disk_h(%rip), %rax
	movq	(%rax,%rcx,8), %rcx
	xorl	%edx, %edx
	xorl	%r8d, %r8d
	movq	bs(%rip), %rax
	call	*272(%rax)                         /* DisconnectController */
	testq	%rax, %rax
	sete	%al
	movzbl	%al, %eax
	IESI

	.globl	"Uefi.Join"
"Uefi.Join":                                 /* (i): and looks for them again */
	INTRA
	movl	%ecx, %ecx
	leaq	disk_h(%rip), %rax
	movq	(%rax,%rcx,8), %rcx
	xorl	%edx, %edx
	xorl	%r8d, %r8d
	movl	$1, %r9d
	movq	bs(%rip), %rax
	call	*264(%rax)                         /* ConnectController */
	IESI

	.globl	"Uefi.Crc"
"Uefi.Crc":                                  /* (where, n) -> CRC-32 */
	INTRA
	movl	%ecx, %ecx
	movl	%edx, %edx
	leaq	48(%rsp), %r8
	movl	$0, 48(%rsp)
	movq	bs(%rip), %rax
	call	*344(%rax)                         /* CalculateCrc32 */
	movl	48(%rsp), %eax
	IESI

	.globl	"Uefi.Tsc"
"Uefi.Tsc":
	rdtsc
	ret

/* a file piece by piece, for the large ones; slot 0 or 1 */
	.globl	"Uefi.Begin"
"Uefi.Begin":                                /* (slot, writing, name) -> BOOLEAN: a file that is there */
	INTRA
	movl	%ecx, %r12d
	movl	%edx, %r13d
	movq	%r8, %rcx
	movl	%r9d, %edx
	call	name16
	movq	root(%rip), %rcx
	movq	$0, 48(%rsp)
	leaq	48(%rsp), %rdx
	leaq	name_u(%rip), %r8
	movl	$1, %r9d
	testb	$1, %r13b
	jz	1f
	movl	$3, %r9d                           /* read + write */
1:	movq	$0, 32(%rsp)
	call	*8(%rcx)                           /* Open */
	testq	%rax, %rax
	movl	$0, %eax
	jnz	9f
	movq	48(%rsp), %rdx
	leaq	slots(%rip), %rcx
	movq	%rdx, (%rcx,%r12,8)
	movl	$1, %eax
9:	IESI

	.globl	"Uefi.Piece"
"Uefi.Piece":                                /* (slot, writing, where, n) -> how many bytes, -1 = it did not go */
	INTRA
	movl	%ecx, %ecx
	leaq	slots(%rip), %rax
	movq	(%rax,%rcx,8), %rcx
	movl	%r9d, %r9d
	movq	%r9, 48(%rsp)
	movl	%edx, %eax
	leaq	48(%rsp), %rdx
	movl	%r8d, %r8d
	testb	$1, %al
	jnz	1f
	call	*32(%rcx)                          /* Read */
	jmp	2f
1:	call	*40(%rcx)                          /* Write */
2:	testq	%rax, %rax
	movl	$-1, %eax
	jnz	9f
	movl	48(%rsp), %eax
9:	IESI

	.globl	"Uefi.End"
"Uefi.End":                                  /* (slot) */
	INTRA
	movl	%ecx, %ecx
	leaq	slots(%rip), %rax
	movq	(%rax,%rcx,8), %rsi
	movq	%rsi, %rcx
	call	*80(%rsi)                          /* Flush */
	movq	%rsi, %rcx
	call	*16(%rsi)                          /* Close */
	IESI

	.globl	"Uefi.Time"
"Uefi.Time":                                 /* (VAR year, month, day, hour, minute) -> BOOLEAN: the clock of the board */
	INTRA
	movq	%rcx, %r12
	movq	%rdx, %r13
	movq	%r8, %r14
	movq	%r9, %r15
	leaq	48(%rsp), %rcx
	xorl	%edx, %edx
	movq	systab(%rip), %rax
	movq	88(%rax), %rax
	call	*24(%rax)                          /* GetTime */
	testq	%rax, %rax
	sete	%al
	movzbl	%al, %eax
	movzwl	48(%rsp), %ecx
	movl	%ecx, (%r12)
	movzbl	50(%rsp), %ecx
	movl	%ecx, (%r13)
	movzbl	51(%rsp), %ecx
	movl	%ecx, (%r14)
	movzbl	52(%rsp), %ecx
	movl	%ecx, (%r15)
	movzbl	53(%rsp), %ecx
	movq	48(%rbp), %rdx
	movl	%ecx, (%rdx)
	IESI

	.globl	"Uefi.Acpi"
"Uefi.Acpi":                                 /* (VAR low, high): where the tables of the board begin (RSDP), for the kernel: with them it can switch the laptop off */
	movl	$0, (%rcx)
	movl	$0, (%rdx)
	movq	systab(%rip), %rax
	movq	104(%rax), %r8                     /* how many tables */
	movq	112(%rax), %r9
1:	testq	%r8, %r8
	jz	9f
	movq	(%r9), %r10
	movq	8(%r9), %r11
	cmpq	guid_ac2(%rip), %r10
	jne	2f
	cmpq	guid_ac2+8(%rip), %r11
	jne	2f
	movq	16(%r9), %rax                      /* ACPI 2: this one */
	movl	%eax, (%rcx)
	shrq	$32, %rax
	movl	%eax, (%rdx)
	ret
2:	cmpq	guid_ac1(%rip), %r10
	jne	3f
	cmpq	guid_ac1+8(%rip), %r11
	jne	3f
	movq	16(%r9), %rax                      /* ACPI 1: if there is no better */
	movl	%eax, (%rcx)
	shrq	$32, %rax
	movl	%eax, (%rdx)
3:	addq	$24, %r9
	decq	%r8
	jmp	1b
9:	ret

	.globl	"Uefi.Off"
"Uefi.Off":                                  /* the laptop is switched off */
	INTRA
	movl	$2, %ecx                           /* EfiResetShutdown */
	xorl	%edx, %edx
	xorl	%r8d, %r8d
	xorl	%r9d, %r9d
	movq	systab(%rip), %rax
	movq	88(%rax), %rax
	call	*104(%rax)                         /* ResetSystem */
	IESI

/* ---------- firmware variables (the boot list) ---------- */
	.globl	"Uefi.GetVar"
"Uefi.GetVar":                          /* (name, where, max) -> bytes or -1 */
	INTRA
	movl	%r8d, %r12d
	movl	%r9d, %eax
	movq	%rax, 48(%rsp)
	call	name16
	leaq	name_u(%rip), %rcx
	leaq	guid_gv(%rip), %rdx
	leaq	56(%rsp), %r8                      /* attributes */
	leaq	48(%rsp), %r9
	movq	%r12, 32(%rsp)
	movq	systab(%rip), %rax
	movq	88(%rax), %rax
	call	*72(%rax)                          /* GetVariable */
	testq	%rax, %rax
	movl	$-1, %eax
	jnz	9f
	movl	48(%rsp), %eax
9:	IESI

	.globl	"Uefi.SetVar"
"Uefi.SetVar":                            /* (name, where, n) -> BOOLEAN; n = 0 deletes the variable */
	INTRA
	movl	%r8d, %r12d
	movl	%r9d, %r13d
	call	name16
	leaq	name_u(%rip), %rcx
	leaq	guid_gv(%rip), %rdx
	movl	$7, %r8d                           /* NV + BS + RT */
	movq	%r13, %r9
	movq	%r12, 32(%rsp)
	movq	systab(%rip), %rax
	movq	88(%rax), %rax
	call	*88(%rax)                          /* SetVariable */
	testq	%rax, %rax
	sete	%al
	movzbl	%al, %eax
	IESI

/* ---------- leaving: exit UEFI and jump into the kernel (32-bit, like Limine/multiboot) ---------- */
	.globl	"Uefi.CopyLater"
"Uefi.CopyLater":                          /* (src, dst, n): the trampoline copies the kernel after ExitBootServices */
	movl	%ecx, cp_src(%rip)
	movl	%edx, cp_dst(%rip)
	movl	%r8d, cp_len(%rip)
	ret

	.globl	"Uefi.Leave"
"Uefi.Leave":                              /* (entry, handover, bss, end) - does not return */
	INTRA
	movl	%ecx, %r12d
	movl	%edx, %r13d
	movl	%r8d, %r14d
	movl	%r9d, %r15d
	/* the trampoline page, below 1 MB (else below 4 GB) */
	movl	$1, %ecx
	movl	$1, %edx                           /* EfiLoaderCode */
	movl	$0xfffff, %r8d
	call	"Uefi.Pages"
	testl	%eax, %eax
	jnz	1f
	movl	$1, %ecx
	movl	$1, %edx
	movl	$-1, %r8d
	call	"Uefi.Pages"
	testl	%eax, %eax
	jz	9f
1:	movl	%eax, %ebx                         /* trampoline */
	/* GDT: 0, code 64 (08), code 32 (10), data 32 (18) */
	movq	$0, (%rbx)
	movabsq	$0x00af9a000000ffff, %rax
	movq	%rax, 8(%rbx)
	movabsq	$0x00cf9a000000ffff, %rax
	movq	%rax, 16(%rbx)
	movabsq	$0x00cf92000000ffff, %rax
	movq	%rax, 24(%rbx)
	movw	$31, 32(%rbx)
	movq	%rbx, 34(%rbx)
	/* what the trampoline needs, in its page: 64 entry, 68 handover, 72 src, 76 dst, 80 len, 84 bss start, 88 bss length */
	movl	%r12d, 64(%rbx)
	movl	%r13d, 68(%rbx)
	movl	cp_src(%rip), %eax
	movl	%eax, 72(%rbx)
	movl	cp_dst(%rip), %eax
	movl	%eax, 76(%rbx)
	movl	cp_len(%rip), %eax
	movl	%eax, 80(%rbx)
	movl	%r14d, 84(%rbx)
	movl	%r15d, %eax
	subl	%r14d, %eax
	jae	5f
	xorl	%eax, %eax
5:	movl	%eax, 88(%rbx)
	leaq	tr32(%rip), %rsi
	leaq	128(%rbx), %rdi
	movl	$tr32_end - tr32, %ecx
	rep movsb
	/* final map + ExitBootServices (twice, if the map changed in between) */
	movl	$2, %esi
2:	movq	$map_size, 48(%rsp)
	leaq	48(%rsp), %rcx
	leaq	mem_map(%rip), %rdx
	leaq	56(%rsp), %r8
	leaq	64(%rsp), %r9
	leaq	72(%rsp), %rax
	movq	%rax, 32(%rsp)
	movq	bs(%rip), %rax
	call	*56(%rax)
	movq	image(%rip), %rcx
	movq	56(%rsp), %rdx
	movq	bs(%rip), %rax
	call	*232(%rax)                         /* ExitBootServices */
	testq	%rax, %rax
	jz	3f
	decl	%esi
	jnz	2b
	jmp	9f
3:	cli
	movq	%cr4, %rax
	andq	$~0x20000, %rax                    /* no PCIDE (otherwise paging cannot be turned off) */
	movq	%rax, %cr4
	lgdt	32(%rbx)
	movl	%ebx, %edi                         /* the trampoline page: all it needs is there */
	leaq	128(%rbx), %rax
	pushq	$0x10
	pushq	%rax
	lretq                                      /* -> tr32, 32-bit code (compatibility mode) */
9:	IESI

	.code32
tr32:                                      /* copied into the trampoline page; no absolute addresses */
	movl	$0x18, %eax
	movl	%eax, %ds
	movl	%eax, %es
	movl	%eax, %ss
	movl	%eax, %fs
	movl	%eax, %gs
	movl	%cr0, %eax
	andl	$0x7fffffff, %eax                 /* paging off: leave long mode */
	movl	%eax, %cr0
	movl	$0xc0000080, %ecx
	rdmsr
	andl	$0xfffffeff, %eax                 /* EFER.LME = 0 */
	wrmsr
	xorl	%eax, %eax                         /* clean CR4, as with multiboot (the kernel sets what it needs) */
	movl	%eax, %cr4
	cld
	movl	%edi, %edx                         /* edx = the trampoline page */
	movl	72(%edx), %esi
	movl	76(%edx), %edi
	movl	80(%edx), %ecx
	rep movsb                                  /* the kernel, now that the firmware is gone (if it was not copied before) */
	movl	84(%edx), %edi
	movl	88(%edx), %ecx
	xorl	%eax, %eax
	rep stosb                                  /* clear the kernel bss */
	movl	68(%edx), %ebx                     /* EBX = the handover */
	movl	64(%edx), %ebp
	movl	$0x50373750, %eax                  /* EAX = "P77P": we came through the Gate */
	jmp	*%ebp
tr32_end:
	.code64

/* ---------- what the code generated from Oberon needs ---------- */
	.globl	puts, fflush, memcpy, memset, __chkstk
puts:	ret
fflush:	xorl	%eax, %eax
	ret
__chkstk:
	ret
memcpy:                                    /* (rcx, rdx, r8) */
	pushq	%rdi
	pushq	%rsi
	movq	%rcx, %rax
	movq	%rcx, %rdi
	movq	%rdx, %rsi
	movq	%r8, %rcx
	rep movsb
	popq	%rsi
	popq	%rdi
	ret
memset:
	pushq	%rdi
	movq	%rcx, %r9
	movq	%rcx, %rdi
	movl	%edx, %eax
	movq	%r8, %rcx
	rep stosb
	movq	%r9, %rax
	popq	%rdi
	ret

	.data
	.p2align 3
cp_src:	.long 0
cp_dst:	.long 0
cp_len:	.long 0
	.long 0
guid_li:  .long 0x5b1b31a1
	.short 0x9562, 0x11d2
	.byte 0x8e, 0x3f, 0x00, 0xa0, 0xc9, 0x69, 0x72, 0x3b
guid_sfs: .long 0x964e5b22
	.short 0x6459, 0x11d2
	.byte 0x8e, 0x39, 0x00, 0xa0, 0xc9, 0x69, 0x72, 0x3b
guid_gop: .long 0x9042a9de
	.short 0x23dc, 0x4a38
	.byte 0x96, 0xfb, 0x7a, 0xde, 0xd0, 0x80, 0x51, 0x6a
guid_ser: .long 0xbb25cf6f
	.short	0xf1d4, 0x11d2
	.byte	0x9a, 0x0c, 0x00, 0x90, 0x27, 0x3f, 0xc1, 0xfd
guid_eda: .long 0xbd8c1056                 /* EDID active, then EDID discovered */
	.short	0x9f36, 0x44ec
	.byte	0x92, 0xa8, 0xa6, 0x33, 0x7f, 0x81, 0x79, 0x86
	.long	0x1c0c34f6
	.short	0xd380, 0x41fa
	.byte	0xa0, 0x49, 0x8a, 0xd0, 0x6c, 0x1a, 0x66, 0xaa
guid_gv:  .long 0x8be4df61
	.short 0x93ca, 0x11d2
	.byte 0xaa, 0x0d, 0x00, 0xe0, 0x98, 0x03, 0x2b, 0x8c
guid_fsi: .long 0x09576e93
	.short 0x6d3f, 0x11d2
	.byte 0x8e, 0x39, 0x00, 0xa0, 0xc9, 0x69, 0x72, 0x3b
guid_bio: .long 0x964e5b21
	.short 0x6459, 0x11d2
	.byte 0x8e, 0x39, 0x00, 0xa0, 0xc9, 0x69, 0x72, 0x3b
guid_din: .long 0xd432a67f
	.short 0x14dc, 0x484b
	.byte 0xb3, 0xbb, 0x3f, 0x02, 0x91, 0x84, 0x93, 0x27
guid_ac1: .long 0xeb9d2d30
	.short 0x2d88, 0x11d3
	.byte 0x9a, 0x16, 0x00, 0x90, 0x27, 0x3f, 0xc1, 0x4d
guid_ac2: .long 0x8868e871
	.short 0xe4f1, 0x11d3
	.byte 0xbc, 0x22, 0x00, 0x80, 0xc7, 0x3c, 0x88, 0x81
guid_dp:  .long 0x09576e91
	.short 0x6d3f, 0x11d2
	.byte 0x8e, 0x39, 0x00, 0xa0, 0xc9, 0x69, 0x72, 0x3b

	.bss
	.p2align 3
image:  .skip 8
systab:   .skip 8
bs:       .skip 8
conout:   .skip 8
conin:    .skip 8
li:       .skip 8
dev:     .skip 8
root: .skip 8
dev0:    .skip 8
root0: .skip 8
nvol:   .skip 8
vol_list: .skip 8
disk_h:   .skip 64
disk_b:   .skip 64
slots:    .skip 16
ndisk:    .skip 8
name_u:   .skip 512
path_buf:     .skip 1024
	.set map_size, 65536
mem_map:    .skip map_size

	.data
	.align	8
gop_p:	.quad	0
ser_p:	.quad	0                                  /* 1 = none */
	.globl	_fltused
_fltused: .long	0                                  /* clang asks for it when a module has REAL */
	.text
	.globl	floor
floor:                                     /* xmm0 -> xmm0, for what fits in 64 bits (FLOOR of Oberon) */
	cvttsd2si	%xmm0, %rax
	cvtsi2sd	%rax, %xmm1
	ucomisd	%xmm0, %xmm1
	jbe	1f
	decq	%rax
	cvtsi2sd	%rax, %xmm1
1:	movapd	%xmm1, %xmm0
	ret
