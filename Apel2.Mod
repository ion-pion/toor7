MODULE Apel2;  (* APEL 2 (11 dec 2026): Apel1 cu Cub3 (nucleul Toor7).
     APEL 1 (10 dec 2026): apelurile de sistem ale nucleului Tor7, in Oberon (pana acum: sys21_c, C).
     Intrarea (syscall) e in assembly (sys21_intrare); o functie mica in C imparte argumentele: cele care cad
     in memoria programului (512 GB ...) vin ca deplasari, cu bitul lor pus in m; restul vin ca numere.
       0 iesire(cod)            1 scrie(h, buf, n)      2 citeste(h, buf, n)    3 deschide(nume, mod)
       4 inchide(h)             5 timp()                6 doarme(ms)            7 deseneaza(x, y, lat, ina, culoare)
       8 tasta()                9 porneste(nume)       10 traieste(id)         11 ecran(fel)
      12 cub(mesaj, lung, raspuns, cap)
     h: 0 tastatura, 1 si 2 ecranul/serialul, 3.. fisierele deschise de program (pe stick, prin Fisier).
     Pion & Claude, 10.12.2026 *)

  IMPORT SYSTEM, Out, Fisier, Plan3, Cub3, Elf1, Nucleu36;

  CONST
    FIS = 32;      (* fisiere deschise de programe, in tot sistemul *)
    BUC = 4096;    (* bucata copiata odata *)
    MSIZE = 8192;

  VAR
    fh, fs: ARRAY FIS OF INTEGER;   (* manerul Fisier si sarcina care l-a deschis; fh < 0 = liber *)
    buf: ARRAY BUC OF CHAR;
    msg, rsp: ARRAY MSIZE OF CHAR;
    pregatit: BOOLEAN;

  PROCEDURE Porneste;
    VAR i: INTEGER;
  BEGIN IF ~pregatit THEN FOR i := 0 TO FIS - 1 DO fh[i] := -1; fs[i] := -1 END; pregatit := TRUE END
  END Porneste;

  (* argumentul k (0..4) e o bucata buna din programul curent: [a, a + n) *)
  PROCEDURE Bun(m, k, a, n: INTEGER): BOOLEAN;
  BEGIN RETURN ODD(ASR(m, k)) & (a >= 0) & (n >= 0) & (a + n <= Nucleu36.Marime(Plan3.Curenta()))
  END Bun;

  PROCEDURE Al(h: INTEGER): INTEGER;   (* fisierul h al programului curent -> locul lui, -1 daca nu e al lui *)
    VAR r: INTEGER;
  BEGIN r := -1;
    IF (h >= 3) & (h < 3 + FIS) & (fh[h - 3] >= 0) & (fs[h - 3] = Plan3.Curenta()) THEN r := h - 3 END
    RETURN r
  END Al;

  (* fisierele unei sarcini care s-a terminat (le cheama si nucleul, la curatenie) *)
  PROCEDURE InchideTot*(id: INTEGER);
    VAR i: INTEGER;
  BEGIN
    Porneste;
    Plan3.Lacat;
    FOR i := 0 TO FIS - 1 DO IF (fh[i] >= 0) & (fs[i] = id) THEN Fisier.Gata(fh[i]); fh[i] := -1; fs[i] := -1 END END;
    Plan3.Deschide
  END InchideTot;

  PROCEDURE Nume(m, k, a: INTEGER; VAR s: ARRAY OF CHAR): BOOLEAN;   (* un sir C din program *)
    VAR n, i: INTEGER; ok: BOOLEAN;
  BEGIN
    n := Nucleu36.Marime(Plan3.Curenta()) - a; IF n > LEN(s) THEN n := LEN(s) END;
    ok := Bun(m, k, a, 1) & (n > 0);
    IF ok THEN
      Nucleu36.DinProgram(SYSTEM.ADR(s[0]), a, n);
      i := 0; WHILE (i < n) & (s[i] # 0X) DO INC(i) END;
      ok := (i > 0) & (i < n) & (i < LEN(s))
    END
    RETURN ok
  END Nume;

  PROCEDURE Iesire(cod: INTEGER);
    VAR c, a: INTEGER;
  BEGIN
    c := Plan3.Curenta(); a := Plan3.Nume(c);
    Plan3.Lacat;
    Out.Ln; Out.String("Apel1: programul '");
    IF a # 0 THEN WHILE SYSTEM.GET8(a) # 0 DO Out.Char(CHR(SYSTEM.GET8(a))); INC(a) END ELSE Out.String("?") END;
    Out.String("' s-a terminat cu codul "); Out.Int(cod, 0); Out.Ln;
    Plan3.Deschide;
    InchideTot(c);
    Plan3.Iesire
  END Iesire;

  PROCEDURE Scrie(m, h, a, n: INTEGER): INTEGER;
    VAR f, o, k, i, r: INTEGER;
  BEGIN
    r := -1; f := -1; IF (h # 1) & (h # 2) THEN f := Al(h) END;
    IF Bun(m, 1, a, n) & ((h = 1) OR (h = 2) OR (f >= 0)) THEN
      Plan3.Lacat;
      o := 0;
      WHILE o < n DO
        k := n - o; IF k > BUC THEN k := BUC END;
        Nucleu36.DinProgram(SYSTEM.ADR(buf[0]), a + o, k);
        IF f < 0 THEN FOR i := 0 TO k - 1 DO Out.Char(buf[i]) END
        ELSE FOR i := 0 TO k - 1 DO Fisier.Scrie(fh[f], ORD(buf[i])) END
        END;
        o := o + k
      END;
      IF f < 0 THEN Out.Flush END;
      Plan3.Deschide;
      r := n
    END
    RETURN r
  END Scrie;

  PROCEDURE Citeste(m, h, a, n: INTEGER): INTEGER;
    VAR f, o, k, c, t: INTEGER; sfarsit: BOOLEAN;
  BEGIN
    o := -1;
    IF Bun(m, 1, a, n) THEN
      IF h = 0 THEN   (* tastatura: codurile care asteapta, fara sa astepte *)
        o := 0; t := Nucleu36.Tasta();
        WHILE (t >= 0) & (o < n) & (o < BUC) DO buf[o] := CHR(t MOD 256); INC(o); IF o < n THEN t := Nucleu36.Tasta() END END;
        IF o > 0 THEN Nucleu36.InProgram(a, SYSTEM.ADR(buf[0]), o) END
      ELSE
        f := Al(h);
        IF f >= 0 THEN
          Plan3.Lacat;
          o := 0; sfarsit := FALSE;
          WHILE ~sfarsit & (o < n) DO
            k := 0;
            WHILE ~sfarsit & (k < BUC) & (o + k < n) DO
              c := Fisier.Citeste(fh[f]);
              IF c < 0 THEN sfarsit := TRUE ELSE buf[k] := CHR(c); INC(k) END
            END;
            IF k > 0 THEN Nucleu36.InProgram(a + o, SYSTEM.ADR(buf[0]), k) END;
            o := o + k
          END;
          Plan3.Deschide
        END
      END
    END
    RETURN o
  END Citeste;

  PROCEDURE Deschide(m, a, mod: INTEGER): INTEGER;
    VAR s: ARRAY 256 OF CHAR; i, r, h: INTEGER;
  BEGIN
    r := -1;
    IF Nume(m, 0, a, s) THEN
      Plan3.Lacat;
      i := 0; WHILE (i < FIS) & (fh[i] >= 0) DO INC(i) END;
      IF i < FIS THEN
        IF mod # 0 THEN h := Fisier.Creeaza(s) ELSE h := Fisier.Deschide(s) END;
        IF h >= 0 THEN fh[i] := h; fs[i] := Plan3.Curenta(); r := 3 + i END
      END;
      Plan3.Deschide
    END
    RETURN r
  END Deschide;

  PROCEDURE Inchide(h: INTEGER): INTEGER;
    VAR f, r: INTEGER;
  BEGIN
    r := -1; f := Al(h);
    IF f >= 0 THEN Plan3.Lacat; Fisier.Gata(fh[f]); fh[f] := -1; fs[f] := -1; Plan3.Deschide; r := 0 END
    RETURN r
  END Inchide;

  PROCEDURE PornesteProgram(m, a: INTEGER): INTEGER;
    VAR s: ARRAY 64 OF CHAR; r: INTEGER;
  BEGIN r := -1;
    IF Nume(m, 0, a, s) THEN r := Elf1.Porneste(SYSTEM.ADR(s[0]), 10) END
    RETURN r
  END PornesteProgram;

  PROCEDURE Cub(m, a, n, b, cap: INTEGER): INTEGER;   (* un mesaj Styx de la zana; raspunsul in program *)
    VAR r, v: INTEGER;
  BEGIN
    r := -1;
    IF Bun(m, 0, a, n) & Bun(m, 2, b, cap) & (n >= 7) & (n <= MSIZE) THEN
      Plan3.Lacat;
      Nucleu36.DinProgram(SYSTEM.ADR(msg[0]), a, n);
      v := ORD(msg[0]) + ORD(msg[1]) * 256 + ORD(msg[2]) * 65536 + ORD(msg[3]) * 1000000H;
      IF v = n THEN
        r := Cub3.Mesaj(16 + Plan3.Curenta(), SYSTEM.ADR(msg[0]), SYSTEM.ADR(rsp[0]));
        IF (r < 0) OR (r > cap) THEN r := -1 ELSIF r > 0 THEN Nucleu36.InProgram(b, SYSTEM.ADR(rsp[0]), r) END
      END;
      Plan3.Deschide
    END
    RETURN r
  END Cub;

  (* chemata din assembly/C cu intreruperile pornite: programul poate fi intrerupt si poate dormi *)
  PROCEDURE Apel*(nr, a1, a2, a3, a4, a5, m: INTEGER): INTEGER;
    VAR r: INTEGER;
  BEGIN
    Porneste; r := -1;
    IF nr = 0 THEN Iesire(a1)
    ELSIF nr = 1 THEN r := Scrie(m, a1, a2, a3)
    ELSIF nr = 2 THEN r := Citeste(m, a1, a2, a3)
    ELSIF nr = 3 THEN r := Deschide(m, a1, a2)
    ELSIF nr = 4 THEN r := Inchide(a1)
    ELSIF nr = 5 THEN r := Plan3.Batai()
    ELSIF nr = 6 THEN Plan3.Dormi(a1); r := 0
    ELSIF nr = 7 THEN Nucleu36.Dreptunghi(a1, a2, a3, a4, a5); r := 0
    ELSIF nr = 8 THEN r := Nucleu36.Tasta()
    ELSIF nr = 9 THEN r := PornesteProgram(m, a1)
    ELSIF nr = 10 THEN IF Plan3.Traieste(a1) THEN r := 1 ELSE r := 0 END
    ELSIF nr = 11 THEN r := Nucleu36.Ecran(a1)
    ELSIF nr = 12 THEN r := Cub(m, a1, a2, a3, a4)
    END
    RETURN r
  END Apel;

END Apel2.
