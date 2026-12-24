MODULE XLIO; (* OLL v7 - file input/output, NATIVE variant (OLLX 13 compiled by itself): the built-in File module,
  with handles (a handle still open is closed before the next open: there are only 16). Used for the native compiler ollx (Linux, Toor7); the Eula/oberonc variant uses Files and Dosar.
  Same procedures as the Eula variant, so XLS/XLM/XLP do not change. Pion & Claude, 15.12.2026 *)

  IMPORT File;

  VAR fin, fout, fsi, fso: INTEGER;   (* handles, -1 = closed *)
    dir: ARRAY 128 OF CHAR;              (* ollx -d DIR: the folder of the sources, the .ll and the .smb *)
    full: ARRAY 400 OF CHAR;

  PROCEDURE SetDir*(d: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(d)) & (d[i] # 0X) & (i < 126) DO dir[i] := d[i]; INC(i) END; dir[i] := 0X
  END SetDir;

  PROCEDURE Full(name: ARRAY OF CHAR);   (* name -> full: DIR/name when there is a folder and name has none *)
    VAR i, k: INTEGER; slash: BOOLEAN;
  BEGIN
    slash := FALSE; i := 0; WHILE (i < LEN(name)) & (name[i] # 0X) DO IF name[i] = "/" THEN slash := TRUE END; INC(i) END;
    k := 0;
    IF (dir[0] # 0X) & ~slash THEN WHILE dir[k] # 0X DO full[k] := dir[k]; INC(k) END; full[k] := "/"; INC(k) END;
    i := 0; WHILE (i < LEN(name)) & (name[i] # 0X) & (k < 398) DO full[k] := name[i]; INC(k); INC(i) END; full[k] := 0X
  END Full;

  PROCEDURE OpenIn*(name: ARRAY OF CHAR): BOOLEAN;
  BEGIN IF fin >= 0 THEN File.Close(fin) END; Full(name); fin := File.Open(full)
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
  BEGIN IF fout >= 0 THEN File.Close(fout) END; Full(name); fout := File.Create(full)
    RETURN fout >= 0
  END OpenOut;

  PROCEDURE Write*(ch: CHAR);
  BEGIN IF fout >= 0 THEN File.Write(fout, ORD(ch)) END
  END Write;

  PROCEDURE CloseOut*;
  BEGIN IF fout >= 0 THEN File.Close(fout); fout := -1 END
  END CloseOut;

  PROCEDURE Delete*(name: ARRAY OF CHAR);
  BEGIN Full(name); File.Delete(full)
  END Delete;

  (* the second channel: the symbol files (.smb) *)
  PROCEDURE OpenSymIn*(name: ARRAY OF CHAR): BOOLEAN;
  BEGIN IF fsi >= 0 THEN File.Close(fsi) END; Full(name); fsi := File.Open(full)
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
  BEGIN IF fso >= 0 THEN File.Close(fso) END; Full(name); fso := File.Create(full)
    RETURN fso >= 0
  END OpenSymOut;

  PROCEDURE WriteSym*(ch: CHAR);
  BEGIN IF fso >= 0 THEN File.Write(fso, ORD(ch)) END
  END WriteSym;

  PROCEDURE CloseSymOut*;
  BEGIN IF fso >= 0 THEN File.Close(fso); fso := -1 END
  END CloseSymOut;

BEGIN
  fin := -1; fout := -1; fsi := -1; fso := -1; dir[0] := 0X
END XLIO.
