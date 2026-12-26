# gate96.py DIR: the Gate of Toor7-95 (1f) -> 1g: it chooses the screen mode. Made on copies with the new names.
import sys
D=sys.argv[1]+'/'
def r(f,a,b,n=1):
    s=open(D+f).read(); assert s.count(a)==n,(f,a,s.count(a)); open(D+f,'w').write(s.replace(a,b))
G='Gate1g.Mod'
r(G,'MODULE Gate1f;','MODULE Gate1g;'); r(G,'END Gate1f.','END Gate1g.')
r(G,'''takes it all out again. *)
''','''takes it all out again.
     1g (24.12.2026, Toor7-96): THE SCREEN. On the laptop Toor7 ran in the mode the firmware had left, 800 x 600 stretched over a panel of
     1366 x 768. Now the Gate asks the screen for its own size (EDID) and sets that mode just before the kernel starts. M in the menu
     chooses another one (fewer points = more frames a second); the choice is kept in SCREEN.TXT, next to limine.conf. *)
''')
r(G,'''    Page = 4096;
''','''    Page = 4096;
    MaxPx = 2304000;      (* 1920 x 1200: the largest picture Pixipogo can hold *)
''')
r(G,'''    inst, tb1, tb2, tb3: INTEGER;     (* our entry''','''    mw, mh, mi: ARRAY 64 OF INTEGER; nm: INTEGER;   (* the screen modes, the smallest first: width, height, number *)
    pick, kept, now: INTEGER;         (* which one was chosen, -1 = automatic; the one in SCREEN.TXT; the one of the firmware *)
    inst, tb1, tb2, tb3: INTEGER;     (* our entry''')
r(G,'''  (* ---------- limine.conf (only''','''  (* ---------- the screen ---------- *)

  PROCEDURE FindModes;
    VAR i, j, k, w, h, f, pw, ph: INTEGER;
  BEGIN
    IF ~Uefi.Panel(pw, ph) THEN pw := 4096; ph := 4096 END;
    nm := 0; pick := -1; kept := -1; now := -1;
    FOR i := 0 TO Uefi.Modes() - 1 DO
      IF Uefi.ModeInfo(i, w, h, f) THEN
        IF (f < 2) & (w >= 640) & (w <= 4096) & (h >= 480) & (h <= 4096) & (nm < LEN(mw)) & ((w <= pw) & (h <= ph) OR (i = Uefi.Mode())) THEN   (* not larger than the panel *)
          IF w * h <= MaxPx THEN
            j := 0; WHILE (j < nm) & ((mw[j] * mh[j] < w * h) OR (mw[j] * mh[j] = w * h) & (mw[j] < w)) DO INC(j) END;
            IF (j = nm) OR (mw[j] # w) OR (mh[j] # h) THEN
              FOR k := nm TO j + 1 BY -1 DO mw[k] := mw[k - 1]; mh[k] := mh[k - 1]; mi[k] := mi[k - 1] END;
              mw[j] := w; mh[j] := h; mi[j] := i; INC(nm)
            ELSIF i = Uefi.Mode() THEN mi[j] := i
            END
          END
        END
      END
    END;
    FOR j := 0 TO nm - 1 DO IF mi[j] = Uefi.Mode() THEN now := j END END
  END FindModes;

  PROCEDURE Best(): INTEGER;   (* the size of the panel; if it is not in the list, the largest that fits in it, first of the same shape *)
    VAR j, k, w, h: INTEGER;
  BEGIN
    k := -1;
    IF Uefi.Panel(w, h) THEN
      FOR j := 0 TO nm - 1 DO IF (mw[j] <= w) & (mh[j] <= h) & (ABS(mw[j] * h - mh[j] * w) <= 2 * w) THEN k := j END END;
      IF k < 0 THEN FOR j := 0 TO nm - 1 DO IF (mw[j] <= w) & (mh[j] <= h) THEN k := j END END END;
      IF (k >= 0) & (now >= 0) THEN IF (mw[k] * mh[k] < mw[now] * mh[now]) THEN k := now END END   (* never less than the firmware has now *)
    ELSE k := nm - 1
    END
    RETURN k
  END Best;

  PROCEDURE Mode(): INTEGER;
    VAR k: INTEGER;
  BEGIN k := pick; IF k < 0 THEN k := Best() END
    RETURN k
  END Mode;

  PROCEDURE ReadScreen;   (* SCREEN.TXT: "1024x768"; anything else = automatic *)
    VAR p: Line; b, m, i, j, w, h: INTEGER;

    PROCEDURE Digit(a: INTEGER): BOOLEAN; BEGIN RETURN (SYSTEM.GET8(a) >= 48) & (SYSTEM.GET8(a) <= 57) END Digit;

  BEGIN
    pick := -1; kept := -1; Set(base, p); Add(p, "\\SCREEN.TXT"); m := Uefi.Size(p);
    IF (m > 0) & (m < 100) THEN
      b := Uefi.Pages(1, 4, -1);
      IF b # 0 THEN
        FOR i := 0 TO 127 DO SYSTEM.PUT8(b + i, 0) END; m := Uefi.Read(p, b, m); i := 0; w := 0; h := 0;
        WHILE Digit(b + i) & (w < 10000) DO w := w * 10 + SYSTEM.GET8(b + i) - 48; INC(i) END;
        IF SYSTEM.GET8(b + i) = 78H THEN INC(i); WHILE Digit(b + i) & (h < 10000) DO h := h * 10 + SYSTEM.GET8(b + i) - 48; INC(i) END END;
        FOR j := 0 TO nm - 1 DO IF (mw[j] = w) & (mh[j] = h) THEN pick := j; kept := j END END;
        Uefi.Free(b, 1)
      END
    END
  END ReadScreen;

  PROCEDURE KeepScreen;
    VAR p: Line; b, k: INTEGER; ok: BOOLEAN;

    PROCEDURE Put(b, x: INTEGER; VAR k: INTEGER);
      VAR d: INTEGER;
    BEGIN d := 1000; WHILE d > x DO d := d DIV 10 END; WHILE d > 0 DO SYSTEM.PUT8(b + k, 48 + x DIV d MOD 10); INC(k); d := d DIV 10 END
    END Put;

  BEGIN
    IF pick # kept THEN
      b := Uefi.Pages(1, 4, -1);
      IF b # 0 THEN
        k := 0; IF pick >= 0 THEN Put(b, mw[pick], k); SYSTEM.PUT8(b + k, 78H); INC(k); Put(b, mh[pick], k)
        ELSE SYSTEM.PUT8(b, ORD("a")); SYSTEM.PUT8(b + 1, ORD("u")); SYSTEM.PUT8(b + 2, ORD("t")); SYSTEM.PUT8(b + 3, ORD("o")); k := 4
        END;
        SYSTEM.PUT8(b + k, 10); INC(k); Set(base, p); Add(p, "\\SCREEN.TXT"); ok := Uefi.Write(p, b, k); IF ok THEN kept := pick END; Uefi.Free(b, 1)
      END
    END
  END KeepScreen;

  (* ---------- limine.conf (only''')
r(G,'IF stick # -2 THEN On(stick); ReadConf; lim','IF stick # -2 THEN On(stick); ReadScreen; ReadConf; lim')
r(G,'S("  Toor7 Gate 1f")','S("  Toor7 Gate 1g")')
r(G,'Write it again with Stick 8)','Write it again with Stick 9)')
r(G,'''    IF there OR (inst >= 0) THEN S("  D = take''','''    IF (nm > 1) & (n > 0) THEN
      S("  M = the screen: "); j := Mode(); N(mw[j]); S(" x "); N(mh[j]); IF pick < 0 THEN S(", automatic") ELSE S(", chosen") END;
      IF (now >= 0) & (now # j) THEN S("  (the firmware's: "); N(mw[now]); S(" x "); N(mh[now]); S(")") END; Ln
    END;
    IF there OR (inst >= 0) THEN S("  D = take''')
r(G,'''        ELSIF (t = 13) OR (t = 10) OR (t = 32) THEN done := nr > 0
''','''        ELSIF ((t = ORD("M")) OR (t = ORD("m"))) & (nm > 1) THEN   (* automatic, the largest, ... the smallest, automatic *)
          IF pick < 0 THEN pick := nm - 1 ELSE DEC(pick) END; Menu(sel, sec)
        ELSIF (t = 13) OR (t = 10) OR (t = 32) THEN done := nr > 0
''')
r(G,'''      Zone((bss + Page - 1) DIV Page);
''','''      KeepScreen; j := Mode();   (* the screen: before the look at the memory, the firmware may take some for the new mode *)
      IF j >= 0 THEN IF mi[j] # Uefi.Mode() THEN IF ~Uefi.SetMode(mi[j]) THEN S("  the firmware refuses this screen mode"); Ln END END END;
      Zone((bss + Page - 1) DIV Page);
''')
r(G,'''  message := ""; tb1 := 0;
''','''  message := ""; tb1 := 0; FindModes;
''')
r(G,'''OR Ends(p, "\\PLL.TXT") OR''','''OR Ends(p, "\\PLL.TXT") OR Ends(p, "\\SCREEN.TXT") OR''')
U='Uefi.Mod'
r(U,'(uefi5.s)','(uefi6.s)')
r(U,'''  PROCEDURE MemoryMap*''','''  PROCEDURE Modes*(): INTEGER; BEGIN RETURN 0 END Modes;   (* how many screen modes *)
  PROCEDURE Mode*(): INTEGER; BEGIN RETURN -1 END Mode;   (* the one of now *)
  PROCEDURE ModeInfo*(i: INTEGER; VAR width, height, format: INTEGER): BOOLEAN; BEGIN RETURN FALSE END ModeInfo;
  PROCEDURE SetMode*(i: INTEGER): BOOLEAN; BEGIN RETURN FALSE END SetMode;
  PROCEDURE Panel*(VAR width, height: INTEGER): BOOLEAN; BEGIN RETURN FALSE END Panel;   (* the size the screen says is its own (EDID) *)
  PROCEDURE MemoryMap*''')
A='uefi6.s'
r(A,'/* uefi5.s - Toor7 Gate 1f (from uefi4.s; new: List, Delete, Room, Sector, Free; names in UTF-8)','/* uefi6.s - Toor7 Gate 1g (from uefi5.s; new: Modes, Mode, ModeInfo, SetMode, Panel)')
r(A,'''/* ---------- another UEFI program (Limine, as fallback) ---------- */
''','''gop:                                       /* -> rax = the graphics output protocol, 0 = there is none */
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
''')
s=open(D+A).read(); i=s.index('guid_gv:'); s=s[:i]+'''guid_eda: .long 0xbd8c1056                 /* EDID active, then EDID discovered */
	.short	0x9f36, 0x44ec
	.byte	0x92, 0xa8, 0xa6, 0x33, 0x7f, 0x81, 0x79, 0x86
	.long	0x1c0c34f6
	.short	0xd380, 0x41fa
	.byte	0xa0, 0x49, 0x8a, 0xd0, 0x6c, 0x1a, 0x66, 0xaa
'''+s[i:]; open(D+A,'w').write(s)
B='bg1g.sh'
s=open(D+B).read().replace('1f','1g').replace('uefi5','uefi6').replace('/nodefaultlib','/nodefaultlib /timestamp:0'); open(D+B,'w').write(s)
