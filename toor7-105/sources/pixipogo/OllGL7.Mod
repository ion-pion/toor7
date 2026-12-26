MODULE OllGL7;  (* Toor7-99 (24 dec 2026): all that is drawn on top goes into one list, in the order of the calls, and Gl1 draws it with soft edges; the letters
     are those of Letters1. New: View (the 3D scene in a window of its own, with soft edges), Write2D (letters of any width, not only of 6 m), Bold,
     Nice (TRUE: words written in capitals are shown as words; Raw2D shows a text as it is).
   OllGL7T (14 dec 2026): OllGL7 for Toor7, the same name and the same procedures, so the modules that use it
     (OllGL6t, Desk, Cube...) stay unchanged. The frame no longer goes to a Java window (phone) or to gl_deseneaza in C
     (Pixipogo Metal): it lives in an array and Gl1 (Oberon) draws it, then Screen.Show.
     The textures live in the memory of Gl1, not in files gl-tex-k.raw. English names and comments since 15.12.2026.
   GL 7 (24 nov 2026, Pixipogo 44): OllGL6 plus pictures on the graphics card (textures).
     Pion: "to the video card" and "they will want fast games on mediocre hardware; so we will give them".
     The pixels are given here from Oberon (Pic5 reads the pictures, a game makes its own), they go to the card once,
     and then a picture costs as little as two triangles, every frame, at the real resolution of the screen.
       OllGL7.Textures()                        does the window draw them?
       OllGL7.Texture(k, l, h, px)              slot k (0 .. 63) gets l x h pixels, px[y * l + x], colours as RGB / RGBA
       OllGL7.BeginTexture(k, l, h); OllGL7.TexturePixel(c) l * h times, row after row; OllGL7.EndTexture
       OllGL7.Pixelated(TRUE)                   the next textures are drawn with sharp pixels (pixel art), not smoothed
       OllGL7.DeleteTexture(k)                  forgets slot k
       Picture2D(x, y, l, h, k)                 the whole picture k in the rectangle
       Piece2D(x, y, l, h, k, sx, sy, sl, sh)   a part of it (a sprite of a sheet), in the pixels of the texture
       Sprite2D(x, y, l, h, angle, k, c)        REAL: centred on (x, y), turned by angle degrees, tinted by c
     The pictures are drawn in the order of the calls, among the 2D triangles: what is drawn after covers them.
   GL 6 (19 nov 2026, Cubicum N 17): as OllGL5, with 40000 2D triangles (121 icons on Pion's phone ate the whole frame).
   GL 5 (19 nov 2026): as OllGL4, with 20000 2D triangles in a frame and Round2D.
   GL 4 (10 nov 2026): Reserve(rows). GL 3 (5 nov 2026): PointLight. GL 2: Text2D, Number2D, Circle2D, Ring2D, Line2D, Disc.
     Every frame:
       Begin(background);  Camera(eye x y z, target x y z, angle);  [Fog(from, till)]  [Light(f)]
       Triangle / Quad / Cube / Disc                        (in the world: y up)
       Triangle2D / Rect2D / Circle2D / Text2D ...          (on top, in pixels)
       Show
     Pion & Claude *)

  IMPORT Screen, Math, Gl1, Letters1;

  CONST SIGN = 3361863;   (* 00334C47H: "GL3", with alpha 0 (a colour from RGB has alpha 255) *)
    M4 = 40000;           (* how many things on top in one frame *)
    SIGNK = 64; ROUND = 65; RING = 66; LINE = 67; WEDGE = 68;   (* what is not a picture, see Gl1 *)
    NT* = 64;             (* how many textures (slots) *)
    TEX1 = 1413830705;    (* "TEX1": the window knows them *)
    MAXT* = 4096;         (* the longest side of a texture *)

  VAR w, h, cap, n3, n2, backc, reserved: INTEGER;
    ox, oy, oz, tx, ty, tz, fov, cfrom, ctill, amb: REAL;
    lx, ly, lz, lradius, lpower: REAL; lcolour: INTEGER;   (* the point light *)
    rx, ry, rz, ux, uy, uz: REAL;   (* the right and the up of the camera, for Disc *)
    vx, vy, vw, vh: INTEGER; nice, bold: BOOLEAN; shift: INTEGER;   (* everything on top goes so much to the right *)
    n4, gseq, tk, tn, tf, pixelated: INTEGER;   (* the pictures; the last generation; the texture being written: slot, pixels left, file *)
    t4: ARRAY M4 * 12 OF INTEGER;
    tgen, twd, tht: ARRAY NT OF INTEGER;
    frame: ARRAY 1600000 OF INTEGER;   (* the frame, as on the screen of the window *)

  PROCEDURE RGB*(r, g, b: INTEGER): INTEGER;
  BEGIN RETURN r MOD 256 + 256 * (g MOD 256) + 65536 * (b MOD 256) - 16777216
  END RGB;

  PROCEDURE Put(i, v: INTEGER);   (* the i-th INTEGER of the frame *)
  BEGIN IF (i >= 0) & (i < LEN(frame)) THEN frame[i] := v END
  END Put;

  PROCEDURE Milli(x: REAL): INTEGER;
  BEGIN RETURN FLOOR(x * 1000.0 + 0.5)
  END Milli;

  PROCEDURE Begin*(bgColor: INTEGER);
  BEGIN
    w := Screen.Width(); h := Screen.Height(); IF w < 1 THEN w := 1 END; IF h < 1 THEN h := 1 END; cap := w * (h - reserved); IF cap < 64 THEN cap := 64 END; IF cap > LEN(frame) THEN cap := LEN(frame) END;
    n3 := 0; n2 := 0; n4 := 0; backc := bgColor; lradius := 0.0; vw := 0; vh := 0; bold := FALSE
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
    (* Toor7-99: only the sides that look at the eye (Camera comes before the cubes) *)
    IF oz >= g THEN Quad(a, d, g, b, d, g, b, e, g, a, e, g, c) ELSIF oz <= f THEN Quad(b, d, f, a, d, f, a, e, f, b, e, f, c) END;
    IF ox <= a THEN Quad(a, d, f, a, d, g, a, e, g, a, e, f, c) ELSIF ox >= b THEN Quad(b, d, g, b, d, f, b, e, f, b, e, g, c) END;
    IF oy >= e THEN Quad(a, e, g, b, e, g, b, e, f, a, e, f, c) ELSIF oy <= d THEN Quad(a, d, f, b, d, f, b, d, g, a, d, g, c) END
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

  PROCEDURE Thing(k, p0, p1, p2, p3, p4, p5, c: INTEGER);
    VAR b: INTEGER;
  BEGIN
    IF n4 < M4 THEN b := n4 * 12; t4[b] := 0; t4[b + 1] := k; p0 := p0 + shift; IF k = LINE THEN p2 := p2 + shift ELSIF k = WEDGE THEN p2 := p2 + shift; p4 := p4 + shift END; t4[b + 2] := p0; t4[b + 3] := p1; t4[b + 4] := p2; t4[b + 5] := p3; t4[b + 6] := p4; t4[b + 7] := p5; t4[b + 10] := c; INC(n4) END
  END Thing;

  PROCEDURE View*(x, y, wd, hgt: INTEGER);   (* the 3D scene of this frame: in this window, its middle in the middle of it *)
  BEGIN
    WHILE wd * hgt > 570000 DO x := x + 8; y := y + 8; wd := wd - 16; hgt := hgt - 16 END;   (* Gl1 has room for so many points, four times *)
    vx := x; vy := y; vw := wd; vh := hgt
  END View;

  PROCEDURE Shift*(dx: INTEGER); BEGIN shift := dx END Shift;   (* until it is changed again, over more frames too *)
  PROCEDURE Shifted*(): INTEGER; BEGIN RETURN shift END Shifted;

  PROCEDURE Triangle2D*(x0, y0, x1, y1, x2, y2, c: INTEGER);
  BEGIN Thing(WEDGE, x0, y0, x1, y1, x2, y2, c)
  END Triangle2D;

  PROCEDURE Rect2D*(x, y, wd, hgt, c: INTEGER);
  BEGIN IF (wd > 0) & (hgt > 0) THEN Thing(ROUND, x, y, wd, hgt, 0, 0, c) END
  END Rect2D;

  PROCEDURE Circle2D*(x, y, r, c: INTEGER);   (* filled *)
  BEGIN IF r < 1 THEN r := 1 END; Thing(ROUND, x - r, y - r, 2 * r + 1, 2 * r + 1, r, 0, c)
  END Circle2D;

  PROCEDURE Ring2D*(x, y, r, thick, c: INTEGER);   (* only the edge *)
  BEGIN IF r < 1 THEN r := 1 END; Thing(RING, x, y, r, thick, 0, 0, c)
  END Ring2D;

  PROCEDURE Line2D*(x0, y0, x1, y1, thick, c: INTEGER);
  BEGIN Thing(LINE, x0, y0, x1, y1, thick, 0, c)
  END Line2D;

  PROCEDURE Bold*(on: BOOLEAN);   (* the letters from now on, in this frame *)
  BEGIN bold := on
  END Bold;

  PROCEDURE Film2D*(x, y, wd, hgt: INTEGER); BEGIN Thing(69, x, y, wd, hgt, 0, 0, 0) END Film2D;   (* Toor7-100: the picture of the film (Movie1) *)

  PROCEDURE Nice*(on: BOOLEAN); BEGIN nice := on END Nice;

  PROCEDURE Sign2D*(x, y, ch, wd, c: INTEGER);   (* the sign ch (Unicode), wd wide; y = the top of the capitals *)
  BEGIN IF ch > 32 THEN Thing(SIGNK, x, y - Letters1.Cap(wd), wd, ch, ORD(bold), 0, c) END
  END Sign2D;

  PROCEDURE Flow2D*(x, y, ch, wd, c: INTEGER): INTEGER;   (* Toor7-105: the letter ch as wide as it is; how far the next one is *)
    VAR a, f: INTEGER;
  BEGIN a := Letters1.Adv(wd, ch, bold);
    IF ch > 32 THEN f := Letters1.Flow(ch); Thing(SIGNK, x, y - Letters1.Cap(wd), wd, f, ORD(bold), 0, c); IF (a > wd) & (f # ch) THEN Thing(SIGNK, x + wd, y - Letters1.Cap(wd), wd, f + 1, ORD(bold), 0, c) END END
    RETURN a
  END Flow2D;

  PROCEDURE Raw2D*(x, y: INTEGER; s: ARRAY OF CHAR; wd, c: INTEGER);   (* the text as it is written *)
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO Sign2D(x + i * wd, y, ORD(s[i]) MOD 256, wd, c); INC(i) END
  END Raw2D;

  PROCEDURE Write2D*(x, y: INTEGER; s: ARRAY OF CHAR; wd, c: INTEGER);   (* letters wd wide (and 2 wd high, with their tails) *)
    VAR d: ARRAY 200 OF CHAR;
  BEGIN IF nice THEN Letters1.Nice(s, d); Raw2D(x, y, d, wd, c) ELSE Raw2D(x, y, s, wd, c) END
  END Write2D;

  PROCEDURE Char2D*(x, y: INTEGER; ch: CHAR; m, c: INTEGER);
  BEGIN Sign2D(x, y, ORD(ch) MOD 256, 6 * m, c)
  END Char2D;

  PROCEDURE Text2D*(x, y: INTEGER; s: ARRAY OF CHAR; m, c: INTEGER);   (* the place of the 5 x 7 letters of size m *)
  BEGIN Write2D(x, y, s, 6 * m, c)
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

  PROCEDURE Round2D*(x, y, wd, hgt, r, c: INTEGER);   (* a filled rectangle with round corners of radius r *)
  BEGIN IF (wd > 0) & (hgt > 0) THEN Thing(ROUND, x, y, wd, hgt, r, 0, c) END
  END Round2D;

  PROCEDURE Free2D*(): INTEGER;   (* how many things still fit in this frame *)
  BEGIN RETURN M4 - n4
  END Free2D;


  (* ---------- the pictures: textures on the graphics card ---------- *)

  PROCEDURE RGBA*(r, g, b, a: INTEGER): INTEGER;   (* a: 0 unseen .. 255 full *)
    VAR v: INTEGER;
  BEGIN
    v := r MOD 256 + 256 * (g MOD 256) + 65536 * (b MOD 256); a := a MOD 256;
    IF a >= 128 THEN v := v + (a - 256) * 16777216 ELSE v := v + a * 16777216 END
    RETURN v
  END RGBA;

  PROCEDURE Textures*(): BOOLEAN;   (* does the window know how to draw them? *)
  BEGIN RETURN TRUE
  END Textures;

  PROCEDURE Pixelated*(da: BOOLEAN);   (* the next textures: sharp pixels (pixel art) *)
  BEGIN IF da THEN pixelated := 1 ELSE pixelated := 0 END
  END Pixelated;

  PROCEDURE EndTexture*;   (* after the last pixel: it is seen from the next frame *)
  BEGIN
    IF tf >= 0 THEN
      WHILE tn > 0 DO Gl1.Pixel(tk, twd[tk] * tht[tk] - tn, 0); DEC(tn) END;   (* what is missing: unseen *)
      tf := -1; tgen[tk] := gseq
    END
  END EndTexture;

  PROCEDURE BeginTexture*(k, l, h: INTEGER);   (* then TexturePixel l * h times, row after row, from the top *)
  BEGIN
    IF tf >= 0 THEN EndTexture END;
    IF (k >= 0) & (k < NT) & (l > 0) & (h > 0) & (l <= MAXT) & (h <= MAXT) & Gl1.Reserve(k, l, h) THEN
      tf := 1; INC(gseq); tk := k; tn := l * h; twd[k] := l; tht[k] := h
    END
  END BeginTexture;

  PROCEDURE Room*(k, n: INTEGER); BEGIN Gl1.Room(k, n) END Room;   (* Toor7-90 *)

  PROCEDURE TexturePixel*(c: INTEGER);   (* the colour as RGB / RGBA; kept multiplied by alpha, as the card does *)
    VAR r, g, b, a: INTEGER;
  BEGIN
    IF (tf >= 0) & (tn > 0) THEN
      IF c < 0 THEN c := c + 2147483647 + 1; a := 128 ELSE a := 0 END;
      a := a + c DIV 16777216; c := c MOD 16777216;
      r := c MOD 256; g := c DIV 256 MOD 256; b := c DIV 65536;
      IF a < 255 THEN r := (r * a + 127) DIV 255; g := (g * a + 127) DIV 255; b := (b * a + 127) DIV 255 END;
      IF a >= 128 THEN a := a - 256 END;
      Gl1.Pixel(tk, twd[tk] * tht[tk] - tn, r + 256 * g + 65536 * b + a * 16777216);
      DEC(tn)
    END
  END TexturePixel;

  PROCEDURE Texture*(k, l, h: INTEGER; VAR px: ARRAY OF INTEGER);   (* px[y * l + x] *)
    VAR i, n: INTEGER;
  BEGIN
    n := l * h; IF n > LEN(px) THEN n := LEN(px) END;
    BeginTexture(k, l, h);
    IF tf >= 0 THEN FOR i := 0 TO n - 1 DO TexturePixel(px[i]) END END;
    EndTexture
  END Texture;

  PROCEDURE DeleteTexture*(k: INTEGER);
  BEGIN
    IF (k >= 0) & (k < NT) THEN tgen[k] := 0; twd[k] := 0; tht[k] := 0; Gl1.Clear(k) END
  END DeleteTexture;

  PROCEDURE TextureWidth*(k: INTEGER): INTEGER;
    VAR v: INTEGER;
  BEGIN v := 0; IF (k >= 0) & (k < NT) THEN v := twd[k] END
    RETURN v
  END TextureWidth;

  PROCEDURE TextureHeight*(k: INTEGER): INTEGER;
    VAR v: INTEGER;
  BEGIN v := 0; IF (k >= 0) & (k < NT) THEN v := tht[k] END
    RETURN v
  END TextureHeight;

  PROCEDURE Picture(x16, y16, l16, h16, k, sx, sy, sl, sh, c, mdeg: INTEGER);   (* in sixteenths of a pixel *)
    VAR b: INTEGER;
  BEGIN
    IF (n4 < M4) & (k >= 0) & (k < NT) & (tgen[k] # 0) & (l16 > 0) & (h16 > 0) THEN
      b := n4 * 12;
      t4[b] := n2; t4[b + 1] := k; t4[b + 2] := x16 + 16 * shift; t4[b + 3] := y16; t4[b + 4] := l16; t4[b + 5] := h16;
      t4[b + 6] := sx; t4[b + 7] := sy; t4[b + 8] := sl; t4[b + 9] := sh; t4[b + 10] := c; t4[b + 11] := mdeg;
      INC(n4)
    END
  END Picture;

  PROCEDURE Picture2D*(x, y, l, h, k: INTEGER);   (* the whole texture k in the rectangle *)
  BEGIN Picture(x * 16, y * 16, l * 16, h * 16, k, 0, 0, 0, 0, -1, 0)
  END Picture2D;

  PROCEDURE Piece2D*(x, y, l, h, k, sx, sy, sl, sh: INTEGER);   (* the piece (sx, sy, sl, sh) of the texture, in its pixels *)
  BEGIN Picture(x * 16, y * 16, l * 16, h * 16, k, sx, sy, sl, sh, -1, 0)
  END Piece2D;

  PROCEDURE Sprite2D*(x, y, l, h, angle: REAL; k, c: INTEGER);   (* centred on (x, y), turned by angle degrees, tinted with c *)
  BEGIN
    Picture(FLOOR((x - l / 2.0) * 16.0 + 0.5), FLOOR((y - h / 2.0) * 16.0 + 0.5), FLOOR(l * 16.0 + 0.5), FLOOR(h * 16.0 + 0.5),
      k, 0, 0, 0, 0, c, FLOOR(angle * 1000.0 + 0.5))
  END Sprite2D;

  PROCEDURE PieceSprite2D*(x, y, l, h, angle: REAL; k, sx, sy, sl, sh, c: INTEGER);   (* a sprite from a sheet *)
  BEGIN
    Picture(FLOOR((x - l / 2.0) * 16.0 + 0.5), FLOOR((y - h / 2.0) * 16.0 + 0.5), FLOOR(l * 16.0 + 0.5), FLOOR(h * 16.0 + 0.5),
      k, sx, sy, sl, sh, c, FLOOR(angle * 1000.0 + 0.5))
  END PieceSprite2D;

  PROCEDURE FreePictures*(): INTEGER;   (* how many pictures still fit in this frame *)
  BEGIN RETURN M4 - n4
  END FreePictures;

  PROCEDURE Show*;
    VAR b, k, n, m, rest: INTEGER;
  BEGIN
    b := 64 + n3 * 10; rest := cap - b - NT; IF rest < 0 THEN rest := 0 END;
    n := n2; IF n * 7 > rest THEN n := rest DIV 7 END;
    rest := rest - n * 7; m := n4; IF m * 12 > rest THEN m := rest DIV 12 END;
    b := b + n * 7;
    IF b + m * 12 + NT <= cap THEN
      FOR k := 0 TO m * 12 - 1 DO Put(b + k, t4[k]) END;
      b := b + m * 12;
      FOR k := 0 TO NT - 1 DO Put(b + k, tgen[k]) END
    ELSE m := 0
    END;
    Put(0, SIGN); Put(1, 4); Put(2, n3); Put(3, n);
    Put(4, backc); Put(5, Milli(fov));
    Put(6, Milli(ox)); Put(7, Milli(oy)); Put(8, Milli(oz));
    Put(9, Milli(tx)); Put(10, Milli(ty)); Put(11, Milli(tz));
    Put(12, Milli(cfrom)); Put(13, Milli(ctill)); Put(14, Milli(amb)); Put(15, 0);
    Put(16, Milli(lx)); Put(17, Milli(ly)); Put(18, Milli(lz)); Put(19, Milli(lradius)); Put(20, Milli(lpower)); Put(21, lcolour);
    IF b + NT <= cap THEN Put(22, m); Put(23, NT) ELSE Put(22, 0); Put(23, 0) END;
    Put(24, vx); Put(25, vy); Put(26, vw); Put(27, vh);
    Gl1.Draw(frame, w, h - reserved);   (* F2: the reserved rows (the synth's ring) stay untouched *)
    Screen.Show
  END Show;

BEGIN
  w := 1; h := 1; cap := 1; n3 := 0; n2 := 0; backc := 0; reserved := 0;
  ox := 0.0; oy := 0.0; oz := 10.0; tx := 0.0; ty := 0.0; tz := 0.0; fov := 60.0; cfrom := 0.0; ctill := 0.0; amb := 0.35;
  rx := 1.0; ry := 0.0; rz := 0.0; ux := 0.0; uy := 1.0; uz := 0.0;
  lx := 0.0; ly := 0.0; lz := 0.0; lradius := 0.0; lpower := 0.0; lcolour := 0;
  nice := TRUE; bold := FALSE; shift := 0; vx := 0; vy := 0; vw := 0; vh := 0;
  n4 := 0; gseq := 0; tk := 0; tn := 0; tf := -1; pixelated := 0;
  WHILE tk < NT DO tgen[tk] := 0; twd[tk] := 0; tht[tk] := 0; INC(tk) END; tk := 0
END OllGL7.
