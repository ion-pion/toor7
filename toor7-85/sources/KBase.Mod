MODULE KBase;  (* KBASE (15 dec 2026, English edition of Nucleu39): what the assembly gives Screen1 and Ps2a: starting the screen, the screen memory as "write-combining", the interrupt table + PIC + APIC, calibrating the clock (TSC), the addresses of the runtime variables.
     Only the declarations: the real bodies are in kernel.S / bridge1.s (named KBase.Name), so KBase.o is NOT linked.
     Pion & Claude *)
  PROCEDURE Video*(): BOOLEAN; BEGIN RETURN FALSE END Video;   (* the graphic screen, from the multiboot map *)
  PROCEDURE Wc*; BEGIN  END Wc;   (* the screen memory: write-combining (PAT) *)
  PROCEDURE Interrupts*; BEGIN  END Interrupts;   (* IDT (exceptions + IRQ), PIC, APIC, sti *)
  PROCEDURE Calibrate*; BEGIN  END Calibrate;   (* TSC against the PIT, once *)
  PROCEDURE Cli*; BEGIN  END Cli;
  PROCEDURE AdrFbhdr*(): INTEGER; BEGIN RETURN 0 END AdrFbhdr;   (* the screen header (32 bytes) *)
  PROCEDURE AdrInbuf*(): INTEGER; BEGIN RETURN 0 END AdrInbuf;   (* the input (4096 bytes) *)
  PROCEDURE AdrActive*(): INTEGER; BEGIN RETURN 0 END AdrActive;   (* screen_active (1 byte) *)
  PROCEDURE AdrPs2*(): INTEGER; BEGIN RETURN 0 END AdrPs2;   (* ps2_ready (1 byte) *)
  PROCEDURE Width*(): INTEGER; BEGIN RETURN 0 END Width;
  PROCEDURE Height*(): INTEGER; BEGIN RETURN 0 END Height;
END KBase.
