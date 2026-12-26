MODULE System;  (* SYSTEM (23 Dec 2026, Toor7-93): the commands for the viewers, the files and the modules, after Project Oberon.
     Every procedure with a star and without parameters is a command: write System.Watch in the log and press Enter, or click on it in System.Tool.
     Pion & Claude, 23.12.2026 *)

  IMPORT SYSTEM, File, Kern, Modules, Texts, Viewers, Oberon, TextFrames;

  CONST
    MaxFiles = 1500; KEPT = 8;
    TextMenu = "System.Close System.Copy System.Grow Edit.Store"; ModMenu = "System.Close System.Copy System.Grow Edit.Store Compiler.Compile"; SongMenu = "System.Close System.Grow Edit.Store Music.Play Music.Pause Music.Stop";
    ToolMenu = "System.Close System.Grow Edit.Change"; ListMenu = "System.Close System.Grow"; LogMenu = "System.Close System.Grow System.Clear";

  VAR W: Texts.Writer;
    files: ARRAY MaxFiles, 64 OF CHAR; size, ord: ARRAY MaxFiles OF INTEGER; nf: INTEGER;
    kept: ARRAY KEPT OF TextFrames.Frame; keptName: ARRAY KEPT, 64 OF CHAR; nkept: INTEGER;   (* the viewers closed last *)
    asked: INTEGER;   (* when Sure asked *)

  PROCEDURE Str(s: ARRAY OF CHAR); BEGIN Texts.WriteString(W, s) END Str;
  PROCEDURE Num(x, n: INTEGER); BEGIN Texts.WriteInt(W, x, n) END Num;
  PROCEDURE Ln; BEGIN Texts.WriteLn(W) END Ln;
  PROCEDURE End; BEGIN Texts.WriteLn(W); Texts.Append(Oberon.Log, W) END End;

  PROCEDURE Ends(s, e: ARRAY OF CHAR): BOOLEAN;   (* does s end with e? *)
    VAR i, k: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO INC(i) END; k := 0; WHILE (k < LEN(e)) & (e[k] # 0X) DO INC(k) END;
    WHILE (k > 0) & (i > 0) & (s[i - 1] = e[k - 1]) DO DEC(i); DEC(k) END
    RETURN k = 0
  END Ends;

  (* ---------- opening ---------- *)

  PROCEDURE Shown*(name: ARRAY OF CHAR): TextFrames.Frame;   (* the frame that shows this file, NIL = none *)
    VAR t: INTEGER; V: Viewers.Viewer; F, r: TextFrames.Frame;
  BEGIN r := NIL; FOR t := 0 TO 1 DO V := Viewers.First(t); WHILE V # NIL DO F := TextFrames.Of(V); IF (F # NIL) & (r = NIL) THEN IF Modules.Same(F.file, name) THEN r := F END END; V := Viewers.Next(V) END END
    RETURN r
  END Shown;

  PROCEDURE NewViewer*(T: Texts.Text; name, file: ARRAY OF CHAR; track: INTEGER): TextFrames.Frame;   (* a text in a new viewer *)
    VAR F: TextFrames.Frame; V: Viewers.Viewer;
  BEGIN
    IF Ends(name, ".Mod") THEN F := TextFrames.New(T, TextFrames.module, file); V := Viewers.Open(track, -1, name, ModMenu, F)
    ELSIF Ends(name, ".Tool") THEN F := TextFrames.New(T, TextFrames.tool, file); IF file[0] = 0X THEN V := Viewers.Open(track, -1, name, ListMenu, F) ELSE V := Viewers.Open(track, -1, name, ToolMenu, F) END
    ELSIF Ends(name, ".cri") THEN F := TextFrames.New(T, TextFrames.plain, file); V := Viewers.Open(track, -1, name, SongMenu, F)
    ELSE F := TextFrames.New(T, TextFrames.plain, file); V := Viewers.Open(track, -1, name, TextMenu, F)
    END
    RETURN F
  END NewViewer;

  PROCEDURE ShowList*(T: Texts.Text; name: ARRAY OF CHAR);   (* a list (Name.Tool): in the place of the one with the same name, if it is there, else in a new viewer *)
    VAR V: Viewers.Viewer; F, G: TextFrames.Frame; t: INTEGER;
  BEGIN Texts.Clean(T); G := NIL;
    FOR t := 0 TO 1 DO V := Viewers.First(t); WHILE V # NIL DO F := TextFrames.Of(V); IF (F # NIL) & (G = NIL) & Modules.Same(V.name, name) THEN IF (F.kind = TextFrames.tool) & (F.file[0] = 0X) THEN G := F END END; V := Viewers.Next(V) END END;
    IF G # NIL THEN TextFrames.SetText(G, T) ELSE G := NewViewer(T, name, "", Viewers.SYSTEM) END;
    Viewers.SetFocus(G); TextFrames.First(G)
  END ShowList;

  PROCEDURE IsText(T: Texts.Text): BOOLEAN;
    VAR R: Texts.Reader; ch: CHAR; ok: BOOLEAN;
  BEGIN ok := TRUE; Texts.OpenReader(R, T, 0); WHILE ok & (R.pos < 2000) & ~R.eot DO Texts.Read(R, ch); IF (ch = 0X) & ~R.eot THEN ok := FALSE END END; RETURN ok
  END IsText;

  PROCEDURE Fits(T: Texts.Text): BOOLEAN;   (* a tool stands on the right, but if its lines are too long for that, on the left *)
    VAR R: Texts.Reader; u, n, k: INTEGER;
  BEGIN n := 0; k := 0; Texts.OpenReader(R, T, 0); REPEAT Texts.ReadSign(R, u); IF u >= 32 THEN INC(k); IF k > n THEN n := k END ELSE k := 0 END UNTIL R.eot OR (R.pos > 20000)
    RETURN n <= Viewers.Wide(Viewers.SYSTEM) - 2
  END Fits;

  PROCEDURE OpenFile*(name: ARRAY OF CHAR): TextFrames.Frame;   (* the file in a viewer: the one that has it, or a new one; if there is no such file, an empty text *)
    VAR F: TextFrames.Frame; T: Texts.Text; track: INTEGER;
  BEGIN F := Shown(name);
    IF F = NIL THEN
      T := Texts.Open(name); track := Viewers.USER; IF (T # NIL) & Ends(name, ".Tool") THEN IF Fits(T) THEN track := Viewers.SYSTEM END END;
      IF T = NIL THEN T := Texts.New(); Str(name); Str(": a new text"); End END;
      IF IsText(T) THEN F := NewViewer(T, name, name, track) ELSE Str(name); Str(" is not a text"); End END
    END;
    IF F # NIL THEN Viewers.SetFocus(F); IF (F.kind = TextFrames.tool) & (F.h0 < 0) THEN TextFrames.First(F) END END
    RETURN F
  END OpenFile;

  (* ---------- files ---------- *)

  PROCEDURE Show(name: ARRAY OF CHAR);   (* what was written: in a viewer, or in the log for the phone *)
    VAR T: Texts.Text;
  BEGIN IF Oberon.FromPhone() THEN Texts.Append(Oberon.Log, W) ELSE T := Texts.New(); Texts.Append(T, W); ShowList(T, name) END
  END Show;

  PROCEDURE Less(a, b: INTEGER): BOOLEAN;
    VAR i: INTEGER; x, y: CHAR;
  BEGIN i := 0; REPEAT x := files[a][i]; y := files[b][i]; IF (x >= "a") & (x <= "z") THEN x := CHR(ORD(x) - 32) END; IF (y >= "a") & (y <= "z") THEN y := CHR(ORD(y) - 32) END; INC(i) UNTIL (x # y) OR (x = 0X) OR (i = 63); RETURN x < y
  END Less;

  PROCEDURE Match*(s, p: ARRAY OF CHAR; i, k: INTEGER): BOOLEAN;   (* p with * *)
    VAR r: BOOLEAN;
  BEGIN
    WHILE (p[k] # 0X) & (p[k] # "*") & (s[i] = p[k]) DO INC(i); INC(k) END;
    IF p[k] = "*" THEN r := Match(s, p, i, k + 1); WHILE ~r & (s[i] # 0X) DO INC(i); r := Match(s, p, i, k + 1) END ELSE r := (p[k] = 0X) & (s[i] = 0X) END
    RETURN r
  END Match;

  PROCEDURE Sort(l, r: INTEGER);
    VAR i, j, m, t: INTEGER;
  BEGIN i := l; j := r; m := ord[(l + r) DIV 2];
    REPEAT WHILE Less(ord[i], m) DO INC(i) END; WHILE Less(m, ord[j]) DO DEC(j) END; IF i <= j THEN t := ord[i]; ord[i] := ord[j]; ord[j] := t; INC(i); DEC(j) END UNTIL i > j;
    IF l < j THEN Sort(l, j) END; IF i < r THEN Sort(i, r) END
  END Sort;

  PROCEDURE Spaces(s: ARRAY OF CHAR): BOOLEAN; VAR i: INTEGER; BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) & (s[i] # " ") DO INC(i) END; RETURN (i < LEN(s)) & (s[i] = " ") END Spaces;   (* such a name is written "between signs" *)

  PROCEDURE List(folder, pat: ARRAY OF CHAR; home: BOOLEAN);
    VAR i, e, total: INTEGER; n: ARRAY 200 OF CHAR;
  BEGIN nf := 0; i := 0; total := 0;
    REPEAT e := Kern.Entry(folder, i, n); INC(i);
      IF (e >= 0) & (nf < MaxFiles) THEN n[63] := 0X; IF Match(n, pat, 0, 0) THEN size[nf] := e; FOR e := 0 TO 63 DO files[nf][e] := n[e] END; ord[nf] := nf; INC(nf); e := 0 END END
    UNTIL e < 0;
    IF nf > 1 THEN Sort(0, nf - 1) END;
    FOR i := 0 TO nf - 1 DO e := ord[i];
      IF ODD(size[e]) THEN Str("   folder  ") ELSE Num(size[e] DIV 2, 9); Str("  "); total := total + size[e] DIV 2 DIV 1024 END;
      IF Spaces(files[e]) THEN Texts.Write(W, 22X) END; IF ~home THEN Str(folder); IF ~Ends(folder, "/") THEN Str("/") END END; Str(files[e]); IF Spaces(files[e]) THEN Texts.Write(W, 22X) END; Ln
    END;
    Num(nf, 9); Str("  files and folders, "); Num(total, 0); Str(" KB"); Ln; Show("Directory.Tool")
  END List;

  PROCEDURE Directory*;   (* System.Directory   System.Directory *.Mod   System.Directory /EFI *)
    VAR s: ARRAY 128 OF CHAR; i: INTEGER; star: BOOLEAN;
  BEGIN Oberon.Rest(s); star := FALSE; i := 0; WHILE s[i] # 0X DO IF s[i] = "*" THEN star := TRUE END; INC(i) END;
    IF s[0] = 0X THEN List("/PIXIPOGO", "*", TRUE) ELSIF star THEN List("/PIXIPOGO", s, TRUE)
    ELSE i := Kern.Info(s); IF (i >= 0) & ODD(i) THEN List(s, "*", FALSE) ELSE Str(s); Str(" is not a folder"); End END
    END
  END Directory;

  PROCEDURE Print(name: ARRAY OF CHAR);   (* a text for the phone: into the log, at most 40000 bytes *)
    VAR T: Texts.Text; R: Texts.Reader; ch: CHAR;
  BEGIN T := Texts.Open(name);
    IF T = NIL THEN Str(name); Str(": there is no such file"); End
    ELSIF ~IsText(T) THEN Str(name); Str(" is not a text"); End
    ELSE Texts.OpenReader(R, T, 0); Texts.Read(R, ch); WHILE ~R.eot & (R.pos < 40000) DO Texts.Write(W, ch); Texts.Read(R, ch) END; End
    END
  END Print;

  PROCEDURE Kind*(name: ARRAY OF CHAR; VAR cmd: ARRAY OF CHAR): BOOLEAN;   (* the command for a file of this kind, from Kinds.Text: lines like  .mp3  Music.Play *)
    VAR h, c, i: INTEGER; e: ARRAY 16 OF CHAR; ok: BOOLEAN;
  BEGIN ok := FALSE; cmd[0] := 0X; h := File.Open("Kinds.Text");
    IF h >= 0 THEN c := File.Read(h);
      WHILE (c >= 0) & ~ok DO
        WHILE c = 32 DO c := File.Read(h) END; i := 0; IF c = 46 THEN WHILE (c > 32) & (i < 15) DO e[i] := CHR(c); INC(i); c := File.Read(h) END END; e[i] := 0X;
        IF i > 1 THEN IF Ends(name, e) THEN WHILE c = 32 DO c := File.Read(h) END; i := 0; WHILE (c > 32) & (i < LEN(cmd) - 1) DO cmd[i] := CHR(c); INC(i); c := File.Read(h) END; cmd[i] := 0X; ok := i > 0 END END;
        WHILE (c >= 0) & (c # 10) DO c := File.Read(h) END; IF c = 10 THEN c := File.Read(h) END
      END;
      File.Close(h)
    END
    RETURN ok
  END Kind;

  PROCEDURE Open*;   (* System.Open Name: a file, as Kinds.Text says, or as a text in a viewer; of a folder, what is in it *)
    VAR S: Texts.Scanner; i: INTEGER; F: TextFrames.Frame; cmd: ARRAY 64 OF CHAR; ok: BOOLEAN;
  BEGIN Oberon.OpenPar(S);
    IF (S.class = Texts.Name) OR (S.class = Texts.String) THEN
      i := Kern.Info(S.s); IF (i >= 0) & ODD(i) THEN List(S.s, "*", FALSE) ELSIF (i >= 0) & Kind(S.s, cmd) THEN ok := Oberon.Call(cmd, Oberon.Par.vwr, Oberon.Par.text, Oberon.Par.pos) ELSIF Oberon.FromPhone() THEN Print(S.s) ELSE F := OpenFile(S.s) END
    ELSE Str("System.Open: which file?"); End
    END
  END Open;

  PROCEDURE CopyFile*(a, b: ARRAY OF CHAR): BOOLEAN;
    VAR h, g, c: INTEGER; ok: BOOLEAN;
  BEGIN h := File.Open(a); g := -1; IF h >= 0 THEN g := File.Create(b) END; ok := (h >= 0) & (g >= 0);
    IF ok THEN c := File.Read(h); WHILE c >= 0 DO File.Write(g, c); c := File.Read(h) END END; IF h >= 0 THEN File.Close(h) END; IF g >= 0 THEN File.Close(g) END
    RETURN ok & (Kern.Info(a) = Kern.Info(b))
  END CopyFile;

  PROCEDURE Two(what: ARRAY OF CHAR; copy: BOOLEAN);   (* a => b ... ~ *)
    VAR S: Texts.Scanner; a: ARRAY 128 OF CHAR; i: INTEGER; ok, go: BOOLEAN;
  BEGIN
    IF Oberon.Par.text # NIL THEN Texts.OpenScanner(S, Oberon.Par.text, Oberon.Par.pos); Texts.Scan(S); go := TRUE;
      WHILE go & (S.class = Texts.Name) DO
        i := 0; WHILE (S.s[i] # 0X) & (i < 127) DO a[i] := S.s[i]; INC(i) END; a[i] := 0X; Texts.Scan(S);
        IF (S.class = Texts.Char) & (S.c = "=") THEN Texts.Scan(S) END; IF (S.class = Texts.Char) & (S.c = ">") THEN Texts.Scan(S) END;
        IF S.class = Texts.Name THEN ok := Kern.Info(a) >= 0;
          IF ok & copy THEN ok := CopyFile(a, S.s)
          ELSIF ok THEN ok := Kern.Rename(a, S.s)
          END;
          Str(what); Str(" "); Str(a); Str(" => "); Str(S.s); IF ~ok THEN Str("  NO") END; End; Texts.Scan(S)
        ELSE go := FALSE; Str(what); Str(" "); Str(a); Str(": to which name? (a => b)"); End
        END
      END
    END
  END Two;

  PROCEDURE CopyFiles*; BEGIN Two("copied", TRUE) END CopyFiles;
  PROCEDURE RenameFiles*; BEGIN Two("renamed", FALSE) END RenameFiles;

  PROCEDURE DeleteFiles*;   (* System.DeleteFiles a b c ~ ; also an empty folder *)
    VAR S: Texts.Scanner;
  BEGIN
    IF Oberon.Par.text # NIL THEN Texts.OpenScanner(S, Oberon.Par.text, Oberon.Par.pos); Texts.Scan(S);
      WHILE (S.class = Texts.Name) & (S.line = 0) DO Str("deleted "); Str(S.s); IF ~Kern.Delete(S.s) THEN Str("  NO") END; End; Texts.Scan(S) END
    END
  END DeleteFiles;

  PROCEDURE MakeFolder*;
    VAR s: ARRAY 128 OF CHAR;
  BEGIN Oberon.Rest(s); Str("folder "); Str(s); IF ~Kern.MakeDir(s) THEN Str("  NO") END; End
  END MakeFolder;

  (* ---------- viewers ---------- *)

  PROCEDURE Mine(): Viewers.Viewer;   (* the viewer the command is about: the one it was called in, by its title bar; else the one with the caret *)
    VAR V: Viewers.Viewer;
  BEGIN V := Oberon.Par.vwr; IF ((V # NIL) & (Oberon.Par.text # NIL) OR Oberon.FromPhone()) & (Viewers.focus # NIL) THEN V := Viewers.focus.V END; RETURN V
  END Mine;

  PROCEDURE Close*;
    VAR V: Viewers.Viewer; F: TextFrames.Frame; i, k: INTEGER;
  BEGIN V := Mine();
    IF V # NIL THEN F := TextFrames.Of(V);
      IF (F # NIL) & (F.kind # TextFrames.log) THEN
        IF nkept = KEPT THEN FOR i := 1 TO KEPT - 1 DO kept[i - 1] := kept[i]; keptName[i - 1] := keptName[i] END; DEC(nkept) END;
        kept[nkept] := F; FOR k := 0 TO 63 DO keptName[nkept][k] := V.name[k] END; INC(nkept);
        IF F.text.changed & (F.file[0] # 0X) THEN Str(V.name); Str(" was not stored; System.Recall brings it back"); End END
      END;
      Viewers.Shut(V)
    END
  END Close;

  PROCEDURE Recall*;   (* the viewer closed last comes back, as it was *)
    VAR F: TextFrames.Frame; t: INTEGER;
  BEGIN
    IF nkept = 0 THEN Str("nothing was closed"); End
    ELSE DEC(nkept); F := kept[nkept]; kept[nkept] := NIL; t := Viewers.USER; IF F.kind = TextFrames.tool THEN t := Viewers.SYSTEM END;
      F := NewViewer(F.text, keptName[nkept], F.file, t); Viewers.SetFocus(F)
    END
  END Recall;

  PROCEDURE Copy*;   (* a second viewer of the same thing *)
    VAR V, U: Viewers.Viewer; C: Viewers.Copy;
  BEGIN V := Mine(); IF V # NIL THEN NEW(C); C.F := NIL; V.body.handle(V.body, C); IF C.F # NIL THEN U := Viewers.Open(V.track, -1, V.name, V.menu, C.F) END END
  END Copy;

  PROCEDURE Grow*; VAR V: Viewers.Viewer; BEGIN V := Mine(); IF V # NIL THEN Viewers.Full(V) END END Grow;   (* over the whole screen, and back *)
  PROCEDURE Clear*; BEGIN Texts.Delete(Oberon.Log, 0, Oberon.Log.len) END Clear;

  PROCEDURE OpenLog*;
    VAR F: TextFrames.Frame; V: Viewers.Viewer;
  BEGIN F := TextFrames.New(Oberon.Log, TextFrames.log, ""); V := Viewers.Open(Viewers.SYSTEM, -1, "System.Log", LogMenu, F); TextFrames.Show(F, Oberon.Log.len)
  END OpenLog;

  PROCEDURE Violet*; BEGIN Viewers.Colors(0) END Violet;   (* gold on violet, the colours of Byz7 *)
  PROCEDURE Dark*; BEGIN Viewers.Colors(1) END Dark;
  PROCEDURE Light*; BEGIN Viewers.Colors(2) END Light;

  PROCEDURE Letters*;   (* System.Letters 12: how wide the letters are, 7 .. 24 points *)
    VAR S: Texts.Scanner;
  BEGIN Oberon.OpenPar(S); IF (S.class = Texts.Int) & (S.i >= 7) & (S.i <= 24) THEN Viewers.Size(S.i) ELSE Str("System.Letters 7 .. 24"); End END
  END Letters;

  (* ---------- modules ---------- *)

  PROCEDURE ShowModules*;   (* in the order of loading: the cell of the cube (x y z), the name, bytes of code, of variables, how many use it *)
    VAR i, c, a, b, clients: INTEGER;
  BEGIN Str(" x y z  module        code   variables  used by"); Ln;
    FOR i := 0 TO Modules.loaded - 1 DO c := Modules.order[i]; Modules.Range(c, a, b); clients := Modules.clients[c];
      Num(c MOD 7, 2); Num(c DIV 7 MOD 7, 2); Num(c DIV 49, 2); Str("  "); Str(Modules.name[c]); a := 0; WHILE Modules.name[c][a] # 0X DO INC(a) END; WHILE a < 11 DO Texts.Write(W, " "); INC(a) END;
      Num(Modules.code[c], 7); Num(Modules.all[c] - Modules.code[c], 12); Num(clients, 6); Ln
    END;
    Show("Modules.Tool")
  END ShowModules;

  PROCEDURE ShowCommands*;   (* System.ShowCommands System *)
    VAR S: Texts.Scanner; c, i, k, at: INTEGER; n: ARRAY 64 OF CHAR;
  BEGIN Oberon.OpenPar(S);
    IF S.class # Texts.Name THEN Str("System.ShowCommands: of which module?"); End
    ELSE c := Modules.This(S.s);
      IF c < 0 THEN Modules.Say ELSIF c = Modules.CORE THEN Str(S.s); Str(" is in OBERON.ELF and has no commands"); End
      ELSE i := 0; WHILE Modules.Symbol(c, i, n, k, at) DO IF k = 4 THEN Str(S.s); Str("."); Str(n); Ln END; INC(i) END;
        Show("Commands.Tool")
      END
    END
  END ShowCommands;

  PROCEDURE TakeOut*(name: ARRAY OF CHAR): INTEGER;   (* a module out, with its viewers and tasks; see Modules.Free *)
    VAR c, a, b, t, p: INTEGER; V, N: Viewers.Viewer; r: INTEGER;
  BEGIN c := Modules.Find(name); r := 1;
    IF (c >= 0) & (c < Modules.N) THEN r := 2;
      Modules.Range(c, a, b); IF Kern.Runs(a, a + Modules.code[c]) THEN r := 4 END;
      IF (Modules.clients[c] = 0) & (r = 2) THEN
        FOR t := 0 TO 1 DO V := Viewers.First(t); WHILE V # NIL DO N := Viewers.Next(V); p := Kern.Get(SYSTEM.ADR(V.body.handle)); IF (p >= a) & (p < b) THEN Viewers.Shut(V) END; V := N END END;
        Oberon.RemoveOf(a, b); r := Modules.Free(name)
      END
    ELSIF c = Modules.CORE THEN r := 3
    END
    RETURN r
  END TakeOut;

  PROCEDURE Free*;   (* System.Free A B ~ : takes modules out; the next command that needs one loads it again from its file *)
    VAR S: Texts.Scanner; r, i, k, c: INTEGER;
  BEGIN Oberon.OpenPar(S);
    WHILE (S.class = Texts.Name) & (S.line = 0) DO
      r := TakeOut(S.s); Str(S.s);
      IF r = 0 THEN Str(" is out") ELSIF r = 1 THEN Str(" is not loaded") ELSIF r = 3 THEN Str(" is part of OBERON.ELF") ELSIF r = 4 THEN Str(" runs now")
      ELSE Str(" is needed by"); c := Modules.Find(S.s);
        FOR i := 0 TO Modules.loaded - 1 DO r := Modules.order[i]; FOR k := 0 TO Modules.nimp[r] - 1 DO IF Modules.imp[r, k] = c THEN Str(" "); Str(Modules.name[r]) END END END
      END; End; Texts.Scan(S)
    END; r := Modules.Collect()
  END Free;

  PROCEDURE Collect*; VAR n: INTEGER; BEGIN n := Modules.Collect(); n := Kern.Free() DIV 1024; Str("free for texts and records: "); Num(n, 0); Str(" KB"); End END Collect;

  PROCEDURE Watch*;   (* how the system is *)
    VAR i, c, a, b, n, t: INTEGER;
  BEGIN n := Modules.Collect(); n := 0; FOR i := 0 TO Modules.loaded - 1 DO c := Modules.order[i]; Modules.Range(c, a, b); n := n + (b - a) DIV 1024 END;
    Num(Modules.loaded, 0); Str(" modules in the cube, "); Num(n, 0); Str(" KB; "); Num(Kern.Free() DIV 1024, 0); Str(" KB free for texts; ");
    t := Kern.Time() DIV 1000; Str("Toor7 runs for "); Num(t DIV 3600, 0); Str(" h "); Num(t DIV 60 MOD 60, 0); Str(" min"); End
  END Watch;

  PROCEDURE Ask(word: ARRAY OF CHAR);   (* a word for the kernel of Toor7; its answer goes into the log *)
    VAR s: ARRAY 200 OF CHAR; k: INTEGER;
  BEGIN k := Kern.Word(word); WHILE Kern.Answer(k, s) DO Str(s); Ln; INC(k) END; Oberon.Quiet(W)
  END Ask;

  PROCEDURE Kernel*;   (* System.Kernel tasks     System.Kernel stop 5     System.Kernel help *)
    VAR s: ARRAY 200 OF CHAR;
  BEGIN Oberon.Rest(s); IF s[0] = 0X THEN s := "help" END; Ask(s)
  END Kernel;

  PROCEDURE Phone*; BEGIN Ask("server") END Phone;   (* the address and the password for the browser of the phone *)
  PROCEDURE Tasks*; BEGIN Ask("tasks") END Tasks;
  

  PROCEDURE Keep*;   (* the object files of the modules that are loaded, into KEEP/: if one day the Oberon cannot start, it starts with these *)
    VAR i, h, g, c, n: INTEGER; a, b: ARRAY 80 OF CHAR; ok: BOOLEAN;
  BEGIN
    IF Modules.kept THEN Str("these modules are the ones from KEEP/ already"); End
    ELSE n := 0; ok := TRUE; IF Kern.Info("KEEP") < 0 THEN ok := Kern.MakeDir("KEEP") END; b := "KEEP/";
      FOR i := 0 TO Modules.loaded - 1 DO c := Modules.order[i];
        h := 0; WHILE Modules.name[c][h] # 0X DO a[h] := Modules.name[c][h]; b[h + 5] := a[h]; INC(h) END;
        a[h] := "."; a[h + 1] := "O"; a[h + 2] := "b"; a[h + 3] := "j"; a[h + 4] := 0X; FOR g := 0 TO 4 DO b[h + 5 + g] := a[h + g] END;
        IF CopyFile(a, b) THEN INC(n) ELSE ok := FALSE; Str("  "); Str(a); Str("  NO"); End END
      END;
      Num(n, 0); Str(" modules are set aside in KEEP/"); IF ~ok THEN Str(", but not all") END; End
    END
  END Keep;

  PROCEDURE Sure(what: ARRAY OF CHAR): BOOLEAN;   (* texts that were not stored would be lost: the first time they are named, and only a second call does it *)
    VAR V: Viewers.Viewer; F: TextFrames.Frame; t, n: INTEGER;
  BEGIN n := 0;
    FOR t := 0 TO 1 DO V := Viewers.First(t); WHILE V # NIL DO F := TextFrames.Of(V); IF F # NIL THEN IF (F.kind < TextFrames.tool) & F.text.changed & (F.text.len > 0) THEN INC(n); Str("not stored: "); Str(V.name); Ln END END; V := Viewers.Next(V) END END;
    IF (n > 0) & ~((asked > 0) & (Kern.Time() - asked < 20000)) THEN asked := Kern.Time(); Str("  "); Str(what); Str(" once more does it anyway, and they are lost"); End; n := 1 ELSE Texts.Delete(W.buf, 0, W.buf.len); n := 0 END
    RETURN n = 0
  END Sure;

  PROCEDURE Restart*; BEGIN IF Sure("System.Restart") THEN Modules.Again; Oberon.Quit END END Restart;   (* all modules are loaded once more: the new ones too *)
  PROCEDURE Reboot*; BEGIN IF Sure("System.Reboot") THEN Ask("reboot") END END Reboot;
  PROCEDURE Quit*; BEGIN IF Sure("System.Quit") THEN Oberon.Quit END END Quit;   (* closes the Oberon; F1 (the kernel) can start it again: oberon *)

  PROCEDURE Start;
    VAR F: TextFrames.Frame; V: Viewers.Viewer;
  BEGIN Texts.OpenWriter(W); nkept := 0; asked := 0;
    F := TextFrames.New(Oberon.Log, TextFrames.log, ""); V := Viewers.Open(Viewers.SYSTEM, 0, "System.Log", LogMenu, F);
    Str("Oberon, Toor7-101"); IF Modules.kept THEN Str(" - with the modules from KEEP/, because the others did not go") END; End;
    Str("Write a command here and press Enter,"); End; Str("or click on an underlined word anywhere."); End;
    IF Kern.Info("System.Tool") >= 0 THEN F := NewViewer(Texts.Open("System.Tool"), "System.Tool", "System.Tool", Viewers.SYSTEM); V := F.V; Viewers.Moved(V, V.body.X + 1, Viewers.H * 3 DIV 10) END;
    IF Kern.Info("Welcome.Tool") >= 0 THEN F := NewViewer(Texts.Open("Welcome.Tool"), "Welcome.Tool", "Welcome.Tool", Viewers.USER); Viewers.SetFocus(F); TextFrames.First(F) END
  END Start;

BEGIN Start
END System.
