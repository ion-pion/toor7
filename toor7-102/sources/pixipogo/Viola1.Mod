MODULE Viola1;  (* VIOLA 1 (25 Dec 2026, Toor7-101): the fairy of ILYRIUM. Pion: "I have not seen Ilyrium at the fairies". In Twelfth Night Viola is washed
     ashore in Illyria and goes about there in disguise: whoever does not know the key sees only the disguise.
     FILES: a file of the stick is locked with a password (Ily1: ILYRIUM inside, ChaCha20-Poly1305 around it) and opened again.
     WORDS: a text through ILYRIUM v1 alone, the same bytes as the page ilyrium_v1.html and as ILYRIUM.ELF: the key (6 cubes / the trajectory) and
     the message in hexadecimal: 16 bytes IV, 8 bytes salt, the text.
     Pion & Claude, 25.12.2026 *)

  IMPORT Clock, Mesh8, OllGL6, Desk6, Pick1, Ilyrium2, Ily1;

  CONST TOP = 116; NT = 400;

  VAR W, H, LW, tab, on, tSure: INTEGER; sure: BOOLEAN; pw, pw2: ARRAY 64 OF CHAR; src, asked: ARRAY 160 OF CHAR;
    keyLine: ARRAY 100 OF CHAR; k: Ilyrium2.Key; word: ARRAY NT + 1 OF CHAR; hex: ARRAY 2 * NT + 60 OF CHAR; plain: ARRAY NT + 1 OF CHAR; told: ARRAY 80 OF CHAR; locks: BOOLEAN;

  (* ---------- the key of WORDS ---------- *)

  PROCEDURE NewKey;
    VAR r: ARRAY 64 OF CHAR; i: INTEGER;
  BEGIN
    Mesh8.Dice(r); k.axis[0] := "X"; k.steps[0] := 0;
    FOR i := 1 TO 6 DO k.axis[i] := CHR(ORD("X") + ORD(r[i]) MOD 256 MOD 3); k.steps[i] := 1 + ORD(r[i + 8]) MOD 256 MOD 6 END;
    FOR i := 0 TO 23 DO r[i] := r[i + 24] END; Ilyrium2.Trajectory(k, 11, r)
  END NewKey;

  PROCEDURE KeyText(VAR s: ARRAY OF CHAR);   (* X1 Z4 ... / 333 412 ... *)
    VAR i: INTEGER; t: ARRAY 5 OF CHAR;
  BEGIN s[0] := 0X;
    FOR i := 1 TO 6 DO t[0] := k.axis[i]; t[1] := CHR(48 + k.steps[i]); t[2] := " "; t[3] := 0X; Pick1.Add(s, t) END; Pick1.Add(s, "/");
    FOR i := 0 TO k.n - 1 DO t[0] := " "; t[1] := CHR(48 + k.px[i]); t[2] := CHR(48 + k.py[i]); t[3] := CHR(48 + k.pz[i]); t[4] := 0X; Pick1.Add(s, t) END
  END KeyText;

  PROCEDURE ReadKey(line: ARRAY OF CHAR): BOOLEAN;   (* also as in a .KEY file: 0,4,1 3,6,4 *)
    VAR i, j, a, b, c: INTEGER; s: ARRAY 104 OF CHAR; ok: BOOLEAN; q: Ilyrium2.Key;
  BEGIN
    i := 0; j := 0; WHILE (j < 100) & (line[j] # 0X) DO IF line[j] # "," THEN s[i] := line[j]; INC(i) END; INC(j) END; s[i] := 0X; s[i + 1] := 0X; s[i + 2] := 0X;
    i := 0; ok := TRUE; q.axis[0] := "X"; q.steps[0] := 0; q.n := 0;
    FOR j := 1 TO 6 DO WHILE s[i] = " " DO INC(i) END;
      IF (s[i] >= "x") & (s[i] <= "z") THEN q.axis[j] := CHR(ORD(s[i]) - 32) ELSE q.axis[j] := s[i] END;
      IF (q.axis[j] < "X") OR (q.axis[j] > "Z") OR (s[i + 1] < "0") OR (s[i + 1] > "6") THEN ok := FALSE; q.axis[j] := "X" ELSE q.steps[j] := ORD(s[i + 1]) - 48; i := i + 2 END
    END;
    WHILE (s[i] = " ") OR (s[i] = "/") DO INC(i) END;
    WHILE ok & (s[i] >= "0") & (s[i] <= "6") & (q.n < 13) DO
      a := ORD(s[i]) - 48; b := ORD(s[i + 1]) - 48; IF (b < 0) OR (b > 6) THEN ok := FALSE; b := 0; c := 0 ELSE c := ORD(s[i + 2]) - 48; IF (c < 0) OR (c > 6) THEN ok := FALSE; c := 0 END END;
      q.px[q.n] := a; q.py[q.n] := b; q.pz[q.n] := c; INC(q.n); IF ok THEN i := i + 3 END; WHILE (s[i] = " ") OR (s[i] = ",") DO INC(i) END
    END;
    ok := ok & (s[i] = 0X) & (q.n >= 5); IF ok THEN k := q END
    RETURN ok
  END ReadKey;

  PROCEDURE Hex(v: INTEGER): CHAR; BEGIN IF v < 10 THEN v := v + 48 ELSE v := v + 87 END RETURN CHR(v) END Hex;
  PROCEDURE Val(c: CHAR): INTEGER;
    VAR v: INTEGER;
  BEGIN v := -1; IF (c >= "0") & (c <= "9") THEN v := ORD(c) - 48 ELSIF (c >= "a") & (c <= "f") THEN v := ORD(c) - 87 ELSIF (c >= "A") & (c <= "F") THEN v := ORD(c) - 55 END RETURN v
  END Val;

  PROCEDURE LockWords;
    VAR r: ARRAY 64 OF CHAR; iv: ARRAY 16 OF CHAR; salt: ARRAY 8 OF CHAR; d: ARRAY NT + 1 OF CHAR; i, n, o: INTEGER;

    PROCEDURE Out(VAR b: ARRAY OF CHAR; n: INTEGER; VAR t: ARRAY OF CHAR; VAR o: INTEGER);
      VAR i: INTEGER;
    BEGIN FOR i := 0 TO n - 1 DO t[o] := Hex(ORD(b[i]) MOD 256 DIV 16); t[o + 1] := Hex(ORD(b[i]) MOD 16); o := o + 2 END
    END Out;

  BEGIN
    n := Pick1.Len(word); IF n > 0 THEN
      Mesh8.Dice(r); FOR i := 0 TO 15 DO iv[i] := r[i] END; FOR i := 0 TO 7 DO salt[i] := r[16 + i] END; FOR i := 0 TO n - 1 DO d[i] := word[i] END;
      Ilyrium2.Encrypt(k, iv, salt, d, n); o := 0; Out(iv, 16, hex, o); Out(salt, 8, hex, o); Out(d, n, hex, o); hex[o] := 0X; plain[0] := 0X; told := "LOCKED"
    END
  END LockWords;

  PROCEDURE OpenWords;
    VAR iv: ARRAY 16 OF CHAR; salt: ARRAY 8 OF CHAR; i, n, a, b: INTEGER; ok: BOOLEAN; c: CHAR;
  BEGIN
    i := 0; n := 0; ok := TRUE;
    WHILE ok & (hex[i] # 0X) DO
      IF (hex[i] = " ") OR (hex[i] = ":") THEN INC(i)
      ELSE a := Val(hex[i]); b := Val(hex[i + 1]); ok := (a >= 0) & (b >= 0) & (n < NT + 24);
        IF ok THEN c := CHR(a * 16 + b); IF n < 16 THEN iv[n] := c ELSIF n < 24 THEN salt[n - 16] := c ELSE plain[n - 24] := c END; INC(n); i := i + 2 END
      END
    END;
    n := n - 24;
    IF ok & (n > 0) THEN Ilyrium2.Decrypt(k, iv, salt, plain, n); plain[n] := 0X; FOR i := 0 TO n - 1 DO IF plain[i] < " " THEN plain[i] := "." END END; told := "OPENED. IF IT CANNOT BE READ, THE KEY WAS ANOTHER ONE"
    ELSE plain[0] := 0X; told := "THIS IS NOT A MESSAGE OF ILYRIUM (HEXADECIMAL)" END
  END OpenWords;

  PROCEDURE Act(lock: BOOLEAN);
  BEGIN IF ~ReadKey(keyLine) THEN told := "THE KEY IS NOT RIGHT: LIKE X3 Y1 Z5 X1 Y6 Z2 / 041 364 520 113 602"; plain[0] := 0X ELSIF lock THEN LockWords ELSE OpenWords END
  END Act;

  (* ---------- FILES ---------- *)

  PROCEDURE Locked(): BOOLEAN; BEGIN RETURN Pick1.Ends(src, ".ily") END Locked;

  PROCEDURE Choose;   (* the file under the bar *)
    VAR p: ARRAY 160 OF CHAR;
  BEGIN
    IF (Pick1.n > 0) & (Pick1.size[Pick1.sel] >= 0) THEN Pick1.Path(Pick1.sel, p) ELSE p[0] := 0X END;
    IF ~Pick1.Same(p, src) THEN Pick1.Copy(p, src); pw[0] := 0X; pw2[0] := 0X; on := 0; sure := FALSE; IF Ily1.state > 2 THEN Ily1.Forget END END
  END Choose;

  PROCEDURE Take*(p: ARRAY OF CHAR); BEGIN Pick1.Copy(p, asked); tab := 0 END Take;   (* Down1: this file, when the screen opens *)

  PROCEDURE Ready(): BOOLEAN; BEGIN RETURN (src[0] # 0X) & (Ily1.state # 1) & (Ily1.state # 2) & (pw[0] # 0X) & (Locked() OR Pick1.Same(pw, pw2)) END Ready;

  PROCEDURE Go;
    VAR p: ARRAY 164 OF CHAR;
  BEGIN
    IF Ready() THEN sure := FALSE;
      IF Locked() THEN locks := FALSE; Pick1.Folder(src, p); Ily1.Unlock(src, p, pw) ELSE locks := TRUE; Pick1.Copy(src, p); Pick1.Add(p, ".ily"); Ily1.Lock(src, p, pw) END;
      Pick1.Copy(src, asked); pw[0] := 0X; pw2[0] := 0X; on := 0
    END
  END Go;

  PROCEDURE Tick*;   (* in every frame, on every screen: a lock being made goes on *)
    VAR was: INTEGER; s, t: ARRAY 170 OF CHAR;
  BEGIN
    was := Ily1.state;
    IF (was = 1) OR (was = 2) THEN Ily1.Step(9);
      IF Ily1.state > 2 THEN
        IF Ily1.state = Ily1.Done THEN Pick1.Base(Ily1.result, s); t := "VIOLA MADE "; Pick1.Add(t, s) ELSE t := "VIOLA: "; Pick1.Add(t, Ily1.why) END; IF Pick1.Len(t) > 56 THEN t[56] := 0X END; Desk6.Say(t);
        IF Pick1.dir[0] = "/" THEN Pick1.Again END
      END
    END
  END Tick;

  PROCEDURE Lines(x, y, w: INTEGER; VAR s: ARRAY OF CHAR; wd, c, most: INTEGER): INTEGER;   (* a long text in lines; where it ended *)
    VAR i, j, m: INTEGER; t: ARRAY 160 OF CHAR;
  BEGIN i := 0; m := w DIV wd; IF m > 150 THEN m := 150 END;
    WHILE (s[i] # 0X) & (most > 0) DO j := 0; WHILE (s[i] # 0X) & (j < m) DO t[j] := s[i]; INC(i); INC(j) END; t[j] := 0X; OllGL6.Raw2D(x, y, t, wd, c); y := y + wd * 2 + 6; DEC(most) END
    RETURN y
  END Lines;

  PROCEDURE FilesFrame;
    VAR x, w, y, y2, p, l: INTEGER; s, nm: ARRAY 200 OF CHAR;
  BEGIN
    IF Pick1.Files(24, TOP + 62, LW - 40, H - 92 - TOP - 62, FALSE) > 0 THEN END; Choose;
    OllGL6.Rect2D(0, H - 92, W, 30, Desk6.bg); OllGL6.Rect2D(0, 100, LW, TOP - 44, Desk6.bg);
    x := LW + 8; w := W - LW - 32; y := TOP; OllGL6.Round2D(x, y, w, H - 92 - TOP, 16, Desk6.surface); x := x + 24; w := w - 48;
    IF (Ily1.state = 1) OR (Ily1.state = 2) THEN
      Pick1.Base(asked, nm); Pick1.Name2D(x, y + 30, nm, 13, w DIV 13, Desk6.text); p := Ily1.Percent();
      IF Ily1.Making() THEN s := "THE PASSWORD BECOMES A KEY: 262144 ROUNDS" ELSE IF locks THEN s := "IT IS BEING LOCKED: " ELSE s := "IT IS BEING OPENED: " END; Pick1.AddN(s, p); Pick1.Add(s, " %") END;
      OllGL6.Write2D(x, y + 70, s, 11, Desk6.muted); IF Ily1.Making() THEN p := -1 END; Pick1.Bar(x, y + 100, w, p); IF Pick1.Button(x, y + 134, 160, "STOP", 0) THEN Ily1.Stop END;
      OllGL6.Write2D(x, y + 204, "YOU CAN GO TO ANOTHER FAIRY, IT GOES ON", 10, Desk6.muted)
    ELSE
      IF Ily1.state = Ily1.Done THEN
        Pick1.Base(Ily1.result, nm); OllGL6.Write2D(x, y + 24, "MADE:", 10, Desk6.muted); Pick1.Name2D(x + 60, y + 23, nm, 12, (w - 60) DIV 12, Desk6.green);
        IF locks & (Mesh8.Info(asked) >= 0) THEN
          OllGL6.Write2D(x, y + 52, "THE OPEN FILE IS STILL THERE TOO", 10, Desk6.muted);
          IF sure THEN IF Pick1.Button(x + w - 250, y + 40, 250, "SURE? IT CANNOT COME BACK", 1) THEN sure := FALSE; IF Mesh8.Delete(asked) THEN Pick1.Again; Desk6.Say("THE OPEN ONE IS GONE") END ELSIF Clock.Ms() - tSure > 4000 THEN sure := FALSE END
          ELSIF Pick1.Button(x + w - 250, y + 40, 250, "TAKE IT AWAY", 0) THEN sure := TRUE; tSure := Clock.Ms() END
        END; y := y + 90
      ELSIF Ily1.state = Ily1.Failed THEN y := Pick1.Para(x, y + 24, w, Ily1.why, 10, Desk6.red) END;
      IF src[0] = 0X THEN
        OllGL6.Write2D(x, y + 40, "CHOOSE A FILE AT THE LEFT", 13, Desk6.text); y2 := Pick1.Para(x, y + 76, w, "ANY FILE CAN BE LOCKED WITH A PASSWORD: NAME.ILY COMES BESIDE IT, AND CAN BE OPENED AGAIN HERE.", 10, Desk6.muted)
      ELSE
        Pick1.Base(src, nm); Pick1.Name2D(x, y + 26, nm, 13, w DIV 13, Desk6.text); s[0] := 0X; Pick1.AddSize(s, Pick1.size[Pick1.sel]); IF Locked() THEN Pick1.Add(s, " . LOCKED") END; OllGL6.Write2D(x, y + 54, s, 10, Desk6.muted);
        IF Pick1.Field(x, y + 108, w, "PASSWORD", pw, on = 0, TRUE) THEN on := 0 END;
        IF ~Locked() THEN IF Pick1.Field(x, y + 190, w, "THE SAME PASSWORD AGAIN", pw2, on = 1, TRUE) THEN on := 1 END; y := y + 82 END;
        IF Ready() THEN l := 1 ELSE l := 2 END; IF Locked() THEN s := "OPEN IT" ELSE s := "LOCK IT" END; IF Pick1.Button(x, y + 176, 220, s, l) THEN Go END;
        IF ~Locked() & (pw2[0] # 0X) & ~Pick1.Same(pw, pw2) THEN OllGL6.Write2D(x + 240, y + 193, "THE TWO ARE NOT THE SAME YET", 10, Desk6.muted) ELSIF (pw[0] # 0X) & (Pick1.Len(pw) < 10) & ~Locked() THEN OllGL6.Write2D(x + 240, y + 193, "SHORT: EASY TO GUESS", 10, Desk6.muted) END
      END;
      y2 := Pick1.Para(x, H - 200, w, "A FORGOTTEN PASSWORD CANNOT BE FOUND AGAIN, NOT EVEN HERE. INSIDE IS ILYRIUM, AN EXPERIMENT THAT NOBODY HAS TESTED IN EARNEST; WHAT KEEPS THE FILE CLOSED IS CHACHA20 WITH POLY1305 AROUND IT.", 9, Desk6.muted)
    END
  END FilesFrame;

  PROCEDURE WordsFrame;
    VAR x, w, y, y2: INTEGER;
  BEGIN
    x := 40; w := W - 80; y := TOP + 92;
    IF Pick1.Field(x, y, w - 200, "THE KEY: SIX CUBES (AXIS, STEPS) / THE TRAJECTORY IN 7 X 7 X 7. BOTH OF YOU NEED THE SAME ONE", keyLine, on = 2, FALSE) THEN on := 2 END;
    IF Pick1.Button(x + w - 184, y, 184, "NEW KEY", 0) THEN NewKey; KeyText(keyLine); told := "A NEW KEY. WRITE IT DOWN: IT IS NOT KEPT" END;
    y := y + 86; IF Pick1.Field(x, y, w - 200, "THE WORDS", word, on = 0, FALSE) THEN on := 0 END; IF Pick1.Button(x + w - 184, y, 184, "LOCK", 1) THEN Act(TRUE) END;
    y := y + 86; IF Pick1.Field(x, y, w - 200, "THE MESSAGE, AS IT TRAVELS", hex, on = 1, FALSE) THEN on := 1 END; IF Pick1.Button(x + w - 184, y, 184, "OPEN", 1) THEN Act(FALSE) END;
    y := y + 66; OllGL6.Write2D(x, y, told, 11, Desk6.green); y := y + 30;
    IF plain[0] # 0X THEN y2 := Lines(x, y, w, plain, 14, Desk6.text, 4) ELSIF hex[0] # 0X THEN y2 := Lines(x, y, w, hex, 11, Desk6.text, 6) END;
    y2 := Pick1.Para(x, H - 156, w, "ILYRIUM V1 ALONE, THE SAME AS THE PAGE ILYRIUM_V1.HTML. AT MOST 2^58 KEYS, NO PROOF THAT NOTHING WAS CHANGED: FOR PLAY AND STUDY, NOT FOR SECRETS.", 9, Desk6.muted)
  END WordsFrame;

  PROCEDURE Frame*(isDown: BOOLEAN; x, y: INTEGER): INTEGER;   (* -1 HOME *)
    VAR r, a: INTEGER;
  BEGIN
    r := 0; Pick1.Hand(isDown, x, y); IF Pick1.Home() THEN r := -1 END;
    OllGL6.Begin(Desk6.bg); a := tab; IF tab = 0 THEN FilesFrame ELSE WordsFrame END;
    IF Pick1.Button(24, TOP - 6, 150, "FILES", 1 - tab) THEN tab := 0; on := 0 END; IF Pick1.Button(186, TOP - 6, 150, "WORDS", tab) THEN tab := 1; on := 0 END;
    IF tab = 0 THEN IF Pick1.dir[0] = 0X THEN OllGL6.Write2D(356, TOP + 10, "THE STICK", 10, Desk6.muted) ELSE Pick1.Name2D(356, TOP + 10, Pick1.dir, 10, (LW - 380) DIV 10, Desk6.muted) END END;
    Desk6.Header("VIOLA", "ILYRIUM . FILES AND WORDS UNDER A KEY"); Desk6.Bottom;
    IF a = 0 THEN Desk6.Hints("UP DOWN CHOOSE A FILE", "TAB: NEXT LINE   ENTER: GO") ELSE Desk6.Hints("TAB: THE OTHER LINE", "ENTER: GO") END; Desk6.Toast(H - 150); OllGL6.Show
    RETURN r
  END Frame;

  PROCEDURE Key*(q: INTEGER): BOOLEAN;   (* FALSE: not a key of hers *)
    VAR r, u: BOOLEAN;
  BEGIN r := TRUE;
    IF tab = 1 THEN
      IF q = 9 THEN on := (on + 1) MOD 3
      ELSIF q = Pick1.ENTER THEN Act(on # 1)
      ELSIF on = 0 THEN r := Pick1.Type(word, q) ELSIF on = 1 THEN r := Pick1.Type(hex, q) ELSE r := Pick1.Type(keyLine, q) END
    ELSIF (q = 9) & (src[0] # 0X) & ~Locked() THEN on := 1 - on
    ELSIF (q >= 32) & (q < 127) OR (q = Pick1.BACK) OR (q = 8) OR (q = Pick1.DEL) THEN   (* a letter: the password; with no file chosen, the list *)
      u := (src[0] # 0X) & (Ily1.state # 1) & (Ily1.state # 2); IF u & (on = 1) & ~Locked() THEN u := Pick1.Type(pw2, q) ELSIF u THEN IF (pw[0] = 0X) & (q = Pick1.BACK) THEN u := FALSE ELSE u := Pick1.Type(pw, q) END END;
      IF ~u THEN r := Pick1.Key(q, FALSE) > 0 END
    ELSIF (q = Pick1.ENTER) & (src[0] # 0X) THEN IF Ready() THEN Go ELSIF (pw[0] # 0X) & ~Locked() THEN on := 1 - on ELSE on := 0 END
    ELSE r := Pick1.Key(q, FALSE) > 0 END
    RETURN r
  END Key;

  PROCEDURE Enter*;
    VAR d: ARRAY 160 OF CHAR; s: ARRAY 110 OF CHAR;
  BEGIN
    Pick1.Enter; IF keyLine[0] = 0X THEN NewKey; KeyText(keyLine) END;
    IF asked[0] # 0X THEN Pick1.Folder(asked, d); Pick1.Show(d); Pick1.Base(asked, s); Pick1.Stand(s) ELSE Pick1.Show(Pick1.dir) END; src[0] := 0X; pw[0] := 0X; pw2[0] := 0X; on := 0; sure := FALSE; Choose
  END Enter;

  PROCEDURE Leave*;
    VAR i: INTEGER;
  BEGIN FOR i := 0 TO LEN(pw) - 1 DO pw[i] := 0X; pw2[i] := 0X END END Leave;   (* a password is not left on the screen *)

  PROCEDURE Start*(w, h: INTEGER); BEGIN W := w; H := h; LW := w DIV 2 END Start;

BEGIN
  W := 1; H := 1; LW := 1; tab := 0; on := 0; sure := FALSE; tSure := 0; pw[0] := 0X; pw2[0] := 0X; src[0] := 0X; asked[0] := 0X; keyLine[0] := 0X; word[0] := 0X; hex[0] := 0X; plain[0] := 0X; told[0] := 0X; locks := FALSE
END Viola1.
