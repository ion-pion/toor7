MODULE Nucleu37;  (* ce ii da nucleul (C) lui Panou1: pixelii pe ecran (care poate fi peste 4 GB), cozile tastaturii
     si mouse-ului, antetul ecranului fiecarei zane. Doar declaratiile: Nucleu37.o NU se leaga.
     Pion & Claude, 10.12.2026 *)
  PROCEDURE Latime*(): INTEGER; BEGIN RETURN 0 END Latime;
  PROCEDURE Inaltime*(): INTEGER; BEGIN RETURN 0 END Inaltime;
  PROCEDURE Ecran*(): BOOLEAN; BEGIN RETURN FALSE END Ecran;   (* exista ecran grafic? *)
  PROCEDURE PunePanou*(p: INTEGER); BEGIN END PunePanou;   (* restul nucleului afla ce panou se vede *)
  PROCEDURE Zona*(x0, y0, x1, y1: INTEGER); BEGIN END Zona;   (* redeseneaza zona din celulele panoului *)
  PROCEDURE Puncte*(n, activ: INTEGER); BEGIN END Puncte;   (* punctele de jos *)
  PROCEDURE Sageata*; BEGIN END Sageata;   (* sageata mouse-ului, daca s-a miscat *)
  PROCEDURE Inghata*; BEGIN END Inghata;   (* panoul 0 ramane cu intrarea de acum *)
  PROCEDURE ArataPanoul0*; BEGIN END ArataPanoul0;   (* ultimul cadru al panoului 0, inapoi pe ecran *)
  PROCEDURE AdrRk*(): INTEGER; BEGIN RETURN 0 END AdrRk;   (* coada tastaturii (256 de octeti) *)
  PROCEDURE AdrRkw*(): INTEGER; BEGIN RETURN 0 END AdrRkw;
  PROCEDURE AdrRm*(): INTEGER; BEGIN RETURN 0 END AdrRm;   (* coada mouse-ului *)
  PROCEDURE AdrRmw*(): INTEGER; BEGIN RETURN 0 END AdrRmw;
  PROCEDURE Cadru*(id: INTEGER): INTEGER; BEGIN RETURN 0 END Cadru;   (* numarul cadrului zanei, -1 = fara ecran *)
  PROCEDURE AreIntrare*(id: INTEGER): BOOLEAN; BEGIN RETURN FALSE END AreIntrare;
END Nucleu37.
