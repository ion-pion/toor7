# Gate1i.Mod -> Gate1j.Mod (in the folder of now)
s=open('Gate1i.Mod').read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(a[:100],s.count(a)); s=s.replace(a,b)
r('MODULE Gate1i;','MODULE Gate1j;'); r('END Gate1i.','END Gate1j.'); r('Pen1.Log("Toor7 Gate 1i")','Pen1.Log("Toor7 Gate 1j")')
r('"Gate 1i, from the disk"','"Gate 1j, from the disk"'); r('"Gate 1i - Oberon and assembly"','"Gate 1j - Oberon and assembly"')
r('O switches the laptop off. *)','''O switches the laptop off.
     1j (26.12.2026, Toor7-104): BACK TO THE STICK. Pion: "the installer starts the laptop again, which goes into GRUB". The laptop starts from its disk unless
     somebody chooses the stick, so the installer that Titania asks for never came. Now, before a Toor7 of the stick starts, the Gate tells the firmware
     (BootNext) that the next start, only that one, is from this stick again. Without the stick the firmware goes on with its own list, which is not changed. *)''')
r('  PROCEDURE Look(p, t: ARRAY OF CHAR; v: INTEGER);','''  PROCEDURE Node(p, len, type, a, b: INTEGER): INTEGER;   (* in the device path p of len bytes: the last node of this type, of the kind a or b; 0 = none *)
    VAR i, n, r, k: INTEGER;
  BEGIN i := 0; r := 0; n := 4;
    WHILE (n >= 4) & (i + 4 <= len) DO
      n := SYSTEM.GET16(p + i + 2); k := SYSTEM.GET8(p + i + 1);
      IF SYSTEM.GET8(p + i) = 7FH THEN n := 0 ELSIF (n >= 4) & (i + n <= len) & (SYSTEM.GET8(p + i) = type) & ((k = a) OR (k = b)) THEN r := p + i END;
      i := i + n
    END
    RETURN r
  END Node;

  PROCEDURE SameBytes(a, b, n: INTEGER): BOOLEAN;
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < n) & (SYSTEM.GET8(a + i) = SYSTEM.GET8(b + i)) DO INC(i) END
    RETURN i >= n
  END SameBytes;

  PROCEDURE SameNode(a, b: INTEGER): BOOLEAN; BEGIN RETURN (a # 0) & (b # 0) & SameBytes(a, b, SYSTEM.GET16(a + 2)) END SameNode;

  PROCEDURE Leads(k, t, path, len: INTEGER): BOOLEAN;   (* does entry Boot k lead to the partition, or at least to the USB device, of path? (t = 4 KB buffer) *)
    VAR name: Name; m, i, dl: INTEGER; ok: BOOLEAN;
  BEGIN
    BootName(k, name); m := Uefi.GetVar(name, t, 4096); ok := FALSE;
    IF m > 12 THEN
      i := 6; WHILE (i + 2 <= m) & (SYSTEM.GET16(t + i) # 0) DO i := i + 2 END; i := i + 2; dl := SYSTEM.GET16(t + 4);
      IF i + dl <= m THEN
        ok := SameNode(Node(t + i, dl, 4, 1, 1), Node(path, len, 4, 1, 1));                      (* the partition *)
        IF ~ok & (Node(t + i, dl, 4, 1, 1) = 0) THEN ok := SameNode(Node(t + i, dl, 3, 5, 15), Node(path, len, 3, 5, 15)) END   (* the entry names only the device *)
      END
    END
    RETURN ok
  END Leads;

  PROCEDURE NextStart(here: BOOLEAN);   (* here: the next start of the laptop, only that one, is from this stick again; else as the firmware does by itself *)
    CONST Mine = 7077H;   (* the number of our own entry; it is not in BootOrder *)
    VAR name: Name; o, t, k, off, dl, m: INTEGER; ok: BOOLEAN;
  BEGIN
    IF ~here THEN
      IF Uefi.GetVar("BootNext", tb2, 64) > 0 THEN IF Uefi.SetVar("BootNext", 0, 0) THEN END END;
      BootName(Mine, name); IF Uefi.GetVar(name, tb2, 4096) > 0 THEN IF SameDesc(tb2, "Toor7 stick") THEN IF Uefi.SetVar(name, 0, 0) THEN END END END
    ELSIF ~fromDisk & (stick = -1) THEN
      On(stick); o := Uefi.Pages(1, 4, -1); t := Uefi.Pages(1, 4, -1);
      IF (o # 0) & (t # 0) THEN
        SYSTEM.PUT32(o, 1); off := 6 + PutDesc(o + 6, "Toor7 stick"); dl := Uefi.Path("\\EFI\\BOOT\\BOOTX64.EFI", o + off); SYSTEM.PUT16(o + 4, dl); k := -1;
        IF dl > 0 THEN
          IF Uefi.GetVar("BootCurrent", t, 64) = 2 THEN k := SYSTEM.GET16(t); IF ~Leads(k, t, o + off, dl) THEN k := -1 END END;   (* the entry that brought us here works for sure *)
          IF k < 0 THEN   (* somebody else brought us (GRUB, a shell): an entry of our own *)
            BootName(Mine, name); m := Uefi.GetVar(name, t, 4096); ok := m = off + dl; IF ok THEN ok := SameBytes(o, t, m) END;
            IF ~ok THEN ok := m <= 0; IF ~ok THEN ok := SameDesc(t, "Toor7 stick") END; IF ok THEN ok := Uefi.SetVar(name, o, off + dl) END END;
            IF ok THEN k := Mine END
          END
        END;
        ok := k >= 0; IF ok THEN SYSTEM.PUT16(t, k); ok := Uefi.SetVar("BootNext", t, 2) END;
        IF ok THEN S("  the next start is from this stick again") ELSE S("  the firmware does not promise to start from this stick again") END; Ln
      END;
      IF o # 0 THEN Uefi.Free(o, 1) END; IF t # 0 THEN Uefi.Free(t, 1) END
    END
  END NextStart;

  PROCEDURE Look(p, t: ARRAY OF CHAR; v: INTEGER);''')
r('      Zone((bss + Page - 1) DIV Page);\n','      NextStart(TRUE);\n      Zone((bss + Page - 1) DIV Page);\n')
r('WHILE Pen1.Key() = -1 DO Uefi.Stall(10000) END; Uefi.Reset','WHILE Pen1.Key() = -1 DO Uefi.Stall(10000) END; NextStart(FALSE); Uefi.Reset',2)
r('IF again THEN Uefi.Reset END','IF again THEN On(stick); k := Uefi.Pages(1, 4, -1); IF k # 0 THEN Pen1.Color(7); PutWord(k); IF Uefi.Write("\\GATE.TXT", k, 8) THEN END END; NextStart(TRUE); Uefi.Reset END')
r('from the stick: I go on from there (the key I)"','from the stick, and I go on"')
r('  PROCEDURE Whole;','  PROCEDURE PutWord(a: INTEGER);   (* the same word as from Titania: the installer opens by itself at the next start *)\n  BEGIN SYSTEM.PUT32(a, 74736E69H); SYSTEM.PUT32(a + 4, 0A6C6C61H)\n  END PutWord;\n\n  PROCEDURE Whole;')
r('(* what the kernel asked before it started again: 0 nothing, 1 off, 2 the installer *)','(* what the kernel asked before it started again: 0 nothing, 1 off (good for 6 minutes), 2 the installer (it only opens a page: for an hour) *)')
r('ok := (x <= 6) & ((day = d) OR (h * 60 + mi < 6))','m := 6; IF r = 2 THEN m := 60 END; ok := (x <= m) & ((day = d) OR (h * 60 + mi < m))')
r('ELSIF (r = 2) & CanInstall() THEN Setup;','ELSIF (r = 2) & ~CanInstall() THEN message := "the installer: I see no disk it could use (R looks again)"; timeout := -1 ELSIF r = 2 THEN Setup;')
open('Gate1j.Mod','w').write(s)
