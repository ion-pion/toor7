MODULE Oberon;  (* OBERON (23 Dec 2026, Toor7-93): the heart of the system, after Project Oberon (N. Wirth, J. Gutknecht). There is one loop. It looks at the
     mouse, the keys, the lines from the phone and at the tasks, and calls who must answer. Nothing is started and nothing ends: a command, M.P, is
     a procedure of a module, called from any text; the module stays loaded, with what it knows. A command finds its parameters in the text it was
     called from (Par), and says what it has to say in a text (Log). A mistake in a command is told in the log, and the loop goes on; Ctrl+C stops
     a command that does not end.
     Pion & Claude, 23.12.2026 *)

  IMPORT Out, Kern, Modules, Texts, Viewers;

  TYPE
    Task* = POINTER TO TaskDesc;
    TaskDesc* = RECORD next: Task; every*, due: INTEGER; handle*: Kern.Proc END;   (* called every so many ms, between commands *)

    Reserve = POINTER TO ReserveDesc; ReserveDesc = RECORD b: ARRAY 400000 OF CHAR END;

  VAR
    Log*: Texts.Text; W, O: Texts.Writer;
    Par*: RECORD vwr*: Viewers.Viewer; text*: Texts.Text; pos*: INTEGER END;       (* where the command was called: the viewer (NIL: from the phone), the text, the place after its name *)
    sel*: RECORD text*: Texts.Text; beg*, end*: INTEGER END;                       (* the selection: "^" as a parameter *)
    tasks: Task; quit, inLoop, inCommand: BOOLEAN; mirrored, fails: INTEGER;
    down: BOOLEAN; mode, keys, mx, my, x0, y0, clicks, lastUp, nkeys, times: INTEGER; hit: Viewers.Viewer;   (* the mouse *)
    mouseM: Viewers.Mouse; hoverM: Viewers.Hover; keyM: Viewers.Key;
    current: Task; reserve: Reserve;   (* a piece of memory for the day when there is no other: with it the log can still say so *)

  (* ---------- the log ---------- *)

  PROCEDURE Flush; BEGIN Texts.Append(Log, O) END Flush;
  PROCEDURE Put(c: CHAR); BEGIN IF c # 0DX THEN Texts.Write(O, c); IF c = Texts.LF THEN Flush END END END Put;   (* what the modules say with Out *)

  PROCEDURE Mirror;   (* what is new in the log goes to the kernel too: F1 and the phone show it *)
    VAR R: Texts.Reader; b: ARRAY 512 OF CHAR; n: INTEGER;
  BEGIN
    IF Log.len > mirrored THEN
      Texts.OpenReader(R, Log, mirrored);
      WHILE mirrored < Log.len DO n := 0; WHILE (n < 512) & (mirrored < Log.len) DO Texts.Read(R, b[n]); INC(n); INC(mirrored) END; Kern.Echo(b, n) END
    END;
    IF Log.len > 200000 THEN n := Texts.LineOf(Log, 100000); Texts.Delete(Log, 0, n); mirrored := Log.len ELSIF Log.len < mirrored THEN mirrored := Log.len END
  END Mirror;

  PROCEDURE Quiet*(VAR w: Texts.Writer);   (* into the log, but not back to the kernel, that has just said it *)
  BEGIN Mirror; Texts.Append(Log, w); mirrored := Log.len
  END Quiet;

  PROCEDURE Say*(s: ARRAY OF CHAR); BEGIN Texts.WriteString(W, s); Texts.WriteLn(W); Texts.Append(Log, W) END Say;

  (* ---------- commands ---------- *)

  PROCEDURE Place(a: INTEGER; line: INTEGER): BOOLEAN;   (* "Module.Procedure" of address a; the first with its line and how to go there *)
    VAR s: ARRAY 100 OF CHAR; i, d: INTEGER;
  BEGIN d := Modules.Where(a, s);
    IF d >= 0 THEN
      Texts.WriteString(W, s);
      IF line > 0 THEN Texts.WriteString(W, ", line "); Texts.WriteInt(W, line, 0) ELSE Texts.WriteString(W, " + "); Texts.WriteInt(W, d, 0) END
    END
    RETURN d >= 0
  END Place;

  PROCEDURE Report(k: INTEGER; who: ARRAY OF CHAR);   (* a command, a task or the loop was stopped: k from Kern.Call *)
    VAR why, line, a, b, n, i: INTEGER; s: ARRAY 100 OF CHAR; ok: BOOLEAN;
  BEGIN
    IF Kern.Trap(3) = 2 THEN reserve := NIL; n := Modules.Collect() END;
    Flush; why := Kern.Trap(4) MOD 8; line := Kern.Trap(4) DIV 8; a := Kern.Trap(0);
    IF k = 100 THEN Texts.WriteString(W, "STOPPED with Ctrl+C"); line := 0; why := 0 ELSE Texts.WriteString(W, "TRAP") END;
    IF who[0] # 0X THEN Texts.WriteString(W, " in "); Texts.WriteString(W, who) END; Texts.WriteString(W, ": ");
    IF k = 100 THEN Texts.WriteString(W, "it was at ")
    ELSIF Kern.Trap(3) = 1 THEN Texts.WriteString(W, "a procedure calls itself without end, in "); line := 0
    ELSIF Kern.Trap(3) = 2 THEN Texts.WriteString(W, "no more memory (System.Free takes out a module that holds too much of it), in "); line := 0
    ELSIF k # 7 THEN line := 0;
      IF k = 1 THEN Texts.WriteString(W, "divided by zero, in ") ELSE Texts.WriteString(W, "the memory at "); Texts.WriteHex(W, Kern.Trap(1)); Texts.WriteString(W, " is not ours, in ") END
    ELSIF why = 1 THEN Texts.WriteString(W, "an index outside its array, in ")
    ELSIF why = 2 THEN Texts.WriteString(W, "a pointer that is NIL, in ")
    ELSIF why = 3 THEN Texts.WriteString(W, "not of this type, in ")
    ELSIF why = 4 THEN Texts.WriteString(W, "a CASE without this case, in ")
    ELSIF why = 5 THEN Texts.WriteString(W, "ASSERT, in ")
    ELSIF why = 6 THEN Texts.WriteString(W, "a procedure variable that is NIL, in ")
    ELSE Texts.WriteString(W, "stopped, in ")
    END;
    ok := Place(a, line); IF ~ok THEN Texts.WriteString(W, "the runtime, at "); Texts.WriteHex(W, a) END; Texts.WriteLn(W);
    IF ok & (line > 0) THEN i := Modules.Where(a, s); i := 0; WHILE (s[i] # 0X) & (s[i] # ".") DO INC(i) END; s[i] := 0X;
      Texts.WriteString(W, "    Edit.Open "); Texts.WriteString(W, s); Texts.WriteString(W, ".Mod "); Texts.WriteInt(W, line, 0); Texts.WriteLn(W)
    END;
    n := 0; b := 0;   (* who called it, up to the loop; the same one again and again only once *)
    WHILE n < 12 DO a := Kern.Trap(8 + n); INC(n);
      IF a # b THEN b := a; i := -1; IF a > 4096 THEN i := Modules.Where(a, s) END;
        IF (i < 0) OR Modules.Same(s, "Oberon.Loop") OR Modules.Same(s, "Kern.Call") THEN n := 12 ELSE Texts.WriteString(W, "  called by "); ok := Place(a, 0); Texts.WriteLn(W) END
      END
    END;
    Texts.Append(Log, W)
  END Report;

  PROCEDURE Call*(name: ARRAY OF CHAR; V: Viewers.Viewer; T: Texts.Text; pos: INTEGER): BOOLEAN;   (* the command "Module.Procedure" *)
    VAR m, p: ARRAY 64 OF CHAR; i, k, c, a: INTEGER; ok: BOOLEAN;
  BEGIN ok := FALSE; i := 0; WHILE (i < LEN(name)) & (name[i] # 0X) & (name[i] # ".") & (i < 63) DO m[i] := name[i]; INC(i) END; m[i] := 0X;
    IF (i < LEN(name)) & (name[i] = ".") THEN INC(i); k := 0; WHILE (i < LEN(name)) & (name[i] # 0X) & (k < 63) DO p[k] := name[i]; INC(i); INC(k) END; p[k] := 0X
    ELSE p[0] := 0X
    END;
    c := Modules.This(m);
    IF c < 0 THEN Modules.Say
    ELSE a := Modules.Command(c, p);
      IF a = 0 THEN Texts.WriteString(W, name); Texts.WriteString(W, " is not a command"); Texts.WriteLn(W); Texts.Append(Log, W)
      ELSE
        Par.vwr := V; Par.text := T; Par.pos := pos; inCommand := TRUE; Kern.Arm(TRUE); k := Kern.CallAt(a); Kern.Arm(FALSE); inCommand := FALSE;
        IF k # 0 THEN Report(k, name) ELSE ok := TRUE END; IF k = 100 THEN nkeys := Kern.In(16) END
      END
    END;
    Flush; Mirror; Par.vwr := NIL; Par.text := NIL
    RETURN ok
  END Call;

  PROCEDURE Select*(T: Texts.Text; beg, end: INTEGER); BEGIN sel.text := T; sel.beg := beg; sel.end := end END Select;

  PROCEDURE OpenPar*(VAR S: Texts.Scanner);   (* the parameters of the command: after its name, or in the selection if it says ^ ; the first one is scanned *)
  BEGIN
    IF Par.text = NIL THEN Texts.OpenScanner(S, Log, Log.len); S.class := Texts.Inval
    ELSE Texts.OpenScanner(S, Par.text, Par.pos); Texts.Scan(S);
      IF (S.class = Texts.Char) & (S.c = "^") & (S.line = 0) & (sel.text # NIL) & (sel.beg < sel.end) THEN Texts.OpenScanner(S, sel.text, sel.beg); Texts.Scan(S) END;
      IF S.line # 0 THEN S.class := Texts.Inval END
    END
  END OpenPar;

  PROCEDURE FromPhone*(): BOOLEAN; BEGIN RETURN (Par.vwr = NIL) & (Par.text # NIL) END FromPhone;   (* a line, not a click: what is long goes into the log, a viewer would not be seen *)

  PROCEDURE Rest*(VAR s: ARRAY OF CHAR);   (* the parameters as they are written: up to the end of the line, to ~ or to three spaces *)
    VAR R: Texts.Reader; ch: CHAR; i: INTEGER; end: BOOLEAN;
  BEGIN i := 0;
    IF Par.text # NIL THEN Texts.OpenReader(R, Par.text, Par.pos); Texts.Read(R, ch); WHILE ch = " " DO Texts.Read(R, ch) END;
      end := FALSE;
      WHILE (ch >= " ") & (ch # "~") & (i < LEN(s) - 1) & ~end DO s[i] := ch; INC(i); IF i > 2 THEN end := (ch = " ") & (s[i - 2] = " ") & (s[i - 3] = " ") END; Texts.Read(R, ch) END;
      WHILE (i > 0) & (s[i - 1] = " ") DO DEC(i) END
    END; s[i] := 0X
  END Rest;

  (* ---------- tasks ---------- *)

  PROCEDURE NewTask*(h: Kern.Proc; every: INTEGER): Task;
    VAR T: Task;
  BEGIN NEW(T); T.handle := h; T.every := every; RETURN T
  END NewTask;

  PROCEDURE Remove*(T: Task);
    VAR U: Task;
  BEGIN IF tasks = T THEN tasks := T.next ELSE U := tasks; WHILE (U # NIL) & (U.next # T) DO U := U.next END; IF U # NIL THEN U.next := T.next END END
  END Remove;

  PROCEDURE Install*(T: Task); BEGIN Remove(T); T.next := tasks; tasks := T; T.due := Kern.Time() + T.every END Install;

  PROCEDURE RemoveOf*(from, to: INTEGER);   (* the tasks of the module that lies there *)
    VAR T, N: Task;
  BEGIN T := tasks; WHILE T # NIL DO N := T.next; IF (Kern.Adr(T.handle) >= from) & (Kern.Adr(T.handle) < to) THEN Remove(T) END; T := N END
  END RemoveOf;

  PROCEDURE Tasks;
    VAR k: INTEGER;
  BEGIN current := tasks;
    WHILE current # NIL DO
      IF Kern.Time() - current.due >= 0 THEN current.due := Kern.Time() + current.every; k := Kern.Call(current.handle); IF k # 0 THEN Report(k, "a task (it is taken out)"); Remove(current) END END;
      current := current.next
    END
  END Tasks;

  (* ---------- the mouse, the keys, the lines from the phone ---------- *)

  PROCEDURE Track(first, last: BOOLEAN);
  BEGIN mouseM.x := mx; mouseM.y := my; mouseM.keys := keys; mouseM.mods := Kern.In(5) MOD 8; mouseM.first := first; mouseM.last := last; mouseM.clicks := times; hit.body.handle(hit.body, mouseM)
  END Track;

  PROCEDURE Press(b: INTEGER);
    VAR near: BOOLEAN;
  BEGIN down := TRUE; keys := b; hit := Viewers.This(mx, my);
    near := ABS(mx - x0) + ABS(my - y0) < 8; x0 := mx; y0 := my;
    IF near & (b = Viewers.LEFT) & (Kern.Time() - lastUp < 350) THEN INC(times) ELSE times := 1 END;
    IF Viewers.BorderAt(mx) & (b = Viewers.LEFT) THEN mode := 3 ELSIF hit = NIL THEN mode := 0 ELSIF Viewers.InTitle(hit, my) THEN mode := 1 ELSE mode := 2; Track(TRUE, FALSE) END
  END Press;

  PROCEDURE Release;
    VAR s: ARRAY 64 OF CHAR; ok: BOOLEAN;
  BEGIN down := FALSE; lastUp := Kern.Time();
    IF mode = 3 THEN Viewers.Border(mx)
    ELSIF mode = 2 THEN Track(FALSE, TRUE)
    ELSIF mode = 1 THEN
      IF ABS(mx - x0) + ABS(my - y0) < 8 THEN Viewers.Word(hit, mx, s); IF s[0] # 0X THEN ok := Call(s, hit, NIL, 0) END
      ELSE Viewers.Moved(hit, mx, my)
      END
    END; mode := 0; hit := NIL
  END Release;

  PROCEDURE Mouse(): BOOLEAN;
    VAR x, y, b, c: INTEGER; moved: BOOLEAN;
  BEGIN x := Kern.In(1); y := Kern.In(2); b := Kern.In(4) MOD 8; c := Kern.In(3); IF Kern.In(0) # 0 THEN b := b DIV 2 * 2 + 1 END;
    moved := (x # mx) OR (y # my); mx := x; my := y;
    IF down THEN
      IF b = 0 THEN Release; moved := TRUE ELSIF moved OR (b DIV 2 * 2 > keys) THEN IF b > keys THEN keys := b END; IF mode = 2 THEN Track(FALSE, FALSE) END; moved := TRUE END
    ELSIF b # 0 THEN Press(b); moved := TRUE
    ELSIF c # clicks THEN Press(Viewers.LEFT); Release; moved := TRUE   (* a click between two looks *)
    ELSIF moved THEN hoverM.V := Viewers.Point(mx, my); hoverM.x := mx; hoverM.y := my; Viewers.Send(hoverM); hoverM.V := NIL
    END; clicks := c
    RETURN moved
  END Mouse;

  PROCEDURE NextViewer;   (* F10: the keys go to the next viewer *)
    VAR V: Viewers.Viewer;
  BEGIN V := NIL; IF Viewers.focus # NIL THEN V := Viewers.Next(Viewers.focus.V); IF V = NIL THEN V := Viewers.First(1 - Viewers.focus.V.track) END END;
    IF V = NIL THEN V := Viewers.First(Viewers.USER) END; IF V = NIL THEN V := Viewers.First(Viewers.SYSTEM) END; IF V # NIL THEN Viewers.SetFocus(V.body) END
  END NextViewer;

  PROCEDURE Keys(): BOOLEAN;
    VAR n: INTEGER; any: BOOLEAN; F: Viewers.Frame; V: Viewers.Viewer;
  BEGIN n := Kern.In(16); any := n # nkeys; IF n - nkeys > 32 THEN nkeys := n - 32 END;
    WHILE n - nkeys > 0 DO INC(nkeys); keyM.code := Kern.In(32 + nkeys MOD 32); keyM.mods := Kern.In(5) MOD 8;
      IF keyM.code = 1140 THEN NextViewer
      ELSE
        V := Viewers.This(mx, my); IF (Viewers.focus = NIL) & (V # NIL) THEN Viewers.SetFocus(V.body) END;
        F := Viewers.focus; IF F # NIL THEN F.handle(F, keyM) END
      END
    END
    RETURN any
  END Keys;

  PROCEDURE Lines(): BOOLEAN;   (* a line from the phone or from F1: a command with its parameters, or a word of the kernel *)
    VAR s: ARRAY 400 OF CHAR; T: Texts.Text; S: Texts.Scanner; i: INTEGER; any, ok: BOOLEAN;
  BEGIN any := Kern.Line(s);
    IF any THEN
      Flush; i := 0; WHILE (i < 399) & (s[i] # 0X) DO INC(i) END; Texts.WriteString(W, "> "); Texts.WriteString(W, s); Texts.WriteLn(W); Texts.Append(Log, W);
      T := Texts.New(); s[i] := 0AX; Texts.InsertChars(T, 0, s, i + 1);   (* with its end of line: a command without parameters must not take its own last letter *)
      Texts.OpenScanner(S, T, 0); Texts.Scan(S); i := 0; WHILE (S.s[i] # 0X) & (S.s[i] # ".") DO INC(i) END;
      IF (S.class = Texts.Name) & (S.s[i] = ".") & (i > 0) THEN
        IF Kern.Info(S.s) >= 0 THEN ok := Call("System.Open", NIL, T, 0) ELSE ok := Call(S.s, NIL, T, S.R.pos - 1) END
      ELSIF S.class # Texts.Inval THEN Say("  (a command is like Hello.Do; the words of the kernel are answered before they come here)")
      END
    END
    RETURN any
  END Lines;

  PROCEDURE Quit*; BEGIN quit := TRUE END Quit;

  PROCEDURE Turn;   (* until Quit *)
    VAR busy: BOOLEAN; got: INTEGER;
  BEGIN
    IF inLoop THEN   (* a trap brought us back here: it was not in a command *)
      INC(fails); IF fails > 4 THEN Out.String("Oberon: again and again a trap; everything is loaded once more"); Out.Ln; Modules.Again; quit := TRUE ELSE Report(Kern.Trap(5), "the loop") END; IF Viewers.drawing # NIL THEN Say("  the viewer that could not be drawn is closed"); Viewers.Drop END; down := FALSE; hit := NIL
    END;
    inLoop := TRUE; IF fails <= 4 THEN quit := FALSE END;
    WHILE ~quit DO
      busy := Mouse(); IF Keys() THEN busy := TRUE END; IF Lines() THEN busy := TRUE END; Tasks; Mirror;
      IF Viewers.any THEN Viewers.Show; busy := TRUE END;
      IF Kern.Used() > 6000000 THEN got := Modules.Collect() END; fails := 0;
      IF (reserve = NIL) & (Kern.Free() > 1000000) THEN NEW(reserve) END;
      IF ~busy THEN Kern.Sleep(10) END
    END;
    inLoop := FALSE
  END Turn;

  PROCEDURE Loop*;   (* called once, by Modules *)
  BEGIN
    IF inCommand THEN Say("the loop runs already") ELSE Turn END
  END Loop;

  PROCEDURE Start;
  BEGIN
    Log := Texts.New(); Texts.NoUndo(Log); Texts.OpenWriter(W); Texts.OpenWriter(O); NEW(mouseM); NEW(hoverM); NEW(keyM); NEW(reserve);
    tasks := NIL; inLoop := FALSE; fails := 0; inCommand := FALSE; down := FALSE; mirrored := 0; nkeys := Kern.In(16); times := 0;
    IF ~Viewers.Start() THEN Out.String("Oberon: no screen"); Out.Ln END;
    nkeys := Kern.In(16); clicks := Kern.In(3); mx := Kern.In(1); my := Kern.In(2); Kern.SetSink(Put)
  END Start;

BEGIN Start
END Oberon.
