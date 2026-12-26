MODULE Film2;  (* FILM 2 (26 Dec 2026, Toor7-103; FILM 1: 25 Dec, Toor7-100): the screen of the film player, the same one for Nora (films of the net) and Juno (films of the stick).
     The film fills the screen; the title, the line of the time and the buttons lie over it and go away after three seconds without the mouse or a key.
       Space pauses, left and right 10 seconds, up and down (or + -) the volume, M silence, Home the beginning, Esc closes,
       F fills the whole screen (what is outside is cut), I tells how it goes: the size of the film, how many of its pictures are shown, the processors.
     The screen is drawn when there is something new to see: with nothing over the film, only its new picture (Movie2.Direct).
     Pion & Claude, 25.12.2026 / 26.12.2026 *)

  IMPORT Clock, Mesh8, OllGL6, OllGL7, Desk6, Song1, Synth9, Load1, Movie2, Avc2, Reel1;

  CONST ENTER = 1066; UP = 1019; DOWN = 1020; LEFT = 1021; RIGHT = 1022; HOME = 1122; PGUP = 1092; PGDN = 1093;

  VAR addr: ARRAY 1400 OF CHAR; kept: BOOLEAN; W, H, x0, y0, lx, ly, tTouch, drag, was: INTEGER; on, down, song: BOOLEAN; title: ARRAY 120 OF CHAR; tSkip, skip: INTEGER;
    plain, noWay, info, tools: BOOLEAN; sig, tDrawn: INTEGER;   (* plain: only the film is on the screen; noWay: straight to the kernel does not go here; sig: what stood over the film *)

  PROCEDURE Len(VAR s: ARRAY OF CHAR): INTEGER;
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO INC(i) END
    RETURN i
  END Len;

  PROCEDURE Add(VAR s: ARRAY OF CHAR; t: ARRAY OF CHAR);
    VAR i, k: INTEGER;
  BEGIN k := Len(s); i := 0; WHILE (i < LEN(t)) & (t[i] # 0X) & (k < LEN(s) - 1) DO s[k] := t[i]; INC(k); INC(i) END; s[k] := 0X
  END Add;

  PROCEDURE AddN(VAR s: ARRAY OF CHAR; n: INTEGER);
    VAR d: ARRAY 12 OF CHAR; k, j: INTEGER;
  BEGIN k := 0; IF n < 0 THEN n := 0 END; REPEAT d[k] := CHR(48 + n MOD 10); n := n DIV 10; INC(k) UNTIL n = 0;
    j := Len(s); WHILE (k > 0) & (j < LEN(s) - 1) DO DEC(k); s[j] := d[k]; INC(j) END; s[j] := 0X
  END AddN;

  PROCEDURE AddTime(VAR s: ARRAY OF CHAR; ms: INTEGER);   (* 1:02:03 *)
  BEGIN
    ms := ms DIV 1000; IF ms >= 3600 THEN AddN(s, ms DIV 3600); Add(s, ":"); IF ms DIV 60 MOD 60 < 10 THEN Add(s, "0") END END;
    AddN(s, ms DIV 60 MOD 60); Add(s, ":"); IF ms MOD 60 < 10 THEN Add(s, "0") END; AddN(s, ms MOD 60)
  END AddTime;

  PROCEDURE On*(): BOOLEAN; BEGIN RETURN on END On;

  PROCEDURE Net*(): BOOLEAN; BEGIN RETURN on & (Reel1.kind = Reel1.Net) & (Movie2.state # Movie2.Failed) & (Movie2.state # Movie2.Ended) END Net;   (* it needs the line (Down1) *)

  PROCEDURE Keep;   (* Toor7-101: the film of the net, whole, into FILMS; its name: what is written over it *)
    VAR nm: ARRAY 120 OF CHAR; p: ARRAY 160 OF CHAR; i, k: INTEGER; c: CHAR;
  BEGIN
    IF addr[0] = "h" THEN
      i := 0; k := 0; WHILE (title[i] # 0X) & (k < 80) DO c := title[i]; IF (c >= "a") & (c <= "z") OR (c >= "A") & (c <= "Z") OR (c >= "0") & (c <= "9") OR (c = " ") OR (c = "-") OR (c = "(") OR (c = ")") OR (c = ",") THEN IF (c # " ") OR (k > 0) & (nm[k - 1] # " ") THEN nm[k] := c; INC(k) END END; INC(i) END;
      WHILE (k > 0) & (nm[k - 1] = " ") DO DEC(k) END; nm[k] := 0X;
      i := 0; WHILE (title[i] # 0X) & ~((title[i] = ".") & ((title[i + 1] = "M") OR (title[i + 1] = "m")) & (title[i + 2] # " ")) DO INC(i) END;   (* "V480.MP4 - ...": the page had no name for it *)
      IF (k < 3) OR (title[i] # 0X) THEN Load1.NameOf(addr, nm) ELSE FOR i := 1 TO k - 1 DO IF (nm[i] >= "A") & (nm[i] <= "Z") THEN nm[i] := CHR(ORD(nm[i]) + 32) END END; Add(nm, ".mp4") END;
      Load1.Place(nm, p); IF Load1.Find(p) < 0 THEN Load1.Free(p) END; IF Load1.Add(addr, p) >= 0 THEN kept := TRUE END
    END
  END Keep;

  PROCEDURE Close*;
  BEGIN IF on THEN Movie2.Close; Synth9.Extra(Song1.Sample); on := FALSE END
  END Close;

  PROCEDURE Told*(sec: INTEGER); BEGIN Movie2.Told(sec) END Told;   (* the next film is so long *)

  PROCEDURE Button(x, w, y: INTEGER; s: ARRAY OF CHAR; lit: BOOLEAN);
  BEGIN
    IF lit THEN OllGL6.Round2D(x, y, w, 40, 20, Desk6.Accent()); Desk6.Centre(x + w DIV 2, y + 13, s, 2, Desk6.dark)
    ELSE OllGL6.Round2D(x, y, w, 40, 20, Desk6.surface2); Desk6.Centre(x + w DIV 2, y + 13, s, 2, Desk6.text) END
  END Button;

  PROCEDURE At(a, b, x, w: INTEGER): BOOLEAN; BEGIN RETURN (a >= x) & (a < x + w) & (b >= H - 58) END At;

  PROCEDURE Middle(y: INTEGER; s: ARRAY OF CHAR; c: INTEGER);   (* a line in the middle of the screen, on a dark plate *)
    VAR n: INTEGER;
  BEGIN n := 0; WHILE (n < LEN(s)) & (s[n] # 0X) DO INC(n) END;
    OllGL6.Round2D(W DIV 2 - n * 6 - 24, y - 14, n * 12 + 48, 42, 21, OllGL7.RGBA(20, 12, 34, 190)); Desk6.Centre(W DIV 2, y, s, 2, c)
  END Middle;

  PROCEDURE Where(): INTEGER;   (* the moment that is written: where the film is, or where the hand is *)
    VAR pos, dur, i, bw: INTEGER;
  BEGIN
    dur := Movie2.Dur(); bw := W - 48; pos := Movie2.Pos(); IF skip # 0 THEN pos := was + skip; IF pos < 0 THEN pos := 0 ELSIF pos > dur THEN pos := dur END END;
    IF drag >= 0 THEN i := lx - 24; IF i < 0 THEN i := 0 ELSIF i > bw THEN i := bw END; pos := FLOOR(FLT(dur) * FLT(i) / FLT(bw)) END
    RETURN pos
  END Where;

  PROCEDURE Tell(VAR s: ARRAY OF CHAR);   (* how it goes *)
  BEGIN
    s[0] := 0X; IF Movie2.Pictures() THEN AddN(s, Avc2.cw); Add(s, " x "); AddN(s, Avc2.ch); IF Movie2.want > 0 THEN Add(s, "   "); AddN(s, Movie2.rate); Add(s, " OF "); AddN(s, Movie2.want); Add(s, " A SECOND") END END;
    IF Movie2.dropped > 0 THEN Add(s, "   LEFT OUT "); AddN(s, Movie2.dropped) END; IF Movie2.two THEN Add(s, "   TWO PROCESSORS") END
  END Tell;

  PROCEDURE Draw;   (* the film and what stands over it *)
    VAR lit: BOOLEAN; pos, dur, bw, i, a, bx, k, n: INTEGER; s, t: ARRAY 160 OF CHAR; veil: INTEGER;
  BEGIN
    bw := W - 48; bx := 24; dur := Movie2.Dur(); pos := Where(); tDrawn := Clock.Ms(); plain := FALSE;
    OllGL6.Begin(OllGL6.RGB(0, 0, 0)); veil := OllGL7.RGBA(20, 12, 34, 205);
    Movie2.Show(0, 0, W, H);
    IF Movie2.state = Movie2.Failed THEN Middle(H DIV 2 - 40, "THIS FILM CANNOT BE PLAYED", Desk6.text); Middle(H DIV 2 + 14, Movie2.why, Desk6.muted)
    ELSIF Movie2.state = Movie2.Opening THEN Middle(H DIV 2 - 8, "OPENING THE FILM", Desk6.text)
    ELSIF Movie2.waiting & (Movie2.state = Movie2.Plays) THEN
      s := ""; IF (Reel1.kind = Reel1.Net) & Movie2.lacks THEN Add(s, "COMING FROM THE NET"); IF Reel1.speed > 0 THEN Add(s, "  "); AddN(s, Reel1.speed); Add(s, " KB/S") END ELSE Add(s, "ONE MOMENT") END; Middle(H DIV 2 - 8, s, Desk6.text)
    ELSIF Movie2.state = Movie2.Ended THEN Middle(H DIV 2 - 8, "THE END", Desk6.text)
    ELSIF ~Movie2.Pictures() THEN Middle(H DIV 2 - 8, "ONLY SOUND", Desk6.muted)
    END;
    IF tools THEN
      OllGL6.Rect2D(0, 0, W, 52, veil); Tell(t); n := Len(t); IF n * 12 > W - 300 THEN n := 0 END;
      s := ""; Add(s, title); k := (W - 90 - n * 12) DIV 12; IF Len(s) > k THEN s[k] := 0X END; OllGL6.Text2D(24, 20, s, 2, Desk6.text); IF n > 0 THEN OllGL6.Text2D(W - 24 - n * 12, 20, t, 2, Desk6.muted) END;
      IF Movie2.note[0] # 0X THEN Middle(74, Movie2.note, Desk6.Accent()) END;
      OllGL6.Rect2D(0, H - 112, W, 112, veil);
      OllGL6.Round2D(bx, H - 86, bw, 8, 4, Desk6.surface2);
      IF dur > 0 THEN
        a := FLOOR(FLT(bw) * FLT(pos) / FLT(dur)); IF a > bw THEN a := bw END;
        IF Reel1.kind = Reel1.Net THEN i := FLOOR(FLT(bw) * FLT(pos + Movie2.Ahead()) / FLT(dur)); IF i > bw THEN i := bw END; IF i > a THEN OllGL6.Round2D(bx, H - 86, i, 8, 4, Desk6.muted) END END;
        OllGL6.Round2D(bx, H - 86, a + 4, 8, 4, Desk6.Accent()); OllGL6.Circle2D(bx + a, H - 82, 10, Desk6.text)
      END;
      IF (W >= 1000) & (addr[0] = "h") THEN IF kept THEN Button(W - 516, 126, H - 56, "KEPT", TRUE) ELSE Button(W - 516, 126, H - 56, "SAVE IT", FALSE) END END;
      IF (W >= 1200) & Movie2.Pictures() THEN Button(W - 618, 90, H - 56, "FILL", Movie2.fill) END;
      IF Movie2.state = Movie2.Failed THEN Button(W - 150, 126, H - 56, "CLOSE", FALSE)
      ELSE
      lit := Movie2.state = Movie2.Plays;
      IF lit THEN Button(24, 130, H - 56, "PAUSE", TRUE) ELSE Button(24, 130, H - 56, "PLAY", TRUE) END; Button(166, 90, H - 56, "-10 S", FALSE); Button(264, 90, H - 56, "+10 S", FALSE);
      s := ""; AddTime(s, pos); IF dur > 0 THEN Add(s, " / "); AddTime(s, dur) END; OllGL6.Text2D(376, H - 43, s, 2, Desk6.text);
      IF W >= 900 THEN
        Button(W - 372, 52, H - 56, "-", FALSE); Button(W - 214, 52, H - 56, "+", FALSE); s := "VOL "; AddN(s, Movie2.volume); Desk6.Centre(W - 267, H - 43, s, 2, Desk6.muted)
      END;
      Button(W - 150, 126, H - 56, "CLOSE", FALSE)
      END
    END;
    IF info & ~tools THEN Tell(t); OllGL6.Rect2D(0, 0, W, 40, veil); OllGL6.Text2D(24, 14, t, 2, Desk6.text) END;
    IF info THEN
      s := "READING "; AddN(s, Movie2.Reading()); Add(s, " MS A PICTURE   READY "); AddN(s, Movie2.Spare()); Add(s, "   WAITING "); AddN(s, Avc2.Behind());
      IF Reel1.kind = Reel1.Net THEN Add(s, "   NET "); AddN(s, Reel1.speed); Add(s, " KB/S") END; IF Movie2.fell THEN Add(s, "   THE SECOND PROCESSOR FELL (F1 TELLS WHERE)") END;
      k := 40; IF tools THEN k := 52 END; OllGL6.Rect2D(0, k, W, 32, veil); OllGL6.Text2D(24, k + 8, s, 2, Desk6.muted)
    END;
    OllGL6.Show
  END Draw;

  PROCEDURE Again;   (* a new picture of the film, while Movie2 is at work *)
  BEGIN IF plain THEN IF ~Movie2.Direct(W, H, FALSE) THEN plain := FALSE; noWay := TRUE; Draw END ELSE Draw END
  END Again;

  PROCEDURE Open*(name, words: ARRAY OF CHAR);   (* an address of the net or a file of the stick; what is written over it *)
    VAR i: INTEGER;
  BEGIN
    Close; Song1.Pause; i := 0; WHILE (i < LEN(words)) & (i < LEN(title) - 1) & (words[i] # 0X) DO title[i] := words[i]; INC(i) END; title[i] := 0X; kept := FALSE; i := 0; WHILE (i < LEN(name)) & (i < LEN(addr) - 1) & (name[i] # 0X) DO addr[i] := name[i]; INC(i) END; addr[i] := 0X;
    Movie2.Open(name); on := TRUE; down := TRUE; drag := -1; tTouch := Clock.Ms(); skip := 0; tSkip := 0; x0 := -1; y0 := -1; lx := -1; ly := -1; plain := FALSE; noWay := FALSE; info := FALSE; tools := TRUE; sig := 0; Movie2.SetFill(FALSE); Movie2.SetAgain(Again)
  END Open;

  PROCEDURE Toggle;
  BEGIN IF Movie2.state = Movie2.Plays THEN Movie2.Pause ELSE Movie2.Play END
  END Toggle;

  PROCEDURE Hop(ms: INTEGER);   (* the hops pressed one after the other are done together *)
  BEGIN IF skip = 0 THEN was := Movie2.Pos() END; skip := skip + ms; tSkip := Clock.Ms()
  END Hop;

  PROCEDURE Key*(k: INTEGER): BOOLEAN;   (* FALSE: not a key of the player *)
    VAR r: BOOLEAN;
  BEGIN
    r := on;
    IF r THEN
      tTouch := Clock.Ms();
      IF (k = 32) OR (k = ENTER) OR (k = ORD("k")) THEN Toggle
      ELSIF k = LEFT THEN Hop(-10000) ELSIF k = RIGHT THEN Hop(10000) ELSIF k = PGDN THEN Hop(60000) ELSIF k = PGUP THEN Hop(-60000)
      ELSIF (k = UP) OR (k = ORD("+")) OR (k = ORD("=")) THEN Movie2.SetVolume(Movie2.volume + 5) ELSIF (k = DOWN) OR (k = ORD("-")) THEN Movie2.SetVolume(Movie2.volume - 5)
      ELSIF (k = ORD("m")) OR (k = ORD("M")) THEN IF Movie2.volume > 0 THEN Movie2.SetVolume(0) ELSE Movie2.SetVolume(100) END
      ELSIF k = HOME THEN Movie2.Seek(0)
      ELSIF (k = ORD("f")) OR (k = ORD("F")) THEN Movie2.SetFill(~Movie2.fill); plain := FALSE
      ELSIF (k = ORD("i")) OR (k = ORD("I")) THEN info := ~info
      ELSE r := FALSE
      END
    END
    RETURN r
  END Key;

  PROCEDURE Frame*(isDown: BOOLEAN; x, y, w, h: INTEGER): BOOLEAN;   (* one frame; TRUE: it was closed *)
    VAR closed: BOOLEAN; dur, bw, i, bx: INTEGER;
  BEGIN
    W := w; H := h; closed := FALSE; bw := W - 48; bx := 24;
    IF (ABS(x - lx) > 2) OR (ABS(y - ly) > 2) OR isDown THEN IF lx >= 0 THEN tTouch := Clock.Ms() END; lx := x; ly := y END;
    dur := Movie2.Dur();
    tools := (Movie2.state # Movie2.Plays) OR (Clock.Ms() - tTouch < 3000) OR ~Movie2.Pictures();
    (* the finger, the mouse *)
    IF isDown & ~down THEN down := TRUE; x0 := x; y0 := y; IF tools & (y >= H - 104) & (y < H - 60) & (dur > 0) THEN drag := 0 ELSE drag := -1 END
    ELSIF ~isDown & down THEN
      down := FALSE;
      IF drag >= 0 THEN i := x - bx; IF i < 0 THEN i := 0 ELSIF i > bw THEN i := bw END; Movie2.Seek(FLOOR(FLT(dur) * FLT(i) / FLT(bw))); drag := -1
      ELSIF x0 >= 0 THEN
        IF tools & (y0 >= H - 60) THEN
          IF At(x0, y0, 24, 130) THEN Toggle ELSIF At(x0, y0, 166, 90) THEN Hop(-10000) ELSIF At(x0, y0, 264, 90) THEN Hop(10000)
          ELSIF At(x0, y0, W - 150, 126) THEN closed := TRUE
          ELSIF (W >= 1000) & (addr[0] = "h") & ~kept & At(x0, y0, W - 516, 126) THEN Keep
          ELSIF (W >= 1200) & At(x0, y0, W - 618, 90) THEN Movie2.SetFill(~Movie2.fill)
          ELSIF At(x0, y0, W - 214, 52) THEN Movie2.SetVolume(Movie2.volume + 10) ELSIF At(x0, y0, W - 372, 52) THEN Movie2.SetVolume(Movie2.volume - 10) END
        ELSIF Movie2.state = Movie2.Failed THEN closed := TRUE
        ELSE Toggle
        END
      END
    END;
    IF (skip # 0) & (Clock.Ms() - tSkip > 350) THEN Movie2.Seek(was + skip); skip := 0 END;
    IF closed THEN Close
    ELSE
      Movie2.Work;
      IF (Movie2.state = Movie2.Plays) & ~Movie2.waiting & ~tools & ~info & ~noWay & Movie2.Pictures() & Movie2.Seen() THEN   (* only the film *)
        IF ~plain THEN IF Movie2.Direct(W, H, TRUE) THEN plain := TRUE ELSE noWay := TRUE; Draw END ELSIF Movie2.fresh THEN Again ELSE Mesh8.Ring END
      ELSE   (* with something over it: when that changes, or the film *)
        i := Where() DIV 1000 * 16 + Movie2.state; IF Movie2.waiting THEN i := i + 8 END; i := i * 31 + lx * 7 + ly * 1366 + Movie2.volume + Reel1.speed;
        IF plain OR Movie2.fresh OR (i # sig) OR (Clock.Ms() - tDrawn > 300) THEN sig := i; Draw ELSE Mesh8.Ring END
      END
    END
    RETURN closed
  END Frame;

BEGIN plain := FALSE; noWay := FALSE; info := FALSE; tools := TRUE; sig := 0; tDrawn := 0; kept := FALSE; addr[0] := 0X; on := FALSE; down := FALSE; song := FALSE; title[0] := 0X; drag := -1; skip := 0; W := 1; H := 1
END Film2.
