MODULE KZone;  (* KZONE (15 dec 2026, English edition of Nucleu42): what the assembly gives Call1.
     Only the declarations: the real bodies are in kernel.S / bridge1.s (named KZone.Name), so KZone.o is NOT linked.
     Pion & Claude *)
  PROCEDURE TimeZone*(): INTEGER; BEGIN RETURN 0 END TimeZone;   (* the time zone from the command line (ora=+H:MM), in minutes *)
END KZone.
