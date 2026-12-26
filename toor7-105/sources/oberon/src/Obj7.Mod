MODULE Obj7;  (* OBJ 7 (23 Dec 2026, Toor7-93): one module, from its source to its object file, in one step and in memory:
     OLLX (XLP) writes LLVM IR into XLIO.text and the interface into XLIO.sym; LLX (Llx2) makes machine code of it -> Name.Obj.
     An object file: "OBJ7", key, name; the modules it imports, with their keys; the interface; the sizes of code, data and variables;
     the symbols; the places to complete; the code and the data. Modules loads it. The key changes when the interface changes: a module
     compiled against an older interface is not loaded, it says which one must be compiled again.
     Make is used by Compiler (in the Oberon) and by OMAKE.ELF (OmakeN, a program). What goes wrong is said with Out. Pion & Claude, 23.12.2026 *)

  IMPORT Out, File, XLS, XLIO, XLP, Llx2;

  VAR name*: ARRAY 48 OF CHAR;   (* the module made last *)
    size*: INTEGER;              (* the length of its .ll: how much work it was *)
    objSize*: INTEGER;           (* the length of its object file *)
    errors*: INTEGER;            (* how many mistakes in the source; XLS has them. Compiler shows them itself (quiet) *)
    quiet*: BOOLEAN;
    smb: ARRAY 32768 OF CHAR;

  PROCEDURE KeyOf(n: ARRAY OF CHAR): INTEGER;   (* the key in the object file of module n (or of its .smb, for what is in OBERON.ELF), 0 = it is not there *)
    VAR h, k, m, i, e: INTEGER; f: ARRAY 64 OF CHAR;
  BEGIN i := 0; WHILE (i < LEN(n)) & (n[i] # 0X) & (i < 48) DO f[i] := n[i]; INC(i) END; e := i + 1; f[i] := "."; f[i + 1] := "O"; f[i + 2] := "b"; f[i + 3] := "j"; f[i + 4] := 0X;
    k := 0; h := File.Open(f);
    IF h >= 0 THEN
      FOR i := 0 TO 3 DO m := File.Read(h) END;
      FOR i := 0 TO 3 DO m := File.Read(h); k := k + LSL(m MOD 256, 8 * i) END; File.Close(h)
    ELSE
      f[e] := "s"; f[e + 1] := "m"; f[e + 2] := "b"; h := File.Open(f);
      IF h >= 0 THEN i := 0; m := File.Read(h); WHILE (m >= 0) & (i < LEN(smb)) DO smb[i] := CHR(m); INC(i); m := File.Read(h) END; File.Close(h); k := Llx2.Key(smb, i) END
    END
    RETURN k
  END KeyOf;

  PROCEDURE ModName;   (* from the interface: "M name" *)
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (XLIO.sym[i + 2] > " ") & (i < 47) DO name[i] := XLIO.sym[i + 2]; INC(i) END; name[i] := 0X
  END ModName;

  PROCEDURE Length(f: ARRAY OF CHAR): INTEGER;
    VAR h, n: INTEGER;
  BEGIN n := 0; h := File.Open(f); IF h >= 0 THEN WHILE File.Read(h) >= 0 DO INC(n) END; File.Close(h) END; RETURN n
  END Length;

  PROCEDURE Quiet*; BEGIN quiet := TRUE END Quiet;

  PROCEDURE Make*(src: ARRAY OF CHAR): BOOLEAN;   (* Name.Mod -> Name.Obj, here in this folder; the source can be any file *)
    VAR e, i: INTEGER; f: ARRAY 64 OF CHAR; ok: BOOLEAN;
  BEGIN
    XLIO.InMemory(TRUE); ok := FALSE; errors := 0; name[0] := 0X; size := 0;
    e := XLP.Compile(src, "Module.ll", FALSE);
    IF e < 0 THEN Out.String("  cannot find "); Out.String(src); Out.Ln
    ELSIF e > 0 THEN
      errors := e;
      IF ~quiet THEN FOR i := 0 TO e - 1 DO
        Out.String("  line "); Out.Int(XLS.errLine[i], 0); Out.String(", column "); Out.Int(XLS.errCol[i], 0); Out.String(": "); Out.String(XLS.errMsg[i]); Out.Ln
      END END
    ELSIF XLIO.len >= XLIO.TextSize - 2 THEN Out.String("  the module is too large"); Out.Ln
    ELSE
      ModName; size := XLIO.len;
      Llx2.Reset; Llx2.Safe; Llx2.Text(XLIO.text, XLIO.len);
      i := 0; WHILE name[i] # 0X DO f[i] := name[i]; INC(i) END; f[i] := "."; f[i + 1] := "O"; f[i + 2] := "b"; f[i + 3] := "j"; f[i + 4] := 0X;
      IF Llx2.errors = 0 THEN Llx2.Object(f, name, XLIO.sym, XLIO.symLen, KeyOf) END;
      ok := Llx2.errors = 0; objSize := Length(f)
    END;
    XLIO.InMemory(FALSE)
    RETURN ok
  END Make;

BEGIN quiet := FALSE
END Obj7.
