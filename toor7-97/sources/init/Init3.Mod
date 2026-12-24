MODULE Init3;  (* INIT 3b (24 Dec 2026, Toor7-97): in the colours of Byz7, the cube too: violet far away, gold near.
     INIT 3 (15 dec 2026): English edition of Init2 - the first program on top of the Toor7 kernel (on the stick: INIT.ELF;
     it is also inside the kernel, which writes it to the stick if it is missing).
     An ordinary Oberon program (Out, Screen, Clock, File, Math), compiled with OLLX and linked with rtu1.s
     (the ring 3 library): it knows nothing about the kernel, it asks for everything through system calls.
     It shows the 7x7x7 cube turning, the clock and what is written in HELLO.TXT (or the older SALUT.TXT) on the stick.
     Keys: x = crash on purpose (the kernel starts it again), q = quit.
     History: Init1 10.12.2026 (on Tor7), Init2 11.12.2026 (on Toor7).
     Pion & Claude, 10.12.2026 / 15.12.2026 *)

  IMPORT SYSTEM, Out, Screen, Clock, File, Math, Font1;

  CONST BACKGROUND = 16042AH; TITLE = 0F0C448H; TEXT = 0C9A75DH; FADED = 8C78A8H;

  VAR W, H, frames, t0, k0, key, n: INTEGER;
    hello: ARRAY 80 OF CHAR;
    line: ARRAY 80 OF CHAR; nl: INTEGER;
    finished: BOOLEAN;

  PROCEDURE L0; BEGIN nl := 0; line[0] := 0X END L0;
  PROCEDURE LS(s: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) & (nl < LEN(line) - 1) DO line[nl] := s[i]; INC(nl); INC(i) END; line[nl] := 0X
  END LS;
  PROCEDURE LN(v: INTEGER);
    VAR t: ARRAY 12 OF CHAR; k: INTEGER;
  BEGIN IF v < 0 THEN LS("-"); v := -v END;
    k := 0; REPEAT t[k] := CHR(ORD("0") + v MOD 10); v := v DIV 10; INC(k) UNTIL v = 0;
    WHILE (k > 0) & (nl < LEN(line) - 1) DO DEC(k); line[nl] := t[k]; INC(nl) END; line[nl] := 0X
  END LN;

  PROCEDURE ReadHello;   (* the first line of HELLO.TXT (or SALUT.TXT), if it is on the stick *)
    VAR f, c, i: INTEGER;
  BEGIN hello := "(no HELLO.TXT on the stick)";
    f := File.Open("HELLO.TXT");
    IF f < 0 THEN f := File.Open("SALUT.TXT") END;
    IF f >= 0 THEN
      i := 0; c := File.Read(f);
      WHILE (c >= 32) & (i < LEN(hello) - 1) DO hello[i] := CHR(c); INC(i); c := File.Read(f) END;
      hello[i] := 0X; File.Close(f)
    END
  END ReadHello;

  PROCEDURE Square(x, y, r, c: INTEGER);
    VAR a, b: INTEGER;
  BEGIN FOR a := -r TO r DO FOR b := -r TO r DO Screen.Put(x + b, y + a, c) END END
  END Square;

  PROCEDURE Cube(t: REAL);   (* 343 points, turned around the y and x axes *)
    VAR x, y, z, px, py, r, c: INTEGER; a, b, ca, sa, cb, sb, X, Y, Z, X2, Z2, Y2, s, d: REAL;
  BEGIN
    a := t * 0.7; b := 0.45 + 0.25 * Math.sin(t * 0.3);
    ca := Math.cos(a); sa := Math.sin(a); cb := Math.cos(b); sb := Math.sin(b);
    s := FLT(H) / 16.0;
    FOR z := 0 TO 6 DO FOR y := 0 TO 6 DO FOR x := 0 TO 6 DO
      X := FLT(x - 3); Y := FLT(y - 3); Z := FLT(z - 3);
      X2 := X * ca + Z * sa; Z2 := Z * ca - X * sa;
      Y2 := Y * cb - Z2 * sb; Z2 := Z2 * cb + Y * sb;
      d := 1.0 + Z2 / 14.0;
      px := W DIV 2 + FLOOR(X2 * s / d); py := H DIV 2 + 20 + FLOOR(Y2 * s / d);
      r := 2; IF Z2 < -1.0 THEN r := 3 END;
      n := FLOOR((5.2 - Z2) * 100.0 / 10.4); IF n < 0 THEN n := 0 ELSIF n > 100 THEN n := 100 END;
      c := ((90 + n * 142 DIV 100) * 256 + 44 + n * 146 DIV 100) * 256 + 142 - n * 52 DIV 100;
      IF (x = 3) & (y = 3) & (z = 3) THEN c := 0FFE9A8H; r := 5 END;
      Square(px, py, r, c)
    END END END
  END Cube;

BEGIN
  Out.String("Init3: the first program on Toor7, in ring 3"); Out.Ln;
  IF ~Screen.Open() THEN Out.String("Init3: no screen"); Out.Ln
  ELSE
    W := Screen.Width(); H := Screen.Height();
    ReadHello;
    t0 := Clock.Ms(); k0 := Screen.Read(16); frames := 0; key := -1; finished := FALSE;
    WHILE ~finished DO
      Screen.Fill(BACKGROUND);
      Cube(FLT(Clock.Ms() - t0) / 1000.0);
      Font1.Write(30, 24, "Init3", TITLE, 4);
      Font1.Write(30, 24 + 48, "the first program on the Toor7 kernel (ring 3, Oberon)", TEXT, 2);
      Font1.Write(30, 24 + 48 + 30, hello, TITLE, 2);
      L0; LN((Clock.Ms() - t0) DIV 1000); LS(" s   "); LN(frames); LS(" frames");
      IF key >= 0 THEN LS("   last key: "); LN(key) END;
      Font1.Write(30, H - 60, line, FADED, 2);
      Font1.Write(30, H - 30, "x = crash on purpose (the kernel restarts it)   q = quit", FADED, 2);
      Screen.Show; INC(frames);
      n := Screen.Read(16);
      IF n # k0 THEN
        k0 := n; key := Screen.Read(15);
        Out.String("Init3: key "); Out.Int(key, 0); Out.Ln;
        IF (key = ORD("x")) OR (key = ORD("X")) THEN
          Out.String("Init3: crashing on purpose (reading address 0)"); Out.Ln;
          n := SYSTEM.GET32(0)   (* address 0 belongs to the kernel: ring 3 may not read it -> exception *)
        ELSIF (key = ORD("q")) OR (key = ORD("Q")) THEN finished := TRUE
        END
      END;
      Clock.Wait(30)
    END;
    Out.String("Init3: stopping"); Out.Ln
  END
END Init3.
