MODULE OllGL4;  (* GL 4 (10 nov 2026): as OllGL3, plus Reserve(rows): the last rows of the screen stay untouched
     (the flowing sound of the window ecran-gl3-sunet2.dex lives there). The window is the same as for GL 3.
   GL 3 (5 nov 2026): as OllGL2, plus PointLight: a light in the world (a lamp) that lights the walls
     and the objects around it; needs the window ecran-gl3.dex (with gl1/gl2 the light is not seen, the rest works).
   GL 2: the phone's graphics card, from Oberon (OLL, Byz7 4).
     Compared to OllGL (GL 1): Text2D, Number2D, Circle2D, Ring2D, Line2D (the writing and the drawings on top, with the
     5 x 7 letters of Graphics1) and Disc (a filled circle in the world, always facing the camera).
     Every frame:
       OllGL4.Begin(background);  OllGL4.Camera(eye x y z, target x y z, angle);  [Fog(from, till)]  [Light(f)]
       Triangle / Quad / Cube / Disc                        (in the world: y up)
       Triangle2D / Rect2D / Text2D ...                     (on top, in pixels)
       OllGL4.Show
     English names and comments since 15.12.2026. Pion & Claude *)

  IMPORT Screen, Math;

  CONST SIGN = 3361863;   (* 00334C47H: "GL3", with alpha 0 (a colour from RGB has alpha 255) *)
    M2 = 6000;            (* how many 2D triangles in one frame *)

  VAR w, h, cap, n3, n2, backc, reserved: INTEGER;
    ox, oy, oz, tx, ty, tz, fov, cfrom, ctill, amb: REAL;
    lx, ly, lz, lradius, lpower: REAL; lcolour: INTEGER;   (* the point light *)
    rx, ry, rz, ux, uy, uz: REAL;   (* the right and the up of the camera, for Disc *)
    t2: ARRAY 42000 OF INTEGER;
    upRows, lowRows: ARRAY 128 OF INTEGER;

  PROCEDURE RGB*(r, g, b: INTEGER): INTEGER;
  BEGIN RETURN r MOD 256 + 256 * (g MOD 256) + 65536 * (b MOD 256) - 16777216
  END RGB;

  PROCEDURE Put(i, v: INTEGER);   (* the i-th INTEGER of the frame *)
  BEGIN Screen.Put(i MOD w, i DIV w, v)
  END Put;

  PROCEDURE Milli(x: REAL): INTEGER;
  BEGIN RETURN FLOOR(x * 1000.0 + 0.5)
  END Milli;

  PROCEDURE Begin*(bgColor: INTEGER);
  BEGIN
    w := Screen.Width(); h := Screen.Height(); IF w < 1 THEN w := 1 END; IF h < 1 THEN h := 1 END; cap := w * (h - reserved); IF cap < 64 THEN cap := 64 END;
    n3 := 0; n2 := 0; backc := bgColor; lradius := 0.0
  END Begin;

  PROCEDURE Reserve*(rows: INTEGER);   (* how many rows at the end of the screen are not touched (the sound) *)
  BEGIN IF rows < 0 THEN rows := 0 END; reserved := rows
  END Reserve;

  PROCEDURE Camera*(x, y, z, x1, y1, z1, angle: REAL);   (* the eye, where it looks, the angle of view (degrees, vertically) *)
    VAR dx, dy, dz, l: REAL;
  BEGIN
    ox := x; oy := y; oz := z; tx := x1; ty := y1; tz := z1; fov := angle;
    dx := x1 - x; dy := y1 - y; dz := z1 - z; l := Math.sqrt(dx * dx + dy * dy + dz * dz);
    IF l < 0.0001 THEN dx := 0.0; dy := 0.0; dz := -1.0 ELSE dx := dx / l; dy := dy / l; dz := dz / l END;
    (* right = direction x (0, 1, 0); looking straight up or down, take (0, 0, -1) as up *)
    IF ABS(dy) > 0.98 THEN rx := -dy; ry := 0.0; rz := 0.0 ELSE rx := -dz; ry := 0.0; rz := dx END;
    l := Math.sqrt(rx * rx + ry * ry + rz * rz); rx := rx / l; ry := ry / l; rz := rz / l;
    ux := ry * dz - rz * dy; uy := rz * dx - rx * dz; uz := rx * dy - ry * dx
  END Camera;

  PROCEDURE Fog*(de, till: REAL);   (* 0, 0 = none *)
  BEGIN cfrom := de; ctill := till
  END Fog;

  PROCEDURE Light*(f: REAL);   (* how much of a face in the shadow is seen: 0.1 .. 1; 1 = the colours exactly as given *)
  BEGIN amb := f
  END Light;

  PROCEDURE PointLight*(x, y, z, radius, power: REAL; c: INTEGER);   (* a lamp at (x, y, z): at its radius the light falls to half *)
  BEGIN lx := x; ly := y; lz := z; lradius := radius; lpower := power; lcolour := c
  END PointLight;

  PROCEDURE Triangle*(x0, y0, z0, x1, y1, z1, x2, y2, z2: REAL; c: INTEGER);
    VAR b: INTEGER;
  BEGIN
    b := 64 + n3 * 10;
    IF b + 10 + n2 * 7 <= cap THEN
      Put(b, Milli(x0)); Put(b + 1, Milli(y0)); Put(b + 2, Milli(z0));
      Put(b + 3, Milli(x1)); Put(b + 4, Milli(y1)); Put(b + 5, Milli(z1));
      Put(b + 6, Milli(x2)); Put(b + 7, Milli(y2)); Put(b + 8, Milli(z2));
      Put(b + 9, c); INC(n3)
    END
  END Triangle;

  PROCEDURE Quad*(x0, y0, z0, x1, y1, z1, x2, y2, z2, x3, y3, z3: REAL; c: INTEGER);
  BEGIN
    Triangle(x0, y0, z0, x1, y1, z1, x2, y2, z2, c);
    Triangle(x0, y0, z0, x2, y2, z2, x3, y3, z3, c)
  END Quad;

  PROCEDURE Cube*(x, y, z, wd: REAL; c: INTEGER);
    VAR a, b, d, e, f, g: REAL;
  BEGIN
    a := x - wd / 2.0; b := x + wd / 2.0; d := y - wd / 2.0; e := y + wd / 2.0; f := z - wd / 2.0; g := z + wd / 2.0;
    Quad(a, d, g, b, d, g, b, e, g, a, e, g, c);
    Quad(b, d, f, a, d, f, a, e, f, b, e, f, c);
    Quad(a, d, f, a, d, g, a, e, g, a, e, f, c);
    Quad(b, d, g, b, d, f, b, e, f, b, e, g, c);
    Quad(a, e, g, b, e, g, b, e, f, a, e, f, c);
    Quad(a, d, f, b, d, f, b, d, g, a, d, g, c)
  END Cube;

  PROCEDURE Disc*(x, y, z, r: REAL; n, c: INTEGER);   (* a filled circle with n sides (6..32), facing the camera *)
    VAR k: INTEGER; u0, u1, c0, s0, c1, s1: REAL;
  BEGIN
    IF n < 6 THEN n := 6 ELSIF n > 32 THEN n := 32 END;
    FOR k := 0 TO n - 1 DO
      u0 := 6.28318530717959 * FLT(k) / FLT(n); u1 := 6.28318530717959 * FLT(k + 1) / FLT(n);
      c0 := Math.cos(u0) * r; s0 := Math.sin(u0) * r; c1 := Math.cos(u1) * r; s1 := Math.sin(u1) * r;
      Triangle(x, y, z,
        x + c0 * rx + s0 * ux, y + c0 * ry + s0 * uy, z + c0 * rz + s0 * uz,
        x + c1 * rx + s1 * ux, y + c1 * ry + s1 * uy, z + c1 * rz + s1 * uz, c)
    END
  END Disc;

  (* ---------- on top, in pixels ---------- *)

  PROCEDURE Triangle2D*(x0, y0, x1, y1, x2, y2, c: INTEGER);
    VAR b: INTEGER;
  BEGIN
    IF n2 < M2 THEN
      b := n2 * 7;
      t2[b] := x0; t2[b + 1] := y0; t2[b + 2] := x1; t2[b + 3] := y1; t2[b + 4] := x2; t2[b + 5] := y2; t2[b + 6] := c;
      INC(n2)
    END
  END Triangle2D;

  PROCEDURE Rect2D*(x, y, wd, hgt, c: INTEGER);
  BEGIN
    IF (wd > 0) & (hgt > 0) THEN
      Triangle2D(x, y, x + wd, y, x + wd, y + hgt, c);
      Triangle2D(x, y, x + wd, y + hgt, x, y + hgt, c)
    END
  END Rect2D;

  PROCEDURE Circle2D*(x, y, r, c: INTEGER);   (* filled *)
    VAR k, n, x0, y0, x1, y1: INTEGER; u: REAL;
  BEGIN
    IF r < 1 THEN r := 1 END;
    n := 8 + r DIV 3; IF n > 28 THEN n := 28 END;
    x0 := x + r; y0 := y;
    FOR k := 1 TO n DO
      u := 6.28318530717959 * FLT(k) / FLT(n);
      x1 := x + FLOOR(Math.cos(u) * FLT(r) + 0.5); y1 := y + FLOOR(Math.sin(u) * FLT(r) + 0.5);
      Triangle2D(x, y, x0, y0, x1, y1, c); x0 := x1; y0 := y1
    END
  END Circle2D;

  PROCEDURE Ring2D*(x, y, r, thick, c: INTEGER);   (* only the edge *)
    VAR k, n, a0, b0, a1, b1, p0, q0, p1, q1: INTEGER; u, r2: REAL;
  BEGIN
    IF r < 1 THEN r := 1 END; r2 := FLT(r - thick); IF r2 < 0.0 THEN r2 := 0.0 END;
    n := 10 + r DIV 3; IF n > 32 THEN n := 32 END;
    a0 := x + r; b0 := y; p0 := x + FLOOR(r2); q0 := y;
    FOR k := 1 TO n DO
      u := 6.28318530717959 * FLT(k) / FLT(n);
      a1 := x + FLOOR(Math.cos(u) * FLT(r) + 0.5); b1 := y + FLOOR(Math.sin(u) * FLT(r) + 0.5);
      p1 := x + FLOOR(Math.cos(u) * r2 + 0.5); q1 := y + FLOOR(Math.sin(u) * r2 + 0.5);
      Triangle2D(a0, b0, a1, b1, p1, q1, c); Triangle2D(a0, b0, p1, q1, p0, q0, c);
      a0 := a1; b0 := b1; p0 := p1; q0 := q1
    END
  END Ring2D;

  PROCEDURE Line2D*(x0, y0, x1, y1, thick, c: INTEGER);
    VAR dx, dy, l, nx, ny: REAL; a, b: INTEGER;
  BEGIN
    dx := FLT(x1 - x0); dy := FLT(y1 - y0); l := Math.sqrt(dx * dx + dy * dy);
    IF l < 0.5 THEN Rect2D(x0, y0, thick, thick, c)
    ELSE
      nx := -dy / l * FLT(thick) / 2.0; ny := dx / l * FLT(thick) / 2.0;
      a := FLOOR(nx + 0.5); b := FLOOR(ny + 0.5); IF (a = 0) & (b = 0) THEN a := 1 END;
      Triangle2D(x0 + a, y0 + b, x1 + a, y1 + b, x1 - a, y1 - b, c);
      Triangle2D(x0 + a, y0 + b, x1 - a, y1 - b, x0 - a, y0 - b, c)
    END
  END Line2D;

  PROCEDURE Char2D*(x, y: INTEGER; ch: CHAR; m, c: INTEGER);   (* 5 x 7, the dots of a row joined *)
    VAR k, r, b, v, i0: INTEGER;
  BEGIN
    k := ORD(ch); IF (k >= ORD("a")) & (k <= ORD("z")) THEN k := k - 32 END;
    IF (k >= 0) & (k < 128) THEN
      FOR r := 0 TO 6 DO
        IF r < 6 THEN v := upRows[k]; FOR b := r TO 4 DO v := v DIV 32 END; v := v MOD 32 ELSE v := lowRows[k] END;
        b := 0;
        WHILE b < 5 DO
          IF ODD(v DIV LSL(1, 4 - b)) THEN
            i0 := b; WHILE (b < 5) & ODD(v DIV LSL(1, 4 - b)) DO INC(b) END;
            Rect2D(x + i0 * m, y + r * m, (b - i0) * m, m, c)
          ELSE INC(b)
          END
        END
      END
    END
  END Char2D;

  PROCEDURE Text2D*(x, y: INTEGER; s: ARRAY OF CHAR; m, c: INTEGER);   (* as Graphics1.Text *)
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO Char2D(x + i * 6 * m, y, s[i], m, c); INC(i) END
  END Text2D;

  PROCEDURE Number2D*(x, y, n, m, c: INTEGER);
    VAR d: ARRAY 12 OF CHAR; s: ARRAY 13 OF CHAR; k, i: INTEGER; minus: BOOLEAN;
  BEGIN
    minus := n < 0; IF minus THEN n := -n END;
    k := 0; REPEAT d[k] := CHR(ORD("0") + n MOD 10); n := n DIV 10; INC(k) UNTIL n = 0;
    i := 0; IF minus THEN s[0] := "-"; i := 1 END;
    WHILE k > 0 DO DEC(k); s[i] := d[k]; INC(i) END; s[i] := 0X;
    Text2D(x, y, s, m, c)
  END Number2D;

  PROCEDURE Show*;
    VAR b, k, n: INTEGER;
  BEGIN
    n := n2; b := 64 + n3 * 10;
    IF b + n * 7 > cap THEN n := (cap - b) DIV 7 END;
    FOR k := 0 TO n * 7 - 1 DO Put(b + k, t2[k]) END;
    Put(0, SIGN); Put(1, 3); Put(2, n3); Put(3, n);
    Put(4, backc); Put(5, Milli(fov));
    Put(6, Milli(ox)); Put(7, Milli(oy)); Put(8, Milli(oz));
    Put(9, Milli(tx)); Put(10, Milli(ty)); Put(11, Milli(tz));
    Put(12, Milli(cfrom)); Put(13, Milli(ctill)); Put(14, Milli(amb)); Put(15, 0);
    Put(16, Milli(lx)); Put(17, Milli(ly)); Put(18, Milli(lz)); Put(19, Milli(lradius)); Put(20, Milli(lpower)); Put(21, lcolour);
    Screen.Show
  END Show;

  PROCEDURE G(k, a, b: INTEGER);
  BEGIN upRows[k] := a; lowRows[k] := b
  END G;

  PROCEDURE Letters;   (* the same letters as in Graphics1 *)
  BEGIN
    G(32, 0, 0); G(48, 488232753, 14); G(49, 146935940, 14); G(50, 487622792, 31); G(51, 1042417713, 14);
    G(52, 73747426, 2); G(53, 1057948721, 14); G(54, 210270769, 14); G(55, 1041305864, 8); G(56, 488159793, 14);
    G(57, 488160290, 12); G(65, 488177201, 17); G(66, 1025047089, 30); G(67, 488129041, 14); G(68, 958973490, 28);
    G(69, 1057520144, 31); G(70, 1057520144, 16); G(71, 488136241, 15); G(72, 588840497, 17); G(73, 474091652, 14);
    G(74, 237045842, 12); G(75, 589980306, 17); G(76, 554189328, 31); G(77, 599447089, 17); G(78, 589092465, 17);
    G(79, 488162865, 14); G(80, 1025047056, 16); G(81, 488162994, 13); G(82, 1025047186, 17); G(83, 520632353, 30);
    G(84, 1044516996, 4); G(85, 588826161, 14); G(86, 588826154, 4); G(87, 588830389, 10); G(88, 588583249, 17);
    G(89, 588583044, 4); G(90, 1041305872, 31); G(46, 12, 12); G(44, 388, 8); G(58, 12976524, 0); G(45, 31744, 0);
    G(43, 4357252, 0); G(61, 1016800, 0); G(33, 138547328, 4); G(63, 487622784, 4); G(47, 1118480, 0);
    G(40, 71573764, 2); G(41, 272697412, 8); G(37, 831590675, 3); G(42, 4897444, 0); G(60, 71581956, 2); G(62, 272696388, 8)
  END Letters;

BEGIN
  w := 1; h := 1; cap := 1; n3 := 0; n2 := 0; backc := 0; reserved := 0;
  ox := 0.0; oy := 0.0; oz := 10.0; tx := 0.0; ty := 0.0; tz := 0.0; fov := 60.0; cfrom := 0.0; ctill := 0.0; amb := 0.35;
  rx := 1.0; ry := 0.0; rz := 0.0; ux := 0.0; uy := 1.0; uz := 0.0;
  lx := 0.0; ly := 0.0; lz := 0.0; lradius := 0.0; lpower := 0.0; lcolour := 0;
  Letters
END OllGL4.
