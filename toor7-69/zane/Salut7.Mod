MODULE Salut7;  (* primul program Oberon care merge ca program Linux pe Toor7 (si pe Linux), fara C *)
  IMPORT Out, Fisier;
  VAR i, n, k, f, c: INTEGER; prim: BOOLEAN; s: ARRAY 64 OF CHAR;
BEGIN
  Out.String("Salut din Oberon! E pur si torque."); Out.Ln;
  n := 0; i := 2;
  WHILE n < 10 DO
    prim := TRUE; k := 2; WHILE k * k <= i DO IF i MOD k = 0 THEN prim := FALSE END; INC(k) END;
    IF prim THEN Out.Int(i, 4); INC(n) END; INC(i)
  END; Out.Ln;
  f := Fisier.Creeaza("OBERON.TXT");
  IF f >= 0 THEN s := "scris din Oberon"; i := 0; WHILE s[i] # 0X DO Fisier.Scrie(f, ORD(s[i])); INC(i) END; Fisier.Scrie(f, 10); Fisier.Gata(f) END;
  f := Fisier.Deschide("OBERON.TXT");
  IF f >= 0 THEN Out.String("citit: "); c := Fisier.Citeste(f); WHILE c >= 0 DO Out.Char(CHR(c)); c := Fisier.Citeste(f) END; Fisier.Gata(f) END;
  Out.String("7 * 49 = "); Out.Int(7 * 49, 0); Out.Ln
END Salut7.
