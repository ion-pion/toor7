s=open('Gate1i.Mod').read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(a[:100],s.count(a)); s=s.replace(a,b)
r('MODULE Gate1h;','MODULE Gate1i;'); r('END Gate1h.','END Gate1i.'); r('Pen1.Log("Toor7 Gate 1h")','Pen1.Log("Toor7 Gate 1i")')
r('"Gate 1h, from the disk"','"Gate 1i, from the disk"'); r('"Gate 1h - Oberon and assembly"','"Gate 1i - Oberon and assembly"')
r('with the letters of the Oberon. *)','''with the letters of the Oberon.
     1i (25.12.2026, Toor7-102): TOOR7 ALONE. Pion: "we still have no installer", then "alone". I opens a page now: next to the other system, as
     before, or the whole disk. For that the Gate makes a new table (GPT) with one partition (FAT32), copies the stick, compares every file and puts
     itself in twice (EFI\\TOOR7\\GATE.EFI, EFI\\BOOT\\BOOTX64.EFI). It shows what is on the disk and wants the word ERASE. A disk on USB is never shown.
     GATE.TXT is a word from the kernel to the Gate: "install" (Titania) or "off" (when the board does not switch off by itself); not older than
     a few minutes. GATE.NEW is a newer Gate that an update brought to the disk. O switches the laptop off. *)''')
r('    inst, tb1, tb2, tb3: INTEGER;','''    woken: BOOLEAN;                   (* the drivers of all devices were started already *)
    alone: BOOLEAN;                   (* the Toor7 on the disk has the whole disk *)
    nd: INTEGER; cand: ARRAY 8 OF INTEGER;   (* the disks inside the laptop, where Toor7 could go: their numbers for Uefi *)
    buf, cmp, seed: INTEGER; fromStick: BOOLEAN;   (* two buffers of BIG bytes; what failed was the reading of the stick *)
    inst, tb1, tb2, tb3: INTEGER;''')
r('    MaxPx = 2304000; ','    BIG = 4194304;        (* files are copied in pieces of 4 MB *)\n    MaxPx = 2304000; ')
# ---- kernels with any number
i=s.index('  PROCEDURE Kernel(v: INTEGER;'); j=s.index('  PROCEDURE Entry(p, what, cmd'); s=s[:i]+'''  PROCEDURE Number2(VAR s: ARRAY OF CHAR; k: INTEGER; VAR v: INTEGER): BOOLEAN;   (* s from k on = "Toor7-N.elf" (large and small letters the same) -> N *)
    VAR i: INTEGER; w: ARRAY 8 OF CHAR; ok: BOOLEAN; a: CHAR;
  BEGIN w := "toor7-"; ok := TRUE;
    FOR i := 0 TO 5 DO a := s[k + i]; IF (a >= "A") & (a <= "Z") THEN a := CHR(ORD(a) + 32) END; ok := ok & (a = w[i]) END;
    k := k + 6; v := 0; i := 0; WHILE ok & (s[k] >= "0") & (s[k] <= "9") & (i < 4) DO v := v * 10 + ORD(s[k]) - 48; INC(k); INC(i) END
    RETURN ok & (i > 0) & (s[k] = ".") & ((s[k + 1] = "e") OR (s[k + 1] = "E")) & (s[k + 4] = 0X)
  END Number2;

  PROCEDURE Kernel(v: INTEGER; VAR p: ARRAY OF CHAR): BOOLEAN;   (* is there a \\Toor7-v.elf? its path in p *)
    VAR k, d: INTEGER;
  BEGIN
    Set(base, p); Add(p, "\\Toor7-"); k := Length(p); d := 100; WHILE (d > 1) & (v < d) DO d := d DIV 10 END;
    WHILE d > 0 DO p[k] := CHR(48 + v DIV d MOD 10); INC(k); d := d DIV 10 END; p[k] := 0X; Add(p, ".elf")
    RETURN Uefi.Size(p) > 0
  END Kernel;

  PROCEDURE Top(): INTEGER;   (* the highest kernel in the folder, 0 = none *)
    VAR a, e, m, i, v, t: INTEGER; s: ARRAY 32 OF CHAR; d: Name;
  BEGIN
    t := 0; a := Uefi.Pages(128, 4, -1);
    IF a # 0 THEN
      IF base[0] = 0X THEN d := "\\" ELSE Set(base, d) END; m := Uefi.List(d, a, 128 * Page); e := a;
      WHILE (m > 0) & (e < a + m) DO
        i := 0; WHILE (i < 31) & (SYSTEM.GET16(e + 80 + 2 * i) # 0) DO s[i] := CHR(SYSTEM.GET16(e + 80 + 2 * i) MOD 128); INC(i) END;
        WHILE i < 32 DO s[i] := 0X; INC(i) END;
        IF Number2(s, 0, v) THEN IF (v >= 77) & (v < 1000) & (v > t) THEN t := v END END;
        e := e + SYSTEM.GET32(e)
      END;
      Uefi.Free(a, 128)
    END
    RETURN t
  END Top;

  PROCEDURE HasKernel(): BOOLEAN; BEGIN RETURN Top() > 0 END HasKernel;

'''+s[j:]
i=s.index('  PROCEDURE MakeMenu;'); j=s.index('  PROCEDURE OnlyDisk;'); s=s[:i]+'''  PROCEDURE MakeMenu;   (* no limine.conf (the stick was not written to the end): the rows from what is there, the newest last *)
    VAR v, top, last: INTEGER; p, own, cmd: Name; sh: BOOLEAN;
  BEGIN
    sh := Has("\\PIXIPOGO\\SHELL.ELF"); top := Top(); last := top - 1; WHILE (last >= 77) & ~Kernel(last, p) DO DEC(last) END;
    FOR v := 77 TO top DO
      IF (v # 86) & (v # 87) & Kernel(v, p) THEN   (* these freeze on the laptop *)
        IF v = top THEN
          IF v >= 87 THEN Entry(p, " hlt test (the processor sleeps)", "cubenet tz=+2 hlt") END;
          Entry(p, " Init3", "cubenet tz=+2");
          IF sh THEN Entry(p, " shell (keyboard)", "cubenet tz=+2 init=SHELL.ELF") END;
          IF Has("\\PIXIPOGO\\OBERON.ELF") THEN Entry(p, " Oberon", "cubenet tz=+2 init=OBERON.ELF") END;
          IF Has("\\PIXIPOGO\\PIXIPOGO.ELF") THEN Entry(p, " Pixipogo", "cubenet tz=+2 init=PIXIPOGO.ELF") END
        ELSE
          own := "\\PIXIPOGO\\PIXI00.ELF"; own[14] := CHR(ORD("0") + v DIV 10 MOD 10); own[15] := CHR(ORD("0") + v MOD 10);
          IF (v < 100) & Has(own) THEN   (* an older kernel with its own Pixipogo *)
            cmd := "cubenet tz=+2 init=PIXI00.ELF"; cmd[23] := own[14]; cmd[24] := own[15]; Entry(p, " Pixipogo", cmd)
          ELSIF (v = last) & (v >= 100) & Has("\\PIXIPOGO\\PIXIOLD.ELF") THEN Entry(p, " Pixipogo (the one before)", "cubenet tz=+2 init=PIXIOLD.ELF")
          ELSE Entry(p, " Init3", "cubenet tz=+2")
          END
        END
      END
    END
  END MakeMenu;

  PROCEDURE Version(p: ARRAY OF CHAR): INTEGER;   (* "...\\Toor7-89.elf" -> 89; without a number (Toor7.elf, Toor7-old.elf) 999 *)
    VAR k, v: INTEGER; s: Name;
  BEGIN Set(p, s); k := Length(s); WHILE (k > 0) & (s[k - 1] # "\\") DO DEC(k) END;
    IF (Length(s) - k < 11) OR ~Number2(s, k, v) THEN v := 999 END
    RETURN v
  END Version;

'''+s[j:]
# ---- the disks
r('  PROCEDURE Scan;   (* go through','''  PROCEDURE Marked(v: INTEGER): BOOLEAN;   (* did the Gate make the file system of this volume? *)
    VAR b: INTEGER; ok: BOOLEAN;
  BEGIN b := Uefi.Pages(1, 4, -1); On(v); ok := Uefi.Sector(b) = 0; IF ok THEN ok := (SYSTEM.GET32(b + 3) = 524F4F54H) & (SYSTEM.GET32(b + 7) = 20372E37H) END; Uefi.Free(b, 1)   (* "TOOR7.7 " *)
    RETURN ok
  END Marked;

  PROCEDURE Inner;   (* the disks inside the laptop: not on USB, not the one we came from, with sectors of 512 bytes *)
    VAR i, m, low, high, block, flags, bus, own: INTEGER;
  BEGIN
    nd := 0; m := Uefi.Disks(); own := Uefi.DiskOf(-1);
    FOR i := 0 TO m - 1 DO
      Uefi.DiskInfo(i, low, high, block, flags, bus);
      IF (i # own) & (bus # 1) & (block = 512) & (flags = 0) & ((high # 0) OR (low < 0) OR (low > 2097152)) THEN cand[nd] := i; INC(nd) END
    END
  END Inner;

  PROCEDURE Scan;   (* go through''')
r('''    ELSIF fromDisk THEN target := -1; there := base[0] # 0X
    END
  END Scan;''','''    ELSIF fromDisk THEN target := -1; there := base[0] # 0X
    END;
    alone := FALSE; IF there THEN On(target); alone := Uefi.Size("\\EFI\\TOOR7\\ALONE.TXT") > 0 END;
    Inner
  END Scan;''')
r('IF wake OR (stick = -2) OR (target = -2) THEN','IF wake OR (stick = -2) OR (target = -2) & ~woken THEN woken := TRUE;')
r('IF (base[0] = 0X) & (stick # -2) & (target # -2) THEN kind[nr] := 4; INC(nr) END;','IF CanInstall() THEN kind[nr] := 4; INC(nr) END;')
r('  PROCEDURE Rows;','''  PROCEDURE CanInstall(): BOOLEAN;
  BEGIN RETURN (base[0] = 0X) & (stick # -2) & ((target # -2) OR (nd > 0))
  END CanInstall;

  PROCEDURE Rows;''')
r('''        IF there THEN S("Bring the Toor7 on the disk up to date from this stick")
        ELSE S("Install Toor7 on the disk"); IF target = other THEN S(", next to "); S(otherTitle) END; S(" (deletes nothing)")
        END''','''        IF there THEN S("Toor7 on the disk: bring it up to date from this stick, or make it again") ELSE S("Install Toor7 on the disk of this laptop (it asks first)") END''')
r('    IF there OR (inst >= 0) THEN S("    D = take Toor7 off the disk again"); Ln END;','    IF ~alone & (there OR (inst >= 0)) THEN S("    D = take Toor7 off the disk again"); Ln END;\n    S("    O = switch the laptop off"); Ln;')
r('''& (base[0] = 0X) & (stick # -2) & (target # -2) THEN res := -3; done := TRUE''','''& CanInstall() THEN res := -3; done := TRUE
        ELSIF (t = ORD("O")) OR (t = ORD("o")) THEN Pen1.Clear; Uefi.Off; message := "the firmware does not switch it off: hold the power button"; Menu(sel, sec)''')
r('''OR (t = ORD("d"))) & (there OR (inst >= 0)) THEN''','''OR (t = ORD("d"))) & ~alone & (there OR (inst >= 0)) THEN''')
# ---- the hand to the kernel
r('''         24 screen (64 bits), 32 bytes per row, 36 width, 40 height, 44 format (0 RGBx, 1 BGRx) *)''','''         24 screen (64 bits), 32 bytes per row, 36 width, 40 height, 44 format (0 RGBx, 1 BGRx);
         48 where the ACPI tables begin (64 bits), 0 = not known (since 1i) *)
      Uefi.Acpi(j, x); SYSTEM.PUT32(p + 48, j); SYSTEM.PUT32(p + 52, x);''')
# ---- copying in pieces
i=s.index('  PROCEDURE CopyFile(p: ARRAY OF CHAR; size: INTEGER);'); j=s.index('  PROCEDURE Folder(d: ARRAY OF CHAR;'); s=s[:i]+'''  PROCEDURE CopyFile(p: ARRAY OF CHAR; size: INTEGER);   (* \\X of the stick -> \\TOOR7\\X of the disk, then both are read again and compared *)
    VAR q: Line; i, n, m, old, done: INTEGER; ok, more: BOOLEAN;
  BEGIN
    q := "\\TOOR7"; Add(q, p); On(target); old := Uefi.Size(q);
    IF (old >= 0) & ~Ours2(p) THEN INC(nskip)
    ELSIF Uefi.Room() < size DIV 1048576 + 60 THEN INC(nskip); IF Ours2(p) THEN Fail(p, " (no room)") END
    ELSE
      IF buf = 0 THEN buf := Uefi.Pages(BIG DIV Page, 4, -1); cmp := Uefi.Pages(BIG DIV Page, 4, -1) END;
      IF (buf = 0) OR (cmp = 0) THEN buf := 0; Fail(p, " (no memory)")
      ELSE
        On(stick); ok := Uefi.Begin(0, FALSE, p);
        IF ~ok THEN fromStick := TRUE; Fail(p, " (I can't open it on the stick)")
        ELSE
          On(target); ok := Uefi.Write(q, buf, 0) & Uefi.Begin(1, TRUE, q); done := 0; more := ok;
          WHILE more DO
            n := Uefi.Piece(0, FALSE, buf, BIG);
            IF n <= 0 THEN more := FALSE; IF n < 0 THEN fromStick := TRUE; ok := FALSE END
            ELSE ok := Uefi.Piece(1, TRUE, buf, n) = n; more := ok; done := done + n; IF size > 2 * BIG THEN S(".") END
            END
          END;
          Uefi.End(0); IF ok OR (done > 0) THEN Uefi.End(1) END;
          IF ok & (done # size) THEN ok := FALSE; fromStick := TRUE END;
          IF ~ok THEN IF fromStick THEN Fail(p, " (I can't read it from the stick)") ELSE Fail(p, " (I can't write it to the disk)") END
          ELSE
            ok := Uefi.Size(q) = size; IF ok & (size > 0) THEN On(stick); ok := Uefi.Begin(0, FALSE, p); On(target); ok := ok & Uefi.Begin(1, FALSE, q); more := ok;
              WHILE more DO
                n := Uefi.Piece(0, FALSE, buf, BIG); m := Uefi.Piece(1, FALSE, cmp, BIG); ok := n = m; more := ok & (n > 0); i := 0;
                WHILE more & (i + 4 <= n) DO IF SYSTEM.GET32(buf + i) = SYSTEM.GET32(cmp + i) THEN i := i + 4 ELSE more := FALSE; ok := FALSE END END;
                WHILE more & (i < n) DO IF SYSTEM.GET8(buf + i) = SYSTEM.GET8(cmp + i) THEN INC(i) ELSE more := FALSE; ok := FALSE END END
              END;
              Uefi.End(0); Uefi.End(1)
            END;
            IF ok THEN INC(nfile); nkb := nkb + (size + 1023) DIV 1024; IF nfile MOD 4 = 0 THEN S(".") END ELSE Fail(p, " (on the disk it is not the same)") END
          END
        END
      END
    END
  END CopyFile;

'''+s[j:]
r('Folder("\\PIXIPOGO", 2, count);\n    IF ~count THEN Folder("\\MUSIC", 2, FALSE); Folder("\\PICTURES", 2, FALSE); Folder("\\BOOKS", 2, FALSE); Folder("\\SHARED", 2, FALSE) END',
  'Folder("\\PIXIPOGO", 2, count);\n    IF ~count THEN Folder("\\MUSIC", 2, FALSE); Folder("\\PICTURES", 2, FALSE); Folder("\\BOOKS", 2, FALSE); Folder("\\SHARED", 2, FALSE); Folder("\\FILMS", 2, FALSE); Folder("\\MOVIES", 2, FALSE); Folder("\\DCIM", 3, FALSE) END')
r('    nfile := 0; nkb := 0; nskip := 0; nbad := 0;\n','    nfile := 0; nkb := 0; nskip := 0; nbad := 0; fromStick := FALSE;\n')
r('& ~Is(nm, 0, "limine-before.conf")','& ~Is(nm, 0, "limine-before.conf") & ~Is(nm, 0, "GATE.TXT") & ~Is(nm, 0, "GATE.NEW")')
r('with the music, pictures, books and shared files in it','with the music, pictures, films, books and shared files in it')
# ---- the Gate on the disk
i=s.index('  PROCEDURE GateToDisk(): BOOLEAN;'); j=s.index('  PROCEDURE Install;'); g=s[i:j]
g=g.replace('PROCEDURE GateToDisk(): BOOLEAN;   (* the Gate itself + its row in the boot list of the firmware, the first *)','PROCEDURE GateToDisk(whole: BOOLEAN): BOOLEAN;   (* the Gate itself + its row in the boot list of the firmware, the first; whole: also where every firmware looks by itself *)')
a='''      ok := Uefi.Write("\\EFI\\TOOR7\\GATE.EFI", b, m);
'''; assert g.count(a)==1
g=g.replace(a,'''      ok := WriteSame("\\EFI\\TOOR7\\GATE.EFI", b, m);
      IF ok & whole THEN b1 := Uefi.Pages(1, 4, -1); b2 := 0; Put("This disk belongs to Toor7 alone (the Gate made it). The Gate is here twice: EFI\\TOOR7\\GATE.EFI and EFI\\BOOT\\BOOTX64.EFI.");
        ok := WriteSame("\\EFI\\BOOT\\BOOTX64.EFI", b, m) & Uefi.Write("\\EFI\\TOOR7\\ALONE.TXT", b1, b2) END;
''')
a='        IF ~ok THEN message := "Toor7 is on the disk, but the firmware does not take it into its boot list" END'; assert g.count(a)==1
g=g.replace(a,'''        IF ~ok & whole THEN ok := TRUE; S("     (the boot list does not take it; the firmware finds it by itself, in EFI\\BOOT)"); Ln END;
        IF ~ok THEN message := "Toor7 is on the disk, but the firmware does not take it into its boot list" END''')
s=s[:i]+'''  PROCEDURE SameFile(p: ARRAY OF CHAR; b, m: INTEGER): BOOLEAN;   (* has the file p the m bytes at b? *)
    VAR c, i: INTEGER; ok: BOOLEAN;
  BEGIN
    c := Uefi.Pages(m DIV Page + 1, 4, -1); ok := c # 0; IF ok THEN ok := (Uefi.Size(p) = m) & (Uefi.Read(p, c, m) = m) END; i := 0;
    WHILE ok & (i < m) DO ok := SYSTEM.GET8(b + i) = SYSTEM.GET8(c + i); INC(i) END; IF c # 0 THEN Uefi.Free(c, m DIV Page + 1) END
    RETURN ok
  END SameFile;

  PROCEDURE WriteSame(p: ARRAY OF CHAR; b, m: INTEGER): BOOLEAN;   (* m bytes from b into the file p, then read again and compared *)
  BEGIN RETURN Uefi.Write(p, b, m) & SameFile(p, b, m)
  END WriteSame;

'''+g+s[j:]
r('IF (stick = -2) OR (other = -2) THEN S("    R = wake all','IF (stick = -2) OR (other = -2) & ~(fromDisk & alone) THEN S("    R = wake all')
r('ELSIF GateToDisk() THEN','ELSIF GateToDisk(alone) THEN')
r('''    S("      on the partition the laptop starts from; "); N(free); S(" MB are free there"); Ln;
''','''    IF alone THEN S("      on its disk; "); N(free); S(" MB are free there. Your own files there stay as they are"); Ln
    ELSE S("      on the partition the laptop starts from; "); N(free); S(" MB are free there"); Ln END;
''')
r('''    S("  What it does not do: it does not repartition, does not format, does not touch"); Ln;
    S("    the files of "); IF other # -2 THEN S(otherTitle) ELSE S("another system") END; S(". The key D in the menu takes Toor7 out again."); Ln; Ln;
''','''    IF ~alone THEN S("  What it does not do: it does not repartition, does not format, does not touch"); Ln;
    S("    the files of "); IF other # -2 THEN S(otherTitle) ELSE S("another system") END; S(". The key D in the menu takes Toor7 out again."); Ln END; Ln;
''')
new=open('whole.txt').read()
r('  PROCEDURE Inside(d, w: ARRAY OF CHAR): BOOLEAN;',new+'  PROCEDURE Inside(d, w: ARRAY OF CHAR): BOOLEAN;')
r('''  message := ""; tb1 := 0; FindModes; Pen1.Open;''','''  message := ""; tb1 := 0; woken := FALSE; buf := 0; cmp := 0; alone := FALSE; nd := 0; FindModes; Pen1.Open;''')
r('''  FindVolumes(FALSE);
  WHILE TRUE DO
    r := Choose();
    IF r = -3 THEN Install; FindVolumes(FALSE)''','''  FindVolumes(FALSE); IF fromDisk THEN NewGate END;
  r := Request(); IF r = 1 THEN Uefi.Off; message := "the firmware does not switch it off: hold the power button"; timeout := -1 ELSIF (r = 2) & CanInstall() THEN Setup; FindVolumes(FALSE); timeout := -1 END;
  WHILE TRUE DO
    r := Choose();
    IF r = -3 THEN Setup; FindVolumes(FALSE)''')
open('Gate1i.Mod','w').write(s)
b=open('bg1i.sh').read().replace('1h','1i').replace('uefi7.s','uefi8.s'); open('bg1i.sh','w').write(b)
