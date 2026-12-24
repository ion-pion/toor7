MODULE Gate1h;  (* Toor7 Gate 1e (English edition of Poarta 2): our own UEFI boot loader, in place of Limine.
     Like BootLoad in Project Oberon: read the kernel, put it in its place and jump into it. No ELF, no GRUB, no C.
     Everything that belongs to UEFI is in uefi4.s (module Uefi); here is only the logic.
     The handover to the kernel is a small record (see Leave below), not the multiboot structure.
     It can install itself on the laptop disk, next to the system already there (Fedora, Windows ...),
     without deleting anything: one folder \EFI\TOOR7 and one entry in the firmware boot list.
     Pion & Claude, 15.12.2026
     1c (22.12.2026): without limine.conf the Gate makes the menu itself, from the kernels it finds on the stick;
     a stick plugged in later is seen on its own; R wakes all the drives and looks again.
     1d: the menu made by the Gate also has the hlt test of Toor7-87 (see Sched1.Idle in the kernel).
     1e: leaves out 86 and 87, which freeze on AMD processors.
     1f (23.12.2026, Toor7-91): THE INSTALLER. Pion: "I would need an installer too". The row "Install Toor7 on the disk" copies
     the whole Toor7 of the stick into one new folder of the disk's boot partition, \TOOR7, next to the other system, compares
     every file with the stick, then puts itself first in the boot list. Nothing is repartitioned, nothing of the other system
     is written or deleted. After that Toor7 starts without the stick (the kernel gets the word "disk").
     The same row on a newer stick brings the disk up to date; the user's own files stay. D takes it all out again.
     1g (24.12.2026, Toor7-96): THE SCREEN. On the laptop Toor7 ran in the mode the firmware had left, 800 x 600 stretched over a panel of
     1366 x 768. Now the Gate asks the screen for its own size (EDID) and sets that mode just before the kernel starts. M in the menu
     chooses another one (fewer points = more frames a second); the choice is kept in SCREEN.TXT, next to limine.conf.
     1h (24.12.2026, Toor7-97): the pages are drawn, gold on dark violet, as Byz7 (Pen1), with the letters of the Oberon. *)
  IMPORT SYSTEM, Uefi, Pen1;

  CONST
    MaxE = 16;            (* menu entries *)
    Magic = 50373750H;    (* "P77P": the kernel knows it came through the Gate *)
    MbMagic = 1BADB002H;  (* the header inside the kernel (the same one Limine read) *)
    Page = 4096;
    MaxPx = 2304000;      (* 1920 x 1200: the largest picture Pixipogo can hold *)

  TYPE
    Name = ARRAY 128 OF CHAR;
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
    otherPath, otherTitle, otherName: Name;
    base: Name;                       (* where Toor7 is on its volume: "" on the stick, "\TOOR7" on the disk *)
    plug, target: INTEGER;            (* a stick with Toor7 besides the one we show; the disk volume to install on; -2 = none *)
    there: BOOLEAN;                   (* Toor7 is already on the target *)
    b1, b2, nfile, nkb, nskip, nbad: INTEGER; bad: Line;   (* the installer: buffers, files and KB copied, skipped, failed *)
    fromDisk: BOOLEAN;                (* the Gate started from the disk, not from the stick *)
    kind, arg: ARRAY MaxE + 4 OF INTEGER;  (* menu rows: 0 Toor7 (arg = entry), 1 the other system, 2 Limine, 3 the stick's own Gate, 4 install *)
    nr: INTEGER;
    message: Line;
    mw, mh, mi: ARRAY 64 OF INTEGER; nm: INTEGER;   (* the screen modes, the smallest first: width, height, number *)
    pick, kept, now: INTEGER;         (* which one was chosen, -1 = automatic; the one in SCREEN.TXT; the one of the firmware *)
    inst, tb1, tb2, tb3: INTEGER;     (* our entry in the boot list (-1: none); 4 KB buffers *)

  (* ---------- writing on the screen ---------- *)

  PROCEDURE S(t: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(t)) & (t[i] # 0X) DO Pen1.Char(ORD(t[i])); INC(i) END
  END S;

  PROCEDURE Ln; BEGIN Pen1.Char(10) END Ln;

  PROCEDURE N(x: INTEGER);
    VAR c: ARRAY 12 OF CHAR; i: INTEGER;
  BEGIN
    IF x < 0 THEN Pen1.Char(ORD("-")); x := -x END;
    i := 0; REPEAT c[i] := CHR(ORD("0") + x MOD 10); x := x DIV 10; INC(i) UNTIL x = 0;
    WHILE i > 0 DO DEC(i); Pen1.Char(ORD(c[i])) END
  END N;

  PROCEDURE H(x: INTEGER);   (* hex, 8 digits *)
    VAR i, d: INTEGER;
  BEGIN
    i := 28;
    WHILE i >= 0 DO
      d := ASR(x, i) MOD 16;
      IF d < 10 THEN Pen1.Char(ORD("0") + d) ELSE Pen1.Char(ORD("A") + d - 10) END;
      i := i - 4
    END
  END H;

  PROCEDURE Set(a: ARRAY OF CHAR; VAR b: ARRAY OF CHAR);   (* b := a *)
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(a)) & (i < LEN(b) - 1) & (a[i] # 0X) DO b[i] := a[i]; INC(i) END; b[i] := 0X
  END Set;

  PROCEDURE Add(VAR a: ARRAY OF CHAR; b: ARRAY OF CHAR);   (* a := a + b *)
    VAR i, k: INTEGER;
  BEGIN k := 0; WHILE a[k] # 0X DO INC(k) END; i := 0; WHILE (i < LEN(b)) & (b[i] # 0X) & (k < LEN(a) - 1) DO a[k] := b[i]; INC(i); INC(k) END; a[k] := 0X
  END Add;

  PROCEDURE Length(s: ARRAY OF CHAR): INTEGER;
    VAR n: INTEGER;
  BEGIN n := 0; WHILE (n < LEN(s)) & (s[n] # 0X) DO INC(n) END
    RETURN n
  END Length;

  PROCEDURE Has(name: ARRAY OF CHAR): BOOLEAN;   (* is there base + name? *)
    VAR p: Line;
  BEGIN Set(base, p); Add(p, name)
    RETURN Uefi.Size(p) > 0
  END Has;

  (* ---------- the screen ---------- *)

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
    pick := -1; kept := -1; Set(base, p); Add(p, "\SCREEN.TXT"); m := Uefi.Size(p);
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
        SYSTEM.PUT8(b + k, 10); INC(k); Set(base, p); Add(p, "\SCREEN.TXT"); ok := Uefi.Write(p, b, k); IF ok THEN kept := pick END; Uefi.Free(b, 1)
      END
    END
  END KeepScreen;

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

  PROCEDURE FilePath(from: INTEGER; VAR d: ARRAY OF CHAR);   (* "boot():/X" or "boot:///X" -> base + "\X" *)
    VAR i, j: INTEGER; c: CHAR;
  BEGIN
    i := from;
    WHILE (line[i] # 0X) & (line[i] # ":") DO INC(i) END;
    IF line[i] = ":" THEN INC(i) ELSE i := from END;   (* without "boot():" it is already a path *)
    WHILE line[i] = "/" DO INC(i) END;
    Set(base, d); j := Length(base); d[j] := "\"; INC(j);
    WHILE (line[i] # 0X) & (j < LEN(d) - 1) DO
      c := line[i]; IF c = "/" THEN c := "\" END;
      d[j] := c; INC(i); INC(j)
    END;
    d[j] := 0X
  END FilePath;

  PROCEDURE HasConf(): BOOLEAN;
  BEGIN RETURN Has("\limine.conf") OR (base[0] = 0X) & Has("\boot\limine\limine.conf")
  END HasConf;

  PROCEDURE Kernel(v: INTEGER; VAR p: ARRAY OF CHAR): BOOLEAN;   (* is there a \Toor7-v.elf? its path in p *)
    VAR k: INTEGER;
  BEGIN
    Set(base, p); k := Length(base); Add(p, "\Toor7-00.elf"); p[k + 7] := CHR(ORD("0") + v DIV 10); p[k + 8] := CHR(ORD("0") + v MOD 10)
    RETURN Uefi.Size(p) > 0
  END Kernel;

  PROCEDURE HasKernel(): BOOLEAN;
    VAR v: INTEGER; p: Name;
  BEGIN v := 99; WHILE (v >= 77) & ~Kernel(v, p) DO DEC(v) END
    RETURN v >= 77
  END HasKernel;

  PROCEDURE Entry(p, what, cmd: ARRAY OF CHAR);   (* one more row: "Toor7-86 Pixipogo" *)
    VAR i, j, k: INTEGER;
  BEGIN
    IF n < MaxE THEN
      Set(p, path[n]); Set(cmd, cmdline[n]); k := Length(base) + 1;
      i := 0; WHILE p[i + k] # "." DO title[n][i] := p[i + k]; INC(i) END;
      j := 0; WHILE what[j] # 0X DO title[n][i] := what[j]; INC(i); INC(j) END; title[n][i] := 0X;
      INC(n)
    END
  END Entry;

  PROCEDURE MakeMenu;   (* no limine.conf (the stick was not written to the end): the rows from what is there, the newest last *)
    VAR v, top: INTEGER; p, own, cmd: Name; pix, sh: BOOLEAN;
  BEGIN
    pix := Has("\PIXIPOGO\PIXIPOGO.ELF"); sh := Has("\PIXIPOGO\SHELL.ELF");
    top := 99; WHILE (top >= 77) & ~Kernel(top, p) DO DEC(top) END;
    FOR v := 77 TO top DO
      IF (v # 86) & (v # 87) & Kernel(v, p) THEN   (* these freeze on the laptop *)
        IF v = top THEN
          IF v >= 87 THEN Entry(p, " hlt test (the processor sleeps)", "cubenet tz=+2 hlt") END;
          Entry(p, " Init3", "cubenet tz=+2");
          IF sh THEN Entry(p, " shell (keyboard)", "cubenet tz=+2 init=SHELL.ELF") END
        END;
        own := "\PIXIPOGO\PIXI00.ELF"; own[14] := CHR(ORD("0") + v DIV 10); own[15] := CHR(ORD("0") + v MOD 10);
        IF (v # top) & Has(own) THEN   (* an older kernel with its own Pixipogo *)
          cmd := "cubenet tz=+2 init=PIXI00.ELF"; cmd[23] := own[14]; cmd[24] := own[15]; Entry(p, " Pixipogo", cmd)
        ELSIF pix & (v > 77) THEN Entry(p, " Pixipogo", "cubenet tz=+2 init=PIXIPOGO.ELF")   (* 77 is started as in the package: Init3 *)
        ELSIF v # top THEN Entry(p, " Init3", "cubenet tz=+2")
        END
      END
    END
  END MakeMenu;

  PROCEDURE Version(p: ARRAY OF CHAR): INTEGER;   (* "...\Toor7-89.elf" -> 89; without a number (Toor7.elf, Toor7-old.elf) 99 *)
    VAR k, v: INTEGER;
  BEGIN k := Length(p) - 6; v := 99;
    IF k > 0 THEN IF (p[k - 1] = "-") & (p[k] >= "0") & (p[k] <= "9") & (p[k + 1] >= "0") & (p[k + 1] <= "9") THEN v := (ORD(p[k]) - 48) * 10 + ORD(p[k + 1]) - 48 END END
    RETURN v
  END Version;

  PROCEDURE OnlyDisk;   (* on the disk: the kernels before 91 cannot read it, their rows go away *)
    VAR i, k, c: INTEGER;
  BEGIN k := 0; c := -1;
    FOR i := 0 TO n - 1 DO
      IF Version(path[i]) >= 91 THEN IF i = chosen THEN c := k END; title[k] := title[i]; path[k] := path[i]; cmdline[k] := cmdline[i]; INC(k) END
    END;
    n := k; chosen := c; IF c < 0 THEN dflt := FALSE END   (* the default row went away: the newest one is the default *)
  END OnlyDisk;

  PROCEDURE ReadConf;
    VAR m, r, k: INTEGER; p: Line;
  BEGIN
    n := 0; chosen := 0; timeout := 5; dflt := FALSE; made := FALSE;
    Set(base, p); Add(p, "\limine.conf"); m := Uefi.Size(p);
    IF (m <= 0) & (base[0] = 0X) THEN p := "\boot\limine\limine.conf"; m := Uefi.Size(p) END;
    IF m > 0 THEN
      conf := Uefi.Pages(m DIV Page + 1, 4, -1);
      confLen := Uefi.Read(p, conf, m);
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
    IF base[0] # 0X THEN OnlyDisk END;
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
    IF (other = -2) & (Uefi.Size(p) > 0) THEN other := v; Set(p, otherPath); Set(t, otherName) END
  END Look;

  PROCEDURE Scan;   (* go through the volumes the firmware shows now *)
    VAR i, disk: INTEGER;
  BEGIN
    nv := Uefi.Look(); stick := -2; other := -2; plug := -2; disk := -2; target := -2; there := FALSE; base := "";
    On(-1);
    IF HasConf() OR HasKernel() THEN stick := -1
    ELSE base := "\TOOR7"; IF HasConf() OR HasKernel() THEN stick := -1 ELSE base := "" END
    END;
    fromDisk := ((stick # -1) OR (base[0] # 0X)) & (Uefi.Size("\EFI\TOOR7\GATE.EFI") > 0);   (* where Install puts it *)
    FOR i := 0 TO nv - 1 DO
      IF Uefi.Volume(i) THEN
        IF ~Uefi.Own(i) THEN
          Set(base, otherTitle); base := "";
          IF (plug = -2) & (HasConf() OR HasKernel()) THEN plug := i END;
          base := "\TOOR7"; IF (disk = -2) & (HasConf() OR HasKernel()) THEN disk := i END;
          Set(otherTitle, base)
        END;
        Look("\EFI\fedora\shimx64.efi", "Fedora", i);
        Look("\EFI\fedora\grubx64.efi", "Fedora", i);
        Look("\EFI\Microsoft\Boot\bootmgfw.efi", "Windows", i);
        Look("\EFI\ubuntu\shimx64.efi", "Ubuntu", i);
        Look("\EFI\debian\shimx64.efi", "Debian", i)
      END
    END;
    IF stick = -2 THEN IF plug # -2 THEN stick := plug; plug := -2; base := "" ELSIF disk # -2 THEN stick := disk; base := "\TOOR7" END END;
    IF (stick # -2) & (base[0] = 0X) THEN   (* we have a stick in hand: where could it be installed? *)
      IF disk # -2 THEN target := disk; there := TRUE ELSE target := other END
    ELSIF fromDisk THEN target := -1; there := base[0] # 0X
    END
  END Scan;

  PROCEDURE FindVolumes(wake: BOOLEAN);   (* wake: start the drivers of all devices first; without a stick we do it anyway *)
  BEGIN
    IF tb1 = 0 THEN tb1 := Uefi.Pages(1, 4, -1); tb2 := Uefi.Pages(1, 4, -1); tb3 := Uefi.Pages(1, 4, -1) END;
    inst := Installed();
    IF ~wake THEN Scan END;
    IF wake OR (stick = -2) OR (target = -2) THEN   (* no Toor7, or no disk where it could go: a firmware in a hurry wakes only the drive it starts from *)
      Pen1.Clear; Pen1.Color(7); IF stick = -2 THEN S("  Looking for the Toor7 stick ...") ELSE S("  Looking for the disk ...") END; Ln;
      Uefi.Wake; Scan
    END;
    lim := FALSE; made := FALSE; n := 0; chosen := 0; timeout := 5;
    Set(otherName, otherTitle);
    IF stick # -2 THEN On(stick); ReadScreen; ReadConf; lim := ~made & (base[0] = 0X) & (Uefi.Size("\EFI\BOOT\LIMINE.EFI") > 0) END
  END FindVolumes;

  (* ---------- the menu ---------- *)

  PROCEDURE Rows;
    VAR i: INTEGER;
  BEGIN
    nr := 0;
    FOR i := n - 1 TO 0 BY -1 DO kind[nr] := 0; arg[nr] := i; INC(nr) END;
    IF other # -2 THEN kind[nr] := 1; INC(nr) END;
    IF plug # -2 THEN kind[nr] := 3; INC(nr) END;
    IF (base[0] = 0X) & (stick # -2) & (target # -2) THEN kind[nr] := 4; INC(nr) END;
    IF lim THEN kind[nr] := 2; INC(nr) END
  END Rows;

  PROCEDURE Menu(sel, sec: INTEGER);
    VAR j: INTEGER;
  BEGIN
    Pen1.Begin; IF fromDisk THEN Pen1.Head("Toor7", "Gate 1h, from the disk") ELSE Pen1.Head("Toor7", "Gate 1h - Oberon and assembly") END; Ln;
    IF stick = -2 THEN
      IF fromDisk THEN S("    (I can't see the Toor7 stick. Plug it in: I am looking for it)")
      ELSE S("    (there is no Toor7 on this stick. Write it again with Stick 9)")
      END; Ln
    ELSIF made THEN S("    (the stick has no limine.conf: I made this menu from what I found)"); Ln
    END;
    FOR j := 0 TO nr - 1 DO
      Pen1.Color(7); S("  "); IF j = sel THEN Pen1.Color(16) END; S("  ");
      IF kind[j] = 0 THEN N(j + 1); S("  "); S(title[arg[j]])
      ELSIF kind[j] = 1 THEN S("S  "); S(otherTitle); S(" (from disk)")
      ELSIF kind[j] = 3 THEN S("T  the Toor7 stick (its own menu; a newer Toor7 installs itself from there)")
      ELSIF kind[j] = 4 THEN S("I  ");
        IF there THEN S("Bring the Toor7 on the disk up to date from this stick")
        ELSE S("Install Toor7 on the disk"); IF target = other THEN S(", next to "); S(otherTitle) END; S(" (deletes nothing)")
        END
      ELSE S("L  Limine (fallback)")
      END;
      IF j = sel THEN Pen1.To(Pen1.Cols() - 2) END; Pen1.Color(7); Ln
    END;
    Ln; Pen1.Color(8); S("    Up/Down and Enter, or a digit.");
    IF sec >= 0 THEN S(" Starting on my own in "); N(sec); S(" s.") END;
    Ln;
    IF (stick = -2) OR (other = -2) THEN S("    R = wake all the drives and look again"); Ln END;
    IF (nm > 1) & (n > 0) THEN
      S("    M = the screen: "); j := Mode(); N(mw[j]); S(" x "); N(mh[j]); IF pick < 0 THEN S(", automatic") ELSE S(", chosen") END;
      IF (now >= 0) & (now # j) THEN S("  (the firmware's: "); N(mw[now]); S(" x "); N(mh[now]); S(")") END; Ln
    END;
    IF there OR (inst >= 0) THEN S("    D = take Toor7 off the disk again"); Ln END;
    Pen1.Color(7); IF message[0] # 0X THEN Ln; Pen1.Color(11); S("    "); S(message); Ln END;
    Pen1.Color(7); Pen1.Flush
  END Menu;

  PROCEDURE Choose(): INTEGER;   (* the Toor7 entry, -1 Limine, -2 the other system, -3 install, -4 uninstall, -5 the stick's Gate *)
    VAR sel, sec, t, k, res, j: INTEGER; done: BOOLEAN;
  BEGIN
    Rows;
    sel := chosen; IF (n = 0) & (other # -2) THEN sel := 0 END;
    IF sel >= nr THEN sel := 0 END;
    sec := timeout; IF nr = 0 THEN sec := -1 END; done := FALSE; res := 0;
    Menu(sel, sec);
    k := 0;
    WHILE ~done DO
      t := Pen1.Key();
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
        ELSIF ((t = ORD("M")) OR (t = ORD("m"))) & (nm > 1) THEN   (* automatic, the largest, ... the smallest, automatic *)
          IF pick < 0 THEN pick := nm - 1 ELSE DEC(pick) END; Menu(sel, sec)
        ELSIF (t = 13) OR (t = 10) OR (t = 32) THEN done := nr > 0
        ELSIF (t >= ORD("1")) & (t <= ORD("9")) & (t - ORD("1") < n) THEN sel := t - ORD("1"); done := TRUE
        ELSIF ((t = ORD("L")) OR (t = ORD("l"))) & lim THEN sel := nr - 1; done := TRUE
        ELSIF ((t = ORD("S")) OR (t = ORD("s"))) & (other # -2) THEN sel := n; done := TRUE
        ELSIF ((t = ORD("I")) OR (t = ORD("i"))) & (base[0] = 0X) & (stick # -2) & (target # -2) THEN res := -3; done := TRUE
        ELSIF ((t = ORD("T")) OR (t = ORD("t"))) & (plug # -2) THEN res := -5; done := TRUE
        ELSIF ((t = ORD("D")) OR (t = ORD("d"))) & (there OR (inst >= 0)) THEN res := -4; done := TRUE
        ELSE Menu(sel, sec)
        END
      END
    END;
    chosen := sel;
    IF res = 0 THEN
      j := -2;
      IF nr > 0 THEN IF kind[sel] = 0 THEN j := arg[sel] ELSIF kind[sel] = 2 THEN j := -1 ELSIF kind[sel] = 3 THEN j := -5 ELSIF kind[sel] = 4 THEN j := -3 END END;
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
    Pen1.Clear; Pen1.Color(7);
    S("Gate: "); S(title[i]); Ln; S("  kernel  "); S(path[i]); Ln; S("  cmdline "); S(cmdline[i]); IF base[0] # 0X THEN S(" disk") END; Ln;
    m := Uefi.Size(path[i]); good := m > 0;
    IF ~good THEN Pen1.Color(12); S("  I can't find the kernel"); Ln
    ELSE
      b := Uefi.Pages(m DIV Page + 1, 4, -1);
      good := Uefi.Read(path[i], b, m) = m;
      IF ~good THEN Pen1.Color(12); S("  I can't read the kernel"); Ln END
    END;
    IF good THEN   (* the header: in the first 8 KB, aligned to 4 *)
      o := 0; good := FALSE;
      WHILE ~good & (o < 8192) & (o + 32 <= m) DO
        x := SYSTEM.GET32(b + o); sum := x + SYSTEM.GET32(b + o + 4) + SYSTEM.GET32(b + o + 8);
        IF (x = MbMagic) & (sum = 0) & ODD(SYSTEM.GET32(b + o + 4) DIV 10000H) THEN good := TRUE ELSE o := o + 4 END
      END;
      IF ~good THEN Pen1.Color(12); S("  the kernel has no Toor7 header"); Ln END
    END;
    IF good THEN
      hdr := SYSTEM.GET32(b + o + 12); load := SYSTEM.GET32(b + o + 16); lend := SYSTEM.GET32(b + o + 20);
      bss := SYSTEM.GET32(b + o + 24); entry := SYSTEM.GET32(b + o + 28);
      from := o - (hdr - load);   (* where the image starts in the file *)
      IF lend = 0 THEN len := m - from ELSE len := lend - load END;
      IF bss < load + len THEN bss := load + len END;
      S("  image "); H(load); S(" - "); H(load + len); S(", bss up to "); H(bss); S(", entry "); H(entry); Ln;
      good := (from >= 0) & (from + len <= m);
      IF ~good THEN Pen1.Color(12); S("  broken header"); Ln END
    END;
    IF good THEN
      direct := Uefi.PagesAt(load, (bss - load + Page - 1) DIV Page);
      IF ~direct & Uefi.PagesAt(load, (len + Page - 1) DIV Page) THEN
        direct := TRUE; Pen1.Color(14); S("  warning: the kernel bss is not all free in the UEFI map; I clear it anyway when leaving"); Ln;
        Pen1.Color(7); Occupied(load + len, bss)
      END;
      IF ~direct THEN
        (* 17.12.2026: some laptops keep 1 MB for the firmware's own boot services. That memory is free once the
           firmware is gone, so the kernel goes there later: the trampoline copies it after ExitBootServices. *)
        good := FreeLater(load, load + len);   (* the image must be; the bss is cleared anyway, as before *)
        IF ~good THEN Pen1.Color(12); S("  the memory at "); H(load); S(" is taken by the firmware for good:"); Ln; Pen1.Color(7); Occupied(load, load + len)
        ELSE
          src := 0; t := 0;
          WHILE (src = 0) & (t < 40) DO
            x := Uefi.Pages((len + Page - 1) DIV Page, 2, -1);
            IF (x # 0) & ((x + len <= load) OR (x >= bss)) THEN src := x END;   (* not where the kernel will be *)
            INC(t)
          END;
          good := src # 0;
          IF ~good THEN Pen1.Color(12); S("  no room for the kernel copy"); Ln
          ELSE
            j := 0; WHILE j < len DO SYSTEM.PUT8(src + j, SYSTEM.GET8(b + from + j)); INC(j) END;
            Uefi.CopyLater(src, load, len);
            Pen1.Color(14); S("  1 MB is still the firmware's: the kernel goes there when the firmware leaves"); Ln; Pen1.Color(7)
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
      IF base[0] # 0X THEN Add(cmdline[i], " disk") END;   (* the kernel looks for its files on the disk, in \TOOR7 *)
      j := 0; WHILE (cmdline[i][j] # 0X) & (j < 1023) DO SYSTEM.PUT8(p + 1024 + j, ORD(cmdline[i][j])); INC(j) END;
      KeepScreen; j := Mode();   (* the screen: before the look at the memory, the firmware may take some for the new mode *)
      IF j >= 0 THEN IF mi[j] # Uefi.Mode() THEN IF Uefi.SetMode(mi[j]) THEN Pen1.Leave ELSE S("  the firmware refuses this screen mode"); Ln END END END;
      Zone((bss + Page - 1) DIV Page);
      S("  free memory: "); N(zCount DIV 256); S(" MB from "); H(zPage * Page); Ln;
      low := 0; high := 0; pitch := 0; width := 0; height := 0; format := 0;
      IF Uefi.Screen(low, high, pitch, width, height, format) THEN
        S("  screen "); N(width); S(" x "); N(height); S(" at "); H(high); H(low); Ln
      ELSE Pen1.Color(14); S("  no graphics screen (GOP)"); Ln
      END;
      (* the handover record: 0 magic, 4 version, 8 command line, 12 first free page, 16 how many,
         24 screen (64 bits), 32 bytes per row, 36 width, 40 height, 44 format (0 RGBx, 1 BGRx) *)
      SYSTEM.PUT32(p, Magic); SYSTEM.PUT32(p + 4, 1);
      SYSTEM.PUT32(p + 8, p + 1024);
      SYSTEM.PUT32(p + 12, zPage); SYSTEM.PUT32(p + 16, zCount);
      SYSTEM.PUT32(p + 24, low); SYSTEM.PUT32(p + 28, high);
      SYSTEM.PUT32(p + 32, pitch); SYSTEM.PUT32(p + 36, width); SYSTEM.PUT32(p + 40, height); SYSTEM.PUT32(p + 44, format);
      Pen1.Color(10); S("  jumping into Toor7"); Ln;
      Uefi.Leave(entry, p, load + len, bss)
    END;
    Pen1.Color(7); S("  press a key"); Ln;
    WHILE Pen1.Key() = -1 DO Uefi.Stall(10000) END
  END Start;

  (* ---------- installing on the disk ---------- *)

  PROCEDURE Is(s: ARRAY OF CHAR; at: INTEGER; w: ARRAY OF CHAR): BOOLEAN;   (* s from at on = w? (large and small letters the same) *)
    VAR i: INTEGER; a, b: CHAR;
  BEGIN i := 0;
    REPEAT a := s[at + i]; b := w[i]; IF (a >= "a") & (a <= "z") THEN a := CHR(ORD(a) - 32) END; IF (b >= "a") & (b <= "z") THEN b := CHR(ORD(b) - 32) END; INC(i)
    UNTIL (a # b) OR (a = 0X) OR (at + i >= LEN(s)) OR (i >= LEN(w))
    RETURN a = b
  END Is;

  PROCEDURE Ends(s, w: ARRAY OF CHAR): BOOLEAN;
    VAR n, m: INTEGER;
  BEGIN n := Length(s); m := Length(w)
    RETURN (n >= m) & Is(s, n - m, w)
  END Ends;

  PROCEDURE Ours2(p: ARRAY OF CHAR): BOOLEAN;   (* a file that belongs to Toor7 itself: a new version takes its place. The others are the user's: they stay *)
  BEGIN RETURN Ends(p, ".ELF") OR Ends(p, ".Mod") & (p[Length(p) - 3] = "M") OR Ends(p, ".SH") OR Ends(p, ".BIN") OR Ends(p, ".SYM") OR Ends(p, "\limine.conf")
      OR Ends(p, "\PLIST.TXT") OR Ends(p, "\PLL.TXT") OR Ends(p, "\SCREEN.TXT") OR Is(p, 0, "\VERSIONS")
  END Ours2;

  PROCEDURE NameOf(e: INTEGER; VAR s: ARRAY OF CHAR);   (* the name in entry e: UTF-16 -> UTF-8 *)
    VAR i, k, c: INTEGER;
  BEGIN i := 0; k := 0; c := SYSTEM.GET16(e + 80);
    WHILE (c # 0) & (k < LEN(s) - 4) DO
      IF c < 80H THEN s[k] := CHR(c); INC(k)
      ELSIF c < 800H THEN s[k] := CHR(0C0H + c DIV 40H); s[k + 1] := CHR(80H + c MOD 40H); k := k + 2
      ELSE s[k] := CHR(0E0H + c DIV 1000H); s[k + 1] := CHR(80H + c DIV 40H MOD 40H); s[k + 2] := CHR(80H + c MOD 40H); k := k + 3
      END;
      INC(i); c := SYSTEM.GET16(e + 80 + 2 * i)
    END;
    s[k] := 0X
  END NameOf;

  PROCEDURE Fail(p, why: ARRAY OF CHAR);
  BEGIN IF nbad = 0 THEN Set(p, bad); Add(bad, why) END; INC(nbad)
  END Fail;

  PROCEDURE CopyFile(p: ARRAY OF CHAR; size: INTEGER);   (* \X of the stick -> \TOOR7\X of the disk, then read back and compared *)
    VAR q: Line; a, b, pages, i, old: INTEGER; ok: BOOLEAN;
  BEGIN
    q := "\TOOR7"; Add(q, p); On(target); old := Uefi.Size(q);
    IF (old >= 0) & ~Ours2(p) THEN INC(nskip)
    ELSIF Uefi.Room() * 1024 < size DIV 1024 + 61440 THEN INC(nskip); IF Ours2(p) THEN Fail(p, " (no room)") END
    ELSE
      pages := size DIV Page + 1; a := Uefi.Pages(pages, 4, -1); b := 0; IF a # 0 THEN b := Uefi.Pages(pages, 4, -1) END;
      IF b = 0 THEN Fail(p, " (no memory)")
      ELSE
        On(stick); ok := (Uefi.Read(p, a, size) = size) OR (size = 0);
        IF ~ok THEN Fail(p, " (I can't read it from the stick)")
        ELSE
          On(target); ok := Uefi.Write(q, a, size);
          IF ok & (size > 0) THEN
            ok := (Uefi.Size(q) = size) & (Uefi.Read(q, b, size) = size); i := 0;
            WHILE ok & (i + 4 <= size) DO ok := SYSTEM.GET32(a + i) = SYSTEM.GET32(b + i); i := i + 4 END;
            WHILE ok & (i < size) DO ok := SYSTEM.GET8(a + i) = SYSTEM.GET8(b + i); INC(i) END
          END;
          IF ok THEN INC(nfile); nkb := nkb + (size + 1023) DIV 1024; IF nfile MOD 4 = 0 THEN S(".") END ELSE Fail(p, " (I can't write it to the disk)") END
        END
      END;
      IF b # 0 THEN Uefi.Free(b, pages) END; IF a # 0 THEN Uefi.Free(a, pages) END
    END
  END CopyFile;

  PROCEDURE Folder(d: ARRAY OF CHAR; depth: INTEGER; count: BOOLEAN);   (* the files of folder d of the stick; count: only how much they are *)
    VAR a, e, n, size: INTEGER; p: Line; nm: Name;
  BEGIN
    a := Uefi.Pages(128, 4, -1);
    IF a # 0 THEN
      On(stick); IF d[0] = 0X THEN n := Uefi.List("\", a, 128 * Page) ELSE n := Uefi.List(d, a, 128 * Page) END;
      e := a;
      WHILE (n > 0) & (e < a + n) DO
        NameOf(e, nm); size := SYSTEM.GET32(e + 8);
        IF nm[0] # "." THEN
          Set(d, p); Add(p, "\"); Add(p, nm);
          IF ODD(SYSTEM.GET32(e + 72) DIV 16) THEN
            IF (depth > 0) & ~((depth = 2) & (Is(nm, 0, "NEW") OR Is(nm, 0, "OLD"))) THEN Folder(p, depth - 1, count) END
          ELSIF (SYSTEM.GET32(e + 12) = 0) & (size >= 0) & ~Is(nm, 0, "KERNEL.NEW") & ~Is(nm, 0, "origin.txt") & ~Is(nm, 0, "limine-before.conf")
            & ((d[0] # 0X) OR (Version(p) >= 91)) & ~(Is(d, 0, "\PIXIPOGO") & Is(nm, 0, "PIXI89.ELF")) THEN   (* what cannot run from the disk stays on the stick *)
            IF count THEN INC(nfile); nkb := nkb + (size + 1023) DIV 1024 ELSIF nbad = 0 THEN CopyFile(p, size) END
          END
        END;
        e := e + SYSTEM.GET32(e)
      END;
      Uefi.Free(a, 128)
    END
  END Folder;

  PROCEDURE All(count: BOOLEAN);
  BEGIN
    nfile := 0; nkb := 0; nskip := 0; nbad := 0;
    Folder("", 0, count); Folder("\PIXIPOGO", 2, count);
    IF ~count THEN Folder("\MUSIC", 2, FALSE); Folder("\PICTURES", 2, FALSE); Folder("\BOOKS", 2, FALSE); Folder("\SHARED", 2, FALSE) END
  END All;

  PROCEDURE Put(s: ARRAY OF CHAR);   (* one line at b1 + b2 *)
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO SYSTEM.PUT8(b1 + b2, ORD(s[i])); INC(b2); INC(i) END; SYSTEM.PUT8(b1 + b2, 10); INC(b2)
  END Put;

  PROCEDURE WriteConf(): BOOLEAN;   (* the stick had no limine.conf: the menu the Gate made goes onto the disk as one *)
    VAR i: INTEGER; l: Line; q: Line;
  BEGIN
    b1 := Uefi.Pages(4, 4, -1); b2 := 0;
    Put("# TOOR7: made by the Gate when it installed Toor7 on the disk"); Put("timeout: 5");
    FOR i := 0 TO n - 1 DO
      Put(""); l := "/"; Add(l, title[i]); Put(l); Put("    protocol: multiboot1");
      l := "    path: boot():"; Set(path[i], q); q[0] := "/"; Add(l, q); Put(l); l := "    cmdline: "; Add(l, cmdline[i]); Put(l)
    END;
    On(target)
    RETURN Uefi.Write("\TOOR7\limine.conf", b1, b2)
  END WriteConf;

  PROCEDURE Yes(): BOOLEAN;   (* waits for Y (or y); any other key = no *)
    VAR k: INTEGER;
  BEGIN REPEAT k := Pen1.Key(); IF k = -1 THEN Uefi.Stall(10000) END UNTIL k # -1
    RETURN (k = ORD("Y")) OR (k = ORD("y"))
  END Yes;

  PROCEDURE GateToDisk(): BOOLEAN;   (* the Gate itself + its row in the boot list of the firmware, the first *)
    VAR m, b, o, off, dl, k, t: INTEGER; name: Name; ok: BOOLEAN;
  BEGIN
    On(stick); m := Uefi.Size("\EFI\BOOT\BOOTX64.EFI"); ok := m > 0;
    IF ok THEN b := Uefi.Pages(m DIV Page + 1, 4, -1); ok := Uefi.Read("\EFI\BOOT\BOOTX64.EFI", b, m) = m END;
    IF ~ok THEN message := "I can't read the Gate from the stick"
    ELSE
      On(target);
      ok := Uefi.Write("\EFI\TOOR7\GATE.EFI", b, m);
      IF ~ok THEN message := "I can't write to the disk boot partition"
      ELSE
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
        IF ~ok THEN message := "Toor7 is on the disk, but the firmware does not take it into its boot list" END
      END
    END
    RETURN ok
  END GateToDisk;

  PROCEDURE Install;
    VAR f, sec, free: INTEGER; ok, fat: BOOLEAN;
  BEGIN
    Pen1.Clear; Pen1.Color(14); Ln; S("  "); IF there THEN S("Toor7 on the disk: up to date") ELSE S("Toor7 on the disk") END; Ln; Ln; Pen1.Color(7);
    sec := Uefi.Pages(1, 4, -1); On(target); f := Uefi.Sector(sec); free := Uefi.Room();
    fat := (f >= 0) & (SYSTEM.GET8(sec + 82) = ORD("F")) & (SYSTEM.GET8(sec + 83) = ORD("A")) & (SYSTEM.GET8(sec + 86) = ORD("2"));   (* "FAT32" *)
    All(TRUE);
    S("  What it does:"); Ln;
    S("    - copies Toor7 from the stick ("); N(nfile); S(" files, "); N(nkb DIV 1024 + 1); S(" MB) into one folder, \TOOR7,"); Ln;
    S("      on the partition the laptop starts from; "); N(free); S(" MB are free there"); Ln;
    S("    - puts the Gate first in the laptop's boot list"); IF other # -2 THEN S("; "); S(otherTitle); S(" stays in its menu (key S)") END; Ln;
    S("  What it does not do: it does not repartition, does not format, does not touch"); Ln;
    S("    the files of "); IF other # -2 THEN S(otherTitle) ELSE S("another system") END; S(". The key D in the menu takes Toor7 out again."); Ln; Ln;
    IF f = 1 THEN message := "this is a stick, not a disk: I don't install there"
    ELSIF ~fat THEN message := "the boot partition of the disk is not FAT32: the kernel could not read it. Nothing was changed"
    ELSIF nfile < 20 THEN message := "the stick is not complete: write it again with Stick 9. Nothing was changed"
    ELSIF ~there & (free < nkb DIV 1024 + 70) THEN message := "there is no room on that partition. Nothing was changed"
    ELSE
      Pen1.Color(15); S("  Y = yes, do it     any other key = no "); Pen1.Color(7);
      IF ~Yes() THEN message := "nothing was changed"
      ELSE
        Ln; Ln; S("  copying and comparing "); All(FALSE); Ln;
        IF nbad > 0 THEN message := "it stopped at "; Add(message, bad); Add(message, ". The boot list was not changed")
        ELSE
          S("  "); N(nfile); S(" files copied and compared ("); N(nkb DIV 1024); S(" MB)"); IF nskip > 0 THEN S("; "); N(nskip); S(" that were there stayed as they are (or had no room)") END; Ln;
          ok := ~made OR WriteConf();
          IF ~ok THEN message := "I can't write the menu to the disk"
          ELSIF GateToDisk() THEN S("  the Gate is first in the boot list"); Ln; Ln; Pen1.Color(10);
            S("  Done. Take the stick out and press a key: the laptop starts again, from its own disk."); Pen1.Color(7); Ln;
            WHILE Pen1.Key() = -1 DO Uefi.Stall(10000) END; Uefi.Reset
          END
        END
      END
    END
  END Install;

  PROCEDURE Inside(d, w: ARRAY OF CHAR): BOOLEAN;   (* is d the folder w, or something in it? *)
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (w[i] # 0X) & (d[i] = w[i]) DO INC(i) END
    RETURN (w[i] = 0X) & ((d[i] = 0X) OR (d[i] = "\"))
  END Inside;

  PROCEDURE Wipe(d: ARRAY OF CHAR; depth: INTEGER);   (* folder d of the target, with everything in it; it refuses anything outside \TOOR7 and \EFI\TOOR7 *)
    VAR a, e, m: INTEGER; p: Line; nm: Name;
  BEGIN
    IF (depth > 0) & (Inside(d, "\TOOR7") OR Inside(d, "\EFI\TOOR7")) THEN
      a := Uefi.Pages(128, 4, -1);
      IF a # 0 THEN
        m := Uefi.List(d, a, 128 * Page); e := a;
        WHILE (m > 0) & (e < a + m) DO
          NameOf(e, nm);
          IF ~(Is(nm, 0, ".") OR Is(nm, 0, "..")) THEN
            Set(d, p); Add(p, "\"); Add(p, nm);
            IF ODD(SYSTEM.GET32(e + 72) DIV 16) THEN Wipe(p, depth - 1) ELSIF Uefi.Delete(p) THEN INC(nfile) ELSE Fail(p, "") END
          END;
          e := e + SYSTEM.GET32(e)
        END;
        Uefi.Free(a, 128); IF m >= 0 THEN IF ~Uefi.Delete(d) THEN Fail(d, "") END END
      END
    END
  END Wipe;

  PROCEDURE Uninstall;
    VAR k: INTEGER; name: Name; ok: BOOLEAN;
  BEGIN
    Pen1.Clear; Pen1.Color(14); Ln; S("  Take Toor7 off the disk"); Ln; Ln; Pen1.Color(7);
    S("    - the Gate leaves the laptop's boot list"); IF other # -2 THEN S(": "); S(otherTitle); S(" starts by itself again") END; Ln;
    IF there & (target # -2) THEN
      S("    - the folder \TOOR7 is deleted, "); Pen1.Color(12); S("with the music, pictures, books and shared files in it"); Pen1.Color(7); Ln
    END;
    Ln; Pen1.Color(15); S("  Y = yes, do it     any other key = no "); Pen1.Color(7);
    IF ~Yes() THEN message := "nothing was changed"
    ELSE
      Ln; k := Installed(); ok := TRUE; nfile := 0; nbad := 0;
      IF k >= 0 THEN BootName(k, name); ok := SetOrder(k, FALSE) & Uefi.SetVar(name, 0, 0) END;
      IF target # -2 THEN On(target); IF there THEN Wipe("\TOOR7", 12) END; Wipe("\EFI\TOOR7", 12) END;
      IF ok & (nbad = 0) THEN message := "Toor7 is off the disk" ELSIF ~ok THEN message := "I could not take it out of the boot list" ELSE message := "some files stayed: "; Add(message, bad) END;
      FindVolumes(FALSE)
    END
  END Uninstall;

BEGIN
  message := ""; tb1 := 0; FindModes; Pen1.Open;
  Pen1.Log("Toor7 Gate 1h");   (* these words must stay in the program: by them the phone app Stick 9 knows that the stick starts with the Gate, and which one *)
  FindVolumes(FALSE);
  WHILE TRUE DO
    r := Choose();
    IF r = -3 THEN Install; FindVolumes(FALSE)
    ELSIF r = -5 THEN On(plug); IF ~Uefi.Launch("\EFI\BOOT\BOOTX64.EFI") THEN Pen1.Again; message := "the stick's Gate did not start"; IF stick # -2 THEN On(stick) END END
    ELSIF r = -4 THEN Uninstall; inst := Installed()
    ELSIF r = -2 THEN
      On(other); IF ~Uefi.Launch(otherPath) THEN Pen1.Again; message := "it did not start"; On(stick) END
    ELSIF r = -1 THEN
      On(stick); IF ~Uefi.Launch("\EFI\BOOT\LIMINE.EFI") THEN Pen1.Again; message := "Limine did not start" END
    ELSE On(stick); Start(r)
    END;
    timeout := -1
  END
END Gate1h.
