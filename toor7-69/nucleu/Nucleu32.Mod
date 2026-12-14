MODULE Nucleu32;  (* ce ii da nucleul lui Plan1: doar instructiuni care nu se pot scrie in Oberon (tim32.s)
     si schimbarea spatiului de memorie al programelor de inel 3 (inca in C). Ca Nucleu30/31, aici sunt
     doar declaratiile: Nucleu32.o NU se leaga.  Pion & Claude, 10.12.2026 *)
  PROCEDURE Cli*(): INTEGER;   (* opreste intreruperile; intoarce rflags de dinainte *)
  BEGIN RETURN 0 END Cli;
  PROCEDURE Flags*(f: INTEGER);   (* le porneste la loc, daca erau pornite *)
  BEGIN END Flags;
  PROCEDURE Int32*;   (* int $32: intra in tim19, ca la o bataie de ceas *)
  BEGIN END Int32;
  PROCEDURE Hlt*;   (* sti; hlt *)
  BEGIN END Hlt;
  PROCEDURE Spatiu*(id, varf: INTEGER);   (* CR3 pentru sarcina id; TSS.rsp0 = varf *)
  BEGIN END Spatiu;
  PROCEDURE Curata*(id: INTEGER);   (* sarcina id s-a terminat: memoria programului, fisierele *)
  BEGIN END Curata;
END Nucleu32.
