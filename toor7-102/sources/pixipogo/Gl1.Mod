MODULE Gl1;  (* Toor7-99 (24 dec 2026): soft edges. Besides the pictures, the list has now signs (Letters1), rectangles with round corners, rings, lines
     and triangles, each drawn with the part of a point that it covers: kind 64 .. 68 in the place of the slot of a picture,
       64 sign: x y w sign bold . . . colour     65 rectangle: x y w h r . . . colour     66 ring: x y r thickness . . . . colour
       67 line: x0 y0 x1 y1 thickness . . . colour     68 triangle: x0 y0 x1 y1 x2 y2 . . colour
     The 3D scene can have a window of its own (header 24 .. 27: x y w h); then it is drawn four times larger and brought down, so its edges are soft.
     The points go to the screen in one piece (Mesh8.Paint).
   GL 1 (14 dec 2026): 3D and 2D drawing in software, in Oberon, for Toor7 (it replaces gl_deseneaza /
     tri3s of rt17all.c of Pixipogo Metal). It reads the frame made by OllGL7 (version 4) and draws it
     into an array of pixels, then on the Screen:
       header (24 INTEGERs): SIGN, 4, n3, n2, background, fov, eye x y z, target x y z, fog from till, light, 0,
                             lamp x y z radius power colour, pictures, NT   (lengths and angles in thousandths)
       from 64: n3 3D triangles x 10 (3 vertices in thousandths + colour), then n2 2D triangles x 7,
       then pictures x 12 (after which 2D triangle, slot, x y l h in sixteenths of a pixel, piece, tint, thousandths of a degree)
     OllGL7 colours: r + 256 g + 65536 b + 16777216 alpha. On the Toor7 screen: 0RRGGBBH.
     The textures (pictures) live here, in memory: Reserve(k, l, h), then Pixel(k, i, c) with c already multiplied by alpha.
     Identifiers and comments in English since 15.12.2026. Pion & Claude, 14.12.2026 *)

  IMPORT Math, Mesh8, Letters1;

  CONST
    SIGN = 3361863;
    MAXPX = 2304000;     (* the largest screen: 1920 x 1200 (Toor7-90) *)
    NT = 64;
    POOL = 6000000;      (* the pixels of all the textures *)

  TYPE Film* = PROCEDURE(VAR p: ARRAY OF INTEGER; W, H, x, y, w, h: INTEGER);   (* Toor7-100: draws its picture into p (W x H points), in the rectangle *)

  VAR
    film: Film; hasFilm: BOOLEAN;
    sc: ARRAY MAXPX OF INTEGER;       (* the 3D scene of a window, twice as wide and as high *)
    vx, vy, vw, vh, SW, SH: INTEGER; own: BOOLEAN;   (* the window of the scene; the size of what Tri3 draws in; TRUE: in sc *)
    te: ARRAY 12 OF REAL; tk: ARRAY 6 OF INTEGER;   (* what Mesh8.Tri gets *)
    bxa, bxb, bya, byb, used0, used1: INTEGER;   (* the box of what was drawn; the points of zb that are not 0 *)
    px, zb: ARRAY MAXPX OF INTEGER;   (* the colour 0RRGGBBH; the depth = 1/z in millionths (larger = nearer) *)
    W, H: INTEGER;
    (* the camera *)
    ox, oy, oz, rx, ry, rz, ux, uy, uz, dx, dy, dz, focal, amb, cfrom, ctill: REAL;
    lx, ly, lz, lradius, lpower: REAL; lr, lg, lb: INTEGER;
    fr, fg, fb: INTEGER;   (* the background *)
    (* the textures *)
    pool: ARRAY POOL OF INTEGER; free: INTEGER;
    tof, tl, th, room: ARRAY NT OF INTEGER;   (* where, width, height, how many pixels it may have there *)

  (* ---------- colours ---------- *)
  PROCEDURE Red(c: INTEGER): INTEGER; BEGIN RETURN c MOD 256 END Red;
  PROCEDURE Green(c: INTEGER): INTEGER; BEGIN RETURN c DIV 256 MOD 256 END Green;
  PROCEDURE Blue(c: INTEGER): INTEGER; BEGIN RETURN c DIV 65536 MOD 256 END Blue;
  PROCEDURE Alpha(c: INTEGER): INTEGER;
    VAR a: INTEGER;
  BEGIN a := c DIV 16777216 MOD 256; IF a = 0 THEN a := 255 END   (* no alpha = full *)
    RETURN a
  END Alpha;

  PROCEDURE Ec(r, g, b: INTEGER): INTEGER;   (* on the screen *)
  BEGIN
    IF r < 0 THEN r := 0 ELSIF r > 255 THEN r := 255 END;
    IF g < 0 THEN g := 0 ELSIF g > 255 THEN g := 255 END;
    IF b < 0 THEN b := 0 ELSIF b > 255 THEN b := 255 END
    RETURN r * 65536 + g * 256 + b
  END Ec;

  PROCEDURE Blend(i, r, g, b, a: INTEGER);   (* a of 255 over what is in px[i] *)
    VAR c: INTEGER;
  BEGIN
    IF a >= 255 THEN px[i] := Ec(r, g, b)
    ELSIF a > 0 THEN
      c := px[i];
      px[i] := Ec((r * a + (c DIV 65536 MOD 256) * (255 - a)) DIV 255,
                  (g * a + (c DIV 256 MOD 256) * (255 - a)) DIV 255,
                  (b * a + c MOD 256 * (255 - a)) DIV 255)
    END
  END Blend;

  (* ---------- the textures ---------- *)
  PROCEDURE Reserve*(k, l, h: INTEGER): BOOLEAN;
    VAR ok: BOOLEAN;
  BEGIN ok := FALSE;
    IF (k >= 0) & (k < NT) & (l > 0) & (h > 0) THEN
      IF (tof[k] >= 0) & (l * h <= room[k]) THEN ok := TRUE   (* fits in the old place *)
      ELSIF free + l * h <= POOL THEN tof[k] := free; room[k] := l * h; free := free + l * h; ok := TRUE
      END;
      IF ok THEN tl[k] := l; th[k] := h ELSE tl[k] := 0; th[k] := 0 END
    END
    RETURN ok
  END Reserve;

  PROCEDURE Room*(k, n: INTEGER);   (* texture k gets a place for n pixels, before the first picture comes in it *)
  BEGIN IF (k >= 0) & (k < NT) & (room[k] < n) & (free + n <= POOL) THEN tof[k] := free; room[k] := n; free := free + n END
  END Room;

  PROCEDURE Pixel*(k, i, c: INTEGER);   (* c = r + 256 g + 65536 b + 16777216 a, with r g b already multiplied by a *)
  BEGIN IF (k >= 0) & (k < NT) & (tof[k] >= 0) & (i >= 0) & (i < tl[k] * th[k]) THEN pool[tof[k] + i] := c END
  END Pixel;

  PROCEDURE Clear*(k: INTEGER);
  BEGIN IF (k >= 0) & (k < NT) THEN tl[k] := 0; th[k] := 0 END
  END Clear;

  PROCEDURE Forget*;   (* all the textures *)
    VAR k: INTEGER;
  BEGIN free := 0; FOR k := 0 TO NT - 1 DO tof[k] := -1; tl[k] := 0; th[k] := 0; room[k] := 0 END
  END Forget;

  (* ---------- 3D ---------- *)
  PROCEDURE Tri3(ax, ay, az, bx, by, bz, cx, cy, cz: REAL; r, g, b: INTEGER);
    (* the vertices in the camera: x right, y up, z forward (z > 0); fills with a z-buffer *)
    VAR sx0, sy0, sx1, sy1, sx2, sy2, iz0, iz1, iz2, ar, px0, py0, inv: REAL;
      xa, xb, ya, yb, i: INTEGER;
  BEGIN
    sx0 := FLT(SW) / 2.0 + ax * focal / az; sy0 := FLT(SH) / 2.0 - ay * focal / az; iz0 := 1.0 / az;
    sx1 := FLT(SW) / 2.0 + bx * focal / bz; sy1 := FLT(SH) / 2.0 - by * focal / bz; iz1 := 1.0 / bz;
    sx2 := FLT(SW) / 2.0 + cx * focal / cz; sy2 := FLT(SH) / 2.0 - cy * focal / cz; iz2 := 1.0 / cz;
    ar := (sx1 - sx0) * (sy2 - sy0) - (sx2 - sx0) * (sy1 - sy0);
    IF ABS(ar) > 0.0001 THEN
      xa := FLOOR(sx0); xb := xa; ya := FLOOR(sy0); yb := ya;
      IF FLOOR(sx1) < xa THEN xa := FLOOR(sx1) END; IF FLOOR(sx1) > xb THEN xb := FLOOR(sx1) END;
      IF FLOOR(sx2) < xa THEN xa := FLOOR(sx2) END; IF FLOOR(sx2) > xb THEN xb := FLOOR(sx2) END;
      IF FLOOR(sy1) < ya THEN ya := FLOOR(sy1) END; IF FLOOR(sy1) > yb THEN yb := FLOOR(sy1) END;
      IF FLOOR(sy2) < ya THEN ya := FLOOR(sy2) END; IF FLOOR(sy2) > yb THEN yb := FLOOR(sy2) END;
      IF xa < 0 THEN xa := 0 END; IF ya < 0 THEN ya := 0 END;
      IF xb > SW - 1 THEN xb := SW - 1 END; IF yb > SH - 1 THEN yb := SH - 1 END;
      IF (xa <= xb) & (ya <= yb) THEN
        inv := 1.0 / ar; px0 := FLT(xa) + 0.5; py0 := FLT(ya) + 0.5;
        (* the edge functions and 1/z, in steps: at x+1 they grow by te[4 ..], at y+1 by te[8 ..] *)
        te[0] := ((sx1 - px0) * (sy2 - py0) - (sx2 - px0) * (sy1 - py0)) * inv;
        te[1] := ((sx2 - px0) * (sy0 - py0) - (sx0 - px0) * (sy2 - py0)) * inv; te[2] := 1.0 - te[0] - te[1];
        te[4] := (sy1 - sy2) * inv; te[5] := (sy2 - sy0) * inv; te[6] := -te[4] - te[5];
        te[8] := (sx2 - sx1) * inv; te[9] := (sx0 - sx2) * inv; te[10] := -te[8] - te[9];
        FOR i := 0 TO 8 BY 4 DO te[i + 3] := (te[i] * iz0 + te[i + 1] * iz1 + te[i + 2] * iz2) * 1000000.0 END;
        tk[0] := xa; tk[1] := xb; tk[2] := ya; tk[3] := yb; tk[4] := SW; tk[5] := Ec(r, g, b);
        IF own THEN Mesh8.Tri(zb, sc, te, tk) ELSE Mesh8.Tri(zb, px, te, tk) END;
        IF xa < bxa THEN bxa := xa END; IF xb > bxb THEN bxb := xb END; IF ya < bya THEN bya := ya END; IF yb > byb THEN byb := yb END
      END
    END
  END Tri3;

  PROCEDURE Clip(x0, y0, z0, x1, y1, z1: REAL; VAR qx, qy, qz: REAL);   (* the point on 0-1 with z = near *)
    VAR t: REAL;
  BEGIN t := (0.05 - z0) / (z1 - z0); qx := x0 + (x1 - x0) * t; qy := y0 + (y1 - y0) * t; qz := 0.05
  END Clip;

  PROCEDURE Triangle3(VAR f: ARRAY OF INTEGER; b: INTEGER);
    VAR v: ARRAY 9 OF REAL; c: ARRAY 9 OF REAL; k, n, r, g, bl, col, in0, in1, in2: INTEGER;
      ex, ey, ez, fx, fy, fz, nx, ny, nz, l, s, mx, my, mz, d, t, q: REAL;
      px1, py1, pz1, px2, py2, pz2: REAL;
  BEGIN
    FOR k := 0 TO 8 DO v[k] := FLT(f[b + k]) / 1000.0 END;
    col := f[b + 9]; r := Red(col); g := Green(col); bl := Blue(col);
    (* the light: the normal of the face against a light from up-right-front; amb = how much is seen in the shadow *)
    ex := v[3] - v[0]; ey := v[4] - v[1]; ez := v[5] - v[2]; fx := v[6] - v[0]; fy := v[7] - v[1]; fz := v[8] - v[2];
    nx := ey * fz - ez * fy; ny := ez * fx - ex * fz; nz := ex * fy - ey * fx;
    l := Math.sqrt(nx * nx + ny * ny + nz * nz);
    IF l > 0.0 THEN s := ABS(nx * 0.35 + ny * 0.80 + nz * 0.45) / l / 0.9937 ELSE s := 1.0 END;
    IF s > 1.0 THEN s := 1.0 END;
    s := amb + (1.0 - amb) * s;
    r := FLOOR(FLT(r) * s); g := FLOOR(FLT(g) * s); bl := FLOOR(FLT(bl) * s);
    mx := (v[0] + v[3] + v[6]) / 3.0; my := (v[1] + v[4] + v[7]) / 3.0; mz := (v[2] + v[5] + v[8]) / 3.0;
    IF lradius > 0.0 THEN   (* the lamp: at its radius, half *)
      d := ((mx - lx) * (mx - lx) + (my - ly) * (my - ly) + (mz - lz) * (mz - lz)) / (lradius * lradius);
      t := lpower / (1.0 + d);
      r := r + FLOOR(FLT(lr) * t); g := g + FLOOR(FLT(lg) * t); bl := bl + FLOOR(FLT(lb) * t)
    END;
    IF ctill > cfrom THEN   (* the fog *)
      d := Math.sqrt((mx - ox) * (mx - ox) + (my - oy) * (my - oy) + (mz - oz) * (mz - oz));
      t := (d - cfrom) / (ctill - cfrom); IF t < 0.0 THEN t := 0.0 ELSIF t > 1.0 THEN t := 1.0 END;
      r := FLOOR(FLT(r) * (1.0 - t) + FLT(fr) * t); g := FLOOR(FLT(g) * (1.0 - t) + FLT(fg) * t);
      bl := FLOOR(FLT(bl) * (1.0 - t) + FLT(fb) * t)
    END;
    (* in the camera *)
    FOR k := 0 TO 2 DO
      ex := v[k * 3] - ox; ey := v[k * 3 + 1] - oy; ez := v[k * 3 + 2] - oz;
      c[k * 3] := ex * rx + ey * ry + ez * rz; c[k * 3 + 1] := ex * ux + ey * uy + ez * uz; c[k * 3 + 2] := ex * dx + ey * dy + ez * dz
    END;
    n := 0; FOR k := 0 TO 2 DO IF c[k * 3 + 2] > 0.05 THEN INC(n) END END;
    IF n = 3 THEN Tri3(c[0], c[1], c[2], c[3], c[4], c[5], c[6], c[7], c[8], r, g, bl)
    ELSIF n = 2 THEN   (* one vertex behind: a quadrilateral *)
      k := 0; WHILE c[k * 3 + 2] > 0.05 DO INC(k) END;   (* k = the one behind *)
      in1 := (k + 1) MOD 3; in2 := (k + 2) MOD 3;
      Clip(c[k * 3], c[k * 3 + 1], c[k * 3 + 2], c[in1 * 3], c[in1 * 3 + 1], c[in1 * 3 + 2], px1, py1, pz1);
      Clip(c[k * 3], c[k * 3 + 1], c[k * 3 + 2], c[in2 * 3], c[in2 * 3 + 1], c[in2 * 3 + 2], px2, py2, pz2);
      Tri3(px1, py1, pz1, c[in1 * 3], c[in1 * 3 + 1], c[in1 * 3 + 2], c[in2 * 3], c[in2 * 3 + 1], c[in2 * 3 + 2], r, g, bl);
      Tri3(px1, py1, pz1, c[in2 * 3], c[in2 * 3 + 1], c[in2 * 3 + 2], px2, py2, pz2, r, g, bl)
    ELSIF n = 1 THEN   (* only one vertex in front *)
      k := 0; WHILE c[k * 3 + 2] <= 0.05 DO INC(k) END; in0 := k;
      in1 := (k + 1) MOD 3; in2 := (k + 2) MOD 3;
      Clip(c[in1 * 3], c[in1 * 3 + 1], c[in1 * 3 + 2], c[in0 * 3], c[in0 * 3 + 1], c[in0 * 3 + 2], px1, py1, pz1);
      Clip(c[in2 * 3], c[in2 * 3 + 1], c[in2 * 3 + 2], c[in0 * 3], c[in0 * 3 + 1], c[in0 * 3 + 2], px2, py2, pz2);
      Tri3(c[in0 * 3], c[in0 * 3 + 1], c[in0 * 3 + 2], px1, py1, pz1, px2, py2, pz2, r, g, bl)
    END;
    q := 0.0
  END Triangle3;

  (* ---------- 2D ---------- *)
  PROCEDURE Tri2(x0, y0, x1, y1, x2, y2, col: INTEGER);
    VAR ar, w0, w1, w2, x, y, xa, xb, ya, yb, r, g, b, a: INTEGER;
  BEGIN
    ar := (x1 - x0) * (y2 - y0) - (x2 - x0) * (y1 - y0);
    IF ar # 0 THEN
      IF ar < 0 THEN x := x1; x1 := x2; x2 := x; y := y1; y1 := y2; y2 := y; ar := -ar END;
      xa := x0; xb := x0; ya := y0; yb := y0;
      IF x1 < xa THEN xa := x1 END; IF x1 > xb THEN xb := x1 END; IF x2 < xa THEN xa := x2 END; IF x2 > xb THEN xb := x2 END;
      IF y1 < ya THEN ya := y1 END; IF y1 > yb THEN yb := y1 END; IF y2 < ya THEN ya := y2 END; IF y2 > yb THEN yb := y2 END;
      IF xa < 0 THEN xa := 0 END; IF ya < 0 THEN ya := 0 END;
      IF xb > W THEN xb := W END; IF yb > H THEN yb := H END;
      r := Red(col); g := Green(col); b := Blue(col); a := Alpha(col);
      FOR y := ya TO yb - 1 DO
        FOR x := xa TO xb - 1 DO
          (* the centre of the pixel, in halves: (2x + 1, 2y + 1) *)
          w0 := (2 * x1 - 2 * x - 1) * (2 * y2 - 2 * y - 1) - (2 * x2 - 2 * x - 1) * (2 * y1 - 2 * y - 1);
          w1 := (2 * x2 - 2 * x - 1) * (2 * y0 - 2 * y - 1) - (2 * x0 - 2 * x - 1) * (2 * y2 - 2 * y - 1);
          w2 := (2 * x0 - 2 * x - 1) * (2 * y1 - 2 * y - 1) - (2 * x1 - 2 * x - 1) * (2 * y0 - 2 * y - 1);
          IF (w0 >= 0) & (w1 >= 0) & (w2 >= 0) THEN Blend(y * W + x, r, g, b, a) END
        END
      END
    END
  END Tri2;

  PROCEDURE Picture(VAR f: ARRAY OF INTEGER; b: INTEGER);
    VAR k, sx, sy, sl, sh, col, tr, tg, tbl, ta, x, y, xa, xb, ya, yb, tx, ty, t, r, g, bb, a, i: INTEGER;
      x0, y0, l, h, un, cs, sn, cxp, cyp, u, v, qx, qy, ext: REAL;
  BEGIN
    k := f[b + 1];
    IF (k >= 0) & (k < NT) & (tl[k] > 0) THEN
      x0 := FLT(f[b + 2]) / 16.0; y0 := FLT(f[b + 3]) / 16.0; l := FLT(f[b + 4]) / 16.0; h := FLT(f[b + 5]) / 16.0;
      sx := f[b + 6]; sy := f[b + 7]; sl := f[b + 8]; sh := f[b + 9]; col := f[b + 10];
      IF (sl <= 0) OR (sh <= 0) THEN sx := 0; sy := 0; sl := tl[k]; sh := th[k] END;
      IF col = -1 THEN tr := 255; tg := 255; tbl := 255; ta := 255
      ELSE tr := Red(col); tg := Green(col); tbl := Blue(col); ta := Alpha(col)
      END;
      un := FLT(f[b + 11]) / 1000.0 * 3.14159265358979 / 180.0; cs := Math.cos(un); sn := Math.sin(un);
      cxp := x0 + l / 2.0; cyp := y0 + h / 2.0;
      ext := Math.sqrt(l * l + h * h) / 2.0 + 1.0;
      IF un = 0.0 THEN xa := FLOOR(x0); xb := FLOOR(x0 + l) + 1; ya := FLOOR(y0); yb := FLOOR(y0 + h) + 1
      ELSE xa := FLOOR(cxp - ext); xb := FLOOR(cxp + ext); ya := FLOOR(cyp - ext); yb := FLOOR(cyp + ext)
      END;
      IF xa < 0 THEN xa := 0 END; IF ya < 0 THEN ya := 0 END; IF xb > W THEN xb := W END; IF yb > H THEN yb := H END;
      FOR y := ya TO yb - 1 DO
        FOR x := xa TO xb - 1 DO
          qx := FLT(x) + 0.5 - cxp; qy := FLT(y) + 0.5 - cyp;   (* turned back into the picture *)
          u := (qx * cs + qy * sn) / l + 0.5; v := (-qx * sn + qy * cs) / h + 0.5;
          IF (u >= 0.0) & (u < 1.0) & (v >= 0.0) & (v < 1.0) THEN
            tx := sx + FLOOR(u * FLT(sl)); ty := sy + FLOOR(v * FLT(sh));
            IF (tx >= 0) & (tx < tl[k]) & (ty >= 0) & (ty < th[k]) THEN
              t := pool[tof[k] + ty * tl[k] + tx];
              a := t DIV 16777216 MOD 256;
              IF a > 0 THEN   (* r g b are already multiplied by a: I undo it to blend them *)
                r := Red(t) * 255 DIV a; g := Green(t) * 255 DIV a; bb := Blue(t) * 255 DIV a;
                r := r * tr DIV 255; g := g * tg DIV 255; bb := bb * tbl DIV 255; a := a * ta DIV 255;
                i := y * W + x; Blend(i, r, g, bb, a)
              END
            END
          END
        END
      END
    END
  END Picture;

  (* ---------- with soft edges ---------- *)

  PROCEDURE Over(i, c, a: INTEGER);   (* colour c = 0RRGGBBH, a of 256, over px[i] *)
    VAR d, e: INTEGER;
  BEGIN
    IF a >= 256 THEN px[i] := c
    ELSIF a > 0 THEN
      d := px[i]; e := 256 - a;
      px[i] := ((c DIV 65536 MOD 256) * a + (d DIV 65536 MOD 256) * e) DIV 256 * 65536 + ((c DIV 256 MOD 256) * a + (d DIV 256 MOD 256) * e) DIV 256 * 256 + (c MOD 256 * a + d MOD 256 * e) DIV 256
    END
  END Over;

  PROCEDURE Scr(col: INTEGER): INTEGER; BEGIN RETURN col MOD 256 * 65536 + col DIV 256 MOD 256 * 256 + col DIV 65536 MOD 256 END Scr;

  PROCEDURE Sign(x, y, w, ch, bold, col: INTEGER);   (* the cell of the sign at (x, y), w wide *)
    VAR at, a, b, i, v, h, c, ka, r0: INTEGER;
  BEGIN
    h := 2 * w;
    IF (ch > 32) & (x > -w) & (y > -h) & (x < W) & (y < H) THEN
      at := Letters1.At(w, ch, bold # 0); c := Scr(col); ka := Alpha(col);
      FOR b := 0 TO h - 1 DO
        IF (y + b >= 0) & (y + b < H) THEN
          r0 := (y + b) * W + x;
          FOR a := 0 TO w - 1 DO
            v := ORD(Letters1.pix[at]) MOD 256; INC(at);
            IF (v # 0) & (x + a >= 0) & (x + a < W) THEN i := r0 + a; IF ka < 255 THEN v := v * ka DIV 255 END; Over(i, c, v + v DIV 128) END
          END
        ELSE at := at + w
        END
      END
    END
  END Sign;

  PROCEDURE Span(xa, xb, y, c, a: INTEGER);
    VAR i: INTEGER;
  BEGIN
    IF xa < 0 THEN xa := 0 END; IF xb > W THEN xb := W END;
    IF a >= 256 THEN FOR i := y * W + xa TO y * W + xb - 1 DO px[i] := c END ELSE FOR i := y * W + xa TO y * W + xb - 1 DO Over(i, c, a) END END
  END Span;

  PROCEDURE Rounded(x, y, w, h, r, col: INTEGER);
    VAR b, k, c, a, ya, yb, v, j: INTEGER; dy, d, rr, e: REAL;
  BEGIN
    IF r * 2 > w THEN r := w DIV 2 END; IF r * 2 > h THEN r := h DIV 2 END; IF r < 0 THEN r := 0 END;
    c := Scr(col); a := Alpha(col); a := a + a DIV 128; rr := FLT(r);
    ya := y; yb := y + h; IF ya < 0 THEN ya := 0 END; IF yb > H THEN yb := H END;
    FOR b := ya TO yb - 1 DO
      IF b - y < r THEN dy := rr - FLT(b - y) - 0.5 ELSIF b - y >= h - r THEN dy := FLT(b - y - (h - r)) + 0.5 ELSE dy := -1.0 END;
      IF dy < 0.0 THEN Span(x, x + w, b, c, a)
      ELSE   (* a row of the corners: the points at the edge one by one, the rest in one piece *)
        d := (rr + 0.5) * (rr + 0.5) - dy * dy; IF d < 0.0 THEN d := 0.0 END; j := FLOOR(rr - Math.sqrt(d)); IF j < 0 THEN j := 0 END;
        k := j; v := 0;
        WHILE (k < r) & (v < 256) DO
          e := rr - FLT(k) - 0.5; v := FLOOR((rr + 0.5 - Math.sqrt(e * e + dy * dy)) * 256.0); IF v > 256 THEN v := 256 END;
          IF v > 0 THEN
            IF (x + k >= 0) & (x + k < W) THEN Over(b * W + x + k, c, v * a DIV 256) END;
            IF (x + w - 1 - k >= 0) & (x + w - 1 - k < W) THEN Over(b * W + x + w - 1 - k, c, v * a DIV 256) END
          END;
          INC(k)
        END;
        Span(x + k, x + w - k, b, c, a)
      END
    END
  END Rounded;

  PROCEDURE Hoop(x, y, r, thick, col: INTEGER);   (* a ring round (x, y): from r - thick to r *)
    VAR a, b, c, xa, xb, ya, yb, v, ka: INTEGER; dx, dy, d, q, ri, ro, i2, o2: REAL;
  BEGIN
    c := Scr(col); ka := Alpha(col); ka := ka + ka DIV 128; ro := FLT(r) + 0.5; ri := FLT(r - thick) - 0.5; IF ri < 0.0 THEN i2 := -1.0 ELSE i2 := ri * ri END; o2 := ro * ro;
    xa := x - r - 1; xb := x + r + 1; ya := y - r - 1; yb := y + r + 1; IF xa < 0 THEN xa := 0 END; IF ya < 0 THEN ya := 0 END; IF xb > W THEN xb := W END; IF yb > H THEN yb := H END;
    FOR b := ya TO yb - 1 DO dy := FLT(b - y) + 0.5;
      FOR a := xa TO xb - 1 DO dx := FLT(a - x) + 0.5; d := dx * dx + dy * dy;
        IF (d < o2) & (d > i2) THEN
          q := Math.sqrt(d); IF ro - q < q - ri THEN q := ro - q ELSE q := q - ri END;
          v := FLOOR(q * 256.0); IF v > 256 THEN v := 256 END; Over(b * W + a, c, v * ka DIV 256)
        END
      END
    END
  END Hoop;

  PROCEDURE Stick(x0, y0, x1, y1, thick, col: INTEGER);   (* a line; its ends are round *)
    VAR a, b, c, xa, xb, ya, yb, v, ka, m: INTEGER; dx, dy, l, t, px0, py0, ex, ey, d, r: REAL;
  BEGIN
    c := Scr(col); ka := Alpha(col); ka := ka + ka DIV 128; r := FLT(thick) / 2.0 + 0.5; m := thick DIV 2 + 2;
    IF x0 < x1 THEN xa := x0 - m; xb := x1 + m ELSE xa := x1 - m; xb := x0 + m END; IF y0 < y1 THEN ya := y0 - m; yb := y1 + m ELSE ya := y1 - m; yb := y0 + m END;
    IF xa < 0 THEN xa := 0 END; IF ya < 0 THEN ya := 0 END; IF xb > W THEN xb := W END; IF yb > H THEN yb := H END;
    dx := FLT(x1 - x0); dy := FLT(y1 - y0); l := dx * dx + dy * dy;
    FOR b := ya TO yb - 1 DO FOR a := xa TO xb - 1 DO
      px0 := FLT(a - x0) + 0.5; py0 := FLT(b - y0) + 0.5; t := 0.0; IF l > 0.0 THEN t := (px0 * dx + py0 * dy) / l; IF t < 0.0 THEN t := 0.0 ELSIF t > 1.0 THEN t := 1.0 END END;
      ex := px0 - t * dx; ey := py0 - t * dy; d := ex * ex + ey * ey;
      IF d < r * r THEN v := FLOOR((r - Math.sqrt(d)) * 256.0); IF v > 256 THEN v := 256 END; Over(b * W + a, c, v * ka DIV 256) END
    END END
  END Stick;

  PROCEDURE Side(xa, ya, xb, yb: INTEGER; VAR a, b, c: REAL);   (* a x + b y + c = how far (x, y) is inside of the side; the area is positive *)
    VAR l: REAL;
  BEGIN a := -FLT(yb - ya); b := FLT(xb - xa); l := Math.sqrt(a * a + b * b); IF l < 0.0001 THEN l := 1.0 END; a := a / l; b := b / l; c := -(a * FLT(xa) + b * FLT(ya)) + 1.0
  END Side;

  PROCEDURE Wedge(x0, y0, x1, y1, x2, y2, col: INTEGER);   (* a triangle, full inside, that fades over one point outside: two that touch have no seam *)
    VAR ar, t, xa, xb, ya, yb, x, y, c, ka, v: INTEGER; a0, b0, c0, a1, b1, c1, a2, b2, c2, d, e, fx, fy: REAL;
  BEGIN
    ar := (x1 - x0) * (y2 - y0) - (x2 - x0) * (y1 - y0);
    IF ar # 0 THEN
      IF ar < 0 THEN t := x1; x1 := x2; x2 := t; t := y1; y1 := y2; y2 := t END;
      Side(x0, y0, x1, y1, a0, b0, c0); Side(x1, y1, x2, y2, a1, b1, c1); Side(x2, y2, x0, y0, a2, b2, c2);
      xa := x0; xb := x0; ya := y0; yb := y0;
      IF x1 < xa THEN xa := x1 END; IF x1 > xb THEN xb := x1 END; IF x2 < xa THEN xa := x2 END; IF x2 > xb THEN xb := x2 END;
      IF y1 < ya THEN ya := y1 END; IF y1 > yb THEN yb := y1 END; IF y2 < ya THEN ya := y2 END; IF y2 > yb THEN yb := y2 END;
      DEC(xa); DEC(ya); INC(xb); INC(yb); IF xa < 0 THEN xa := 0 END; IF ya < 0 THEN ya := 0 END; IF xb > W THEN xb := W END; IF yb > H THEN yb := H END;
      c := Scr(col); ka := Alpha(col); ka := ka + ka DIV 128;
      FOR y := ya TO yb - 1 DO fy := FLT(y) + 0.5;
        FOR x := xa TO xb - 1 DO fx := FLT(x) + 0.5;
          d := a0 * fx + b0 * fy + c0; e := a1 * fx + b1 * fy + c1; IF e < d THEN d := e END; e := a2 * fx + b2 * fy + c2; IF e < d THEN d := e END;
          IF d > 0.0 THEN IF d >= 1.0 THEN v := 256 ELSE v := FLOOR(d * 256.0) END; Over(y * W + x, c, v * ka DIV 256) END
        END
      END
    END
  END Wedge;

  PROCEDURE SetFilm*(p: Film); BEGIN film := p; hasFilm := TRUE END SetFilm;

  PROCEDURE Shape(VAR f: ARRAY OF INTEGER; b: INTEGER);
    VAR k, c: INTEGER;
  BEGIN
    k := f[b + 1]; c := f[b + 10];
    IF k = 64 THEN Sign(f[b + 2], f[b + 3], f[b + 4], f[b + 5], f[b + 6], c)
    ELSIF k = 65 THEN Rounded(f[b + 2], f[b + 3], f[b + 4], f[b + 5], f[b + 6], c)
    ELSIF k = 66 THEN Hoop(f[b + 2], f[b + 3], f[b + 4], f[b + 5], c)
    ELSIF k = 67 THEN Stick(f[b + 2], f[b + 3], f[b + 4], f[b + 5], f[b + 6], c)
    ELSIF k = 69 THEN IF hasFilm THEN film(px, W, H, f[b + 2], f[b + 3], f[b + 4], f[b + 5]) END
    ELSIF k = 68 THEN Wedge(f[b + 2], f[b + 3], f[b + 4], f[b + 5], f[b + 6], f[b + 7], c)
    ELSE Picture(f, b)
    END
  END Shape;

  PROCEDURE Down;   (* the scene of the window, four points into one, over the picture (where nothing was drawn, zb = 0, the picture stays) *)
    VAR x, y, i, j, n, r, g, b, k, q, c, d, e, h, xa, xb: INTEGER;
  BEGIN
    xa := bxa DIV 2; xb := bxb DIV 2; IF vx + xa < 0 THEN xa := -vx END; IF vx + xb > W - 1 THEN xb := W - 1 - vx END;
    FOR y := bya DIV 2 TO byb DIV 2 DO
      IF (vy + y >= 0) & (vy + y < H) THEN
        j := 2 * y * SW + 2 * xa; i := (vy + y) * W + vx + xa;
        FOR x := xa TO xb DO
          c := zb[j]; d := zb[j + 1]; e := zb[j + SW]; h := zb[j + SW + 1];
          IF c + d + e + h > 0 THEN
            IF (c > 0) & (d > 0) & (e > 0) & (h > 0) & (sc[j] = sc[j + 1]) & (sc[j] = sc[j + SW]) & (sc[j] = sc[j + SW + 1]) THEN px[i] := sc[j]
            ELSE
              n := 0; r := 0; g := 0; b := 0;
              FOR k := 0 TO 3 DO q := j + k MOD 2 + k DIV 2 * SW; IF zb[q] > 0 THEN c := sc[q]; INC(n); r := r + c DIV 65536 MOD 256; g := g + c DIV 256 MOD 256; b := b + c MOD 256 END END;
              Over(i, r DIV n * 65536 + g DIV n * 256 + b DIV n, n * 64)
            END
          END;
          j := j + 2; INC(i)
        END
      END
    END
  END Down;

  (* ---------- one frame ---------- *)
  PROCEDURE Draw*(VAR f: ARRAY OF INTEGER; w, h: INTEGER);
    VAR i, k, n3, n2, m, b2, b4, p, backc, c: INTEGER; fov, tx, ty, tz, l: REAL;
  BEGIN
    W := w; H := h; IF W * H > MAXPX THEN H := MAXPX DIV W END;
    IF f[0] = SIGN THEN
      n3 := f[2]; n2 := f[3]; backc := f[4]; m := f[22];
      fr := Red(backc); fg := Green(backc); fb := Blue(backc);
      c := Ec(fr, fg, fb);
      i := 64 + n3 * 10 + n2 * 7;
      IF (n3 = 0) & (m > 0) & (c = 0) & (f[i] = 0) & (f[i + 1] = 69) & (f[i + 2] >= 0) & (f[i + 3] >= 0) & (f[i + 2] + f[i + 4] <= W) & (f[i + 3] + f[i + 5] <= H) THEN   (* Toor7-100: a film: only what is round it *)
        k := f[i + 3] * W; IF k > 0 THEN Mesh8.Clean(px, 0, k) END; k := (f[i + 3] + f[i + 5]) * W; IF k < W * H THEN Mesh8.Clean(px, k, W * H - k) END;
        IF f[i + 4] < W THEN FOR k := f[i + 3] TO f[i + 3] + f[i + 5] - 1 DO IF f[i + 2] > 0 THEN Mesh8.Clean(px, k * W, f[i + 2]) END; b2 := f[i + 2] + f[i + 4]; IF b2 < W THEN Mesh8.Clean(px, k * W + b2, W - b2) END END END
      ELSE Mesh8.Wash(px, W * H, c)
      END;
      vx := f[24]; vy := f[25]; vw := f[26]; vh := f[27]; own := (vw > 0) & (vh > 0) & (n3 > 0) & (vw * vh <= MAXPX DIV 4);
      IF own THEN SW := 2 * vw; SH := 2 * vh ELSE SW := W; SH := H END; 
      IF used1 > used0 THEN Mesh8.Clean(zb, used0, used1 - used0) END; bxa := SW; bxb := -1; bya := SH; byb := -1;
      fov := FLT(f[5]) / 1000.0; IF fov < 1.0 THEN fov := 60.0 END;
      focal := FLT(SH) / 2.0 / (Math.sin(fov * 3.14159265358979 / 360.0) / Math.cos(fov * 3.14159265358979 / 360.0));
      ox := FLT(f[6]) / 1000.0; oy := FLT(f[7]) / 1000.0; oz := FLT(f[8]) / 1000.0;
      tx := FLT(f[9]) / 1000.0; ty := FLT(f[10]) / 1000.0; tz := FLT(f[11]) / 1000.0;
      cfrom := FLT(f[12]) / 1000.0; ctill := FLT(f[13]) / 1000.0; amb := FLT(f[14]) / 1000.0;
      IF amb <= 0.0 THEN amb := 0.35 ELSIF amb > 1.0 THEN amb := 1.0 END;
      lx := FLT(f[16]) / 1000.0; ly := FLT(f[17]) / 1000.0; lz := FLT(f[18]) / 1000.0;
      lradius := FLT(f[19]) / 1000.0; lpower := FLT(f[20]) / 1000.0;
      lr := Red(f[21]); lg := Green(f[21]); lb := Blue(f[21]);
      (* the camera, as in OllGL7.Camera *)
      dx := tx - ox; dy := ty - oy; dz := tz - oz; l := Math.sqrt(dx * dx + dy * dy + dz * dz);
      IF l < 0.0001 THEN dx := 0.0; dy := 0.0; dz := -1.0 ELSE dx := dx / l; dy := dy / l; dz := dz / l END;
      IF ABS(dy) > 0.98 THEN rx := -dy; ry := 0.0; rz := 0.0 ELSE rx := -dz; ry := 0.0; rz := dx END;
      l := Math.sqrt(rx * rx + ry * ry + rz * rz); rx := rx / l; ry := ry / l; rz := rz / l;
      ux := ry * dz - rz * dy; uy := rz * dx - rx * dz; uz := rx * dy - ry * dx;
      FOR k := 0 TO n3 - 1 DO Triangle3(f, 64 + k * 10) END; IF byb >= bya THEN used0 := bya * SW; used1 := (byb + 1) * SW; IF own THEN Down END ELSE used0 := 0; used1 := 0 END;
      b2 := 64 + n3 * 10; b4 := b2 + n2 * 7; p := 0;
      FOR k := 0 TO n2 - 1 DO
        WHILE (p < m) & (f[b4 + p * 12] <= k) DO Shape(f, b4 + p * 12); INC(p) END;
        i := b2 + k * 7; Tri2(f[i], f[i + 1], f[i + 2], f[i + 3], f[i + 4], f[i + 5], f[i + 6])
      END;
      WHILE p < m DO Shape(f, b4 + p * 12); INC(p) END
    END;
    (* on the screen *)
    Mesh8.Paint(px, W * H)
  END Draw;

BEGIN hasFilm := FALSE; Forget; W := 1; H := 1; used0 := 0; used1 := 0
END Gl1.
