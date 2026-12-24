MODULE Bad;  (* tests: a frame whose drawing stops, a task that stops, a body that stops *)
  IMPORT Viewers, Oberon, Texts;
  VAR keep: ARRAY 1000000 OF Viewers.Mouse; h: Viewers.Handler; T: Oberon.Task; n: INTEGER; a: ARRAY 3 OF INTEGER;
  PROCEDURE Handle(F: Viewers.Frame; M: Viewers.Msg); BEGIN IF M IS Viewers.Draw THEN a[n + 5] := 1 END END Handle;
  PROCEDURE Open*; VAR F: Viewers.Frame; V: Viewers.Viewer; BEGIN NEW(F); F.handle := h; V := Viewers.Open(0, -1, "Bad", "System.Close", F) END Open;
  PROCEDURE Step; BEGIN INC(n); IF n > 3 THEN a[n] := n DIV (n - n) END END Step;
  PROCEDURE Task*; BEGIN T := Oberon.NewTask(Step, 20); Oberon.Install(T) END Task;
  PROCEDURE Big*; VAR T: Texts.Text; W: Texts.Writer; i: INTEGER; BEGIN Texts.OpenWriter(W); FOR i := 1 TO 3000000 DO Texts.Write(W, "x") END; Texts.Append(Oberon.Log, W); Oberon.Say("big") END Big;
  PROCEDURE Eat*; VAR F, G: Viewers.Mouse; BEGIN F := NIL; WHILE TRUE DO NEW(G); G.x := 1; T := NIL; keep[n MOD 1000000 DIV 1] := G; INC(n) END END Eat;
BEGIN h := Handle; n := 0
END Bad.
