MODULE Text1;  (* Toor7-99 (24 Dec 2026): on the letters of Letters1, which have them all; a text is drawn as it is written.
    TEXT 1 (11 Nov 2026): the full ASCII font of Cubicum N. Grafica draws digits, capitals and some
     signs (and draws small letters as capitals); Text1 adds real small letters (with tails: g j p q y) and the signs
     Oberon needs: ; " # [ ] { } & ~ ^ | ' _ @ $ \ `. Same 5 x 7 cell, 6 m wide, one more row below for tails.
     Pion & Claude, 11.11.2026 *)

  IMPORT Graphics1;

  PROCEDURE Char*(x, y: INTEGER; ch: CHAR; m, c: INTEGER);
  BEGIN Graphics1.Char(x, y, ch, m, c)
  END Char;

  PROCEDURE Draw*(x, y: INTEGER; s: ARRAY OF CHAR; m, c: INTEGER);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO Char(x + i * 6 * m, y, s[i], m, c); INC(i) END
  END Draw;

  PROCEDURE Part*(x, y: INTEGER; s: ARRAY OF CHAR; from, n, m, c: INTEGER);   (* n characters of s, from position from *)
    VAR i: INTEGER;
  BEGIN
    i := 0;
    WHILE (i < n) & (from + i < LEN(s)) & (s[from + i] # 0X) DO Char(x + i * 6 * m, y, s[from + i], m, c); INC(i) END
  END Part;

  PROCEDURE Len*(s: ARRAY OF CHAR): INTEGER;
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO INC(i) END
    RETURN i
  END Len;

  PROCEDURE Centre*(cx, y: INTEGER; s: ARRAY OF CHAR; m, c: INTEGER);
  BEGIN Draw(cx - Len(s) * 3 * m, y, s, m, c)
  END Centre;

END Text1.
