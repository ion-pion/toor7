MODULE Nucleu31;  (* ce ii da nucleul (assembly si putin C) retelei Retea7. Ca Nucleu30, aici sunt doar
     declaratiile: corpurile adevarate sunt in metal31 (cu numele Nucleu31.Ms ...), asa ca Nucleu31.o NU se leaga.
     Pion & Claude, 10.12.2026 *)
  PROCEDURE Ms*(): INTEGER;   (* milisecunde de la pornirea planificatorului *)
  BEGIN RETURN 0 END Ms;
  PROCEDURE Dormi*(ms: INTEGER);   (* sarcina asta doarme, celelalte merg *)
  BEGIN END Dormi;
  PROCEDURE Lacat*;   (* fara comutare pana la Deschide (se pot imbrica) *)
  BEGIN END Lacat;
  PROCEDURE Deschide*;
  BEGIN END Deschide;
  PROCEDURE Pagina*(): INTEGER;   (* adresa paginii cu cubul (cub29.html) *)
  BEGIN RETURN 0 END Pagina;
  PROCEDURE PaginaLung*(): INTEGER;
  BEGIN RETURN 0 END PaginaLung;
END Nucleu31.
