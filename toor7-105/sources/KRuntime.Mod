MODULE KRuntime;  (* KRUNTIME (15 dec 2026, English edition of Nucleu38): what the runtime gives Keyboard1: the addresses of the queues and of the input, the TSC clock, rebooting.
     Only the declarations: the real bodies are in kernel.S / bridge1.s (named KRuntime.Name), so KRuntime.o is NOT linked.
     Pion & Claude *)
  PROCEDURE Ready*(): BOOLEAN; BEGIN RETURN FALSE END Ready;   (* is the PS/2 controller on? *)
  PROCEDURE AdrInbuf*(): INTEGER; BEGIN RETURN 0 END AdrInbuf;
  PROCEDURE AdrRmt*(): INTEGER; BEGIN RETURN 0 END AdrRmt;   (* when each mouse byte came (TSC) *)
  PROCEDURE Rkr*(): INTEGER; BEGIN RETURN 0 END Rkr;   (* how much the runtime had read from the queues *)
  PROCEDURE Rmr*(): INTEGER; BEGIN RETURN 0 END Rmr;
  PROCEDURE Tsc*(): INTEGER; BEGIN RETURN 0 END Tsc;   (* the lower half of the TSC *)
  PROCEDURE TscMs*(): INTEGER; BEGIN RETURN 0 END TscMs;   (* TSC ticks in one millisecond *)
  PROCEDURE MouseK*(): INTEGER; BEGIN RETURN 1 END MouseK;   (* the mouse speed *)
  PROCEDURE Cli*(): INTEGER; BEGIN RETURN 0 END Cli;
  PROCEDURE Flags*(f: INTEGER); BEGIN  END Flags;
  PROCEDURE Reboot*; BEGIN  END Reboot;   (* the files to the stick, then a reboot *)
  PROCEDURE Acpi*(): INTEGER; BEGIN RETURN 0 END Acpi;   (* where the tables of the board begin (the Gate says it, since 1i); 0 = not known *)
END KRuntime.
