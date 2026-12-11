MODULE Ps2a;  (* Ps2a (11 dec 2026): pornirea controlerului de tastatura (8042) si a mouse-ului PS/2, in Oberon
     (pana acum in runtime, C, in open(".fb")). Pasii, ca inainte:
       opresc tastatura (ADH) si mouse-ul (A7H), golesc ce a ramas; citesc configuratia (20H) si o scriu (60H) cu
       intreruperile pornite pentru amandoua si traducerea in setul 1; pornesc tastatura (AEH) si mouse-ul (A8H);
       tastatura: F4H (trimite); mouse-ul (prin D4H): F6H (valorile de baza), F4H (trimite).
     Sageata porneste din mijlocul ecranului. Pion & Claude, 11.12.2026 *)

  IMPORT SYSTEM, Out, Nucleu39;

  VAR cfg0*, cfg1*: INTEGER;

  PROCEDURE Liber;   (* asteptam sa se goleasca intrarea controlerului *)
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < 99999) & ODD(SYSTEM.IN8(64H) DIV 2) DO INC(i) END
  END Liber;

  PROCEDURE Comanda(c: INTEGER); BEGIN Liber; SYSTEM.OUT8(64H, c) END Comanda;
  PROCEDURE Date(v: INTEGER); BEGIN Liber; SYSTEM.OUT8(60H, v) END Date;

  PROCEDURE Raspuns(incercari: INTEGER): INTEGER;   (* un octet de la controler, -1 daca nu vine *)
    VAR r: INTEGER;
  BEGIN r := -1;
    WHILE (r < 0) & (incercari > 0) DO IF ODD(SYSTEM.IN8(64H)) THEN r := SYSTEM.IN8(60H) ELSE DEC(incercari) END END
    RETURN r
  END Raspuns;

  PROCEDURE Goleste;
    VAR i: INTEGER;
        x: INTEGER;
  BEGIN i := 64; WHILE (i > 0) & ODD(SYSTEM.IN8(64H)) DO x := SYSTEM.IN8(60H); DEC(i) END
  END Goleste;

  PROCEDURE Hex(x: INTEGER);
    VAR c: ARRAY 3 OF CHAR; d: INTEGER;
  BEGIN
    IF x < 0 THEN Out.String("-1")
    ELSE d := x DIV 16 MOD 16; IF d < 10 THEN c[0] := CHR(48 + d) ELSE c[0] := CHR(87 + d) END;
      d := x MOD 16; IF d < 10 THEN c[1] := CHR(48 + d) ELSE c[1] := CHR(87 + d) END; c[2] := 0X; Out.String(c)
    END
  END Hex;

  PROCEDURE Porneste*;
    VAR c, r, inb: INTEGER;
  BEGIN
    SYSTEM.PUT8(Nucleu39.AdrPs2(), 1);
    Nucleu39.Cli;
    Comanda(0ADH); Comanda(0A7H); Goleste;
    Comanda(20H); r := Raspuns(200000);
    IF r < 0 THEN cfg0 := -1; c := 47H
    ELSE cfg0 := r;   (* pastram bitii 2, 3, 7; pornim 0, 1 (intreruperile), 6 (traducerea); 4, 5 jos (ceasurile pornite) *)
      c := r DIV 128 * 128 + r DIV 4 MOD 4 * 4 + 43H
    END;
    Comanda(60H); Date(c); cfg1 := c;
    Comanda(0AEH); Comanda(0A8H);
    Date(0F4H); r := Raspuns(200000);   (* tastatura: trimite *)
    inb := Nucleu39.AdrInbuf();
    SYSTEM.PUT32(inb + 4, Nucleu39.Latime() DIV 2); SYSTEM.PUT32(inb + 8, Nucleu39.Inaltime() DIV 2);
    Comanda(0D4H); Date(0F6H); r := Raspuns(100000);   (* mouse: valorile de baza *)
    Comanda(0D4H); Date(0F4H); r := Raspuns(100000);   (* mouse: trimite *)
    Goleste;
    Out.String("Ps2a: 8042 config "); Hex(cfg0); Out.String(" -> "); Hex(cfg1); Out.Ln
  END Porneste;

END Ps2a.
