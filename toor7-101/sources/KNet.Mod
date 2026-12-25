MODULE KNet;  (* KNET (15 dec 2026, English edition of Nucleu31): what the kernel (assembly) gives the network (Net2).
     Only the declarations: the real bodies are in kernel.S / bridge1.s (named KNet.Name), so KNet.o is NOT linked.
     Pion & Claude *)
  PROCEDURE Ms*(): INTEGER; BEGIN RETURN 0 END Ms;   (* milliseconds since the scheduler started *)
  PROCEDURE Sleep*(ms: INTEGER); BEGIN  END Sleep;   (* this task sleeps, the others run *)
  PROCEDURE Lock*; BEGIN  END Lock;   (* no switching until Unlock (they can nest) *)
  PROCEDURE Unlock*; BEGIN  END Unlock;
  PROCEDURE Page*(): INTEGER; BEGIN RETURN 0 END Page;   (* the address of the Cube page (cube31.html) *)
  PROCEDURE PageLen*(): INTEGER; BEGIN RETURN 0 END PageLen;
  PROCEDURE Files*(): INTEGER; BEGIN RETURN 0 END Files;   (* the address of the page of the files (files1.html) *)
  PROCEDURE FilesLen*(): INTEGER; BEGIN RETURN 0 END FilesLen;
END KNet.
