MODULE KGlue;  (* KGLUE (15 dec 2026, English edition of Nucleu40): what the assembly gives Glue1.
     Only the declarations: the real bodies are in kernel.S / bridge1.s (named KGlue.Name), so KGlue.o is NOT linked.
     Pion & Claude *)
  PROCEDURE Input*; BEGIN  END Input;   (* the keyboard and the mouse (and those of the fairy under the cursor) *)
  PROCEDURE HasPix*(): BOOLEAN; BEGIN RETURN FALSE END HasPix;   (* has the kernel already drawn a frame? *)
END KGlue.
