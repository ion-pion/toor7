MODULE AvcP1;  (* AVC PIXELS 1 (25 Dec 2026, Toor7-100): the points of an H.264 film, for Avc1: the store of pictures (Y, then U, then V, one byte each),
     guessing a block from its neighbours, taking it from another picture (quarter points), the inverse transforms, softening the edges.
     The points between, the means and the softening are done many at once by the assembly (Mesh8: Half, Join, Eighth, Soft).
     Pion & Claude, 25.12.2026 *)

  IMPORT Mesh8;

  CONST
    POOL* = 67108864;   (* all the pictures: 64 MB *)
    ES = 32;            (* the line of the edge buffer *)

  VAR
    Y*: ARRAY POOL + 64 OF CHAR;
    eb: ARRAY 1024 OF CHAR;             (* a block taken from past the edge of a picture *)
    t2: ARRAY 272 OF CHAR;              (* halves, 16 a line *)
    pb: ARRAY 2 * 384 + 16 OF CHAR;          (* the two guesses: Y 16 x 16, U 8 x 8, V 8 x 8 (all 16 a line: U at 256, V at 264) *)
    lut: ARRAY 2 * 6 * 64 OF CHAR;      (* guessing in directions 3 .. 8: which mean (see Dirs) *)
    e: ARRAY 32 OF INTEGER; a2: ARRAY 64 OF INTEGER; (* e: left (from below), corner, top; a2: means of 2, then of 3 *)

  PROCEDURE Clip(v: INTEGER): INTEGER;
  BEGIN IF v < 0 THEN v := 0 ELSIF v > 255 THEN v := 255 END
    RETURN v
  END Clip;

  (* ---------- the inverse transforms; the coefficients become 0 again ---------- *)

  PROCEDURE Add4*(VAR co: ARRAY OF INTEGER; c, at, st: INTEGER);
    VAR i, a, b, d, e, s0, s1, s2, s3: INTEGER; t: ARRAY 16 OF INTEGER;
  BEGIN
    FOR i := 0 TO 3 DO
      s0 := co[c + i * 4]; s1 := co[c + i * 4 + 1]; s2 := co[c + i * 4 + 2]; s3 := co[c + i * 4 + 3];
      a := s0 + s2; b := s0 - s2; d := ASR(s1, 1) - s3; e := s1 + ASR(s3, 1);
      t[i * 4] := a + e; t[i * 4 + 1] := b + d; t[i * 4 + 2] := b - d; t[i * 4 + 3] := a - e
    END;
    FOR i := 0 TO 15 DO co[c + i] := 0 END;
    FOR i := 0 TO 3 DO
      s0 := t[i] + 32; s1 := t[i + 4]; s2 := t[i + 8]; s3 := t[i + 12];
      a := s0 + s2; b := s0 - s2; d := ASR(s1, 1) - s3; e := s1 + ASR(s3, 1);
      Y[at + i] := CHR(Clip(ORD(Y[at + i]) + ASR(a + e, 6)));
      Y[at + st + i] := CHR(Clip(ORD(Y[at + st + i]) + ASR(b + d, 6)));
      Y[at + st * 2 + i] := CHR(Clip(ORD(Y[at + st * 2 + i]) + ASR(b - d, 6)));
      Y[at + st * 3 + i] := CHR(Clip(ORD(Y[at + st * 3 + i]) + ASR(a - e, 6)))
    END
  END Add4;

  PROCEDURE AddDC*(VAR co: ARRAY OF INTEGER; c, at, st, n: INTEGER);   (* only the first coefficient is there; n = 4 or 8 *)
    VAR v, x, y: INTEGER;
  BEGIN
    v := ASR(co[c] + 32, 6); co[c] := 0;
    FOR y := 0 TO n - 1 DO FOR x := 0 TO n - 1 DO Y[at + x] := CHR(Clip(ORD(Y[at + x]) + v)) END; at := at + st END
  END AddDC;

  PROCEDURE Line8(VAR s: ARRAY OF INTEGER; k, d: INTEGER);
    VAR a0, a2, a4, a6, b0, b2, b4, b6, a1, a3, a5, a7, b1, b3, b5, b7, s1, s3, s5, s7: INTEGER;
  BEGIN
    a0 := s[k] + s[k + 4 * d]; a4 := s[k] - s[k + 4 * d]; a2 := ASR(s[k + 2 * d], 1) - s[k + 6 * d]; a6 := s[k + 2 * d] + ASR(s[k + 6 * d], 1);
    b0 := a0 + a6; b2 := a4 + a2; b4 := a4 - a2; b6 := a0 - a6;
    s1 := s[k + d]; s3 := s[k + 3 * d]; s5 := s[k + 5 * d]; s7 := s[k + 7 * d];
    a1 := s5 - s3 - s7 - ASR(s7, 1); a3 := s1 + s7 - s3 - ASR(s3, 1); a5 := s7 - s1 + s5 + ASR(s5, 1); a7 := s3 + s5 + s1 + ASR(s1, 1);
    b1 := a1 + ASR(a7, 2); b7 := a7 - ASR(a1, 2); b3 := a3 + ASR(a5, 2); b5 := ASR(a3, 2) - a5;
    s[k] := b0 + b7; s[k + d] := b2 + b5; s[k + 2 * d] := b4 + b3; s[k + 3 * d] := b6 + b1;
    s[k + 4 * d] := b6 - b1; s[k + 5 * d] := b4 - b3; s[k + 6 * d] := b2 - b5; s[k + 7 * d] := b0 - b7
  END Line8;

  PROCEDURE Add8*(VAR co: ARRAY OF INTEGER; c, at, st: INTEGER);
    VAR x, y: INTEGER;
  BEGIN
    FOR y := 0 TO 7 DO Line8(co, c + y * 8, 1) END;
    FOR x := 0 TO 7 DO Line8(co, c + x, 8) END;
    FOR y := 0 TO 7 DO
      FOR x := 0 TO 7 DO Y[at + x] := CHR(Clip(ORD(Y[at + x]) + ASR(co[c + x] + 32, 6))); co[c + x] := 0 END;
      at := at + st; c := c + 8
    END
  END Add8;

  (* ---------- guessing from the neighbours ---------- *)

  PROCEDURE Fill(at, st, w, h, v: INTEGER);
    VAR x, y: INTEGER; c: CHAR;
  BEGIN c := CHR(v); FOR y := 0 TO h - 1 DO FOR x := 0 TO w - 1 DO Y[at + x] := c END; at := at + st END
  END Fill;

  PROCEDURE Down(at, st, w, h: INTEGER);   (* the line above, repeated *)
    VAR x, y, s: INTEGER;
  BEGIN s := at - st; FOR y := 0 TO h - 1 DO FOR x := 0 TO w - 1 DO Y[at + x] := Y[s + x] END; at := at + st END
  END Down;

  PROCEDURE Across(at, st, w, h: INTEGER);   (* the column on the left, repeated *)
    VAR x, y: INTEGER; c: CHAR;
  BEGIN FOR y := 0 TO h - 1 DO c := Y[at - 1]; FOR x := 0 TO w - 1 DO Y[at + x] := c END; at := at + st END
  END Across;

  PROCEDURE Sum(at, d, k: INTEGER): INTEGER;
    VAR i, v: INTEGER;
  BEGIN v := 0; FOR i := 0 TO k - 1 DO v := v + ORD(Y[at + i * d]) END
    RETURN v
  END Sum;

  PROCEDURE Plane(at, st, n: INTEGER);   (* n = 16 or 8 *)
    VAR h, v, i, k, a, b, c, x, y, s: INTEGER;
  BEGIN
    k := n DIV 2; h := 0; v := 0;
    FOR i := 1 TO k DO
      h := h + i * (ORD(Y[at - st + k - 1 + i]) - ORD(Y[at - st + k - 1 - i]));
      v := v + i * (ORD(Y[at - 1 + (k - 1 + i) * st]) - ORD(Y[at - 1 + (k - 1 - i) * st]))
    END;
    IF n = 16 THEN b := ASR(5 * h + 32, 6); c := ASR(5 * v + 32, 6) ELSE b := ASR(34 * h + 32, 6); c := ASR(34 * v + 32, 6) END;
    a := 16 * (ORD(Y[at - 1 + (n - 1) * st]) + ORD(Y[at - st + n - 1])) + 16 - (k - 1) * (b + c);
    FOR y := 0 TO n - 1 DO s := a; FOR x := 0 TO n - 1 DO Y[at + x] := CHR(Clip(ASR(s, 5))); s := s + b END; a := a + c; at := at + st END
  END Plane;

  PROCEDURE Guess16*(at, st, mode: INTEGER; left, top: BOOLEAN);
    VAR v: INTEGER;
  BEGIN
    IF mode = 0 THEN IF top THEN Down(at, st, 16, 16) END
    ELSIF mode = 1 THEN IF left THEN Across(at, st, 16, 16) END
    ELSIF mode = 2 THEN
      IF left & top THEN v := (Sum(at - 1, st, 16) + Sum(at - st, 1, 16) + 16) DIV 32
      ELSIF left THEN v := (Sum(at - 1, st, 16) + 8) DIV 16 ELSIF top THEN v := (Sum(at - st, 1, 16) + 8) DIV 16 ELSE v := 128 END;
      Fill(at, st, 16, 16, v)
    ELSIF left & top THEN Plane(at, st, 16)
    END
  END Guess16;

  PROCEDURE GuessC*(at, st, mode: INTEGER; left, top: BOOLEAN);   (* a colour, 8 x 8: 0 mean, 1 across, 2 down, 3 plane *)
    VAR v, k, x, y, b: INTEGER; l, t: BOOLEAN;
  BEGIN
    IF mode = 0 THEN
      FOR k := 0 TO 3 DO
        x := k MOD 2 * 4; y := k DIV 2 * 4; b := at + y * st + x; l := left; t := top;
        IF (k = 1) & t THEN l := FALSE ELSIF (k = 2) & l THEN t := FALSE END;
        IF l & t THEN v := (Sum(at + y * st - 1, st, 4) + Sum(at - st + x, 1, 4) + 4) DIV 8
        ELSIF l THEN v := (Sum(at + y * st - 1, st, 4) + 2) DIV 4 ELSIF t THEN v := (Sum(at - st + x, 1, 4) + 2) DIV 4 ELSE v := 128 END;
        Fill(b, st, 4, 4, v)
      END
    ELSIF mode = 1 THEN IF left THEN Across(at, st, 8, 8) END
    ELSIF mode = 2 THEN IF top THEN Down(at, st, 8, 8) END
    ELSIF left & top THEN Plane(at, st, 8)
    END
  END GuessC;

  PROCEDURE Paint(at, st, n, mode: INTEGER; left, top: BOOLEAN);   (* a block of n x n from e: e[1 .. n] = the left side from below, e[n + 1] = the corner, then the top *)
    VAR x, y, i, v, w: INTEGER; c: CHAR;
  BEGIN
    IF mode = 0 THEN FOR y := 0 TO n - 1 DO FOR x := 0 TO n - 1 DO Y[at + x] := CHR(e[n + 2 + x]) END; at := at + st END
    ELSIF mode = 1 THEN FOR y := 0 TO n - 1 DO c := CHR(e[n - y]); FOR x := 0 TO n - 1 DO Y[at + x] := c END; at := at + st END
    ELSIF mode = 2 THEN
      v := 0; w := 0; FOR i := 1 TO n DO v := v + e[i]; w := w + e[n + 1 + i] END;
      IF left & top THEN v := (v + w + n) DIV (2 * n) ELSIF left THEN v := (v + n DIV 2) DIV n ELSIF top THEN v := (w + n DIV 2) DIV n ELSE v := 128 END;
      Fill(at, st, n, n, v)
    ELSE
      e[0] := e[1]; e[3 * n + 2] := e[3 * n + 1];
      FOR i := 0 TO 3 * n DO v := e[i] + e[i + 1]; a2[i] := (v + 1) DIV 2; a2[32 + i] := (v + e[i + 1] + e[i + 2] + 2) DIV 4 END;
      i := (mode - 3) * 64; IF n = 8 THEN i := i + 384 END;
      FOR y := 0 TO n - 1 DO FOR x := 0 TO n - 1 DO Y[at + x] := CHR(a2[ORD(lut[i + x]) MOD 64]) END; i := i + 8; at := at + st END
    END
  END Paint;

  PROCEDURE Guess4*(at, st, mode: INTEGER; left, top, right, corner: BOOLEAN);   (* right: the 4 points above, past the block *)
    VAR i, s: INTEGER;
  BEGIN
    s := at - st;
    IF left THEN FOR i := 0 TO 3 DO e[4 - i] := ORD(Y[at + i * st - 1]) END ELSE FOR i := 1 TO 4 DO e[i] := 128 END END;
    IF corner THEN e[5] := ORD(Y[s - 1]) ELSE e[5] := 128 END;
    IF top THEN
      FOR i := 0 TO 3 DO e[6 + i] := ORD(Y[s + i]) END;
      IF right THEN FOR i := 4 TO 7 DO e[6 + i] := ORD(Y[s + i]) END ELSE FOR i := 10 TO 13 DO e[i] := e[9] END END
    ELSE FOR i := 6 TO 13 DO e[i] := 128 END
    END;
    Paint(at, st, 4, mode, left, top)
  END Guess4;

  PROCEDURE Guess8*(at, st, mode: INTEGER; left, top, right, corner: BOOLEAN);   (* the neighbours are softened first *)
    VAR i, s, a, b, c, tl: INTEGER;
  BEGIN
    s := at - st;
    IF left THEN FOR i := 0 TO 7 DO e[8 - i] := ORD(Y[at + i * st - 1]) END ELSE FOR i := 1 TO 8 DO e[i] := 128 END END;
    IF corner THEN tl := ORD(Y[s - 1]) ELSE tl := 128 END; e[9] := tl;
    IF top THEN
      FOR i := 0 TO 7 DO e[10 + i] := ORD(Y[s + i]) END;
      IF right THEN FOR i := 8 TO 15 DO e[10 + i] := ORD(Y[s + i]) END ELSE FOR i := 18 TO 25 DO e[i] := e[17] END END
    ELSE FOR i := 10 TO 25 DO e[i] := 128 END
    END;
    IF corner THEN
      IF left & top THEN e[9] := (e[8] + 2 * tl + e[10] + 2) DIV 4 ELSIF top THEN e[9] := (3 * tl + e[10] + 2) DIV 4 ELSIF left THEN e[9] := (3 * tl + e[8] + 2) DIV 4 END
    END;
    IF top THEN
      IF corner THEN a := tl ELSE a := e[10] END;
      b := e[10]; FOR i := 10 TO 24 DO c := e[i + 1]; e[i] := (a + 2 * b + c + 2) DIV 4; a := b; b := c END; e[25] := (a + 3 * b + 2) DIV 4
    END;
    IF left THEN
      IF corner THEN a := tl ELSE a := e[8] END;
      b := e[8]; FOR i := 8 TO 2 BY -1 DO c := e[i - 1]; e[i] := (a + 2 * b + c + 2) DIV 4; a := b; b := c END; e[1] := (a + 3 * b + 2) DIV 4
    END;
    Paint(at, st, 8, mode, left, top)
  END Guess8;

  PROCEDURE Dirs(n, o: INTEGER);   (* which mean each point takes: j = mean of e[j], e[j + 1]; 32 + j = of e[j], twice e[j + 1], e[j + 2] *)
    VAR x, y, z, i, k: INTEGER;
  BEGIN
    FOR y := 0 TO n - 1 DO FOR x := 0 TO n - 1 DO
      k := o + y * 8 + x;
      lut[k] := CHR(32 + n + 2 + x + y);                                  (* 3: down left *)
      lut[k + 64] := CHR(32 + n + x - y);                                 (* 4: down right *)
      z := 2 * x - y; i := x - y DIV 2;                                   (* 5: vertical right *)
      IF (z >= 0) & ~ODD(z) THEN lut[k + 128] := CHR(n + i + 1) ELSIF z >= -1 THEN lut[k + 128] := CHR(32 + n + i) ELSE lut[k + 128] := CHR(32 + n + 1 - y + 2 * x) END;
      z := 2 * y - x; i := y - x DIV 2;                                   (* 6: horizontal down *)
      IF (z >= 0) & ~ODD(z) THEN lut[k + 192] := CHR(n - i) ELSIF z >= -1 THEN lut[k + 192] := CHR(32 + n - i) ELSE lut[k + 192] := CHR(32 + n - 1 + x - 2 * y) END;
      i := x + y DIV 2;                                                   (* 7: vertical left *)
      IF ~ODD(y) THEN lut[k + 256] := CHR(n + 2 + i) ELSE lut[k + 256] := CHR(32 + n + 2 + i) END;
      z := x + 2 * y; i := y + x DIV 2;                                   (* 8: horizontal up *)
      IF z > 2 * n - 2 THEN lut[k + 320] := 0X ELSIF ~ODD(z) THEN lut[k + 320] := CHR(n - 1 - i) ELSE lut[k + 320] := CHR(32 + n - 2 - i) END
    END END
  END Dirs;

  (* ---------- taking a block from another picture ---------- *)

  PROCEDURE Quarter(VAR d: ARRAY OF CHAR; da: INTEGER; s: ARRAY OF CHAR; sa, ss, w, h, fx, fy: INTEGER);   (* the light, at quarters of a point: means of halves *)
  BEGIN
    IF fy = 0 THEN
      IF fx = 0 THEN Mesh8.Join(d, da, 16, s, sa, ss, s, sa, ss, w, h)
      ELSE Mesh8.Half(d, da, s, sa, ss, w, h, 0); IF fx # 2 THEN Mesh8.Join(d, da, 16, d, da, 16, s, sa + fx DIV 2, ss, w, h) END
      END
    ELSIF fx = 0 THEN Mesh8.Half(d, da, s, sa, ss, w, h, 1); IF fy # 2 THEN Mesh8.Join(d, da, 16, d, da, 16, s, sa + fy DIV 2 * ss, ss, w, h) END
    ELSIF fx = 2 THEN
      Mesh8.Half(d, da, s, sa, ss, w, h, 2); IF fy # 2 THEN Mesh8.Half(t2, 0, s, sa + fy DIV 2 * ss, ss, w, h, 0); Mesh8.Join(d, da, 16, d, da, 16, t2, 0, 16, w, h) END
    ELSIF fy = 2 THEN Mesh8.Half(d, da, s, sa, ss, w, h, 2); Mesh8.Half(t2, 0, s, sa + fx DIV 2, ss, w, h, 1); Mesh8.Join(d, da, 16, d, da, 16, t2, 0, 16, w, h)
    ELSE Mesh8.Half(d, da, s, sa + fy DIV 2 * ss, ss, w, h, 0); Mesh8.Half(t2, 0, s, sa + fx DIV 2, ss, w, h, 1); Mesh8.Join(d, da, 16, d, da, 16, t2, 0, 16, w, h)
    END
  END Quarter;

  PROCEDURE Edge(base, st, W, H, x, y, w, h: INTEGER);   (* eb := the w x h block at (x, y), the points past the edge = the nearest ones *)
    VAR i, j, k, c: INTEGER;
  BEGIN
    FOR j := 0 TO h - 1 DO
      k := y + j; IF k < 0 THEN k := 0 ELSIF k >= H THEN k := H - 1 END; k := base + k * st;
      FOR i := 0 TO w - 1 DO c := x + i; IF c < 0 THEN c := 0 ELSIF c >= W THEN c := W - 1 END; eb[j * ES + i] := Y[k + c] END
    END
  END Edge;

  PROCEDURE Near(v, a, b: INTEGER): INTEGER;
  BEGIN IF v < a THEN v := a ELSIF v > b THEN v := b END
    RETURN v
  END Near;

  (* the guess number g (0, 1) := the block w x h at (ox, oy) of the square, from the picture at "base" (W x H), at x, y in quarters of a point *)
  PROCEDURE Take*(g, base, W, H, x, y, ox, oy, w, h: INTEGER);
    VAR ix, iy, d, st, cb, k: INTEGER;
  BEGIN
    x := Near(x, -100, (W + 24) * 4); y := Near(y, -100, (H + 24) * 4);
    d := g * 384 + oy * 16 + ox; ix := ASR(x, 2); iy := ASR(y, 2);
    IF (ix >= 2) & (iy >= 2) & (ix + w + 3 <= W) & (iy + h + 3 <= H) THEN Quarter(pb, d, Y, base + iy * W + ix, W, w, h, x MOD 4, y MOD 4)
    ELSE Edge(base, W, W, H, ix - 2, iy - 2, w + 5, h + 5); Quarter(pb, d, eb, 2 * ES + 2, ES, w, h, x MOD 4, y MOD 4)
    END;
    st := W DIV 2; H := H DIV 2; w := w DIV 2; h := h DIV 2; ix := ASR(x, 3); iy := ASR(y, 3);
    d := g * 384 + 256 + oy DIV 2 * 16 + ox DIV 2; cb := base + st * 2 * H * 2;
    FOR k := 0 TO 1 DO
      IF (ix >= 0) & (iy >= 0) & (ix + w + 1 <= st) & (iy + h + 1 <= H) THEN Mesh8.Eighth(pb, d, Y, cb + iy * st + ix, st, w, h, x MOD 8, y MOD 8)
      ELSE Edge(cb, st, st, H, ix, iy, w + 1, h + 1); Mesh8.Eighth(pb, d, eb, 0, ES, w, h, x MOD 8, y MOD 8)
      END;
      d := d + 8; cb := cb + st * H
    END
  END Take;

  PROCEDURE Lay*(at, st, from, w, h: INTEGER);   (* a guess into the picture; from: g * 384 + the place in the square *)
  BEGIN Mesh8.Join(Y, at, st, pb, from, 16, pb, from, 16, w, h)
  END Lay;

  PROCEDURE LayMean*(at, st, from, w, h: INTEGER);   (* the mean of the two *)
  BEGIN Mesh8.Join(Y, at, st, pb, from, 16, pb, from + 384, 16, w, h)
  END LayMean;

  PROCEDURE LayOne*(at, st, from, w, h, w0, o, lg: INTEGER);   (* one, with a weight *)
    VAR x, y, r: INTEGER;
  BEGIN
    IF lg > 0 THEN r := LSL(1, lg - 1) ELSE r := 0 END;
    FOR y := 0 TO h - 1 DO FOR x := 0 TO w - 1 DO Y[at + x] := CHR(Clip(ASR(ORD(pb[from + x]) * w0 + r, lg) + o)) END; at := at + st; from := from + 16 END
  END LayOne;

  PROCEDURE LayTwo*(at, st, from, w, h, w0, w1, o, lg: INTEGER);   (* two, with weights; o = (o0 + o1 + 1) / 2 *)
    VAR x, y, r: INTEGER;
  BEGIN
    r := LSL(1, lg);
    FOR y := 0 TO h - 1 DO
      FOR x := 0 TO w - 1 DO Y[at + x] := CHR(Clip(ASR(ORD(pb[from + x]) * w0 + ORD(pb[from + 384 + x]) * w1 + r, lg + 1) + o)) END;
      at := at + st; from := from + 16
    END
  END LayTwo;

  (* ---------- the edges between the blocks ---------- *)

  (* "a": the step over the edge, "l": along it; al, be: the limits; tc[k .. k + 3] for each quarter: -1 = leave it; strong: the edge of a square with guesses *)
  PROCEDURE SoftY*(at, a, l, al, be: INTEGER; tc: ARRAY OF INTEGER; k: INTEGER; strong: BOOLEAN);
    VAR i, p0, p1, p2, p3, q0, q1, q2, q3, t: INTEGER; ap, aq: BOOLEAN;
  BEGIN
    IF ~strong THEN Mesh8.Soft(Y, at, a, l, al, be, tc[k] MOD 256 + tc[k + 1] MOD 256 * 256 + tc[k + 2] MOD 256 * 65536 + LSL(tc[k + 3], 24), 16)
    ELSE
      FOR i := 0 TO 15 DO
        p0 := ORD(Y[at - a]); q0 := ORD(Y[at]);
        IF ABS(p0 - q0) < al THEN
          p1 := ORD(Y[at - 2 * a]); q1 := ORD(Y[at + a]);
          IF (ABS(p1 - p0) < be) & (ABS(q1 - q0) < be) THEN
            p2 := ORD(Y[at - 3 * a]); q2 := ORD(Y[at + 2 * a]); ap := ABS(p2 - p0) < be; aq := ABS(q2 - q0) < be;
            t := p0 + q0;
            IF ABS(p0 - q0) < al DIV 4 + 2 THEN
              IF ap THEN p3 := ORD(Y[at - 4 * a]); Y[at - a] := CHR((p2 + 2 * p1 + 2 * t + q1 + 4) DIV 8); Y[at - 2 * a] := CHR((p2 + p1 + t + 2) DIV 4);
                Y[at - 3 * a] := CHR((2 * p3 + 3 * p2 + p1 + t + 4) DIV 8)
              ELSE Y[at - a] := CHR((2 * p1 + p0 + q1 + 2) DIV 4)
              END;
              IF aq THEN q3 := ORD(Y[at + 3 * a]); Y[at] := CHR((p1 + 2 * t + 2 * q1 + q2 + 4) DIV 8); Y[at + a] := CHR((t + q1 + q2 + 2) DIV 4);
                Y[at + 2 * a] := CHR((2 * q3 + 3 * q2 + q1 + t + 4) DIV 8)
              ELSE Y[at] := CHR((2 * q1 + q0 + p1 + 2) DIV 4)
              END
            ELSE Y[at - a] := CHR((2 * p1 + p0 + q1 + 2) DIV 4); Y[at] := CHR((2 * q1 + q0 + p1 + 2) DIV 4)
            END
          END
        END;
        at := at + l
      END
    END
  END SoftY;

  PROCEDURE SoftC*(at, a, l, al, be: INTEGER; tc: ARRAY OF INTEGER; k: INTEGER; strong: BOOLEAN);   (* the same for a colour: 8 points *)
    VAR i, p0, p1, q0, q1: INTEGER;
  BEGIN
    IF ~strong THEN Mesh8.Soft(Y, at, a, l, al, be, tc[k] MOD 256 + tc[k + 1] MOD 256 * 256 + tc[k + 2] MOD 256 * 65536 + LSL(tc[k + 3], 24), 8)
    ELSE
      FOR i := 0 TO 7 DO
        p0 := ORD(Y[at - a]); q0 := ORD(Y[at]);
        IF ABS(p0 - q0) < al THEN
          p1 := ORD(Y[at - 2 * a]); q1 := ORD(Y[at + a]);
          IF (ABS(p1 - p0) < be) & (ABS(q1 - q0) < be) THEN Y[at - a] := CHR((2 * p1 + p0 + q1 + 2) DIV 4); Y[at] := CHR((2 * q1 + q0 + p1 + 2) DIV 4) END
        END;
        at := at + l
      END
    END
  END SoftC;

  (* ---------- other ---------- *)

  PROCEDURE Put*(at, v: INTEGER);   (* one point (raw squares) *)
  BEGIN Y[at] := CHR(v)
  END Put;

  PROCEDURE Same*(from, to, st, w, h: INTEGER);   (* a block copied between pictures (what did not come) *)
    VAR x, y: INTEGER;
  BEGIN FOR y := 0 TO h - 1 DO FOR x := 0 TO w - 1 DO Y[to + x] := Y[from + x] END; from := from + st; to := to + st END
  END Same;

  PROCEDURE Grey*(at, n, v: INTEGER);
    VAR i: INTEGER; c: CHAR;
  BEGIN c := CHR(v); FOR i := at TO at + n - 1 DO Y[i] := c END
  END Grey;

BEGIN Dirs(4, 0); Dirs(8, 384)
END AvcP1.
