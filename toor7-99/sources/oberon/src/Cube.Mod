MODULE Cube;  (* CUBE (23 Dec 2026, Toor7-93): the modules in their cells. The 343 cells are the points of the cube 7 x 7 x 7; a loaded module shines in its
     cell, and a line goes to each module it needs. Drag it with the left button to turn it; a click on a module shows its commands.
     It is also an example of a new kind of frame: Viewers knows nothing about it, it only sends it messages.
     Pion & Claude, 23.12.2026 *)

  IMPORT Math, Kern, Modules, Viewers, Oberon;

  CONST NIGHT = 16042AH; POINT = 5A3C86H; EDGE = 3E2068H; LINK = 8A6A34H; GLOW = 0D9B25EH; HOT = 0FFE9A8H;   (* violet and gold, as Byz7 *)

  TYPE
    Frame = POINTER TO FrameDesc;
    FrameDesc = RECORD (Viewers.FrameDesc) a, b: REAL; px, py, moved: INTEGER; hot: INTEGER END;   (* the two angles; hot: the cell clicked last, -1 *)

  VAR handler: Viewers.Handler; sx, sy: ARRAY 343 OF INTEGER; sz: ARRAY 343 OF REAL; task: Oberon.Task; spin: Frame; size: INTEGER;   (* size: of the last cube drawn *)

  PROCEDURE Places(F: Frame);   (* where each cell is on the screen *)
    VAR c, m: INTEGER; x, y, z, u, v, w, k, ca, saa, cb, sb: REAL;
  BEGIN ca := Math.cos(F.a); saa := Math.sin(F.a); cb := Math.cos(F.b); sb := Math.sin(F.b); m := F.W; IF F.H < m THEN m := F.H END; size := m; k := FLT(m) * 0.108;
    FOR c := 0 TO 342 DO
      x := FLT(c MOD 7 - 3); y := FLT(c DIV 7 MOD 7 - 3); z := FLT(c DIV 49 - 3);
      u := x * ca - z * saa; w := x * saa + z * ca; v := y * cb - w * sb; w := y * sb + w * cb;
      x := 14.0 / (14.0 + w);   (* what is farther is smaller *)
      sx[c] := F.X + F.W DIV 2 + FLOOR(u * k * x + 0.5); sy[c] := F.Y + F.H DIV 2 + FLOOR(v * k * x + 0.5); sz[c] := x
    END
  END Places;

  PROCEDURE Ball(F: Frame; x, y, r, c: INTEGER);
    VAR i, w: INTEGER;
  BEGIN IF (x - r >= F.X) & (x + r < F.X + F.W) & (y - r >= F.Y) & (y + r < F.Y + F.H) THEN
      FOR i := -r TO r DO w := FLOOR(Math.sqrt(FLT(r * r - i * i)) + 0.5); Kern.Fill(x - w, y + i, 2 * w + 1, 1, c) END END
  END Ball;

  PROCEDURE Inside(F: Frame; c: INTEGER): BOOLEAN; BEGIN RETURN (sx[c] >= F.X) & (sx[c] < F.X + F.W) & (sy[c] >= F.Y) & (sy[c] < F.Y + F.H) END Inside;

  PROCEDURE Edge(F: Frame; a, b: INTEGER); BEGIN IF Inside(F, a) & Inside(F, b) THEN Viewers.DrawLine(sx[a], sy[a], sx[b], sy[b], EDGE) END END Edge;

  PROCEDURE Draw(F: Frame);
    VAR c, i, k, e, l, x: INTEGER;
  BEGIN Kern.Fill(F.X, F.Y, F.W, F.H, NIGHT); Places(F);
    FOR k := 0 TO 3 DO e := (k MOD 2) * 6; l := (k DIV 2) * 6;   (* the twelve edges *)
      Edge(F, e * 7 + l * 49, 6 + e * 7 + l * 49); Edge(F, e + l * 49, e + 42 + l * 49); Edge(F, e + l * 7, e + l * 7 + 294)
    END;
    FOR c := 0 TO 342 DO IF Inside(F, c) THEN IF sz[c] > 1.0 THEN Kern.Fill(sx[c], sy[c], 2, 2, POINT + 101010H) ELSE Kern.Fill(sx[c], sy[c], 2, 2, POINT) END END END;
    FOR i := 0 TO Modules.loaded - 1 DO c := Modules.order[i];
      FOR k := 0 TO Modules.nimp[c] - 1 DO e := Modules.imp[c, k];
        IF e < Modules.N THEN l := LINK; IF (F.hot = c) OR (F.hot = e) THEN l := HOT ELSIF F.hot >= 0 THEN l := 3E2A50H END; IF Inside(F, c) & Inside(F, e) THEN Viewers.DrawLine(sx[c], sy[c], sx[e], sy[e], l) END END
      END
    END;
    FOR i := 0 TO Modules.loaded - 1 DO c := Modules.order[i]; k := FLOOR(sz[c] * FLT(size) / 110.0); IF k < 3 THEN k := 3 ELSIF k > 9 THEN k := 9 END; l := GLOW; IF c = F.hot THEN l := HOT END; Ball(F, sx[c], sy[c], k, l);
      x := sx[c] + k + 4; IF Inside(F, c) & (sy[c] + 10 < F.Y + F.H) & (sy[c] - 10 > F.Y) THEN x := Viewers.Text(x, sy[c] - Viewers.f.h DIV 2, F.X + F.W - x, Modules.name[c], c = F.hot, l, NIGHT) END
    END
  END Draw;

  PROCEDURE Two(a, b: ARRAY OF CHAR);   (* "  a.b" in the log *)
    VAR s: ARRAY 128 OF CHAR; i, k: INTEGER;
  BEGIN s[0] := " "; s[1] := " "; k := 2; i := 0; WHILE (i < LEN(a)) & (a[i] # 0X) DO s[k] := a[i]; INC(i); INC(k) END; s[k] := "."; INC(k);
    i := 0; WHILE (i < LEN(b)) & (b[i] # 0X) DO s[k] := b[i]; INC(i); INC(k) END; s[k] := 0X; Oberon.Say(s)
  END Two;

  PROCEDURE Click(F: Frame; M: Viewers.Mouse);
    VAR i, c, best, d, n, k, at: INTEGER; s: ARRAY 64 OF CHAR;
  BEGIN
    IF M.first THEN F.px := M.x; F.py := M.y; F.moved := 0
    ELSIF (M.x # F.px) OR (M.y # F.py) THEN F.a := F.a + FLT(M.x - F.px) * 0.01; F.b := F.b + FLT(M.y - F.py) * 0.01; F.moved := F.moved + ABS(M.x - F.px) + ABS(M.y - F.py); F.px := M.x; F.py := M.y; Viewers.Touch(F.V)
    END;
    IF M.last & (F.moved < 6) THEN best := 900; F.hot := -1; Places(F);
      FOR i := 0 TO Modules.loaded - 1 DO c := Modules.order[i]; d := (sx[c] - M.x) * (sx[c] - M.x) + (sy[c] - M.y) * (sy[c] - M.y); IF d < best THEN best := d; F.hot := c END END;
      IF F.hot >= 0 THEN c := F.hot; Oberon.Say(Modules.name[c]); i := 0; WHILE Modules.Symbol(c, i, s, k, at) DO IF k = 4 THEN Two(Modules.name[c], s) END; INC(i) END END;
      Viewers.Touch(F.V)
    END
  END Click;

  PROCEDURE New(): Frame; VAR F: Frame; BEGIN NEW(F); F.handle := handler; F.a := 0.6; F.b := 0.45; F.hot := -1; RETURN F END New;

  PROCEDURE Handle(B: Viewers.Frame; M: Viewers.Msg);
    VAR F, G: Frame; C: Viewers.Copy;
  BEGIN F := B(Frame);
    IF M IS Viewers.Draw THEN Draw(F)
    ELSIF M IS Viewers.Mouse THEN Click(F, M(Viewers.Mouse))
    ELSIF M IS Viewers.Copy THEN C := M(Viewers.Copy); G := New(); G.a := F.a; G.b := F.b; G.hot := F.hot; C.F := G
    ELSIF M IS Viewers.Close THEN IF spin = F THEN spin := NIL; Oberon.Remove(task) END
    END
  END Handle;

  PROCEDURE Step; BEGIN IF spin # NIL THEN spin.a := spin.a + 0.02; Viewers.Touch(spin.V) END END Step;

  PROCEDURE Open*;
    VAR V: Viewers.Viewer; F: Frame;
  BEGIN F := New(); V := Viewers.Open(Viewers.USER, -1, "Cube", "System.Close System.Copy System.Grow Cube.Turn", F)
  END Open;

  PROCEDURE Turn*;   (* it turns by itself, or stops *)
  BEGIN IF spin # NIL THEN spin := NIL; Oberon.Remove(task)
    ELSIF Oberon.Par.vwr # NIL THEN IF Oberon.Par.vwr.body IS Frame THEN spin := Oberon.Par.vwr.body(Frame); Oberon.Install(task) END
    END
  END Turn;

BEGIN handler := Handle; spin := NIL; task := Oberon.NewTask(Step, 40)
END Cube.
