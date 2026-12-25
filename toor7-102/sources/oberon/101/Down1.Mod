MODULE Down1;  (* DOWN 1 (25 Dec 2026, Toor7-101): the screen of the downloads. Pion: "we need download too".
     Autolycus, in The Winter's Tale, is "a snapper-up of unconsidered trifles".
     Load1 brings the files; here one sees them: how far each one is, how fast, how long still; STOP, GO ON, OPEN, REMOVE. The arrow in Nora's bar
     opens it, and the row DOWNLOADS in the Court. Open sends a file to the one who knows it: PHILOMEL, JUNO, IRIS, PEASEBLOSSOM, VIOLA, PORTIA, and
     a new Toor7 (.pxp) to TITANIA's update. Tick, in every frame on every screen, lets the work of all of them go on.
     Pion & Claude, 25.12.2026 *)

  IMPORT Clock, Load1, Pick1, OllGL6, Desk6, Fairies6, Film1, Host5, Renew1, Viola1, Portia1;

  CONST TOP = 116; ROW = 92;

  VAR W, H, sel, scroll, seen, tWay, tStarted: INTEGER; here, begun: BOOLEAN; sure: INTEGER; tSure: INTEGER; pic: ARRAY 160 OF CHAR;

  PROCEDURE Open*(p: ARRAY OF CHAR): INTEGER;   (* the file goes to its fairy; the answer: the action that opens her screen, 0 = nobody knows it *)
    VAR r, k: INTEGER; q: ARRAY 160 OF CHAR;
  BEGIN
    r := 0; Pick1.Copy(p, q);
    IF Pick1.Ends(q, ".pxp") THEN Renew1.Local(q); r := 26 ELSIF Pick1.Ends(q, ".z7c") THEN Portia1.Take(q); r := 24 ELSIF Pick1.Ends(q, ".ily") THEN Viola1.Take(q); r := 23
    ELSE
      k := Fairies6.KindOf(q);
      IF k = Fairies6.Music THEN Fairies6.PlaySong(q); r := 16 ELSIF k = Fairies6.Films THEN Fairies6.WantFilm(q); r := 18 ELSIF k = Fairies6.Books THEN Fairies6.OpenBook(q); r := 17
      ELSIF k = Fairies6.Pictures THEN Pick1.Copy(q, pic); r := 14
      ELSE Desk6.Say("NO FAIRY OPENS THIS KIND OF FILE") END
    END
    RETURN r
  END Open;

  PROCEDURE Opened*; BEGIN IF pic[0] # 0X THEN Fairies6.ShowPicture(pic); pic[0] := 0X END END Opened;   (* the screen of IRIS is open now: the picture *)

  PROCEDURE Tick*;   (* in every frame, on every screen *)
    VAR ms, i: INTEGER; s, t: ARRAY 200 OF CHAR;
  BEGIN
    IF ~Host5.Hosted() THEN
      IF ~begun THEN IF Clock.Ms() - tStarted > 1500 THEN begun := TRUE; Load1.Start END
      ELSE
        ms := 4; IF here THEN ms := 10 END;
        IF Film1.Net() THEN Load1.Hold; IF Clock.Ms() - tWay > 400 THEN tWay := Clock.Ms(); Load1.Poll(1) END ELSE Load1.Poll(ms) END;   (* a film from the net has the line first *)
        IF Load1.news # seen THEN
          seen := Load1.news; i := Load1.last;
          IF (i >= 0) & (i < Load1.n) & ~Pick1.Ends(Load1.path[i], "/update.txt") THEN
            Pick1.Copy(Load1.path[i], s); Fairies6.Fold(s); t := "SAVED: "; Pick1.Add(t, s); IF Pick1.Len(t) > 56 THEN t[55] := "."; t[56] := 0X END; Desk6.Say(t);
            Pick1.Copy(Load1.path[i], t); IF (Fairies6.KindOf(t) = Fairies6.Music) & ~Fairies6.Playing(s) & ~Film1.On() THEN Fairies6.PlaySong(t) END   (* a song is sung, as before *)
          END
        END
      END
    END;
    Renew1.Tick; Viola1.Tick; Portia1.Tick
  END Tick;

  PROCEDURE AddTime(VAR s: ARRAY OF CHAR; sec: INTEGER);
  BEGIN
    IF sec >= 3600 THEN Pick1.AddN(s, sec DIV 3600); Pick1.Add(s, " H "); Pick1.AddN(s, sec DIV 60 MOD 60); Pick1.Add(s, " MIN")
    ELSIF sec >= 60 THEN Pick1.AddN(s, sec DIV 60); Pick1.Add(s, " MIN "); Pick1.AddN(s, sec MOD 60); Pick1.Add(s, " S") ELSE Pick1.AddN(s, sec); Pick1.Add(s, " S") END
  END AddTime;

  PROCEDURE AddSpeed*(VAR s: ARRAY OF CHAR; k: INTEGER);   (* KB/s *)
  BEGIN IF k >= 1000 THEN Pick1.AddN(s, k DIV 1024); Pick1.Add(s, "."); Pick1.AddN(s, k MOD 1024 * 10 DIV 1024); Pick1.Add(s, " MB/S") ELSE Pick1.AddN(s, k); Pick1.Add(s, " KB/S") END
  END AddSpeed;

  PROCEDURE Told(i: INTEGER; VAR s: ARRAY OF CHAR);   (* what is to say about number i *)
    VAR st, g: INTEGER;
  BEGIN
    st := Load1.state[i]; g := Load1.Here(i); s[0] := 0X;
    IF st = Load1.Done THEN Pick1.AddSize(s, g); Pick1.Add(s, " . HERE")
    ELSE
      IF st = Load1.Waits THEN Pick1.Add(s, "WAITS FOR ITS TURN . ") ELSIF st = Load1.Stopped THEN Pick1.Add(s, "STOPPED . ") END;
      Pick1.AddSize(s, g); IF Load1.size[i] > 0 THEN Pick1.Add(s, " OF "); Pick1.AddSize(s, Load1.size[i]) END;
      IF st = Load1.Comes THEN
        IF Film1.Net() THEN Pick1.Add(s, " . THE FILM GOES FIRST")
        ELSIF Load1.why[i, 0] # 0X THEN Pick1.Add(s, " . "); Pick1.Add(s, Load1.why[i]); Pick1.Add(s, ": AGAIN")
        ELSIF Load1.speed > 0 THEN Pick1.Add(s, " . "); AddSpeed(s, Load1.speed); IF Load1.size[i] > 0 THEN Pick1.Add(s, " . STILL "); AddTime(s, (Load1.size[i] - g) DIV 1024 DIV Load1.speed + 1) END
        ELSIF g = 0 THEN Pick1.Add(s, " . ASKING") END
      ELSIF (st = Load1.Waits) & (Load1.why[i, 0] # 0X) THEN s[0] := 0X; Pick1.AddSize(s, g); IF Load1.size[i] > 0 THEN Pick1.Add(s, " OF "); Pick1.AddSize(s, Load1.size[i]) END; Pick1.Add(s, " . "); Pick1.Add(s, Load1.why[i]); Pick1.Add(s, ": AGAIN IN A MOMENT")
      ELSIF (st = Load1.Failed) & (Load1.why[i, 0] # 0X) THEN Pick1.Add(s, " . "); Pick1.Add(s, Load1.why[i]) END
    END
  END Told;

  PROCEDURE Line*(VAR s: ARRAY OF CHAR);   (* for the card of the desk: "BRINGS NAME 45 %" *)
    VAR nm: ARRAY 160 OF CHAR; t: ARRAY 200 OF CHAR; k: INTEGER;
  BEGIN s[0] := 0X;
    IF Load1.cur >= 0 THEN Pick1.Base(Load1.path[Load1.cur], nm); Fairies6.Fold(nm); IF Pick1.Len(nm) > 20 THEN nm[19] := "."; nm[20] := 0X END; t[0] := 0X; Pick1.Add(t, nm); k := Load1.Percent(Load1.cur); IF k >= 0 THEN Pick1.Add(t, "  "); Pick1.AddN(t, k); Pick1.Add(t, " %") ELSE Pick1.Add(t, " COMES") END; Pick1.Copy(t, s) END
  END Line;

  PROCEDURE See;
    VAR hh, at: INTEGER;
  BEGIN hh := H - 92 - TOP; at := (Load1.n - 1 - sel) * ROW; IF at + scroll < 0 THEN scroll := -at ELSIF at + ROW + scroll > hh THEN scroll := hh - at - ROW END
  END See;

  PROCEDURE Frame*(isDown: BOOLEAN; x, y: INTEGER): INTEGER;   (* an action; -1 HOME *)
    VAR r, i, j, yy, c, lim, bx, k, st: INTEGER; s: ARRAY 300 OF CHAR; nm: ARRAY 160 OF CHAR; t2: ARRAY 60 OF CHAR;
  BEGIN
    r := 0; Pick1.Hand(isDown, x, y); IF Pick1.Home() THEN r := -1 END;
    IF Clock.Ms() - tSure > 3000 THEN sure := -1 END;
    lim := H - 92 - TOP - Load1.n * ROW; IF lim > 0 THEN lim := 0 END; scroll := scroll + Pick1.drag; IF scroll > 0 THEN scroll := 0 ELSIF scroll < lim THEN scroll := lim END;
    IF sel >= Load1.n THEN sel := Load1.n - 1 END; IF sel < 0 THEN sel := 0 END;
    OllGL6.Begin(Desk6.bg); bx := W - 28 - 132; j := 0; i := Load1.n - 1;
    WHILE i >= 0 DO   (* the newest first *)
      yy := TOP + scroll + j * ROW; st := Load1.state[i];
      IF (yy > TOP - ROW) & (yy < H - 80) THEN
        IF i = sel THEN OllGL6.Round2D(22, yy - 2, W - 44, ROW - 4, 18, Desk6.Accent()) END; OllGL6.Round2D(24, yy, W - 48, ROW - 8, 16, Desk6.surface);
        Pick1.Base(Load1.path[i], nm); IF Pick1.Ends(nm, ".ily") THEN k := 25 ELSE k := Desk6.KindOf(nm) END; Desk6.Glyph(k, 40, yy + 18, 48);
        Pick1.Name2D(106, yy + 14, nm, 12, (bx - 290) DIV 12, Desk6.text); Told(i, s); c := Desk6.muted; IF st = Load1.Failed THEN c := Desk6.red ELSIF st = Load1.Done THEN c := Desk6.green END;
        k := (bx - 270) DIV 10; IF Pick1.Len(s) > k THEN s[k] := 0X END; OllGL6.Write2D(106, yy + 40, s, 10, c);
        IF st # Load1.Done THEN k := Load1.Percent(i); IF (k < 0) & (st # Load1.Comes) THEN k := 0 END; Pick1.Bar(106, yy + 62, bx - 270, k) ELSE Pick1.Folder(Load1.path[i], nm); Pick1.Name2D(106, yy + 60, nm, 9, 60, Desk6.muted) END;
        IF (Pick1.hy >= TOP) & (Pick1.hy < H - 92) OR ~Pick1.tap THEN
          IF st = Load1.Done THEN IF Pick1.Button(bx - 144, yy + 19, 132, "OPEN", 1) THEN sel := i; r := Open(Load1.path[i]) END
          ELSIF (st = Load1.Comes) OR (st = Load1.Waits) THEN IF Pick1.Button(bx - 144, yy + 19, 132, "STOP", 0) THEN sel := i; Load1.Stop(i) END
          ELSIF Pick1.Button(bx - 144, yy + 19, 132, "GO ON", 1) THEN sel := i; Load1.Go(i) END;
          IF st = Load1.Done THEN IF Pick1.Button(bx, yy + 19, 124, "HIDE", 0) THEN Load1.Drop(i); sure := -1 END   (* the file stays *)
          ELSIF sure = i THEN IF Pick1.Button(bx, yy + 19, 124, "SURE?", 1) THEN Load1.Drop(i); sure := -1 END
          ELSIF Pick1.Button(bx, yy + 19, 124, "GIVE UP", 0) THEN sure := i; tSure := Clock.Ms() END;
          IF Pick1.In(24, yy, W - 48, ROW - 8) THEN sel := i END
        END
      END;
      DEC(i); INC(j)
    END;
    IF Load1.n = 0 THEN
      Desk6.Centre(W DIV 2, H DIV 2 - 60, "NOTHING WAS BROUGHT YET", 2, Desk6.text);
      Desk6.Centre(W DIV 2, H DIV 2 - 22, "IN NORA: PRESS A LINK TO A FILE, OR HOLD ANY LINK (RIGHT BUTTON) AND CHOOSE SAVE", 2, Desk6.muted);
      Desk6.Centre(W DIV 2, H DIV 2 + 10, "SONGS, FILMS, PICTURES AND BOOKS GO TO THEIR FAIRIES, THE REST TO THE FOLDER SHARED", 2, Desk6.muted)
    END;
    OllGL6.Rect2D(0, 100, W, TOP - 104, Desk6.bg); s[0] := 0X; k := 0; FOR i := 0 TO Load1.n - 1 DO IF Load1.state[i] < Load1.Done THEN INC(k) END END;
    IF k > 0 THEN Pick1.AddN(s, k); Pick1.Add(s, " STILL TO COME") ELSE Pick1.AddN(s, Load1.n); IF Load1.n = 1 THEN Pick1.Add(s, " FILE") ELSE Pick1.Add(s, " FILES") END END;
    t2 := "DOWNLOADS . "; Pick1.Add(t2, s); Desk6.Header("AUTOLYCUS", t2); Desk6.Bottom; Desk6.Hints("UP DOWN CHOOSE   ENTER OPENS", "SPACE STOPS, GOES ON"); Desk6.Toast(H - 150); OllGL6.Show
    RETURN r
  END Frame;

  PROCEDURE Key*(k: INTEGER): INTEGER;   (* an action, 0 = none; -9: not a key of hers *)
    VAR r: INTEGER;
  BEGIN r := 0;
    IF Load1.n = 0 THEN r := -9
    ELSIF k = Pick1.UP THEN IF sel < Load1.n - 1 THEN INC(sel) END; See ELSIF k = Pick1.DOWN THEN IF sel > 0 THEN DEC(sel) END; See
    ELSIF k = Pick1.ENTER THEN IF Load1.state[sel] = Load1.Done THEN r := Open(Load1.path[sel]) ELSE Load1.Go(sel) END
    ELSIF k = 32 THEN IF Load1.state[sel] <= Load1.Comes THEN Load1.Stop(sel) ELSE Load1.Go(sel) END
    ELSE r := -9 END
    RETURN r
  END Key;

  PROCEDURE Enter*; BEGIN Pick1.Enter; here := TRUE; sure := -1; sel := Load1.n - 1; scroll := 0 END Enter;
  PROCEDURE Leave*; BEGIN here := FALSE END Leave;

  PROCEDURE Start*(w, h: INTEGER); BEGIN W := w; H := h; tStarted := Clock.Ms() END Start;

BEGIN W := 1; H := 1; sel := 0; scroll := 0; seen := 0; tWay := 0; tStarted := 0; here := FALSE; begun := FALSE; sure := -1; tSure := 0; pic[0] := 0X
END Down1.
