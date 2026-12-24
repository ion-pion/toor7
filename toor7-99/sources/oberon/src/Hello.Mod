MODULE Hello;  (* a first module: a click on Compile, above, then on Hello.Do *)

  IMPORT Texts, Oberon;

  VAR W: Texts.Writer; n: INTEGER;

  PROCEDURE Do*;
  BEGIN INC(n); Texts.WriteString(W, "Hello, Pion! "); Texts.WriteInt(W, n, 0);
    Texts.WriteLn(W); Texts.Append(Oberon.Log, W)
  END Do;

  PROCEDURE Deep(k: INTEGER);
    VAR a: ARRAY 4 OF INTEGER;
  BEGIN a[k] := 1; Deep(k + 1)
  END Deep;

  PROCEDURE Bad*; BEGIN Deep(0) END Bad;
  PROCEDURE Forever*; BEGIN WHILE TRUE DO INC(n) END END Forever;

BEGIN Texts.OpenWriter(W); n := 0
END Hello.
