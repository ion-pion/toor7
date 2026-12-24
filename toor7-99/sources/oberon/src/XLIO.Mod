MODULE XLIO; (* OLL v7 - file input/output, NATIVE variant (OLLX 13 compiled by itself): the built-in File module,
  with handles (a handle still open is closed before the next open: there are only 16). Used for the native compiler ollx (Linux, Toor7) and, in memory, by the Oberon of Toor7; the Eula/oberonc variant uses Files and Dosar.
  Same procedures as the Eula variant, so XLS/XLM/XLP do not change. Pion & Claude, 15.12.2026
  Toor7-93: inMem = TRUE (Obj7 sets it): the .ll goes into text, the interface of the module into sym, and the interface of an
  imported module Oth is read from Oth.Obj, where it stands in front of the code. So a module is one source and one object file. *)

  IMPORT File;

  CONST TextSize* = 4194304; SymSize* = 262144;

  VAR fin, fout, fsi, fso: INTEGER;   (* handles, -1 = closed *)
    inMem*: BOOLEAN; symLeft: INTEGER;   (* symLeft: how much of the interface in an object file was not read yet; -1 = a .smb file *)
    text*: ARRAY TextSize OF CHAR; len*: INTEGER;   (* the .ll; len = TextSize: it did not fit *)
    sym*: ARRAY SymSize OF CHAR; symLen*: INTEGER;
    dir: ARRAY 128 OF CHAR;              (* ollx -d DIR: the folder of the sources, the .ll and the .smb *)
    full: ARRAY 400 OF CHAR;

  PROCEDURE SetDir*(d: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(d)) & (d[i] # 0X) & (i < 126) DO dir[i] := d[i]; INC(i) END; dir[i] := 0X
  END SetDir;

  PROCEDURE InMemory*(on: BOOLEAN); BEGIN inMem := on END InMemory;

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
  BEGIN IF fout >= 0 THEN File.Close(fout); fout := -1 END; len := 0;
    IF ~inMem THEN Full(name); fout := File.Create(full) END
    RETURN inMem OR (fout >= 0)
  END OpenOut;

  PROCEDURE Write*(ch: CHAR);
  BEGIN IF inMem THEN IF len < TextSize THEN text[len] := ch; INC(len) END ELSIF fout >= 0 THEN File.Write(fout, ORD(ch)) END
  END Write;

  PROCEDURE CloseOut*;
  BEGIN IF fout >= 0 THEN File.Close(fout); fout := -1 END
  END CloseOut;

  PROCEDURE Delete*(name: ARRAY OF CHAR);
  BEGIN IF ~inMem THEN Full(name); File.Delete(full) END
  END Delete;

  (* the second channel: the symbol files (.smb) *)
  PROCEDURE Num(): INTEGER;   (* 4 bytes *)
    VAR a, b, c, d: INTEGER;
  BEGIN a := File.Read(fsi); b := File.Read(fsi); c := File.Read(fsi); d := File.Read(fsi)
    RETURN a + b * 256 + c * 65536 + d * 1000000H
  END Num;

  PROCEDURE SkipName;
    VAR c: INTEGER;
  BEGIN REPEAT c := File.Read(fsi) UNTIL c <= 0
  END SkipName;

  PROCEDURE OpenSymIn*(name: ARRAY OF CHAR): BOOLEAN;
    VAR k, n: INTEGER;
  BEGIN IF fsi >= 0 THEN File.Close(fsi) END; Full(name); symLeft := -1;
    IF inMem THEN   (* Oth.smb -> Oth.Obj: "OBJ7", its key, its name, the modules it imports with their keys, the interface *)
      k := 0; WHILE full[k] # 0X DO INC(k) END; full[k - 3] := "O"; full[k - 2] := "b"; full[k - 1] := "j"
    END;
    fsi := File.Open(full);
    IF inMem & (fsi >= 0) THEN
      IF Num() = 374A424FH THEN n := Num(); SkipName; n := Num(); WHILE n > 0 DO SkipName; k := Num(); DEC(n) END; symLeft := Num()
      ELSE File.Close(fsi); fsi := -1
      END
    ELSIF inMem THEN full[k - 3] := "s"; full[k - 2] := "m"; full[k - 1] := "b"; fsi := File.Open(full)   (* a module inside OBERON.ELF: Kern, Maths1, Modules *)
    END
    RETURN fsi >= 0
  END OpenSymIn;

  PROCEDURE ReadSym*(VAR ch: CHAR);
    VAR b: INTEGER;
  BEGIN ch := 0X;
    IF fsi >= 0 THEN
      b := -1; IF symLeft # 0 THEN b := File.Read(fsi); IF symLeft > 0 THEN DEC(symLeft) END END;
      IF b >= 0 THEN ch := CHR(b) ELSE File.Close(fsi); fsi := -1 END
    END
  END ReadSym;

  PROCEDURE CloseSymIn*;
  BEGIN IF fsi >= 0 THEN File.Close(fsi); fsi := -1 END
  END CloseSymIn;

  PROCEDURE OpenSymOut*(name: ARRAY OF CHAR): BOOLEAN;
  BEGIN IF fso >= 0 THEN File.Close(fso); fso := -1 END; symLen := 0;
    IF ~inMem THEN Full(name); fso := File.Create(full) END
    RETURN inMem OR (fso >= 0)
  END OpenSymOut;

  PROCEDURE WriteSym*(ch: CHAR);
  BEGIN IF inMem THEN IF symLen < SymSize THEN sym[symLen] := ch; INC(symLen) END ELSIF fso >= 0 THEN File.Write(fso, ORD(ch)) END
  END WriteSym;

  PROCEDURE CloseSymOut*;
  BEGIN IF fso >= 0 THEN File.Close(fso); fso := -1 END
  END CloseSymOut;

BEGIN
  fin := -1; fout := -1; fsi := -1; fso := -1; dir[0] := 0X; inMem := FALSE; len := 0; symLen := 0; symLeft := -1
END XLIO.
