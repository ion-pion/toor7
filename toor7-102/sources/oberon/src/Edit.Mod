MODULE Edit;  (* EDIT (23 Dec 2026, Toor7-93): the commands for texts. Writing itself is in TextFrames. Pion & Claude *)

  IMPORT Kern, Texts, Viewers, Oberon, TextFrames, System;

  VAR W: Texts.Writer;

  PROCEDURE Str(s: ARRAY OF CHAR); BEGIN Texts.WriteString(W, s) END Str;
  PROCEDURE End; BEGIN Texts.WriteLn(W); Texts.Append(Oberon.Log, W) END End;

  PROCEDURE Mine*(): TextFrames.Frame;   (* the text a command is about: of its own viewer if it was called in the title bar, else the marked one, with the caret *)
    VAR F: TextFrames.Frame;
  BEGIN IF (Oberon.Par.vwr # NIL) & (Oberon.Par.text = NIL) THEN F := TextFrames.Of(Oberon.Par.vwr) ELSE F := TextFrames.marked END; RETURN F
  END Mine;

  PROCEDURE Go*(F: TextFrames.Frame; line, col: INTEGER);   (* the caret to a line (1 ..) and a column (1 ..) *)
    VAR p: INTEGER;
  BEGIN p := Texts.LinePos(F.text, line); WHILE (col > 1) & (Texts.At(F.text, p) # Texts.LF) & (p < F.text.len) DO p := Texts.After(F.text, p); DEC(col) END;
    TextFrames.Middle(F, p); TextFrames.SetCaret(F, p); Viewers.SetFocus(F)
  END Go;

  PROCEDURE Open*;   (* Edit.Open Hello.Mod    Edit.Open Hello.Mod 12    Edit.Open Hello.Mod 12 5 : line, column *)
    VAR S: Texts.Scanner; F: TextFrames.Frame; l: INTEGER;
  BEGIN Oberon.OpenPar(S);
    IF (S.class = Texts.Name) OR (S.class = Texts.String) THEN F := System.OpenFile(S.s);
      IF F # NIL THEN Texts.Scan(S);
        IF (S.class = Texts.Int) & (S.line = 0) THEN l := S.i; Texts.Scan(S); IF (S.class = Texts.Int) & (S.line = 0) THEN Go(F, l, S.i) ELSE Go(F, l, 1) END END
      END
    ELSE Str("Edit.Open: which file?"); End
    END
  END Open;

  PROCEDURE StoreText*(F: TextFrames.Frame): BOOLEAN;
    VAR ok: BOOLEAN;
  BEGIN ok := Texts.Store(F.text, F.file); Viewers.Touch(F.V);
    IF ok THEN Str("stored "); Str(F.file); Str("  "); Texts.WriteInt(W, F.text.len, 0) ELSE Str("NOT stored: "); Str(F.file); Str(" (is the stick full? the old one was not touched)") END; End
    RETURN ok
  END StoreText;

  PROCEDURE Store*;   (* Edit.Store    Edit.Store NewName : the marked text into its file, or into another one, which is its file from now on *)
    VAR S: Texts.Scanner; F: TextFrames.Frame; i: INTEGER; ok: BOOLEAN;
  BEGIN F := Mine();
    IF F = NIL THEN Str("Edit.Store: no text has the caret"); End
    ELSE Oberon.OpenPar(S);
      IF S.class = Texts.Name THEN FOR i := 0 TO 126 DO F.file[i] := S.s[i] END; F.file[127] := 0X; Viewers.Rename(F.V, S.s) END;
      IF F.file[0] = 0X THEN Str("Edit.Store Name: this text has no file yet"); End ELSE ok := StoreText(F) END
    END
  END Store;

  PROCEDURE Take(VAR S: Texts.Scanner; VAR s: ARRAY OF CHAR): INTEGER;   (* a name or a "string" *)
    VAR n: INTEGER;
  BEGIN n := 0; IF (S.class = Texts.Name) OR (S.class = Texts.String) THEN WHILE (n < S.len) & (n < LEN(s)) DO s[n] := S.s[n]; INC(n) END END; RETURN n
  END Take;

  PROCEDURE Search*;   (* Edit.Search word   Edit.Search "some words"   Edit.Search : the selection again; from the caret on, then from the start *)
    VAR S: Texts.Scanner; F: TextFrames.Frame; s: ARRAY 256 OF CHAR; n, p: INTEGER;
  BEGIN F := Mine(); Oberon.OpenPar(S); n := Take(S, s);
    IF F = NIL THEN Str("Edit.Search: no text has the caret"); End
    ELSIF n = 0 THEN IF ~TextFrames.Again(F) THEN Str("not found"); End END
    ELSE p := Texts.Search(F.text, F.car, s, n); IF p < 0 THEN p := Texts.Search(F.text, 0, s, n) END;
      IF p < 0 THEN Str("not found"); End ELSE TextFrames.SetSelection(F, p, p + n) END
    END
  END Search;

  PROCEDURE Replace*;   (* Edit.Replace "old" "new" : everywhere in the marked text; Ctrl+Z takes them back one by one *)
    VAR S: Texts.Scanner; F: TextFrames.Frame; a, b: ARRAY 256 OF CHAR; n, m, p, k: INTEGER;
  BEGIN F := Mine(); Oberon.OpenPar(S); n := Take(S, a); Texts.Scan(S); m := Take(S, b);
    IF (F = NIL) OR (n = 0) OR ~((S.class = Texts.Name) OR (S.class = Texts.String)) THEN Str("Edit.Replace old new: in the text with the caret"); End
    ELSE k := 0; p := Texts.Search(F.text, 0, a, n);
      WHILE p >= 0 DO Texts.Delete(F.text, p, p + n); Texts.InsertChars(F.text, p, b, m); INC(k); p := Texts.Search(F.text, p + m, a, n) END;
      Texts.WriteInt(W, k, 0); Str(" replaced"); End
    END
  END Replace;

  PROCEDURE Line*;   (* Edit.Line 120 : to this line of the marked text;  Edit.Line : which line is the caret in? *)
    VAR S: Texts.Scanner; F: TextFrames.Frame;
  BEGIN F := Mine(); Oberon.OpenPar(S);
    IF F = NIL THEN Str("Edit.Line: no text has the caret"); End ELSIF S.class = Texts.Int THEN Go(F, S.i, 1)
    ELSE Str("line "); Texts.WriteInt(W, Texts.LineNo(F.text, F.car), 0); End
    END
  END Line;

  PROCEDURE Undo*;
    VAR F: TextFrames.Frame; p: INTEGER;
  BEGIN F := Mine(); IF F # NIL THEN p := Texts.Undo(F.text); IF p >= 0 THEN TextFrames.SetCaret(F, p) ELSE Str("nothing to take back"); End END END
  END Undo;

  PROCEDURE New*;   (* an empty text; its name is the first Text1.Text, Text2.Text ... that is still free. Edit.Store OtherName gives it another *)
    VAR F: TextFrames.Frame; n: ARRAY 20 OF CHAR; i, k, d: INTEGER; free: BOOLEAN;
  BEGIN i := 0;
    REPEAT INC(i); n := "Text"; k := 4; d := 1000; WHILE d > i DO d := d DIV 10 END; WHILE d > 0 DO n[k] := CHR(48 + i DIV d MOD 10); INC(k); d := d DIV 10 END;
      n[k] := "."; n[k + 1] := "T"; n[k + 2] := "e"; n[k + 3] := "x"; n[k + 4] := "t"; n[k + 5] := 0X; free := (Kern.Info(n) < 0) & (System.Shown(n) = NIL)
    UNTIL free OR (i = 999);
    F := System.NewViewer(Texts.New(), n, n, Viewers.USER); Viewers.SetFocus(F); TextFrames.SetCaret(F, 0)
  END New;

  PROCEDURE Change*;   (* a tool (Name.Tool) cannot be spoiled by a key; after this it can be written like any text, until it is closed *)
    VAR F: TextFrames.Frame; V: Viewers.Viewer;
  BEGIN F := NIL; V := Oberon.Par.vwr; IF (V # NIL) & (Oberon.Par.text # NIL) THEN V := NIL; IF Viewers.focus # NIL THEN V := Viewers.focus.V END END; F := TextFrames.Of(V);
    IF F = NIL THEN Str("Edit.Change: in the title bar of a tool"); End
    ELSIF F.kind = TextFrames.tool THEN TextFrames.Unlock(F); Viewers.Menu(V, "System.Close System.Copy System.Grow Edit.Store"); Viewers.SetFocus(F); TextFrames.SetCaret(F, F.car);
      Str(V.name); Str(" can be written now; Store keeps it. The right button calls a command."); End
    END
  END Change;

BEGIN Texts.OpenWriter(W)
END Edit.
