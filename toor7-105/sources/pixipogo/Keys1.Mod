MODULE Keys1;  (* KEYS 1 (11 Nov 2026): the on-screen keyboard of Cubicum N, shared by the shell and the editor.
     Small and capital letters (SHIFT once = one capital, SHIFT twice = CAPS), SYM = the signs Oberon needs,
     << and >> move the cursor. The dot is next to SPACE. A hardware keyboard works too.
     Keys1 (Toor7-84 edition): the key queue. Take(seen) gives the keys one by one, from the one a program saw last:
     where the system keeps a ring of keys (Toor7, Toor7 F3: slot 31 = "KEYQ", slots 32..63) none is lost; elsewhere
     (the phone) it falls back to the last key, as before.
       Keys1.Draw(top, down, hit, x, y)   draws the keyboard at top and returns what was pressed:
         0 nothing, 8 delete, 13 enter, LEFT, RIGHT, or the character code
     Pion & Claude, 11.11.2026 *)

  IMPORT Screen, Graphics1, Text1;

  CONST KH* = 62; Full = 5 * KH + 6; LEFT* = 1; RIGHT* = 2; UP* = 5; DOWN* = 6; PUP* = 7; PDN* = 11; TOP* = 12; END0* = 14; DEL* = 15; ESC* = 27;
    QBASE = 32; QLEN = 32; QSIGN = 1364804939;   (* the key queue: slots 32..63, "KEYQ" in slot 31 *)
    SHIFTK = 3; SYMK = 4;

  VAR esc, real: BOOLEAN;   (* Toor7-90: the machine has its own keys: nothing is drawn, the room goes to the text *)
    shift, caps, sym: BOOLEAN; hw, got: INTEGER; down, hitNow: BOOLEAN; mx, my: INTEGER;
    panel, gold, white, cyan, black: INTEGER;

  PROCEDURE In(x, y, w, h: INTEGER): BOOLEAN;
  BEGIN RETURN (mx >= x) & (mx < x + w) & (my >= y) & (my < y + h)
  END In;

  PROCEDURE Key(code, x, y, w: INTEGER; label: ARRAY OF CHAR; lit: BOOLEAN);
    VAR c: INTEGER;
  BEGIN
    IF (down & In(x, y, w, KH)) OR lit THEN c := gold ELSE c := panel END;
    Graphics1.Rect(x + 2, y + 3, w - 4, KH - 6, c);
    IF c = gold THEN c := black ELSIF code < 32 THEN c := cyan ELSE c := white END;
    IF Text1.Len(label) * 18 > w - 8 THEN Text1.Centre(x + w DIV 2, y + KH DIV 2 - 7, label, 2, c)
    ELSE Text1.Centre(x + w DIV 2, y + KH DIV 2 - 11, label, 3, c)
    END;
    IF hitNow & In(x, y, w, KH) THEN got := code END
  END Key;

  PROCEDURE Row(s: ARRAY OF CHAR; x, y: INTEGER);
    VAR i, k: INTEGER; l: ARRAY 2 OF CHAR;
  BEGIN
    i := 0; l[1] := 0X;
    WHILE (i < LEN(s)) & (s[i] # 0X) DO
      k := ORD(s[i]);
      IF (k >= ORD("a")) & (k <= ORD("z")) & (shift OR caps) THEN k := k - 32 END;
      l[0] := CHR(k); Key(k, x + i * 54, y, 54, l, FALSE); INC(i)
    END
  END Row;

  PROCEDURE Take*(VAR seen: INTEGER): INTEGER;   (* the next key after the one counted in seen; -1 = none *)
    VAR n, r: INTEGER;
  BEGIN r := -1; n := Screen.Read(16);
    IF n - seen < 0 THEN seen := n   (* the count started again *)
    ELSIF n # seen THEN
      IF Screen.Read(31) = QSIGN THEN
        IF n - seen > QLEN THEN seen := n - QLEN END;
        INC(seen); r := Screen.Read(QBASE + seen MOD QLEN)
      ELSE seen := n; r := Screen.Read(15)
      END
    END
    RETURN r
  END Take;

  PROCEDURE Held*(seen: INTEGER): INTEGER;   (* Toor7-105: 1 Shift, 2 Ctrl, 4 Alt, as they were when the key that Take gave last was pressed.
      Slot 30 = (number of the last key MOD 64) * 2^24 + three bits for each of the last 8 keys. A key that is read late (a slow frame) used to meet the Ctrl of now, not its own *)
    VAR w, k: INTEGER;
  BEGIN w := Screen.Read(30); k := (w DIV 16777216 - seen) MOD 64;
    IF (Screen.Read(10) = 1145851208) & (k < 8) THEN w := w MOD 16777216; WHILE k > 0 DO w := w DIV 8; DEC(k) END; w := w MOD 8 ELSE w := Screen.Read(5) END
    RETURN w
  END Held;

  PROCEDURE Real*(yes: BOOLEAN); BEGIN real := yes END Real;

  PROCEDURE Escape*; BEGIN esc := TRUE END Escape;   (* Esc, given by the one who reads it for all the screens (CubN58.Hand) *)

  PROCEDURE Height*(): INTEGER;   (* how many rows of the screen the drawn keyboard takes *)
    VAR r: INTEGER;
  BEGIN IF real THEN r := 8 ELSE r := Full END
    RETURN r
  END Height;

  PROCEDURE Reset*;   (* when a program gets the screen: forget keys pressed before *)
  BEGIN hw := Screen.Read(16); shift := FALSE; esc := FALSE
  END Reset;

  PROCEDURE Draw*(top: INTEGER; isDown, hit: BOOLEAN; x, y: INTEGER): INTEGER;
    VAR k, u: INTEGER; r: ARRAY 12 OF CHAR;
  BEGIN
    down := isDown; hitNow := hit; mx := x; my := y; got := 0;
    Graphics1.Rect(0, top - 4, Screen.Width(), Height() + 4, black);
    IF real THEN
    ELSIF sym THEN
      Row("()[]{};:=,", 0, top);
      Row("+-*/<>&~^|", 0, top + KH);
      r := "Q'#_@$%!?"; r[0] := 22X; Row(r, 27, top + 2 * KH);
      Key(SYMK, 0, top + 3 * KH, 81, "abc", FALSE);
      r := ".,B`0123"; r[2] := 5CX; Row(r, 81, top + 3 * KH)
    ELSE
      Row("1234567890", 0, top);
      Row("qwertyuiop", 0, top + KH);
      Row("asdfghjkl", 27, top + 2 * KH);
      IF caps THEN Key(SHIFTK, 0, top + 3 * KH, 81, "CAPS", TRUE)
      ELSE Key(SHIFTK, 0, top + 3 * KH, 81, "SHIFT", shift)
      END;
      Row("zxcvbnm", 81, top + 3 * KH)
    END;
    IF ~real THEN
    Key(8, 459, top + 3 * KH, Screen.Width() - 459, "DEL", FALSE);
    IF sym THEN Key(SYMK, 0, top + 4 * KH, 81, "ABC", TRUE) ELSE Key(SYMK, 0, top + 4 * KH, 81, "SYM", FALSE) END;
    Key(32, 81, top + 4 * KH, 162, "SPACE", FALSE);
    Key(ORD("."), 243, top + 4 * KH, 54, ".", FALSE);
    Key(LEFT, 297, top + 4 * KH, 54, "<<", FALSE);
    Key(RIGHT, 351, top + 4 * KH, 54, ">>", FALSE);
    Key(13, 405, top + 4 * KH, Screen.Width() - 405, "ENTER", FALSE)
    END;
    IF got = SHIFTK THEN
      IF caps THEN caps := FALSE; shift := FALSE ELSIF shift THEN caps := TRUE; shift := FALSE ELSE shift := TRUE END;
      got := 0
    ELSIF got = SYMK THEN sym := ~sym; got := 0
    ELSIF (got >= ORD("A")) & (got <= ORD("Z")) THEN shift := FALSE
    END;
    (* a real keyboard *)
    IF esc THEN esc := FALSE; got := ESC END;
    IF got = 0 THEN u := Take(hw) ELSE u := -1 END;   (* one key per frame; the others wait in the queue *)
    IF u >= 0 THEN
      IF (u = 10) OR (u = 13) OR (u = 1066) THEN got := 13
      ELSIF (u = 8) OR (u = 127) OR (u = 1067) THEN got := 8
      ELSIF u = 1021 THEN got := LEFT
      ELSIF u = 1022 THEN got := RIGHT
      ELSIF u = 1019 THEN got := UP ELSIF u = 1020 THEN got := DOWN ELSIF u = 1092 THEN got := PUP ELSIF u = 1093 THEN got := PDN
      ELSIF u = 1122 THEN got := TOP ELSIF u = 1123 THEN got := END0 ELSIF u = 1112 THEN got := DEL
      ELSIF (u >= 32) & (u < 127) THEN got := u
      END
    END
    RETURN got
  END Draw;

BEGIN
  esc := FALSE; real := FALSE; shift := FALSE; caps := FALSE; sym := FALSE; hw := 0;
  panel := Graphics1.RGB(52, 22, 86); gold := Graphics1.RGB(212, 160, 23); white := Graphics1.RGB(201, 167, 93);
  cyan := Graphics1.RGB(208, 168, 255); black := Graphics1.RGB(10, 4, 20)
END Keys1.
