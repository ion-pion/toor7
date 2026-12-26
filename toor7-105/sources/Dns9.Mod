MODULE Dns9;  (* DNS 9 (15 dec 2026): English edition of Dns8 - names for the Linux programs, without real UDP.
     A Linux program (musl, glibc) asks DNS by sending a UDP packet to port 53; the bridge hands it here: the "A"
     question becomes a cube cell that only looks up the name (Retea14, "name:0"), and when the cell knows the address,
     the DNS answer is written from here, as if from a real server. Questions of other kinds (AAAA ...) get an empty
     answer at once. The program sees no difference: getaddrinfo works.
     4 questions per socket, 16 sockets. Pion & Claude, 14.12.2026 / 15.12.2026 *)
  IMPORT SYSTEM, KSpace, Net2;

  CONST NS = 16; NQ = 4; QB = 300;

  VAR
    qst, qcel, qn, qtype: ARRAY NS * NQ OF INTEGER;   (* 0 free, 1 waiting for the name, 2 answer ready *)
    qb: ARRAY NS * NQ, QB OF CHAR;   (* the header + the question, as they came *)
    ip: ARRAY NS * NQ, 4 OF CHAR; qok: ARRAY NS * NQ OF BOOLEAN;
    pk: ARRAY 600 OF CHAR;
    nm: ARRAY 300 OF CHAR;

  PROCEDURE B(VAR a: ARRAY OF CHAR; i: INTEGER): INTEGER;
  BEGIN RETURN ORD(a[i]) MOD 256
  END B;

  PROCEDURE Send*(s, off, n, fairy: INTEGER): INTEGER;   (* the question from the program (n bytes at off) *)
    VAR k, q, p, l, i, j, r: INTEGER;
  BEGIN
    r := -11;
    IF (s >= 0) & (s < NS) & (n >= 17) & (n <= LEN(pk)) THEN
      KSpace.FromProgram(SYSTEM.ADR(pk[0]), off, n);
      k := -1; FOR q := NQ - 1 TO 0 BY -1 DO IF qst[s * NQ + q] = 0 THEN k := s * NQ + q END END;
      IF k >= 0 THEN
        p := 12; j := 0;   (* the name: labels -> "a.b.c" *)
        WHILE (p < n) & (B(pk, p) # 0) & (B(pk, p) < 64) & (j < 250) DO
          l := B(pk, p); IF j > 0 THEN nm[j] := "."; INC(j) END;
          FOR i := 1 TO l DO IF (p + i < n) & (j < 250) THEN nm[j] := pk[p + i]; INC(j) END END;
          p := p + 1 + l
        END;
        IF (p + 5 <= n) & (p + 5 <= QB) THEN
          qn[k] := p + 5; FOR i := 0 TO p + 4 DO qb[k][i] := pk[i] END;
          qtype[k] := B(pk, p + 1) * 256 + B(pk, p + 2); qok[k] := FALSE;
          IF (qtype[k] = 1) & (j > 0) THEN
            nm[j] := ":"; nm[j + 1] := "0"; nm[j + 2] := 0X;
            qcel[k] := Net2.COpen(SYSTEM.ADR(nm[0]), j + 2, fairy);
            IF qcel[k] >= 0 THEN qst[k] := 1 ELSE qst[k] := 2 END
          ELSE qcel[k] := -1; qst[k] := 2   (* AAAA and the rest: empty answer *)
          END;
          r := n
        END
      END
    END
    RETURN r
  END Send;

  PROCEDURE Step(k, fairy: INTEGER);   (* a waiting question: has the cell found the name? *)
    VAR r: INTEGER;
  BEGIN
    IF qst[k] = 1 THEN
      r := Net2.CIp(qcel[k], SYSTEM.ADR(ip[k][0]), fairy);
      IF r # 0 THEN qok[k] := r = 4; qst[k] := 2; Net2.CClose(qcel[k], fairy); qcel[k] := -1 END
    END
  END Step;

  PROCEDURE Ready*(s, fairy: INTEGER): INTEGER;   (* 1 = an answer can be read *)
    VAR q, r: INTEGER;
  BEGIN
    r := 0;
    IF (s >= 0) & (s < NS) THEN
      FOR q := 0 TO NQ - 1 DO Step(s * NQ + q, fairy); IF qst[s * NQ + q] = 2 THEN r := 1 END END
    END
    RETURN r
  END Ready;

  PROCEDURE Receive*(s, off, cap, fairy: INTEGER): INTEGER;   (* an answer into the program; -11 = nothing yet *)
    VAR q, k, n, i: INTEGER;
  BEGIN
    n := -11;
    IF (s >= 0) & (s < NS) THEN
      k := -1; FOR q := NQ - 1 TO 0 BY -1 DO Step(s * NQ + q, fairy); IF qst[s * NQ + q] = 2 THEN k := s * NQ + q END END;
      IF k >= 0 THEN
        n := qn[k]; FOR i := 0 TO n - 1 DO pk[i] := qb[k][i] END;
        pk[2] := CHR(80H + B(pk, 2) MOD 2); pk[3] := 80X;   (* an answer, RD kept, RA *)
        pk[6] := 0X; pk[7] := 0X; pk[8] := 0X; pk[9] := 0X; pk[10] := 0X; pk[11] := 0X;
        IF qtype[k] = 1 THEN
          IF qok[k] THEN
            pk[7] := 1X;
            pk[n] := 0C0X; pk[n + 1] := 0CX; pk[n + 2] := 0X; pk[n + 3] := 1X; pk[n + 4] := 0X; pk[n + 5] := 1X;
            pk[n + 6] := 0X; pk[n + 7] := 0X; pk[n + 8] := 0X; pk[n + 9] := 3CX; pk[n + 10] := 0X; pk[n + 11] := 4X;
            FOR i := 0 TO 3 DO pk[n + 12 + i] := ip[k][i] END;
            n := n + 16
          ELSE pk[3] := 83X   (* NXDOMAIN: the name does not exist *)
          END
        END;
        IF n > cap THEN n := cap END;
        IF n > 0 THEN KSpace.ToProgram(off, SYSTEM.ADR(pk[0]), n) END;
        qst[k] := 0
      END
    END
    RETURN n
  END Receive;

  PROCEDURE Close*(s, fairy: INTEGER);
    VAR q, k: INTEGER;
  BEGIN
    IF (s >= 0) & (s < NS) THEN
      FOR q := 0 TO NQ - 1 DO k := s * NQ + q; IF (qst[k] = 1) & (qcel[k] >= 0) THEN Net2.CClose(qcel[k], fairy) END; qst[k] := 0 END
    END
  END Close;

END Dns9.
