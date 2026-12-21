MODULE KLinux;  (* KLINUX (15 dec 2026, English edition of Nucleu43): what the assembly (the bridge) gives Elf4.
     Only the declarations: the real bodies are in kernel.S / bridge1.s (named KLinux.Name), so KLinux.o is NOT linked.
     Pion & Claude *)
  PROCEDURE Create2*(k, entry, stack, nameAdr, quantum: INTEGER): INTEGER; BEGIN RETURN -1 END Create2;   (* like KSpace.Create, but rsp = 512 GB + stack *)
  PROCEDURE Linux*(id, heap, top: INTEGER); BEGIN  END Linux;   (* task id speaks Linux: brk from heap, mmap below top *)
END KLinux.
