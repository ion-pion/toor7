MODULE TestTexts;  (* tests: random changes in a text, against a simple array; then everything back with Undo. Pion & Claude, 23.12.2026 *)
IMPORT Out, Texts;
VAR a: ARRAY 60000 OF CHAR; n, seed: INTEGER; T: Texts.Text; buf: ARRAY 5000 OF CHAR; snapSum, snapLen: INTEGER;
PROCEDURE Rnd(k: INTEGER): INTEGER; BEGIN seed := (seed * 1103515 + 12345) MOD 2147483647; IF seed < 0 THEN seed := -seed END; RETURN seed DIV 7 MOD k END Rnd;
PROCEDURE Check(): BOOLEAN;
  VAR R: Texts.Reader; ch: CHAR; i: INTEGER; ok: BOOLEAN;
BEGIN ok := T.len = n; Texts.OpenReader(R, T, 0); i := 0; WHILE ok & (i < n) DO Texts.Read(R, ch); IF ch # a[i] THEN ok := FALSE END; INC(i) END; Texts.Read(R, ch); RETURN ok & R.eot
END Check;
PROCEDURE Sum(): INTEGER; VAR i, h: INTEGER; BEGIN h := n; FOR i := 0 TO n - 1 DO h := (h * 31 + ORD(a[i])) MOD 1000003 END; RETURN h END Sum;
PROCEDURE SumT(): INTEGER; VAR i, h: INTEGER; R: Texts.Reader; ch: CHAR; BEGIN h := T.len; Texts.OpenReader(R, T, 0); FOR i := 0 TO T.len - 1 DO Texts.Read(R, ch); h := (h * 31 + ORD(ch)) MOD 1000003 END; RETURN h END SumT;
PROCEDURE Do*;
  VAR i, k, p, l, op, bad, r, e: INTEGER; W: Texts.Writer;
BEGIN bad := 0;
  FOR r := 100 TO 160 DO T := Texts.New(); n := 0; seed := r * 7919;
    FOR i := 1 TO 600 DO op := Rnd(10); p := Rnd(n + 1);
      IF (op < 6) & (n < 30000) THEN l := Rnd(20); IF Rnd(10) = 0 THEN l := Rnd(4000) END; FOR k := 0 TO l - 1 DO buf[k] := CHR(32 + Rnd(90)); IF Rnd(30) = 0 THEN buf[k] := 0AX END END;
        IF Rnd(3) = 0 THEN Texts.OpenWriter(W); FOR k := 0 TO l - 1 DO Texts.Write(W, buf[k]) END; Texts.Insert(T, p, W.buf) ELSE Texts.InsertChars(T, p, buf, l) END;
        FOR k := n - 1 TO p BY -1 DO a[k + l] := a[k] END; FOR k := 0 TO l - 1 DO a[p + k] := buf[k] END; n := n + l
      ELSE e := p + Rnd(60); IF Rnd(12) = 0 THEN e := p + Rnd(5000) END; IF e > n THEN e := n END; Texts.Delete(T, p, e); FOR k := e TO n - 1 DO a[p + k - e] := a[k] END; n := n - (e - p)
      END;
      IF ~Check() THEN INC(bad) END;
      p := Rnd(n + 1); k := p; WHILE (k > 0) & (a[k - 1] # 0AX) DO DEC(k) END; IF Texts.LineOf(T, p) # k THEN INC(bad) END;
      k := p; WHILE (k < n) & (a[k] # 0AX) DO INC(k) END; IF Texts.EndOf(T, p) # k THEN INC(bad) END;
      IF Texts.LinePos(T, Texts.LineNo(T, p)) # Texts.LineOf(T, p) THEN INC(bad) END;
      IF i MOD 10 = 0 THEN l := Rnd(6) + 1; IF p + l <= n THEN FOR k := 0 TO l - 1 DO buf[k] := a[p + k] END; e := Texts.Search(T, 0, buf, l); IF (e < 0) OR (e > p) THEN INC(bad) END END END;
      IF i = 300 THEN snapSum := Sum(); snapLen := n END
    END;
    WHILE Texts.Undo(T) >= 0 DO IF T.len = snapLen THEN IF SumT() = snapSum THEN snapSum := -1 END END END;
    IF (T.len # 0) OR (snapSum # -1) THEN INC(bad); Out.String("undo "); Out.Int(r, 0); Out.Ln END
  END;
  Out.String("TestTexts: "); Out.Int(bad, 0); Out.String(" bad"); Out.Ln
END Do;
END TestTexts.
