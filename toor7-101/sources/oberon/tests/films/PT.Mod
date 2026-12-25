MODULE PT; IMPORT Mesh8, Avc1, AvcP1, AvcT1, AvcB1;
  CONST MAXW = 2048;
  VAR T: ARRAY 8320 OF INTEGER; tw, tsw, tm: INTEGER; line: ARRAY MAXW OF INTEGER; shown*: INTEGER;
  PROCEDURE Pair(a, b: INTEGER): INTEGER; BEGIN RETURN LSL(b, 16) + a MOD 65536 END Pair;
  PROCEDURE Factors;   (* the head of T: how light and colours become red, green, blue (see Mesh8.Tint) *)
    VAR m, i, k, o, a, b, c, d: INTEGER;
  BEGIN
    m := Avc1.matrix; IF (m # 1) & (m # 5) & (m # 6) & (m # 9) THEN IF Avc1.ch >= 720 THEN m := 1 ELSE m := 6 END END;
    IF m = 1 THEN a := 14686; b := 1747; c := 4366; d := 17305 ELSIF m = 9 THEN a := 13753; b := 1535; c := 5329; d := 17548 ELSE a := 13074; b := 3209; c := 6660; d := 16526 END;   (* in 8192ths *)
    k := 19077; o := 16; IF Avc1.full = 1 THEN k := 16384; o := 0; a := a * 224 DIV 255; b := b * 224 DIV 255; c := c * 224 DIV 255; d := d * 224 DIV 255 END;
    FOR i := 0 TO 3 DO
      T[i] := o * 65537; T[4 + i] := k * 65537; T[8 + i] := a * 65537; T[12 + i] := Pair(-b, -b); T[16 + i] := Pair(-c, -c); T[20 + i] := d * 65537
    END
  END Factors;

  PROCEDURE Paint*(VAR p: ARRAY OF INTEGER; W, H, x, y, w, h: INTEGER);   (* the picture "shown" in the rectangle, smooth *)
    VAR j, i, sw, sh, fy, a, b, f, l, o, base, st, k, hw, n: INTEGER;
  BEGIN
    IF (shown >= 0) & (w > 8) & (h > 0) & (w <= MAXW - 8) & (x >= 0) & (x + w <= W) & (y >= 0) & (y + h <= H) THEN
      sw := Avc1.cw; sh := Avc1.ch; st := Avc1.W; base := Avc1.Place(shown); hw := (sw + 1) DIV 2; n := (w + 7) DIV 8 * 8;
      IF (w # tw) OR (sw # tsw) OR (Avc1.matrix * 2 + Avc1.full # tm) THEN   (* where every column comes from *)
        tw := w; tsw := sw; tm := Avc1.matrix * 2 + Avc1.full; Factors;
        FOR i := 0 TO n - 1 DO
          a := FLOOR((FLT(i) + 0.5) * FLT(sw) / FLT(w) * 128.0) - 64; IF a < 0 THEN a := 0 END; IF a > (sw - 1) * 128 THEN a := (sw - 1) * 128 END;
          k := a DIV 128; f := a MOD 128; IF k > sw - 2 THEN k := sw - 2; f := 128 END; T[2168 + i] := k * 2; T[4216 + i] := Pair(128 - f, f);
          IF ~ODD(i) THEN   (* the colours: for two points at once; they sit on the even points of the light *)
            a := FLOOR(FLT(i + 1) * FLT(sw) / FLT(w) * 64.0) - 32; IF a < 0 THEN a := 0 END; IF a > (hw - 1) * 128 THEN a := (hw - 1) * 128 END;
            k := a DIV 128; f := a MOD 128; IF k > hw - 2 THEN k := hw - 2; f := 128 END; IF k < 0 THEN k := 0; f := 0 END; T[6264 + i DIV 2] := k * 2; T[7288 + i DIV 2] := Pair(128 - f, f)
          END
        END
      END;
      l := (sh + 1) DIV 2; o := base + st * Avc1.H + Avc1.cy DIV 2 * (st DIV 2) + Avc1.cx DIV 2;
      FOR j := 0 TO h - 1 DO
        fy := FLOOR((FLT(j) + 0.5) * FLT(sh) / FLT(h) * 128.0) - 64; IF fy < 0 THEN fy := 0 END; IF fy > (sh - 1) * 128 THEN fy := (sh - 1) * 128 END;
        a := fy DIV 128; b := a + 1; IF b >= sh THEN b := a END; k := base + Avc1.cy * st + Avc1.cx;
        Mesh8.Rows(T, 32, AvcP1.Y, k + a * st, k + b * st, fy MOD 128, sw);
        fy := fy DIV 2 - 32; IF fy < 0 THEN fy := 0 END; IF fy > (l - 1) * 128 THEN fy := (l - 1) * 128 END; a := fy DIV 128; b := a + 1; IF b >= l THEN b := a END; k := st DIV 2;
        Mesh8.Rows(T, 1080, AvcP1.Y, o + a * k, o + b * k, fy MOD 128, hw); i := o + k * (Avc1.H DIV 2); Mesh8.Rows(T, 1624, AvcP1.Y, i + a * k, i + b * k, fy MOD 128, hw);
        i := (y + j) * W + x;
        IF (w = n) OR (x = 0) & (j < h - 1) THEN Mesh8.Tint(p, i, T, n) ELSE Mesh8.Tint(line, 0, T, n); FOR k := 0 TO w - 1 DO p[i + k] := line[k] END END
      END
    END
  END Paint;

BEGIN tw := 0; tsw := 0; tm := -1 END PT.
