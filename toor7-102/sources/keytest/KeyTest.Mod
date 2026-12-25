MODULE KeyTest;  (* KEY TEST 3 (24 Dec 2026, Toor7-97: the colours of Byz7; Toor7-96): the keyboard on the screen; every key that comes lights up and stays coloured, so what does not work
     is seen at once. Below: the last keys, in order, with their codes; the mouse and its buttons.
     Pion, on the laptop: "in the key test only the pointer can be seen" - until now the keys were printed only for the serial port and in F1.
     They still are. Esc twice: from the beginning. Pion & Claude *)
  IMPORT Out, Screen, Clock, Graphics1, Text1, Keys1;

  CONST N = 80; LAST = 12; W0 = 60;   (* the keyboard is drawn on 60 x 12 squares *)

  VAR
    kx, ky, kw, code, up, lit: ARRAY N OF INTEGER; seen: ARRAY N OF BOOLEAN; name: ARRAY N, 6 OF CHAR; nk: INTEGER;   (* the keys: place, width, code, code with Shift *)
    last: ARRAY LAST OF INTEGER; n, taken, k, esc, u0: INTEGER;
    u, x0, y0, W, H, back, off, on, was, white, grey, gold: INTEGER;

  PROCEDURE Key(x, y, w, c, s: INTEGER; t: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN kx[nk] := x; ky[nk] := y; kw[nk] := w; code[nk] := c; up[nk] := s; lit[nk] := -1000; seen[nk] := FALSE;
    i := 0; WHILE (i < LEN(t)) & (t[i] # 0X) & (i < 5) DO name[nk, i] := t[i]; INC(i) END; name[nk, i] := 0X; INC(nk)
  END Key;

  PROCEDURE Row(x, y: INTEGER; a, b: ARRAY OF CHAR);   (* one key for every letter of a; b = with Shift *)
    VAR i: INTEGER; t: ARRAY 2 OF CHAR;
  BEGIN i := 0; t[1] := 0X;
    WHILE (i < LEN(a)) & (a[i] # 0X) DO t[0] := a[i]; IF (t[0] >= "a") & (t[0] <= "z") THEN t[0] := CHR(ORD(t[0]) - 32) END; Key(x + 3 * i, y, 3, ORD(a[i]), ORD(b[i]), t); INC(i) END
  END Row;

  PROCEDURE Keyboard;
  BEGIN nk := 0;
    Key(1, 5, 4, 1111, 1111, "ESC"); Key(37, 5, 4, 1139, 1139, "F9"); Key(41, 5, 4, 1140, 1140, "F10"); Key(45, 5, 4, 1141, 1141, "F11"); Key(49, 5, 4, 1142, 1142, "F12"); Key(54, 5, 5, 1112, 1112, "DEL");
    Row(1, 7, "`1234567890-=", "~!@#$%^&*()_+"); Key(40, 7, 6, 1067, 1067, "BACK");
    Key(1, 9, 4, 9, 9, "TAB"); Row(5, 9, "qwertyuiop[]\", "QWERTYUIOP{}|");
    Row(6, 11, "asdfghjkl;'", "ASDFGHJKL:?"); up[nk - 1] := 34; Key(39, 11, 7, 1066, 10, "ENTER");
    Row(8, 13, "zxcvbnm,./", "ZXCVBNM<>?"); Key(14, 15, 18, 32, 32, "SPACE");
    Key(48, 7, 5, 1122, 1122, "HOME"); Key(54, 7, 5, 1092, 1092, "PG+"); Key(48, 9, 5, 1123, 1123, "END"); Key(54, 9, 5, 1093, 1093, "PG-");
    Key(51, 12, 4, 1019, 1019, "UP"); Key(47, 14, 4, 1021, 1021, "LEFT"); Key(51, 14, 4, 1020, 1020, "DOWN"); Key(55, 14, 4, 1022, 1022, "RIGHT")
  END Keyboard;

  PROCEDURE Which(c: INTEGER): INTEGER;
    VAR i, r: INTEGER;
  BEGIN r := -1; IF (c >= 1) & (c <= 26) & (c # 9) & (c # 10) THEN c := c + 96 END;   (* Ctrl + a letter *)
    FOR i := 0 TO nk - 1 DO IF (r < 0) & ((code[i] = c) OR (up[i] = c)) THEN r := i END END
    RETURN r
  END Which;

  PROCEDURE Num(x, y, v, c: INTEGER): INTEGER;   (* where it ends *)
    VAR t: ARRAY 12 OF CHAR; i, d: INTEGER;
  BEGIN i := 0; IF v < 0 THEN t[0] := "-"; i := 1; v := -v END; d := 1; WHILE v DIV d >= 10 DO d := d * 10 END;
    WHILE d > 0 DO t[i] := CHR(48 + v DIV d MOD 10); INC(i); d := d DIV 10 END; t[i] := 0X; Text1.Draw(x, y, t, 2, c)
    RETURN x + 12 * i
  END Num;

  PROCEDURE Draw;
    VAR i, c, x, y, m, b, k: INTEGER;
  BEGIN
    Graphics1.Rect(0, 0, W, H, back);
    Text1.Draw(x0 + u, y0, "KEY TEST", 3, gold);
    Text1.Draw(x0 + u, y0 + 34, "Press the keys, one by one: each one that works turns gold.", 2, grey);
    Text1.Draw(x0 + u, y0 + 56, "F1 - F8 are the panels of Toor7 (F2 = here). Esc twice: again", 2, grey);
    FOR i := 0 TO nk - 1 DO
      c := off; IF seen[i] THEN c := was END; IF Clock.Ms() - lit[i] < 250 THEN c := on END;
      x := x0 + kx[i] * u; y := y0 + 88 + (ky[i] - 5) * u; Graphics1.Rect(x + 2, y + 2, kw[i] * u - 4, 2 * u - 4, c);
      m := 2; IF Text1.Len(name[i]) * 12 > kw[i] * u - 6 THEN m := 1 END;
      IF c = off THEN c := white ELSE c := back END; Text1.Centre(x + kw[i] * u DIV 2, y + u - 4 * m, name[i], m, c)
    END;
    y := y0 + 100 + 12 * u; Text1.Draw(x0 + u, y, "KEYS:", 2, grey); x := Num(x0 + u + 72, y, n, white);
    x := x0 + u; y := y + 26;
    FOR i := LAST - 1 TO 0 BY -1 DO
      IF i < n THEN m := Which(last[i]); IF m >= 0 THEN Text1.Draw(x, y, name[m], 2, white) ELSE Text1.Draw(x, y, "?", 2, white) END; c := Num(x, y + 20, last[i], grey); x := x + 5 * u - u DIV 4 END
    END;
    y := y0 + 184 + 12 * u; Text1.Draw(x0 + u, y, "MOUSE:", 2, grey); x := Num(x0 + u + 84, y, Screen.Read(1), white); x := Num(x + 12, y, Screen.Read(2), white);
    b := Screen.Read(4); IF Screen.Read(0) # 0 THEN b := b DIV 2 * 2 + 1 END;
    FOR i := 0 TO 2 DO
      c := off; k := white; IF ODD(b) THEN c := was; k := back END; b := b DIV 2; m := i; IF i > 0 THEN m := 3 - i END;   (* left, right, middle -> left, middle, right *)
      x := x0 + (24 + 7 * m) * u; Graphics1.Rect(x, y - 6, 6 * u, 26, c);
      IF i = 0 THEN Text1.Centre(x + 3 * u, y, "LEFT", 2, k) ELSIF i = 1 THEN Text1.Centre(x + 3 * u, y, "RIGHT", 2, k) ELSE Text1.Centre(x + 3 * u, y, "MID", 2, k) END
    END;
    Screen.Show
  END Draw;

BEGIN
  IF Screen.Open() THEN END; taken := Screen.Read(16); n := 0; esc := 0;
  W := Screen.Width(); H := Screen.Height(); u := W DIV W0; IF (H - 214) DIV 12 < u THEN u := (H - 214) DIV 12 END; x0 := (W - u * W0) DIV 2; y0 := (H - 210 - 12 * u) DIV 2;
  back := Graphics1.RGB(22, 4, 42); off := Graphics1.RGB(52, 22, 86); on := Graphics1.RGB(255, 228, 150); was := Graphics1.RGB(212, 160, 23);   (* the colours of Byz7 *)
  white := Graphics1.RGB(201, 167, 93); grey := Graphics1.RGB(140, 120, 168); gold := Graphics1.RGB(240, 196, 72);
  Keyboard; Out.String("KEYTEST ready, sign "); Out.Int(Screen.Read(31), 0); Out.Ln;
  WHILE TRUE DO
    k := Keys1.Take(taken);
    WHILE k >= 0 DO
      INC(n); Out.String("KEY "); Out.Int(n, 0); Out.Char(" "); Out.Int(k, 0); Out.Ln;
      FOR u0 := LAST - 1 TO 1 BY -1 DO last[u0] := last[u0 - 1] END; last[0] := k;
      IF k = 1111 THEN INC(esc); IF esc = 2 THEN esc := 0; n := 0; Out.String("KEYTEST again"); Out.Ln; FOR u0 := 0 TO nk - 1 DO seen[u0] := FALSE; lit[u0] := -1000 END END ELSE esc := 0 END;
      u0 := Which(k); IF u0 >= 0 THEN seen[u0] := TRUE; lit[u0] := Clock.Ms() END;
      k := Keys1.Take(taken)
    END;
    Draw; Clock.Wait(20)
  END
END KeyTest.
