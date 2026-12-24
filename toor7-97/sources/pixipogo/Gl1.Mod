MODULE Gl1;  (* GL 1 (14 dec 2026): 3D and 2D drawing in software, in Oberon, for Toor7 (it replaces gl_deseneaza /
     tri3s of rt17all.c of Pixipogo Metal). It reads the frame made by OllGL7 (version 4) and draws it
     into an array of pixels, then on the Screen:
       header (24 INTEGERs): SIGN, 4, n3, n2, background, fov, eye x y z, target x y z, fog from till, light, 0,
                             lamp x y z radius power colour, pictures, NT   (lengths and angles in thousandths)
       from 64: n3 3D triangles x 10 (3 vertices in thousandths + colour), then n2 2D triangles x 7,
       then pictures x 12 (after which 2D triangle, slot, x y l h in sixteenths of a pixel, piece, tint, thousandths of a degree)
     OllGL7 colours: r + 256 g + 65536 b + 16777216 alpha. On the Toor7 screen: 0RRGGBBH.
     The textures (pictures) live here, in memory: Reserve(k, l, h), then Pixel(k, i, c) with c already multiplied by alpha.
     Identifiers and comments in English since 15.12.2026. Pion & Claude, 14.12.2026 *)

  IMPORT Screen, Math;

  CONST
    SIGN = 3361863;
    MAXPX = 2304000;     (* the largest screen: 1920 x 1200 (Toor7-90) *)
    NT = 64;
    POOL = 6000000;      (* the pixels of all the textures *)

  VAR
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
    VAR sx0, sy0, sx1, sy1, sx2, sy2, iz0, iz1, iz2, ar, w0, w1, w2, px0, py0, z, inv, a0, b0, a1, b1: REAL;
      x, y, xa, xb, ya, yb, i, zi, c: INTEGER;
  BEGIN
    sx0 := FLT(W) / 2.0 + ax * focal / az; sy0 := FLT(H) / 2.0 - ay * focal / az; iz0 := 1.0 / az;
    sx1 := FLT(W) / 2.0 + bx * focal / bz; sy1 := FLT(H) / 2.0 - by * focal / bz; iz1 := 1.0 / bz;
    sx2 := FLT(W) / 2.0 + cx * focal / cz; sy2 := FLT(H) / 2.0 - cy * focal / cz; iz2 := 1.0 / cz;
    ar := (sx1 - sx0) * (sy2 - sy0) - (sx2 - sx0) * (sy1 - sy0);
    IF ABS(ar) > 0.0001 THEN
      xa := FLOOR(sx0); xb := xa; ya := FLOOR(sy0); yb := ya;
      IF FLOOR(sx1) < xa THEN xa := FLOOR(sx1) END; IF FLOOR(sx1) > xb THEN xb := FLOOR(sx1) END;
      IF FLOOR(sx2) < xa THEN xa := FLOOR(sx2) END; IF FLOOR(sx2) > xb THEN xb := FLOOR(sx2) END;
      IF FLOOR(sy1) < ya THEN ya := FLOOR(sy1) END; IF FLOOR(sy1) > yb THEN yb := FLOOR(sy1) END;
      IF FLOOR(sy2) < ya THEN ya := FLOOR(sy2) END; IF FLOOR(sy2) > yb THEN yb := FLOOR(sy2) END;
      IF xa < 0 THEN xa := 0 END; IF ya < 0 THEN ya := 0 END;
      IF xb > W - 1 THEN xb := W - 1 END; IF yb > H - 1 THEN yb := H - 1 END;
      c := Ec(r, g, b);
      inv := 1.0 / ar;
      (* the edge functions, in steps: at x+1 they grow by a0 a1, at y+1 by b0 b1 *)
      a0 := -(sy2 - sy1) * inv; b0 := (sx2 - sx1) * inv;
      a1 := -(sy0 - sy2) * inv; b1 := (sx0 - sx2) * inv;
      FOR y := ya TO yb DO
        py0 := FLT(y) + 0.5; px0 := FLT(xa) + 0.5;
        w0 := ((sx1 - px0) * (sy2 - py0) - (sx2 - px0) * (sy1 - py0)) * inv;
        w1 := ((sx2 - px0) * (sy0 - py0) - (sx0 - px0) * (sy2 - py0)) * inv;
        i := y * W + xa;
        FOR x := xa TO xb DO
          w2 := 1.0 - w0 - w1;
          IF (w0 >= 0.0) & (w1 >= 0.0) & (w2 >= 0.0) THEN
            zi := FLOOR((w0 * iz0 + w1 * iz1 + w2 * iz2) * 1000000.0);
            IF zi > zb[i] THEN zb[i] := zi; px[i] := c END
          END;
          w0 := w0 + a0; w1 := w1 + a1; INC(i)
        END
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

  (* ---------- one frame ---------- *)
  PROCEDURE Draw*(VAR f: ARRAY OF INTEGER; w, h: INTEGER);
    VAR i, k, n3, n2, m, b2, b4, p, backc, c: INTEGER; fov, tx, ty, tz, l: REAL;
  BEGIN
    W := w; H := h; IF W * H > MAXPX THEN H := MAXPX DIV W END;
    IF f[0] = SIGN THEN
      n3 := f[2]; n2 := f[3]; backc := f[4]; m := f[22];
      fr := Red(backc); fg := Green(backc); fb := Blue(backc);
      c := Ec(fr, fg, fb);
      FOR i := 0 TO W * H - 1 DO px[i] := c; zb[i] := 0 END;
      fov := FLT(f[5]) / 1000.0; IF fov < 1.0 THEN fov := 60.0 END;
      focal := FLT(H) / 2.0 / (Math.sin(fov * 3.14159265358979 / 360.0) / Math.cos(fov * 3.14159265358979 / 360.0));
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
      FOR k := 0 TO n3 - 1 DO Triangle3(f, 64 + k * 10) END;
      b2 := 64 + n3 * 10; b4 := b2 + n2 * 7; p := 0;
      FOR k := 0 TO n2 - 1 DO
        WHILE (p < m) & (f[b4 + p * 12] <= k) DO Picture(f, b4 + p * 12); INC(p) END;
        i := b2 + k * 7; Tri2(f[i], f[i + 1], f[i + 2], f[i + 3], f[i + 4], f[i + 5], f[i + 6])
      END;
      WHILE p < m DO Picture(f, b4 + p * 12); INC(p) END
    END;
    (* on the screen *)
    i := 0; FOR k := 0 TO H - 1 DO FOR c := 0 TO W - 1 DO Screen.Put(c, k, px[i]); INC(i) END END
  END Draw;

BEGIN Forget; W := 1; H := 1
END Gl1.
