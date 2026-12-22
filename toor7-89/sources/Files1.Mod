MODULE Files1;  (* FILES 1 (15 dec 2026): English edition of Fisiere3 - the files of the Toor7 kernel, in Oberon.
     If there is a stick, files are read and written straight on it, through Fat7 (USB + FAT32, all Oberon);
       a written file appears on the stick when it is closed (fclose) - nothing is lost if the power goes off.
       Names without "/" go into PIXIPOGO/. A name that starts with ":" is a path from the root of the stick
       (":PIXIPOGO/A", ":EFI"), without PIXIPOGO/ in front - for the Linux programs (InfoS, EntryS, Position, Size,
       MakeDirS, DeleteS).
     Without a stick (QEMU, or a stick without FAT32): files stay in memory.
     Handles 1..MH reach the runtime as FILE* (small numbers). Pion & Claude, 10.12.2026 / 15.12.2026 *)

  IMPORT SYSTEM, Out, Fat8, KCube;

  CONST
    MH = 40;    (* files open at the same time *)
    MR = 64;    (* files in memory (without a stick) *)
    FREE = 0; FREAD = 1; FWRITE = 2; MREAD = 3; MWRITE = 4;

  VAR
    started, stick: BOOLEAN;
    kind, fh, pos: ARRAY MH + 1 OF INTEGER;           (* the handle: what it is, the Fat7 handle / the memory file, the position *)
    rName: ARRAY MR OF ARRAY 64 OF CHAR;              (* files in memory *)
    rAdr, rLen, rCap: ARRAY MR OF INTEGER;

  PROCEDURE PathOf(a: INTEGER; VAR s: ARRAY OF CHAR);   (* C string -> path on the stick ("NAME" -> "PIXIPOGO/NAME"; ":A/B" -> "A/B") *)
    VAR i, k, c: INTEGER; slash: BOOLEAN;
  BEGIN
    k := 0;
    IF SYSTEM.GET8(a) = ORD(":") THEN   (* a path from the root, as it is *)
      INC(a)
    ELSE
      WHILE SYSTEM.GET8(a) = ORD("/") DO INC(a) END;
      slash := FALSE; i := 0; c := SYSTEM.GET8(a);
      WHILE c # 0 DO IF c = ORD("/") THEN slash := TRUE END; INC(i); c := SYSTEM.GET8(a + i) END;
      IF ~slash THEN
        s[0] := "P"; s[1] := "I"; s[2] := "X"; s[3] := "I"; s[4] := "P"; s[5] := "O"; s[6] := "G"; s[7] := "O"; s[8] := "/"; k := 9
      END
    END;
    i := 0; c := SYSTEM.GET8(a);
    WHILE (c # 0) & (k < LEN(s) - 1) DO s[k] := CHR(c); INC(k); INC(i); c := SYSTEM.GET8(a + i) END;
    s[k] := 0X
  END PathOf;

  PROCEDURE Same(a, b: ARRAY OF CHAR): BOOLEAN;
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(a)) & (i < LEN(b)) & (a[i] # 0X) & (a[i] = b[i]) DO INC(i) END
    RETURN ((i = LEN(a)) OR (a[i] = 0X)) & ((i = LEN(b)) OR (b[i] = 0X))
  END Same;

  PROCEDURE Start;   (* the first time: look for the stick *)
    VAR ok: BOOLEAN;
  BEGIN
    IF ~started THEN
      started := TRUE;
      stick := Fat8.Mount();
      IF stick THEN ok := Fat8.MakeDir("PIXIPOGO");
        Out.String("Files1: the stick is mounted; files go straight onto it, in PIXIPOGO/"); Out.Ln
      ELSE Out.String("Files1: no FAT32 stick; files stay in memory"); Out.Ln
      END
    END
  END Start;

  PROCEDURE FreeHandle(): INTEGER;
    VAR h: INTEGER;
  BEGIN h := 1; WHILE (h <= MH) & (kind[h] # FREE) DO INC(h) END; IF h > MH THEN h := 0 END
    RETURN h
  END FreeHandle;

  PROCEDURE Find(s: ARRAY OF CHAR): INTEGER;   (* the memory file named s, -1 = none *)
    VAR i, r: INTEGER;
  BEGIN r := -1; FOR i := 0 TO MR - 1 DO IF (r < 0) & (rName[i][0] # 0X) & Same(rName[i], s) THEN r := i END END
    RETURN r
  END Find;

  (* adrName: C string; write: TRUE = a new file (or rewritten). Returns the handle 1..MH, 0 = it does not work *)
  PROCEDURE Open*(adrName: INTEGER; write: BOOLEAN): INTEGER;
    VAR h, k, i: INTEGER; s: ARRAY 256 OF CHAR;
  BEGIN
    Start; PathOf(adrName, s); h := FreeHandle();
    IF h > 0 THEN
      IF stick THEN
        IF write THEN k := Fat8.Create(s); kind[h] := FWRITE ELSE k := Fat8.Open(s); kind[h] := FREAD END;
        IF k < 0 THEN kind[h] := FREE; h := 0 ELSE fh[h] := k; pos[h] := 0 END
      ELSE
        k := Find(s);
        IF write THEN
          IF k < 0 THEN i := 0; WHILE (i < MR) & (rName[i][0] # 0X) DO INC(i) END;
            IF i < MR THEN k := i; FOR i := 0 TO 63 DO rName[k][i] := s[i] END; rName[k][63] := 0X; rAdr[k] := 0; rCap[k] := 0 END
          END;
          IF k >= 0 THEN rLen[k] := 0; kind[h] := MWRITE END
        ELSIF k >= 0 THEN kind[h] := MREAD
        END;
        IF k < 0 THEN h := 0 ELSE fh[h] := k; pos[h] := 0 END
      END
    END
    RETURN h
  END Open;

  PROCEDURE Valid(h: INTEGER): BOOLEAN;
  BEGIN RETURN (h >= 1) & (h <= MH) & (kind[h] # FREE)
  END Valid;

  PROCEDURE Read*(h: INTEGER): INTEGER;   (* the next byte, -1 at the end *)
    VAR r, k: INTEGER;
  BEGIN r := -1;
    IF Valid(h) THEN
      IF kind[h] = FREAD THEN r := Fat8.Read(fh[h])
      ELSIF kind[h] = MREAD THEN k := fh[h]; IF pos[h] < rLen[k] THEN r := SYSTEM.GET8(rAdr[k] + pos[h]); INC(pos[h]) END
      END
    END
    RETURN r
  END Read;

  PROCEDURE Block*(h, adr, n: INTEGER): INTEGER;   (* up to n bytes at address adr; how many came (Toor7-86) *)
    VAR r, k: INTEGER;
  BEGIN r := 0;
    IF Valid(h) THEN
      IF kind[h] = FREAD THEN r := Fat8.Block(fh[h], adr, n)
      ELSIF kind[h] = MREAD THEN k := fh[h];
        WHILE (r < n) & (pos[h] < rLen[k]) DO SYSTEM.PUT8(adr + r, SYSTEM.GET8(rAdr[k] + pos[h])); INC(r); INC(pos[h]) END
      END
    END
    RETURN r
  END Block;

  PROCEDURE Write*(h, b: INTEGER): INTEGER;   (* b, or -1 if it does not work *)
    VAR r, k, nc, na, i: INTEGER;
  BEGIN r := -1;
    IF Valid(h) THEN
      IF kind[h] = FWRITE THEN Fat8.Write(fh[h], b MOD 256); r := b MOD 256
      ELSIF kind[h] = MWRITE THEN
        k := fh[h];
        IF rLen[k] = rCap[k] THEN   (* grow the piece *)
          IF rCap[k] = 0 THEN nc := 4096 ELSIF rCap[k] < 400000H THEN nc := rCap[k] * 2 ELSE nc := rCap[k] + 400000H END;   (* above 4 MB: 4 MB at a time *)
          na := KCube.Alloc(nc);
          IF na # 0 THEN
            FOR i := 0 TO rLen[k] - 1 DO SYSTEM.PUT8(na + i, SYSTEM.GET8(rAdr[k] + i)) END;
            IF rAdr[k] # 0 THEN KCube.Free(rAdr[k]) END;
            rAdr[k] := na; rCap[k] := nc
          END
        END;
        IF rLen[k] < rCap[k] THEN SYSTEM.PUT8(rAdr[k] + rLen[k], b MOD 256); INC(rLen[k]); r := b MOD 256 END
      END
    END
    RETURN r
  END Write;

  PROCEDURE Close*(h: INTEGER);
  BEGIN
    IF Valid(h) THEN
      IF (kind[h] = FREAD) OR (kind[h] = FWRITE) THEN Fat8.Close(fh[h]) END;
      kind[h] := FREE
    END
  END Close;

  PROCEDURE Delete*(adrName: INTEGER): BOOLEAN;
    VAR s: ARRAY 256 OF CHAR; k: INTEGER; ok: BOOLEAN;
  BEGIN
    Start; PathOf(adrName, s);
    IF stick THEN ok := Fat8.Delete(s)
    ELSE k := Find(s); ok := k >= 0;
      IF ok THEN rName[k][0] := 0X; IF rAdr[k] # 0 THEN KCube.Free(rAdr[k]) END; rAdr[k] := 0; rCap[k] := 0; rLen[k] := 0 END
    END
    RETURN ok
  END Delete;

  (* ---------- for the Linux programs (paths from the root, without ":") ---------- *)

  PROCEDURE InfoS*(s: ARRAY OF CHAR; VAR sz, dir: INTEGER): BOOLEAN;
    VAR k: INTEGER; ok: BOOLEAN;
  BEGIN Start;
    IF stick THEN ok := Fat8.Info(s, sz, dir)
    ELSE k := Find(s); ok := k >= 0; dir := 0; sz := 0; IF ok THEN sz := rLen[k] END
    END
    RETURN ok
  END InfoS;

  PROCEDURE EntryS*(s: ARRAY OF CHAR; k: INTEGER; VAR name: ARRAY OF CHAR; VAR sz, dir: INTEGER): BOOLEAN;
    VAR ok: BOOLEAN;
  BEGIN Start; ok := stick & Fat8.Entry(s, k, name, sz, dir)
    RETURN ok
  END EntryS;

  PROCEDURE Position*(h, p: INTEGER): INTEGER;   (* p < 0: only where it is; only files open for reading can move *)
    VAR r: INTEGER;
  BEGIN r := -1;
    IF Valid(h) THEN
      IF (kind[h] = FREAD) OR (kind[h] = FWRITE) THEN r := Fat8.Seek(fh[h], p)
      ELSIF kind[h] = MREAD THEN IF p >= 0 THEN IF p > rLen[fh[h]] THEN p := rLen[fh[h]] END; pos[h] := p END; r := pos[h]
      ELSE r := rLen[fh[h]]
      END
    END
    RETURN r
  END Position;

  PROCEDURE Size*(h: INTEGER): INTEGER;
    VAR r: INTEGER;
  BEGIN r := -1;
    IF Valid(h) THEN IF (kind[h] = FREAD) OR (kind[h] = FWRITE) THEN r := Fat8.Size(fh[h]) ELSE r := rLen[fh[h]] END END
    RETURN r
  END Size;

  PROCEDURE MakeDirS*(s: ARRAY OF CHAR): BOOLEAN;
  BEGIN Start
    RETURN stick & Fat8.MakeDir(s)
  END MakeDirS;

  PROCEDURE DeleteS*(s: ARRAY OF CHAR): BOOLEAN;
  BEGIN Start
    RETURN stick & Fat8.Delete(s)
  END DeleteS;

  PROCEDURE OnStick*(): BOOLEAN;   (* do files go to the stick? *)
  BEGIN Start; RETURN stick
  END OnStick;

END Files1.
