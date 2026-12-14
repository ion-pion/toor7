MODULE Lipici7;  (* LIPICI 7 (14 dec 2026): Lipici6 cu Elf3.
     LIPICI 6 (14 dec 2026): Lipici5 cu Retea14.
     LIPICI 5 (14 dec 2026): Lipici4 cu Retea13.
     LIPICI 4 (14 dec 2026): Lipici3 cu Elf2 (si programe Linux).
     LIPICI 3 (14 dec 2026): Lipici1 cu Retea13 (reteaua in cub).
     LIPICI 1 (11 dec 2026): sarcinile mici ale nucleului, in Oberon (pana acum: plan48.c, C):
       Panouri - de ~60 de ori pe secunda: intrarea, "porneste=" de pe linia de pornire (o data), panourile (Panou2)
       Cub     - Cub (Cub3) pe portul serial COM2: mesajele 9P vin si pleaca pe 0x2F8
       Retea   - dupa ce Cub e gata: reteaua (Retea13), care nu se mai intoarce cat merge placa
       CuRetea - "cubretea" pe linia de pornire?
     Le porneste assembly-ul (plan19_porneste, in lipici49.s). Pion & Claude, 11.12.2026 *)

  IMPORT SYSTEM, Out, Plan3, Cub3, Retea14, Panou2, Elf3, Nucleu33, Nucleu40;

  CONST COM2 = 2F8H; MSIZE = 8192;

  VAR
    pornit*: BOOLEAN;     (* nucleul a desenat primul cadru (sau au trecut 5 s): Cub si porneste= pot incepe *)
    nob: INTEGER;         (* cate lucruri are Cub dupa pornire *)
    rx, tx: ARRAY MSIZE DIV 4 OF INTEGER;
    nume: ARRAY 64 OF CHAR;

  PROCEDURE Contine(w: ARRAY OF CHAR): BOOLEAN;   (* linia de pornire contine w? *)
    VAR a, i, k: INTEGER; da: BOOLEAN;
  BEGIN a := Nucleu33.Linie(); da := FALSE; i := 0;
    WHILE ~da & (SYSTEM.GET8(a + i) # 0) DO
      k := 0; WHILE (k < LEN(w)) & (w[k] # 0X) & (SYSTEM.GET8(a + i + k) = ORD(w[k])) DO INC(k) END;
      da := (k = LEN(w)) OR (w[k] = 0X); INC(i)
    END
    RETURN da
  END Contine;

  PROCEDURE CuRetea*(): BOOLEAN; BEGIN RETURN Contine("cubretea") END CuRetea;

  PROCEDURE PornesteLinie;   (* "porneste=NUME.ELF" (de cel mult 8 ori) *)
    VAR a, i, k, nr, id: INTEGER; w: ARRAY 12 OF CHAR;
  BEGIN a := Nucleu33.Linie(); i := 0; nr := 0; w := "porneste=";
    WHILE (SYSTEM.GET8(a + i) # 0) & (nr < 8) DO
      k := 0; WHILE (w[k] # 0X) & (SYSTEM.GET8(a + i + k) = ORD(w[k])) DO INC(k) END;
      IF w[k] = 0X THEN
        i := i + k; k := 0;
        WHILE (SYSTEM.GET8(a + i) # 0) & (SYSTEM.GET8(a + i) # ORD(" ")) & (k < 63) DO nume[k] := CHR(SYSTEM.GET8(a + i)); INC(k); INC(i) END;
        nume[k] := 0X;
        id := Elf3.Porneste(SYSTEM.ADR(nume[0]), 10);
        Out.String("metal22: porneste="); Out.String(nume); Out.String(" -> "); Out.Int(id, 0); Out.Ln;
        INC(nr)
      ELSE INC(i)
      END
    END
  END PornesteLinie;

  PROCEDURE Panouri*;
  BEGIN
    WHILE TRUE DO
      Plan3.Dormi(15);
      Nucleu40.Intrare;                      (* nucleul isi citeste singur tastatura si mouse-ul *)
      IF ~pornit & (Nucleu40.ArePix() OR (Plan3.Batai() > 5000)) THEN pornit := TRUE; PornesteLinie END;
      Panou2.Pas                             (* F1..F8, swipe, celulele, cadrele zanelor *)
    END
  END Panouri;

  PROCEDURE Scrie(n: INTEGER);   (* raspunsul lui Cub pe COM2 *)
    VAR i, t: INTEGER;
  BEGIN
    FOR i := 0 TO n - 1 DO
      t := 100000; WHILE ~ODD(SYSTEM.IN8(COM2 + 5) DIV 32) & (t > 0) DO DEC(t) END;
      SYSTEM.OUT8(COM2, SYSTEM.GET8(SYSTEM.ADR(tx[0]) + i))
    END
  END Scrie;

  PROCEDURE Lung(): INTEGER;   (* marimea mesajului (primii 4 octeti, cel mai mic primul) *)
    VAR a: INTEGER;
  BEGIN a := SYSTEM.ADR(rx[0])
    RETURN SYSTEM.GET8(a) + SYSTEM.GET8(a + 1) * 100H + SYSTEM.GET8(a + 2) * 10000H + SYSTEM.GET8(a + 3) * 1000000H
  END Lung;

  PROCEDURE Cub*;
    VAR n, m, r, i, a: INTEGER; primit, gata: BOOLEAN;
  BEGIN
    WHILE ~pornit DO Plan3.Dormi(50) END;
    Plan3.Lacat; Cub3.Porneste; nob := Cub3.Lucruri(); Plan3.Deschide;
    SYSTEM.OUT8(COM2 + 1, 0); SYSTEM.OUT8(COM2 + 3, 80H); SYSTEM.OUT8(COM2, 1); SYSTEM.OUT8(COM2 + 1, 0);   (* 115200, 8N1, FIFO *)
    SYSTEM.OUT8(COM2 + 3, 3); SYSTEM.OUT8(COM2 + 2, 0C7H); SYSTEM.OUT8(COM2 + 4, 3);
    Out.String("metal30: Cub (Styx in 3D, scris in Oberon: Cub3.Mod) asculta pe COM2; "); Out.Int(nob, 0); Out.String(" lucruri in cub"); Out.Ln;
    n := 0; a := SYSTEM.ADR(rx[0]);
    WHILE TRUE DO
      primit := FALSE; gata := FALSE;
      WHILE ~gata & ODD(SYSTEM.IN8(COM2 + 5)) DO
        IF n < MSIZE THEN SYSTEM.PUT8(a + n, SYSTEM.IN8(COM2)); INC(n) ELSE r := SYSTEM.IN8(COM2) END;
        primit := TRUE;
        IF (n >= 4) & (Lung() <= n) THEN gata := TRUE END
      END;
      gata := FALSE;
      IF n >= 4 THEN
        m := Lung();
        IF (m < 7) OR (m > MSIZE) THEN n := 0; gata := TRUE
        ELSIF n >= m THEN
          Plan3.Lacat;
          r := Cub3.Mesaj(0, a, SYSTEM.ADR(tx[0]));
          IF r > 0 THEN Scrie(r) END;
          Plan3.Deschide;
          FOR i := m TO n - 1 DO SYSTEM.PUT8(a + i - m, SYSTEM.GET8(a + i)) END;
          n := n - m; gata := TRUE
        END
      END;
      IF ~gata & ~primit THEN Plan3.Dormi(1) END
    END
  END Cub;

  PROCEDURE Retea*;
  BEGIN
    WHILE ~pornit OR (nob = 0) DO Plan3.Dormi(50) END;
    Retea14.Ruleaza;
    Out.String("metal31: reteaua s-a oprit (fara placa)"); Out.Ln
  END Retea;

BEGIN pornit := FALSE; nob := 0
END Lipici7.
