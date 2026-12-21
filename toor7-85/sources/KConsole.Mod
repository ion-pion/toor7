MODULE KConsole;  (* KCONSOLE (15 dec 2026, English edition of Nucleu45): what the assembly (the bridge) gives Kernel1: the console of the Linux programs.
     Only the declarations: the real bodies are in kernel.S / bridge1.s (named KConsole.Name), so KConsole.o is NOT linked.
     Pion & Claude *)
  PROCEDURE Linux*(id: INTEGER): BOOLEAN; BEGIN RETURN FALSE END Linux;   (* is task id a Linux program? *)
  PROCEDURE Waits*(): BOOLEAN; BEGIN RETURN FALSE END Waits;   (* is a Linux program waiting for a line from the keyboard? *)
  PROCEDURE Give*(adr, n: INTEGER); BEGIN  END Give;   (* the line (n letters at adr, in the kernel) + Enter; n < 0: end (Ctrl+D) *)
  PROCEDURE Prompt*(adr, cap: INTEGER): INTEGER; BEGIN RETURN 0 END Prompt;   (* the last unfinished line written to the screen *)
  PROCEDURE Interrupt*(): INTEGER; BEGIN RETURN 0 END Interrupt;   (* Ctrl+C: stops the children of the shell; how many *)
END KConsole.
