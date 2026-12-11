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

