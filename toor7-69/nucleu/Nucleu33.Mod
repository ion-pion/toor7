MODULE Nucleu33;  (* ce ii da restul nucleului (C, inca) lui Tor7: programele de pe stick, linia de pornire,
     panourile. Doar declaratiile: Nucleu33.o NU se leaga.  Pion & Claude, 10.12.2026 *)
  PROCEDURE Porneste*(adrNume, cuanta: INTEGER): INTEGER;   (* "NUME.ELF@tot" de pe stick -> id, sau < 0 *)
  BEGIN RETURN 0 END Porneste;
  PROCEDURE Linie*(): INTEGER;   (* adresa liniei de pornire (Limine, sau cea scrisa in nucleu) *)
  BEGIN RETURN 0 END Linie;
  PROCEDURE Arata*(panou: INTEGER);   (* ce panou se vede (0 = nucleul) *)
  BEGIN END Arata;
  PROCEDURE Panou*(id: INTEGER): INTEGER;   (* panoul sarcinii id *)
  BEGIN RETURN 0 END Panou;
  PROCEDURE Vazut*(): INTEGER;   (* panoul care se vede acum *)
  BEGIN RETURN 0 END Vazut;
END Nucleu33.
