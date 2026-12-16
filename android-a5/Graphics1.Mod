MODULE Graphics1;  (* GRAPHICS 1 for Toor7 (15 dec 2026, English edition of Grafica, 14 dec 2026): the 2D drawing of Byz7 (the ~/oll-lib library)
     rewritten in Oberon, straight on the Screen. Colours as on the Toor7 screen: RGB(r, g, b) = 0RRGGBBH. The 5 x 7 letters are the same as in OllGL7.
     Pion & Claude, 14.12.2026 / 15.12.2026 *)
  IMPORT Screen;
  VAR upRows, lowRows: ARRAY 128 OF INTEGER;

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

  PROCEDURE Char*(x, y: INTEGER; ch: CHAR; m, c: INTEGER);   (* 5 x 7 *)
    VAR k, r, b, v: INTEGER;
  BEGIN
    k := ORD(ch); IF (k >= ORD("a")) & (k <= ORD("z")) THEN k := k - 32 END;
    IF (k >= 0) & (k < 128) THEN
      FOR r := 0 TO 6 DO
        IF r < 6 THEN v := upRows[k]; FOR b := r TO 4 DO v := v DIV 32 END; v := v MOD 32 ELSE v := lowRows[k] END;
        FOR b := 0 TO 4 DO IF ODD(v DIV LSL(1, 4 - b)) THEN Rect(x + b * m, y + r * m, m, m, c) END END
      END
    END
  END Char;

  PROCEDURE Text*(x, y: INTEGER; s: ARRAY OF CHAR; m, c: INTEGER);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO Char(x + i * 6 * m, y, s[i], m, c); INC(i) END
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

  PROCEDURE G(k, a, b: INTEGER);
  BEGIN upRows[k] := a; lowRows[k] := b
  END G;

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


END Graphics1.
