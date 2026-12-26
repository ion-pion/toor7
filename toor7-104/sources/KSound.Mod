MODULE KSound;  (* KSOUND (15 dec 2026, English edition of Nucleu41): what the assembly gives Sound1.
     Only the declarations: the real bodies are in kernel.S / bridge1.s (named KSound.Name), so KSound.o is NOT linked.
     Pion & Claude *)
  PROCEDURE FairyIn*(id: INTEGER): INTEGER; BEGIN RETURN 0 END FairyIn;   (* the address of the .in of fairy id, or 0 *)
  PROCEDURE FairyFb*(id: INTEGER): INTEGER; BEGIN RETURN 0 END FairyFb;   (* Toor7-85: the address of its .fb (header + pixels), or 0 *)
END KSound.
