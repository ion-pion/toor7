MODULE Mesh8;  (* MESH 8 FOR ANDROID (16 dec 2026, Toor7 A1): the same procedures as Mesh8 on Toor7, where the bodies are
     in mesh8.s (system call 13). On the phone there is no Toor7 kernel under the fairies, so this is the Android platform's
     Mesh8, written in Oberon: the cells of layer z = 5 exist, but no connection opens yet (Open gives -1 and Reason says why).
     Nora shows the error page instead of hanging. The real net on Android comes in a next version.
     Dice gives random bytes from the clock, mixed.
     Pion & Claude, 16.12.2026 *)
  IMPORT Clock;

  VAR seed: INTEGER;

  PROCEDURE Open*(address: ARRAY OF CHAR): INTEGER;   (* "name:port" -> cell, -1 *)
  BEGIN RETURN -1
  END Open;

  PROCEDURE State*(c: INTEGER): INTEGER;   (* 0 nothing 1 connecting 2 connected 3 closed 4 failed *)
  BEGIN RETURN 4
  END State;

  PROCEDURE Send*(c: INTEGER; VAR b: ARRAY OF CHAR; n: INTEGER): INTEGER;
  BEGIN RETURN 0
  END Send;

  PROCEDURE Receive*(c: INTEGER; VAR b: ARRAY OF CHAR): INTEGER;
  BEGIN RETURN 0
  END Receive;

  PROCEDURE Close*(c: INTEGER);
  BEGIN
  END Close;

  PROCEDURE Reason*(c: INTEGER; VAR s: ARRAY OF CHAR);
    VAR m: ARRAY 64 OF CHAR; i: INTEGER;
  BEGIN
    m := "Toor7 A1 on Android: the mesh has no net yet";
    i := 0; WHILE (i < LEN(s) - 1) & (m[i] # 0X) DO s[i] := m[i]; INC(i) END; s[i] := 0X
  END Reason;

  PROCEDURE Dice*(VAR b: ARRAY OF CHAR);   (* random bytes: the clock, mixed (an LCG) *)
    VAR i: INTEGER;
  BEGIN
    seed := seed + Clock.Ms();
    FOR i := 0 TO LEN(b) - 1 DO
      seed := seed * 1103515245 + 12345;
      b[i] := CHR(seed DIV 65536 MOD 256)
    END
  END Dice;

BEGIN seed := 7777777
END Mesh8.
