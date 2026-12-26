MODULE Arg;  (* ARG (15 dec 2026): the words the program was started with (argv), and random bytes.
     Only the declarations: the real bodies are in rt8.s, so Arg.o is not linked. Pion & Claude, 15.12.2026 *)
  PROCEDURE N*(): INTEGER; BEGIN RETURN 0 END N;   (* how many words, with the program name *)
  PROCEDURE Ia*(i: INTEGER; VAR s: ARRAY OF CHAR); BEGIN END Ia;   (* word i (0 = the program name) *)
  PROCEDURE Random*(VAR b: ARRAY OF CHAR; n: INTEGER); BEGIN END Random;   (* n random bytes into b *)
END Arg.
