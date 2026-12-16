MODULE Boot7A;  (* BOOT 7A (16 dec 2026, Toor7 A1): Toor7 starts first, then it starts the fairy Pixipogo.
     The journal's lines come one by one, as on the laptop's boot screen; a tap goes straight on.
     Pion & Claude, 16.12.2026 *)
  IMPORT Clock, OllGL6, Desk6, Kern7A, Plat7;

  VAR W, H, t0, shown: INTEGER; wasDown, done: BOOLEAN;

  PROCEDURE Len(s: ARRAY OF CHAR): INTEGER;
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO INC(i) END
    RETURN i
  END Len;

  PROCEDURE Start*(w, h: INTEGER);
  BEGIN W := w; H := h; t0 := Clock.Ms(); shown := 0; wasDown := TRUE; done := FALSE
  END Start;

  PROCEDURE Frame*(isDown: BOOLEAN): BOOLEAN;   (* TRUE = Toor7 is up, go to Pixipogo *)
    VAR k, y, ms, n, m, t, i, j, fit: INTEGER; s: ARRAY 100 OF CHAR; p: ARRAY 24 OF CHAR; q: ARRAY 12 OF CHAR; part: ARRAY 100 OF CHAR;
  BEGIN
    t := Clock.Ms() - t0; n := Kern7A.Lines();
    shown := t DIV 170 + 1; IF shown > n THEN shown := n END;
    IF ~isDown & wasDown THEN wasDown := FALSE ELSIF isDown & ~wasDown THEN done := TRUE END;
    IF (shown = n) & (t > n * 170 + 900) THEN done := TRUE END;
    OllGL6.Begin(OllGL6.RGB(8, 2, 18));
    m := 7; IF W < 600 THEN m := 6 END;
    OllGL6.Text2D(W DIV 2 - 5 * 3 * m, H DIV 6, "TOOR7", m, Desk6.gold);
    p := "ROOT . "; Plat7.Version(q); i := 0; WHILE (q[i] # 0X) & (i < 8) DO p[7 + i] := q[i]; INC(i) END; p[7 + i] := 0X; OllGL6.Text2D(W DIV 2 - Len(p) * 6, H DIV 6 + 9 * m, p, 2, Desk6.muted);
    y := H DIV 6 + 9 * m + 60;
    FOR k := 0 TO shown - 1 DO
      IF Kern7A.Line(k, s, ms) & (y < H - 120) THEN
        OllGL6.Text2D(32, y, ">", 2, Desk6.gold);
        fit := (W - 72) DIV 12; i := 0;
        REPEAT   (* a long line goes on under itself *)
          j := 0; WHILE (j < fit) & (s[i] # 0X) DO part[j] := s[i]; INC(i); INC(j) END; part[j] := 0X;
          OllGL6.Text2D(56, y, part, 2, Desk6.text); y := y + 30
        UNTIL s[i] = 0X
      END
    END;
    IF (t DIV 400) MOD 2 = 0 THEN OllGL6.Rect2D(32, y + 4, 12, 18, Desk6.gold) END;   (* the cursor blinks *)
    p := "TAP TO GO ON"; OllGL6.Text2D(W DIV 2 - Len(p) * 6, H - 60, p, 2, Desk6.edge);
    OllGL6.Show
    RETURN done
  END Frame;

BEGIN W := 1; H := 1; t0 := 0; shown := 0; wasDown := FALSE; done := FALSE
END Boot7A.
