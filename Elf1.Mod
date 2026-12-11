MODULE Elf1;  (* ELF 1 (10 dec 2026): incarcatorul de programe al nucleului Tor7, in Oberon (pana acum: sarcina22_fisier, C).
     Citeste NUME.ELF de pe stick, verifica: ELF64, x86-64, executabil, legat la 512 GB (0x8000000000), segmentele
     incap in cei 32 MB ai programului (ultimul MB e stiva); copiaza segmentele PT_LOAD si porneste programul in inelul 3.
     Porneste("NUME.ELF@tot" / "@jumatate" / "@sfert", cuanta) -> id-ul sarcinii, sau:
       -1 nu exista fisierul, -2 nu e ELF bun, -3 segment in afara memoriei, -4 fara memorie / sarcini.
     Adresele de 64 de biti nu intra in INTEGER: lucram cu deplasari fata de 512 GB (partea de sus trebuie sa fie 80H).
     Pion & Claude, 10.12.2026 *)

  IMPORT SYSTEM, Fisier, Plan3, Nucleu30, Nucleu36;

  CONST
    MARIME = 2000000H;   (* 32 MB *)
    STIVA = 100000H;     (* 1 MB *)
    SUS = 80H;           (* 0x8000000000 = 80H * 2^32 *)

  VAR nume: ARRAY 64 OF ARRAY 64 OF CHAR;   (* numele sarcinilor pornite de aici (fara @...) *)

  PROCEDURE G(a: INTEGER): INTEGER;
  BEGIN RETURN SYSTEM.GET8(a)
  END G;

  PROCEDURE GL(a, k: INTEGER): INTEGER;   (* k octeti, cel mai mic primul *)
    VAR v, i: INTEGER;
  BEGIN v := 0; FOR i := k - 1 TO 0 BY -1 DO v := LSL(v, 8) + G(a + i) END; RETURN v
  END GL;

  (* un numar de 64 de biti care trebuie sa fie mic (partea de sus 0, partea de jos 0 .. 2^31) *)
  PROCEDURE Mic(a: INTEGER; VAR v: INTEGER): BOOLEAN;
  BEGIN v := GL(a, 4); RETURN (GL(a + 4, 4) = 0) & (v >= 0)
  END Mic;

  (* o adresa din program: 512 GB + v, cu v in [0, MARIME] *)
  PROCEDURE Adresa(a: INTEGER; VAR v: INTEGER): BOOLEAN;
  BEGIN v := GL(a, 4); RETURN (GL(a + 4, 4) = SUS) & (v >= 0) & (v <= MARIME)
  END Adresa;

  (* tot fisierul, in memoria de sub 2 GB; n = lungimea. Intai il numar, apoi il citesc (fara bucati dublate).
     Intoarce adresa, 0 daca nu e memorie (n = -1) sau nu exista fisierul (n = -2). *)
  PROCEDURE Citeste(nm: ARRAY OF CHAR; VAR n: INTEGER): INTEGER;
    VAR f, c, b, k: INTEGER;
  BEGIN
    n := 0; b := 0;
    Plan3.Lacat;
    f := Fisier.Deschide(nm);
    IF f >= 0 THEN
      WHILE Fisier.Citeste(f) >= 0 DO INC(n) END;
      Fisier.Gata(f);
      b := Nucleu30.Aloca(n + 16);
      IF b # 0 THEN
        f := Fisier.Deschide(nm); k := 0;
        IF f >= 0 THEN
          c := Fisier.Citeste(f);
          WHILE (c >= 0) & (k < n) DO SYSTEM.PUT8(b + k, c); INC(k); c := Fisier.Citeste(f) END;
          Fisier.Gata(f)
        END;
        n := k
      ELSE n := -1
      END
    ELSE n := -2
    END;
    Plan3.Deschide
    RETURN b
  END Citeste;

  PROCEDURE Incarca(nm: ARRAY OF CHAR; adrNume, cuanta: INTEGER): INTEGER;
    VAR b, n, r, intrare, ph, nph, mph, i, p, off, va, fs, ms, sf, s: INTEGER; bun: BOOLEAN;
  BEGIN
    b := Citeste(nm, n);
    IF n = -2 THEN r := -1
    ELSIF b = 0 THEN r := -4
    ELSE
      r := -2; bun := (n >= 64) & (G(b) = 7FH) & (G(b + 1) = ORD("E")) & (G(b + 2) = ORD("L")) & (G(b + 3) = ORD("F")) & (G(b + 4) = 2)
        & (GL(b + 16, 2) = 2) & (GL(b + 18, 2) = 62) & Adresa(b + 24, intrare) & Mic(b + 32, ph);
      IF bun THEN
        mph := GL(b + 54, 2); nph := GL(b + 56, 2);
        bun := (mph >= 56) & (ph + nph * mph <= n)
      END;
      IF bun THEN   (* intai verific tot *)
        r := -3; sf := 0; i := 0;
        WHILE bun & (i < nph) DO
          p := b + ph + i * mph;
          IF GL(p, 4) = 1 THEN   (* PT_LOAD *)
            bun := Mic(p + 8, off) & Adresa(p + 16, va) & Mic(p + 32, fs) & Mic(p + 40, ms)
              & (fs <= ms) & (off + fs <= n) & (va + ms <= MARIME - STIVA);
            IF bun & (va + ms > sf) THEN sf := va + ms END
          END;
          INC(i)
        END;
        bun := bun & (intrare < sf)
      END;
      IF bun THEN
        r := -4; s := Nucleu36.Spatiu(MARIME);
        IF s >= 0 THEN
          FOR i := 0 TO nph - 1 DO
            p := b + ph + i * mph;
            IF GL(p, 4) = 1 THEN
              off := GL(p + 8, 4); va := GL(p + 16, 4); fs := GL(p + 32, 4);
              Nucleu36.InSpatiu(s, va, b + off, fs)   (* restul (bss) e deja 0 *)
            END
          END;
          r := Nucleu36.Creeaza(s, intrare, (sf + 4095) DIV 4096 * 4096, adrNume, cuanta);
          IF r < 0 THEN Nucleu36.Elibereaza(s); r := -4 END
        END
      END;
      Plan3.Lacat; Nucleu30.Elibereaza(b); Plan3.Deschide
    END
    RETURN r
  END Incarca;

  (* "NUME.ELF@tot" -> zana pe un panou intreg (sau @jumatate, @sfert) *)
  PROCEDURE Porneste*(adrNume, cuanta: INTEGER): INTEGER;
    VAR nm: ARRAY 64 OF CHAR; i, c, fel, id, j: INTEGER;
  BEGIN
    i := 0; c := G(adrNume);
    WHILE (c # 0) & (c # ORD("@")) & (i < 63) DO nm[i] := CHR(c); INC(i); c := G(adrNume + i) END; nm[i] := 0X;
    fel := 0;
    IF c = ORD("@") THEN
      c := G(adrNume + i + 1);
      IF c = ORD("j") THEN fel := 1 ELSIF c = ORD("s") THEN fel := 2 END
    END;
    Plan3.Lacat;   (* zana nu porneste pana nu stie ce celula vrea *)
    id := Incarca(nm, adrNume, cuanta);
    IF (id >= 0) & (id < 64) THEN
      FOR j := 0 TO 63 DO nume[id][j] := nm[j] END;
      Plan3.Numeste(id, SYSTEM.ADR(nume[id]));
      Nucleu36.Fel(id, fel)
    END;
    Plan3.Deschide
    RETURN id
  END Porneste;

END Elf1.
