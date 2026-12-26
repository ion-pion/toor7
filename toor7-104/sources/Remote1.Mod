MODULE Remote1;  (* REMOTE 1 (15 dec 2026): English edition of Distanta1 - the Toor7 terminal from the browser (phone).
     Retea14 receives a line (or Ctrl+C / Ctrl+D) from the /terminal page and leaves it here; Toor7m takes it from here
     as if it had been typed on the keyboard: the kernel executes it, or the program that is waiting (the Oberon, the shell) gets it.
     One single box: while the line has not been taken, no other comes in.
     Pion & Claude, 15.12.2026 *)

  CONST Len* = 400;

  VAR
    line*: ARRAY Len OF CHAR;
    kind*: INTEGER;   (* 0 nothing, 1 a line, 2 Ctrl+C, 3 Ctrl+D *)

  PROCEDURE Give*(s: ARRAY OF CHAR; k: INTEGER): BOOLEAN;   (* from Retea14; FALSE if the previous line was not taken *)
    VAR i: INTEGER; ok: BOOLEAN;
  BEGIN
    ok := kind = 0;
    IF ok THEN
      i := 0; WHILE (i < LEN(s)) & (i < Len - 1) & (s[i] # 0X) DO line[i] := s[i]; INC(i) END; line[i] := 0X;
      kind := k
    END
    RETURN ok
  END Give;

  PROCEDURE Taken*;   (* from Toor7m: the box is empty again *)
  BEGIN kind := 0
  END Taken;

BEGIN kind := 0
END Remote1.
