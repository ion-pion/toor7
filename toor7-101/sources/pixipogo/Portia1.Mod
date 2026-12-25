MODULE Portia1;  (* PORTIA 1 (25 Dec 2026, Toor7-101): the fairy of Z7 ARCH. Pion: "I have not seen z7arch at the fairies". In The Merchant of Venice Portia
     has three caskets, and who chooses well finds what is inside; hers are cubes: many files in one .z7c, much smaller (Arch2, the engine and the
     cubes of Z7 Arch 8). At the left the folders of the stick; mark files and pack them, or choose a cube and see, take out, find, prove.
     Pion & Claude, 25.12.2026 *)

  IMPORT Mesh8, OllGL6, Desk6, Pick1, Arch2;

  CONST TOP = 116; RH = 36;

  VAR W, H, LW, scroll, one, on: INTEGER; cube, asked, looked: ARRAY 160 OF CHAR; nm: ARRAY 60 OF CHAR; word: ARRAY 40 OF CHAR; what: INTEGER;   (* what: 1 pack, 3 out, 4 find, 5 prove, 6 join *)
    shown, hits: BOOLEAN; line: ARRAY 60 OF CHAR; lineC: INTEGER;

  PROCEDURE Take*(p: ARRAY OF CHAR); BEGIN Pick1.Copy(p, asked) END Take;   (* Down1: this cube, when the screen opens *)

  PROCEDURE Say;   (* the lines of the engine: the first one, or the worst *)
    VAR i, c: INTEGER; s: ARRAY 60 OF CHAR;
  BEGIN line[0] := 0X; lineC := 0;
    FOR i := 0 TO Arch2.Lines() - 1 DO c := Arch2.Line(i, s); IF (line[0] = 0X) OR (c = Arch2.RED) & (lineC # c) THEN Pick1.Copy(s, line); lineC := c END END;
    IF (what = 4) & (Arch2.Lines() > 0) THEN lineC := Arch2.Line(Arch2.Lines() - 1, line) END
  END Say;

  PROCEDURE Tick*;   (* in every frame, on every screen *)
    VAR s, t: ARRAY 160 OF CHAR;
  BEGIN
    IF Arch2.busy THEN Arch2.Work(9);
      IF ~Arch2.busy THEN
        Say; IF what = 2 THEN shown := Arch2.well; IF shown THEN line[0] := 0X END; what := 0 END;
        IF what = 4 THEN hits := TRUE END;
        IF (what = 1) OR (what = 3) OR (what = 6) THEN
          IF Pick1.dir[0] = "/" THEN Pick1.Again ELSE Pick1.Show("") END;
          IF Arch2.well THEN Pick1.Base(Arch2.made, s); IF what = 1 THEN t := "PORTIA MADE " ELSIF what = 6 THEN Pick1.Base(cube, s); t := "PORTIA FILLED " ELSE t := "TAKEN OUT: " END; Pick1.Add(t, s); IF Pick1.Len(t) > 56 THEN t[56] := 0X END; Desk6.Say(t) END;
          IF what # 3 THEN looked[0] := 0X; IF what = 1 THEN Pick1.Base(Arch2.made, s); Pick1.Stand(s) END END
        END
      END
    END
  END Tick;

  PROCEDURE Choose;   (* the cube under the bar: its map is read *)
    VAR p: ARRAY 160 OF CHAR;
  BEGIN
    p[0] := 0X; IF (Pick1.marks = 0) & (Pick1.n > 0) & (Pick1.size[Pick1.sel] >= 0) & Pick1.Ends(Pick1.name[Pick1.sel], ".z7c") THEN Pick1.Path(Pick1.sel, p) END;
    Pick1.Copy(p, cube);
    IF (p[0] # 0X) & ~Pick1.Same(p, looked) & ~Arch2.busy THEN shown := FALSE; hits := FALSE; scroll := 0; one := -1; line[0] := 0X; IF Arch2.Look(p) THEN what := 2; Pick1.Copy(p, looked) END END
  END Choose;

  PROCEDURE Gather(): BOOLEAN;   (* the marked files *)
    VAR i, k: INTEGER; p: ARRAY 160 OF CHAR; ok: BOOLEAN;
  BEGIN Arch2.Clear; k := 0; ok := TRUE; FOR i := 0 TO Pick1.n - 1 DO IF Pick1.mark[i] THEN Pick1.Path(i, p); IF Arch2.Take(p) THEN INC(k) ELSE ok := FALSE END END END;
    IF ~ok THEN line := "TOO MANY: 128 FILES AT MOST"; lineC := Arch2.RED END
    RETURN ok & (k > 0)
  END Gather;

  PROCEDURE Suggest(VAR s: ARRAY OF CHAR);   (* a name for the cube: the marked file, or the folder *)
    VAR i, k: INTEGER;
  BEGIN
    s[0] := 0X; IF Pick1.marks = 1 THEN FOR i := 0 TO Pick1.n - 1 DO IF Pick1.mark[i] THEN Pick1.Copy(Pick1.name[i], s) END END; k := Pick1.Len(s); WHILE (k > 0) & (s[k] # ".") DO DEC(k) END; IF k > 0 THEN s[k] := 0X END
    ELSE Pick1.Base(Pick1.dir, s); IF s[0] = 0X THEN Pick1.Copy("FILES", s) END END
  END Suggest;

  PROCEDURE Again2(VAR p: ARRAY OF CHAR);   (* a name that nobody has yet *)
    VAR q: ARRAY 160 OF CHAR;
  BEGIN Pick1.Copy(p, q); Arch2.FreeName(q, p)
  END Again2;

  PROCEDURE Pack;
    VAR p: ARRAY 176 OF CHAR; s: ARRAY 60 OF CHAR; i: INTEGER;
  BEGIN
    IF Gather() THEN
      Pick1.Copy(nm, s); IF s[0] = 0X THEN Suggest(s) END; FOR i := 0 TO Pick1.Len(s) - 1 DO IF (s[i] = "/") OR (s[i] = 5CX) OR (s[i] = ":") OR (s[i] = "*") OR (s[i] = "?") OR (s[i] = 22X) OR (s[i] = "<") OR (s[i] = ">") OR (s[i] = "|") THEN s[i] := "_" END END;
      Pick1.Copy(Pick1.dir, p); Pick1.Add(p, "/"); Pick1.Add(p, s); IF ~Pick1.Ends(p, ".z7c") THEN Pick1.Add(p, ".z7c") END;
      IF Pick1.Len(p) > 150 THEN line := "THE NAME IS TOO LONG"; lineC := Arch2.RED
      ELSE Again2(p); IF Arch2.PackTo(p) THEN what := 1; line[0] := 0X; on := 0; nm[0] := 0X END END
    END
  END Pack;

  PROCEDURE Out(f: INTEGER);
    VAR d: ARRAY 160 OF CHAR; k: INTEGER;
  BEGIN
    IF f >= 0 THEN Pick1.Folder(cube, d) ELSE Pick1.Copy(cube, d); k := Pick1.Len(d); d[k - 4] := 0X; IF Mesh8.Info(d) >= 0 THEN Again2(d) END END;
    IF Arch2.OutTo(cube, f, d) THEN what := 3; hits := FALSE; line[0] := 0X END
  END Out;

  PROCEDURE Find; BEGIN IF (word[0] # 0X) & (cube[0] # 0X) THEN IF Arch2.Search(cube, word) THEN what := 4; hits := FALSE; line[0] := 0X; scroll := 0 END END END Find;

  PROCEDURE Trim(a: ARRAY OF CHAR; VAR s: ARRAY OF CHAR);   (* without the spaces it begins with; as much as has room *)
    VAR i, k: INTEGER;
  BEGIN i := 0; WHILE a[i] = " " DO INC(i) END; k := 0; WHILE (a[i] # 0X) & (k < (W - LW - 290) DIV 10) DO s[k] := a[i]; INC(i); INC(k) END; s[k] := 0X
  END Trim;

  PROCEDURE Panel;
    VAR x, y, w, i, yy, c, l, h, k: INTEGER; s: ARRAY 200 OF CHAR; t: ARRAY 60 OF CHAR;
  BEGIN
    x := LW + 8; w := W - LW - 32; y := TOP; OllGL6.Round2D(x, y, w, H - 92 - TOP, 16, Desk6.surface); x := x + 24; w := w - 48; c := Desk6.text;
    IF Arch2.busy & (what # 2) THEN
      k := Arch2.Percent(); IF what = 1 THEN s := "PACKING" ELSIF what = 3 THEN s := "TAKING OUT" ELSIF what = 4 THEN s := "LOOKING FOR THE WORD" ELSIF what = 5 THEN s := "READING EVERY CELL" ELSE s := "ADDING TO THE CUBE" END; IF k >= 0 THEN Pick1.Add(s, ": "); Pick1.AddN(s, k); Pick1.Add(s, " %") END;
      OllGL6.Write2D(x, y + 40, s, 13, Desk6.text); Pick1.Bar(x, y + 80, w, k); IF Pick1.Button(x, y + 116, 160, "STOP", 0) THEN Arch2.Stop; Say; IF Pick1.dir[0] = "/" THEN Pick1.Again END END;
      OllGL6.Write2D(x, y + 190, "YOU CAN GO TO ANOTHER FAIRY, IT GOES ON", 10, Desk6.muted)
    ELSIF cube[0] # 0X THEN   (* a cube *)
      Pick1.Base(cube, s); Pick1.Name2D(x, y + 22, s, 13, w DIV 13, Desk6.text);
      IF shown THEN
        s[0] := 0X; Pick1.AddN(s, Arch2.nfa); IF Arch2.nfa = 1 THEN Pick1.Add(s, " FILE . ") ELSE Pick1.Add(s, " FILES . ") END; k := 0; FOR i := 0 TO Arch2.nfa - 1 DO IF k < 1000000000 THEN k := k + Arch2.fLen[i] END END; Pick1.AddSize(s, k); Pick1.Add(s, " IN "); Pick1.AddSize(s, Pick1.size[Pick1.sel]); Pick1.Add(s, " . "); Pick1.AddN(s, Arch2.nca); IF Arch2.nca = 1 THEN Pick1.Add(s, " CELL") ELSE Pick1.Add(s, " CELLS") END;
        OllGL6.Write2D(x, y + 48, s, 10, Desk6.muted);
        l := (w - 24) DIV 3; IF Pick1.Button(x, y + 74, l, "TAKE ALL OUT", 1) THEN Out(-1) END; k := 2; IF one >= 0 THEN k := 0 END; IF Pick1.Button(x + l + 12, y + 74, l, "ONLY THIS ONE", k) THEN Out(one) END; IF Pick1.Button(x + 2 * l + 24, y + 74, l, "CHECK IT", 0) THEN IF Arch2.Prove(cube) THEN what := 5; hits := FALSE; line[0] := 0X END END;
        IF Pick1.Field(x, y + 156, w - 140, "A WORD IN THE CUBE", word, on = 1, FALSE) THEN on := 1 END; IF Pick1.Button(x + w - 128, y + 156, 128, "FIND", 0) THEN Find END;
        IF line[0] # 0X THEN c := Desk6.green; IF lineC = Arch2.RED THEN c := Desk6.red END; OllGL6.Write2D(x, y + 216, line, 10, c) END;
        yy := y + 242; h := H - 100 - yy; IF hits THEN k := Arch2.nh ELSE k := Arch2.nfa END;
        IF (Pick1.my >= yy) & (Pick1.mx >= x) THEN scroll := scroll + Pick1.drag END; IF scroll < h - k * RH THEN scroll := h - k * RH END; IF scroll > 0 THEN scroll := 0 END;
        IF Pick1.In(x, yy, w, h) THEN i := (Pick1.hy - yy - scroll) DIV RH; IF (i >= 0) & (i < k) THEN IF hits THEN one := Arch2.hitF[i]; hits := FALSE ELSE one := i END END END;
        FOR i := 0 TO k - 1 DO l := yy + scroll + i * RH;
          IF (l >= yy) & (l + RH <= yy + h) THEN
            IF hits THEN Pick1.Copy(Arch2.fNm[Arch2.hitF[i]], t); Pick1.Name2D(x + 6, l + 10, t, 10, 18, Desk6.green); Trim(Arch2.hitS[i], s); OllGL6.Raw2D(x + 200, l + 10, s, 10, Desk6.text)
            ELSE
              IF i = one THEN OllGL6.Round2D(x, l, w, RH - 4, 10, Desk6.surface2) END; c := Desk6.text; IF Arch2.fBurnt[i] THEN c := Desk6.red END;
              Pick1.Name2D(x + 8, l + 10, Arch2.fNm[i], 11, (w - 120) DIV 11, c); t[0] := 0X; IF Arch2.fBurnt[i] THEN t := "BURNED" ELSE Pick1.AddSize(t, Arch2.fLen[i]) END; OllGL6.Write2D(x + w - 8 - Pick1.Len(t) * 10, l + 10, t, 10, Desk6.muted)
            END
          END
        END
      ELSIF line[0] # 0X THEN yy := Pick1.Para(x, y + 60, w, line, 11, Desk6.red)
      ELSE Pick1.Bar(x, y + 60, w, -1) END
    ELSIF Pick1.marks > 0 THEN   (* files to pack *)
      k := 0; FOR i := 0 TO Pick1.n - 1 DO IF Pick1.mark[i] & (k < 1000000000) THEN k := k + Pick1.size[i] END END;
      s[0] := 0X; Pick1.AddN(s, Pick1.marks); IF Pick1.marks = 1 THEN Pick1.Add(s, " FILE . ") ELSE Pick1.Add(s, " FILES . ") END; Pick1.AddSize(s, k); OllGL6.Write2D(x, y + 30, s, 13, Desk6.text);
      IF nm[0] = 0X THEN Suggest(t) ELSE Pick1.Copy(nm, t) END; IF Pick1.Field(x, y + 96, w, "THE NAME OF THE CUBE (.Z7C)", t, on = 2, FALSE) THEN on := 2 END;
      IF Pick1.Button(x, y + 166, 220, "PACK THEM", 1) THEN Pack END;
      IF looked[0] # 0X THEN IF shown & (Mesh8.Info(looked) >= 0) THEN Pick1.Base(looked, t); OllGL6.Write2D(x, y + 250, "OR INTO THE CUBE YOU LOOKED AT LAST:", 10, Desk6.muted); Pick1.Name2D(x, y + 276, t, 11, w DIV 11, Desk6.text); IF Pick1.Button(x, y + 304, 220, "ADD THEM TO IT", 0) THEN IF Gather() THEN IF Arch2.JoinTo(looked) THEN Pick1.Copy(looked, cube); what := 6; line[0] := 0X END END END END END;
      IF line[0] # 0X THEN c := Desk6.green; IF lineC = Arch2.RED THEN c := Desk6.red END; yy := Pick1.Para(x, y + 222, w, line, 10, c) END;
      yy := Pick1.Para(x, H - 156, w, "PHOTOS, FILMS AND MP3 ARE PACKED ALREADY: THEY STAY AS BIG AS THEY WERE.", 9, Desk6.muted)
    ELSE
      yy := Pick1.Para(x, y + 40, w, "MARK THE FILES TO PACK, AT THE LEFT, OR CHOOSE A CUBE (.Z7C)", 13, Desk6.text);
      yy := Pick1.Para(x, yy + 16, w, "MANY FILES IN ONE CUBE, TEXTS IN A THIRD OR A QUARTER OF THE ROOM. EVERY CELL KNOWS ITS SUM: A CELL THAT BURNS TAKES ONLY ITS OWN FILES. THE SAME CUBES AS Z7 ARCH 8 AND AS THE WORD ARCH IN THE SHELL.", 10, Desk6.muted);
      IF line[0] # 0X THEN c := Desk6.green; IF lineC = Arch2.RED THEN c := Desk6.red END; yy := Pick1.Para(x, yy + 24, w, line, 11, c) END
    END
  END Panel;

  PROCEDURE Frame*(isDown: BOOLEAN; x, y: INTEGER): INTEGER;   (* -1 HOME *)
    VAR r: INTEGER;
  BEGIN
    r := 0; Pick1.Hand(isDown, x, y); IF Pick1.Home() THEN r := -1 END;
    OllGL6.Begin(Desk6.bg); IF Pick1.Files(24, TOP + 48, LW - 40, H - 92 - TOP - 48, TRUE) > 0 THEN on := 0; IF ~Arch2.busy THEN line[0] := 0X END END; Choose;
    OllGL6.Rect2D(0, H - 92, W, 30, Desk6.bg); OllGL6.Rect2D(0, 100, LW, TOP - 56, Desk6.bg);
    IF Pick1.Button(LW - 176, TOP - 6, 160, "MARK ALL", 0) THEN Pick1.All; line[0] := 0X END;
    IF Pick1.dir[0] = 0X THEN OllGL6.Write2D(36, TOP + 10, "THE STICK", 11, Desk6.muted) ELSE Pick1.Name2D(36, TOP + 10, Pick1.dir, 11, (LW - 230) DIV 11, Desk6.muted) END;
    Panel; Desk6.Header("PORTIA", "Z7 ARCH . MANY FILES IN ONE CUBE"); Desk6.Bottom; Desk6.Hints("SPACE MARKS A FILE", "ENTER: GO   TAB: WRITE A NAME"); Desk6.Toast(H - 150); OllGL6.Show
    RETURN r
  END Frame;

  PROCEDURE Key*(k: INTEGER): BOOLEAN;   (* FALSE: not a key of hers *)
    VAR r: BOOLEAN; a: INTEGER;
  BEGIN r := TRUE;
    IF k = 9 THEN IF on # 0 THEN on := 0 ELSIF Pick1.marks > 0 THEN on := 2; IF nm[0] = 0X THEN Suggest(nm) END ELSIF cube[0] # 0X THEN on := 1 END
    ELSIF (on # 0) & (k = Pick1.ESC) THEN on := 0
    ELSIF (on = 1) & (k = Pick1.ENTER) THEN Find
    ELSIF (k = Pick1.ENTER) & (Pick1.marks > 0) & ~Arch2.busy THEN Pack
    ELSIF on = 1 THEN r := Pick1.Type(word, k); IF ~r THEN on := 0; r := Pick1.Key(k, TRUE) > 0 END
    ELSIF on = 2 THEN r := Pick1.Type(nm, k); IF ~r THEN on := 0; r := Pick1.Key(k, TRUE) > 0 END
    ELSE a := Pick1.Key(k, TRUE); r := a > 0; IF (a = 2) & (cube[0] # 0X) & shown & ~Arch2.busy THEN Out(-1) END END
    RETURN r
  END Key;

  PROCEDURE Enter*;
    VAR d: ARRAY 160 OF CHAR; s: ARRAY 110 OF CHAR;
  BEGIN
    Pick1.Enter; on := 0; IF ~Arch2.busy THEN line[0] := 0X END;
    IF asked[0] # 0X THEN Pick1.Folder(asked, d); Pick1.Show(d); Pick1.Base(asked, s); Pick1.Stand(s); asked[0] := 0X; looked[0] := 0X ELSE Pick1.Show(Pick1.dir) END
  END Enter;

  PROCEDURE Start*(w, h: INTEGER); BEGIN W := w; H := h; LW := w DIV 2 END Start;

BEGIN
  W := 1; H := 1; LW := 1; scroll := 0; one := -1; on := 0; cube[0] := 0X; asked[0] := 0X; looked[0] := 0X; nm[0] := 0X; word[0] := 0X; what := 0; shown := FALSE; hits := FALSE; line[0] := 0X; lineC := 0
END Portia1.
