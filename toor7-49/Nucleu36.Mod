MODULE Nucleu36;  (* ce ii da nucleul (C, putin) lui Elf1 si Apel1: memoria programelor de inel 3, care e la
     512 GB (adrese de 64 de biti). Oberon lucreaza cu deplasari in memoria programului (0 = 512 GB);
     copierea si tabelele de pagini raman aici. Doar declaratiile: Nucleu36.o NU se leaga.
     Pion & Claude, 10.12.2026 *)
  PROCEDURE Marime*(id: INTEGER): INTEGER;   (* cata memorie are programul id (0 = nu e program) *)
  BEGIN RETURN 0 END Marime;
  PROCEDURE DinProgram*(dst, off, n: INTEGER);   (* n octeti din programul curent (de la off) la adresa dst *)
  BEGIN END DinProgram;
  PROCEDURE InProgram*(off, src, n: INTEGER);   (* n octeti de la src in programul curent, la off *)
  BEGIN END InProgram;
  PROCEDURE Spatiu*(marime: INTEGER): INTEGER;   (* memorie noua de program (curata) + tabelele ei; -1 = nu *)
  BEGIN RETURN 0 END Spatiu;
  PROCEDURE InSpatiu*(s, off, src, n: INTEGER);   (* copiaza in spatiul s, la off *)
  BEGIN END InSpatiu;
  PROCEDURE Elibereaza*(s: INTEGER);
  BEGIN END Elibereaza;
  PROCEDURE Creeaza*(s, intrare, heap, adrNume, cuanta: INTEGER): INTEGER;   (* sarcina de inel 3 in spatiul s *)
  BEGIN RETURN 0 END Creeaza;
  PROCEDURE Fel*(id, fel: INTEGER);   (* ce celula vrea zana: 0 tot, 1 jumatate, 2 sfert *)
  BEGIN END Fel;
  PROCEDURE Ecran*(fel: INTEGER): INTEGER;   (* apelul 11: .fb (0) / .in (1) pentru zana curenta *)
  BEGIN RETURN 0 END Ecran;
  PROCEDURE Tasta*(): INTEGER;   (* urmatorul cod de tasta, -1 = nimic *)
  BEGIN RETURN 0 END Tasta;
  PROCEDURE Dreptunghi*(x, y, w, h, c: INTEGER);   (* direct pe ecran *)
  BEGIN END Dreptunghi;
END Nucleu36.
