MODULE Gate1e;  (* Toor7 Gate 1e (English edition of Poarta 2): our own UEFI boot loader, in place of Limine.
     Like BootLoad in Project Oberon: read the kernel, put it in its place and jump into it. No ELF, no GRUB, no C.
     Everything that belongs to UEFI is in uefi4.s (module Uefi); here is only the logic.
     The handover to the kernel is a small record (see Leave below), not the multiboot structure.
     It can install itself on the laptop disk, next to the system already there (Fedora, Windows ...),
     without deleting anything: one folder \EFI\TOOR7 and one entry in the firmware boot list.
     Pion & Claude, 15.12.2026
     1c (22.12.2026): without limine.conf the Gate makes the menu itself, from the kernels it finds on the stick;
     a stick plugged in later is seen on its own; R wakes all the drives and looks again.
     1d: the menu made by the Gate also has the hlt test of Toor7-87 (see Sched1.Idle in the kernel).
     1e: leaves out 86 and 87, which freeze on AMD processors. *)
  IMPORT SYSTEM, Uefi;

  CONST
    MaxE = 16;            (* menu entries *)
    Magic = 50373750H;    (* "P77P": the kernel knows it came through the Gate *)
    MbMagic = 1BADB002H;  (* the header inside the kernel (the same one Limine read) *)
    Page = 4096;

  TYPE
    Name = ARRAY 96 OF CHAR;
    Line = ARRAY 256 OF CHAR;

  VAR
    title, path: ARRAY MaxE OF Name;
    cmdline: ARRAY MaxE OF Line;
    n, chosen, timeout, r: INTEGER;   (* how many entries, which one is chosen, seconds until we start on our own *)
    lim, dflt: BOOLEAN;               (* Limine is there as fallback; the conf says which entry is the default *)
    conf, confLen: INTEGER;           (* limine.conf in memory *)
    pos: INTEGER;
    line: Line;
    zPage, zCount: INTEGER;           (* the free memory zone for the kernel (in pages) *)
    fs, fe: ARRAY 512 OF INTEGER;     (* free zones from the UEFI map *)
    made: BOOLEAN;                    (* the menu is made by the Gate: the stick has no limine.conf *)
    nv: INTEGER;                      (* how many volumes at the last look *)
    stick, other: INTEGER;            (* the volume with Toor7 and the volume with another system; -1 = the Gate's own, -2 = none *)
    otherPath, otherTitle: Name;
    fromDisk: BOOLEAN;                (* the Gate started from the disk, not from the stick *)
    kind, arg: ARRAY MaxE + 4 OF INTEGER;  (* menu rows: 0 Toor7 (arg = entry), 1 the other system, 2 Limine *)
    nr: INTEGER;
    message: Line;
    inst, tb1, tb2, tb3: INTEGER;     (* our entry in the boot list (-1: none); 4 KB buffers *)

  (* ---------- writing on the screen ---------- *)

  PROCEDURE S(t: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(t)) & (t[i] # 0X) DO Uefi.Char(ORD(t[i])); INC(i) END
  END S;

  PROCEDURE Ln; BEGIN Uefi.Char(10) END Ln;

  PROCEDURE N(x: INTEGER);
    VAR c: ARRAY 12 OF CHAR; i: INTEGER;
  BEGIN
    IF x < 0 THEN Uefi.Char(ORD("-")); x := -x END;
    i := 0; REPEAT c[i] := CHR(ORD("0") + x MOD 10); x := x DIV 10; INC(i) UNTIL x = 0;
    WHILE i > 0 DO DEC(i); Uefi.Char(ORD(c[i])) END
  END N;

  PROCEDURE H(x: INTEGER);   (* hex, 8 digits *)
    VAR i, d: INTEGER;
  BEGIN
    i := 28;
    WHILE i >= 0 DO
      d := ASR(x, i) MOD 16;
      IF d < 10 THEN Uefi.Char(ORD("0") + d) ELSE Uefi.Char(ORD("A") + d - 10) END;
      i := i - 4
    END
  END H;

  PROCEDURE Set(a: ARRAY OF CHAR; VAR b: ARRAY OF CHAR);   (* b := a *)
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(a)) & (i < LEN(b) - 1) & (a[i] # 0X) DO b[i] := a[i]; INC(i) END; b[i] := 0X
  END Set;

  (* ---------- limine.conf (only title, path and command line; the rest is skipped) ---------- *)

  PROCEDURE ReadLine(): BOOLEAN;   (* the next line of the conf into "line", without spaces at the ends *)
    VAR c: CHAR; i: INTEGER; ok: BOOLEAN;
  BEGIN
    ok := pos < confLen; i := 0;
    WHILE (pos < confLen) & (CHR(SYSTEM.GET8(conf + pos)) # 0AX) DO
      c := CHR(SYSTEM.GET8(conf + pos)); INC(pos);
      IF c = 9X THEN c := " " END;
      IF (c # 0DX) & ((i > 0) OR (c # " ")) & (i < LEN(line) - 1) THEN line[i] := c; INC(i) END
    END;
    IF pos < confLen THEN INC(pos) END;
    WHILE (i > 0) & (line[i - 1] = " ") DO DEC(i) END;
    line[i] := 0X
    RETURN ok
  END ReadLine;

  PROCEDURE IsKey(k: ARRAY OF CHAR; VAR rest: INTEGER): BOOLEAN;   (* line = "k: value"? (case does not matter) *)
    VAR i: INTEGER; a, b: CHAR; ok: BOOLEAN;
  BEGIN
    i := 0; ok := TRUE;
    WHILE ok & (k[i] # 0X) DO
      a := line[i]; b := k[i];
      IF (a >= "A") & (a <= "Z") THEN a := CHR(ORD(a) + 32) END;
      IF a # b THEN ok := FALSE END;
      INC(i)
    END;
    IF ok THEN
      WHILE line[i] = " " DO INC(i) END;
      IF line[i] = ":" THEN INC(i); WHILE line[i] = " " DO INC(i) END; rest := i ELSE ok := FALSE END
    END
    RETURN ok
  END IsKey;

  PROCEDURE Take(from: INTEGER; VAR d: ARRAY OF CHAR);   (* the rest of the line, from "from" *)
    VAR i: INTEGER;
  BEGIN
    i := 0; WHILE (line[from + i] # 0X) & (i < LEN(d) - 1) DO d[i] := line[from + i]; INC(i) END; d[i] := 0X
  END Take;

  PROCEDURE Number(from: INTEGER): INTEGER;
    VAR x: INTEGER;
  BEGIN x := 0; WHILE (line[from] >= "0") & (line[from] <= "9") DO x := x * 10 + ORD(line[from]) - ORD("0"); INC(from) END
    RETURN x
  END Number;

  PROCEDURE FilePath(from: INTEGER; VAR d: ARRAY OF CHAR);   (* "boot():/X" or "boot:///X" -> "\X" *)
    VAR i, j: INTEGER; c: CHAR;
  BEGIN
    i := from;
    WHILE (line[i] # 0X) & (line[i] # ":") DO INC(i) END;
    IF line[i] = ":" THEN INC(i) ELSE i := from END;   (* without "boot():" it is already a path *)
    WHILE line[i] = "/" DO INC(i) END;
    d[0] := "\"; j := 1;
    WHILE (line[i] # 0X) & (j < LEN(d) - 1) DO
      c := line[i]; IF c = "/" THEN c := "\" END;
      d[j] := c; INC(i); INC(j)
    END;
    d[j] := 0X
  END FilePath;

  PROCEDURE HasConf(): BOOLEAN;
  BEGIN RETURN (Uefi.Size("\limine.conf") > 0) OR (Uefi.Size("\boot\limine\limine.conf") > 0)
  END HasConf;

  PROCEDURE Kernel(v: INTEGER; VAR p: ARRAY OF CHAR): BOOLEAN;   (* is there a \Toor7-v.elf? its path in p *)
  BEGIN
    Set("\Toor7-00.elf", p); p[7] := CHR(ORD("0") + v DIV 10); p[8] := CHR(ORD("0") + v MOD 10)
    RETURN Uefi.Size(p) > 0
  END Kernel;

  PROCEDURE HasKernel(): BOOLEAN;
    VAR v: INTEGER; p: Name;
  BEGIN v := 99; WHILE (v >= 77) & ~Kernel(v, p) DO DEC(v) END
    RETURN v >= 77
  END HasKernel;

  PROCEDURE Entry(p, what, cmd: ARRAY OF CHAR);   (* one more row: "Toor7-86 Pixipogo" *)
    VAR i, j: INTEGER;
  BEGIN
    IF n < MaxE THEN
      Set(p, path[n]); Set(cmd, cmdline[n]);
      i := 0; WHILE p[i + 1] # "." DO title[n][i] := p[i + 1]; INC(i) END;
      j := 0; WHILE what[j] # 0X DO title[n][i] := what[j]; INC(i); INC(j) END; title[n][i] := 0X;
      INC(n)
    END
  END Entry;

  PROCEDURE MakeMenu;   (* no limine.conf (the stick was not written to the end): the rows from what is there, the newest last *)
    VAR v, top: INTEGER; p: Name; pix, sh: BOOLEAN;
  BEGIN
    pix := Uefi.Size("\PIXIPOGO\PIXIPOGO.ELF") > 0; sh := Uefi.Size("\PIXIPOGO\BUSYBOX.ELF") > 0;
    top := 99; WHILE (top >= 77) & ~Kernel(top, p) DO DEC(top) END;
    FOR v := 77 TO top DO
      IF (v # 86) & (v # 87) & Kernel(v, p) THEN   (* these freeze on the laptop *)
        IF v = top THEN
          IF v >= 87 THEN Entry(p, " hlt test (the processor sleeps)", "cubenet tz=+2 hlt") END;
          Entry(p, " Init3", "cubenet tz=+2");
          IF sh THEN Entry(p, " shell (keyboard)", "cubenet tz=+2 init=BUSYBOX.ELF") END
        END;
        IF pix & (v > 77) THEN Entry(p, " Pixipogo", "cubenet tz=+2 init=PIXIPOGO.ELF")   (* 77 is started as in the package: Init3 *)
        ELSIF v # top THEN Entry(p, " Init3", "cubenet tz=+2")
        END
      END
    END
  END MakeMenu;

  PROCEDURE ReadConf;
    VAR m, r, k: INTEGER;
  BEGIN
    n := 0; chosen := 0; timeout := 5; dflt := FALSE; made := FALSE;
    m := Uefi.Size("\limine.conf");
    IF m <= 0 THEN m := Uefi.Size("\boot\limine\limine.conf") END;
    IF m > 0 THEN
      conf := Uefi.Pages(m DIV Page + 1, 4, -1);
      confLen := Uefi.Read("\limine.conf", conf, m);
      IF confLen <= 0 THEN confLen := Uefi.Read("\boot\limine\limine.conf", conf, m) END;
      pos := 0; k := -1;
      WHILE ReadLine() DO
        IF (line[0] = "/") & (line[1] # "/") THEN   (* a new entry *)
          IF n < MaxE THEN k := n; INC(n); Take(1, title[k]); path[k] := ""; cmdline[k] := "" ELSE k := -1 END
        ELSIF line[0] = "#" THEN (* comment *)
        ELSIF IsKey("timeout", r) THEN timeout := Number(r)
        ELSIF IsKey("default_entry", r) THEN chosen := Number(r) - 1; dflt := TRUE
        ELSIF k >= 0 THEN
          IF IsKey("path", r) OR IsKey("kernel_path", r) THEN FilePath(r, path[k])
          ELSIF IsKey("cmdline", r) OR IsKey("kernel_cmdline", r) THEN Take(r, cmdline[k])
          END
        END
      END
    END;
    IF n = 0 THEN MakeMenu; made := n > 0; dflt := FALSE END;
    (* Stick 7 shows the last entry first; we do the same, so the menu looks alike; the default is the top one *)
    IF ~dflt OR (chosen < 0) OR (chosen >= n) THEN chosen := 0 ELSE chosen := n - 1 - chosen END
  END ReadConf;

  (* ---------- the firmware boot list ---------- *)

  PROCEDURE BootName(k: INTEGER; VAR s: ARRAY OF CHAR);   (* "Boot" + 4 hex digits *)
    VAR i, d: INTEGER;
  BEGIN
    s[0] := "B"; s[1] := "o"; s[2] := "o"; s[3] := "t"; s[8] := 0X;
    FOR i := 7 TO 4 BY -1 DO d := k MOD 16; k := k DIV 16; IF d < 10 THEN s[i] := CHR(ORD("0") + d) ELSE s[i] := CHR(ORD("A") + d - 10) END END
  END BootName;

  PROCEDURE PutDesc(o: INTEGER; d: ARRAY OF CHAR): INTEGER;   (* d in UTF-16 at o; -> bytes *)
    VAR i: INTEGER;
  BEGIN
    i := 0;
    WHILE (i < LEN(d)) & (d[i] # 0X) DO SYSTEM.PUT16(o + 2 * i, ORD(d[i])); INC(i) END;
    SYSTEM.PUT16(o + 2 * i, 0)
    RETURN 2 * i + 2
  END PutDesc;

  PROCEDURE SameDesc(t: INTEGER; d: ARRAY OF CHAR): BOOLEAN;   (* the description of load option t is d? *)
    VAR i, u: INTEGER; ok: BOOLEAN;
  BEGIN
    u := tb3; i := PutDesc(u, d) DIV 2; ok := TRUE;
    WHILE ok & (i > 0) DO DEC(i); IF SYSTEM.GET16(t + 6 + 2 * i) # SYSTEM.GET16(u + 2 * i) THEN ok := FALSE END END
    RETURN ok
  END SameDesc;

  PROCEDURE Ours(k, t: INTEGER): BOOLEAN;   (* is entry Boot k the Gate's? (t = 4 KB buffer); the Romanian name too *)
    VAR name: Name; len: INTEGER; ok: BOOLEAN;
  BEGIN
    BootName(k, name); len := Uefi.GetVar(name, t, 4096); ok := len > 32;
    IF ok THEN ok := SameDesc(t, "Toor7 Gate") OR SameDesc(t, "Toor7 Poarta") END
    RETURN ok
  END Ours;

  PROCEDURE Order(t: INTEGER): INTEGER;   (* BootOrder into t; -> how many entries *)
    VAR len: INTEGER;
  BEGIN len := Uefi.GetVar("BootOrder", t, 4096); IF len < 0 THEN len := 0 END
    RETURN len DIV 2
  END Order;

  PROCEDURE Installed(): INTEGER;   (* the number of our entry in the boot list, or -1 *)
    VAR t, b, c, i, k: INTEGER;
  BEGIN
    t := tb1; b := tb2; k := -1;
    c := Order(t);
    FOR i := 0 TO c - 1 DO IF (k < 0) & Ours(SYSTEM.GET16(t + 2 * i), b) THEN k := SYSTEM.GET16(t + 2 * i) END END
    RETURN k
  END Installed;

  PROCEDURE SetOrder(k: INTEGER; first: BOOLEAN): BOOLEAN;   (* k first in BootOrder (first), or taken out of it *)
    VAR t, u, c, i, j: INTEGER;
  BEGIN
    t := tb1; u := tb2;
    c := Order(t); j := 0;
    IF first THEN SYSTEM.PUT16(u, k); j := 1 END;
    FOR i := 0 TO c - 1 DO IF SYSTEM.GET16(t + 2 * i) # k THEN SYSTEM.PUT16(u + 2 * j, SYSTEM.GET16(t + 2 * i)); INC(j) END END
    RETURN Uefi.SetVar("BootOrder", u, 2 * j)
  END SetOrder;

  (* ---------- volumes: where Toor7 is, where the other system is ---------- *)

  PROCEDURE On(v: INTEGER);
    VAR ok: BOOLEAN;
  BEGIN ok := Uefi.Volume(v)
  END On;

  PROCEDURE Look(p, t: ARRAY OF CHAR; v: INTEGER);
  BEGIN
    IF (other = -2) & (Uefi.Size(p) > 0) THEN other := v; Set(p, otherPath); Set(t, otherTitle) END
  END Look;

  PROCEDURE Scan;   (* go through the volumes the firmware shows now *)
    VAR i: INTEGER;
  BEGIN
    nv := Uefi.Look(); stick := -2; other := -2;
    On(-1);
    IF HasConf() OR HasKernel() THEN stick := -1 END;
    fromDisk := (stick # -1) & (Uefi.Size("\EFI\TOOR7\GATE.EFI") > 0);   (* where Install puts it *)
    FOR i := 0 TO nv - 1 DO
      IF Uefi.Volume(i) THEN
        IF (stick = -2) & ~Uefi.Own(i) & (HasConf() OR HasKernel()) THEN stick := i END;
        Look("\EFI\fedora\shimx64.efi", "Fedora", i);
        Look("\EFI\fedora\grubx64.efi", "Fedora", i);
        Look("\EFI\Microsoft\Boot\bootmgfw.efi", "Windows", i);
        Look("\EFI\ubuntu\shimx64.efi", "Ubuntu", i);
        Look("\EFI\debian\shimx64.efi", "Debian", i)
      END
    END
  END Scan;

  PROCEDURE FindVolumes(wake: BOOLEAN);   (* wake: start the drivers of all devices first; without a stick we do it anyway *)
  BEGIN
    IF tb1 = 0 THEN tb1 := Uefi.Pages(1, 4, -1); tb2 := Uefi.Pages(1, 4, -1); tb3 := Uefi.Pages(1, 4, -1) END;
    inst := Installed();
    IF ~wake THEN Scan END;
    IF wake OR (stick = -2) THEN
      Uefi.Clear; Uefi.Color(7); S("  Looking for the Toor7 stick ..."); Ln;
      Uefi.Wake; Scan
    END;
    lim := FALSE; made := FALSE; n := 0; chosen := 0; timeout := 5;
    IF stick # -2 THEN On(stick); ReadConf; lim := ~made & (Uefi.Size("\EFI\BOOT\LIMINE.EFI") > 0) END
  END FindVolumes;

  (* ---------- the menu ---------- *)

  PROCEDURE Rows;
    VAR i: INTEGER;
  BEGIN
    nr := 0;
    FOR i := n - 1 TO 0 BY -1 DO kind[nr] := 0; arg[nr] := i; INC(nr) END;
    IF other # -2 THEN kind[nr] := 1; INC(nr) END;
    IF lim THEN kind[nr] := 2; INC(nr) END
  END Rows;

  PROCEDURE Menu(sel, sec: INTEGER);
    VAR j: INTEGER;
  BEGIN
    Uefi.Clear;
    Uefi.Color(14); S("  Toor7 Gate 1e"); Uefi.Color(7); S("  - Oberon + asm, no Limine");
    IF fromDisk THEN S(", from disk") END; Ln; Ln;
    IF stick = -2 THEN
      IF fromDisk THEN S("    (I can't see the Toor7 stick. Plug it in: I am looking for it)")
      ELSE S("    (there is no Toor7 on this stick. Write it again with Stick 8)")
      END; Ln
    ELSIF made THEN S("    (the stick has no limine.conf: I made this menu from what I found)"); Ln
    END;
    FOR j := 0 TO nr - 1 DO
      IF j = sel THEN Uefi.Color(15); S("  > ") ELSE Uefi.Color(7); S("    ") END;
      IF kind[j] = 0 THEN N(j + 1); S("  "); S(title[arg[j]])
      ELSIF kind[j] = 1 THEN S("S  "); S(otherTitle); S(" (from disk)")
      ELSE S("L  Limine (fallback)")
      END;
      Ln
    END;
    Uefi.Color(7); Ln; S("  Up/Down and Enter, or a digit.");
    IF sec >= 0 THEN S(" Starting on my own in "); N(sec); S(" s.") END;
    Ln;
    IF (stick = -2) OR (other = -2) THEN S("  R = wake all the drives and look again"); Ln END;
    IF (stick = -1) & (other # -2) THEN S("  I = install the Gate on the disk, next to "); S(otherTitle); S(" (deletes nothing)"); Ln END;
    IF inst >= 0 THEN S("  D = remove the Gate from the laptop boot list"); Ln END;
    IF message[0] # 0X THEN Ln; Uefi.Color(11); S("  "); S(message); Uefi.Color(7); Ln END
  END Menu;

  PROCEDURE Choose(): INTEGER;   (* the Toor7 entry, -1 Limine, -2 the other system, -3 install, -4 uninstall *)
    VAR sel, sec, t, k, res, j: INTEGER; done: BOOLEAN;
  BEGIN
    Rows;
    sel := chosen; IF (n = 0) & (other # -2) THEN sel := 0 END;
    IF sel >= nr THEN sel := 0 END;
    sec := timeout; IF nr = 0 THEN sec := -1 END; done := FALSE; res := 0;
    Menu(sel, sec);
    k := 0;
    WHILE ~done DO
      t := Uefi.Key();
      IF t = -1 THEN
        Uefi.Stall(10000);
        INC(k);
        IF k = 100 THEN   (* about a second *)
          k := 0;
          IF (stick = -2) & (Uefi.Look() # nv) THEN   (* something was plugged in (or pulled out) *)
            FindVolumes(FALSE); Rows; sel := chosen;
            IF stick # -2 THEN sec := timeout; message := "here is the stick" END;
            Menu(sel, sec)
          ELSIF sec >= 0 THEN DEC(sec); IF sec < 0 THEN done := nr > 0 ELSE Menu(sel, sec) END
          END
        END
      ELSE
        sec := -1; message := "";
        IF (t = 1001) & (sel > 0) THEN DEC(sel); Menu(sel, sec)
        ELSIF (t = 1002) & (sel < nr - 1) THEN INC(sel); Menu(sel, sec)
        ELSIF (t = ORD("R")) OR (t = ORD("r")) THEN
          FindVolumes(TRUE); Rows; sel := chosen;
          IF stick = -2 THEN message := "still no stick with Toor7" ELSE message := "looked again" END;
          Menu(sel, sec)
        ELSIF (t = 13) OR (t = 10) OR (t = 32) THEN done := nr > 0
        ELSIF (t >= ORD("1")) & (t <= ORD("9")) & (t - ORD("1") < n) THEN sel := t - ORD("1"); done := TRUE
        ELSIF ((t = ORD("L")) OR (t = ORD("l"))) & lim THEN sel := nr - 1; done := TRUE
        ELSIF ((t = ORD("S")) OR (t = ORD("s"))) & (other # -2) THEN sel := n; done := TRUE
        ELSIF ((t = ORD("I")) OR (t = ORD("i"))) & (stick = -1) & (other # -2) THEN res := -3; done := TRUE
        ELSIF ((t = ORD("D")) OR (t = ORD("d"))) & (inst >= 0) THEN res := -4; done := TRUE
        ELSE Menu(sel, sec)
        END
      END
    END;
    chosen := sel;
    IF res = 0 THEN
      j := -2;
      IF nr > 0 THEN IF kind[sel] = 0 THEN j := arg[sel] ELSIF kind[sel] = 2 THEN j := -1 END END;
      res := j
    END
    RETURN res
  END Choose;

  (* ---------- memory: the largest free zone after the kernel, below 4 GB ---------- *)

  PROCEDURE Zone(from: INTEGER);   (* from = the first page after the kernel; result in zPage, zCount *)
    VAR h, len, d, a, type, s, e, k, i, j, t: INTEGER;
  BEGIN
    zPage := 0; zCount := 0;
    h := Uefi.Pages(16, 4, -1);
    len := Uefi.MemoryMap(h, 16 * Page, d);
    k := 0; a := h;
    WHILE (a < h + len) & (k < LEN(fs)) DO
      type := SYSTEM.GET32(a);
      (* free after we leave: boot services code and data (3, 4), conventional memory (7), the Gate's code (1) *)
      IF ((type = 1) OR (type = 3) OR (type = 4) OR (type = 7)) & (SYSTEM.GET32(a + 12) = 0) THEN
        s := ASR(SYSTEM.GET32(a + 8), 12) MOD 100000H;   (* the address is below 4 GB: a page, unsigned *)
        IF (SYSTEM.GET32(a + 28) # 0) OR (SYSTEM.GET32(a + 24) < 0) THEN e := 100000H ELSE e := s + SYSTEM.GET32(a + 24) END;
        IF (e > 100000H) OR (e < s) THEN e := 100000H END;
        IF s < from THEN s := from END;
        IF e > s THEN fs[k] := s; fe[k] := e; INC(k) END
      END;
      a := a + d
    END;
    (* sort them and join the neighbours *)
    FOR i := 1 TO k - 1 DO
      j := i;
      WHILE (j > 0) & (fs[j - 1] > fs[j]) DO
        t := fs[j]; fs[j] := fs[j - 1]; fs[j - 1] := t;
        t := fe[j]; fe[j] := fe[j - 1]; fe[j - 1] := t; DEC(j)
      END
    END;
    i := 0;
    WHILE i < k DO
      s := fs[i]; e := fe[i]; INC(i);
      WHILE (i < k) & (fs[i] <= e) DO IF fe[i] > e THEN e := fe[i] END; INC(i) END;
      IF e - s > zCount THEN zPage := s; zCount := e - s END
    END
  END Zone;

  PROCEDURE Occupied(from, upto: INTEGER);   (* who sits in the kernel's memory (for photos from the laptop) *)
    VAR h, len, d, a, s, e, k: INTEGER;
  BEGIN
    h := Uefi.Pages(16, 4, -1); len := Uefi.MemoryMap(h, 16 * Page, d); a := h; k := 0;
    WHILE (a < h + len) & (k < 4) DO
      s := SYSTEM.GET32(a + 8); e := s + SYSTEM.GET32(a + 24) * Page;
      IF (SYSTEM.GET32(a + 12) = 0) & (SYSTEM.GET32(a) # 7) & (SYSTEM.GET32(a) # 2) & (s >= 0) & (s < upto) & (e > from) THEN
        S("    type "); N(SYSTEM.GET32(a)); S(": "); H(s); S(" - "); H(e); Ln; INC(k)
      END;
      a := a + d
    END
  END Occupied;

  PROCEDURE FreeLater(from, upto: INTEGER): BOOLEAN;   (* is [from, upto) free once the firmware leaves? *)
    VAR h, len, d, a, s, e, ty: INTEGER; ok: BOOLEAN;
  BEGIN
    ok := TRUE; h := Uefi.Pages(16, 4, -1); len := Uefi.MemoryMap(h, 16 * Page, d); a := h;
    WHILE a < h + len DO
      ty := SYSTEM.GET32(a);
      s := ASR(SYSTEM.GET32(a + 8), 12) MOD 100000H;   (* in pages, below 4 GB *)
      IF (SYSTEM.GET32(a + 28) # 0) OR (SYSTEM.GET32(a + 24) < 0) THEN e := 100000H ELSE e := s + SYSTEM.GET32(a + 24) END;
      IF (SYSTEM.GET32(a + 12) = 0) & (s < (upto + Page - 1) DIV Page) & (e > from DIV Page) THEN
        (* loader code/data (the Gate, its buffers), boot services code/data, conventional: all free after ExitBootServices *)
        IF ~((ty = 1) OR (ty = 2) OR (ty = 3) OR (ty = 4) OR (ty = 7)) THEN ok := FALSE END
      END;
      a := a + d
    END
    RETURN ok
  END FreeLater;

  (* ---------- the kernel ---------- *)

  PROCEDURE Start(i: INTEGER);
    VAR m, b, o, x, sum, hdr, load, lend, bss, entry, from, len, p, j, low, high, pitch, width, height, format, src, t: INTEGER;
      good, direct: BOOLEAN;
  BEGIN
    Uefi.Clear; Uefi.Color(7);
    S("Gate: "); S(title[i]); Ln; S("  kernel  "); S(path[i]); Ln; S("  cmdline "); S(cmdline[i]); Ln;
    m := Uefi.Size(path[i]); good := m > 0;
    IF ~good THEN Uefi.Color(12); S("  I can't find the kernel on the stick"); Ln
    ELSE
      b := Uefi.Pages(m DIV Page + 1, 4, -1);
      good := Uefi.Read(path[i], b, m) = m;
      IF ~good THEN Uefi.Color(12); S("  I can't read the kernel"); Ln END
    END;
    IF good THEN   (* the header: in the first 8 KB, aligned to 4 *)
      o := 0; good := FALSE;
      WHILE ~good & (o < 8192) & (o + 32 <= m) DO
        x := SYSTEM.GET32(b + o); sum := x + SYSTEM.GET32(b + o + 4) + SYSTEM.GET32(b + o + 8);
        IF (x = MbMagic) & (sum = 0) & ODD(SYSTEM.GET32(b + o + 4) DIV 10000H) THEN good := TRUE ELSE o := o + 4 END
      END;
      IF ~good THEN Uefi.Color(12); S("  the kernel has no Toor7 header"); Ln END
    END;
    IF good THEN
      hdr := SYSTEM.GET32(b + o + 12); load := SYSTEM.GET32(b + o + 16); lend := SYSTEM.GET32(b + o + 20);
      bss := SYSTEM.GET32(b + o + 24); entry := SYSTEM.GET32(b + o + 28);
      from := o - (hdr - load);   (* where the image starts in the file *)
      IF lend = 0 THEN len := m - from ELSE len := lend - load END;
      IF bss < load + len THEN bss := load + len END;
      S("  image "); H(load); S(" - "); H(load + len); S(", bss up to "); H(bss); S(", entry "); H(entry); Ln;
      good := (from >= 0) & (from + len <= m);
      IF ~good THEN Uefi.Color(12); S("  broken header"); Ln END
    END;
    IF good THEN
      direct := Uefi.PagesAt(load, (bss - load + Page - 1) DIV Page);
      IF ~direct & Uefi.PagesAt(load, (len + Page - 1) DIV Page) THEN
        direct := TRUE; Uefi.Color(14); S("  warning: the kernel bss is not all free in the UEFI map; I clear it anyway when leaving"); Ln;
        Uefi.Color(7); Occupied(load + len, bss)
      END;
      IF ~direct THEN
        (* 17.12.2026: some laptops keep 1 MB for the firmware's own boot services. That memory is free once the
           firmware is gone, so the kernel goes there later: the trampoline copies it after ExitBootServices. *)
        good := FreeLater(load, load + len);   (* the image must be; the bss is cleared anyway, as before *)
        IF ~good THEN Uefi.Color(12); S("  the memory at "); H(load); S(" is taken by the firmware for good:"); Ln; Uefi.Color(7); Occupied(load, load + len)
        ELSE
          src := 0; t := 0;
          WHILE (src = 0) & (t < 40) DO
            x := Uefi.Pages((len + Page - 1) DIV Page, 2, -1);
            IF (x # 0) & ((x + len <= load) OR (x >= bss)) THEN src := x END;   (* not where the kernel will be *)
            INC(t)
          END;
          good := src # 0;
          IF ~good THEN Uefi.Color(12); S("  no room for the kernel copy"); Ln
          ELSE
            j := 0; WHILE j < len DO SYSTEM.PUT8(src + j, SYSTEM.GET8(b + from + j)); INC(j) END;
            Uefi.CopyLater(src, load, len);
            Uefi.Color(14); S("  1 MB is still the firmware's: the kernel goes there when the firmware leaves"); Ln; Uefi.Color(7)
          END
        END
      END
    END;
    IF good THEN
      IF direct THEN j := 0; WHILE j < len DO SYSTEM.PUT8(load + j, SYSTEM.GET8(b + from + j)); INC(j) END END;
      (* the handover: one page below 1 MB (the kernel does not touch it), otherwise below 4 GB *)
      p := Uefi.Pages(1, 2, 0FFFFFH);
      IF p = 0 THEN p := Uefi.Pages(1, 2, -1) END;
      j := 0; WHILE j < Page DO SYSTEM.PUT32(p + j, 0); j := j + 4 END;
      j := 0; WHILE (cmdline[i][j] # 0X) & (j < 1023) DO SYSTEM.PUT8(p + 1024 + j, ORD(cmdline[i][j])); INC(j) END;
      Zone((bss + Page - 1) DIV Page);
      S("  free memory: "); N(zCount DIV 256); S(" MB from "); H(zPage * Page); Ln;
      low := 0; high := 0; pitch := 0; width := 0; height := 0; format := 0;
      IF Uefi.Screen(low, high, pitch, width, height, format) THEN
        S("  screen "); N(width); S(" x "); N(height); S(" at "); H(high); H(low); Ln
      ELSE Uefi.Color(14); S("  no graphics screen (GOP)"); Ln
      END;
      (* the handover record: 0 magic, 4 version, 8 command line, 12 first free page, 16 how many,
         24 screen (64 bits), 32 bytes per row, 36 width, 40 height, 44 format (0 RGBx, 1 BGRx) *)
      SYSTEM.PUT32(p, Magic); SYSTEM.PUT32(p + 4, 1);
      SYSTEM.PUT32(p + 8, p + 1024);
      SYSTEM.PUT32(p + 12, zPage); SYSTEM.PUT32(p + 16, zCount);
      SYSTEM.PUT32(p + 24, low); SYSTEM.PUT32(p + 28, high);
      SYSTEM.PUT32(p + 32, pitch); SYSTEM.PUT32(p + 36, width); SYSTEM.PUT32(p + 40, height); SYSTEM.PUT32(p + 44, format);
      Uefi.Color(10); S("  jumping into Toor7"); Ln;
      Uefi.Leave(entry, p, load + len, bss)
    END;
    Uefi.Color(7); S("  press a key"); Ln;
    WHILE Uefi.Key() = -1 DO Uefi.Stall(10000) END
  END Start;

  (* ---------- installing on the disk ---------- *)

  PROCEDURE Install;
    VAR m, b, o, off, dl, k, t: INTEGER; name: Name; ok: BOOLEAN;
  BEGIN
    Uefi.Clear; Uefi.Color(7);
    S("Installing Toor7 Gate on the disk, next to "); S(otherTitle); S(" (deleting nothing)"); Ln;
    On(stick); m := Uefi.Size("\EFI\BOOT\BOOTX64.EFI"); ok := m > 0;
    IF ok THEN b := Uefi.Pages(m DIV Page + 1, 4, -1); ok := Uefi.Read("\EFI\BOOT\BOOTX64.EFI", b, m) = m END;
    IF ~ok THEN message := "I can't read the Gate from the stick"
    ELSE
      On(other);
      ok := Uefi.Write("\EFI\TOOR7\GATE.EFI", b, m);
      IF ~ok THEN message := "I can't write to the disk boot partition"
      ELSE
        S("  wrote \EFI\TOOR7\GATE.EFI ("); N(m); S(" bytes)"); Ln;
        o := Uefi.Pages(1, 4, -1); t := Uefi.Pages(1, 4, -1);
        SYSTEM.PUT32(o, 1);                    (* LOAD_OPTION_ACTIVE *)
        off := 6 + PutDesc(o + 6, "Toor7 Gate");
        dl := Uefi.Path("\EFI\TOOR7\GATE.EFI", o + off);
        SYSTEM.PUT16(o + 4, dl);
        k := Installed();
        IF k < 0 THEN   (* a free number *)
          k := 0; BootName(k, name);
          WHILE (k < 0FFFFH) & (Uefi.GetVar(name, t, 4096) >= 0) DO INC(k); BootName(k, name) END
        END;
        BootName(k, name);
        ok := (dl > 0) & Uefi.SetVar(name, o, off + dl);
        IF ok THEN ok := SetOrder(k, TRUE) END;
        IF ok THEN S("  "); S(name); S(": Toor7 Gate, first in the boot list"); Ln; message := "installed. The Gate menu also starts ";
          k := 0; WHILE message[k] # 0X DO INC(k) END;
          m := 0; WHILE otherTitle[m] # 0X DO message[k] := otherTitle[m]; INC(k); INC(m) END; message[k] := 0X
        ELSE message := "I can't write to the firmware boot list"
        END
      END
    END
  END Install;

  PROCEDURE Uninstall;
    VAR k: INTEGER; name: Name; ok: BOOLEAN;
  BEGIN
    k := Installed();
    IF k >= 0 THEN
      BootName(k, name);
      ok := SetOrder(k, FALSE) & Uefi.SetVar(name, 0, 0);
      IF ok THEN message := "removed from the boot list (the folder \EFI\TOOR7 stays, it does no harm)"
      ELSE message := "I could not remove it from the boot list"
      END
    END
  END Uninstall;

BEGIN
  message := ""; tb1 := 0;
  FindVolumes(FALSE);
  WHILE TRUE DO
    r := Choose();
    IF r = -3 THEN Install; inst := Installed()
    ELSIF r = -4 THEN Uninstall; inst := Installed()
    ELSIF r = -2 THEN
      On(other); IF ~Uefi.Launch(otherPath) THEN message := "it did not start"; On(stick) END
    ELSIF r = -1 THEN
      On(stick); IF ~Uefi.Launch("\EFI\BOOT\LIMINE.EFI") THEN message := "Limine did not start" END
    ELSE On(stick); Start(r)
    END;
    timeout := -1
  END
END Gate1e.
