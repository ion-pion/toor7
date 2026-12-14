MODULE Dns8;  (* DNS 8 (14 dec 2026): Dns7 cu Retea14.
     DNS 7 (14 dec 2026): numele pentru programele Linux, fara UDP adevarat. Un program Linux (musl, glibc) intreaba
     DNS-ul trimitand un pachet UDP la portul 53; puntea8 il da aici: intrebarea "A" devine o celula a cubului care doar afla
     numele (Retea13, "nume:0"), iar cand celula stie adresa, raspunsul DNS e scris de aici, ca de la un server adevarat.
     Intrebarile de alt fel (AAAA ...) primesc raspuns gol pe loc. Programul nu vede diferenta: getaddrinfo merge.
     Cate 4 intrebari pe soclu, 16 socluri. Pion & Claude, 14.12.2026 *)
  IMPORT SYSTEM, Nucleu36, Retea14;

  CONST NS = 16; NQ = 4; QB = 300;

  VAR
    qst, qcel, qn, qtip: ARRAY NS * NQ OF INTEGER;   (* 0 liber, 1 asteapta numele, 2 raspuns gata *)
    qb: ARRAY NS * NQ, QB OF CHAR;   (* antetul + intrebarea, cum au venit *)
    ip: ARRAY NS * NQ, 4 OF CHAR; qok: ARRAY NS * NQ OF BOOLEAN;
    pk: ARRAY 600 OF CHAR;
    nm: ARRAY 300 OF CHAR;

  PROCEDURE B(VAR a: ARRAY OF CHAR; i: INTEGER): INTEGER;
  BEGIN RETURN ORD(a[i]) MOD 256
  END B;

  PROCEDURE Trimite*(s, off, n, zana: INTEGER): INTEGER;   (* intrebarea din program (n octeti la off) *)
    VAR k, q, p, l, i, j, r: INTEGER;
  BEGIN
    r := -11;
    IF (s >= 0) & (s < NS) & (n >= 17) & (n <= LEN(pk)) THEN
      Nucleu36.DinProgram(SYSTEM.ADR(pk[0]), off, n);
      k := -1; FOR q := NQ - 1 TO 0 BY -1 DO IF qst[s * NQ + q] = 0 THEN k := s * NQ + q END END;
      IF k >= 0 THEN
        p := 12; j := 0;   (* numele: etichete -> "a.b.c" *)
        WHILE (p < n) & (B(pk, p) # 0) & (B(pk, p) < 64) & (j < 250) DO
          l := B(pk, p); IF j > 0 THEN nm[j] := "."; INC(j) END;
          FOR i := 1 TO l DO IF (p + i < n) & (j < 250) THEN nm[j] := pk[p + i]; INC(j) END END;
          p := p + 1 + l
        END;
        IF (p + 5 <= n) & (p + 5 <= QB) THEN
          qn[k] := p + 5; FOR i := 0 TO p + 4 DO qb[k][i] := pk[i] END;
          qtip[k] := B(pk, p + 1) * 256 + B(pk, p + 2); qok[k] := FALSE;
          IF (qtip[k] = 1) & (j > 0) THEN
            nm[j] := ":"; nm[j + 1] := "0"; nm[j + 2] := 0X;
            qcel[k] := Retea14.LDeschide(SYSTEM.ADR(nm[0]), j + 2, zana);
            IF qcel[k] >= 0 THEN qst[k] := 1 ELSE qst[k] := 2 END
          ELSE qcel[k] := -1; qst[k] := 2   (* AAAA si celelalte: raspuns gol *)
          END;
          r := n
        END
      END
    END
    RETURN r
  END Trimite;

  PROCEDURE Pas(k, zana: INTEGER);   (* o intrebare care asteapta: a aflat celula numele? *)
    VAR r: INTEGER;
  BEGIN
    IF qst[k] = 1 THEN
      r := Retea14.LIp(qcel[k], SYSTEM.ADR(ip[k][0]), zana);
      IF r # 0 THEN qok[k] := r = 4; qst[k] := 2; Retea14.LInchide(qcel[k], zana); qcel[k] := -1 END
    END
  END Pas;

  PROCEDURE Gata*(s, zana: INTEGER): INTEGER;   (* 1 = un raspuns se poate citi *)
    VAR q, r: INTEGER;
  BEGIN
    r := 0;
    IF (s >= 0) & (s < NS) THEN
      FOR q := 0 TO NQ - 1 DO Pas(s * NQ + q, zana); IF qst[s * NQ + q] = 2 THEN r := 1 END END
    END
    RETURN r
  END Gata;

  PROCEDURE Primeste*(s, off, cap, zana: INTEGER): INTEGER;   (* un raspuns in program; -11 = inca nimic *)
    VAR q, k, n, i: INTEGER;
  BEGIN
    n := -11;
    IF (s >= 0) & (s < NS) THEN
      k := -1; FOR q := NQ - 1 TO 0 BY -1 DO Pas(s * NQ + q, zana); IF qst[s * NQ + q] = 2 THEN k := s * NQ + q END END;
      IF k >= 0 THEN
        n := qn[k]; FOR i := 0 TO n - 1 DO pk[i] := qb[k][i] END;
        pk[2] := CHR(80H + B(pk, 2) MOD 2); pk[3] := 80X;   (* raspuns, RD pastrat, RA *)
        pk[6] := 0X; pk[7] := 0X; pk[8] := 0X; pk[9] := 0X; pk[10] := 0X; pk[11] := 0X;
        IF qtip[k] = 1 THEN
          IF qok[k] THEN
            pk[7] := 1X;
            pk[n] := 0C0X; pk[n + 1] := 0CX; pk[n + 2] := 0X; pk[n + 3] := 1X; pk[n + 4] := 0X; pk[n + 5] := 1X;
            pk[n + 6] := 0X; pk[n + 7] := 0X; pk[n + 8] := 0X; pk[n + 9] := 3CX; pk[n + 10] := 0X; pk[n + 11] := 4X;
            FOR i := 0 TO 3 DO pk[n + 12 + i] := ip[k][i] END;
            n := n + 16
          ELSE pk[3] := 83X   (* NXDOMAIN: numele nu exista *)
          END
        END;
        IF n > cap THEN n := cap END;
        IF n > 0 THEN Nucleu36.InProgram(off, SYSTEM.ADR(pk[0]), n) END;
        qst[k] := 0
      END
    END
    RETURN n
  END Primeste;

  PROCEDURE Inchide*(s, zana: INTEGER);
    VAR q, k: INTEGER;
  BEGIN
    IF (s >= 0) & (s < NS) THEN
      FOR q := 0 TO NQ - 1 DO k := s * NQ + q; IF (qst[k] = 1) & (qcel[k] >= 0) THEN Retea14.LInchide(qcel[k], zana) END; qst[k] := 0 END
    END
  END Inchide;

END Dns8.
