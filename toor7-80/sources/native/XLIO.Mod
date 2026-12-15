MODULE XLIO; (* OLL v7 - file input/output, NATIVE variant (OLLX 13 compiled by itself): the built-in File module,
  with handles (a handle still open is closed before the next open: there are only 16). Used for the native compiler ollx (Linux, Toor7); the Eula/oberonc variant uses Files and Dosar.
  Same procedures as the Eula variant, so XLS/XLM/XLP do not change. Pion & Claude, 15.12.2026 *)

  IMPORT File;

  VAR fin, fout, fsi, fso: INTEGER;   (* handles, -1 = closed *)

  PROCEDURE OpenIn*(name: ARRAY OF CHAR): BOOLEAN;
  BEGIN IF fin >= 0 THEN File.Close(fin) END; fin := File.Open(name)
    RETURN fin >= 0
  END OpenIn;

  (* reads a byte as CHAR; at the end of the file returns 0X *)
  PROCEDURE Read*(VAR ch: CHAR);
    VAR b: INTEGER;
  BEGIN ch := 0X;
    IF fin >= 0 THEN
      b := File.Read(fin);
      IF b >= 0 THEN ch := CHR(b) ELSE File.Close(fin); fin := -1 END
    END
  END Read;

  PROCEDURE OpenOut*(name: ARRAY OF CHAR): BOOLEAN;
  BEGIN IF fout >= 0 THEN File.Close(fout) END; fout := File.Create(name)
    RETURN fout >= 0
  END OpenOut;

  PROCEDURE Write*(ch: CHAR);
  BEGIN IF fout >= 0 THEN File.Write(fout, ORD(ch)) END
  END Write;

  PROCEDURE CloseOut*;
  BEGIN IF fout >= 0 THEN File.Close(fout); fout := -1 END
  END CloseOut;

  PROCEDURE Delete*(name: ARRAY OF CHAR);
  BEGIN File.Delete(name)
  END Delete;

  (* the second channel: the symbol files (.smb) *)
  PROCEDURE OpenSymIn*(name: ARRAY OF CHAR): BOOLEAN;
  BEGIN IF fsi >= 0 THEN File.Close(fsi) END; fsi := File.Open(name)
    RETURN fsi >= 0
  END OpenSymIn;

  PROCEDURE ReadSym*(VAR ch: CHAR);
    VAR b: INTEGER;
  BEGIN ch := 0X;
    IF fsi >= 0 THEN
      b := File.Read(fsi);
      IF b >= 0 THEN ch := CHR(b) ELSE File.Close(fsi); fsi := -1 END
    END
  END ReadSym;

  PROCEDURE CloseSymIn*;
  BEGIN IF fsi >= 0 THEN File.Close(fsi); fsi := -1 END
  END CloseSymIn;

  PROCEDURE OpenSymOut*(name: ARRAY OF CHAR): BOOLEAN;
  BEGIN IF fso >= 0 THEN File.Close(fso) END; fso := File.Create(name)
    RETURN fso >= 0
  END OpenSymOut;

  PROCEDURE WriteSym*(ch: CHAR);
  BEGIN IF fso >= 0 THEN File.Write(fso, ORD(ch)) END
  END WriteSym;

  PROCEDURE CloseSymOut*;
  BEGIN IF fso >= 0 THEN File.Close(fso); fso := -1 END
  END CloseSymOut;

BEGIN
  fin := -1; fout := -1; fsi := -1; fso := -1
END XLIO.
