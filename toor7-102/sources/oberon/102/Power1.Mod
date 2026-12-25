MODULE Power1;  (* POWER 1 (25 dec 2026, Toor7-102): switching the laptop off, from Oberon. Pion's list: "for every day: a button to switch it off".
     Until now Toor7 could only start again. The way is the one of ACPI: the Gate tells where the tables of the board begin (its record for the
     kernel, +48); the table FACP says at which ports the power is; the name _S5_ in the tables written in AML says which number means "off".
     That number and the bit "sleep now" go to the port, and the board cuts the power.
     Not every board listens (some want a program of theirs to run first, and we do not run AML). Then the kernel leaves the word "off" for the Gate in
     GATE.TXT and starts again, and the Gate asks the firmware, which always knows how (Uefi.Off). In the same way "install" opens the installer.
     Names of the registers as in the ACPI specification.  Pion & Claude, 25.12.2026 *)

  IMPORT SYSTEM, Out, Clock, Sched1, KRuntime, Disk1, Fat9, Files2;

  CONST MT = 40;   (* tables with AML at most *)

  VAR fadt, nt: INTEGER; aml: ARRAY MT OF INTEGER;

  PROCEDURE G(a: INTEGER): INTEGER; BEGIN RETURN SYSTEM.GET32(a) END G;
  PROCEDURE B(a: INTEGER): INTEGER; BEGIN RETURN SYSTEM.GET8(a) END B;

  PROCEDURE Good(t: INTEGER): BOOLEAN;   (* a table with a length that can be *)
  BEGIN RETURN (t # 0) & (G(t + 4) >= 36) & (G(t + 4) < 4000000)
  END Good;

  PROCEDURE Tables;   (* the table of tables -> fadt, and those that may say _S5_ *)
    VAR r, root, step, i, t: INTEGER;
  BEGIN
    fadt := 0; nt := 0; r := KRuntime.Acpi();
    IF r = 0 THEN   (* another loader: where it was on the old boards *)
      i := 0E0000H; WHILE (r = 0) & (i < 100000H) DO IF (G(i) = 20445352H) & (G(i + 4) = 20525450H) THEN r := i END; i := i + 16 END
    END;
    IF r # 0 THEN IF (G(r) # 20445352H) OR (G(r + 4) # 20525450H) THEN r := 0 END END;   (* "RSD PTR " *)
    IF r # 0 THEN
      root := G(r + 16); step := 4; IF (B(r + 15) >= 2) & (G(r + 24) # 0) & (G(r + 28) = 0) THEN root := G(r + 24); step := 8 END;
      IF Good(root) THEN
        i := root + 36;
        WHILE i + step <= root + G(root + 4) DO
          t := G(i); IF step = 8 THEN IF G(i + 4) # 0 THEN t := 0 END END;
          IF Good(t) THEN
            IF G(t) = 50434146H THEN fadt := t   (* "FACP" *)
            ELSIF (G(t) = 54445353H) & (nt < MT - 1) THEN aml[nt] := t; INC(nt) END   (* "SSDT" *)
          END;
          i := i + step
        END
      END;
      IF fadt # 0 THEN   (* the DSDT *)
        t := 0; IF G(fadt + 4) >= 148 THEN IF G(fadt + 144) = 0 THEN t := G(fadt + 140) END END; IF ~Good(t) THEN t := G(fadt + 40) END;
        IF Good(t) THEN aml[nt] := t; INC(nt) END
      END
    END
  END Tables;

  PROCEDURE Value(VAR p: INTEGER): INTEGER;   (* a small number in AML *)
    VAR c, v: INTEGER;
  BEGIN c := B(p); v := -1; INC(p);
    IF c = 0AH THEN v := B(p); INC(p) ELSIF c = 0BH THEN v := B(p); p := p + 2 ELSIF c = 0CH THEN v := B(p); p := p + 4 ELSIF c < 2 THEN v := c END
    RETURN v
  END Value;

  PROCEDURE S5(VAR a, b: INTEGER): BOOLEAN;   (* Name (_S5_, Package () {a, b, ...}) *)
    VAR k, t, i, e, p: INTEGER; ok: BOOLEAN;
  BEGIN ok := FALSE; k := 0;
    WHILE ~ok & (k < nt) DO
      t := aml[k]; e := t + G(t + 4) - 12; i := t + 36;
      WHILE ~ok & (i < e) DO
        IF G(i) = 5F35535FH THEN
          IF ((B(i - 1) = 8) OR (B(i - 1) = 5CH) & (B(i - 2) = 8)) & (B(i + 4) = 12H) THEN
            p := i + 5; p := p + 1 + B(p) DIV 64; INC(p);   (* the length of the package, how many are in it *)
            a := Value(p); b := Value(p); ok := (a >= 0) & (a < 8); IF (b < 0) OR (b > 7) THEN b := a END
          END
        END;
        INC(i)
      END;
      INC(k)
    END
    RETURN ok
  END S5;

  PROCEDURE Port(o, x: INTEGER): INTEGER;   (* the port at fadt + o; if it is 0, the longer way of ACPI 2 at fadt + x (only ports) *)
    VAR r: INTEGER;
  BEGIN r := G(fadt + o); IF (r = 0) & (G(fadt + 4) >= x + 12) THEN IF (B(fadt + x) = 1) & (G(fadt + x + 8) = 0) THEN r := G(fadt + x + 4) END END; IF (r < 0) OR (r > 65535) THEN r := 0 END
    RETURN r
  END Port;

  PROCEDURE Quiet(p, n: INTEGER);   (* n / 2 bytes that tell what happened, n / 2 that let it wake the board: forget it all *)
    VAR i: INTEGER;
  BEGIN n := n DIV 2; IF (p > 0) & (n > 0) & (n <= 32) THEN FOR i := 0 TO n - 1 DO SYSTEM.OUT8(p + n + i, 0) END; FOR i := 0 TO n - 1 DO SYSTEM.OUT8(p + i, 0FFH) END END
  END Quiet;

  PROCEDURE Us(n: INTEGER);   (* about n microseconds, also with the interrupts off *)
    VAR i, x: INTEGER;
  BEGIN FOR i := 1 TO n DO x := SYSTEM.IN8(80H) END
  END Us;

  PROCEDURE Cut;   (* returns only if the board does not listen *)
    VAR a, b, pa, pb, smi, t0, f, v: INTEGER;
  BEGIN
    Tables;
    IF fadt = 0 THEN Out.String("Power1: no ACPI tables")
    ELSIF ~S5(a, b) THEN Out.String("Power1: the tables do not say _S5_")
    ELSE
      pa := Port(64, 172); pb := Port(68, 184); smi := G(fadt + 48);
      Out.String("Power1: off = "); Out.Int(a, 0); Out.String(" at port "); Out.Int(pa, 0);
      IF pa # 0 THEN
        IF ~ODD(SYSTEM.IN16(pa)) & (smi > 0) & (smi < 65536) & (B(fadt + 52) # 0) THEN   (* the board is not in the hands of ACPI yet: ask for it *)
          SYSTEM.OUT8(smi, B(fadt + 52)); t0 := Clock.Ms(); WHILE ~ODD(SYSTEM.IN16(pa)) & (Clock.Ms() - t0 < 3000) DO END; Out.String(", ACPI on")
        END;
        Out.Ln; f := KRuntime.Cli();
        v := Port(56, 148); IF (v # 0) & (B(fadt + 88) >= 4) THEN SYSTEM.OUT16(v + B(fadt + 88) DIV 2, 0); SYSTEM.OUT16(v, SYSTEM.IN16(v)) END;
        v := Port(60, 160); IF (v # 0) & (B(fadt + 88) >= 4) THEN SYSTEM.OUT16(v + B(fadt + 88) DIV 2, 0); SYSTEM.OUT16(v, SYSTEM.IN16(v)) END;
        Quiet(Port(80, 220), B(fadt + 92)); Quiet(Port(84, 232), B(fadt + 93));
        v := SYSTEM.IN16(pa) MOD 65536; v := v DIV 16384 * 16384 + v MOD 1024; SYSTEM.OUT16(pa, v + a * 1024);
        IF pb # 0 THEN t0 := SYSTEM.IN16(pb) MOD 65536; t0 := t0 DIV 16384 * 16384 + t0 MOD 1024; SYSTEM.OUT16(pb, t0 + b * 1024) END;
        SYSTEM.OUT16(pa, v + a * 1024 + 8192); IF pb # 0 THEN SYSTEM.OUT16(pb, t0 + b * 1024 + 8192) END;
        Us(2500000); KRuntime.Flags(f)
      END
    END;
    Out.Ln
  END Cut;

  PROCEDURE Cmos(r: INTEGER): INTEGER;
  BEGIN SYSTEM.OUT8(70H, r); RETURN SYSTEM.IN8(71H)
  END Cmos;

  PROCEDURE Tell*(what: ARRAY OF CHAR): BOOLEAN;   (* a word for the Gate, with the hour of the board: it is good only for a few minutes *)
    VAR h, i: INTEGER; ok: BOOLEAN;

    PROCEDURE Two(h, r: INTEGER);   (* the clock of the board counts in BCD *)
      VAR v: INTEGER;
    BEGIN v := Cmos(r); Fat9.Write(h, 48 + v DIV 16 MOD 16); Fat9.Write(h, 48 + v MOD 16)
    END Two;

  BEGIN ok := FALSE;
    IF Fat9.mounted THEN
      Sched1.Lock; h := Fat9.Create("GATE.TXT");
      IF h >= 0 THEN i := 0; WHILE (i < LEN(what)) & (what[i] # 0X) DO Fat9.Write(h, ORD(what[i])); INC(i) END; Fat9.Write(h, 10); Two(h, 9); Two(h, 8); Two(h, 7); Two(h, 4); Two(h, 2); Fat9.Write(h, 10); Fat9.Close(h); ok := Fat9.closedOk END;
      Sched1.Unlock
    END
    RETURN ok
  END Tell;

  PROCEDURE Off*;   (* everything that was closed is on the stick or on the disk already *)
    VAR ok: BOOLEAN;
  BEGIN
    IF Files2.OnDisk() THEN Sched1.Lock; ok := Disk1.Rest(); Sched1.Unlock END;
    Cut;
    IF Tell("off") THEN Out.String("Power1: the board did not listen: the Gate will do it") ELSE Out.String("Power1: the board did not listen: hold the power button") END; Out.Ln;
    Clock.Wait(300)
  END Off;

BEGIN fadt := 0; nt := 0
END Power1.
