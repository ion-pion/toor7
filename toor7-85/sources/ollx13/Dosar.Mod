MODULE Dosar; (* stand-in for Dosar ("folder") of Eula Oberon, so OLLX also runs with oberonc (Java).
  The exported names (Cale = path, Exista = exists, EsteDosar = is a folder, Sterge = delete) stay as the phone's
  module has them, so the same XLIO compiles on both. *)
  IMPORT Files;
  PROCEDURE Cale*(name: ARRAY OF CHAR; VAR path: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(name)) & (name[i] # 0X) & (i < LEN(path) - 1) DO path[i] := name[i]; INC(i) END; path[i] := 0X
  END Cale;
  PROCEDURE Exista*(path: ARRAY OF CHAR): BOOLEAN; BEGIN RETURN Files.Exists(path) END Exista;
  PROCEDURE EsteDosar*(path: ARRAY OF CHAR): BOOLEAN; BEGIN RETURN FALSE END EsteDosar;
  PROCEDURE Sterge*(path: ARRAY OF CHAR): BOOLEAN; BEGIN RETURN Files.Delete(path) = 0 END Sterge;
END Dosar.
