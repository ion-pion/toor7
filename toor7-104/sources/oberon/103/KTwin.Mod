MODULE KTwin;  (* KTWIN (26 Dec 2026, Toor7-103): what the assembly gives Twin1: the second processor (the instructions that cannot be written in Oberon).
     Only the declarations: the real bodies are in twin1.s (named KTwin.Name), so KTwin.o is NOT linked.
     Pion & Claude *)
  PROCEDURE Me*(): INTEGER; BEGIN RETURN 0 END Me;   (* the number of this processor (its APIC), -1 = no APIC *)
  PROCEDURE Wake*(id: INTEGER): INTEGER; BEGIN RETURN 0 END Wake;   (* 1 = processor id is awake and rests *)
  PROCEDURE Run*(task, entry, stack: INTEGER); BEGIN END Run;   (* it works for a program, in its space *)
  PROCEDURE State*(): INTEGER; BEGIN RETURN 0 END State;   (* 0 not called yet, 1 there is none, 2 rests, 3 works, 4 rests: the last work fell *)
  PROCEDURE Task*(): INTEGER; BEGIN RETURN 0 END Task;   (* whose work it is, -1 *)
  PROCEDURE Drop*(): INTEGER; BEGIN RETURN 0 END Drop;   (* the work ends now, wherever it is *)
  PROCEDURE Fault*(k: INTEGER): INTEGER; BEGIN RETURN 0 END Fault;   (* of the last fall: 0 vector, 1 code, 2 rip, 3 address *)
END KTwin.
