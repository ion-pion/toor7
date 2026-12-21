MODULE KCube;  (* KCUBE (15 dec 2026, English edition of Nucleu30): what the kernel (assembly) gives the Cube (Cube1).
     Only the declarations: the real bodies are in kernel.S / bridge1.s (named KCube.Name), so KCube.o is NOT linked.
     Pion & Claude *)
  PROCEDURE Fairy*(id, nameAdr: INTEGER): INTEGER; BEGIN RETURN 0 END Fairy;   (* 0 nothing, 1 a fairy (ring 3), 2 a kernel task *)
  PROCEDURE FairyInfo*(id, dataAdr: INTEGER): INTEGER; BEGIN RETURN 0 END FairyInfo;   (* [state, switches, panel, width, height] *)
  PROCEDURE Screen*(dataAdr: INTEGER): INTEGER; BEGIN RETURN 0 END Screen;   (* [width, height, seconds since boot] *)
  PROCEDURE Request*(corner, nameAdr, off, n, tag: INTEGER): INTEGER; BEGIN RETURN 0 END Request;   (* asks the corner machine for a piece; 0 = not possible *)
  PROCEDURE Alloc*(n: INTEGER): INTEGER; BEGIN RETURN 0 END Alloc;
  PROCEDURE Free*(a: INTEGER); BEGIN  END Free;
END KCube.
