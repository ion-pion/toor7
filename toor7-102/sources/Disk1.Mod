MODULE Disk1;  (* DISK 1 (23 dec 2026, Toor7-91): the internal disk of the laptop (SATA, through AHCI), in Oberon.
     Pion: "I would need an installer too" - so Toor7 has to live without the stick.
     Library: Start (finds the disks), Use (choose one), Sectors (read / write, at most 128 sectors of 512), Flush, Fence.
     The disk also holds another system (Fedora ...), so the driver is careful:
       - nothing is written before Fence says between which sectors we may write; a write outside is refused, and counted;
       - every command is tried 3 times, and what fails is told to the one who asked;
       - the controller is not reset, the disks are not formatted, no other command than read, write, flush and identify.
     Sectors are numbered in 31 bits: the first terabyte of a disk. No interrupts: we ask until the command is done.
     Register names as in the AHCI 1.3 specification.  Pion & Claude, 23.12.2026 *)

  IMPORT SYSTEM, Clock, Out;

  CONST
    ND* = 4;               (* disks at most *)
    CLB = 0; CLBU = 4; FB = 8; FBU = 12; IST = 16; IE = 20; CMD = 24; TFD = 32; SIG = 36; SSTS = 40; SCTL = 44; SERR = 48; CI = 56;

  VAR
    n*: INTEGER;                              (* how many disks *)
    port: ARRAY ND OF INTEGER;                (* the registers of the port of disk k *)
    size*: ARRAY ND OF INTEGER;               (* in sectors; at most 7FFFFFFFH *)
    model*: ARRAY ND OF ARRAY 44 OF CHAR;
    list, fis, tab, idn: ARRAY ND OF INTEGER; (* the memory the controller works in *)
    cur*: INTEGER;                            (* the disk in use; -1 none *)
    lo, hi: INTEGER;                          (* the fence: writes only in [lo, hi) *)
    refused*, errors*: INTEGER;
    found*: INTEGER;                          (* AHCI controllers seen; other disk controllers: *)
    other*: INTEGER;                          (* class 01xx that is not AHCI (IDE, RAID, NVMe): class DIV 256 of the last one *)

  PROCEDURE R(a: INTEGER): INTEGER;
  BEGIN RETURN SYSTEM.GET32(a)
  END R;

  PROCEDURE W(a, v: INTEGER);
  BEGIN SYSTEM.PUT32(a, v)
  END W;

  PROCEDURE Bit(x, k: INTEGER): BOOLEAN;
  BEGIN RETURN ODD(ASR(x, k))
  END Bit;

  PROCEDURE Set1(a, k: INTEGER);   (* bit k of register a *)
    VAR x: INTEGER;
  BEGIN x := R(a); IF ~Bit(x, k) THEN W(a, x + LSL(1, k)) END
  END Set1;

  PROCEDURE Set0(a, k: INTEGER);
    VAR x: INTEGER;
  BEGIN x := R(a); IF Bit(x, k) THEN W(a, x - LSL(1, k)) END
  END Set0;

  PROCEDURE Until0(a, k, ms: INTEGER): BOOLEAN;   (* waits until bit k of register a is 0 *)
    VAR t0: INTEGER;
  BEGIN t0 := Clock.Ms(); WHILE Bit(R(a), k) & (Clock.Ms() - t0 < ms) DO END
    RETURN ~Bit(R(a), k)
  END Until0;

  PROCEDURE Pci(b, s, f, reg: INTEGER): INTEGER;
  BEGIN SYSTEM.OUT32(0CF8H, LSL(1, 31) + b * 65536 + s * 2048 + f * 256 + reg)
    RETURN SYSTEM.IN32(0CFCH)
  END Pci;

  PROCEDURE PciWrite(b, s, f, reg, v: INTEGER);
  BEGIN SYSTEM.OUT32(0CF8H, LSL(1, 31) + b * 65536 + s * 2048 + f * 256 + reg); SYSTEM.OUT32(0CFCH, v)
  END PciWrite;

  (* ---------- one port ---------- *)

  PROCEDURE Halt(p: INTEGER): BOOLEAN;   (* the port stops taking commands and answers *)
    VAR ok: BOOLEAN;
  BEGIN
    Set0(p + CMD, 0); ok := Until0(p + CMD, 15, 600);
    Set0(p + CMD, 4); RETURN ok & Until0(p + CMD, 14, 600)
  END Halt;

  PROCEDURE Go(p, k: INTEGER): BOOLEAN;   (* our memory, clean errors, on *)
    VAR ok: BOOLEAN; t0: INTEGER;
  BEGIN
    ok := Halt(p);
    IF ok THEN
      W(p + CLB, list[k]); W(p + CLBU, 0); W(p + FB, fis[k]); W(p + FBU, 0);
      W(p + IE, 0); W(p + SERR, -1); W(p + IST, -1);
      Set1(p + CMD, 4);
      t0 := Clock.Ms(); WHILE (Bit(R(p + TFD), 7) OR Bit(R(p + TFD), 3)) & (Clock.Ms() - t0 < 10000) DO END;   (* a disk that slept wakes up *)
      ok := ~Bit(R(p + TFD), 7) & ~Bit(R(p + TFD), 3);
      IF ok THEN Set1(p + CMD, 0) END
    END
    RETURN ok
  END Go;

  PROCEDURE Do(k, cmd, lba, cnt, adr: INTEGER; writing: BOOLEAN): BOOLEAN;   (* one ATA command with cnt sectors at adr (0: no data) *)
    VAR p, h, t, t0, i: INTEGER; ok, done: BOOLEAN;
  BEGIN
    p := port[k]; h := list[k]; t := tab[k];
    FOR i := 0 TO 31 DO W(t + i * 4, 0) END;
    W(t, 27H + 80H * 256 + cmd * 65536);
    W(t + 4, lba MOD 1000000H + 40000000H);        (* LBA 0..23, device: LBA mode *)
    W(t + 8, ASR(lba, 24) MOD 128);                (* LBA 24..30 *)
    W(t + 12, cnt);
    i := 5; IF writing THEN i := i + 64 END; IF cnt > 0 THEN i := i + 65536 END;
    W(h, i); W(h + 4, 0); W(h + 8, t); W(h + 12, 0);
    IF cnt > 0 THEN W(t + 128, adr); W(t + 132, 0); W(t + 136, 0); W(t + 140, cnt * 512 - 1) END;
    W(p + IST, -1); W(p + SERR, -1);
    W(p + CI, 1); t0 := Clock.Ms(); done := FALSE; ok := FALSE;
    WHILE ~done DO
      IF Bit(R(p + IST), 30) OR Bit(R(p + IST), 29) OR Bit(R(p + IST), 28) OR Bit(R(p + IST), 27) THEN done := TRUE   (* task file error, bus errors *)
      ELSIF ~Bit(R(p + CI), 0) THEN done := TRUE; ok := ~Bit(R(p + TFD), 0) & ~Bit(R(p + TFD), 5)
      ELSIF Clock.Ms() - t0 > 12000 THEN done := TRUE
      END
    END
    RETURN ok
  END Do;

  PROCEDURE Retry(k, cmd, lba, cnt, adr: INTEGER; writing: BOOLEAN): BOOLEAN;
    VAR i: INTEGER; ok: BOOLEAN;
  BEGIN ok := FALSE; i := 0;
    WHILE ~ok & (i < 3) DO
      ok := Do(k, cmd, lba, cnt, adr, writing); INC(i);
      IF ~ok THEN INC(errors); IF ~Go(port[k], k) THEN i := 3 END END
    END
    RETURN ok
  END Retry;

  PROCEDURE Identify(k: INTEGER): BOOLEAN;
    VAR ok: BOOLEAN; i, j, a: INTEGER;
  BEGIN a := idn[k];
    ok := Retry(k, 0ECH, 0, 1, a, FALSE);
    IF ok THEN
      FOR i := 0 TO 19 DO   (* the letters of a word come swapped *)
        model[k][2 * i] := CHR(SYSTEM.GET8(a + 54 + 2 * i + 1)); model[k][2 * i + 1] := CHR(SYSTEM.GET8(a + 54 + 2 * i))
      END;
      j := 40; WHILE (j > 0) & (model[k][j - 1] <= " ") DO DEC(j) END; model[k][j] := 0X;
      ok := Bit(SYSTEM.GET8(a + 167), 2);          (* LBA48 (word 83, bit 10) *)
      size[k] := R(a + 200); IF (R(a + 204) # 0) OR (size[k] < 0) THEN size[k] := 7FFFFFFFH END;
      ok := ok & (size[k] > 0) & (Bit(SYSTEM.GET8(a + 213), 4) = FALSE)   (* sectors of 512, not 4096 (word 106, bit 12) *)
    END
    RETURN ok
  END Identify;

  (* ---------- the controllers ---------- *)

  PROCEDURE Controller(b, s, f, mem: INTEGER);
    VAR abar, pi, p, i, t0, m: INTEGER; there: BOOLEAN;
  BEGIN
    INC(found);
    abar := Pci(b, s, f, 24H); abar := abar - abar MOD 16;
    IF abar # 0 THEN
      i := Pci(b, s, f, 4) MOD 65536; IF ~Bit(i, 1) THEN i := i + 2 END; IF ~Bit(i, 2) THEN i := i + 4 END; PciWrite(b, s, f, 4, i);
      Set1(abar + 4, 31);                          (* AHCI mode *)
      IF Bit(R(abar + 24H), 0) & Bit(R(abar + 28H), 0) THEN   (* the BIOS still holds it: we ask for it *)
        Set1(abar + 28H, 1); there := Until0(abar + 28H, 0, 1000)
      END;
      Set0(abar + 4, 1);                           (* no interrupts *)
      pi := R(abar + 12);
      FOR i := 0 TO 31 DO
        IF Bit(pi, i) & (n < ND) THEN
          p := abar + 100H + i * 80H;
          IF R(p + SSTS) MOD 16 = 0 THEN           (* nobody yet: power on, a short wait *)
            Set1(p + CMD, 2); Set1(p + CMD, 1);
            t0 := Clock.Ms(); WHILE (R(p + SSTS) MOD 16 # 3) & (Clock.Ms() - t0 < 30) DO END
          END;
          IF R(p + SSTS) MOD 16 = 3 THEN
            m := mem + n * 1000H; port[n] := p;
            list[n] := m; fis[n] := m + 400H; tab[n] := m + 800H; idn[n] := m + 0A00H;
            FOR t0 := 0 TO 1023 DO W(m + t0 * 4, 0) END;
            IF Go(p, n) & (R(p + SIG) = 101H) THEN IF Identify(n) THEN INC(n) END END   (* 101H = a disk; a DVD answers EB140101H *)
          END
        END
      END
    END
  END Controller;

  PROCEDURE Start*(mem: INTEGER);   (* mem: 16 KB below 4 GB, aligned to 4 KB *)
    VAR b, s, f, c, top: INTEGER;
  BEGIN
    n := 0; cur := -1; lo := 0; hi := 0; refused := 0; errors := 0; found := 0; other := 0;
    FOR b := 0 TO 15 DO FOR s := 0 TO 31 DO
      top := 0; IF (Pci(b, s, 0, 0) MOD 65536 # 0FFFFH) & Bit(Pci(b, s, 0, 0CH), 23) THEN top := 7 END;   (* more than one function *)
      FOR f := 0 TO top DO
        IF Pci(b, s, f, 0) MOD 65536 # 0FFFFH THEN
          c := ASR(Pci(b, s, f, 8), 8) MOD 1000000H;
          IF c = 010601H THEN Controller(b, s, f, mem) ELSIF c DIV 65536 = 1 THEN other := c DIV 256 END
        END
      END
    END END
  END Start;

  (* ---------- for the file system ---------- *)

  PROCEDURE Use*(k: INTEGER);   (* from now on disk k; nothing may be written until Fence *)
  BEGIN IF (k >= 0) & (k < n) THEN cur := k ELSE cur := -1 END; lo := 0; hi := 0
  END Use;

  PROCEDURE Fence*(first, count: INTEGER);   (* writes only here *)
  BEGIN lo := first; hi := first + count; IF (first <= 0) OR (count <= 0) OR (hi < first) THEN lo := 0; hi := 0 END
  END Fence;

  PROCEDURE Sectors*(writing: BOOLEAN; lba, cnt, adr: INTEGER): BOOLEAN;
    VAR ok: BOOLEAN; c: INTEGER;
  BEGIN
    ok := (cur >= 0) & (lba >= 0) & (cnt > 0) & (cnt <= 128); IF ok THEN ok := lba <= size[cur] - cnt END;
    IF ok & writing & ((lba < lo) OR (lba + cnt > hi)) THEN
      ok := FALSE; INC(refused); Out.String("Disk1: REFUSED a write outside our partition: sector "); Out.Int(lba, 0); Out.Ln
    END;
    IF ok THEN IF writing THEN c := 35H ELSE c := 25H END; ok := Retry(cur, c, lba, cnt, adr, writing) END   (* READ / WRITE DMA EXT *)
    RETURN ok
  END Sectors;

  PROCEDURE Flush*(): BOOLEAN;   (* what the disk still holds in its own memory goes onto the plates *)
  BEGIN RETURN (cur >= 0) & Retry(cur, 0EAH, 0, 0, 0, FALSE)
  END Flush;

  PROCEDURE Rest*(): BOOLEAN;   (* Toor7-102: the power goes: everything onto the plates, then the heads to their place (STANDBY IMMEDIATE) *)
  BEGIN RETURN Flush() & Do(cur, 0E0H, 0, 0, 0, FALSE)
  END Rest;

BEGIN n := 0; cur := -1; lo := 0; hi := 0
END Disk1.
