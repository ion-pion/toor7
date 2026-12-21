MODULE KTasks;  (* KTASKS (15 dec 2026, English edition of Nucleu35): what else the kernel gives Kernel1.
     Only the declarations: the real bodies are in kernel.S / bridge1.s (named KTasks.Name), so KTasks.o is NOT linked.
     Pion & Claude *)
  PROCEDURE Program*(id: INTEGER): BOOLEAN; BEGIN RETURN FALSE END Program;   (* is task id a ring 3 program (not a kernel task)? *)
  PROCEDURE Panels*(): INTEGER; BEGIN RETURN 0 END Panels;   (* how many panels are in use (0 = only the kernel) *)
END KTasks.
