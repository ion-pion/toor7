MODULE TextFrames;  (* TEXT FRAMES (23 Dec 2026, Toor7-93): a text on the screen, where it is read, written and where commands are called from.
     Left button: the caret; dragged: a selection; two clicks: a word, three: a line. Right or middle button (or Ctrl + left): the word under it
     is a command, M.P, or the name of a file, which is opened. F9 or Ctrl+Enter: the same for the word at the caret. The strip on the left moves the
     text, and so does the right button held and pulled up or down (also Ctrl + up, down). Ctrl+C X V copy, cut, put; Ctrl+Z back; Ctrl+A everything; Ctrl+S stores; Ctrl+F finds the selection again.
     Several viewers can show the same text; a change is seen in all.
     Toor7-96: a tool (Name.Tool, a list, the log) is there to be clicked: what can be called lights up under the pointer and a plain click calls it;
     the arrows go from one to the next and Enter calls it. A tool cannot be spoiled by a key: what is typed over it goes into the log, where Enter
     calls the command that was written. Edit.Change makes a tool an ordinary text.
     Pion & Claude, 23.12.2026 *)

  IMPORT Kern, Texts, Viewers, Oberon;

  CONST BAR = 14; ROWS = 256; plain* = 0; module* = 1; tool* = 2; log* = 3;

  TYPE
    Frame* = POINTER TO FrameDesc;
    FrameDesc* = RECORD (Viewers.FrameDesc)
      text*: Texts.Text; kind*: INTEGER; file*: ARRAY 128 OF CHAR;   (* its file; "" = none *)
      org*, car*, mark*: INTEGER;            (* the first byte shown; the caret; the other end of the selection (= car: no selection) *)
      n: INTEGER; at: ARRAY ROWS OF INTEGER;  (* the lines on the screen: where each begins *)
      goal: INTEGER; tail, sbar, sweep, pulled, arm: BOOLEAN; px, py, a0, a1, qy: INTEGER;
      h0, h1: INTEGER; hm: BOOLEAN            (* what lights up: a command or a file in a tool, h0 = -1 nothing; hm: because of the pointer *)
    END;
    Update = POINTER TO UpdateDesc; UpdateDesc = RECORD (Viewers.MsgDesc) text: Texts.Text; op, beg, end: INTEGER END;

  VAR
    clip*: Texts.Text; marked*: Frame;        (* what was copied; "*": the text of the left track that had the caret last *)
    updateM: Update; handler: Viewers.Handler;

  (* ---------- lines ---------- *)

  PROCEDURE Cols(F: Frame): INTEGER; VAR n: INTEGER; BEGIN n := (F.W - BAR - 6) DIV Viewers.f.w; IF n < 4 THEN n := 4 END; RETURN n END Cols;
  PROCEDURE Rows(F: Frame): INTEGER; VAR n: INTEGER; BEGIN n := (F.H - 2) DIV Viewers.f.h; IF n < 1 THEN n := 1 ELSIF n > ROWS - 1 THEN n := ROWS - 1 END; RETURN n END Rows;

  PROCEDURE Wide(u, col: INTEGER): INTEGER;   (* how many places a sign takes *)
  BEGIN IF u = 9 THEN u := 4 - col MOD 4 ELSE u := 1 END; RETURN u
  END Wide;

  PROCEDURE NextLine(F: Frame; p: INTEGER): INTEGER;   (* where the line after the one that begins at p begins; -1 = there is none *)
    VAR R: Texts.Reader; u, col, cols, q, r, space: INTEGER;
  BEGIN Texts.OpenReader(R, F.text, p); col := 0; cols := Cols(F); r := -2; space := -1;   (* a long line is broken after its last space that fits *)
    REPEAT q := R.pos; Texts.ReadSign(R, u);
      IF R.eot THEN r := -1 ELSIF u = 10 THEN r := R.pos
      ELSIF (col > 0) & (col + Wide(u, col) > cols) & (u # 32) THEN IF space > 0 THEN r := space ELSE r := q END
      ELSE col := col + Wide(u, col); IF u = 32 THEN space := R.pos END
      END
    UNTIL r # -2
    RETURN r
  END NextLine;

  PROCEDURE LineAt(F: Frame; pos: INTEGER): INTEGER;   (* where the line on the screen with pos begins *)
    VAR s, n: INTEGER;
  BEGIN s := Texts.LineOf(F.text, pos); n := NextLine(F, s); WHILE (n >= 0) & (n <= pos) DO s := n; n := NextLine(F, s) END; RETURN s
  END LineAt;

  PROCEDURE Up(F: Frame; p, k: INTEGER): INTEGER; BEGIN WHILE (k > 0) & (p > 0) DO p := LineAt(F, p - 1); DEC(k) END; RETURN p END Up;
  PROCEDURE Down(F: Frame; p, k: INTEGER): INTEGER; VAR n: INTEGER; BEGIN n := p; WHILE (k > 0) & (n >= 0) DO n := NextLine(F, p); IF n >= 0 THEN p := n END; DEC(k) END; RETURN p END Down;

  PROCEDURE ColOf(F: Frame; pos: INTEGER): INTEGER;
    VAR R: Texts.Reader; u, col: INTEGER;
  BEGIN Texts.OpenReader(R, F.text, LineAt(F, pos)); col := 0; WHILE R.pos < pos DO Texts.ReadSign(R, u); col := col + Wide(u, col) END; RETURN col
  END ColOf;

  PROCEDURE InLine(F: Frame; line, col: INTEGER): INTEGER;   (* the place in a line nearest to a column *)
    VAR R: Texts.Reader; u, c, q, e: INTEGER;
  BEGIN Texts.OpenReader(R, F.text, line); e := NextLine(F, line); c := 0; q := line; u := 0;
    WHILE ~R.eot & (c < col) & (u # 10) DO q := R.pos; Texts.ReadSign(R, u); IF ~R.eot & (u # 10) THEN c := c + Wide(u, c); q := R.pos END END;
    IF (e >= 0) & (q >= e) THEN q := Texts.Before(F.text, e) END
    RETURN q
  END InLine;

  PROCEDURE Pos(F: Frame; x, y: INTEGER): INTEGER;   (* the place in the text at a point of the screen *)
    VAR r: INTEGER;
  BEGIN r := (y - F.Y) DIV Viewers.f.h; IF r < 0 THEN r := 0 END; IF r >= F.n THEN r := F.n - 1 END;
    x := x - F.X - BAR; IF x < 0 THEN x := 0 END
    RETURN InLine(F, F.at[r], (x + Viewers.f.w DIV 2) DIV Viewers.f.w)
  END Pos;

  PROCEDURE Show*(F: Frame; pos: INTEGER);   (* moves the text so that pos can be seen *)
    VAR rows, l, e, k: INTEGER;
  BEGIN rows := Rows(F); l := LineAt(F, pos);
    IF l < F.org THEN F.org := l; IF rows > 6 THEN F.org := Up(F, l, 2) END
    ELSE e := F.org; k := 1; WHILE (k < rows) & (e >= 0) & (e < l) DO e := NextLine(F, e); INC(k) END;
      IF (e >= 0) & (e < l) THEN F.org := Up(F, l, rows - 1 - ORD(rows > 6)) END
    END; Viewers.Touch(F.V)
  END Show;

  PROCEDURE Middle*(F: Frame; pos: INTEGER);   (* the same, but far from the border *)
  BEGIN F.org := Up(F, LineAt(F, pos), Rows(F) DIV 3); Viewers.Touch(F.V)
  END Middle;

  (* ---------- drawing ---------- *)

  PROCEDURE Upper(u: INTEGER): BOOLEAN; BEGIN RETURN (u >= 65) & (u <= 90) END Upper;
  PROCEDURE NameSign(u: INTEGER): BOOLEAN; BEGIN RETURN Upper(u) OR (u >= 97) & (u <= 122) OR (u >= 48) & (u <= 57) OR (u = 95) END NameSign;

  PROCEDURE List(F: Frame): BOOLEAN; BEGIN RETURN (F.kind = tool) & (F.file[0] = 0X) END List;   (* a list of files, songs, places found: names with small letters too *)

  PROCEDURE WordKind(from: Texts.Reader; list: BOOLEAN): INTEGER;   (* the word whose first letter was just read: 1 a word of the language, 2 Module.Name, 0 other *)
    VAR R: Texts.Reader; u, n: INTEGER; caps, dot: BOOLEAN; r: INTEGER;
  BEGIN R := from; n := 1; caps := TRUE; r := 0; Texts.ReadSign(R, u);
    WHILE ~R.eot & NameSign(u) DO IF ~Upper(u) THEN caps := FALSE END; INC(n); Texts.ReadSign(R, u) END; dot := u = 46;
    IF caps & (n > 1) & ~dot THEN r := 1 ELSIF dot THEN Texts.ReadSign(R, u); IF Upper(u) OR list & NameSign(u) THEN r := 2 END END
    RETURN r
  END WordKind;

  PROCEDURE Depth(T: Texts.Text; to: INTEGER): INTEGER;   (* how deep in comments is this place? *)
    VAR R: Texts.Reader; d: INTEGER; c, last: CHAR; quote: BOOLEAN;
  BEGIN d := 0; last := 0X; quote := FALSE; Texts.OpenReader(R, T, 0);
    WHILE R.pos < to DO Texts.Read(R, c);
      IF (c = 22X) & (d = 0) THEN quote := ~quote ELSIF c = 0AX THEN quote := FALSE
      ELSIF ~quote THEN IF (last = "(") & (c = "*") THEN INC(d); c := 0X ELSIF (last = "*") & (c = ")") & (d > 0) THEN DEC(d); c := 0X END
      END; last := c
    END
    RETURN d
  END Depth;

  PROCEDURE Draw(F: Frame);
    VAR R, Q: Texts.Reader; row, rows, col, e, u, last, p, x, y, w, h, lo, hi, bg, fg, d, wk, k, v: INTEGER; on, inWord, quote, fresh, list: BOOLEAN;
  BEGIN
    w := Viewers.f.w; h := Viewers.f.h; rows := Rows(F); on := Viewers.focus = F; list := List(F);
    Kern.Fill(F.X, F.Y, F.W, F.H, Viewers.paper); Kern.Fill(F.X, F.Y, BAR - 4, F.H, Viewers.soft);
    lo := F.car; hi := F.mark; IF lo > hi THEN lo := F.mark; hi := F.car END;
    d := 0; IF F.kind = module THEN d := Depth(F.text, F.org) END; wk := 0; inWord := FALSE; quote := FALSE; fresh := FALSE; last := 0;
    Texts.OpenReader(R, F.text, F.org); row := 0; col := 0; F.at[0] := F.org; F.tail := FALSE; e := NextLine(F, F.org);
    WHILE (row < rows) & ~F.tail DO
      p := R.pos;
      IF p = e THEN INC(row); F.at[row] := p; col := 0; IF row < rows THEN e := NextLine(F, p) END END;
      Texts.ReadSign(R, u); v := Wide(u, col);
      IF row < rows THEN
        x := F.X + BAR + col * w; y := F.Y + 1 + row * h;
        IF R.eot THEN F.tail := TRUE
        ELSE
          bg := Viewers.paper; IF (p >= lo) & (p < hi) THEN bg := Viewers.select END;
          IF F.kind = module THEN
            IF (u = 34) & (d = 0) THEN quote := ~quote END;   (* " *)
            IF ~quote & (u = 40) THEN Q := R; Texts.ReadSign(Q, k); IF k = 42 THEN INC(d); fresh := TRUE END END
          ELSIF list & (u = 34) THEN quote := ~quote
          END;
          IF u # 10 THEN
            IF NameSign(u) THEN IF ~inWord THEN inWord := TRUE; wk := 0; IF last # 46 THEN IF Upper(u) THEN wk := WordKind(R, list) ELSIF list THEN wk := WordKind(R, TRUE); IF wk = 1 THEN wk := 0 END END END END
            ELSIF ~((u = 46) & (wk = 2)) THEN inWord := FALSE; wk := 0
            END;
            fg := Viewers.ink;
            IF F.kind = module THEN IF d > 0 THEN fg := Viewers.grey ELSIF quote OR (u = 34) THEN fg := Viewers.accent END ELSIF (wk = 2) OR quote THEN fg := Viewers.accent END;
            IF (p >= F.h0) & (p < F.h1) THEN fg := Viewers.paper; bg := Viewers.hot END;
            IF u = 9 THEN Kern.Fill(x, y, v * w, h, bg)
            ELSIF ((u # 32) OR (bg # Viewers.paper)) & (x + w <= F.X + F.W) THEN Viewers.Sign(x, y, u, (F.kind = module) & (wk = 1) & (d = 0) & ~quote, fg, bg)
            END;
            IF (F.kind = module) & (u = 41) & (last = 42) & (d > 0) THEN DEC(d) END;
            IF (F.kind >= tool) & ((wk = 2) OR quote & (u # 34)) & (bg = Viewers.paper) & (x + w <= F.X + F.W) THEN Kern.Fill(x, y + h * 7 DIV 8, w, 1, Viewers.accent) END;   (* what can be clicked is underlined *)
            IF fresh & (u = 42) THEN fresh := FALSE; last := 0 ELSE last := u END   (* the * of an opening does not close *)
          ELSIF bg # Viewers.paper THEN Kern.Fill(x, y, w DIV 2, h, bg)
          END
        END;
        IF (p = F.car) & on & (F.kind # tool) THEN Kern.Fill(x - 1, y, 2, h, Viewers.accent) END;
        IF ~R.eot THEN IF u = 10 THEN inWord := FALSE; wk := 0; quote := FALSE ELSE col := col + v END END
      END
    END;
    F.n := row + ORD(F.tail);
    k := F.text.len + 1; y := F.H; x := p - F.org + 1; h := 12; IF k > 0 THEN h := FLOOR(FLT(y) * FLT(x) / FLT(k)); IF h > y THEN h := y END; IF h < 12 THEN h := 12 END END;
    IF h < y THEN Kern.Fill(F.X + 2, F.Y + FLOOR(FLT(y - h) * FLT(F.org) / FLT(k)), BAR - 8, h, Viewers.line) END;
    F.V.mark := F.text.changed & (F.kind < tool)
  END Draw;

  (* ---------- the caret, the selection, writing ---------- *)

  PROCEDURE Put(F: Frame; pos: INTEGER; keep: BOOLEAN);   (* the caret; keep: the selection grows *)
  BEGIN F.car := pos; IF ~keep THEN F.mark := pos END;
    IF F.mark < F.car THEN Oberon.Select(F.text, F.mark, F.car) ELSIF F.mark > F.car THEN Oberon.Select(F.text, F.car, F.mark) END;
    IF (F.V.track = Viewers.USER) & (F.kind # tool) THEN marked := F END; Viewers.Touch(F.V)
  END Put;

  PROCEDURE SetSelection*(F: Frame; beg, end: INTEGER);
  BEGIN F.mark := beg; Put(F, end, TRUE); IF (beg < F.org) OR (end > F.at[F.n - 1]) THEN Middle(F, beg) END; Show(F, end)
  END SetSelection;

  PROCEDURE SetCaret*(F: Frame; pos: INTEGER); BEGIN Put(F, pos, FALSE); Show(F, pos) END SetCaret;

  PROCEDURE CutSelection(F: Frame);
    VAR a, b: INTEGER;
  BEGIN a := F.car; b := F.mark; IF a > b THEN a := F.mark; b := F.car END; IF a < b THEN Texts.Delete(F.text, a, b); F.car := a; F.mark := a END
  END CutSelection;

  PROCEDURE Type(F: Frame; u: INTEGER);
    VAR s: ARRAY 4 OF CHAR;
  BEGIN CutSelection(F); s[0] := CHR(u); Texts.InsertChars(F.text, F.car, s, 1); SetCaret(F, F.car)
  END Type;

  PROCEDURE Return(F: Frame);   (* a new line, as far from the border as this one *)
    VAR R: Texts.Reader; s: ARRAY 80 OF CHAR; n: INTEGER; ch: CHAR;
  BEGIN CutSelection(F); s[0] := Texts.LF; n := 1; Texts.OpenReader(R, F.text, Texts.LineOf(F.text, F.car)); Texts.Read(R, ch);
    WHILE (ch = " ") & (R.pos <= F.car) & (n < 79) DO s[n] := " "; INC(n); Texts.Read(R, ch) END;
    Texts.InsertChars(F.text, F.car, s, n); SetCaret(F, F.car)
  END Return;

  PROCEDURE InWord(ch: CHAR): BOOLEAN; BEGIN RETURN NameSign(ORD(ch)) OR (ch >= 80X) END InWord;

  PROCEDURE SelectWord(F: Frame; pos: INTEGER);
    VAR a, b: INTEGER;
  BEGIN a := pos; b := pos; WHILE (a > 0) & InWord(Texts.At(F.text, a - 1)) DO DEC(a) END; WHILE InWord(Texts.At(F.text, b)) DO INC(b) END;
    IF a = b THEN b := Texts.After(F.text, b) END; F.mark := a; Put(F, b, TRUE); F.a0 := a; F.a1 := b
  END SelectWord;

  PROCEDURE Quoted(T: Texts.Text; pos: INTEGER): INTEGER;   (* inside "a name with spaces"? where it begins, or -1 *)
    VAR R: Texts.Reader; ch: CHAR; q: INTEGER;
  BEGIN q := -1; Texts.OpenReader(R, T, Texts.LineOf(T, pos)); WHILE (R.pos < pos) & ~R.eot DO Texts.Read(R, ch); IF ch = 22X THEN IF q < 0 THEN q := R.pos - 1 ELSE q := -1 END END END; RETURN q
  END Quoted;

  PROCEDURE Execute*(F: Frame; pos: INTEGER);   (* the word at pos: a command, or a file to open *)
    VAR S: Texts.Scanner; ch: CHAR; go, ok: BOOLEAN; i, q: INTEGER;
  BEGIN go := TRUE; q := Quoted(F.text, pos);
    IF q >= 0 THEN Texts.OpenScanner(S, F.text, q); Texts.Scan(S); IF (S.class = Texts.String) & (S.line = 0) THEN IF Kern.Info(S.s) >= 0 THEN ok := Oberon.Call("System.Open", F.V, F.text, q); go := FALSE; pos := -1 END END END;
    IF pos >= 0 THEN
      WHILE go & (pos > 0) DO ch := Texts.At(F.text, pos - 1); IF InWord(ch) OR (ch = ".") OR (ch = "/") OR (ch = "-") THEN DEC(pos) ELSE go := FALSE END END;
      Texts.OpenScanner(S, F.text, pos); Texts.Scan(S); i := 0; IF S.class = Texts.Name THEN WHILE (S.s[i] # 0X) & (S.s[i] # ".") DO INC(i) END END;
      IF (S.class = Texts.Name) & (S.line = 0) THEN
        IF Kern.Info(S.s) >= 0 THEN ok := Oberon.Call("System.Open", F.V, F.text, S.beg)
        ELSIF (S.s[i] = ".") & (i > 0) THEN ok := Oberon.Call(S.s, F.V, F.text, S.R.pos - ORD(~S.R.eot))
        END
      END
    END
  END Execute;

  (* ---------- a tool: what is under the pointer, and the way from one command to the next ---------- *)

  PROCEDURE Target(F: Frame; pos: INTEGER; VAR beg, end: INTEGER): BOOLEAN;   (* is there a command or a file exactly at pos? *)
    VAR S: Texts.Scanner; ch: CHAR; go, r: BOOLEAN; i, q: INTEGER;
  BEGIN r := FALSE; q := Quoted(F.text, pos); IF (q < 0) & (Texts.At(F.text, pos) = 22X) THEN q := pos END;
    IF q >= 0 THEN Texts.OpenScanner(S, F.text, q); Texts.Scan(S); beg := q; end := q + S.len + 2;
      IF (S.class = Texts.String) & (S.line = 0) & (S.len > 0) & (pos < end) THEN r := Kern.Info(S.s) >= 0 END
    END;
    IF ~r THEN q := pos; go := TRUE;
      WHILE go & (q > 0) DO ch := Texts.At(F.text, q - 1); IF InWord(ch) OR (ch = ".") OR (ch = "/") OR (ch = "-") THEN DEC(q) ELSE go := FALSE END END;
      Texts.OpenScanner(S, F.text, q); Texts.Scan(S);
      IF (S.class = Texts.Name) & (S.line = 0) & (S.beg = q) THEN
        i := S.len; WHILE (i > 0) & (S.s[i - 1] = ".") DO DEC(i); S.s[i] := 0X END; beg := q; end := q + i;
        IF pos < end THEN
          i := 0; WHILE (S.s[i] # 0X) & (S.s[i] # ".") DO INC(i) END;
          IF (S.s[i] = ".") & (i > 0) THEN IF (S.s[0] >= "A") & (S.s[0] <= "Z") & (S.s[i + 1] >= "A") & (S.s[i + 1] <= "Z") THEN r := TRUE ELSIF S.s[i + 1] # 0X THEN r := Kern.Info(S.s) >= 0 END
          ELSIF List(F) THEN r := Kern.Info(S.s) >= 0
          END
        END
      END
    END
    RETURN r
  END Target;

  PROCEDURE Light(F: Frame; h0, h1: INTEGER; hm: BOOLEAN);
  BEGIN F.hm := hm; IF (h0 # F.h0) OR (h1 # F.h1) THEN F.h0 := h0; F.h1 := h1; Viewers.Touch(F.V) END
  END Light;

  PROCEDURE Under(F: Frame; x, y: INTEGER; VAR beg, end: INTEGER): BOOLEAN;   (* is the pointer on a command or on a file? *)
    VAR p, c: INTEGER; r: BOOLEAN;
  BEGIN r := FALSE;
    IF (F.kind >= tool) & (x >= F.X + BAR) & (x < F.X + F.W) & (y > F.Y) & ((y - F.Y - 1) DIV Viewers.f.h < F.n) THEN
      p := Pos(F, x - Viewers.f.w DIV 2, y); c := (x - F.X - BAR) DIV Viewers.f.w;
      IF (p < F.text.len) & (Texts.At(F.text, p) # Texts.LF) & (ColOf(F, p) = c) THEN
        IF (p >= F.h0) & (p < F.h1) THEN beg := F.h0; end := F.h1; r := TRUE ELSE r := Target(F, p, beg, end) END
      END
    END
    RETURN r
  END Under;

  PROCEDURE Passes(F: Frame; M: Viewers.Hover);   (* the pointer goes by *)
    VAR a, b: INTEGER;
  BEGIN
    IF F.kind >= tool THEN
      IF M.V = F.V THEN IF Under(F, M.x, M.y, a, b) THEN Light(F, a, b, TRUE) ELSIF F.hm THEN Light(F, -1, -1, TRUE) END
      ELSIF F.hm THEN Light(F, -1, -1, TRUE)
      END
    END
  END Passes;

  PROCEDURE Step(F: Frame; p, d: INTEGER; VAR beg, end: INTEGER): BOOLEAN;   (* the first command after p (d = 1), or the last one before p (d = -1) *)
    VAR r: BOOLEAN; ch, last: CHAR;
  BEGIN r := FALSE;
    IF d > 0 THEN last := " "; IF p > 0 THEN last := Texts.At(F.text, p - 1) END;
      WHILE ~r & (p < F.text.len) DO ch := Texts.At(F.text, p);
        IF ((ch = 22X) OR InWord(ch) & ~InWord(last) & (last # ".")) THEN IF Target(F, p, beg, end) THEN r := beg = p END END;
        last := ch; INC(p)
      END
    ELSE
      WHILE ~r & (p > 0) DO DEC(p); ch := Texts.At(F.text, p); last := " "; IF p > 0 THEN last := Texts.At(F.text, p - 1) END;
        IF ((ch = 22X) OR InWord(ch) & ~InWord(last) & (last # ".")) THEN IF Target(F, p, beg, end) THEN r := beg = p END END
      END
    END
    RETURN r
  END Step;

  PROCEDURE Last(F: Frame): INTEGER;   (* the end of what can be seen *)
    VAR p: INTEGER;
  BEGIN p := NextLine(F, Down(F, F.org, Rows(F) - 1)); IF p < 0 THEN p := F.text.len END; RETURN p
  END Last;

  PROCEDURE Walk(F: Frame; c: INTEGER);   (* the arrows, in a tool: to the next command; where there is none in sight the text moves *)
    VAR d, p, l, a, b, x, y, k, col: INTEGER; ok, near: BOOLEAN;
  BEGIN
    IF (F.h0 >= 0) & ((F.h0 < F.org) OR (F.h0 >= Last(F))) THEN Light(F, -1, -1, FALSE) END;   (* it was moved out of sight *)
    d := 1; IF (c = 1019) OR (c = 1021) OR (c = 1092) OR (c = 1123) THEN d := -1 END; near := (c = 1019) OR (c = 1020);
    IF c = 1092 THEN F.org := Up(F, F.org, Rows(F) - 2) ELSIF c = 1093 THEN F.org := Down(F, F.org, Rows(F) - 2) ELSIF c = 1122 THEN F.org := 0 ELSIF c = 1123 THEN F.org := Up(F, LineAt(F, F.text.len), Rows(F) - 2) END;
    IF (c = 1092) OR (c = 1093) OR (c = 1122) THEN p := F.org; d := 1 ELSIF c = 1123 THEN p := F.text.len ELSIF F.h0 < 0 THEN IF d > 0 THEN p := F.org ELSE p := Last(F) END ELSIF d > 0 THEN p := F.h1 ELSE p := F.h0 END;
    l := -1; col := 0; IF near & (F.h0 >= 0) THEN l := LineAt(F, F.h0); IF F.goal < 0 THEN F.goal := ColOf(F, F.h0) END; col := F.goal END;
    ok := Step(F, p, d, a, b); WHILE ok & near & (l >= 0) & (LineAt(F, a) = l) DO IF d > 0 THEN p := b ELSE p := a END; ok := Step(F, p, d, a, b) END;
    IF ok & near & (l >= 0) THEN   (* the one of that line nearest to the column *)
      l := LineAt(F, a); x := a; y := b; k := ABS(ColOf(F, a) - col);
      WHILE ok DO IF d > 0 THEN p := y ELSE p := x END; ok := Step(F, p, d, x, y); IF ok THEN ok := LineAt(F, x) = l END; IF ok THEN IF ABS(ColOf(F, x) - col) < k THEN k := ABS(ColOf(F, x) - col); a := x; b := y END END END; ok := TRUE
    END;
    IF ok & (a >= F.org) & (a < Last(F)) THEN Light(F, a, b, FALSE); IF (c = 1019) OR (c = 1020) OR (c = 1021) OR (c = 1022) OR (c = 9) THEN Show(F, a) END
    ELSIF d > 0 THEN IF Last(F) < F.text.len THEN F.org := Down(F, F.org, 3) END
    ELSE F.org := Up(F, F.org, 3)
    END; Viewers.Touch(F.V)
  END Walk;

  PROCEDURE LogFrame(): Frame;   (* the frame that shows the log, or NIL *)
    VAR t: INTEGER; V: Viewers.Viewer; F, r: Frame;
  BEGIN r := NIL; FOR t := 0 TO 1 DO V := Viewers.First(t); WHILE V # NIL DO IF V.body IS Frame THEN F := V.body(Frame); IF F.text = Oberon.Log THEN r := F END END; V := Viewers.Next(V) END END; RETURN r
  END LogFrame;

  PROCEDURE Enter(F: Frame);   (* in the log: the command of this line is called *)
    VAR S: Texts.Scanner; i, p: INTEGER; ok: BOOLEAN; s: ARRAY 4 OF CHAR;
  BEGIN Texts.OpenScanner(S, F.text, Texts.LineOf(F.text, F.car)); Texts.Scan(S); p := S.R.pos - ORD(~S.R.eot); i := 0;
    IF (S.class = Texts.Name) & (S.line = 0) THEN WHILE (S.s[i] # 0X) & (S.s[i] # ".") DO INC(i) END END;
    IF Texts.At(F.text, F.text.len - 1) # Texts.LF THEN s[0] := Texts.LF; Texts.InsertChars(F.text, F.text.len, s, 1) END; SetCaret(F, F.text.len);
    IF (S.class # Texts.Inval) & (S.line = 0) THEN
      IF (S.class = Texts.Name) & (Kern.Info(S.s) >= 0) THEN ok := Oberon.Call("System.Open", F.V, F.text, S.beg)
      ELSIF (S.class = Texts.Name) & (S.s[i] = ".") & (i > 0) THEN ok := Oberon.Call(S.s, F.V, F.text, p)
      ELSE Oberon.Say("  (a command is like Hello.Do; there are more in System.Tool)")
      END
    END
  END Enter;

  PROCEDURE Click(F: Frame; M: Viewers.Mouse);
    VAR p, a, b, k: INTEGER;
  BEGIN
    IF M.first THEN F.px := M.x; F.py := M.y; F.qy := M.y; F.pulled := FALSE; F.sweep := FALSE; F.arm := FALSE;
      IF (M.keys = Viewers.LEFT) & (M.mods = 0) & (F.kind >= tool) THEN IF Under(F, M.x, M.y, a, b) THEN F.arm := TRUE; Light(F, a, b, TRUE) END END;   (* in a tool, and in the log: a plain click calls *)
      F.sbar := (M.x < F.X + BAR - 2) & (M.keys = Viewers.LEFT) END;
    IF F.arm & (ABS(M.x - F.px) + ABS(M.y - F.py) >= 8) THEN F.arm := FALSE; p := Pos(F, F.px, F.py); Viewers.SetFocus(F); Put(F, p, FALSE); F.a0 := p; F.a1 := p END;   (* no, it is a selection *)
    IF F.arm THEN IF M.last & (M.clicks = 1) THEN Execute(F, F.h0) END
    ELSIF F.sbar THEN k := M.y - F.Y; IF k < 0 THEN k := 0 ELSIF k > F.H THEN k := F.H END;
      F.org := LineAt(F, FLOOR(FLT(F.text.len) * FLT(k) / FLT(F.H + 1))); Viewers.Touch(F.V)
    ELSIF (M.keys = Viewers.LEFT) & ~ODD(M.mods DIV Viewers.CTRL) & ~F.sweep THEN
      p := Pos(F, M.x, M.y);
      IF M.first THEN Viewers.SetFocus(F);
        IF ODD(M.mods) THEN Put(F, p, TRUE); F.a0 := F.mark; F.a1 := F.mark
        ELSIF M.clicks = 2 THEN SelectWord(F, p)
        ELSIF M.clicks = 3 THEN a := Texts.LineOf(F.text, p); b := Texts.EndOf(F.text, p); IF b < F.text.len THEN INC(b) END; F.mark := a; Put(F, b, TRUE); F.a0 := a; F.a1 := b
        ELSE Put(F, p, FALSE); F.a0 := p; F.a1 := p
        END; F.goal := -1
      ELSIF (M.x # F.px) OR (M.y # F.py) THEN   (* dragged: from what was there at the press *)
        IF p < F.a0 THEN F.mark := F.a1; Put(F, p, TRUE) ELSIF p > F.a1 THEN F.mark := F.a0; Put(F, p, TRUE) ELSE F.mark := F.a0; Put(F, F.a1, TRUE) END;
        IF ~M.last THEN IF M.y < F.Y + 4 THEN F.org := Up(F, F.org, 1) ELSIF M.y > F.Y + F.H - 4 THEN F.org := Down(F, F.org, 1) END END
      END
    ELSE F.sweep := TRUE;
      k := (M.y - F.qy) DIV Viewers.f.h; IF (k < 0) & (M.y - F.qy > -Viewers.f.h) THEN k := 0 ELSIF k < 0 THEN k := -((F.qy - M.y) DIV Viewers.f.h) END;   (* pulled up or down: the text goes with the pointer *)
      IF k # 0 THEN F.qy := F.qy + k * Viewers.f.h; F.pulled := TRUE; IF k > 0 THEN F.org := Up(F, F.org, k) ELSE F.org := Down(F, F.org, -k) END; Viewers.Touch(F.V) END;
      IF M.last & ~F.pulled & (ABS(M.x - F.px) + ABS(M.y - F.py) < 8) THEN Execute(F, Pos(F, M.x - Viewers.f.w DIV 2, M.y)) END
    END
  END Click;

  PROCEDURE CopyClip(F: Frame);
    VAR a, b: INTEGER;
  BEGIN a := F.car; b := F.mark; IF a > b THEN a := F.mark; b := F.car END; IF a < b THEN clip := Texts.Copy(F.text, a, b) END
  END CopyClip;

  PROCEDURE Word(F: Frame; pos, d: INTEGER): INTEGER;   (* the next place where a word begins or ends *)
  BEGIN
    IF d < 0 THEN WHILE (pos > 0) & ~InWord(Texts.At(F.text, pos - 1)) DO DEC(pos) END; WHILE (pos > 0) & InWord(Texts.At(F.text, pos - 1)) DO DEC(pos) END
    ELSE WHILE (pos < F.text.len) & ~InWord(Texts.At(F.text, pos)) DO INC(pos) END; WHILE InWord(Texts.At(F.text, pos)) DO INC(pos) END
    END
    RETURN pos
  END Word;

  PROCEDURE Again*(F: Frame): BOOLEAN;   (* the selection, once more after the caret, then from the start *)
    VAR s: ARRAY 200 OF CHAR; R: Texts.Reader; n, p: INTEGER;
  BEGIN n := 0; p := -1;
    IF (Oberon.sel.text # NIL) & (Oberon.sel.beg < Oberon.sel.end) THEN
      Texts.OpenReader(R, Oberon.sel.text, Oberon.sel.beg); WHILE (n < 200) & (R.pos < Oberon.sel.end) DO Texts.Read(R, s[n]); INC(n) END;
      p := Texts.Search(F.text, F.car, s, n); IF p < 0 THEN p := Texts.Search(F.text, 0, s, n) END; IF p >= 0 THEN SetSelection(F, p, p + n) END
    END
    RETURN p >= 0
  END Again;

  PROCEDURE PressText(F: Frame; M: Viewers.Key);
    VAR c, p, k: INTEGER; keep, ctrl, ok: BOOLEAN;
  BEGIN c := M.code; keep := ODD(M.mods); ctrl := ODD(M.mods DIV Viewers.CTRL); p := F.car;
    IF (c # 1019) & (c # 1020) & (c # 1092) & (c # 1093) THEN F.goal := -1 ELSIF F.goal < 0 THEN F.goal := ColOf(F, p) END;
    IF (c = 1139) OR (c = 10) THEN Execute(F, p)
    ELSIF ctrl & (c = 1019) THEN F.org := Up(F, F.org, 1); Viewers.Touch(F.V)
    ELSIF ctrl & (c = 1020) THEN F.org := Down(F, F.org, 1); Viewers.Touch(F.V)
    ELSIF (c >= 32) & (c < 127) THEN Type(F, c)
    ELSIF c = 1066 THEN IF F.text = Oberon.Log THEN Enter(F) ELSE Return(F) END
    ELSIF c = 9 THEN Type(F, 32); IF ODD(ColOf(F, F.car)) THEN Type(F, 32) END
    ELSIF c = 1067 THEN IF F.car # F.mark THEN CutSelection(F) ELSIF p > 0 THEN Texts.Delete(F.text, Texts.Before(F.text, p), p) END; SetCaret(F, F.car)
    ELSIF c = 1112 THEN IF F.car # F.mark THEN CutSelection(F) ELSE Texts.Delete(F.text, p, Texts.After(F.text, p)) END; SetCaret(F, F.car)
    ELSIF c = 1021 THEN IF ctrl THEN p := Word(F, p, -1) ELSE p := Texts.Before(F.text, p) END; Put(F, p, keep); Show(F, p)
    ELSIF c = 1022 THEN IF ctrl THEN p := Word(F, p, 1) ELSE p := Texts.After(F.text, p) END; Put(F, p, keep); Show(F, p)
    ELSIF (c = 1019) OR (c = 1092) THEN k := 1; IF c = 1092 THEN k := Rows(F) - 2 END; p := InLine(F, Up(F, LineAt(F, p), k), F.goal); Put(F, p, keep); Show(F, p)
    ELSIF (c = 1020) OR (c = 1093) THEN k := 1; IF c = 1093 THEN k := Rows(F) - 2 END; p := InLine(F, Down(F, LineAt(F, p), k), F.goal); Put(F, p, keep); Show(F, p)
    ELSIF c = 1122 THEN IF ctrl THEN p := 0 ELSE p := LineAt(F, p) END; Put(F, p, keep); Show(F, p)
    ELSIF c = 1123 THEN IF ctrl THEN p := F.text.len ELSE p := InLine(F, LineAt(F, p), 100000) END; Put(F, p, keep); Show(F, p)
    ELSIF c = 1 THEN F.mark := 0; Put(F, F.text.len, TRUE)
    ELSIF c = 3 THEN CopyClip(F)
    ELSIF c = 24 THEN CopyClip(F); CutSelection(F); SetCaret(F, F.car)
    ELSIF c = 22 THEN IF clip # NIL THEN CutSelection(F); Texts.Insert(F.text, F.car, clip); SetCaret(F, F.car) END
    ELSIF c = 26 THEN p := Texts.Undo(F.text); IF p >= 0 THEN SetCaret(F, p) END
    ELSIF c = 6 THEN IF ~Again(F) THEN Oberon.Say("not found") END
    ELSIF c = 19 THEN ok := Oberon.Call("Edit.Store", F.V, NIL, 0)
    ELSIF c = 1111 THEN Put(F, F.car, FALSE)
    END
  END PressText;

  PROCEDURE Press(F: Frame; M: Viewers.Key);
    VAR c, p, k: INTEGER; keep, ctrl, ok: BOOLEAN;
  BEGIN c := M.code;
    IF F.kind = tool THEN
      IF (c >= 32) & (c < 127) THEN IF LogFrame() = NIL THEN ok := Oberon.Call("System.OpenLog", NIL, NIL, 0) END;   (* a tool is not written: into the log *)
        F := LogFrame(); IF F # NIL THEN Viewers.SetFocus(F); SetCaret(F, F.text.len) ELSE c := 0 END
      ELSIF ~ODD(M.mods DIV Viewers.CTRL) & ((c >= 1019) & (c <= 1022) OR (c = 1092) OR (c = 1093) OR (c = 1122) OR (c = 1123) OR (c = 9)) THEN Walk(F, c); IF (c # 1019) & (c # 1020) THEN F.goal := -1 END; c := 0
      ELSIF (c = 1066) OR (c = 1139) OR (c = 10) THEN IF F.h0 >= 0 THEN Execute(F, F.h0) END; c := 0
      ELSIF (c = 1067) OR (c = 1112) OR (c = 24) OR (c = 22) OR (c = 26) OR (c = 19) THEN c := 0
      END
    END;
    IF c # 0 THEN PressText(F, M) END
  END Press;

  (* ---------- messages ---------- *)

  PROCEDURE Changed(F: Frame; M: Update);   (* the text was changed, here or in another viewer *)
    VAR n, i: INTEGER; end: BOOLEAN; p: ARRAY 3 OF INTEGER;
  BEGIN
    IF F.text = M.text THEN
      n := M.end - M.beg; p[0] := F.org; p[1] := F.car; p[2] := F.mark; end := FALSE;
      FOR i := 0 TO 2 DO
        IF M.op = Texts.insert THEN IF (p[i] > M.beg) OR (p[i] = M.beg) & (i > 0) THEN p[i] := p[i] + n END
        ELSIF p[i] >= M.end THEN p[i] := p[i] - n ELSIF p[i] > M.beg THEN p[i] := M.beg
        END
      END;
      IF M.beg < F.h1 THEN F.h0 := -1; F.h1 := -1 END;
      F.org := p[0]; F.car := p[1]; F.mark := p[2]; IF F.org > F.text.len THEN F.org := F.text.len END;
      IF F.org # 0 THEN F.org := LineAt(F, F.org) END;
      IF (F.kind = log) & F.tail & (M.op = Texts.insert) & (M.end = F.text.len) THEN Show(F, F.text.len); F.tail := TRUE END;
      Viewers.Touch(F.V)
    END
  END Changed;

  PROCEDURE New*(T: Texts.Text; kind: INTEGER; file: ARRAY OF CHAR): Frame;
    VAR F: Frame; i: INTEGER;
  BEGIN NEW(F); F.text := T; F.kind := kind; F.handle := handler; F.n := 1; F.tail := kind = log; F.goal := -1; F.h0 := -1; F.h1 := -1; F.hm := FALSE; F.arm := FALSE;
    i := 0; WHILE (i < LEN(file)) & (file[i] # 0X) & (i < 127) DO F.file[i] := file[i]; INC(i) END; F.file[i] := 0X
    RETURN F
  END New;

  PROCEDURE Handle*(B: Viewers.Frame; M: Viewers.Msg);
    VAR F, G: Frame; C: Viewers.Copy;
  BEGIN F := B(Frame);
    IF M IS Viewers.Draw THEN Draw(F)
    ELSIF M IS Viewers.Key THEN Press(F, M(Viewers.Key))
    ELSIF M IS Viewers.Mouse THEN Click(F, M(Viewers.Mouse))
    ELSIF M IS Viewers.Hover THEN Passes(F, M(Viewers.Hover))
    ELSIF M IS Update THEN Changed(F, M(Update))
    ELSIF M IS Viewers.Copy THEN C := M(Viewers.Copy); G := New(F.text, F.kind, F.file); G.org := F.org; G.car := F.car; G.mark := F.car; C.F := G
    ELSIF M IS Viewers.Focus THEN IF (F.V.track = Viewers.USER) & (F.kind # tool) & M(Viewers.Focus).on THEN marked := F END; IF ~M(Viewers.Focus).on & ~F.hm THEN F.h0 := -1; F.h1 := -1 END
    ELSIF M IS Viewers.Close THEN IF marked = F THEN marked := NIL END
    END
  END Handle;

  PROCEDURE SetText*(F: Frame; T: Texts.Text); BEGIN F.text := T; F.org := 0; F.car := 0; F.mark := 0; F.h0 := -1; F.h1 := -1; Viewers.Touch(F.V) END SetText;   (* another text in the same frame *)
  PROCEDURE Unlock*(F: Frame); BEGIN F.kind := plain; F.h0 := -1; F.h1 := -1; F.car := F.org; F.mark := F.org; Viewers.Touch(F.V) END Unlock;   (* a tool becomes a text that can be written *)
  PROCEDURE First*(F: Frame); BEGIN F.h0 := -1; Walk(F, 1122) END First;   (* a tool: its first command lights up, Enter calls it *)

  PROCEDURE Of*(V: Viewers.Viewer): Frame;   (* the text frame of a viewer, NIL = it shows something else *)
    VAR F: Frame;
  BEGIN F := NIL; IF V # NIL THEN IF V.body IS Frame THEN F := V.body(Frame) END END; RETURN F
  END Of;

  PROCEDURE Notify(T: Texts.Text; op, beg, end: INTEGER);
  BEGIN
    IF T = Oberon.sel.text THEN IF (op = Texts.delete) & (beg < Oberon.sel.end) OR (op = Texts.insert) & (beg <= Oberon.sel.beg) THEN Oberon.Select(NIL, 0, 0) END END;
    updateM.text := T; updateM.op := op; updateM.beg := beg; updateM.end := end; Viewers.Send(updateM); updateM.text := NIL
  END Notify;

  PROCEDURE Forget*; BEGIN marked := NIL END Forget;

BEGIN NEW(updateM); handler := Handle; clip := NIL; marked := NIL; Texts.SetNotifier(Notify)
END TextFrames.
