MODULE Kern;  (* KERN of the Gate (24 Dec 2026, Toor7-97): the two procedures that Fonts asks for, on the UEFI graphics screen. In the Oberon of Toor7 the module
     Kern gives the same two; so the letters of the Gate are the module Fonts of the Oberon, not one sign changed. Pion & Claude *)
  IMPORT Uefi;

  VAR buf: ARRAY 1152 OF INTEGER; mix: ARRAY 16 OF INTEGER; mf, mb: INTEGER;   (* the points of one letter; the colours between bg and fg *)

  PROCEDURE Fill*(x, y, w, h, c: INTEGER); BEGIN IF (w > 0) & (h > 0) THEN Uefi.Fill(x, y, w, h, c) END END Fill;

  PROCEDURE Between(a, b, k: INTEGER): INTEGER; BEGIN RETURN (a * (15 - k) + b * k + 7) DIV 15 END Between;

  PROCEDURE Glyph*(x, y, w, h: INTEGER; VAR g: ARRAY OF CHAR; at, fg, bg: INTEGER);   (* a letter: w * h bytes 0..15 from g[at] *)
    VAR i, n: INTEGER;
  BEGIN
    IF (fg # mf) OR (bg # mb) THEN mf := fg; mb := bg;
      FOR i := 0 TO 15 DO mix[i] := (Between(bg DIV 10000H, fg DIV 10000H, i) * 256 + Between(bg DIV 256 MOD 256, fg DIV 256 MOD 256, i)) * 256 + Between(bg MOD 256, fg MOD 256, i) END
    END;
    n := w * h; IF n <= LEN(buf) THEN FOR i := 0 TO n - 1 DO buf[i] := mix[ORD(g[at + i]) MOD 16] END; Uefi.Blt(buf, x, y, w, h) END
  END Glyph;

BEGIN mf := -1; mb := -1
END Kern.
