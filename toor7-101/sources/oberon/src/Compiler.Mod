MODULE Compiler;  (* COMPILER (23 Dec 2026, Toor7-93): the command around OLLX (XLP ...) and LLX (Llx2): a text becomes a module, in one step and without files in
     between. The new module takes the place of the old one in the cube, if nobody needs the old one: the next command uses the new one.
     Every mistake is a line in the log that is itself a command: click on it and the caret goes there.
     Pion & Claude, 23.12.2026 *)

  IMPORT Kern, Modules, Texts, Viewers, Oberon, TextFrames, System, Edit, XLS, Obj7;

  VAR W: Texts.Writer;

  PROCEDURE Str(s: ARRAY OF CHAR); BEGIN Texts.WriteString(W, s) END Str;
  PROCEDURE End; BEGIN Texts.WriteLn(W); Texts.Append(Oberon.Log, W) END End;

  PROCEDURE OfTheSystem(file: ARRAY OF CHAR): BOOLEAN;   (* X.Mod: is X loaded, and do others need it? *)
    VAR n: ARRAY 64 OF CHAR; i, c: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(file)) & (file[i] # 0X) & (file[i] # ".") & (i < 63) DO n[i] := file[i]; INC(i) END; n[i] := 0X; c := Modules.Find(n)
    RETURN (c >= 0) & (c < Modules.N) & (Modules.clients[c] > 0)
  END OfTheSystem;

  PROCEDURE One*(file: ARRAY OF CHAR): BOOLEAN;
    VAR F: TextFrames.Frame; ok: BOOLEAN; i, t, r, c: INTEGER;
  BEGIN ok := TRUE; IF OfTheSystem(file) & (Kern.Info("KEEP/System.Obj") < 0) THEN System.Keep END;   (* before the first change of the system: what works is set aside *)
    F := System.Shown(file);
    IF F # NIL THEN IF F.text.changed THEN ok := Edit.StoreText(F) END END;
    IF ok THEN
      t := Kern.Time(); ok := Obj7.Make(file); t := Kern.Time() - t;
      IF ok THEN Str("compiled "); Str(Obj7.name); Str("  "); Texts.WriteInt(W, Kern.Info(file) DIV 2, 0); Str(" -> "); Texts.WriteInt(W, Obj7.objSize, 0); Str(" bytes, "); Texts.WriteInt(W, t, 0); Str(" ms"); End;
        c := Modules.Find(Obj7.name);
        IF c >= 0 THEN r := System.TakeOut(Obj7.name);
          IF (r = 2) OR (r = 4) THEN Str("  the old "); Str(Obj7.name); Str(" stays in the cube, "); IF r = 2 THEN Str("others need it") ELSE Str("it runs now") END; Str(". The new one comes with System.Restart"); End
          ELSIF r = 3 THEN Str("  "); Str(Obj7.name); Str(" is part of OBERON.ELF: the new one only counts in a new OBERON.ELF"); End
          END
        END
      ELSIF Obj7.errors > 0 THEN Str(file); Str(": "); Texts.WriteInt(W, Obj7.errors, 0); Str(" mistake(s)"); Texts.WriteLn(W);
        FOR i := 0 TO Obj7.errors - 1 DO Str("  Edit.Open "); Str(file); Str(" "); Texts.WriteInt(W, XLS.errLine[i], 0); Str(" "); Texts.WriteInt(W, XLS.errCol[i], 0); Str("  "); Str(XLS.errMsg[i]); Texts.WriteLn(W) END;
        Texts.Append(Oberon.Log, W); IF F # NIL THEN Edit.Go(F, XLS.errLine[0], XLS.errCol[0]) END
      END
    END
    RETURN ok
  END One;

  PROCEDURE Compile*;   (* Compiler.Compile A.Mod B.Mod ~ (in the order they need each other)   Compiler.Compile * : the marked text   in a title bar: its own text *)
    VAR S: Texts.Scanner; F: TextFrames.Frame; ok: BOOLEAN;
  BEGIN
    IF Oberon.Par.text = NIL THEN F := TextFrames.Of(Oberon.Par.vwr); IF F # NIL THEN ok := One(F.file) END
    ELSE Oberon.OpenPar(S);
      IF (S.class = Texts.Char) & (S.c = "*") THEN F := TextFrames.marked; IF (F # NIL) & (F.file[0] # 0X) THEN ok := One(F.file) ELSE Str("Compiler.Compile *: no text with a file has the caret"); End END
      ELSE ok := TRUE; WHILE ok & (S.class = Texts.Name) DO ok := One(S.s); Texts.Scan(S) END
      END
    END
  END Compile;

BEGIN Texts.OpenWriter(W); Obj7.Quiet
END Compiler.
