MODULE Text1;  (* TEXT 1 (10 dec 2026): unde ajunge textul nucleului (printf, Out, apelul "scrie" al programelor),
     in Oberon (pana acum: putchar din runtime, C, si metal_putc).
       - pe serial (COM1, 3F8H), cu \r inainte de \n; secventele ESC ... BEL (titluri de terminal) sunt sarite;
       - in jurnalul nucleului: ultimele 48 de randuri, fiecare cu secunda la care a venit (Tor7 le arata pe F1).
     Formatarea (printf, cu argumente variabile) ramane in runtime; fiecare litera trece pe aici.
     Pion & Claude, 10.12.2026 *)

  IMPORT SYSTEM, Plan3;

  CONST NR = 48; LR = 100;

  VAR
    rand: ARRAY NR OF ARRAY LR OF CHAR; cand: ARRAY NR OF INTEGER;
    n: INTEGER;                       (* cate randuri au fost, de la pornire *)
    acum: ARRAY LR OF CHAR; na: INTEGER;
    esc: BOOLEAN;

  PROCEDURE Serial(c: INTEGER);
    VAR i: INTEGER;
  BEGIN i := 0;
    WHILE (i < 100000) & ~ODD(SYSTEM.IN8(3FDH) DIV 32) DO INC(i) END;   (* asteptam sa se goleasca *)
    SYSTEM.OUT8(3F8H, c)
  END Serial;

  (* serial = FALSE: runtime-ul il scrie el (pe ecranul de text de la pornire si pe serial) *)
  PROCEDURE Caracter*(c: INTEGER; serial: BOOLEAN);
    VAR k: INTEGER;
  BEGIN
    c := c MOD 256;
    IF c = 27 THEN esc := TRUE
    ELSIF esc THEN IF c = 7 THEN esc := FALSE END
    ELSE
      IF serial THEN IF c = 10 THEN Serial(13) END; Serial(c) END;
      IF c = 10 THEN
        k := n MOD NR; acum[na] := 0X; rand[k] := acum; cand[k] := Plan3.Batai(); INC(n); na := 0; acum[0] := 0X
      ELSIF (c >= 32) & (c < 127) & (na < LR - 1) THEN acum[na] := CHR(c); INC(na)
      ELSIF (c = 9) & (na < LR - 1) THEN acum[na] := " "; INC(na)
      END
    END
  END Caracter;

  PROCEDURE Randuri*(): INTEGER;   (* cate randuri au fost de la pornire *)
  BEGIN RETURN n
  END Randuri;

  (* randul k (0 = primul de la pornire); FALSE daca a iesit deja din jurnal *)
  PROCEDURE Rand*(k: INTEGER; VAR s: ARRAY OF CHAR; VAR ms: INTEGER): BOOLEAN;
    VAR i: INTEGER; ok: BOOLEAN;
  BEGIN ok := (k >= 0) & (k < n) & (k >= n - NR);
    IF ok THEN
      i := 0; WHILE (i < LEN(s) - 1) & (i < LR) & (rand[k MOD NR][i] # 0X) DO s[i] := rand[k MOD NR][i]; INC(i) END;
      s[i] := 0X; ms := cand[k MOD NR]
    END
    RETURN ok
  END Rand;

END Text1.
