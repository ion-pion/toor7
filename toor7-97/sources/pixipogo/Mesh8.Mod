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
  (* Toor7-90: the folders and the files of the stick, for the fairies that read them whole (system calls 14, 3, 2, 4) *)
  PROCEDURE Entry*(folder: ARRAY OF CHAR; k: INTEGER; VAR name: ARRAY OF CHAR): INTEGER; BEGIN RETURN -1 END Entry;   (* thing k of a folder: its size * 2 + 1 if it is a folder; -1 = no more *)
  PROCEDURE OpenFile*(name: ARRAY OF CHAR): INTEGER; BEGIN RETURN -1 END OpenFile;   (* a number, or below 0 *)
  PROCEDURE Fetch*(h: INTEGER; VAR b: ARRAY OF CHAR; at, n: INTEGER): INTEGER; BEGIN RETURN 0 END Fetch;   (* up to n bytes into b[at ..]; how many came *)
  PROCEDURE CloseFile*(h: INTEGER); BEGIN END CloseFile;
END Mesh8.
