MODULE Apel7;  (* APEL 7 (14 dec 2026): Apel6 cu Elf3; apelul 14 mai stie 7 porneste(cale): un program Linux cu argv/env
       date inainte de puntea11 (Elf3.Argumente) - execve. Da(h, sarcina): fisierul deschis h trece la alt program (dup2 + exec).
      APEL 6 (14 dec 2026): Apel5 + apelul 14, dosar (fisiere pentru programele Linux, puntea10). Caile sunt ca in Linux:
       "/" e radacina stickului, dosarul curent e /PIXIPOGO; "." si ".." merg.
       14 dosar(fel, ...): 0 info(cale) -> marime * 2 + (1 daca e dosar), -1 = nu exista
          1 element(cale, k, buf, cap) -> al k-lea nume din dosar in buf; marime * 2 + dosar; -1 = gata; -2 = nu incape
          2 pozitie(h, p) -> muta fisierul deschis la p (p < 0: doar spune unde e)   3 marime(h)
          4 dosar nou(cale)   5 sterge(cale) (fisier)   6 deschide(cale, mod) - ca 3, dar cu cale Linux
     APEL 5 (14 dec 2026): Apel4 cu Retea13; apelul 13 mai stie: 6 ip(c, loc): adresa aflata de o celula
       "nume:0" (4 octeti); 7 disponibil(c): cati octeti asteapta in celula (-1 = inchisa) - pentru poll in puntea8.
   APEL 4 (14 dec 2026): fisiere facute de nucleu, nu de pe stick. Primul: clock.txt (orice cale),
       "an luna zi ora minut secunda ziua-saptamanii(0 = luni)", din ceasul placii (CMOS) + fusul orar (ora=+H:MM).
       Il citeste Gazda4 la fiecare 500 ms, exact ca pe telefon: Pixipogo nu mai scrie "NO CLOCK", iar Nora (Http11.SetNow)
       verifica si datele certificatelor.
   APEL 3 (14 dec 2026): Apel2 + apelul 13, plasa: reteaua ca celule ale cubului (Retea13).
       13 plasa(fel, c, loc, n): fel 0 deschide("nume:port", n) -> c   1 stare(c)   2 trimite(c, loc, n)
          3 primeste(c, loc, n)   4 inchide(c)   5 motiv(c, loc, n). c = celula stratului z = 5 (y * 7 + x).
     APEL 2 (11 dec 2026): Apel1 cu Cub3 (nucleul Toor7).
     APEL 1 (10 dec 2026): apelurile de sistem ale nucleului Tor7, in Oberon (pana acum: sys21_c, C).
     Intrarea (syscall) e in assembly (sys21_intrare); o functie mica in C imparte argumentele: cele care cad
     in memoria programului (512 GB ...) vin ca deplasari, cu bitul lor pus in m; restul vin ca numere.
       0 iesire(cod)            1 scrie(h, buf, n)      2 citeste(h, buf, n)    3 deschide(nume, mod)
       4 inchide(h)             5 timp()                6 doarme(ms)            7 deseneaza(x, y, lat, ina, culoare)
       8 tasta()                9 porneste(nume)       10 traieste(id)         11 ecran(fel)
      12 cub(mesaj, lung, raspuns, cap)
     h: 0 tastatura, 1 si 2 ecranul/serialul, 3.. fisierele deschise de program (pe stick, prin Fisier).
     Pion & Claude, 10.12.2026 *)

  IMPORT SYSTEM, Out, Fisier, Fisiere3, Plan3, Cub3, Elf3, Nucleu36, Retea14, Nucleu42;

  CONST
    FIS = 32;      (* fisiere deschise de programe, in tot sistemul *)
    BUC = 4096;    (* bucata copiata odata *)
    MSIZE = 8192;

  VAR
    fh, fs: ARRAY FIS OF INTEGER;   (* manerul Fisier si sarcina care l-a deschis; fh < 0 = liber *)
    buf: ARRAY BUC OF CHAR;
    msg, rsp: ARRAY MSIZE OF CHAR;
    pb: ARRAY 16384 OF CHAR;   (* datele unei celule de retea, in drum *)
    pregatit: BOOLEAN;
    virt: ARRAY FIS OF BOOLEAN;   (* fisier facut de nucleu *)
    lx: ARRAY FIS OF BOOLEAN;   (* deschis de un program Linux: manerul e direct al lui Fisiere3 (se poate muta, are marime) *)
    gunoi: INTEGER;
    vb: ARRAY FIS, 64 OF CHAR; vp, vn: ARRAY FIS OF INTEGER;

  PROCEDURE Porneste;
    VAR i: INTEGER;
  BEGIN IF ~pregatit THEN FOR i := 0 TO FIS - 1 DO fh[i] := -1; fs[i] := -1; virt[i] := FALSE; lx[i] := FALSE END; pregatit := TRUE END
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
    FOR i := 0 TO FIS - 1 DO IF (fh[i] >= 0) & (fs[i] = id) THEN IF lx[i] THEN Fisiere3.Inchide(fh[i]) ELSIF ~virt[i] THEN Fisier.Gata(fh[i]) END; virt[i] := FALSE; lx[i] := FALSE; fh[i] := -1; fs[i] := -1 END END;
    Plan3.Deschide;
    Retea14.LUitaZana(id)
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
    IF cod # 0 THEN   (* Apel7: doar cand nu e 0 - un shell porneste multe programe *)
      Plan3.Lacat;
      Out.Ln; Out.String("Apel1: programul '");
      IF a # 0 THEN WHILE SYSTEM.GET8(a) # 0 DO Out.Char(CHR(SYSTEM.GET8(a))); INC(a) END ELSE Out.String("?") END;
      Out.String("' s-a terminat cu codul "); Out.Int(cod, 0); Out.Ln;
      Plan3.Deschide
    END;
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
        ELSIF lx[f] THEN FOR i := 0 TO k - 1 DO gunoi := Fisiere3.Scrie(fh[f], ORD(buf[i])) END
        ELSIF ~virt[f] THEN FOR i := 0 TO k - 1 DO Fisier.Scrie(fh[f], ORD(buf[i])) END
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
        IF (f >= 0) & virt[f] THEN
          o := 0; WHILE (o < n) & (vp[f] < vn[f]) DO buf[o] := vb[f][vp[f]]; INC(o); INC(vp[f]) END;
          IF o > 0 THEN Nucleu36.InProgram(a, SYSTEM.ADR(buf[0]), o) END
        ELSIF f >= 0 THEN
          Plan3.Lacat;
          o := 0; sfarsit := FALSE;
          WHILE ~sfarsit & (o < n) DO
            k := 0;
            WHILE ~sfarsit & (k < BUC) & (o + k < n) DO
              IF lx[f] THEN c := Fisiere3.Citeste(fh[f]) ELSE c := Fisier.Citeste(fh[f]) END;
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

  (* ---------- ceasul placii (CMOS) ---------- *)
  PROCEDURE Cmos(r: INTEGER): INTEGER;
  BEGIN SYSTEM.OUT8(70H, r); RETURN SYSTEM.IN8(71H) MOD 256
  END Cmos;

  PROCEDURE Zile(a, l, z: INTEGER): INTEGER;   (* zile de la 1 ian 1970 *)
    VAR y, era, yoe, doy, doe, m: INTEGER;
  BEGIN
    y := a; m := l; IF m <= 2 THEN DEC(y) END;
    era := y DIV 400; yoe := y - era * 400;
    IF m > 2 THEN m := m - 3 ELSE m := m + 9 END;
    doy := (153 * m + 2) DIV 5 + z - 1; doe := yoe * 365 + yoe DIV 4 - yoe DIV 100 + doy
    RETURN era * 146097 + doe - 719468
  END Zile;

  PROCEDURE Data(zile: INTEGER; VAR a, l, z: INTEGER);
    VAR era, doe, yoe, doy, mp: INTEGER;
  BEGIN
    zile := zile + 719468; era := zile DIV 146097; doe := zile - era * 146097;
    yoe := (doe - doe DIV 1460 + doe DIV 36524 - doe DIV 146096) DIV 365;
    a := yoe + era * 400; doy := doe - (365 * yoe + yoe DIV 4 - yoe DIV 100);
    mp := (5 * doy + 2) DIV 153; z := doy - (153 * mp + 2) DIV 5 + 1;
    IF mp < 10 THEN l := mp + 3 ELSE l := mp - 9 END; IF l <= 2 THEN INC(a) END
  END Data;

  PROCEDURE Ceas(VAR s: ARRAY OF CHAR): INTEGER;   (* "an luna zi ora min sec zs\n" in s; lungimea *)
    VAR sec, mi, h, z, l, a, sec2, b, k, zile, tot, i: INTEGER; v: ARRAY 7 OF INTEGER; d: ARRAY 12 OF CHAR; bcd, pm: BOOLEAN;
  BEGIN
    k := 0; WHILE (k < 100000) & ODD(Cmos(0AH) DIV 128) DO INC(k) END;   (* nu in mijlocul unei schimbari *)
    REPEAT
      sec := Cmos(0); mi := Cmos(2); h := Cmos(4); z := Cmos(7); l := Cmos(8); a := Cmos(9); sec2 := Cmos(0)
    UNTIL sec = sec2;
    b := Cmos(0BH); bcd := ~ODD(b DIV 4); pm := ODD(h DIV 128); h := h MOD 128;
    IF bcd THEN
      sec := sec DIV 16 * 10 + sec MOD 16; mi := mi DIV 16 * 10 + mi MOD 16; h := h DIV 16 * 10 + h MOD 16;
      z := z DIV 16 * 10 + z MOD 16; l := l DIV 16 * 10 + l MOD 16; a := a DIV 16 * 10 + a MOD 16
    END;
    IF ~ODD(b DIV 2) THEN h := h MOD 12; IF pm THEN h := h + 12 END END;   (* ceas de 12 ore *)
    a := a + 2000;
    IF (l < 1) OR (l > 12) OR (z < 1) OR (z > 31) OR (h > 23) OR (mi > 59) THEN a := 0 END;
    IF a > 0 THEN
      zile := Zile(a, l, z); tot := h * 60 + mi + Nucleu42.Fus();
      zile := zile + tot DIV 1440; tot := tot MOD 1440;   (* DIV/MOD rotunjesc in jos si la minus *)
      Data(zile, a, l, z); h := tot DIV 60; mi := tot MOD 60
    ELSE zile := 0
    END;
    v[0] := a; v[1] := l; v[2] := z; v[3] := h; v[4] := mi; v[5] := sec; v[6] := (zile + 3) MOD 7;
    i := 0;
    FOR k := 0 TO 6 DO
      b := 0; REPEAT d[b] := CHR(ORD("0") + v[k] MOD 10); v[k] := v[k] DIV 10; INC(b) UNTIL v[k] = 0;
      WHILE b > 0 DO DEC(b); s[i] := d[b]; INC(i) END;
      IF k < 6 THEN s[i] := " " ELSE s[i] := 0AX END; INC(i)
    END
    RETURN i
  END Ceas;

  PROCEDURE Epoca*(): INTEGER;   (* secunde de la 1 ian 1970, din CMOS (fara fusul orar), pentru puntea7; 0 = nu se stie *)
    VAR sec, mi, h, z, l, a, sec2, b, k, r: INTEGER; pm: BOOLEAN;
  BEGIN
    k := 0; WHILE (k < 100000) & ODD(Cmos(0AH) DIV 128) DO INC(k) END;
    REPEAT sec := Cmos(0); mi := Cmos(2); h := Cmos(4); z := Cmos(7); l := Cmos(8); a := Cmos(9); sec2 := Cmos(0) UNTIL sec = sec2;
    b := Cmos(0BH); pm := ODD(h DIV 128); h := h MOD 128;
    IF ~ODD(b DIV 4) THEN
      sec := sec DIV 16 * 10 + sec MOD 16; mi := mi DIV 16 * 10 + mi MOD 16; h := h DIV 16 * 10 + h MOD 16;
      z := z DIV 16 * 10 + z MOD 16; l := l DIV 16 * 10 + l MOD 16; a := a DIV 16 * 10 + a MOD 16
    END;
    IF ~ODD(b DIV 2) THEN h := h MOD 12; IF pm THEN h := h + 12 END END;
    IF (l < 1) OR (l > 12) OR (z < 1) OR (z > 31) OR (h > 23) THEN r := 0
    ELSE r := Zile(a + 2000, l, z) * 86400 + h * 3600 + mi * 60 + sec
    END
    RETURN r
  END Epoca;

  PROCEDURE EsteCeas(VAR s: ARRAY OF CHAR): BOOLEAN;   (* numele se termina cu clock.txt (litere mici sau mari) *)
    VAR n, i: INTEGER; p: ARRAY 10 OF CHAR; ok: BOOLEAN; c: CHAR;
  BEGIN
    p := "clock.txt"; n := 0; WHILE (n < LEN(s)) & (s[n] # 0X) DO INC(n) END;
    ok := n >= 9; i := 0;
    WHILE ok & (i < 9) DO
      c := s[n - 9 + i]; IF (c >= "A") & (c <= "Z") THEN c := CHR(ORD(c) + 32) END;
      IF c # p[i] THEN ok := FALSE END; INC(i)
    END;
    IF ok & (n > 9) THEN ok := s[n - 10] = "/" END
    RETURN ok
  END EsteCeas;

  PROCEDURE Deschide(m, a, mod: INTEGER): INTEGER;
    VAR s: ARRAY 256 OF CHAR; i, r, h: INTEGER;
  BEGIN
    r := -1;
    IF Nume(m, 0, a, s) THEN
      Plan3.Lacat;
      i := 0; WHILE (i < FIS) & (fh[i] >= 0) DO INC(i) END;
      IF i < FIS THEN
        IF (mod = 0) & EsteCeas(s) THEN
          vn[i] := Ceas(vb[i]); vp[i] := 0; virt[i] := TRUE; lx[i] := FALSE; fh[i] := 1000000; fs[i] := Plan3.Curenta(); r := 3 + i
        ELSE
          IF mod # 0 THEN h := Fisier.Creeaza(s) ELSE h := Fisier.Deschide(s) END;
          IF h >= 0 THEN virt[i] := FALSE; lx[i] := FALSE; fh[i] := h; fs[i] := Plan3.Curenta(); r := 3 + i END
        END
      END;
      Plan3.Deschide
    END
    RETURN r
  END Deschide;

  PROCEDURE Inchide(h: INTEGER): INTEGER;
    VAR f, r: INTEGER;
  BEGIN
    r := -1; f := Al(h);
    IF f >= 0 THEN Plan3.Lacat; IF lx[f] THEN Fisiere3.Inchide(fh[f]) ELSIF ~virt[f] THEN Fisier.Gata(fh[f]) END; virt[f] := FALSE; lx[f] := FALSE; fh[f] := -1; fs[f] := -1; Plan3.Deschide; r := 0 END
    RETURN r
  END Inchide;

  PROCEDURE PornesteProgram(m, a: INTEGER): INTEGER;
    VAR s: ARRAY 64 OF CHAR; r: INTEGER;
  BEGIN r := -1;
    IF Nume(m, 0, a, s) THEN r := Elf3.Porneste(SYSTEM.ADR(s[0]), 10) END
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

  PROCEDURE Plasa(m, fel, c, a, n: INTEGER): INTEGER;   (* apelul 13: celulele de retea ale zanei *)
    VAR r, z: INTEGER;
  BEGIN
    r := -1; z := Plan3.Curenta(); IF n > LEN(pb) THEN n := LEN(pb) END;
    IF fel = 0 THEN
      IF Bun(m, 2, a, n) & (n > 0) & (n <= 200) THEN Nucleu36.DinProgram(SYSTEM.ADR(pb[0]), a, n); r := Retea14.LDeschide(SYSTEM.ADR(pb[0]), n, z) END
    ELSIF fel = 1 THEN r := Retea14.LStare(c, z)
    ELSIF fel = 2 THEN
      IF Bun(m, 2, a, n) THEN
        IF n > 0 THEN Nucleu36.DinProgram(SYSTEM.ADR(pb[0]), a, n) END; r := Retea14.LTrimite(c, SYSTEM.ADR(pb[0]), n, z)
      END
    ELSIF fel = 3 THEN
      IF Bun(m, 2, a, n) THEN
        r := Retea14.LPrimeste(c, SYSTEM.ADR(pb[0]), n, z); IF r > 0 THEN Nucleu36.InProgram(a, SYSTEM.ADR(pb[0]), r) END
      END
    ELSIF fel = 4 THEN Retea14.LInchide(c, z); r := 0
    ELSIF fel = 6 THEN
      IF Bun(m, 2, a, 4) THEN r := Retea14.LIp(c, SYSTEM.ADR(pb[0]), z); IF r = 4 THEN Nucleu36.InProgram(a, SYSTEM.ADR(pb[0]), 4) END END
    ELSIF fel = 7 THEN r := Retea14.LDisponibil(c, z)
    ELSIF fel = 5 THEN
      IF Bun(m, 2, a, n) & (n > 0) THEN r := Retea14.LMotiv(c, SYSTEM.ADR(pb[0]), n, z); Nucleu36.InProgram(a, SYSTEM.ADR(pb[0]), r + 1) END
    END
    RETURN r
  END Plasa;

  (* ---------- APEL 6: fisierele programelor Linux ---------- *)

  PROCEDURE Pune(VAR s: ARRAY OF CHAR; VAR n, ad: INTEGER; VAR poz: ARRAY OF INTEGER; g: ARRAY OF CHAR; VAR ok: BOOLEAN);
    VAR q: INTEGER;
  BEGIN
    IF ad < LEN(poz) THEN
      poz[ad] := n; INC(ad);
      IF n > 1 THEN s[n] := "/"; INC(n) END;
      q := 0; WHILE (g[q] # 0X) & (n < LEN(s) - 1) DO s[n] := g[q]; INC(n); INC(q) END
    ELSE ok := FALSE
    END
  END Pune;

  PROCEDURE Cale(m, k, a: INTEGER; VAR s: ARRAY OF CHAR): BOOLEAN;   (* cale Linux -> ":A/B" (de la radacina stickului) *)
    VAR r, g: ARRAY 256 OF CHAR; i, j, n, ad: INTEGER; ok: BOOLEAN; poz: ARRAY 32 OF INTEGER;
  BEGIN
    ok := Nume(m, k, a, r);
    IF ok THEN
      s[0] := ":"; n := 1; ad := 0;
      IF r[0] # "/" THEN Pune(s, n, ad, poz, "PIXIPOGO", ok) END;
      i := 0;
      WHILE ok & (r[i] # 0X) DO
        WHILE r[i] = "/" DO INC(i) END;
        j := 0; WHILE (r[i] # 0X) & (r[i] # "/") DO IF j < 255 THEN g[j] := r[i]; INC(j) END; INC(i) END;
        g[j] := 0X;
        IF (j = 0) OR (j = 1) & (g[0] = ".") THEN
        ELSIF (j = 2) & (g[0] = ".") & (g[1] = ".") THEN IF ad > 0 THEN DEC(ad); n := poz[ad] END
        ELSE Pune(s, n, ad, poz, g, ok)
        END
      END;
      s[n] := 0X; ok := ok & (n < LEN(s) - 1)
    END
    RETURN ok
  END Cale;

  PROCEDURE DeschideS(VAR s: ARRAY OF CHAR; mod: INTEGER): INTEGER;   (* s = ":A/B" *)
    VAR i, r, h: INTEGER;
  BEGIN
    r := -1;
    Plan3.Lacat;
    i := 0; WHILE (i < FIS) & (fh[i] >= 0) DO INC(i) END;
    IF i < FIS THEN
      IF (mod = 0) & EsteCeas(s) THEN
        vn[i] := Ceas(vb[i]); vp[i] := 0; virt[i] := TRUE; lx[i] := FALSE; fh[i] := 1000000; fs[i] := Plan3.Curenta(); r := 3 + i
      ELSE
        h := Fisiere3.Deschide(SYSTEM.ADR(s[0]), mod # 0);   (* direct, ca sa se poata muta si sa aiba marime *)
        IF h > 0 THEN virt[i] := FALSE; lx[i] := TRUE; fh[i] := h; fs[i] := Plan3.Curenta(); r := 3 + i END
      END
    END;
    Plan3.Deschide
    RETURN r
  END DeschideS;

  PROCEDURE Dosar(m, fel, a, b, c, d: INTEGER): INTEGER;
    VAR s: ARRAY 256 OF CHAR; t, e: ARRAY 256 OF CHAR; r, sz, ds, f, i: INTEGER;
  BEGIN r := -1;
    IF (fel = 2) OR (fel = 3) THEN
      f := Al(a);
      IF f >= 0 THEN
        Plan3.Lacat;
        IF virt[f] THEN
          IF fel = 3 THEN r := vn[f] ELSE IF b >= 0 THEN IF b > vn[f] THEN b := vn[f] END; vp[f] := b END; r := vp[f] END
        ELSIF fel = 3 THEN r := Fisiere3.Marime(fh[f])
        ELSE r := Fisiere3.Pozitie(fh[f], b)
        END;
        Plan3.Deschide
      END
    ELSIF Cale(m, 1, a, s) THEN
      IF fel = 6 THEN r := DeschideS(s, b)
      ELSIF fel = 7 THEN r := Elf3.Porneste(SYSTEM.ADR(s[0]), 10)
      ELSE
        i := 0; WHILE s[i + 1] # 0X DO t[i] := s[i + 1]; INC(i) END; t[i] := 0X;
        Plan3.Lacat;
        IF fel = 0 THEN IF Fisiere3.InfoS(t, sz, ds) THEN r := sz * 2 + ds END
        ELSIF fel = 1 THEN
          IF Fisiere3.ElementS(t, b, e, sz, ds) THEN
            i := 0; WHILE e[i] # 0X DO INC(i) END;
            IF Bun(m, 3, c, i + 1) & (i + 1 <= d) THEN Nucleu36.InProgram(c, SYSTEM.ADR(e[0]), i + 1); r := sz * 2 + ds ELSE r := -2 END
          END
        ELSIF fel = 4 THEN IF Fisiere3.FaDosarS(t) THEN r := 0 END
        ELSIF fel = 5 THEN IF Fisiere3.StergeS(t) THEN r := 0 END
        END;
        Plan3.Deschide
      END
    END
    RETURN r
  END Dosar;

  PROCEDURE Da*(h, catre: INTEGER);   (* fisierul h (3..) al programului curent trece la sarcina catre *)
  BEGIN IF (h >= 3) & (h < 3 + FIS) & (fh[h - 3] >= 0) THEN fs[h - 3] := catre END
  END Da;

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
    ELSIF nr = 13 THEN r := Plasa(m, a1, a2, a3, a4)
    ELSIF nr = 14 THEN r := Dosar(m, a1, a2, a3, a4, a5)
    END
    RETURN r
  END Apel;

END Apel7.
