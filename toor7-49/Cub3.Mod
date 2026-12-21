MODULE Cub3;  (* CUB 3 (11 dec 2026): Cub2, pe nucleul Toor7.
     CUB 2 (10 dec 2026): ca Cub1, dar masina "eu" e Tor7.
     CUB 1 (10 dec 2026): serverul Cub - Styx in 3D - scris in Oberon, pentru metal30.
     Un singur cub 7x7x7, inchis ca un tor (dupa 6 vine 0). Totul e fisier si fiecare lucru are locul lui:
       fisierele: x = tipul (extensia), y = numele, z = marimea (0: <1K, 1: <8K ... 6: >=32M);
       unul facut prin Cub sta in celula in care a fost facut;
       masinile stau in colturi: coltul k = (6*bit0, 6*bit1, 6*bit2), "eu" e coltul 0;
       zanele si sarcinile care ruleaza sunt fisiere pe stratul z = 3.
     Pe fir: 9P2000 (Styx). Un dosar = o celula; pasii sunt nume: x+  y-  x+y+z-  x+3  3,5,1  colt5  ..
     In fiecare celula e "harta". Registrul: CUB24.TXT pe stick (x y z marime nume).
     Nucleul (C si assembly) cheama doar procedurile exportate de aici; ce ii trebuie lui Cub de la nucleu
     vine prin Nucleu30 (zanele, ecranul, memoria, cererile catre masinile din colturi).
     Pion & Claude, 10.12.2026 *)

  IMPORT SYSTEM, Fisier, Ceas, Nucleu30;

  CONST
    OB = 512;          (* lucruri in cub *)
    FIDS = 64;         (* fid-uri pe legatura *)
    TAB = 80;          (* legaturi: 0 COM2, 1..15 retea, 16 + id = zanele *)
    MSIZE = 8192;
    NUME = 48;
    SARCINI = 64;

  TYPE
    Nume = ARRAY NUME OF CHAR;
    Lucru = RECORD nume: Nume; x, y, z, fel, colt, marime: INTEGER END;   (* fel: 0 fisier, 1 masina, 2 loc gol *)
    Fid = RECORD folosit, x, y, z, ob, deschis, murdar, buf, lung, cap: INTEGER END;
      (* ob: -1 dosarul celulei, -2 harta, 1000 + id = o zana, altfel lucrul ob *)

  VAR
    lucru: ARRAY OB OF Lucru; n: INTEGER;
    fid: ARRAY TAB OF ARRAY FIDS OF Fid;
    masina: ARRAY 8 OF Nume; legata: ARRAY 8 OF INTEGER;
    incarcat, pornit: BOOLEAN;
    ri, ro, op, canal: INTEGER;            (* mesajul primit, raspunsul, pozitia in raspuns, legatura *)
    amanat: BOOLEAN;
    txt: ARRAY 2048 OF CHAR; nt: INTEGER;
    tmp: Nume; date: ARRAY 8 OF INTEGER;

  (* ---------- siruri ---------- *)
  PROCEDURE Lung(s: ARRAY OF CHAR): INTEGER;
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO INC(i) END
    RETURN i
  END Lung;

  PROCEDURE Egal(a, b: ARRAY OF CHAR): BOOLEAN;
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(a)) & (i < LEN(b)) & (a[i] # 0X) & (a[i] = b[i]) DO INC(i) END
    RETURN ((i = LEN(a)) OR (a[i] = 0X)) & ((i = LEN(b)) OR (b[i] = 0X))
  END Egal;

  PROCEDURE Copiaza(s: ARRAY OF CHAR; VAR d: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) & (i < LEN(d) - 1) DO d[i] := s[i]; INC(i) END; d[i] := 0X
  END Copiaza;

  PROCEDURE DinMemorie(a: INTEGER; VAR d: ARRAY OF CHAR);   (* sir C de la adresa a *)
    VAR i, c: INTEGER;
  BEGIN i := 0; c := SYSTEM.GET8(a);
    WHILE (c # 0) & (i < LEN(d) - 1) DO d[i] := CHR(c); INC(i); c := SYSTEM.GET8(a + i) END; d[i] := 0X
  END DinMemorie;

  PROCEDURE InMemorie(s: ARRAY OF CHAR; a: INTEGER);       (* sir C la adresa a *)
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO SYSTEM.PUT8(a + i, ORD(s[i])); INC(i) END; SYSTEM.PUT8(a + i, 0)
  END InMemorie;

  PROCEDURE Mod7(v: INTEGER): INTEGER;
  BEGIN RETURN v MOD 7
  END Mod7;

  (* h MOD 7 cand h e privit fara semn (ca in C): 2^32 MOD 7 = 4 *)
  PROCEDURE Rest7(h: INTEGER): INTEGER;
    VAR r: INTEGER;
  BEGIN r := h MOD 7; IF h < 0 THEN r := (r + 4) MOD 7 END
    RETURN r
  END Rest7;

  PROCEDURE Hash(s: ARRAY OF CHAR; de, pana: INTEGER): INTEGER;   (* djb2, de la de la pana-1 *)
    VAR h, i: INTEGER;
  BEGIN h := 5381; i := de; WHILE (i < pana) & (s[i] # 0X) DO h := h * 33 + ORD(s[i]); INC(i) END
    RETURN h
  END Hash;

  PROCEDURE Clasa(m: INTEGER): INTEGER;
    VAR z, p: INTEGER;
  BEGIN z := 0; p := 1024; WHILE (z < 6) & (m >= p) DO INC(z); p := p * 8 END
    RETURN z
  END Clasa;

  PROCEDURE Loc(s: ARRAY OF CHAR; marime: INTEGER; VAR x, y, z: INTEGER);   (* tip, nume, marime *)
    VAR k, p: INTEGER;
  BEGIN k := Lung(s); p := k; WHILE (p > 0) & (s[p - 1] # ".") DO DEC(p) END;
    IF p > 0 THEN x := Rest7(Hash(s, p, k)); y := Rest7(Hash(s, 0, p - 1)) ELSE x := 0; y := Rest7(Hash(s, 0, k)) END;
    z := Clasa(marime)
  END Loc;

  PROCEDURE EColt(x, y, z: INTEGER): BOOLEAN;
  BEGIN RETURN ((x = 0) OR (x = 6)) & ((y = 0) OR (y = 6)) & ((z = 0) OR (z = 6))
  END EColt;

  (* ---------- registrul ---------- *)
  PROCEDURE Gaseste(s: ARRAY OF CHAR): INTEGER;   (* un fisier al masinii asteia, dupa nume *)
    VAR i, r: INTEGER;
  BEGIN r := -1; i := 0;
    WHILE (r < 0) & (i < n) DO IF (lucru[i].fel = 0) & (lucru[i].colt = 0) & Egal(lucru[i].nume, s) THEN r := i END; INC(i) END
    RETURN r
  END Gaseste;

  PROCEDURE Adauga(s: ARRAY OF CHAR; x, y, z, marime, fel, colt: INTEGER): INTEGER;
    VAR i, loc: INTEGER;
  BEGIN loc := -1; i := 0;
    WHILE (loc < 0) & (i < n) DO IF lucru[i].fel = 2 THEN loc := i END; INC(i) END;   (* un loc ramas liber *)
    IF (loc < 0) & (n < OB) THEN loc := n; INC(n) END;
    IF loc >= 0 THEN
      Copiaza(s, lucru[loc].nume); lucru[loc].x := x; lucru[loc].y := y; lucru[loc].z := z;
      lucru[loc].fel := fel; lucru[loc].colt := colt; lucru[loc].marime := marime
    END
    RETURN loc
  END Adauga;

  PROCEDURE Sterge(i: INTEGER);
  BEGIN lucru[i].fel := 2; lucru[i].x := 255; lucru[i].nume[0] := 0X
  END Sterge;

  PROCEDURE ScrieNr(f, v: INTEGER);
    VAR t: ARRAY 12 OF CHAR; k: INTEGER;
  BEGIN k := 0; REPEAT t[k] := CHR(ORD("0") + v MOD 10); v := v DIV 10; INC(k) UNTIL v = 0;
    WHILE k > 0 DO DEC(k); Fisier.Scrie(f, ORD(t[k])) END
  END ScrieNr;

  PROCEDURE Salveaza;
    VAR f, i, j: INTEGER;
  BEGIN f := Fisier.Creeaza("CUB24.TXT");
    IF f >= 0 THEN
      FOR i := 0 TO n - 1 DO
        IF (lucru[i].fel = 0) & (lucru[i].colt = 0) THEN
          ScrieNr(f, lucru[i].x); Fisier.Scrie(f, 32); ScrieNr(f, lucru[i].y); Fisier.Scrie(f, 32);
          ScrieNr(f, lucru[i].z); Fisier.Scrie(f, 32); ScrieNr(f, lucru[i].marime); Fisier.Scrie(f, 32);
          j := 0; WHILE (j < NUME) & (lucru[i].nume[j] # 0X) DO Fisier.Scrie(f, ORD(lucru[i].nume[j])); INC(j) END;
          Fisier.Scrie(f, 10)
        END
      END;
      Fisier.Gata(f)
    END
  END Salveaza;

  PROCEDURE Incarca;
    VAR k, f, c, j, i: INTEGER; rand: ARRAY 96 OF CHAR; v: ARRAY 4 OF INTEGER; nm: Nume;
  BEGIN
    IF ~incarcat THEN
      incarcat := TRUE;
      FOR k := 0 TO 7 DO
        IF k = 0 THEN nm := "eu" ELSE nm := "liber" END;
        j := Adauga(nm, (k MOD 2) * 6, (k DIV 2 MOD 2) * 6, (k DIV 4) * 6, 0, 1, k)
      END;
      f := Fisier.Deschide("CUB24.TXT");
      IF f < 0 THEN j := Adauga("CUB24.TXT", 0, 0, 0, 0, 0, 0)
      ELSE
        j := 0;
        REPEAT
          c := Fisier.Citeste(f);
          IF (c >= 0) & (c # 10) THEN IF j < 95 THEN rand[j] := CHR(c); INC(j) END
          ELSE
            rand[j] := 0X;
            IF j > 0 THEN
              i := 0;
              FOR k := 0 TO 3 DO
                v[k] := 0;
                WHILE rand[i] = " " DO INC(i) END;
                WHILE (rand[i] >= "0") & (rand[i] <= "9") DO v[k] := v[k] * 10 + ORD(rand[i]) - ORD("0"); INC(i) END
              END;
              WHILE rand[i] = " " DO INC(i) END;
              k := 0; WHILE (rand[i] # 0X) & (k < NUME - 1) DO nm[k] := rand[i]; INC(k); INC(i) END; nm[k] := 0X;
              IF (k > 0) & (Gaseste(nm) < 0) THEN k := Adauga(nm, Mod7(v[0]), Mod7(v[1]), Mod7(v[2]), v[3], 0, 0) END
            END;
            j := 0
          END
        UNTIL c < 0;
        Fisier.Gata(f)
      END
    END
  END Incarca;

  (* ---------- zanele (de la nucleu) ---------- *)
  PROCEDURE Zana(id: INTEGER; VAR s: Nume; VAR x, y, z: INTEGER): BOOLEAN;   (* zana-NUME / nucleu-NUME, pe stratul z = 3 *)
    VAR fel, h, i: INTEGER; nm: Nume;
  BEGIN fel := Nucleu30.Zana(id, SYSTEM.ADR(tmp));
    IF fel > 0 THEN
      DinMemorie(SYSTEM.ADR(tmp), nm);
      h := Hash(nm, 0, NUME); x := Rest7(h); y := Rest7(h DIV 7); z := 3;
      IF fel = 1 THEN s := "zana-" ELSE s := "nucleu-" END;
      i := Lung(s); h := 0;
      WHILE (nm[h] # 0X) & (i < NUME - 1) DO s[i] := nm[h]; INC(i); INC(h) END; s[i] := 0X
    END
    RETURN fel > 0
  END Zana;

  PROCEDURE NumeOb(ob: INTEGER; VAR s: Nume);
    VAR x, y, z: INTEGER; b: BOOLEAN;
  BEGIN
    IF ob = -2 THEN s := "harta"
    ELSIF ob >= 1000 THEN b := Zana(ob - 1000, s, x, y, z)
    ELSIF ob >= 0 THEN s := lucru[ob].nume
    ELSE s := ""
    END
  END NumeOb;

  PROCEDURE Numara(x, y, z: INTEGER): INTEGER;
    VAR i, k, a, b, c: INTEGER; s: Nume;
  BEGIN k := 0;
    FOR i := 0 TO n - 1 DO IF (lucru[i].x = x) & (lucru[i].y = y) & (lucru[i].z = z) THEN INC(k) END END;
    FOR i := 2 TO SARCINI - 1 DO IF Zana(i, s, a, b, c) & (a = x) & (b = y) & (c = z) THEN INC(k) END END
    RETURN k
  END Numara;

  (* ---------- textul lucrurilor care nu sunt pe stick ---------- *)
  PROCEDURE TS(s: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) & (nt < LEN(txt) - 1) DO txt[nt] := s[i]; INC(nt); INC(i) END
  END TS;

  PROCEDURE NL;
  BEGIN IF nt < LEN(txt) - 1 THEN txt[nt] := 0AX; INC(nt) END
  END NL;

  PROCEDURE TN(v: INTEGER);
    VAR t: ARRAY 12 OF CHAR; k: INTEGER;
  BEGIN IF v < 0 THEN TS("-"); v := -v END;
    k := 0; REPEAT t[k] := CHR(ORD("0") + v MOD 10); v := v DIV 10; INC(k) UNTIL v = 0;
    WHILE k > 0 DO DEC(k); IF nt < LEN(txt) - 1 THEN txt[nt] := t[k]; INC(nt) END END
  END TN;

  PROCEDURE Text(x, y, z, ob: INTEGER);
    VAR dx, dy, dz, k, i: INTEGER; s: Nume;
  BEGIN nt := 0;
    IF ob = -2 THEN
      TS("Cub - celula "); TN(x); TS(","); TN(y); TS(","); TN(z); TS("  (cubul e un tor 7x7x7: dupa 6 vine 0)"); NL;
      TS("Aici: "); TN(Numara(x, y, z)); TS(" lucruri."); NL; TS("Vecinii (pasul: cate lucruri):"); NL;
      FOR dz := -1 TO 1 DO FOR dy := -1 TO 1 DO FOR dx := -1 TO 1 DO
        IF (dx # 0) OR (dy # 0) OR (dz # 0) THEN
          k := Numara(Mod7(x + dx), Mod7(y + dy), Mod7(z + dz));
          IF k > 0 THEN
            IF dx > 0 THEN TS("x+") ELSIF dx < 0 THEN TS("x-") END;
            IF dy > 0 THEN TS("y+") ELSIF dy < 0 THEN TS("y-") END;
            IF dz > 0 THEN TS("z+") ELSIF dz < 0 THEN TS("z-") END;
            TS(": "); TN(k); NL
          END
        END
      END END END;
      TS("Pasi: cd x+ | cd x+y+z- (pe diagonala) | cd x+3 | cd 3,5,1 | cd colt5 | cd .. (centrul)"); NL
    ELSIF ob >= 1000 THEN
      k := Nucleu30.ZanaInfo(ob - 1000, SYSTEM.ADR(date)); NumeOb(ob, s);
      TS("zana "); TS(s); NL; TS("sarcina "); TN(ob - 1000);
      IF date[0] = 2 THEN NL; TS("stare: doarme") ELSE NL; TS("stare: lucreaza") END; NL;
      TS("comutari: "); TN(date[1]); NL;
      IF date[3] > 0 THEN TS("panoul "); TN(date[2]); TS(", celula "); TN(date[3]); TS(" x "); TN(date[4]); NL END
    ELSIF (ob >= 0) & (lucru[ob].fel = 1) & (lucru[ob].colt = 0) THEN
      k := Nucleu30.Ecran(SYSTEM.ADR(date));
      TS("masina: eu (Toor7)"); NL; TS("ecran "); TN(date[0]); TS(" x "); TN(date[1]); NL;
      TS("de la pornire: "); TN(date[2]); TS(" s"); NL; TS("obiecte in cub: "); TN(n); NL;
      TS("Cub e scris in Oberon (Cub3.Mod), pe nucleul Toor7"); NL
    ELSIF (ob >= 0) & (lucru[ob].fel = 1) & (masina[lucru[ob].colt][0] # 0X) THEN
      k := 0; FOR i := 0 TO n - 1 DO IF (lucru[i].fel = 0) & (lucru[i].colt = lucru[ob].colt) THEN INC(k) END END;
      TS("masina: "); TS(masina[lucru[ob].colt]); TS(" (coltul "); TN(lucru[ob].colt); TS(")"); NL;
      TS("legata de "); TN((Ceas.Ms() - legata[lucru[ob].colt]) DIV 1000); TS(" s"); NL;
      TS("fisierele ei in cub: "); TN(k); NL
    ELSIF (ob >= 0) & (lucru[ob].fel = 1) THEN TS("coltul "); TN(lucru[ob].colt); TS(": nicio masina legata inca"); NL
    ELSIF ob >= 0 THEN TS("fisier de pe masina "); TS(masina[lucru[ob].colt]); TS(" (coltul "); TN(lucru[ob].colt); TS(")"); NL
    END
  END Text;

  (* ---------- 9P: citit si scris ---------- *)
  PROCEDURE G(a, k: INTEGER): INTEGER;   (* k octeti, cel mai mic primul (k <= 4) *)
    VAR v, i: INTEGER;
  BEGIN v := 0; FOR i := k - 1 TO 0 BY -1 DO v := v * 256 + SYSTEM.GET8(a + i) END
    RETURN v
  END G;

  PROCEDURE P(v, k: INTEGER);
    VAR i: INTEGER;
  BEGIN FOR i := 0 TO k - 1 DO SYSTEM.PUT8(ro + op, v MOD 256); v := ASR(v, 8); INC(op) END
  END P;

  PROCEDURE PS(s: ARRAY OF CHAR);
    VAR i, k: INTEGER;
  BEGIN k := Lung(s); P(k, 2); FOR i := 0 TO k - 1 DO SYSTEM.PUT8(ro + op, ORD(s[i])); INC(op) END
  END PS;

  PROCEDURE Sir(a: INTEGER; VAR s: ARRAY OF CHAR): INTEGER;   (* sir 9P de la a; intoarce lungimea lui *)
    VAR l, i: INTEGER;
  BEGIN l := G(a, 2); i := 0;
    WHILE (i < l) & (i < LEN(s) - 1) DO s[i] := CHR(SYSTEM.GET8(a + 2 + i)); INC(i) END; s[i] := 0X
    RETURN l
  END Sir;

  PROCEDURE Cale(VAR f: Fid): INTEGER;   (* qid.path, 32 de biti ajung *)
    VAR c: INTEGER;
  BEGIN c := (f.x * 49 + f.y * 7 + f.z) * 65536;
    IF f.ob = -1 THEN c := c + 65535 ELSIF f.ob = -2 THEN c := c + 65534 ELSE c := c + f.ob MOD 32768 END
    RETURN c
  END Cale;

  PROCEDURE Qid(dir: BOOLEAN; cale: INTEGER);
  BEGIN IF dir THEN P(128, 1) ELSE P(0, 1) END; P(0, 4); P(cale, 4); P(0, 4)
  END Qid;

  PROCEDURE Stat(s: ARRAY OF CHAR; dir: BOOLEAN; cale, lung: INTEGER);
    VAR start, k: INTEGER;
  BEGIN start := op; P(0, 2); P(0, 2); P(0, 4); Qid(dir, cale);
    IF dir THEN P(800001EDH, 4) ELSE P(1A4H, 4) END;
    P(0, 4); P(0, 4); P(lung, 4); P(0, 4);
    PS(s); PS("pion"); PS("pion"); PS("pion");
    k := op - start - 2; SYSTEM.PUT8(ro + start, k MOD 256); SYSTEM.PUT8(ro + start + 1, k DIV 256)
  END Stat;

  PROCEDURE Eroare(tag: INTEGER; s: ARRAY OF CHAR);
  BEGIN op := 0; P(0, 4); P(107, 1); P(tag, 2); PS(s)
  END Eroare;

  PROCEDURE Pas(w: ARRAY OF CHAR; VAR x, y, z: INTEGER): BOOLEAN;   (* un pas prin cub; FALSE = nu e pas *)
    VAR a, b, c, i, s, k: INTEGER; ax: CHAR; ok: BOOLEAN;
  BEGIN ok := TRUE;
    IF Egal(w, "..") THEN x := 3; y := 3; z := 3
    ELSIF (w[0] = "c") & (w[1] = "o") & (w[2] = "l") & (w[3] = "t") & (w[4] >= "0") & (w[4] <= "7") & (w[5] = 0X) THEN
      k := ORD(w[4]) - ORD("0"); x := (k MOD 2) * 6; y := (k DIV 2 MOD 2) * 6; z := (k DIV 4) * 6
    ELSIF (w[0] >= "0") & (w[0] <= "6") & (w[1] = ",") & (w[2] >= "0") & (w[2] <= "6") & (w[3] = ",") & (w[4] >= "0") & (w[4] <= "6") & (w[5] = 0X) THEN
      x := ORD(w[0]) - ORD("0"); y := ORD(w[2]) - ORD("0"); z := ORD(w[4]) - ORD("0")
    ELSE
      a := x; b := y; c := z; i := 0; ok := w[0] # 0X;
      WHILE ok & (w[i] # 0X) DO             (* x+  x-  x+y-z+  x+3 ; merge si +x, -y *)
        IF (w[i] = "+") OR (w[i] = "-") THEN ax := w[i + 1]; IF w[i] = "+" THEN s := 1 ELSE s := -1 END
        ELSE ax := w[i]; IF w[i + 1] = "+" THEN s := 1 ELSIF w[i + 1] = "-" THEN s := -1 ELSE s := 0 END
        END;
        IF (s = 0) OR (w[i + 1] = 0X) THEN ok := FALSE
        ELSE
          i := i + 2; k := 0;
          WHILE (w[i] >= "0") & (w[i] <= "9") DO k := k * 10 + ORD(w[i]) - ORD("0"); INC(i) END;
          IF k = 0 THEN k := 1 END;
          IF ax = "x" THEN a := a + s * k ELSIF ax = "y" THEN b := b + s * k ELSIF ax = "z" THEN c := c + s * k ELSE ok := FALSE END
        END
      END;
      IF ok THEN x := Mod7(a); y := Mod7(b); z := Mod7(c) END
    END
    RETURN ok
  END Pas;

  PROCEDURE LaDistanta(ob: INTEGER): BOOLEAN;
  BEGIN RETURN (ob >= 0) & (ob < 1000) & (lucru[ob].fel = 0) & (lucru[ob].colt # 0)
  END LaDistanta;

  PROCEDURE EFisier(ob: INTEGER): BOOLEAN;
  BEGIN RETURN (ob >= 0) & (ob < 1000) & (lucru[ob].fel = 0)
  END EFisier;

  PROCEDURE Pune(VAR f: Fid; c: INTEGER);   (* un octet la sfarsitul memoriei fid-ului *)
    VAR nou, i: INTEGER;
  BEGIN
    IF f.lung = f.cap THEN
      IF f.cap = 0 THEN f.cap := 4096 ELSE f.cap := f.cap * 2 END;
      nou := Nucleu30.Aloca(f.cap);
      FOR i := 0 TO f.lung - 1 DO SYSTEM.PUT8(nou + i, SYSTEM.GET8(f.buf + i)) END;
      IF f.buf # 0 THEN Nucleu30.Elibereaza(f.buf) END;
      f.buf := nou
    END;
    SYSTEM.PUT8(f.buf + f.lung, c); INC(f.lung)
  END Pune;

  PROCEDURE IncarcaFisier(VAR f: Fid);
    VAR h, c: INTEGER;
  BEGIN f.lung := 0;
    h := Fisier.Deschide(lucru[f.ob].nume);
    IF h >= 0 THEN c := Fisier.Citeste(h); WHILE c >= 0 DO Pune(f, c); c := Fisier.Citeste(h) END; Fisier.Gata(h) END
  END IncarcaFisier;

  PROCEDURE Elibereaza(VAR f: Fid);
    VAR h, i: INTEGER;
  BEGIN
    IF f.murdar # 0 THEN
      IF EFisier(f.ob) & (lucru[f.ob].colt = 0) THEN
        h := Fisier.Creeaza(lucru[f.ob].nume);
        IF h >= 0 THEN FOR i := 0 TO f.lung - 1 DO Fisier.Scrie(h, SYSTEM.GET8(f.buf + i)) END; Fisier.Gata(h) END;
        lucru[f.ob].marime := f.lung; Salveaza
      END
    END;
    IF f.buf # 0 THEN Nucleu30.Elibereaza(f.buf) END;
    f.buf := 0; f.lung := 0; f.cap := 0; f.folosit := 0; f.murdar := 0; f.deschis := 0
  END Elibereaza;

  PROCEDURE TextInFid(VAR f: Fid);
    VAR i: INTEGER;
  BEGIN Text(f.x, f.y, f.z, f.ob); f.lung := 0; FOR i := 0 TO nt - 1 DO Pune(f, ORD(txt[i])) END
  END TextInFid;

  PROCEDURE Lista(VAR f: Fid; off, cnt: INTEGER);   (* dosarul: harta, lucrurile din celula, zanele de aici *)
    VAR i, x, y, z, poz, start, m: INTEGER; t: Fid; s: Nume;
  BEGIN
    t := f; poz := 0; start := op;
    i := -1;
    WHILE i < n + SARCINI DO
      m := -100;
      IF i = -1 THEN m := -2
      ELSIF i < n THEN IF (lucru[i].x = f.x) & (lucru[i].y = f.y) & (lucru[i].z = f.z) THEN m := i END
      ELSIF (i - n >= 2) & Zana(i - n, s, x, y, z) & (x = f.x) & (y = f.y) & (z = f.z) THEN m := 1000 + i - n
      END;
      IF m # -100 THEN
        t.ob := m; NumeOb(m, s);
        x := op;
        IF EFisier(m) THEN Stat(s, FALSE, Cale(t), lucru[m].marime) ELSE Stat(s, FALSE, Cale(t), 0) END;
        IF (poz < off) OR (op - start > cnt) THEN y := op - x; op := x; IF poz < off THEN poz := poz + y ELSE i := n + SARCINI END
        ELSE poz := poz + (op - x)
        END
      END;
      INC(i)
    END
  END Lista;

  PROCEDURE Mesaj0(): INTEGER;
    VAR tip, tag, a, k, nn, nw, facut, poz, l, o, m, x, y, z, off, cnt, mod, perm: INTEGER;
      f, d: INTEGER; t: Fid; w, zn: Nume; ok: BOOLEAN;
  BEGIN
    tip := SYSTEM.GET8(ri + 4); tag := G(ri + 5, 2); a := ri + 7;
    op := 4; P(tip + 1, 1); P(tag, 2); amanat := FALSE;
    IF tip = 100 THEN                                   (* Tversion *)
      m := G(a, 4); IF m > MSIZE THEN m := MSIZE END;
      FOR k := 0 TO FIDS - 1 DO IF fid[canal][k].folosit # 0 THEN Elibereaza(fid[canal][k]) END END;
      P(m, 4); PS("9P2000")
    ELSIF tip = 102 THEN Eroare(tag, "Cub nu cere parola")
    ELSIF tip = 104 THEN                                (* Tattach: intri in cub la centru *)
      f := G(a, 4);
      IF (f < 0) OR (f >= FIDS) THEN Eroare(tag, "prea multe fid-uri")
      ELSE
        IF fid[canal][f].folosit # 0 THEN Elibereaza(fid[canal][f]) END;
        fid[canal][f].folosit := 1; fid[canal][f].x := 3; fid[canal][f].y := 3; fid[canal][f].z := 3;
        fid[canal][f].ob := -1; fid[canal][f].deschis := 0; fid[canal][f].murdar := 0;
        Qid(TRUE, Cale(fid[canal][f]))
      END
    ELSIF tip = 108 THEN                                (* Tflush *)
    ELSIF tip = 110 THEN                                (* Twalk: pasi prin cub *)
      f := G(a, 4); nn := G(a + 4, 4); nw := G(a + 8, 2);
      IF (f < 0) OR (f >= FIDS) OR (fid[canal][f].folosit = 0) OR (nn < 0) OR (nn >= FIDS) THEN Eroare(tag, "fid necunoscut")
      ELSE
        t := fid[canal][f]; t.buf := 0; t.lung := 0; t.cap := 0; t.deschis := 0; t.murdar := 0;
        poz := op; P(0, 2); facut := 0; d := a + 10; ok := TRUE;
        WHILE ok & (facut < nw) DO
          l := Sir(d, w); d := d + 2 + l;
          IF t.ob # -1 THEN ok := FALSE
          ELSIF Pas(w, t.x, t.y, t.z) THEN Qid(TRUE, Cale(t)); INC(facut)
          ELSE
            m := -100;
            IF Egal(w, "harta") THEN m := -2 END;
            k := 0; WHILE (m = -100) & (k < n) DO
              IF (lucru[k].x = t.x) & (lucru[k].y = t.y) & (lucru[k].z = t.z) & Egal(lucru[k].nume, w) THEN m := k END; INC(k)
            END;
            k := 2; WHILE (m = -100) & (k < SARCINI) DO
              IF Zana(k, zn, x, y, z) & (x = t.x) & (y = t.y) & (z = t.z) & Egal(zn, w) THEN m := 1000 + k END; INC(k)
            END;
            IF m = -100 THEN ok := FALSE ELSE t.ob := m; Qid(FALSE, Cale(t)); INC(facut) END
          END
        END;
        IF (facut = 0) & (nw > 0) THEN Eroare(tag, "nu e nimic acolo")
        ELSE
          SYSTEM.PUT8(ro + poz, facut); SYSTEM.PUT8(ro + poz + 1, 0);
          IF facut = nw THEN
            IF (nn # f) & (fid[canal][nn].folosit # 0) THEN Elibereaza(fid[canal][nn]) END;
            fid[canal][nn] := t; fid[canal][nn].folosit := 1
          END
        END
      END
    ELSIF tip = 112 THEN                                (* Topen *)
      f := G(a, 4); mod := SYSTEM.GET8(a + 4);
      IF (f < 0) OR (f >= FIDS) OR (fid[canal][f].folosit = 0) THEN Eroare(tag, "fid necunoscut")
      ELSIF LaDistanta(fid[canal][f].ob) & ((mod MOD 4 # 0) OR (mod DIV 16 MOD 2 = 1)) THEN Eroare(tag, "fisier de pe alta masina: doar citire")
      ELSE
        IF LaDistanta(fid[canal][f].ob) THEN
        ELSIF EFisier(fid[canal][f].ob) THEN
          IF mod DIV 16 MOD 2 = 1 THEN fid[canal][f].lung := 0; fid[canal][f].murdar := 1 ELSE IncarcaFisier(fid[canal][f]) END
        ELSIF fid[canal][f].ob # -1 THEN TextInFid(fid[canal][f])
        END;
        fid[canal][f].deschis := 1;
        Qid(fid[canal][f].ob = -1, Cale(fid[canal][f])); P(MSIZE - 24, 4)
      END
    ELSIF tip = 114 THEN                                (* Tcreate: un fisier nou sta in celula unde l-ai facut *)
      f := G(a, 4); l := Sir(a + 4, w); perm := G(a + 6 + l, 4);
      IF (f < 0) OR (f >= FIDS) OR (fid[canal][f].folosit = 0) OR (fid[canal][f].ob # -1) THEN Eroare(tag, "faci fisiere doar intr-o celula")
      ELSIF ASR(perm, 31) # 0 THEN Eroare(tag, "celulele exista deja: nu se fac dosare")
      ELSE
        o := Gaseste(w);
        IF o >= 0 THEN lucru[o].x := fid[canal][f].x; lucru[o].y := fid[canal][f].y; lucru[o].z := fid[canal][f].z
        ELSE o := Adauga(w, fid[canal][f].x, fid[canal][f].y, fid[canal][f].z, 0, 0, 0)
        END;
        IF o < 0 THEN Eroare(tag, "cubul e plin")
        ELSE Salveaza;
          fid[canal][f].ob := o; fid[canal][f].deschis := 1; fid[canal][f].murdar := 1; fid[canal][f].lung := 0;
          Qid(FALSE, Cale(fid[canal][f])); P(MSIZE - 24, 4)
        END
      END
    ELSIF tip = 116 THEN                                (* Tread *)
      f := G(a, 4); off := G(a + 4, 4); cnt := G(a + 12, 4);
      IF cnt > MSIZE - 24 THEN cnt := MSIZE - 24 END;
      IF (f < 0) OR (f >= FIDS) OR (fid[canal][f].folosit = 0) THEN Eroare(tag, "fid necunoscut")
      ELSIF LaDistanta(fid[canal][f].ob) THEN           (* il cerem masinii din colt; raspunsul vine mai tarziu *)
        o := fid[canal][f].ob; InMemorie(lucru[o].nume, SYSTEM.ADR(tmp));
        IF Nucleu30.Cere(lucru[o].colt, SYSTEM.ADR(tmp), off, cnt, tag) = 0 THEN Eroare(tag, "masina din colt nu mai raspunde")
        ELSE amanat := TRUE
        END
      ELSE
        poz := op; P(0, 4);
        IF fid[canal][f].ob = -1 THEN Lista(fid[canal][f], off, cnt)
        ELSE
          k := fid[canal][f].lung - off; IF k < 0 THEN k := 0 END; IF k > cnt THEN k := cnt END;
          FOR x := 0 TO k - 1 DO SYSTEM.PUT8(ro + op, SYSTEM.GET8(fid[canal][f].buf + off + x)); INC(op) END
        END;
        k := op - poz - 4; SYSTEM.PUT8(ro + poz, k MOD 256); SYSTEM.PUT8(ro + poz + 1, k DIV 256)
      END
    ELSIF tip = 118 THEN                                (* Twrite *)
      f := G(a, 4); off := G(a + 4, 4); cnt := G(a + 12, 4);
      IF (f < 0) OR (f >= FIDS) OR (fid[canal][f].folosit = 0) OR ~EFisier(fid[canal][f].ob) OR LaDistanta(fid[canal][f].ob) THEN Eroare(tag, "aici nu se scrie")
      ELSE
        WHILE fid[canal][f].lung < off DO Pune(fid[canal][f], 0) END;
        FOR x := 0 TO cnt - 1 DO
          IF off + x < fid[canal][f].lung THEN SYSTEM.PUT8(fid[canal][f].buf + off + x, SYSTEM.GET8(a + 16 + x))
          ELSE Pune(fid[canal][f], SYSTEM.GET8(a + 16 + x))
          END
        END;
        fid[canal][f].murdar := 1; P(cnt, 4)
      END
    ELSIF tip = 120 THEN                                (* Tclunk *)
      f := G(a, 4); IF (f >= 0) & (f < FIDS) & (fid[canal][f].folosit # 0) THEN Elibereaza(fid[canal][f]) END
    ELSIF tip = 122 THEN                                (* Tremove: scoate fisierul din cub (pe stick ramane) *)
      f := G(a, 4);
      IF (f < 0) OR (f >= FIDS) OR (fid[canal][f].folosit = 0) THEN Eroare(tag, "fid necunoscut")
      ELSIF LaDistanta(fid[canal][f].ob) THEN Eroare(tag, "fisier de pe alta masina: nu se sterge de aici")
      ELSE
        IF EFisier(fid[canal][f].ob) THEN fid[canal][f].murdar := 0; Sterge(fid[canal][f].ob); Salveaza END;
        Elibereaza(fid[canal][f])
      END
    ELSIF tip = 124 THEN                                (* Tstat *)
      f := G(a, 4);
      IF (f < 0) OR (f >= FIDS) OR (fid[canal][f].folosit = 0) THEN Eroare(tag, "fid necunoscut")
      ELSE
        poz := op; P(0, 2); t := fid[canal][f];
        IF t.ob = -1 THEN
          w[0] := CHR(ORD("0") + t.x); w[1] := ","; w[2] := CHR(ORD("0") + t.y); w[3] := ","; w[4] := CHR(ORD("0") + t.z); w[5] := 0X;
          Stat(w, TRUE, Cale(t), 0)
        ELSE
          NumeOb(t.ob, w);
          IF LaDistanta(t.ob) THEN Stat(w, FALSE, Cale(t), lucru[t.ob].marime)
          ELSIF EFisier(t.ob) THEN IF t.deschis # 0 THEN Stat(w, FALSE, Cale(t), t.lung) ELSE Stat(w, FALSE, Cale(t), lucru[t.ob].marime) END
          ELSE Text(t.x, t.y, t.z, t.ob); Stat(w, FALSE, Cale(t), nt)
          END
        END;
        k := op - poz - 2; SYSTEM.PUT8(ro + poz, k MOD 256); SYSTEM.PUT8(ro + poz + 1, k DIV 256)
      END
    ELSIF tip = 126 THEN                                (* Twstat: acceptat, fara schimbari *)
    ELSE Eroare(tag, "mesaj necunoscut")
    END;
    IF amanat THEN op := 0
    ELSE SYSTEM.PUT8(ro, op MOD 256); SYSTEM.PUT8(ro + 1, op DIV 256 MOD 256); SYSTEM.PUT8(ro + 2, op DIV 65536); SYSTEM.PUT8(ro + 3, 0)
    END
    RETURN op
  END Mesaj0;

  (* ---------- ce cheama nucleul ---------- *)

  (* un mesaj 9P de la adresa intrare; raspunsul la iesire; intoarce lungimea (0 = vine mai tarziu) *)
  PROCEDURE Mesaj*(c, intrare, iesire: INTEGER): INTEGER;
    VAR r: INTEGER;
  BEGIN
    IF ~incarcat THEN Incarca END;
    IF (c < 0) OR (c >= TAB) THEN r := -1
    ELSE canal := c; ri := intrare; ro := iesire; r := Mesaj0()
    END
    RETURN r
  END Mesaj;

  PROCEDURE Uita*(c: INTEGER);   (* o legatura s-a inchis / o zana s-a terminat *)
    VAR k: INTEGER;
  BEGIN IF (c >= 0) & (c < TAB) THEN FOR k := 0 TO FIDS - 1 DO IF fid[c][k].folosit # 0 THEN Elibereaza(fid[c][k]) END END END
  END Uita;

  PROCEDURE Porneste*;
  BEGIN pornit := TRUE; Incarca
  END Porneste;

  PROCEDURE Lucruri*(): INTEGER;
  BEGIN RETURN n
  END Lucruri;

  PROCEDURE Nou*(adrNume: INTEGER);   (* un fisier nou facut de un program isi primeste locul *)
    VAR x, y, z, k: INTEGER; s: Nume;
  BEGIN
    IF pornit THEN
      IF ~incarcat THEN Incarca END;
      DinMemorie(adrNume, s);
      IF Gaseste(s) < 0 THEN Loc(s, 0, x, y, z); k := Adauga(s, x, y, z, 0, 0, 0); IF k >= 0 THEN Salveaza END END
    END
  END Nou;

  (* masinile din colturi (le cheama reteaua) *)
  PROCEDURE Numeste*(colt, adrNume: INTEGER);
    VAR i: INTEGER; s: Nume;
  BEGIN
    IF adrNume = 0 THEN s := "" ELSE DinMemorie(adrNume, s) END;
    Copiaza(s, masina[colt]); legata[colt] := Ceas.Ms();
    FOR i := 0 TO n - 1 DO
      IF (lucru[i].fel = 1) & (lucru[i].colt = colt) THEN IF s[0] = 0X THEN lucru[i].nume := "liber" ELSE Copiaza(s, lucru[i].nume) END END
    END
  END Numeste;

  PROCEDURE Ocupat*(colt: INTEGER): INTEGER;
    VAR r: INTEGER;
  BEGIN IF masina[colt][0] # 0X THEN r := 1 ELSE r := 0 END
    RETURN r
  END Ocupat;

  PROCEDURE StergeColt*(colt: INTEGER);   (* fisierele unei masini (inainte de lista noua sau cand pleaca) *)
    VAR i: INTEGER;
  BEGIN FOR i := 0 TO n - 1 DO IF (lucru[i].fel = 0) & (lucru[i].colt = colt) THEN Sterge(i) END END
  END StergeColt;

  PROCEDURE AdaugaColt*(colt, adrNume, marime: INTEGER);
    VAR x, y, z, k: INTEGER; s: Nume;
  BEGIN DinMemorie(adrNume, s); Loc(s, marime, x, y, z); k := Adauga(s, x, y, z, marime, 0, colt)
  END AdaugaColt;

  (* pentru browser: lucrul i -> nume la adrNume, [x, y, z, fel, marime, colt] la adrDate; FALSE = loc gol *)
  PROCEDURE Lucrul*(i, adrNume, adrDate: INTEGER): BOOLEAN;
    VAR ok: BOOLEAN;
  BEGIN ok := (i >= 0) & (i < n) & (lucru[i].fel # 2);
    IF ok THEN
      InMemorie(lucru[i].nume, adrNume);
      SYSTEM.PUT32(adrDate, lucru[i].x); SYSTEM.PUT32(adrDate + 4, lucru[i].y); SYSTEM.PUT32(adrDate + 8, lucru[i].z);
      SYSTEM.PUT32(adrDate + 12, lucru[i].fel); SYSTEM.PUT32(adrDate + 16, lucru[i].marime); SYSTEM.PUT32(adrDate + 20, lucru[i].colt)
    END
    RETURN ok
  END Lucrul;

  (* pentru browser: zana id -> nume si loc; FALSE = nu e *)
  PROCEDURE ZanaLoc*(id, adrNume, adrDate: INTEGER): BOOLEAN;
    VAR x, y, z: INTEGER; s: Nume; ok: BOOLEAN;
  BEGIN ok := Zana(id, s, x, y, z);
    IF ok THEN InMemorie(s, adrNume); SYSTEM.PUT32(adrDate, x); SYSTEM.PUT32(adrDate + 4, y); SYSTEM.PUT32(adrDate + 8, z) END
    RETURN ok
  END ZanaLoc;

  (* pentru browser: ce e "nume" in celula x,y,z?  1 fisier de pe stick (nume la adrNume),
     2 text (la adrIesire, lungimea in SYSTEM.GET32(adrIesire - 4) ... vezi Textul), 3 pe alta masina, 0 nimic *)
  PROCEDURE Ce*(x, y, z, adrNume, adrIesire: INTEGER): INTEGER;
    VAR k, m, a, b, c, r, i: INTEGER; s, w: Nume;
  BEGIN DinMemorie(adrNume, w); m := -100;
    IF Egal(w, "harta") THEN m := -2 END;
    k := 0; WHILE (m = -100) & (k < n) DO
      IF (lucru[k].fel # 2) & (lucru[k].x = x) & (lucru[k].y = y) & (lucru[k].z = z) & Egal(lucru[k].nume, w) THEN m := k END; INC(k)
    END;
    k := 2; WHILE (m = -100) & (k < SARCINI) DO
      IF Zana(k, s, a, b, c) & (a = x) & (b = y) & (c = z) & Egal(s, w) THEN m := 1000 + k END; INC(k)
    END;
    IF m = -100 THEN r := 0
    ELSIF LaDistanta(m) THEN r := 3
    ELSIF EFisier(m) THEN r := 1
    ELSE Text(x, y, z, m); SYSTEM.PUT32(adrIesire, nt); FOR i := 0 TO nt - 1 DO SYSTEM.PUT8(adrIesire + 4 + i, ORD(txt[i])) END; r := 2
    END
    RETURN r
  END Ce;

END Cub3.
