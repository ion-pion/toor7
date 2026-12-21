MODULE Mesh8;  (* MESH 8 (15 dec 2026, formerly Plasa7): the network seen by the fairies, as cells of the cube. Only the declarations:
     the real bodies are in mesh8.s (assembly, system call 13). Mesh8.o is NOT linked.
     Every connection sits in a cell of the layer z = 5 (49 cells): c = y * 7 + x.
     Pion & Claude, 14.12.2026 *)
  PROCEDURE Open*(address: ARRAY OF CHAR): INTEGER; BEGIN RETURN -1 END Open;   (* "name:port" -> cell, -1 *)
  PROCEDURE State*(c: INTEGER): INTEGER; BEGIN RETURN 0 END State;   (* 0 nothing 1 connecting 2 connected 3 closed 4 failed *)
  PROCEDURE Send*(c: INTEGER; VAR b: ARRAY OF CHAR; n: INTEGER): INTEGER; BEGIN RETURN 0 END Send;
  PROCEDURE Receive*(c: INTEGER; VAR b: ARRAY OF CHAR): INTEGER; BEGIN RETURN 0 END Receive;
  PROCEDURE Close*(c: INTEGER); BEGIN END Close;
  PROCEDURE Reason*(c: INTEGER; VAR s: ARRAY OF CHAR); BEGIN END Reason;
  PROCEDURE Dice*(VAR b: ARRAY OF CHAR); BEGIN END Dice;   (* random bytes: RDRAND if the processor has it, otherwise mixed TSC *)
END Mesh8.
