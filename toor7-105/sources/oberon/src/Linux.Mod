MODULE Linux;  (* LINUX (23 Dec 2026, Toor7-93): programs from outside, called from the Oberon. Toor7 runs a program made for Linux through its bridge; here
     it gets its words, what it says comes into a text of its own, and what is written for it (Linux.Say) goes to its input. So the programs of
     Linux are reached from the Oberon, and no Unix shell is needed between them. The fairies (programs of Toor7) are started the same way.
     A program runs beside the Oberon; when it ends, its text says so.
     Pion & Claude, 23.12.2026 *)

  IMPORT Kern, Modules, Texts, Viewers, Oberon, TextFrames, System;

  CONST NJ = 8;

  VAR
    W: Texts.Writer; task: Oberon.Task;
    id, in, out: ARRAY NJ OF INTEGER;          (* the programs that run: number, its input, its output; id < 0: a free place *)
    text: ARRAY NJ OF Texts.Text; name: ARRAY NJ, 64 OF CHAR; col: ARRAY NJ OF INTEGER; esc: ARRAY NJ OF INTEGER;
    last: INTEGER;                             (* the one started last: Say and Stop are for it *)
    words: ARRAY 2048 OF CHAR; b: ARRAY 4096 OF CHAR;

  PROCEDURE Str(s: ARRAY OF CHAR); BEGIN Texts.WriteString(W, s) END Str;
  PROCEDURE End; BEGIN Texts.WriteLn(W); Texts.Append(Oberon.Log, W) END End;

  PROCEDURE Out(j, n: INTEGER);   (* b[0..n) came from program j; what only moves a cursor or gives colours is left out *)
    VAR i, k, u: INTEGER; o: ARRAY 4096 OF CHAR;
  BEGIN k := 0;
    FOR i := 0 TO n - 1 DO u := ORD(b[i]);
      IF esc[j] = 1 THEN IF u = 91 THEN esc[j] := 2 ELSE esc[j] := 0 END
      ELSIF esc[j] = 2 THEN IF (u >= 64) & (u <= 126) THEN esc[j] := 0 END
      ELSIF u = 27 THEN esc[j] := 1
      ELSIF (u >= 32) OR (u = 10) OR (u = 9) THEN o[k] := b[i]; INC(k)
      END
    END;
    Texts.InsertChars(text[j], text[j].len, o, k);
    IF (text[j].len > 1000000) & (text[j] # Oberon.Log) THEN Texts.Delete(text[j], 0, 500000) END; Texts.Clean(text[j])
  END Out;

  PROCEDURE Listen;   (* the task: what the programs say *)
    VAR j, n, k, s: INTEGER;
  BEGIN
    FOR j := 0 TO NJ - 1 DO
      IF id[j] >= 0 THEN k := 0;
        REPEAT n := Kern.ReadPipe(out[j], b); IF n > 0 THEN Out(j, n) END; INC(k) UNTIL (n <= 0) OR (k = 16);
        s := Kern.State(id[j]);
        IF (s >= 0) & (n <= 0) THEN
          Kern.ClosePipe(out[j]); IF in[j] >= 0 THEN Kern.ClosePipe(in[j]) END; id[j] := -1;
          IF (text[j].len > 0) & (Texts.At(text[j], text[j].len - 1) # Texts.LF) THEN Texts.WriteLn(W) END;
          IF s >= 256 THEN Str("[stopped]") ELSIF s = 0 THEN Str("[ended]") ELSE Str("[ended with "); Texts.WriteInt(W, s, 0); Str("]") END; Texts.WriteLn(W); Texts.Append(text[j], W); Texts.Clean(text[j])
        END
      END
    END
  END Listen;

  PROCEDURE Words(VAR s: ARRAY OF CHAR; VAR n, count: INTEGER);   (* a line -> words, each with 0X; "two words" is one *)
    VAR i: INTEGER; q: BOOLEAN;
  BEGIN i := 0; n := 0; count := 0;
    WHILE s[i] # 0X DO
      WHILE s[i] = " " DO INC(i) END;
      IF s[i] # 0X THEN q := FALSE;
        WHILE (s[i] # 0X) & (q OR (s[i] # " ")) DO IF s[i] = 22X THEN q := ~q ELSIF n < LEN(words) - 2 THEN words[n] := s[i]; INC(n) END; INC(i) END;
        words[n] := 0X; INC(n); INC(count)
      END
    END
  END Words;

  PROCEDURE Shown(T: Texts.Text): BOOLEAN;
    VAR t: INTEGER; V: Viewers.Viewer; F: TextFrames.Frame; r: BOOLEAN;
  BEGIN r := FALSE; FOR t := 0 TO 1 DO V := Viewers.First(t); WHILE V # NIL DO F := TextFrames.Of(V); IF F # NIL THEN IF F.text = T THEN r := TRUE END END; V := Viewers.Next(V) END END; RETURN r
  END Shown;

  PROCEDURE Start;
    VAR s: ARRAY 1024 OF CHAR; n, count, r, j, k: INTEGER; F: TextFrames.Frame; V: Viewers.Viewer; nm: ARRAY 64 OF CHAR;
  BEGIN Oberon.Rest(s); Words(s, n, count); j := 0; WHILE (j < NJ) & (id[j] >= 0) DO INC(j) END;
    IF count = 0 THEN Str("Linux.Run program words"); End
    ELSIF j = NJ THEN Str("8 programs run already: Linux.Stop"); End
    ELSE
      r := Kern.Start(words, n, count);
      IF r < 0 THEN Str(words); IF r = -1 THEN Str(": there is no such file") ELSIF r = -2 THEN Str(": is not a program") ELSE Str(": no room for it") END; End
      ELSE
        id[j] := r MOD 64; in[j] := r DIV 64 MOD 16; out[j] := r DIV 1024; last := j; esc[j] := 0;
        k := 0; n := 0; WHILE words[k] # 0X DO IF words[k] = "/" THEN n := 0 ELSIF n < 58 THEN nm[n] := words[k]; INC(n) END; INC(k) END; nm[n] := 0X; name[j] := nm;
        (* the text of the same program is used again *)
        IF Oberon.FromPhone() THEN text[j] := Oberon.Log   (* for the phone: into the log *)
        ELSIF (text[j] = NIL) OR (text[j] = Oberon.Log) OR ~Shown(text[j]) THEN
          k := 0; WHILE (k < NJ) & ((text[k] = NIL) OR (text[k] = Oberon.Log) OR (id[k] >= 0) OR ~Shown(text[k])) DO INC(k) END;
          IF k < NJ THEN text[j] := text[k]; IF k # j THEN text[k] := NIL END ELSE text[j] := NIL END
        END;
        IF text[j] = NIL THEN text[j] := Texts.New(); Texts.NoUndo(text[j]);
          F := TextFrames.New(text[j], TextFrames.log, ""); V := Viewers.Open(Viewers.USER, -1, "Linux.Text", "System.Close System.Copy System.Grow Linux.Stop Edit.Store", F)
        END;
        IF text[j] # Oberon.Log THEN Str("> "); Str(s); Texts.WriteLn(W); Texts.Append(text[j], W); Texts.Clean(text[j]) END
      END
    END
  END Start;

  PROCEDURE Run*; BEGIN Start END Run;   (* Linux.Run LLX.ELF -h     Linux.Run /disk/a/b.elf "two words" *)

  PROCEDURE Say*;   (* Linux.Say 2+2 : a line for the program started last *)
    VAR s: ARRAY 1024 OF CHAR; n, r: INTEGER;
  BEGIN Oberon.Rest(s); n := 0; WHILE s[n] # 0X DO INC(n) END; s[n] := 0AX; INC(n);
    IF (last < 0) OR (id[last] < 0) THEN Str("Linux.Say: no program runs"); End
    ELSE r := Kern.WritePipe(in[last], s, 0, n); IF r < 0 THEN Str("Linux.Say: it does not listen"); End ELSE Texts.InsertChars(text[last], text[last].len, s, n) END
    END
  END Say;

  PROCEDURE Eof*; BEGIN IF (last >= 0) & (id[last] >= 0) & (in[last] >= 0) THEN Kern.ClosePipe(in[last]); in[last] := -1 END END Eof;   (* nothing more comes for it (as Ctrl+D) *)

  PROCEDURE Stop*;   (* the program started last, or the one of this viewer *)
    VAR j, k: INTEGER; F: TextFrames.Frame;
  BEGIN j := last; F := NIL; IF Oberon.Par.text = NIL THEN F := TextFrames.Of(Oberon.Par.vwr) END;
    IF F # NIL THEN FOR k := 0 TO NJ - 1 DO IF (text[k] = F.text) & (id[k] >= 0) THEN j := k END END END;
    IF (j < 0) OR (id[j] < 0) THEN Str("Linux.Stop: no program runs"); End ELSE Kern.Stop(id[j]) END
  END Stop;

  PROCEDURE Show*;   (* which programs run *)
    VAR j, n: INTEGER;
  BEGIN n := 0; FOR j := 0 TO NJ - 1 DO IF id[j] >= 0 THEN Str(name[j]); Str(" is task "); Texts.WriteInt(W, id[j], 0); End; INC(n) END END; IF n = 0 THEN Str("no program runs"); End END
  END Show;

  PROCEDURE Finish;   (* this module goes out: nobody listens any more. The programs go on by themselves *)
    VAR j: INTEGER;
  BEGIN FOR j := 0 TO NJ - 1 DO IF id[j] >= 0 THEN Kern.ClosePipe(out[j]); IF in[j] >= 0 THEN Kern.ClosePipe(in[j]) END; id[j] := -1 END END
  END Finish;

  PROCEDURE Init;
    VAR j: INTEGER;
  BEGIN FOR j := 0 TO NJ - 1 DO id[j] := -1; text[j] := NIL END; last := -1; Texts.OpenWriter(W); task := Oberon.NewTask(Listen, 30); Oberon.Install(task); Modules.AtEnd(Finish)
  END Init;

BEGIN Init
END Linux.
