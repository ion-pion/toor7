# gate97.py DIR: the Gate of Toor7-96 (1g) -> 1h: its pages are drawn, gold on violet (Pen1, Kern, Fonts). Made on copies with the new names.
import sys,os,shutil,re
H=os.path.dirname(os.path.abspath(__file__))+'/'; D=sys.argv[1]+'/'
def r(f,a,b,n=1):
    s=open(D+f).read(); assert s.count(a)==n,(f,a,s.count(a)); open(D+f,'w').write(s.replace(a,b))
for x in ('Kern.Mod','Pen1.Mod'): shutil.copy(H+'97/gate/'+x,D)
shutil.copy(H+'../src/Fonts.Mod',D)
if os.path.exists(D+'Empty.Mod'): os.remove(D+'Empty.Mod')
G='Gate1h.Mod'; s=open(D+G).read(); s=re.sub(r'Uefi\.(Char|Color|Clear|Key)\b',r'Pen1.\1',s); open(D+G,'w').write(s)
r(G,'MODULE Gate1g;','MODULE Gate1h;'); r(G,'END Gate1g.','END Gate1h.'); r(G,'IMPORT SYSTEM, Uefi;','IMPORT SYSTEM, Uefi, Pen1;')
r(G,'is kept in SCREEN.TXT, next to limine.conf. *)','''is kept in SCREEN.TXT, next to limine.conf.
     1h (24.12.2026, Toor7-97): the pages are drawn, gold on dark violet, as Byz7 (Pen1), with the letters of the Oberon. *)''')
r(G,'''    Pen1.Clear;
    Pen1.Color(14); S("  Toor7 Gate 1g"); Pen1.Color(7); S("  - Oberon + asm, no Limine");
    IF fromDisk THEN S(", from disk") END; Ln; Ln;
''','''    Pen1.Begin; IF fromDisk THEN Pen1.Head("Toor7", "Gate 1h, from the disk") ELSE Pen1.Head("Toor7", "Gate 1h - Oberon and assembly") END; Ln;
''')
r(G,'IF j = sel THEN Pen1.Color(15); S("  > ") ELSE Pen1.Color(7); S("    ") END;','Pen1.Color(7); S("  "); IF j = sel THEN Pen1.Color(16) END; S("  ");')
r(G,'''      ELSE S("L  Limine (fallback)")
      END;
      Ln''','''      ELSE S("L  Limine (fallback)")
      END;
      IF j = sel THEN Pen1.To(Pen1.Cols() - 2) END; Pen1.Color(7); Ln''')
r(G,'Pen1.Color(7); Ln; S("  Up/Down and Enter, or a digit.");','Ln; Pen1.Color(8); S("    Up/Down and Enter, or a digit.");')
for a in ('R = wake all','M = the screen','D = take Toor7'): r(G,'S("  '+a,'S("    '+a)
r(G,'Ln; Pen1.Color(11); S("  "); S(message); Pen1.Color(7); Ln','Ln; Pen1.Color(11); S("    "); S(message); Ln')
r(G,'IF message[0] # 0X THEN','Pen1.Color(7); IF message[0] # 0X THEN')
s=open(D+G).read(); i=s.index('Pen1.Color(11); S("    "); S(message)'); j=s.index('END Menu;',i); s=s[:j].rstrip()+';\n    Pen1.Color(7); Pen1.Flush\n  '+s[j:]; open(D+G,'w').write(s)
r(G,'''      IF j >= 0 THEN IF mi[j] # Uefi.Mode() THEN IF ~Uefi.SetMode(mi[j]) THEN S("  the firmware refuses this screen mode"); Ln END END END;
''','''      IF j >= 0 THEN IF mi[j] # Uefi.Mode() THEN IF Uefi.SetMode(mi[j]) THEN Pen1.Leave ELSE S("  the firmware refuses this screen mode"); Ln END END END;
''')
r(G,'Pen1.Color(7); S("  press a key"); Ln;','Pen1.Again; Pen1.Color(12); S("  Toor7 did not start"); Pen1.Color(7); S("  press a key"); Ln;') if False else None
r(G,'tb1 := 0; FindModes;','tb1 := 0; FindModes; Pen1.Open;\n  Pen1.Log("Toor7 Gate 1h");   (* these words must stay in the program: by them the phone app Stick 9 knows that the stick starts with the Gate, and which one *)')
for a in ('message := "the stick\'s Gate did not start"','message := "it did not start"','message := "Limine did not start"'): r(G,a,'Pen1.Again; '+a)
s=open(D+G).read().replace('write it again with Stick 8','write it again with Stick 9'); open(D+G,'w').write(s)
U='Uefi.Mod'; r(U,'(uefi6.s)','(uefi7.s)')
r(U,'  PROCEDURE Modes*()','''  PROCEDURE Graphics*(VAR width, height: INTEGER): BOOLEAN; BEGIN RETURN FALSE END Graphics;   (* is there a graphics screen? its size now *)
  PROCEDURE Fill*(x, y, w, h, c: INTEGER); BEGIN END Fill;   (* 0RRGGBBH, on any screen *)
  PROCEDURE Blt*(VAR points: ARRAY OF INTEGER; x, y, w, h: INTEGER); BEGIN END Blt;
  PROCEDURE Serial*(c: INTEGER); BEGIN END Serial;   (* only in a virtual machine *)
  PROCEDURE Modes*()''')
A='uefi7.s'
r(A,'/* uefi6.s - Toor7 Gate 1g (from uefi5.s; new: Modes, Mode, ModeInfo, SetMode, Panel)','/* uefi7.s - Toor7 Gate 1h (from uefi6.s; new: Graphics, Fill, Blt, Serial)')
r(A,'	.globl	"Uefi.Modes"\n','''	.globl	"Uefi.Graphics"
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
''')
s=open(D+A).read(); i=s.index('guid_eda:'); s=s[:i]+'''guid_ser: .long 0xbb25cf6f
	.short	0xf1d4, 0x11d2
	.byte	0x9a, 0x0c, 0x00, 0x90, 0x27, 0x3f, 0xc1, 0xfd
'''+s[i:]
s+='''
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
'''; open(D+A,'w').write(s)
open(D+'bg1h.sh','w').write('''#!/bin/sh
# bg1h.sh: Toor7 Gate 1h -> GATE1h.EFI (OLLX = the native compiler; clang and lld-link only assemble and link). Fonts.Mod is the one of the Oberon.
set -e
O=${OLLX:-../native/OLLX.ELF}
$O Uefi.Mod Kern.Mod Fonts.Mod Pen1.Mod Gate1h.Mod | grep -v '\\.ll$' || true
L=""; for m in Kern Fonts Pen1 Gate1h; do sed -e '/^target /d' $m.ll > k_$m.ll
clang --target=x86_64-unknown-windows -ffreestanding -mno-red-zone -Oz -Wno-override-module -c k_$m.ll -o $m.o; L="$L $m.o"; done
clang --target=x86_64-unknown-windows -c uefi7.s -o gate_asm.o
lld-link /nologo /subsystem:efi_application /entry:efi_main /nodefaultlib /timestamp:0 /out:GATE1h.EFI $L gate_asm.o
ls -l GATE1h.EFI
''')
