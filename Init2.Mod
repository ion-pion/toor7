MODULE Init2;  (* INIT 2 (11 dec 2026): Init1 pe nucleul Toor7.
     INIT 1 (10 dec 2026): primul program peste nucleul Tor7 (pe stick: INIT.ELF).
     Un program Oberon obisnuit (Out, Ecran, Ceas, Fisier, Math), compilat cu OLLX si legat cu rtu23
     (biblioteca de inel 3): nu stie nimic de nucleu, cere totul prin apeluri de sistem.
     Arata cubul 7x7x7 rotindu-se, ceasul si ce scrie in SALUT.TXT de pe stick.
     Taste: x = cade intentionat (nucleul il porneste din nou), q = se termina.
     Pion & Claude, 10.12.2026 *)

  IMPORT SYSTEM, Out, Ecran, Ceas, Fisier, Math, Litere1;

  CONST FUNDAL = 0A1428H;

  VAR W, H, cadre, t0, k0, tasta, n: INTEGER;
    salut: ARRAY 80 OF CHAR;
    rand: ARRAY 80 OF CHAR; nr: INTEGER;
    terminat: BOOLEAN;

  PROCEDURE R0; BEGIN nr := 0; rand[0] := 0X END R0;
  PROCEDURE RS(s: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) & (nr < LEN(rand) - 1) DO rand[nr] := s[i]; INC(nr); INC(i) END; rand[nr] := 0X
  END RS;
  PROCEDURE RN(v: INTEGER);
    VAR t: ARRAY 12 OF CHAR; k: INTEGER;
  BEGIN IF v < 0 THEN RS("-"); v := -v END;
    k := 0; REPEAT t[k] := CHR(ORD("0") + v MOD 10); v := v DIV 10; INC(k) UNTIL v = 0;
    WHILE (k > 0) & (nr < LEN(rand) - 1) DO DEC(k); rand[nr] := t[k]; INC(nr) END; rand[nr] := 0X
  END RN;

  PROCEDURE CitesteSalut;   (* primul rand din SALUT.TXT, daca e pe stick *)
    VAR f, c, i: INTEGER;
  BEGIN salut := "(nu e SALUT.TXT pe stick)";
    f := Fisier.Deschide("SALUT.TXT");
    IF f >= 0 THEN
      i := 0; c := Fisier.Citeste(f);
      WHILE (c >= 32) & (i < LEN(salut) - 1) DO salut[i] := CHR(c); INC(i); c := Fisier.Citeste(f) END;
      salut[i] := 0X; Fisier.Gata(f)
    END
  END CitesteSalut;

  PROCEDURE Patrat(x, y, r, c: INTEGER);
    VAR a, b: INTEGER;
  BEGIN FOR a := -r TO r DO FOR b := -r TO r DO Ecran.Pune(x + b, y + a, c) END END
  END Patrat;

  PROCEDURE Cub(t: REAL);   (* 343 de puncte, rotite in jurul axelor y si x *)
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
      c := 40 + x * 30; c := c * 65536 + (40 + y * 30) * 256 + 60 + z * 28;
      IF (x = 3) & (y = 3) & (z = 3) THEN c := 0F0C040H; r := 5 END;
      Patrat(px, py, r, c)
    END END END
  END Cub;

BEGIN
  Out.String("Init2: primul program peste Toor7, in inelul 3"); Out.Ln;
  IF ~Ecran.Deschide() THEN Out.String("Init2: fara ecran"); Out.Ln
  ELSE
    W := Ecran.Latime(); H := Ecran.Inaltime();
    CitesteSalut;
    t0 := Ceas.Ms(); k0 := Ecran.Citeste(16); cadre := 0; tasta := -1; terminat := FALSE;
    WHILE ~terminat DO
      Ecran.Umple(FUNDAL);
      Cub(FLT(Ceas.Ms() - t0) / 1000.0);
      Litere1.Scrie(30, 24, "Init2", 0F0C040H, 4);
      Litere1.Scrie(30, 24 + 48, "primul program peste nucleul Toor7 (inelul 3, Oberon)", 0E0DCF0H, 2);
      Litere1.Scrie(30, 24 + 48 + 30, salut, 60D090H, 2);
      R0; RN((Ceas.Ms() - t0) DIV 1000); RS(" s   "); RN(cadre); RS(" cadre");
      IF tasta >= 0 THEN RS("   ultima tasta: "); RN(tasta) END;
      Litere1.Scrie(30, H - 60, rand, 8C84A8H, 2);
      Litere1.Scrie(30, H - 30, "x = cade intentionat (nucleul il porneste iar)   q = se termina", 8C84A8H, 2);
      Ecran.Arata; INC(cadre);
      n := Ecran.Citeste(16);
      IF n # k0 THEN
        k0 := n; tasta := Ecran.Citeste(15);
        Out.String("Init2: tasta "); Out.Int(tasta, 0); Out.Ln;
        IF (tasta = ORD("x")) OR (tasta = ORD("X")) THEN
          Out.String("Init2: cad intentionat (citesc de la adresa 0)"); Out.Ln;
          n := SYSTEM.GET32(0)   (* adresa 0 e a nucleului: inelul 3 n-are voie -> exceptie *)
        ELSIF (tasta = ORD("q")) OR (tasta = ORD("Q")) THEN terminat := TRUE
        END
      END;
      Ceas.Asteapta(30)
    END;
    Out.String("Init2: ma opresc"); Out.Ln
  END
END Init2.
