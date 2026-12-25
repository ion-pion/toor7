MODULE Glow;  (* GLOW (23 Dec 2026, Toor7-95): the cube 7 x 7 x 7 that shines with the music, and that can be played.
     For a .cri song its notes shine, each on its own node, when it is heard. For any other sound each of the 49 rows listens to the frequency
     of its middle node, 20 Hz .. 20 kHz by the old formula 20 * 1000 ^ ((x + 7 y + 49 z) / 342) * (1 + 0.05 (x + y + z)), and as many of its
     nodes shine as it is loud (as PHILOMEL does).
     A click on a node plays it; dragged, the cube turns. The keys, after a click: z .. m, a .. j, q .. u, 1 .. 7 are four rows of a layer,
     up and down the layer. Glow.Voice: another instrument.
     Pion & Claude, 23.12.2026 *)

  IMPORT Math, Kern, Modules, Viewers, Oberon, Sound, Music, CriV1, CriS1;

  CONST NIGHT = 16042AH; POINT = 5A3C86H; EDGE = 3E2068H; HN = 2048;

  TYPE Frame = POINTER TO FrameDesc; FrameDesc = RECORD (Viewers.FrameDesc) a, b: REAL; px, py, moved, layer: INTEGER; turns: BOOLEAN END;

  VAR
    handler: Viewers.Handler; sx, sy: ARRAY 343 OF INTEGER; sz: ARRAY 343 OF REAL; size: INTEGER;
    glow: ARRAY 343 OF REAL; hand: ARRAY 343 OF INTEGER;                 (* hand: when a node was played by hand *)
    bell, co: ARRAY HN OF REAL; row: ARRAY 49 OF REAL; ready: BOOLEAN;
    color: ARRAY 7 OF INTEGER; voice: INTEGER; keys: ARRAY 32 OF CHAR; task: Oberon.Task; last: INTEGER; dark: BOOLEAN;   (* dark: nothing shines, nothing is to be drawn *)

  (* ---------- the light ---------- *)

  PROCEDURE Listen;   (* 49 rows, each hears one frequency (Goertzel) *)
    VAR j, i, x, m, st, q: INTEGER; s0, s1, s2, c, p, w, f: REAL;
  BEGIN
    IF ~ready THEN ready := TRUE;
      FOR i := 0 TO HN - 1 DO bell[i] := 1.0 - Math.cos(6.283185307 * FLT(i) / FLT(HN)) END;
      FOR i := 0 TO 48 DO row[i] := 0.0; f := 20.0 * Math.exp(FLT(3 + 7 * i) / 342.0 * 6.907755279) * (1.0 + 0.05 * FLT(3 + i MOD 7 + i DIV 7)); IF f > FLT(Sound.rate) * 0.45 THEN f := FLT(Sound.rate) * 0.45 END; co[i] := 2.0 * Math.cos(6.283185307 * f / FLT(Sound.rate)) END
    END;
    q := Sound.Queued();
    FOR j := 0 TO 48 DO w := 0.0;
      IF q > 0 THEN s1 := 0.0; s2 := 0.0; c := co[j]; m := HN; st := 1; IF j > 20 THEN m := HN DIV 4; st := 4 END;   (* the high ones need less time *)
        FOR x := 0 TO m - 1 DO s0 := FLT(Sound.Heard(m - 1 - x)) * bell[x * st] + c * s1 - s2; s2 := s1; s1 := s0 END;
        p := Math.sqrt(ABS(s1 * s1 + s2 * s2 - c * s1 * s2)) / FLT(m) * 2.0; p := p * (1.0 + 0.05 * FLT(j));
        IF p > 25.0 THEN w := Math.ln(p / 25.0) * 1.25 END; IF w > 7.0 THEN w := 7.0 END
      END;
      IF w > row[j] THEN row[j] := row[j] + (w - row[j]) * 0.7 ELSE row[j] := row[j] + (w - row[j]) * 0.3 END
    END;
    FOR i := 0 TO 342 DO w := row[i DIV 7] - FLT(i MOD 7); IF w > 1.0 THEN w := 1.0 ELSIF w < 0.0 THEN w := 0.0 END; glow[i] := w END
  END Listen;

  PROCEDURE Notes;   (* the notes of the song that are heard now *)
    VAR i, t, d, n: INTEGER; g: REAL;
  BEGIN t := Music.Heard(); FOR i := 0 TO 342 DO glow[i] := glow[i] * 0.7 END; i := 0;
    WHILE (i < CriS1.nEv) & (CriS1.eT[i] <= t) DO d := t - CriS1.eT[i]; n := CriS1.eN[i];
      IF (n >= 0) & (n < 343) & (d < CriS1.eD[i]) THEN g := 1.0 - 0.5 * FLT(d) / FLT(CriS1.eD[i]); IF g > glow[n] THEN glow[n] := g END END; INC(i)
    END
  END Notes;

  PROCEDURE Light;
    VAR i, d: INTEGER; g: REAL;
  BEGIN IF Music.kind = Music.Cri THEN Notes ELSE Listen END;
    FOR i := 0 TO 342 DO IF hand[i] # 0 THEN d := Kern.Time() - hand[i]; IF d < 700 THEN g := 1.0 - FLT(d) / 700.0; IF g > glow[i] THEN glow[i] := g END ELSE hand[i] := 0 END END END
  END Light;

  (* ---------- the picture ---------- *)

  PROCEDURE Places(F: Frame);   (* where each node is on the screen *)
    VAR c, m: INTEGER; x, y, z, u, v, w, k, ca, saa, cb, sb: REAL;
  BEGIN ca := Math.cos(F.a); saa := Math.sin(F.a); cb := Math.cos(F.b); sb := Math.sin(F.b); m := F.W; IF F.H < m THEN m := F.H END; size := m; k := FLT(m) * 0.108;
    FOR c := 0 TO 342 DO
      x := FLT(c MOD 7 - 3); y := FLT(3 - c DIV 49); z := FLT(c DIV 7 MOD 7 - 3);   (* the high notes above *)
      u := x * ca - z * saa; w := x * saa + z * ca; v := y * cb - w * sb; w := y * sb + w * cb;
      x := 14.0 / (14.0 + w); sx[c] := F.X + F.W DIV 2 + FLOOR(u * k * x + 0.5); sy[c] := F.Y + F.H DIV 2 + FLOOR(v * k * x + 0.5); sz[c] := x
    END
  END Places;

  PROCEDURE Inside(F: Frame; c, r: INTEGER): BOOLEAN; BEGIN RETURN (sx[c] - r >= F.X) & (sx[c] + r < F.X + F.W) & (sy[c] - r >= F.Y) & (sy[c] + r < F.Y + F.H) END Inside;

  PROCEDURE Mix(a, b: INTEGER; g: REAL): INTEGER;   (* from a to b *)
    VAR m, i, r, x, y: INTEGER;
  BEGIN m := 1; r := 0; FOR i := 0 TO 2 DO x := a MOD 256; y := b MOD 256; r := r + (x + FLOOR(FLT(y - x) * g)) * m; m := m * 256; a := a DIV 256; b := b DIV 256 END; RETURN r
  END Mix;

  PROCEDURE Ball(x, y, r, c: INTEGER);
    VAR i, w: INTEGER;
  BEGIN FOR i := -r TO r DO w := FLOOR(Math.sqrt(FLT(r * r - i * i)) + 0.5); Kern.Fill(x - w, y + i, 2 * w + 1, 1, c) END
  END Ball;

  PROCEDURE Edge(F: Frame; a, b: INTEGER); BEGIN IF Inside(F, a, 0) & Inside(F, b, 0) THEN Viewers.DrawLine(sx[a], sy[a], sx[b], sy[b], EDGE) END END Edge;

  PROCEDURE Draw(F: Frame);
    VAR c, k, e, l, r, p: INTEGER; g: REAL;
  BEGIN Kern.Fill(F.X, F.Y, F.W, F.H, NIGHT); Places(F);
    FOR k := 0 TO 3 DO e := (k MOD 2) * 6; l := (k DIV 2) * 6;   (* the twelve edges *)
      Edge(F, e * 7 + l * 49, 6 + e * 7 + l * 49); Edge(F, e + l * 49, e + 42 + l * 49); Edge(F, e + l * 7, e + l * 7 + 294)
    END;
    k := 2 + size DIV 640;
    FOR p := 0 TO 2 DO   (* the dark ones, then those that shine: the far ones, the near ones *)
      FOR c := 0 TO 342 DO g := glow[c];
        IF (p = 0) = (g <= 0.06) THEN
          IF p > 0 THEN IF (sz[c] > 1.0) = (p = 2) THEN r := FLOOR(sz[c] * FLT(size) * (0.004 + 0.022 * g)); IF r < 1 THEN r := 1 END; IF Inside(F, c, r) THEN Ball(sx[c], sy[c], r, Mix(POINT, color[c DIV 49], g)) END END
          ELSIF Inside(F, c, k) THEN l := POINT; IF (Viewers.focus = F) & (c DIV 49 = F.layer) THEN l := Mix(POINT, color[F.layer], 0.6) END; Kern.Fill(sx[c], sy[c], k, k, l)
          END
        END
      END
    END
  END Draw;

  (* ---------- the hands ---------- *)

  PROCEDURE Touch(F: Frame; c: INTEGER); BEGIN IF (c >= 0) & (c < 343) THEN hand[c] := Kern.Time(); Music.Tone(voice, c, 500); dark := FALSE END END Touch;

  PROCEDURE Click(F: Frame; M: Viewers.Mouse);
    VAR c, best, d, hit: INTEGER;
  BEGIN
    IF M.first THEN F.px := M.x; F.py := M.y; F.moved := 0; Viewers.SetFocus(F)
    ELSIF (M.x # F.px) OR (M.y # F.py) THEN F.a := F.a + FLT(M.x - F.px) * 0.01; F.b := F.b + FLT(M.y - F.py) * 0.01; F.moved := F.moved + ABS(M.x - F.px) + ABS(M.y - F.py); F.px := M.x; F.py := M.y; Viewers.Touch(F.V)
    END;
    IF M.last & (F.moved < 6) THEN best := 200; hit := -1; Places(F);
      FOR c := 0 TO 342 DO d := (sx[c] - M.x) * (sx[c] - M.x) + (sy[c] - M.y) * (sy[c] - M.y) - FLOOR(sz[c] * 40.0); IF d < best THEN best := d; hit := c END END;   (* of two, the nearer one *)
      IF hit >= 0 THEN F.layer := hit DIV 49; Touch(F, hit) END; Viewers.Touch(F.V)
    END
  END Click;

  PROCEDURE Key(F: Frame; M: Viewers.Key);
    VAR i: INTEGER;
  BEGIN
    IF M.code = 1019 THEN F.layer := (F.layer + 1) MOD 7; Viewers.Touch(F.V) ELSIF M.code = 1020 THEN F.layer := (F.layer + 6) MOD 7; Viewers.Touch(F.V)
    ELSIF M.code = 32 THEN Music.Pause
    ELSE i := 0; WHILE (i < 28) & (ORD(keys[i]) # M.code) DO INC(i) END; IF i < 28 THEN Touch(F, F.layer * 49 + i) END
    END
  END Key;

  PROCEDURE New(): Frame; VAR F: Frame; BEGIN NEW(F); F.handle := handler; F.a := 0.6; F.b := 0.35; F.layer := 3; F.turns := TRUE; RETURN F END New;

  PROCEDURE Handle(B: Viewers.Frame; M: Viewers.Msg);
    VAR F, G: Frame; C: Viewers.Copy;
  BEGIN F := B(Frame);
    IF M IS Viewers.Draw THEN Draw(F)
    ELSIF M IS Viewers.Mouse THEN Click(F, M(Viewers.Mouse))
    ELSIF M IS Viewers.Key THEN Key(F, M(Viewers.Key))
    ELSIF M IS Viewers.Focus THEN Viewers.Touch(F.V)
    ELSIF M IS Viewers.Copy THEN C := M(Viewers.Copy); G := New(); G.a := F.a; G.b := F.b; C.F := G
    END
  END Handle;

  PROCEDURE Step;   (* the task: the light and the turning, some 20 times a second, only while something sounds *)
    VAR t, i: INTEGER; V: Viewers.Viewer; F: Frame; any, some: BOOLEAN;
  BEGIN some := FALSE;
    FOR t := 0 TO 1 DO V := Viewers.First(t); WHILE V # NIL DO IF V.body IS Frame THEN some := TRUE END; V := Viewers.Next(V) END END;
    IF some & (~dark OR (Sound.Queued() > 0) & ~Music.paused) THEN Light; any := FALSE; FOR i := 0 TO 342 DO IF glow[i] > 0.06 THEN any := TRUE END END; dark := ~any;
      FOR t := 0 TO 1 DO V := Viewers.First(t);
        WHILE V # NIL DO IF V.body IS Frame THEN F := V.body(Frame); IF F.turns & (Music.kind # 0) THEN F.a := F.a + FLT(Kern.Time() - last) * 0.0002 END; Viewers.Touch(V) END; V := Viewers.Next(V) END
      END
    END; last := Kern.Time()
  END Step;

  PROCEDURE Open*;
    VAR V: Viewers.Viewer; F: Frame;
  BEGIN F := New(); V := Viewers.Open(Viewers.USER, -1, "Glow", "System.Close System.Grow Glow.Turn Glow.Voice Music.Pause Music.Next", F); Viewers.SetFocus(F)
  END Open;

  PROCEDURE Turn*;   (* it turns while the music plays, or stands still *)
    VAR F: Frame;
  BEGIN IF Oberon.Par.vwr # NIL THEN IF Oberon.Par.vwr.body IS Frame THEN F := Oberon.Par.vwr.body(Frame); F.turns := ~F.turns END END
  END Turn;

  PROCEDURE Voice*;   (* the next instrument for the hand *)
  BEGIN voice := (voice + 1) MOD 8;
    IF voice = CriV1.Lead THEN Oberon.Say("lead") ELSIF voice = CriV1.Pad THEN Oberon.Say("pad") ELSIF voice = CriV1.Bass THEN Oberon.Say("bass") ELSIF voice = CriV1.Pluck THEN Oberon.Say("pluck")
    ELSIF voice = CriV1.Bell THEN Oberon.Say("bell") ELSIF voice = CriV1.Flute THEN Oberon.Say("flute") ELSIF voice = CriV1.Tele THEN Oberon.Say("telegraph") ELSE Oberon.Say("cricket")
    END
  END Voice;

  PROCEDURE Init;
    VAR i: INTEGER;
  BEGIN handler := Handle; FOR i := 0 TO 342 DO glow[i] := 0.0; hand[i] := 0 END; ready := FALSE; dark := TRUE; voice := CriV1.Bell; keys := "zxcvbnmasdfghjqwertyu1234567";
    color[0] := 0FF5A4EH; color[1] := 0FF9A3DH; color[2] := 0FFD84DH; color[3] := 7BE36BH; color[4] := 4FD0E8H; color[5] := 6C8CFFH; color[6] := 0C77DFFH;
    last := Kern.Time(); task := Oberon.NewTask(Step, 50); Oberon.Install(task)
  END Init;

BEGIN Init
END Glow.
