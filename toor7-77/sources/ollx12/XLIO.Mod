MODULE XLIO; (* OLL v7 - intrare/iesire fisiere, varianta Eula Oberon (oberonc).
  Caile relative pornesc din dosarul curent al terminalului Eulei (Dosar.Cale). *)

  IMPORT Files, Dosar;

  VAR
    fin, fout, fsi, fso: Files.File;
    inOpen, outOpen, siOpen, soOpen: BOOLEAN;

  PROCEDURE OpenIn*(name: ARRAY OF CHAR): BOOLEAN;
    VAR cale: ARRAY 1024 OF CHAR;
  BEGIN Dosar.Cale(name, cale);
    inOpen := Dosar.Exista(cale) & ~Dosar.EsteDosar(cale);
    IF inOpen THEN fin := Files.Open(cale); inOpen := fin # NIL END
    RETURN inOpen
  END OpenIn;

  (* citeste un octet ca CHAR; la sfarsit de fisier intoarce 0X *)
  PROCEDURE Read*(VAR ch: CHAR);
    VAR b: BYTE;
  BEGIN ch := 0X;
    IF inOpen THEN
      b := Files.Read(fin);
      IF Files.Status(fin) = Files.OK THEN ch := CHR(b)
      ELSE Files.Close(fin); inOpen := FALSE
      END
    END
  END Read;

  PROCEDURE OpenOut*(name: ARRAY OF CHAR): BOOLEAN;
    VAR cale: ARRAY 1024 OF CHAR;
  BEGIN Dosar.Cale(name, cale);
    fout := Files.Create(cale);
    outOpen := fout # NIL
    RETURN outOpen
  END OpenOut;

  PROCEDURE Write*(ch: CHAR);
  BEGIN
    IF outOpen THEN Files.Write(fout, ORD(ch)) END
  END Write;

  PROCEDURE CloseOut*;
  BEGIN
    IF outOpen THEN Files.Close(fout); outOpen := FALSE END
  END CloseOut;

  PROCEDURE Delete*(name: ARRAY OF CHAR);
    VAR cale: ARRAY 1024 OF CHAR; ok: BOOLEAN;
  BEGIN Dosar.Cale(name, cale); ok := Dosar.Sterge(cale)
  END Delete;

  (* al doilea canal: fisierele de simboluri (.smb) *)
  PROCEDURE OpenSymIn*(name: ARRAY OF CHAR): BOOLEAN;
    VAR cale: ARRAY 1024 OF CHAR;
  BEGIN Dosar.Cale(name, cale);
    siOpen := Dosar.Exista(cale) & ~Dosar.EsteDosar(cale);
    IF siOpen THEN fsi := Files.Open(cale); siOpen := fsi # NIL END
    RETURN siOpen
  END OpenSymIn;

  PROCEDURE ReadSym*(VAR ch: CHAR);
    VAR b: BYTE;
  BEGIN ch := 0X;
    IF siOpen THEN
      b := Files.Read(fsi);
      IF Files.Status(fsi) = Files.OK THEN ch := CHR(b) ELSE Files.Close(fsi); siOpen := FALSE END
    END
  END ReadSym;

  PROCEDURE CloseSymIn*;
  BEGIN IF siOpen THEN Files.Close(fsi); siOpen := FALSE END
  END CloseSymIn;

  PROCEDURE OpenSymOut*(name: ARRAY OF CHAR): BOOLEAN;
    VAR cale: ARRAY 1024 OF CHAR;
  BEGIN Dosar.Cale(name, cale); fso := Files.Create(cale); soOpen := fso # NIL
    RETURN soOpen
  END OpenSymOut;

  PROCEDURE WriteSym*(ch: CHAR);
  BEGIN IF soOpen THEN Files.Write(fso, ORD(ch)) END
  END WriteSym;

  PROCEDURE CloseSymOut*;
  BEGIN IF soOpen THEN Files.Close(fso); soOpen := FALSE END
  END CloseSymOut;

BEGIN
  inOpen := FALSE; outOpen := FALSE; siOpen := FALSE; soOpen := FALSE
END XLIO.
