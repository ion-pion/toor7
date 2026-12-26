MODULE KLink;  (* KLINK (23 Dec 2026, Toor7-93): the assembly side of call 15 (Call1.Link). Only the declarations: the bodies are in link1.s, so KLink.o is NOT
     linked. Pion & Claude *)
  PROCEDURE Name*(task, k, fd: INTEGER); BEGIN END Name;                       (* the names 0, 1, 2 of a new program: pipes *)
  PROCEDURE Child*(task, parent: INTEGER); BEGIN END Child;
  PROCEDURE State*(task, parent: INTEGER): INTEGER; BEGIN RETURN 0 END State;   (* -1 it runs, a code, 256 + signal, -2 not a child *)
  PROCEDURE Stop*(task: INTEGER); BEGIN END Stop;
  PROCEDURE Trap*(task, handler, armed: INTEGER); BEGIN END Trap;              (* its traps come back to it, at handler *)
  PROCEDURE Break*(task: INTEGER); BEGIN END Break;                             (* Ctrl+C for the command that runs in it *)
  PROCEDURE Line*(task, adr, cap: INTEGER): INTEGER; BEGIN RETURN 0 END Line;    (* the line typed on F1 or on the phone *)
  PROCEDURE Taker*(): INTEGER; BEGIN RETURN -1 END Taker;                       (* who takes those lines *)
END KLink.
