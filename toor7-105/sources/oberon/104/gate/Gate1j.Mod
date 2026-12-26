MODULE Gate1j;  (* Toor7 Gate 1e (English edition of Poarta 2): our own UEFI boot loader, in place of Limine.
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
     1h (24.12.2026, Toor7-97): the pages are drawn, gold on dark violet, as Byz7 (Pen1), with the letters of the Oberon.
     1i (25.12.2026, Toor7-102): TOOR7 ALONE. Pion: "we still have no installer", then "alone". I opens a page now: next to the other system, as
     before, or the whole disk. For that the Gate makes a new table (GPT) with one partition (FAT32), copies the stick, compares every file and puts
     itself in twice (EFI\TOOR7\GATE.EFI, EFI\BOOT\BOOTX64.EFI). It shows what is on the disk and wants the word ERASE. A disk on USB is never shown.
     GATE.TXT is a word from the kernel to the Gate: "install" (Titania) or "off" (when the board does not switch off by itself); not older than
     a few minutes. GATE.NEW is a newer Gate that an update brought to the disk. O switches the laptop off.
     1j (26.12.2026, Toor7-104): BACK TO THE STICK. Pion: "the installer starts the laptop again, which goes into GRUB". The laptop starts from its disk unless
     somebody chooses the stick, so the installer that Titania asks for never came. Now, before a Toor7 of the stick starts, the Gate tells the firmware
     (BootNext) that the next start, only that one, is from this stick again. Without the stick the firmware goes on with its own list, which is not changed. *)
  IMPORT SYSTEM, Uefi, Pen1;

  CONST
    MaxE = 16;            (* menu entries *)
    Magic = 50373750H;    (* "P77P": the kernel knows it came through the Gate *)
    MbMagic = 1BADB002H;  (* the header inside the kernel (the same one Limine read) *)
    Page = 4096;
    BIG = 4194304;        (* files are copied in pieces of 4 MB *)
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
    woken: BOOLEAN;                   (* the drivers of all devices were started already *)
    alone: BOOLEAN;                   (* the Toor7 on the disk has the whole disk *)
    nd: INTEGER; cand: ARRAY 8 OF INTEGER;   (* the disks inside the laptop, where Toor7 could go: their numbers for Uefi *)
    buf, cmp, seed: INTEGER; fromStick: BOOLEAN;   (* two buffers of BIG bytes; what failed was the reading of the stick *)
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

  PROCEDURE Number2(VAR s: ARRAY OF CHAR; k: INTEGER; VAR v: INTEGER): BOOLEAN;   (* s from k on = "Toor7-N.elf" (large and small letters the same) -> N *)
    VAR i: INTEGER; w: ARRAY 8 OF CHAR; ok: BOOLEAN; a: CHAR;
  BEGIN w := "toor7-"; ok := TRUE;
    FOR i := 0 TO 5 DO a := s[k + i]; IF (a >= "A") & (a <= "Z") THEN a := CHR(ORD(a) + 32) END; ok := ok & (a = w[i]) END;
    k := k + 6; v := 0; i := 0; WHILE ok & (s[k] >= "0") & (s[k] <= "9") & (i < 4) DO v := v * 10 + ORD(s[k]) - 48; INC(k); INC(i) END
    RETURN ok & (i > 0) & (s[k] = ".") & ((s[k + 1] = "e") OR (s[k + 1] = "E")) & (s[k + 4] = 0X)
  END Number2;

  PROCEDURE Kernel(v: INTEGER; VAR p: ARRAY OF CHAR): BOOLEAN;   (* is there a \Toor7-v.elf? its path in p *)
    VAR k, d: INTEGER;
  BEGIN
    Set(base, p); Add(p, "\Toor7-"); k := Length(p); d := 100; WHILE (d > 1) & (v < d) DO d := d DIV 10 END;
    WHILE d > 0 DO p[k] := CHR(48 + v DIV d MOD 10); INC(k); d := d DIV 10 END; p[k] := 0X; Add(p, ".elf")
    RETURN Uefi.Size(p) > 0
  END Kernel;

  PROCEDURE Top(): INTEGER;   (* the highest kernel in the folder, 0 = none *)
    VAR a, e, m, i, v, t: INTEGER; s: ARRAY 32 OF CHAR; d: Name;
  BEGIN
    t := 0; a := Uefi.Pages(128, 4, -1);
    IF a # 0 THEN
      IF base[0] = 0X THEN d := "\" ELSE Set(base, d) END; m := Uefi.List(d, a, 128 * Page); e := a;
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
    VAR v, top, last: INTEGER; p, own, cmd: Name; sh: BOOLEAN;
  BEGIN
    sh := Has("\PIXIPOGO\SHELL.ELF"); top := Top(); last := top - 1; WHILE (last >= 77) & ~Kernel(last, p) DO DEC(last) END;
    FOR v := 77 TO top DO
      IF (v # 86) & (v # 87) & Kernel(v, p) THEN   (* these freeze on the laptop *)
        IF v = top THEN
          IF v >= 87 THEN Entry(p, " hlt test (the processor sleeps)", "cubenet tz=+2 hlt") END;
          Entry(p, " Init3", "cubenet tz=+2");
          IF sh THEN Entry(p, " shell (keyboard)", "cubenet tz=+2 init=SHELL.ELF") END;
          IF Has("\PIXIPOGO\OBERON.ELF") THEN Entry(p, " Oberon", "cubenet tz=+2 init=OBERON.ELF") END;
          IF Has("\PIXIPOGO\PIXIPOGO.ELF") THEN Entry(p, " Pixipogo", "cubenet tz=+2 init=PIXIPOGO.ELF") END
        ELSE
          own := "\PIXIPOGO\PIXI00.ELF"; own[14] := CHR(ORD("0") + v DIV 10 MOD 10); own[15] := CHR(ORD("0") + v MOD 10);
          IF (v < 100) & Has(own) THEN   (* an older kernel with its own Pixipogo *)
            cmd := "cubenet tz=+2 init=PIXI00.ELF"; cmd[23] := own[14]; cmd[24] := own[15]; Entry(p, " Pixipogo", cmd)
          ELSIF (v = last) & (v >= 100) & Has("\PIXIPOGO\PIXIOLD.ELF") THEN Entry(p, " Pixipogo (the one before)", "cubenet tz=+2 init=PIXIOLD.ELF")
          ELSE Entry(p, " Init3", "cubenet tz=+2")
          END
        END
      END
    END
  END MakeMenu;

  PROCEDURE Version(p: ARRAY OF CHAR): INTEGER;   (* "...\Toor7-89.elf" -> 89; without a number (Toor7.elf, Toor7-old.elf) 999 *)
    VAR k, v: INTEGER; s: Name;
  BEGIN Set(p, s); k := Length(s); WHILE (k > 0) & (s[k - 1] # "\") DO DEC(k) END;
    IF (Length(s) - k < 11) OR ~Number2(s, k, v) THEN v := 999 END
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

  PROCEDURE Node(p, len, type, a, b: INTEGER): INTEGER;   (* in the device path p of len bytes: the last node of this type, of the kind a or b; 0 = none *)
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
        SYSTEM.PUT32(o, 1); off := 6 + PutDesc(o + 6, "Toor7 stick"); dl := Uefi.Path("\EFI\BOOT\BOOTX64.EFI", o + off); SYSTEM.PUT16(o + 4, dl); k := -1;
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

  PROCEDURE Look(p, t: ARRAY OF CHAR; v: INTEGER);
  BEGIN
    IF (other = -2) & (Uefi.Size(p) > 0) THEN other := v; Set(p, otherPath); Set(t, otherName) END
  END Look;

  PROCEDURE Marked(v: INTEGER): BOOLEAN;   (* did the Gate make the file system of this volume? *)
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
    END;
    alone := FALSE; IF there THEN On(target); alone := Uefi.Size("\EFI\TOOR7\ALONE.TXT") > 0 END;
    Inner
  END Scan;

  PROCEDURE FindVolumes(wake: BOOLEAN);   (* wake: start the drivers of all devices first; without a stick we do it anyway *)
  BEGIN
    IF tb1 = 0 THEN tb1 := Uefi.Pages(1, 4, -1); tb2 := Uefi.Pages(1, 4, -1); tb3 := Uefi.Pages(1, 4, -1) END;
    inst := Installed();
    IF ~wake THEN Scan END;
    IF wake OR (stick = -2) OR (target = -2) & ~woken THEN woken := TRUE;   (* no Toor7, or no disk where it could go: a firmware in a hurry wakes only the drive it starts from *)
      Pen1.Clear; Pen1.Color(7); IF stick = -2 THEN S("  Looking for the Toor7 stick ...") ELSE S("  Looking for the disk ...") END; Ln;
      Uefi.Wake; Scan
    END;
    lim := FALSE; made := FALSE; n := 0; chosen := 0; timeout := 5;
    Set(otherName, otherTitle);
    IF stick # -2 THEN On(stick); ReadScreen; ReadConf; lim := ~made & (base[0] = 0X) & (Uefi.Size("\EFI\BOOT\LIMINE.EFI") > 0) END
  END FindVolumes;

  (* ---------- the menu ---------- *)

  PROCEDURE CanInstall(): BOOLEAN;
  BEGIN RETURN (base[0] = 0X) & (stick # -2) & ((target # -2) OR (nd > 0))
  END CanInstall;

  PROCEDURE Rows;
    VAR i: INTEGER;
  BEGIN
    nr := 0;
    FOR i := n - 1 TO 0 BY -1 DO kind[nr] := 0; arg[nr] := i; INC(nr) END;
    IF other # -2 THEN kind[nr] := 1; INC(nr) END;
    IF plug # -2 THEN kind[nr] := 3; INC(nr) END;
    IF CanInstall() THEN kind[nr] := 4; INC(nr) END;
    IF lim THEN kind[nr] := 2; INC(nr) END
  END Rows;

  PROCEDURE Menu(sel, sec: INTEGER);
    VAR j: INTEGER;
  BEGIN
    Pen1.Begin; IF fromDisk THEN Pen1.Head("Toor7", "Gate 1j, from the disk") ELSE Pen1.Head("Toor7", "Gate 1j - Oberon and assembly") END; Ln;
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
        IF there THEN S("Toor7 on the disk: bring it up to date from this stick, or make it again") ELSE S("Install Toor7 on the disk of this laptop (it asks first)") END
      ELSE S("L  Limine (fallback)")
      END;
      IF j = sel THEN Pen1.To(Pen1.Cols() - 2) END; Pen1.Color(7); Ln
    END;
    Ln; Pen1.Color(8); S("    Up/Down and Enter, or a digit.");
    IF sec >= 0 THEN S(" Starting on my own in "); N(sec); S(" s.") END;
    Ln;
    IF (stick = -2) OR (other = -2) & ~(fromDisk & alone) THEN S("    R = wake all the drives and look again"); Ln END;
    IF (nm > 1) & (n > 0) THEN
      S("    M = the screen: "); j := Mode(); N(mw[j]); S(" x "); N(mh[j]); IF pick < 0 THEN S(", automatic") ELSE S(", chosen") END;
      IF (now >= 0) & (now # j) THEN S("  (the firmware's: "); N(mw[now]); S(" x "); N(mh[now]); S(")") END; Ln
    END;
    IF ~alone & (there OR (inst >= 0)) THEN S("    D = take Toor7 off the disk again"); Ln END;
    S("    O = switch the laptop off"); Ln;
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
        ELSIF ((t = ORD("I")) OR (t = ORD("i"))) & CanInstall() THEN res := -3; done := TRUE
        ELSIF (t = ORD("O")) OR (t = ORD("o")) THEN Pen1.Clear; Uefi.Off; message := "the firmware does not switch it off: hold the power button"; Menu(sel, sec)
        ELSIF ((t = ORD("T")) OR (t = ORD("t"))) & (plug # -2) THEN res := -5; done := TRUE
        ELSIF ((t = ORD("D")) OR (t = ORD("d"))) & ~alone & (there OR (inst >= 0)) THEN res := -4; done := TRUE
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
      NextStart(TRUE);
      Zone((bss + Page - 1) DIV Page);
      S("  free memory: "); N(zCount DIV 256); S(" MB from "); H(zPage * Page); Ln;
      low := 0; high := 0; pitch := 0; width := 0; height := 0; format := 0;
      IF Uefi.Screen(low, high, pitch, width, height, format) THEN
        S("  screen "); N(width); S(" x "); N(height); S(" at "); H(high); H(low); Ln
      ELSE Pen1.Color(14); S("  no graphics screen (GOP)"); Ln
      END;
      (* the handover record: 0 magic, 4 version, 8 command line, 12 first free page, 16 how many,
         24 screen (64 bits), 32 bytes per row, 36 width, 40 height, 44 format (0 RGBx, 1 BGRx);
         48 where the ACPI tables begin (64 bits), 0 = not known (since 1i) *)
      Uefi.Acpi(j, x); SYSTEM.PUT32(p + 48, j); SYSTEM.PUT32(p + 52, x);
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

  PROCEDURE CopyFile(p: ARRAY OF CHAR; size: INTEGER);   (* \X of the stick -> \TOOR7\X of the disk, then both are read again and compared *)
    VAR q: Line; i, n, m, old, done: INTEGER; ok, more: BOOLEAN;
  BEGIN
    q := "\TOOR7"; Add(q, p); On(target); old := Uefi.Size(q);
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
          ELSIF (SYSTEM.GET32(e + 12) = 0) & (size >= 0) & ~Is(nm, 0, "KERNEL.NEW") & ~Is(nm, 0, "origin.txt") & ~Is(nm, 0, "limine-before.conf") & ~Is(nm, 0, "GATE.TXT") & ~Is(nm, 0, "GATE.NEW")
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
    nfile := 0; nkb := 0; nskip := 0; nbad := 0; fromStick := FALSE;
    Folder("", 0, count); Folder("\PIXIPOGO", 2, count);
    IF ~count THEN Folder("\MUSIC", 2, FALSE); Folder("\PICTURES", 2, FALSE); Folder("\BOOKS", 2, FALSE); Folder("\SHARED", 2, FALSE); Folder("\FILMS", 2, FALSE); Folder("\MOVIES", 2, FALSE); Folder("\DCIM", 3, FALSE) END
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

  PROCEDURE SameFile(p: ARRAY OF CHAR; b, m: INTEGER): BOOLEAN;   (* has the file p the m bytes at b? *)
    VAR c, i: INTEGER; ok: BOOLEAN;
  BEGIN
    c := Uefi.Pages(m DIV Page + 1, 4, -1); ok := c # 0; IF ok THEN ok := (Uefi.Size(p) = m) & (Uefi.Read(p, c, m) = m) END; i := 0;
    WHILE ok & (i < m) DO ok := SYSTEM.GET8(b + i) = SYSTEM.GET8(c + i); INC(i) END; IF c # 0 THEN Uefi.Free(c, m DIV Page + 1) END
    RETURN ok
  END SameFile;

  PROCEDURE WriteSame(p: ARRAY OF CHAR; b, m: INTEGER): BOOLEAN;   (* m bytes from b into the file p, then read again and compared *)
  BEGIN RETURN Uefi.Write(p, b, m) & SameFile(p, b, m)
  END WriteSame;

  PROCEDURE GateToDisk(whole: BOOLEAN): BOOLEAN;   (* the Gate itself + its row in the boot list of the firmware, the first; whole: also where every firmware looks by itself *)
    VAR m, b, o, off, dl, k, t: INTEGER; name: Name; ok: BOOLEAN;
  BEGIN
    On(stick); m := Uefi.Size("\EFI\BOOT\BOOTX64.EFI"); ok := m > 0;
    IF ok THEN b := Uefi.Pages(m DIV Page + 1, 4, -1); ok := Uefi.Read("\EFI\BOOT\BOOTX64.EFI", b, m) = m END;
    IF ~ok THEN message := "I can't read the Gate from the stick"
    ELSE
      On(target);
      ok := WriteSame("\EFI\TOOR7\GATE.EFI", b, m);
      IF ok & whole THEN b1 := Uefi.Pages(1, 4, -1); b2 := 0; Put("This disk belongs to Toor7 alone (the Gate made it). The Gate is here twice: EFI\TOOR7\GATE.EFI and EFI\BOOT\BOOTX64.EFI.");
        ok := WriteSame("\EFI\BOOT\BOOTX64.EFI", b, m) & Uefi.Write("\EFI\TOOR7\ALONE.TXT", b1, b2) END;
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
        IF ~ok & whole THEN ok := TRUE; S("     (the boot list does not take it; the firmware finds it by itself, in EFI\BOOT)"); Ln END;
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
    IF alone THEN S("      on its disk; "); N(free); S(" MB are free there. Your own files there stay as they are"); Ln
    ELSE S("      on the partition the laptop starts from; "); N(free); S(" MB are free there"); Ln END;
    S("    - puts the Gate first in the laptop's boot list"); IF other # -2 THEN S("; "); S(otherTitle); S(" stays in its menu (key S)") END; Ln;
    IF ~alone THEN S("  What it does not do: it does not repartition, does not format, does not touch"); Ln;
    S("    the files of "); IF other # -2 THEN S(otherTitle) ELSE S("another system") END; S(". The key D in the menu takes Toor7 out again."); Ln END; Ln;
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
          ELSIF GateToDisk(alone) THEN S("  the Gate is first in the boot list"); Ln; Ln; Pen1.Color(10);
            S("  Done. Take the stick out and press a key: the laptop starts again, from its own disk."); Pen1.Color(7); Ln;
            WHILE Pen1.Key() = -1 DO Uefi.Stall(10000) END; NextStart(FALSE); Uefi.Reset
          END
        END
      END
    END
  END Install;

  (* ---------- Toor7 alone on the disk (1i) ---------- *)

  PROCEDURE Mb(low, high: INTEGER): INTEGER;   (* sectors (64 bits) -> MB *)
  BEGIN RETURN high * 200000H + ASR(low, 11) MOD 200000H
  END Mb;

  PROCEDURE Amount(mb: INTEGER);
  BEGIN IF mb >= 10240 THEN N((mb + 512) DIV 1024); S(" GB") ELSE N(mb); S(" MB") END
  END Amount;

  PROCEDURE Known(t: INTEGER);   (* the kind of a partition, from the beginning of its GUID *)
  BEGIN
    IF t = 0C12A7328H THEN S("what the laptop starts from (EFI)") ELSIF t = 0E6D6D379H THEN S("Linux, LVM") ELSIF (t = 0FC63DAFH) OR (t = 4F68BCE3H) THEN S("Linux")
    ELSIF t = 0BC13C2FFH THEN S("Linux, /boot") ELSIF t = 0657FD6DH THEN S("Linux, swap") ELSIF t = 0EBD0A0A2H THEN S("files (Windows and others)") ELSIF t = 0E3C9E316H THEN S("Windows, reserved")
    ELSIF t = 0DE94BBA4H THEN S("Windows, recovery") ELSE S("something else") END
  END Known;

  PROCEDURE Parts(d: INTEGER);   (* what is on disk d now *)
    VAR b, e, i, k, c, j: INTEGER;
  BEGIN
    b := Uefi.Pages(5, 4, -1); k := 0;
    IF Uefi.Sectors(FALSE, d, 1, 0, 1, b) THEN
      IF (SYSTEM.GET32(b) = 20494645H) & (SYSTEM.GET32(b + 4) = 54524150H) & (SYSTEM.GET32(b + 84) = 128) & (SYSTEM.GET32(b + 76) = 0) & Uefi.Sectors(FALSE, d, SYSTEM.GET32(b + 72), 0, 32, b + 512) THEN
        FOR i := 0 TO 127 DO e := b + 512 + i * 128;
          IF SYSTEM.GET32(e) # 0 THEN INC(k);
            IF k <= 8 THEN
              S("      "); N(i + 1); S("  "); Amount(Mb(SYSTEM.GET32(e + 40) - SYSTEM.GET32(e + 32) + 1, SYSTEM.GET32(e + 44) - SYSTEM.GET32(e + 36))); S("  "); Known(SYSTEM.GET32(e));
              IF SYSTEM.GET16(e + 56) # 0 THEN S(": "); j := 0; c := SYSTEM.GET16(e + 56); WHILE (j < 36) & (c # 0) DO IF (c < 32) OR (c > 126) THEN c := 63 END; Pen1.Char(c); INC(j); IF j < 36 THEN c := SYSTEM.GET16(e + 56 + 2 * j) END END END;
              Ln
            END
          END
        END
      ELSIF Uefi.Sectors(FALSE, d, 0, 0, 1, b) THEN
        IF (SYSTEM.GET8(b + 510) = 55H) & (SYSTEM.GET8(b + 511) = 0AAH) THEN
          FOR i := 0 TO 3 DO e := b + 446 + i * 16; c := SYSTEM.GET8(e + 4);
            IF c # 0 THEN INC(k); S("      "); N(i + 1); S("  "); Amount(Mb(SYSTEM.GET16(e + 12) + SYSTEM.GET16(e + 14) * 65536, 0)); S("  ");
              IF (c = 83H) OR (c = 8EH) THEN S("Linux") ELSIF c = 7 THEN S("Windows") ELSE S("kind "); N(c) END; Ln
            END
          END
        END
      END
    END;
    IF k > 8 THEN S("      and "); N(k - 8); S(" more"); Ln ELSIF k = 0 THEN S("      nothing: no partitions"); Ln END;
    Uefi.Free(b, 5)
  END Parts;

  PROCEDURE Reads(): INTEGER;   (* can the kernel of Toor7 read the disks here? 1 = there is an AHCI controller; else the class of another one, 0 = none *)
    VAR b, d, f, c, x: INTEGER;
  BEGIN x := 0;
    FOR b := 0 TO 15 DO FOR d := 0 TO 31 DO FOR f := 0 TO 7 DO
      SYSTEM.OUT32(0CF8H, LSL(1, 31) + b * 65536 + d * 2048 + f * 256);
      IF SYSTEM.IN32(0CFCH) MOD 65536 # 0FFFFH THEN
        SYSTEM.OUT32(0CF8H, LSL(1, 31) + b * 65536 + d * 2048 + f * 256 + 8); c := ASR(SYSTEM.IN32(0CFCH), 8) MOD 1000000H;
        IF c = 010601H THEN x := 1 ELSIF (c DIV 65536 = 1) & (x # 1) THEN x := c DIV 256 END
      END
    END END END
    RETURN x
  END Reads;

  PROCEDURE Random(): INTEGER;
  BEGIN seed := seed * 1664525 + 1013904223 + Uefi.Tsc() RETURN seed
  END Random;

  PROCEDURE Guid(a: INTEGER);   (* 16 bytes at a: version 4, by chance *)
    VAR x: INTEGER;
  BEGIN
    SYSTEM.PUT32(a, Random()); x := Random(); SYSTEM.PUT16(a + 4, x MOD 65536); x := Random(); SYSTEM.PUT16(a + 6, 4000H + ASR(x, 8) MOD 4096);
    x := Random(); SYSTEM.PUT8(a + 8, 80H + ASR(x, 9) MOD 64); SYSTEM.PUT8(a + 9, ASR(x, 17) MOD 256); SYSTEM.PUT16(a + 10, ASR(Random(), 7) MOD 65536); SYSTEM.PUT32(a + 12, Random())
  END Guid;

  PROCEDURE Zero(a, n: INTEGER);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE i < n DO SYSTEM.PUT32(a + i, 0); i := i + 4 END
  END Zero;

  PROCEDURE Letters(a: INTEGER; s: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO SYSTEM.PUT8(a + i, ORD(s[i])); INC(i) END
  END Letters;

  PROCEDURE Back(low, high, k: INTEGER; VAR l, h: INTEGER);   (* a sector k (small) before high:low *)
  BEGIN l := low - k; h := high; IF (low >= 0) & (low < k) THEN DEC(h) END
  END Back;

  PROCEDURE Header(b, d, low, high: INTEGER; first: BOOLEAN; crcE: INTEGER; guid: INTEGER): BOOLEAN;   (* the head of the table: the one at the beginning, or its twin at the end of a disk of high:low sectors *)
    VAR ml, mh, al, ah, el, eh, i: INTEGER;
  BEGIN
    Zero(b, 512); Back(low, high, 1, al, ah); ml := 1; mh := 0; el := 2; eh := 0;
    IF ~first THEN ml := al; mh := ah; al := 1; ah := 0; Back(low, high, 33, el, eh) END;
    SYSTEM.PUT32(b, 20494645H); SYSTEM.PUT32(b + 4, 54524150H); SYSTEM.PUT32(b + 8, 10000H); SYSTEM.PUT32(b + 12, 92);
    SYSTEM.PUT32(b + 24, ml); SYSTEM.PUT32(b + 28, mh); SYSTEM.PUT32(b + 32, al); SYSTEM.PUT32(b + 36, ah); SYSTEM.PUT32(b + 40, 34);
    SYSTEM.PUT32(b + 72, el); SYSTEM.PUT32(b + 76, eh); Back(low, high, 34, el, eh); SYSTEM.PUT32(b + 48, el); SYSTEM.PUT32(b + 52, eh);
    FOR i := 0 TO 3 DO SYSTEM.PUT32(b + 56 + 4 * i, SYSTEM.GET32(guid + 4 * i)) END;
    SYSTEM.PUT32(b + 80, 128); SYSTEM.PUT32(b + 84, 128); SYSTEM.PUT32(b + 88, crcE); SYSTEM.PUT32(b + 16, Uefi.Crc(b, 92))
    RETURN Uefi.Sectors(TRUE, d, ml, mh, 1, b)
  END Header;

  PROCEDURE NewDisk(d, limit: INTEGER; VAR size: INTEGER): BOOLEAN;   (* one table, one partition, one empty FAT32 on disk d; at most limit sectors (0: as many as the kernel can count) *)
    VAR low, high, block, flags, bus, tot, spc, fsz, res, data, last, z, b, i, n, x, y, mo, da, h, mi, l2, h2: INTEGER; ok: BOOLEAN;
  BEGIN
    Uefi.DiskInfo(d, low, high, block, flags, bus); z := Uefi.Pages(256, 4, -1); b := Uefi.Pages(5, 4, -1); ok := (z # 0) & (b # 0);
    IF (high # 0) OR (low < 0) THEN last := 7FFFF000H ELSE last := low - 2048 END;   (* the kernel counts sectors in 31 bits: the first terabyte *)
    IF (limit > 0) & (last > limit) THEN last := limit END;
    tot := (last - 2048) DIV 2048 * 2048; size := tot DIV 2048;
    IF tot < 16777216 THEN spc := 8 ELSIF tot < 33554432 THEN spc := 16 ELSIF tot < 67108864 THEN spc := 32 ELSE spc := 64 END;
    fsz := (tot DIV spc + 129) DIV 128; res := 32 + (2048 - (32 + 2 * fsz) MOD 2048) MOD 2048; data := res + 2 * fsz; n := (tot - data) DIV spc;
    IF ok THEN Zero(z, 1048576); i := 0; x := 2048 + data + spc;   (* the old table goes first, then the place of the new file system *)
      WHILE ok & (i < x) DO y := x - i; IF y > 2048 THEN y := 2048 END; ok := Uefi.Sectors(TRUE, d, i, 0, y, z); i := i + y; IF i MOD 65536 = 0 THEN S(".") END END
    END;
    IF ok THEN   (* the file system *)
      Zero(b, 512); SYSTEM.PUT8(b, 0EBH); SYSTEM.PUT8(b + 1, 58H); SYSTEM.PUT8(b + 2, 90H); Letters(b + 3, "TOOR7.7 "); SYSTEM.PUT8(b + 11, 0); SYSTEM.PUT8(b + 12, 2);
      SYSTEM.PUT8(b + 13, spc); SYSTEM.PUT16(b + 14, res); SYSTEM.PUT8(b + 16, 2); SYSTEM.PUT8(b + 21, 0F8H); SYSTEM.PUT16(b + 24, 63); SYSTEM.PUT16(b + 26, 255);
      SYSTEM.PUT32(b + 28, 2048); SYSTEM.PUT32(b + 32, tot); SYSTEM.PUT32(b + 36, fsz); SYSTEM.PUT32(b + 44, 2); SYSTEM.PUT16(b + 48, 1); SYSTEM.PUT16(b + 50, 6);
      SYSTEM.PUT8(b + 64, 80H); SYSTEM.PUT8(b + 66, 29H); SYSTEM.PUT32(b + 67, Random()); Letters(b + 71, "TOOR7      FAT32   "); SYSTEM.PUT32(b + 90, 0FDEBF4FAH); SYSTEM.PUT8(b + 510, 55H); SYSTEM.PUT8(b + 511, 0AAH);
      ok := Uefi.Sectors(TRUE, d, 2048, 0, 1, b) & Uefi.Sectors(TRUE, d, 2054, 0, 1, b);
      Zero(b, 512); SYSTEM.PUT32(b, 41615252H); SYSTEM.PUT32(b + 484, 61417272H); SYSTEM.PUT32(b + 488, n - 1); SYSTEM.PUT32(b + 492, 3); SYSTEM.PUT32(b + 508, LSL(0AA55H, 16));
      ok := ok & Uefi.Sectors(TRUE, d, 2049, 0, 1, b) & Uefi.Sectors(TRUE, d, 2055, 0, 1, b);
      Zero(b, 512); SYSTEM.PUT32(b, 0FFFFFF8H); SYSTEM.PUT32(b + 4, 0FFFFFFFH); SYSTEM.PUT32(b + 8, 0FFFFFFFH);
      ok := ok & Uefi.Sectors(TRUE, d, 2048 + res, 0, 1, b) & Uefi.Sectors(TRUE, d, 2048 + res + fsz, 0, 1, b);
      Zero(b, 512); Letters(b, "TOOR7      "); SYSTEM.PUT8(b + 11, 8); IF ~Uefi.Time(y, mo, da, h, mi) THEN y := 2026; mo := 12; da := 25; h := 0; mi := 0 END;
      SYSTEM.PUT16(b + 22, h * 2048 + mi * 32); SYSTEM.PUT16(b + 24, (y - 1980) * 512 + mo * 32 + da); ok := ok & Uefi.Sectors(TRUE, d, 2048 + data, 0, 1, b)
    END;
    IF ok THEN   (* the table: its twin at the end, then the one at the beginning, then the old kind of table that says "GPT" *)
      Zero(b, 20480); x := b + 512; SYSTEM.PUT32(x, 0C12A7328H); SYSTEM.PUT32(x + 4, 11D2F81FH); SYSTEM.PUT32(x + 8, 0A0004BBAH); SYSTEM.PUT32(x + 12, 3BC93EC9H); Guid(x + 16);
      SYSTEM.PUT32(x + 32, 2048); SYSTEM.PUT32(x + 40, 2048 + tot - 1); SYSTEM.PUT16(x + 56, ORD("T")); SYSTEM.PUT16(x + 58, ORD("O")); SYSTEM.PUT16(x + 60, ORD("O")); SYSTEM.PUT16(x + 62, ORD("R")); SYSTEM.PUT16(x + 64, ORD("7"));
      y := Uefi.Crc(x, 16384); Guid(b + 17408); Back(low, high, 33, l2, h2);
      ok := Uefi.Sectors(TRUE, d, l2, h2, 32, x) & Header(b, d, low, high, FALSE, y, b + 17408) & Uefi.Sectors(TRUE, d, 2, 0, 32, x) & Header(b, d, low, high, TRUE, y, b + 17408);
      Zero(b, 512); SYSTEM.PUT8(b + 448, 2); SYSTEM.PUT8(b + 450, 0EEH); SYSTEM.PUT8(b + 451, 255); SYSTEM.PUT8(b + 452, 255); SYSTEM.PUT8(b + 453, 255); SYSTEM.PUT16(b + 454, 1);
      IF high # 0 THEN x := -1 ELSE x := low - 1 END; SYSTEM.PUT16(b + 458, x MOD 65536); SYSTEM.PUT16(b + 460, ASR(x, 16) MOD 65536); SYSTEM.PUT8(b + 510, 55H); SYSTEM.PUT8(b + 511, 0AAH);
      ok := ok & Uefi.Sectors(TRUE, d, 0, 0, 1, b) & Uefi.Flush(d)
    END;
    IF z # 0 THEN Uefi.Free(z, 256) END; IF b # 0 THEN Uefi.Free(b, 5) END
    RETURN ok
  END NewDisk;

  PROCEDURE Prepared(d: INTEGER): INTEGER;   (* the volume that the Gate made on disk d, -2 = none *)
    VAR i, v: INTEGER;
  BEGIN v := -2; nv := Uefi.Look();
    FOR i := 0 TO nv - 1 DO IF (v = -2) & (Uefi.DiskOf(i) = d) THEN IF Marked(i) THEN v := i END END END
    RETURN v
  END Prepared;

  PROCEDURE Word(w: ARRAY OF CHAR): BOOLEAN;   (* he must write w, then Enter; Esc = no *)
    VAR t: ARRAY 16 OF CHAR; n, k, i: INTEGER; res: INTEGER;
  BEGIN n := 0; res := 0;
    WHILE res = 0 DO k := Pen1.Key();
      IF k = -1 THEN Uefi.Stall(10000)
      ELSIF (k = 27) OR (k = 1023) THEN res := 2
      ELSIF (k = 13) OR (k = 10) THEN IF n > 0 THEN res := 2; IF n = Length(w) THEN res := 1; FOR i := 0 TO n - 1 DO IF t[i] # w[i] THEN res := 2 END END END END
      ELSIF (k > 32) & (k < 127) & (n < 12) THEN IF (k >= 97) & (k <= 122) THEN k := k - 32 END; t[n] := CHR(k); INC(n); Pen1.Char(k)
      END
    END;
    Ln
    RETURN res = 1
  END Word;

  PROCEDURE Trim(VAR s: ARRAY OF CHAR);   (* without the spaces at the end *)
    VAR n: INTEGER;
  BEGIN n := Length(s); WHILE (n > 0) & (s[n - 1] <= " ") DO DEC(n) END; s[n] := 0X
  END Trim;

  PROCEDURE Pick(): INTEGER;   (* which disk, when there are more; -1 = none *)
    VAR i, k, low, high, block, flags, bus: INTEGER; s: Name;
  BEGIN k := -1; IF nd = 1 THEN k := 0 END;
    IF nd > 1 THEN
      Pen1.Clear; Pen1.Color(14); Ln; S("  Toor7 alone: on which disk?"); Ln; Ln; Pen1.Color(7);
      FOR i := 0 TO nd - 1 DO Uefi.DiskInfo(cand[i], low, high, block, flags, bus); Pen1.Color(15); S("  "); N(i + 1); S("  "); Amount(Mb(low, high)); IF Uefi.DiskName(cand[i], s) THEN Trim(s); S("  "); S(s) END; Ln; Pen1.Color(7); Parts(cand[i]); Ln END;
      S("  A digit chooses, any other key = back"); REPEAT i := Pen1.Key(); IF i = -1 THEN Uefi.Stall(10000) END UNTIL i # -1; IF (i >= 49) & (i - 49 < nd) THEN k := i - 49 END
    END;
    IF k >= 0 THEN k := cand[k] END
    RETURN k
  END Pick;

  PROCEDURE PutWord(a: INTEGER);   (* the same word as from Titania: the installer opens by itself at the next start *)
  BEGIN SYSTEM.PUT32(a, 74736E69H); SYSTEM.PUT32(a + 4, 0A6C6C61H)
  END PutWord;

  PROCEDURE Whole;
    VAR d, low, high, block, flags, bus, k, try, limit, size, v, was: INTEGER; s: Name; ok, go, again: BOOLEAN;
  BEGIN
    again := FALSE; d := Pick();
    IF d >= 0 THEN
      Uefi.DiskInfo(d, low, high, block, flags, bus); seed := Uefi.Tsc() + low; k := Reads();
      Pen1.Clear; Pen1.Color(14); Ln; S("  Toor7 alone on the disk"); Ln; Ln; Pen1.Color(7);
      S("  The disk: "); Pen1.Color(15); Amount(Mb(low, high)); IF Uefi.DiskName(d, s) THEN Trim(s); S("  "); S(s) END; Pen1.Color(7); Ln; S("    on it now:"); Ln; Parts(d); Ln;
      All(TRUE); was := nfile;
      IF (k # 1) OR (bus = 3) OR (bus = 4) THEN Ln; Pen1.Color(12);
        IF (bus = 3) OR (k = 0108H) THEN S("  This is an NVMe disk: Toor7 cannot read it yet. Nothing was changed.") ELSIF k = 0104H THEN S("  The disks are in RAID mode: set SATA to AHCI in the BIOS, then come back.")
        ELSE S("  Toor7 cannot read the disks of this laptop (it wants SATA, AHCI). Nothing was changed.") END;
        Pen1.Color(7); Ln; Ln; S("  press a key"); IF Yes() THEN END; message := "nothing was changed"
      ELSIF nfile < 20 THEN message := "the stick is not complete: write it again with Stick 9. Nothing was changed"
      ELSE
        v := Prepared(d); IF v # -2 THEN On(v); IF Uefi.Size("\TOOR7\limine.conf") > 0 THEN v := -2 END END;
        IF v # -2 THEN S("  The Gate has already made it empty for Toor7: what is left is the copying."); Ln; Ln; Pen1.Color(15); S("  Y = go on     any other key = no "); Pen1.Color(7); go := Yes(); Ln
        ELSE
          S("  What it does:"); Ln; Pen1.Color(12);
          S("    - ERASES THE WHOLE DISK: all that is in the list above"); IF other # -2 THEN S(", "); S(otherTitle); S(" too") END; S(". There is no way back"); Pen1.Color(7); Ln;
          S("    - makes one partition for Toor7 and copies the stick there ("); N(nfile); S(" files, "); N(nkb DIV 1024 + 1); S(" MB,"); Ln; S("      with the music, pictures, films, books and shared files), then compares every file"); Ln;
          S("    - puts the Gate first in the laptop's boot list. After that the stick is not needed"); Ln;
          IF (high # 0) OR (low < 0) THEN S("    (of this disk Toor7 can use only the first 1024 GB)"); Ln END; Ln;
          Pen1.Color(15); S("  Write  ERASE  and press Enter to do it.     Esc = no, go back"); Ln; Ln; S("  > "); go := Word("ERASE"); Pen1.Color(7)
        END;
        IF ~go THEN message := "nothing was changed"
        ELSE
          try := 0; ok := FALSE; Ln;
          WHILE ~ok & (try < 3) DO
            limit := 0; IF try = 1 THEN limit := 251658240 ELSIF try = 2 THEN limit := 16777216 END; message := "";   (* 120 GB, 8 GB *)
            IF v = -2 THEN
              S("  1  a new table and an empty file system "); ok := Uefi.Drop(d);
              IF ~NewDisk(d, limit, size) THEN message := "I can't write to this disk: Toor7 is not on it"; try := 9
              ELSE S(" "); Amount(size); Ln;
                IF ok THEN Uefi.Join(d); v := Prepared(d) END;
                IF v = -2 THEN try := 9; again := TRUE; message := "The disk is ready. The laptop starts again now, from the stick, and I go on" END
              END
            END;
            ok := FALSE;
            IF v # -2 THEN
              target := v; there := FALSE; S("  2  copying and comparing "); All(FALSE); Ln;
              IF nbad = 0 THEN ok := ~made OR WriteConf(); IF ~ok THEN message := "I can't write the menu to the disk"; try := 9 END
              ELSE message := "it stopped at "; Add(message, bad); IF fromStick THEN try := 9 END
              END;
              IF ~ok & (try < 2) THEN Pen1.Color(12); S("     "); S(message); Ln; Pen1.Color(7); S("     once more, with a smaller partition"); Ln; v := -2; WHILE (try < 2) & (((try = 0) & (size <= 122880)) OR ((try = 1) & (size <= 8192))) DO INC(try) END END
            END;
            IF ~ok THEN INC(try) END
          END;
          IF ok THEN
            S("     "); N(nfile); S(" files copied and compared ("); N(nkb DIV 1024); S(" MB)"); IF nskip > 0 THEN S("; "); N(nskip); S(" had no room") END; Ln;
            S("  3  the Gate, in two places, and first in the boot list "); Ln;
            IF (nfile >= was) & GateToDisk(TRUE) THEN
              ok := Uefi.Flush(d); Ln; Pen1.Color(10); S("  Done. Toor7 has this disk for itself."); Ln; S("  Take the stick out and press a key: the laptop starts again, from its own disk."); Pen1.Color(7); Ln;
              WHILE Pen1.Key() = -1 DO Uefi.Stall(10000) END; NextStart(FALSE); Uefi.Reset
            ELSIF message[0] = 0X THEN message := "not all the files came to the disk: try again"
            END
          END;
          Ln; IF again THEN Pen1.Color(15) ELSE Pen1.Color(12) END; S("  "); S(message); Pen1.Color(7); Ln; Ln; S("  press a key"); IF Yes() THEN END; IF again THEN On(stick); k := Uefi.Pages(1, 4, -1); IF k # 0 THEN Pen1.Color(7); PutWord(k); IF Uefi.Write("\GATE.TXT", k, 8) THEN END END; NextStart(TRUE); Uefi.Reset END
        END
      END
    END
  END Whole;

  PROCEDURE Setup;   (* the page of the installer *)
    VAR k, a, w: INTEGER;
  BEGIN
    IF ~woken THEN woken := TRUE; Pen1.Clear; Pen1.Color(7); Ln; S("  Looking for all the disks ..."); Ln; Uefi.Wake; Scan; Set(otherName, otherTitle) END;   (* a firmware in a hurry shows only the first one *)
    Pen1.Clear; Pen1.Color(14); Ln; S("  Toor7 on the disk of this laptop"); Ln; Ln; k := 0; a := 0; w := 0;
    IF there THEN INC(k); a := k; Pen1.Color(15); S("  "); N(k); S("  Bring the Toor7 on the disk up to date from this stick"); Ln; Pen1.Color(7); S("       your own files there stay as they are"); Ln; Ln
    ELSIF target # -2 THEN INC(k); a := k; Pen1.Color(15); S("  "); N(k); S("  Next to "); S(otherTitle); Ln; Pen1.Color(7); S("       one folder on the boot partition. Deletes nothing, but there is little room for films"); Ln; Ln
    END;
    IF nd > 0 THEN INC(k); w := k; Pen1.Color(15); S("  "); N(k); S("  Toor7 alone: the whole disk is its own"); Ln; Pen1.Color(12); S("       everything on the disk is erased"); IF other # -2 THEN S(", "); S(otherTitle); S(" too") END; Pen1.Color(7); S(". It shows the disk and asks again first"); Ln; Ln
    ELSE S("     (Toor7 alone: I see no disk inside this laptop that it could have)"); Ln; Ln
    END;
    Pen1.Color(8); S("  A digit chooses, any other key = back"); Pen1.Color(7); Ln;
    REPEAT k := Pen1.Key(); IF k = -1 THEN Uefi.Stall(10000) END UNTIL k # -1;
    IF (a > 0) & (k = 48 + a) THEN Install ELSIF (w > 0) & (k = 48 + w) THEN Whole ELSE message := "nothing was changed" END
  END Setup;

  PROCEDURE NewGate;   (* an update left a newer Gate for the disk: GATE.NEW, next to limine.conf *)
    VAR p: Line; b, m, i: INTEGER; ok: BOOLEAN;
  BEGIN
    On(-1); Set(base, p); Add(p, "\GATE.NEW"); m := Uefi.Size(p);
    IF (m > 40000) & (m < 4000000) & (base[0] # 0X) THEN
      b := Uefi.Pages(m DIV Page + 1, 4, -1); ok := (b # 0) & (Uefi.Read(p, b, m) = m); IF ok THEN ok := (SYSTEM.GET8(b) = 4DH) & (SYSTEM.GET8(b + 1) = 5AH) END;
      IF ok THEN ok := FALSE; i := 0; WHILE ~ok & (i < m - 16) DO ok := (SYSTEM.GET32(b + i) = 726F6F54H) & (SYSTEM.GET32(b + i + 4) = 61472037H) & (SYSTEM.GET32(b + i + 8) = 31206574H); INC(i) END END;   (* "Toor7 Gate 1" *)
      IF ok THEN IF SameFile("\EFI\TOOR7\GATE.EFI", b, m) THEN ok := FALSE END END;   (* it is the one that is here already *)
      IF ok THEN   (* first the twin, then the one we start from: one of them is always whole *)
        IF alone THEN ok := WriteSame("\EFI\BOOT\BOOTX64.EFI", b, m) END; IF ok THEN ok := WriteSame("\EFI\TOOR7\GATE.EFI", b, m) END;
        IF ok THEN message := "the Gate on the disk is the new one from the next start on" ELSE message := "the new Gate could not be written: the old one stays" END
      END;
      IF Uefi.Delete(p) THEN END; IF b # 0 THEN Uefi.Free(b, m DIV Page + 1) END
    END
  END NewGate;

  PROCEDURE Request(): INTEGER;   (* what the kernel asked before it started again: 0 nothing, 1 off (good for 6 minutes), 2 the installer (it only opens a page: for an hour) *)
    VAR p: Line; b, m, r, i, y, mo, d, h, mi, x, day: INTEGER; ok: BOOLEAN;

    PROCEDURE Two(a: INTEGER): INTEGER; BEGIN RETURN (SYSTEM.GET8(a) - 48) * 10 + SYSTEM.GET8(a + 1) - 48 END Two;

  BEGIN r := 0;
    IF stick # -2 THEN
      On(stick); Set(base, p); Add(p, "\GATE.TXT"); m := Uefi.Size(p);
      IF m > 0 THEN
        b := Uefi.Pages(1, 4, -1); FOR i := 0 TO 1023 DO SYSTEM.PUT32(b + 4 * i, 0) END; IF m > 100 THEN m := 100 END; m := Uefi.Read(p, b, m); IF Uefi.Delete(p) THEN END;
        IF SYSTEM.GET8(b) = ORD("o") THEN r := 1 ELSIF SYSTEM.GET8(b) = ORD("i") THEN r := 2 END;
        i := 0; WHILE (i < 40) & (SYSTEM.GET8(b + i) # 10) DO INC(i) END; INC(i);   (* the second line: YYMMDDhhmm, the clock of the board *)
        IF (r > 0) & (SYSTEM.GET8(b + i) >= 48) & Uefi.Time(y, mo, d, h, mi) THEN
          day := Two(b + i + 4); x := (h * 60 + mi - Two(b + i + 6) * 60 - Two(b + i + 8)) MOD 1440; m := 6; IF r = 2 THEN m := 60 END; ok := (x <= m) & ((day = d) OR (h * 60 + mi < m)); IF ~ok THEN r := 0 END
        END;
        Uefi.Free(b, 1)
      END
    END
    RETURN r
  END Request;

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
      S("    - the folder \TOOR7 is deleted, "); Pen1.Color(12); S("with the music, pictures, films, books and shared files in it"); Pen1.Color(7); Ln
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
  message := ""; tb1 := 0; woken := FALSE; buf := 0; cmp := 0; alone := FALSE; nd := 0; FindModes; Pen1.Open;
  Pen1.Log("Toor7 Gate 1j");   (* these words must stay in the program: by them the phone app Stick 9 knows that the stick starts with the Gate, and which one *)
  FindVolumes(FALSE); IF fromDisk THEN NewGate END;
  r := Request(); IF r = 1 THEN Uefi.Off; message := "the firmware does not switch it off: hold the power button"; timeout := -1 ELSIF (r = 2) & ~CanInstall() THEN message := "the installer: I see no disk it could use (R looks again)"; timeout := -1 ELSIF r = 2 THEN Setup; FindVolumes(FALSE); timeout := -1 END;
  WHILE TRUE DO
    r := Choose();
    IF r = -3 THEN Setup; FindVolumes(FALSE)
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
END Gate1j.
