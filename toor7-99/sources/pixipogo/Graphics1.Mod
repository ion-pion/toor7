MODULE Graphics1;  (* Toor7-99 (24 dec 2026): the letters are those of Letters1, with soft edges; Sign draws any of them.
    GRAPHICS 1 for Toor7 (15 dec 2026, English edition of Grafica, 14 dec 2026): the 2D drawing of Byz7 (the ~/oll-lib library)
     rewritten in Oberon, straight on the Screen. Colours as on the Toor7 screen: RGB(r, g, b) = 0RRGGBBH. The 5 x 7 letters are the same as in OllGL7.
     Pion & Claude, 14.12.2026 / 15.12.2026 *)
  IMPORT Screen, Mesh8, Letters1;

  PROCEDURE RGB*(r, g, b: INTEGER): INTEGER;
  BEGIN RETURN r MOD 256 * 65536 + g MOD 256 * 256 + b MOD 256
  END RGB;

  PROCEDURE Rect*(x, y, l, h, c: INTEGER);
    VAR a, b, w, hh, x1, y1: INTEGER;
  BEGIN
    w := Screen.Width(); hh := Screen.Height(); x1 := x + l; y1 := y + h;
    IF x < 0 THEN x := 0 END; IF y < 0 THEN y := 0 END; IF x1 > w THEN x1 := w END; IF y1 > hh THEN y1 := hh END;
    FOR b := y TO y1 - 1 DO FOR a := x TO x1 - 1 DO Screen.Put(a, b, c) END END
  END Rect;

  PROCEDURE Dot(x, y, c: INTEGER);
  BEGIN IF (x >= 0) & (y >= 0) & (x < Screen.Width()) & (y < Screen.Height()) THEN Screen.Put(x, y, c) END
  END Dot;

  PROCEDURE Circle*(x, y, r, c: INTEGER);   (* filled *)
    VAR a, b: INTEGER;
  BEGIN FOR b := -r TO r DO FOR a := -r TO r DO IF a * a + b * b <= r * r THEN Dot(x + a, y + b, c) END END END
  END Circle;

  PROCEDURE Ring*(x, y, r, thick, c: INTEGER);   (* only the edge *)
    VAR a, b, d, ri: INTEGER;
  BEGIN ri := r - thick; IF ri < 0 THEN ri := 0 END;
    FOR b := -r TO r DO FOR a := -r TO r DO d := a * a + b * b; IF (d <= r * r) & (d >= ri * ri) THEN Dot(x + a, y + b, c) END END END
  END Ring;

  PROCEDURE Line*(x0, y0, x1, y1, c: INTEGER);   (* Bresenham *)
    VAR dx, dy, sx, sy, e, e2: INTEGER; ready: BOOLEAN;
  BEGIN
    dx := ABS(x1 - x0); dy := -ABS(y1 - y0); IF x0 < x1 THEN sx := 1 ELSE sx := -1 END; IF y0 < y1 THEN sy := 1 ELSE sy := -1 END;
    e := dx + dy; ready := FALSE;
    WHILE ~ready DO
      Dot(x0, y0, c);
      IF (x0 = x1) & (y0 = y1) THEN ready := TRUE
      ELSE
        e2 := 2 * e;
        IF e2 >= dy THEN e := e + dy; x0 := x0 + sx END;
        IF e2 <= dx THEN e := e + dx; y0 := y0 + sy END
      END
    END
  END Line;

  PROCEDURE Sign*(x, y, ch, w, c: INTEGER);   (* the sign ch (Unicode), w wide; y = the top of the capitals *)
  BEGIN IF ch > 32 THEN Mesh8.Dab(x, y - Letters1.Cap(w), w, 2 * w, Letters1.pix, Letters1.At(w, ch, FALSE), c) END
  END Sign;

  PROCEDURE Char*(x, y: INTEGER; ch: CHAR; m, c: INTEGER);
  BEGIN Sign(x, y, ORD(ch) MOD 256, 6 * m, c)
  END Char;

  PROCEDURE Text*(x, y: INTEGER; s: ARRAY OF CHAR; m, c: INTEGER);
    VAR i: INTEGER; d: ARRAY 200 OF CHAR;
  BEGIN Letters1.Nice(s, d); i := 0; WHILE d[i] # 0X DO Char(x + i * 6 * m, y, d[i], m, c); INC(i) END
  END Text;

  PROCEDURE Number*(x, y, n, m, c: INTEGER);
    VAR d: ARRAY 12 OF CHAR; s: ARRAY 13 OF CHAR; k, i: INTEGER; minus: BOOLEAN;
  BEGIN
    minus := n < 0; IF minus THEN n := -n END;
    k := 0; REPEAT d[k] := CHR(ORD("0") + n MOD 10); n := n DIV 10; INC(k) UNTIL n = 0;
    i := 0; IF minus THEN s[0] := "-"; i := 1 END;
    WHILE k > 0 DO DEC(k); s[i] := d[k]; INC(i) END; s[i] := 0X;
    Text(x, y, s, m, c)
  END Number;

END Graphics1.
