MODULE XLIO; (* OLL v7 - file input/output, Eula Oberon variant (oberonc).
  Relative paths start from the current folder of the Eula terminal (Dosar.Cale; Dosar is the host's folder module). *)

  IMPORT Files, Dosar;

  VAR
    fin, fout, fsi, fso: Files.File;
    inOpen, outOpen, siOpen, soOpen: BOOLEAN;

  PROCEDURE OpenIn*(name: ARRAY OF CHAR): BOOLEAN;
    VAR path: ARRAY 1024 OF CHAR;
  BEGIN Dosar.Cale(name, path);
    inOpen := Dosar.Exista(path) & ~Dosar.EsteDosar(path);
    IF inOpen THEN fin := Files.Open(path); inOpen := fin # NIL END
    RETURN inOpen
  END OpenIn;

  (* reads a byte as CHAR; at the end of the file returns 0X *)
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
    VAR path: ARRAY 1024 OF CHAR;
  BEGIN Dosar.Cale(name, path);
    fout := Files.Create(path);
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
    VAR path: ARRAY 1024 OF CHAR; ok: BOOLEAN;
  BEGIN Dosar.Cale(name, path); ok := Dosar.Sterge(path)
  END Delete;

  (* the second channel: the symbol files (.smb) *)
  PROCEDURE OpenSymIn*(name: ARRAY OF CHAR): BOOLEAN;
    VAR path: ARRAY 1024 OF CHAR;
  BEGIN Dosar.Cale(name, path);
    siOpen := Dosar.Exista(path) & ~Dosar.EsteDosar(path);
    IF siOpen THEN fsi := Files.Open(path); siOpen := fsi # NIL END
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
    VAR path: ARRAY 1024 OF CHAR;
  BEGIN Dosar.Cale(name, path); fso := Files.Create(path); soOpen := fso # NIL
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
