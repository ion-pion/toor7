MODULE Nucleu30;  (* ce ii da nucleul (C si assembly) lui Cub1. Aici sunt doar declaratiile: corpurile adevarate
     sunt in metal30 (cu numele Nucleu30.Zana ...), asa ca Nucleu30.o NU se leaga.  Pion & Claude, 10.12.2026 *)
  PROCEDURE Zana*(id, adrNume: INTEGER): INTEGER;   (* 0 nimic, 1 zana (inel 3), 2 sarcina de nucleu *)
  BEGIN RETURN 0 END Zana;
  PROCEDURE ZanaInfo*(id, adrDate: INTEGER): INTEGER;   (* [stare, comutari, panou, lat, ina] *)
  BEGIN RETURN 0 END ZanaInfo;
  PROCEDURE Ecran*(adrDate: INTEGER): INTEGER;   (* [latime, inaltime, secunde de la pornire] *)
  BEGIN RETURN 0 END Ecran;
  PROCEDURE Cere*(colt, adrNume, off, n, tag: INTEGER): INTEGER;   (* cere o bucata masinii din colt; 0 = nu se poate *)
  BEGIN RETURN 0 END Cere;
  PROCEDURE Aloca*(n: INTEGER): INTEGER;
  BEGIN RETURN 0 END Aloca;
  PROCEDURE Elibereaza*(a: INTEGER);
  BEGIN END Elibereaza;
END Nucleu30.
