MODULE KStart;  (* KSTART (15 dec 2026, English edition of Nucleu33): what the rest of the kernel gives Kernel1: the programs on the stick, the command line, the panels.
     Only the declarations: the real bodies are in kernel.S / bridge1.s (named KStart.Name), so KStart.o is NOT linked.
     Pion & Claude *)
  PROCEDURE Start*(nameAdr, quantum: INTEGER): INTEGER; BEGIN RETURN 0 END Start;   (* "NAME.ELF@full" from the stick -> id, or < 0 *)
  PROCEDURE CmdLine*(): INTEGER; BEGIN RETURN 0 END CmdLine;   (* the address of the command line (from the boot loader, or the one written in the kernel) *)
  PROCEDURE Show*(panel: INTEGER); BEGIN  END Show;   (* which panel is shown (0 = the kernel) *)
  PROCEDURE Panel*(id: INTEGER): INTEGER; BEGIN RETURN 0 END Panel;   (* the panel of task id *)
  PROCEDURE Shown*(): INTEGER; BEGIN RETURN 0 END Shown;   (* the panel shown now *)
END KStart.
