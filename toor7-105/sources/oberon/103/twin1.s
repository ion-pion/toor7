/* twin1.s - the second processor (26.12.2026, Toor7-103): what cannot be written in Oberon. The rest is in Twin1.Mod.
   Toor7 itself stays on the first processor; the second one sleeps (hlt) until a program of ring 3 gives it a piece of work: a procedure of that program,
   with a stack of its own, in the memory space of the program. It takes no interrupts of the boards (the PIC speaks only to the first processor), runs no code
   of the kernel besides these lines, and any system call it makes means "I am done". A fault there stops only that piece of work.
   How it wakes up: INIT and SIPI through the local APIC, as in the manuals of Intel and AMD: it begins in real mode, in a page below 1 MB. That page is
   borrowed: what was in it is put back after a moment.
   Pion & Claude, 26.12.2026 */
	.set	TW_PAGE, 0x8000                    /* the borrowed page, or the other one */
	.set	TW_PAGE2, 0x20000
	.set	TW_VEC, 0xF1                       /* the interrupt that wakes it, or takes it away from its work */
	.data
	.balign	16
	.globl	tw_state
tw_state:	.long	0                              /* 0 nobody called it yet, 1 there is none (or it does not answer), 2 it rests, 3 it works, 4 it rests: its work ended with a fault */
tw_job:	.long	0
tw_stop:	.long	0
tw_task:	.long	-1
tw_vec:	.long	0
tw_err:	.long	0
tw_id:	.long	0
tw_x2:	.long	0                                  /* 1: the APIC speaks through MSRs */
tw_rip:	.quad	0                                  /* of the fault */
tw_cr2:	.quad	0
tw_apic:	.quad	0
tw_jcr3:	.quad	0                              /* the work: the space, where it begins, its stack */
tw_jrip:	.quad	0
tw_jrsp:	.quad	0
tw_cr0:	.long	0, 0                               /* as on the first processor */
tw_cr4:	.long	0, 0
tw_cr3:	.long	0, 0
tw_efer:	.long	0
tw_pat:	.long	0, 0
tw_gp64:	.word	71                                 /* the GDT, with our TSS at 0x38 */
	.quad	gdt
tw_idt:	.word	0
	.quad	0
	.bss
	.balign	16
tw_tss:	.skip	112
tw_save:	.skip	512                                /* what was in the borrowed page */
	.balign	16
	.skip	8192
tw_top2:
	.skip	16384
tw_top:

	.section .rodata
	.balign	16
	.code16
tw_16:                                     /* the first steps of the second processor, copied into the page */
	cli
	cld
	movw	%cs, %ax
	movw	%ax, %ds
	lgdtl	(tw_16g - tw_16)
	movl	%cr0, %eax
	andl	$0x9FFFFFFF, %eax                  /* the caches on */
	orl	$1, %eax
	movl	%eax, %cr0
	.byte	0x66, 0xEA                         /* ljmpl $8, tw_32 */
tw_16j:	.long	0
	.word	8
	.code32
tw_32:	movw	$0x10, %ax
	movw	%ax, %ds
	movw	%ax, %es
	movw	%ax, %ss
	movl	tw_cr4, %eax
	movl	%eax, %cr4
	movl	tw_cr3, %eax
	movl	%eax, %cr3
	movl	$0xC0000080, %ecx
	xorl	%edx, %edx
	movl	tw_efer, %eax
	wrmsr
	movl	tw_cr0, %eax
	movl	%eax, %cr0
	ljmp	$0x18, $tw_64
	.balign	8
tw_gdt:	.quad	0, 0x00CF9A000000FFFF, 0x00CF92000000FFFF, 0x00AF9A000000FFFF
tw_16g:	.word	31
tw_16b:	.long	0
tw_16e:

	.text
	.code64
tw_64:	leaq	tw_top(%rip), %rsp
	lgdt	tw_gp64(%rip)
	lidt	tw_idt(%rip)
	movw	$0x10, %ax
	movw	%ax, %ds
	movw	%ax, %es
	movw	%ax, %ss
	xorl	%eax, %eax
	movw	%ax, %fs
	movw	%ax, %gs
	pushq	$8
	leaq	1f(%rip), %rax
	pushq	%rax
	lretq
1:	movw	$0x38, %ax
	ltr	%ax
	movl	$0x277, %ecx                       /* the memory of the screen means the same on both */
	movl	tw_pat(%rip), %eax
	movl	4+tw_pat(%rip), %edx
	wrmsr
	movl	$0xC0000081, %ecx                  /* the system calls: as sys49_start, but they end here */
	xorl	%eax, %eax
	movl	$0x00130008, %edx
	wrmsr
	movl	$0xC0000082, %ecx
	leaq	tw_done(%rip), %rax
	movq	%rax, %rdx
	shrq	$32, %rdx
	wrmsr
	movl	$0xC0000084, %ecx
	movl	$0x700, %eax
	xorl	%edx, %edx
	wrmsr
	cmpl	$0, tw_x2(%rip)                    /* its APIC: on, everything else shut */
	jne	2f
	movq	tw_apic(%rip), %rax
	movl	$0, 0x80(%rax)
	movl	$0x1FF, 0xF0(%rax)
	jmp	3f
2:	movl	$0x1B, %ecx
	rdmsr
	orl	$0xC00, %eax
	wrmsr
	movl	$0x808, %ecx
	xorl	%eax, %eax
	xorl	%edx, %edx
	wrmsr
	movl	$0x80F, %ecx
	movl	$0x1FF, %eax
	wrmsr
3:	movl	$2, tw_state(%rip)

tw_rest:                                   /* its life: rest, work */
	cli
	leaq	tw_top(%rip), %rsp
	leaq	pml4(%rip), %rax
	movq	%rax, %cr3
1:	cmpl	$1, tw_job(%rip)
	je	2f
	sti                                        /* the interrupt comes only after hlt has begun */
	hlt
	cli
	jmp	1b
2:	movl	$0, tw_job(%rip)
	movl	$3, tw_state(%rip)
	movq	tw_jcr3(%rip), %rax
	movq	%rax, %cr3
	fninit
	pushq	$0x1F80
	ldmxcsr	(%rsp)
	addq	$8, %rsp
	pushq	$0x1B
	pushq	tw_jrsp(%rip)
	pushq	$0x202
	pushq	$0x23
	pushq	tw_jrip(%rip)
	xorl	%eax, %eax
	xorl	%ebx, %ebx
	xorl	%ecx, %ecx
	xorl	%edx, %edx
	xorl	%esi, %esi
	xorl	%edi, %edi
	xorl	%ebp, %ebp
	xorl	%r8d, %r8d
	xorl	%r9d, %r9d
	xorl	%r10d, %r10d
	xorl	%r11d, %r11d
	xorl	%r12d, %r12d
	xorl	%r13d, %r13d
	xorl	%r14d, %r14d
	xorl	%r15d, %r15d
	iretq

tw_done:                                   /* a system call: the work is done (interrupts are off) */
	leaq	tw_top(%rip), %rsp
	movl	$0, tw_stop(%rip)
	movl	$2, tw_state(%rip)
	jmp	tw_rest

tw_ipi:                                    /* the interrupt TW_VEC, on the second processor */
	pushq	%rax
	pushq	%rcx
	pushq	%rdx
	cmpl	$0, tw_x2(%rip)
	jne	1f
	movq	tw_apic(%rip), %rax
	movl	$0, 0xB0(%rax)
	jmp	2f
1:	movl	$0x80B, %ecx
	xorl	%eax, %eax
	xorl	%edx, %edx
	wrmsr
2:	cmpl	$0, tw_stop(%rip)
	je	3f
	testb	$3, 32(%rsp)                       /* cs: is it at work? */
	jnz	tw_done
3:	popq	%rdx
	popq	%rcx
	popq	%rax
	iretq
tw_other:	iretq                                  /* the spurious one */

tw_exc:                                    /* a fault on the second processor, from exc18_comun: the registers at rsp, vec 120, err 128, rip 136, cs 144 */
	movl	120(%rsp), %eax
	movl	%eax, tw_vec(%rip)
	movl	128(%rsp), %eax
	movl	%eax, tw_err(%rip)
	movq	136(%rsp), %rax
	movq	%rax, tw_rip(%rip)
	movq	%cr2, %rax
	movq	%rax, tw_cr2(%rip)
	testb	$3, 144(%rsp)
	jz	1f
	leaq	tw_top(%rip), %rsp
	movl	$4, tw_state(%rip)
	jmp	tw_rest
1:	movl	$1, tw_state(%rip)                 /* in these lines themselves: it goes out, the first processor goes on */
2:	cli
	hlt
	jmp	2b

/* ---------- on the first processor ---------- */
	.globl	"KTwin.init", "KTwin.Me", "KTwin.Wake", "KTwin.Run", "KTwin.State", "KTwin.Task", "KTwin.Drop", "KTwin.Fault"
"KTwin.init":	ret
"KTwin.State":	movl	tw_state(%rip), %eax
	ret
"KTwin.Task":	movl	tw_task(%rip), %eax
	ret
"KTwin.Fault":                         /* (k): 0 the vector, 1 the code, 2 rip and 3 the address, from 512 GB on */
	cmpl	$1, %edi
	jb	1f
	je	2f
	cmpl	$3, %edi
	je	3f
	movl	tw_rip(%rip), %eax
	ret
1:	movl	tw_vec(%rip), %eax
	ret
2:	movl	tw_err(%rip), %eax
	ret
3:	movl	tw_cr2(%rip), %eax
	ret

"KTwin.Me":                            /* the number of this processor (APIC); -1: no APIC */
	movl	$0x1B, %ecx
	rdmsr
	testl	$0x800, %eax
	jz	9f
	movl	$0, tw_x2(%rip)
	testl	$0x400, %eax
	jz	1f
	movl	$1, tw_x2(%rip)
	movl	$0x802, %ecx
	rdmsr
	ret
1:	shlq	$32, %rdx
	orq	%rdx, %rax
	andq	$-4096, %rax
	movabsq	$0xFFFFFFFFFF, %rcx
	andq	%rcx, %rax
	movabsq	$0x1000000000, %rcx                /* 64 GB: what we can see */
	cmpq	%rcx, %rax
	jae	9f
	movq	%rax, tw_apic(%rip)
	movl	0x20(%rax), %eax
	shrl	$24, %eax
	ret
9:	movl	$-1, %eax
	ret

tw_icr:                                    /* eax the command, to processor tw_id */
	cmpl	$0, tw_x2(%rip)
	jne	2f
	movq	tw_apic(%rip), %rcx
	movl	tw_id(%rip), %edx
	shll	$24, %edx
	movl	%edx, 0x310(%rcx)
	movl	%eax, 0x300(%rcx)
	movl	$1000000, %edx
1:	testl	$0x1000, 0x300(%rcx)               /* on its way */
	jz	3f
	pause
	decl	%edx
	jnz	1b
3:	ret
2:	movl	tw_id(%rip), %edx
	movl	$0x830, %ecx
	mfence
	wrmsr
	ret

"KTwin.Wake":                          /* (id): 1 = it is awake and rests */
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	movl	%edi, tw_id(%rip)
	/* what it needs to know */
	movq	%cr0, %rax
	andl	$0x9FFFFFF7, %eax                  /* the caches on, TS off */
	movl	%eax, tw_cr0(%rip)
	movq	%cr4, %rax
	andl	$0xFFFDFFFF, %eax
	movl	%eax, tw_cr4(%rip)
	leaq	pml4(%rip), %rax
	movl	%eax, tw_cr3(%rip)
	movl	$0xC0000080, %ecx
	rdmsr
	andl	$0xFFFFFBFF, %eax
	movl	%eax, tw_efer(%rip)
	movl	$0x277, %ecx
	rdmsr
	movl	%eax, tw_pat(%rip)
	movl	%edx, 4+tw_pat(%rip)
	sidt	tw_idt(%rip)
	/* its TSS, at 0x38 in the GDT */
	leaq	tw_top(%rip), %rax
	movq	%rax, 4+tw_tss(%rip)
	leaq	tw_top2(%rip), %rax
	movq	%rax, 36+tw_tss(%rip)
	movw	$104, 102+tw_tss(%rip)
	leaq	tw_tss(%rip), %rax
	movq	%rax, %rdx
	shlq	$16, %rdx
	movabsq	$0xFFFFFF0000, %rcx
	andq	%rcx, %rdx
	orq	$103, %rdx
	movabsq	$0x890000000000, %rcx
	orq	%rcx, %rdx
	movq	%rax, %rcx
	shrq	$24, %rcx
	andq	$0xFF, %rcx
	shlq	$56, %rcx
	orq	%rcx, %rdx
	movq	%rdx, gdt_tss2(%rip)
	movq	$0, 8+gdt_tss2(%rip)
	/* two interrupts of its own */
	leaq	tw_ipi(%rip), %rax
	movl	$TW_VEC, %edx
	call	tw_gate
	leaq	tw_other(%rip), %rax
	movl	$0xFF, %edx
	call	tw_gate
	/* the page: is it memory? what is in it is kept */
	movl	$TW_PAGE, %ebx
	movl	(%rbx), %eax
	notl	(%rbx)
	notl	%eax
	cmpl	%eax, (%rbx)
	notl	(%rbx)
	je	1f
	movl	$TW_PAGE2, %ebx
1:	movq	%rbx, %rsi
	leaq	tw_save(%rip), %rdi
	movl	$512, %ecx
	rep movsb
	leaq	tw_16(%rip), %rsi
	movq	%rbx, %rdi
	movl	$tw_16e-tw_16, %ecx
	rep movsb
	leal	tw_32-tw_16(%rbx), %eax
	movl	%eax, tw_16j-tw_16(%rbx)
	leal	tw_gdt-tw_16(%rbx), %eax
	movl	%eax, tw_16b-tw_16(%rbx)
	wbinvd
	movl	$0, tw_state(%rip)
	movl	$0xC500, %eax                      /* INIT: on ... */
	call	tw_icr
	movl	$200, %edi
	call	wait43
	movl	$0x8500, %eax                      /* ... and off */
	cmpl	$0, tw_x2(%rip)
	jne	2f
	call	tw_icr
2:	movl	$10000, %edi
	call	wait43
	movl	$2, %r12d
3:	movl	%ebx, %eax                         /* SIPI, twice if it needs it: begin at the page */
	shrl	$12, %eax
	orl	$0x4600, %eax
	call	tw_icr
	movl	$100, %r13d
4:	movl	$200, %edi
	call	wait43
	cmpl	$0, tw_state(%rip)
	jne	5f
	decl	%r13d
	jnz	4b
	decl	%r12d
	jnz	3b
5:	leaq	tw_save(%rip), %rsi                /* the page as it was */
	movq	%rbx, %rdi
	movl	$512, %ecx
	rep movsb
	xorl	%eax, %eax
	cmpl	$2, tw_state(%rip)
	sete	%al
	je	6f
	movl	$1, tw_state(%rip)
6:	popq	%r13
	popq	%r12
	popq	%rbx
	ret

tw_gate:                                   /* the vector edx -> rax */
	leaq	2+tw_idt(%rip), %rcx
	movq	(%rcx), %rcx
	shll	$4, %edx
	addq	%rdx, %rcx
	movw	%ax, (%rcx)
	movw	$8, 2(%rcx)
	movw	$0x8E00, 4(%rcx)
	shrq	$16, %rax
	movw	%ax, 6(%rcx)
	shrq	$16, %rax
	movl	%eax, 8(%rcx)
	movl	$0, 12(%rcx)
	ret

"KTwin.Run":                           /* (task, entry, stack): both in the program, counted from 512 GB. The second processor rests */
	pushq	%rbx
	movl	%esi, %ebx
	movl	%edx, %esi
	movabsq	$BASE, %rax
	addq	%rax, %rbx
	movq	%rbx, tw_jrip(%rip)
	addq	%rax, %rsi
	andq	$-16, %rsi
	subq	$8, %rsi
	movq	%rsi, tw_jrsp(%rip)
	movl	%edi, tw_task(%rip)
	call	s49
	movq	O_CR3(%rax), %rax
	movq	%rax, tw_jcr3(%rip)
	movl	$0, tw_stop(%rip)
	movl	$3, tw_state(%rip)
	mfence
	movl	$1, tw_job(%rip)
	mfence
	movl	$0x4000+TW_VEC, %eax
	call	tw_icr
	popq	%rbx
	ret

"KTwin.Drop":                          /* its work ends now, wherever it is; 1 = it rests */
	pushq	%rbx
	movl	$-1, tw_task(%rip)
	cmpl	$3, tw_state(%rip)
	jne	3f
	movl	$50, %ebx
1:	movl	$1, tw_stop(%rip)
	mfence
	movl	$0x4000+TW_VEC, %eax
	call	tw_icr
	movl	$1000, %edi
	call	wait43
	cmpl	$3, tw_state(%rip)
	jne	2f
	decl	%ebx
	jnz	1b
	movl	$1, tw_state(%rip)                 /* it does not listen any more */
2:	movl	$0, tw_stop(%rip)
3:	xorl	%eax, %eax
	cmpl	$1, tw_state(%rip)
	setne	%al
	popq	%rbx
	ret
