MODULE Pen1;  (* PEN 1 (24 Dec 2026, Toor7-97): the pages of the Gate, gold on dark violet, as Byz7. Pion: "all interfaces as in Byz7".
     Until now they were written on the text screen of the firmware, which has 16 colours of its own. Now they are drawn on the graphics screen, with
     the letters of the Oberon (Fonts). What is written lies in a table of signs, and only a sign that changed is drawn, so nothing flickers.
     Without a graphics screen everything is written as before. In a virtual machine it also goes to the serial port (for the tests).
     Pion & Claude *)
  IMPORT Math, Uefi, Kern, Fonts;

  CONST MR = 64; MC = 160; HEAD = 5;   (* the head of the menu takes 5 rows *)
    GROUND = 16042AH; INK = 0C9A75DH; BRIGHT = 0FFD968H; GOLD = 0D4A017H; FADED = 8C78A8H; RED = 0F07060H; LILAC = 0D0A8FFH;

  VAR
    on, mute: BOOLEAN; W, H, cols, rows, x0, y0: INTEGER;
    f, fb, big: Fonts.Font;
    page, seen: ARRAY MR, MC OF INTEGER;   (* the sign + 256 * its colour; what is on the screen *)
    r, c, col: INTEGER; head: BOOLEAN;

  PROCEDURE Draw(i, k: INTEGER);
    VAR v, a, fg, bg: INTEGER;
  BEGIN v := page[i, k];
    IF v # seen[i, k] THEN seen[i, k] := v; a := v DIV 256; bg := GROUND; fg := INK;
      IF a = 1 THEN fg := BRIGHT ELSIF a = 2 THEN fg := GOLD ELSIF a = 3 THEN fg := RED ELSIF a = 4 THEN fg := LILAC ELSIF a = 5 THEN fg := FADED ELSIF a = 6 THEN fg := GROUND; bg := GOLD END;
      IF (a = 1) OR (a = 6) THEN Fonts.Put(fb, x0 + k * f.w, y0 + i * f.h, v MOD 256, fg, bg) ELSE Fonts.Put(f, x0 + k * f.w, y0 + i * f.h, v MOD 256, fg, bg) END
    END
  END Draw;

  PROCEDURE Flush*;   (* what is no longer on the page goes away *)
    VAR i, k, from: INTEGER;
  BEGIN
    IF on & ~mute THEN from := 0; IF head THEN from := HEAD END; FOR i := from TO rows - 1 DO FOR k := 0 TO cols - 1 DO Draw(i, k) END END END
  END Flush;

  PROCEDURE Begin*;   (* a new page, over the old one: what stays the same is not drawn again *)
    VAR i, k: INTEGER;
  BEGIN
    IF on THEN FOR i := 0 TO rows - 1 DO FOR k := 0 TO cols - 1 DO page[i, k] := 32 END END; r := 0; c := 0; IF head THEN r := HEAD END ELSE Uefi.Clear END
  END Begin;

  PROCEDURE Clear*;   (* an empty page, at once *)
    VAR i, k: INTEGER;
  BEGIN
    IF on THEN head := FALSE; Begin; IF ~mute THEN Uefi.Fill(0, 0, W, H, GROUND) END; FOR i := 0 TO MR - 1 DO FOR k := 0 TO MC - 1 DO seen[i, k] := 32 END END ELSE Uefi.Clear END
  END Clear;

  PROCEDURE Color*(k: INTEGER);   (* the numbers of the text screen: 7 ordinary, 15 bright, 14 gold, 10 done, 12 red, 11 a message; also 8 faded, 16 the chosen row *)
  BEGIN
    IF ~on THEN IF k = 8 THEN k := 7 ELSIF k = 16 THEN k := 15 END; Uefi.Color(k) END;
    IF (k = 15) OR (k = 10) THEN col := 1 ELSIF k = 14 THEN col := 2 ELSIF k = 12 THEN col := 3 ELSIF k = 11 THEN col := 4 ELSIF k = 8 THEN col := 5 ELSIF k = 16 THEN col := 6 ELSE col := 0 END
  END Color;

  PROCEDURE Line;   (* the next row; after the last one everything moves up *)
    VAR i, k: INTEGER;
  BEGIN
    FOR k := c TO cols - 1 DO page[r, k] := 32; IF ~mute THEN Draw(r, k) END END;
    c := 0; INC(r);
    IF r = rows THEN DEC(r); FOR i := 0 TO rows - 2 DO FOR k := 0 TO cols - 1 DO page[i, k] := page[i + 1, k] END END; FOR k := 0 TO cols - 1 DO page[r, k] := 32 END; head := FALSE; Flush END
  END Line;

  PROCEDURE Char*(ch: INTEGER);
  BEGIN
    IF on THEN Uefi.Serial(ch);
      IF ch = 10 THEN Line ELSE IF c >= cols THEN Line END; page[r, c] := ch MOD 256 + 256 * col; IF ~mute THEN Draw(r, c) END; INC(c) END
    ELSE Uefi.Char(ch)
    END
  END Char;

  PROCEDURE To*(k: INTEGER); BEGIN IF on THEN IF k > cols THEN k := cols END; WHILE c < k DO Char(32) END END END To;   (* the row is filled up to column k *)
  PROCEDURE Cols*(): INTEGER; VAR n: INTEGER; BEGIN n := 80; IF on THEN n := cols END; RETURN n END Cols;

  PROCEDURE Text(VAR f: Fonts.Font; x, y: INTEGER; s: ARRAY OF CHAR; fg: INTEGER);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO Fonts.Put(f, x + i * f.w, y, ORD(s[i]), fg, GROUND); INC(i) END
  END Text;

  PROCEDURE Cube(cx, cy, size: INTEGER);   (* the 343 cells, gold near, violet far *)
    VAR p, q, n, v, d, sx, sy, g: INTEGER; x, y, z, u, w, k: REAL;
  BEGIN d := size DIV 60; IF d < 2 THEN d := 2 END; k := FLT(size) / 10.2;
    FOR p := 0 TO 1 DO FOR q := 0 TO 342 DO
      x := FLT(q MOD 7 - 3); y := FLT(q DIV 7 MOD 7 - 3); z := FLT(q DIV 49 - 3);
      u := x * 0.825 - z * 0.565; w := x * 0.565 + z * 0.825; v := 0; x := y * 0.9 - w * 0.436; w := y * 0.436 + w * 0.9;
      IF (w > 0.0) = (p = 0) THEN
        n := FLOOR((5.2 - w) * 10.0); IF n < 0 THEN n := 0 ELSIF n > 100 THEN n := 100 END;
        g := ((90 + n * 142 DIV 100) * 256 + 44 + n * 146 DIV 100) * 256 + 142 - n * 52 DIV 100;
        z := 14.0 / (14.0 + w); sx := cx + FLOOR(u * k * z + 0.5); sy := cy + FLOOR(x * k * z + 0.5); Uefi.Fill(sx, sy, d, d, g)
      END
    END END
  END Cube;

  PROCEDURE Head*(a, b: ARRAY OF CHAR);   (* the head of the menu: the cube, a large name, a line under it *)
    VAR i, k, x, h: INTEGER;
  BEGIN
    IF on THEN
      IF ~head & ~mute THEN Uefi.Fill(0, 0, W, y0 + HEAD * f.h, GROUND); h := HEAD * f.h; Cube(x0 + 2 * f.w + h DIV 2, y0 + h DIV 2, h - 4); x := x0 + 4 * f.w + h;
        Text(big, x, y0 + (h - big.h - f.h) DIV 2, a, GOLD); Text(f, x, y0 + (h - big.h - f.h) DIV 2 + big.h, b, INK)
      END;
      head := TRUE; FOR i := 0 TO HEAD - 1 DO FOR k := 0 TO cols - 1 DO page[i, k] := 32; seen[i, k] := 32 END END; r := HEAD; c := 0;
      i := 0; WHILE (i < LEN(a)) & (a[i] # 0X) DO Uefi.Serial(ORD(a[i])); INC(i) END; Uefi.Serial(32); i := 0; WHILE (i < LEN(b)) & (b[i] # 0X) DO Uefi.Serial(ORD(b[i])); INC(i) END; Uefi.Serial(10)
    ELSE
      Color(14); Char(32); Char(32); i := 0; WHILE (i < LEN(a)) & (a[i] # 0X) DO Char(ORD(a[i])); INC(i) END; Color(7); Char(32); Char(32);
      i := 0; WHILE (i < LEN(b)) & (b[i] # 0X) DO Char(ORD(b[i])); INC(i) END; Char(10)
    END
  END Head;

  PROCEDURE Log*(s: ARRAY OF CHAR);   (* only for the serial port *)
    VAR i: INTEGER;
  BEGIN IF on THEN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO Uefi.Serial(ORD(s[i])); INC(i) END; Uefi.Serial(10) END
  END Log;

  PROCEDURE Key*(): INTEGER; BEGIN Flush; RETURN Uefi.Key() END Key;

  PROCEDURE Again*; BEGIN head := FALSE; mute := FALSE; Clear END Again;   (* another program was on the screen *)

  PROCEDURE Leave*;   (* the screen changes its size, or the kernel comes: from now on nothing is drawn; the ground stays *)
    VAR w, h: INTEGER;
  BEGIN IF on THEN mute := TRUE; IF Uefi.Graphics(w, h) THEN Uefi.Fill(0, 0, w, h, GROUND) END END
  END Leave;

  PROCEDURE Open*;
    VAR w: INTEGER;
  BEGIN on := Uefi.Graphics(W, H); mute := FALSE; head := FALSE; col := 0; r := 0; c := 0;
    IF on THEN on := (W >= 640) & (H >= 400) END;
    IF on THEN w := W DIV 96; IF w > H DIV 56 THEN w := H DIV 56 END; IF w < 7 THEN w := 7 ELSIF w > 16 THEN w := 16 END;
      Fonts.Open(f, w, FALSE); Fonts.Open(fb, w, TRUE); Fonts.Open(big, w * 2, TRUE);
      cols := (W - 8) DIV f.w; IF cols > MC THEN cols := MC ELSIF cols > 104 THEN cols := 104 END; rows := (H - 8) DIV f.h; IF rows > MR THEN rows := MR END;
      x0 := (W - cols * f.w) DIV 2; y0 := (H - rows * f.h) DIV 2; IF rows > 32 THEN y0 := f.h; rows := (H - f.h) DIV f.h END; IF rows > MR THEN rows := MR END; Clear
    END
  END Open;

BEGIN on := FALSE; mute := FALSE; head := FALSE; col := 0
END Pen1.
