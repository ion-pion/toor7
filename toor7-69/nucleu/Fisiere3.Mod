MODULE Fisiere3;  (* FISIERE 3 (14 dec 2026): Fisiere2 peste Fat7; un nume care incepe cu ":" e o cale de la
     radacina stickului (":PIXIPOGO/A", ":EFI"), fara PIXIPOGO/ pus in fata - pentru programele Linux. Noi: InfoS, ElementS,
     Pozitie, Marime, FaDosarS, StergeS.
     FISIERE 2 (11 dec 2026): Fisiere1 peste Fat7.
     FISIERE 1 (10 dec 2026): fisierele nucleului Tor7, in Oberon (pana acum: fopen / fgetc / fputc /
     fclose / remove din runtime-ul metal17, C, care tinea totul in memorie si scria pe stick din cand in cand).
     Acum: daca e stick, fisierele se citesc si se scriu direct pe el, prin Fat7 (USB + FAT32, tot Oberon);
       un fisier scris apare pe stick cand se inchide (fclose) - nu mai e nimic de pierdut la o oprire brusca.
       Numele fara "/" merg in PIXIPOGO/ (ca inainte).
     Fara stick (QEMU, sau stick fara FAT32): fisierele raman in memorie, ca inainte.
     Manerele 1..MH ajung in C ca FILE* (numere mici). Pion & Claude, 10.12.2026 *)

  IMPORT SYSTEM, Out, Fat7, Nucleu30;

  CONST
    MH = 40;    (* fisiere deschise deodata *)
    MR = 64;    (* fisiere in memorie (fara stick) *)
    LIBER = 0; FCIT = 1; FSCR = 2; RCIT = 3; RSCR = 4;

  VAR
    pornit, stick: BOOLEAN;
    fel, fh, poz: ARRAY MH + 1 OF INTEGER;           (* manerul: ce e, manerul din Fat7 / fisierul din memorie, pozitia *)
    rNume: ARRAY MR OF ARRAY 64 OF CHAR;              (* fisierele din memorie *)
    rAdr, rLung, rCap: ARRAY MR OF INTEGER;

  PROCEDURE Nume(a: INTEGER; VAR s: ARRAY OF CHAR);   (* sir C -> cale pe stick ("NUME" -> "PIXIPOGO/NUME"; ":A/B" -> "A/B") *)
    VAR i, k, c: INTEGER; bara: BOOLEAN;
  BEGIN
    k := 0;
    IF SYSTEM.GET8(a) = ORD(":") THEN   (* cale de la radacina, asa cum e *)
      INC(a)
    ELSE
      WHILE SYSTEM.GET8(a) = ORD("/") DO INC(a) END;
      bara := FALSE; i := 0; c := SYSTEM.GET8(a);
      WHILE c # 0 DO IF c = ORD("/") THEN bara := TRUE END; INC(i); c := SYSTEM.GET8(a + i) END;
      IF ~bara THEN
        s[0] := "P"; s[1] := "I"; s[2] := "X"; s[3] := "I"; s[4] := "P"; s[5] := "O"; s[6] := "G"; s[7] := "O"; s[8] := "/"; k := 9
      END
    END;
    i := 0; c := SYSTEM.GET8(a);
    WHILE (c # 0) & (k < LEN(s) - 1) DO s[k] := CHR(c); INC(k); INC(i); c := SYSTEM.GET8(a + i) END;
    s[k] := 0X
  END Nume;

  PROCEDURE Egal(a, b: ARRAY OF CHAR): BOOLEAN;
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(a)) & (i < LEN(b)) & (a[i] # 0X) & (a[i] = b[i]) DO INC(i) END
    RETURN ((i = LEN(a)) OR (a[i] = 0X)) & ((i = LEN(b)) OR (b[i] = 0X))
  END Egal;

  PROCEDURE Porneste;   (* prima oara: cautam stickul *)
    VAR ok: BOOLEAN;
  BEGIN
    IF ~pornit THEN
      pornit := TRUE;
      stick := Fat7.Monteaza();
      IF stick THEN ok := Fat7.FaDosar("PIXIPOGO");
        Out.String("Fisiere1: stickul e montat; fisierele merg direct pe el, in PIXIPOGO/"); Out.Ln
      ELSE Out.String("Fisiere1: fara stick FAT32; fisierele raman in memorie"); Out.Ln
      END
    END
  END Porneste;

  PROCEDURE Liber(): INTEGER;
    VAR h: INTEGER;
  BEGIN h := 1; WHILE (h <= MH) & (fel[h] # LIBER) DO INC(h) END; IF h > MH THEN h := 0 END
    RETURN h
  END Liber;

  PROCEDURE Gaseste(s: ARRAY OF CHAR): INTEGER;   (* fisierul din memorie cu numele s, -1 = nu e *)
    VAR i, r: INTEGER;
  BEGIN r := -1; FOR i := 0 TO MR - 1 DO IF (r < 0) & (rNume[i][0] # 0X) & Egal(rNume[i], s) THEN r := i END END
    RETURN r
  END Gaseste;

  (* adrNume: sir C; scrie: TRUE = fisier nou (sau rescris). Intoarce manerul 1..MH, 0 = nu merge *)
  PROCEDURE Deschide*(adrNume: INTEGER; scrie: BOOLEAN): INTEGER;
    VAR h, k, i: INTEGER; s: ARRAY 256 OF CHAR;
  BEGIN
    Porneste; Nume(adrNume, s); h := Liber();
    IF h > 0 THEN
      IF stick THEN
        IF scrie THEN k := Fat7.Creeaza(s); fel[h] := FSCR ELSE k := Fat7.Deschide(s); fel[h] := FCIT END;
        IF k < 0 THEN fel[h] := LIBER; h := 0 ELSE fh[h] := k; poz[h] := 0 END
      ELSE
        k := Gaseste(s);
        IF scrie THEN
          IF k < 0 THEN i := 0; WHILE (i < MR) & (rNume[i][0] # 0X) DO INC(i) END;
            IF i < MR THEN k := i; FOR i := 0 TO 63 DO rNume[k][i] := s[i] END; rNume[k][63] := 0X; rAdr[k] := 0; rCap[k] := 0 END
          END;
          IF k >= 0 THEN rLung[k] := 0; fel[h] := RSCR END
        ELSIF k >= 0 THEN fel[h] := RCIT
        END;
        IF k < 0 THEN h := 0 ELSE fh[h] := k; poz[h] := 0 END
      END
    END
    RETURN h
  END Deschide;

  PROCEDURE Bun(h: INTEGER): BOOLEAN;
  BEGIN RETURN (h >= 1) & (h <= MH) & (fel[h] # LIBER)
  END Bun;

  PROCEDURE Citeste*(h: INTEGER): INTEGER;   (* urmatorul octet, -1 la sfarsit *)
    VAR r, k: INTEGER;
  BEGIN r := -1;
    IF Bun(h) THEN
      IF fel[h] = FCIT THEN r := Fat7.Citeste(fh[h])
      ELSIF fel[h] = RCIT THEN k := fh[h]; IF poz[h] < rLung[k] THEN r := SYSTEM.GET8(rAdr[k] + poz[h]); INC(poz[h]) END
      END
    END
    RETURN r
  END Citeste;

  PROCEDURE Scrie*(h, b: INTEGER): INTEGER;   (* b, sau -1 daca nu merge *)
    VAR r, k, nc, na, i: INTEGER;
  BEGIN r := -1;
    IF Bun(h) THEN
      IF fel[h] = FSCR THEN Fat7.Scrie(fh[h], b MOD 256); r := b MOD 256
      ELSIF fel[h] = RSCR THEN
        k := fh[h];
        IF rLung[k] = rCap[k] THEN   (* crestem bucata *)
          IF rCap[k] = 0 THEN nc := 4096 ELSIF rCap[k] < 400000H THEN nc := rCap[k] * 2 ELSE nc := rCap[k] + 400000H END;   (* peste 4 MB: cate 4 MB *)
          na := Nucleu30.Aloca(nc);
          IF na # 0 THEN
            FOR i := 0 TO rLung[k] - 1 DO SYSTEM.PUT8(na + i, SYSTEM.GET8(rAdr[k] + i)) END;
            IF rAdr[k] # 0 THEN Nucleu30.Elibereaza(rAdr[k]) END;
            rAdr[k] := na; rCap[k] := nc
          END
        END;
        IF rLung[k] < rCap[k] THEN SYSTEM.PUT8(rAdr[k] + rLung[k], b MOD 256); INC(rLung[k]); r := b MOD 256 END
      END
    END
    RETURN r
  END Scrie;

  PROCEDURE Inchide*(h: INTEGER);
  BEGIN
    IF Bun(h) THEN
      IF (fel[h] = FCIT) OR (fel[h] = FSCR) THEN Fat7.Inchide(fh[h]) END;
      fel[h] := LIBER
    END
  END Inchide;

  PROCEDURE Sterge*(adrNume: INTEGER): BOOLEAN;
    VAR s: ARRAY 256 OF CHAR; k: INTEGER; ok: BOOLEAN;
  BEGIN
    Porneste; Nume(adrNume, s);
    IF stick THEN ok := Fat7.Sterge(s)
    ELSE k := Gaseste(s); ok := k >= 0;
      IF ok THEN rNume[k][0] := 0X; IF rAdr[k] # 0 THEN Nucleu30.Elibereaza(rAdr[k]) END; rAdr[k] := 0; rCap[k] := 0; rLung[k] := 0 END
    END
    RETURN ok
  END Sterge;

  (* ---------- FISIERE 3: pentru programele Linux (cai de la radacina, fara ":") ---------- *)

  PROCEDURE InfoS*(s: ARRAY OF CHAR; VAR sz, dosar: INTEGER): BOOLEAN;
    VAR k: INTEGER; ok: BOOLEAN;
  BEGIN Porneste;
    IF stick THEN ok := Fat7.Info(s, sz, dosar)
    ELSE k := Gaseste(s); ok := k >= 0; dosar := 0; sz := 0; IF ok THEN sz := rLung[k] END
    END
    RETURN ok
  END InfoS;

  PROCEDURE ElementS*(s: ARRAY OF CHAR; k: INTEGER; VAR nume: ARRAY OF CHAR; VAR sz, dosar: INTEGER): BOOLEAN;
    VAR ok: BOOLEAN;
  BEGIN Porneste; ok := stick & Fat7.Element(s, k, nume, sz, dosar)
    RETURN ok
  END ElementS;

  PROCEDURE Pozitie*(h, p: INTEGER): INTEGER;   (* p < 0: doar unde e; doar fisierele deschise pentru citit se pot muta *)
    VAR r: INTEGER;
  BEGIN r := -1;
    IF Bun(h) THEN
      IF (fel[h] = FCIT) OR (fel[h] = FSCR) THEN r := Fat7.Pozitie(fh[h], p)
      ELSIF fel[h] = RCIT THEN IF p >= 0 THEN IF p > rLung[fh[h]] THEN p := rLung[fh[h]] END; poz[h] := p END; r := poz[h]
      ELSE r := rLung[fh[h]]
      END
    END
    RETURN r
  END Pozitie;

  PROCEDURE Marime*(h: INTEGER): INTEGER;
    VAR r: INTEGER;
  BEGIN r := -1;
    IF Bun(h) THEN IF (fel[h] = FCIT) OR (fel[h] = FSCR) THEN r := Fat7.Marime(fh[h]) ELSE r := rLung[fh[h]] END END
    RETURN r
  END Marime;

  PROCEDURE FaDosarS*(s: ARRAY OF CHAR): BOOLEAN;
  BEGIN Porneste
    RETURN stick & Fat7.FaDosar(s)
  END FaDosarS;

  PROCEDURE StergeS*(s: ARRAY OF CHAR): BOOLEAN;
  BEGIN Porneste
    RETURN stick & Fat7.Sterge(s)
  END StergeS;

  PROCEDURE PeStick*(): BOOLEAN;   (* fisierele merg pe stick? *)
  BEGIN Porneste; RETURN stick
  END PeStick;

END Fisiere3.
