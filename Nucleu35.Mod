MODULE Nucleu35;  (* ce mai da nucleul (C) lui Tor7c. Doar declaratiile: Nucleu35.o NU se leaga.
     Pion & Claude, 10.12.2026 *)
  PROCEDURE Program*(id: INTEGER): BOOLEAN;   (* sarcina id e un program de inel 3 (nu o sarcina a nucleului)? *)
  BEGIN RETURN FALSE END Program;
  PROCEDURE Panouri*(): INTEGER;   (* cate panouri sunt folosite (0 = doar nucleul) *)
  BEGIN RETURN 0 END Panouri;
END Nucleu35.
