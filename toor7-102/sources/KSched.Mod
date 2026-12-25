MODULE KSched;  (* KSCHED (15 dec 2026, English edition of Nucleu32): what the kernel gives the scheduler (Sched1): only instructions that cannot be written in Oberon, and switching the memory space of ring 3 programs.
     Only the declarations: the real bodies are in kernel.S / bridge1.s (named KSched.Name), so KSched.o is NOT linked.
     Pion & Claude *)
  PROCEDURE Cli*(): INTEGER; BEGIN RETURN 0 END Cli;   (* disables interrupts; returns the rflags from before *)
  PROCEDURE Flags*(f: INTEGER); BEGIN  END Flags;   (* enables them again, if they were enabled *)
  PROCEDURE Int32*; BEGIN  END Int32;   (* int $32: enters the timer handler, as on a clock tick *)
  PROCEDURE Hlt*; BEGIN  END Hlt;   (* sti; hlt *)
  PROCEDURE Rest*(deep: BOOLEAN); BEGIN  END Rest;   (* idle: deep = sti, hlt; otherwise a short pause, awake *)
  PROCEDURE Virtual*(): BOOLEAN; BEGIN RETURN FALSE END Virtual;   (* are we in a virtual machine (QEMU ...)? CPUID says so *)
  PROCEDURE Space*(id, top: INTEGER); BEGIN  END Space;   (* CR3 for task id; TSS.rsp0 = top *)
  PROCEDURE Clean*(id: INTEGER); BEGIN  END Clean;   (* task id ended: the program memory, the files *)
END KSched.
