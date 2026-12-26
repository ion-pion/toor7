MODULE Files2;  (* Toor7-98 (24 dec 2026): the files that only pass (Passing: the page that comes, its pictures, the pages kept for BACK, what is
     copied) stay in memory even when there is a stick: quicker, and the stick is not worn by reading the news.
   FILES 2 (23 dec 2026, Toor7-91): Files1, and the internal disk: with the word "disk" on the command line (the Gate puts it
     there when it starts the Toor7 installed on the disk) the root is the folder TOOR7 of the disk, not the stick.
     New for the server: Put (many bytes at once), End (closes and says if all went well), Drop, Dir / Next, Room.
   FILES 1 (15 dec 2026): English edition of Fisiere3 - the files of the Toor7 kernel, in Oberon.
     If there is a stick, files are read and written straight on it, through Fat7 (USB + FAT32, all Oberon);
       a written file appears on the stick when it is closed (fclose) - nothing is lost if the power goes off.
       Names without "/" go into PIXIPOGO/. A name that starts with ":" is a path from the root of the stick
       (":PIXIPOGO/A", ":EFI"), without PIXIPOGO/ in front - for the Linux programs (InfoS, EntryS, Position, Size,
       MakeDirS, DeleteS).
     Without a stick (QEMU, or a stick without FAT32): files stay in memory.
     Handles 1..MH reach the runtime as FILE* (small numbers). Pion & Claude, 10.12.2026 / 15.12.2026 *)

  IMPORT SYSTEM, Out, Fat9, KCube, KStart;

  CONST
    MH = 40;    (* files open at the same time *)
    MR = 64;    (* files in memory (without a stick) *)
    FREE = 0; FREAD = 1; FWRITE = 2; MREAD = 3; MWRITE = 4;

  VAR
    started, stick: BOOLEAN;
    kind, fh, pos: ARRAY MH + 1 OF INTEGER;           (* the handle: what it is, the Fat7 handle / the memory file, the position *)
    rName: ARRAY MR OF ARRAY 64 OF CHAR;              (* files in memory *)
    rAdr, rLen, rCap: ARRAY MR OF INTEGER;
    pass: ARRAY 200 OF CHAR;                          (* PIXIPOGO/, then the names that only pass, a blank after each *)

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

  PROCEDURE Word(w: ARRAY OF CHAR): BOOLEAN;   (* is w on the command line, as a whole word? *)
    VAR a, i, k, c: INTEGER; yes: BOOLEAN;
  BEGIN a := KStart.CmdLine(); yes := FALSE; i := 0;
    WHILE ~yes & (SYSTEM.GET8(a + i) # 0) DO
      k := 0; WHILE (k < LEN(w)) & (w[k] # 0X) & (SYSTEM.GET8(a + i + k) = ORD(w[k])) DO INC(k) END;
      IF (k = LEN(w)) OR (w[k] = 0X) THEN c := SYSTEM.GET8(a + i + k); yes := (c = 0) OR (c = 32) END; INC(i)
    END
    RETURN yes
  END Word;

  PROCEDURE Start;   (* the first time: look for the disk or the stick *)
    VAR ok: BOOLEAN;
  BEGIN
    IF ~started THEN
      started := TRUE;
      pass := "PIXIPOGO/net.html net-ok.txt web.dat web-ok.txt web-body.txt zyn.html zyn-console.txt zyn-demo.html zyn-fetch.html films.html clip-in.txt clip-out.txt clip-go clip-req ";
      stick := FALSE;
      IF Word(" disk") THEN stick := Fat9.MountDisk(); IF ~stick THEN Out.String("Files2: Toor7 is not on the disk; looking for the stick"); Out.Ln END END;
      IF ~stick THEN stick := Fat9.Mount() END;
      IF stick THEN ok := Fat9.MakeDir("PIXIPOGO");
        IF Fat9.onDisk THEN Out.String("Files2: from the disk; files go straight onto it, in TOOR7/PIXIPOGO/")
        ELSE Out.String("Files2: the stick is mounted; files go straight onto it, in PIXIPOGO/") END; Out.Ln
      ELSE Out.String("Files2: no FAT32 stick; files stay in memory"); Out.Ln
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

  PROCEDURE Passing(s: ARRAY OF CHAR): BOOLEAN;   (* a file of PIXIPOGO that nobody needs after the machine stops (the names are given in Start) *)
    VAR i, k, a: INTEGER; yes: BOOLEAN;
  BEGIN
    yes := FALSE; i := 0; a := 0; WHILE (a < 9) & (s[a] = pass[a]) DO INC(a) END;   (* "PIXIPOGO/" *)
    IF a = 9 THEN
      i := 9;
      WHILE ~yes & (pass[i] # 0X) DO
        k := 9; WHILE (pass[i] > " ") & (pass[i] = s[k]) DO INC(i); INC(k) END;
        IF (pass[i] = " ") & (s[k] = 0X) THEN yes := TRUE
        ELSE WHILE pass[i] > " " DO INC(i) END; IF pass[i] = " " THEN INC(i) END
        END
      END;
      IF ~yes & (s[9] = "n") & (s[10] = "c") & (s[11] >= "0") & (s[11] <= "9") THEN   (* nc0.htm .. nc23.htm *)
        k := 12; IF (s[k] >= "0") & (s[k] <= "9") THEN INC(k) END;
        yes := (s[k] = ".") & (s[k + 1] = "h") & (s[k + 2] = "t") & (s[k + 3] = "m") & (s[k + 4] = 0X)
      END
    END
    RETURN yes
  END Passing;

  PROCEDURE Forget(k: INTEGER);   (* memory file k *)
  BEGIN rName[k][0] := 0X; IF rAdr[k] # 0 THEN KCube.Free(rAdr[k]) END; rAdr[k] := 0; rCap[k] := 0; rLen[k] := 0
  END Forget;

  (* adrName: C string; write: TRUE = a new file (or rewritten). Returns the handle 1..MH, 0 = it does not work *)
  PROCEDURE Open*(adrName: INTEGER; write: BOOLEAN): INTEGER;
    VAR h, k, i: INTEGER; s: ARRAY 256 OF CHAR;
  BEGIN
    Start; PathOf(adrName, s); h := FreeHandle();
    IF h > 0 THEN
      IF stick & ~Passing(s) THEN
        IF write THEN k := Fat9.Create(s); kind[h] := FWRITE ELSE k := Fat9.Open(s); kind[h] := FREAD END;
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
      IF kind[h] = FREAD THEN r := Fat9.Read(fh[h])
      ELSIF kind[h] = MREAD THEN k := fh[h]; IF pos[h] < rLen[k] THEN r := SYSTEM.GET8(rAdr[k] + pos[h]); INC(pos[h]) END
      END
    END
    RETURN r
  END Read;

  PROCEDURE Block*(h, adr, n: INTEGER): INTEGER;   (* up to n bytes at address adr; how many came (Toor7-86) *)
    VAR r, k: INTEGER;
  BEGIN r := 0;
    IF Valid(h) THEN
      IF kind[h] = FREAD THEN r := Fat9.Block(fh[h], adr, n)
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
      IF kind[h] = FWRITE THEN Fat9.Write(fh[h], b MOD 256); IF ~Fat9.Failed(fh[h]) THEN r := b MOD 256 END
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
      IF (kind[h] = FREAD) OR (kind[h] = FWRITE) THEN Fat9.Close(fh[h]) END;
      kind[h] := FREE
    END
  END Close;

  PROCEDURE Delete*(adrName: INTEGER): BOOLEAN;
    VAR s: ARRAY 256 OF CHAR; k: INTEGER; ok: BOOLEAN;
  BEGIN
    Start; PathOf(adrName, s);
    IF stick & ~Passing(s) THEN ok := Fat9.Delete(s)
    ELSE k := Find(s); ok := k >= 0; IF ok THEN Forget(k) END
    END
    RETURN ok
  END Delete;

  (* ---------- for the Linux programs (paths from the root, without ":") ---------- *)

  PROCEDURE InfoS*(s: ARRAY OF CHAR; VAR sz, dir: INTEGER): BOOLEAN;
    VAR k: INTEGER; ok: BOOLEAN;
  BEGIN Start;
    IF stick & ~Passing(s) THEN ok := Fat9.Info(s, sz, dir)
    ELSE k := Find(s); ok := k >= 0; dir := 0; sz := 0; IF ok THEN sz := rLen[k] END
    END
    RETURN ok
  END InfoS;

  PROCEDURE EntryS*(s: ARRAY OF CHAR; k: INTEGER; VAR name: ARRAY OF CHAR; VAR sz, dir: INTEGER): BOOLEAN;
    VAR ok: BOOLEAN;
  BEGIN Start; ok := stick & Fat9.Entry(s, k, name, sz, dir)
    RETURN ok
  END EntryS;

  PROCEDURE Position*(h, p: INTEGER): INTEGER;   (* p < 0: only where it is; only files open for reading can move *)
    VAR r: INTEGER;
  BEGIN r := -1;
    IF Valid(h) THEN
      IF (kind[h] = FREAD) OR (kind[h] = FWRITE) THEN r := Fat9.Seek(fh[h], p)
      ELSIF kind[h] = MREAD THEN IF p >= 0 THEN IF p > rLen[fh[h]] THEN p := rLen[fh[h]] END; pos[h] := p END; r := pos[h]
      ELSE r := rLen[fh[h]]
      END
    END
    RETURN r
  END Position;

  PROCEDURE Size*(h: INTEGER): INTEGER;
    VAR r: INTEGER;
  BEGIN r := -1;
    IF Valid(h) THEN IF (kind[h] = FREAD) OR (kind[h] = FWRITE) THEN r := Fat9.Size(fh[h]) ELSE r := rLen[fh[h]] END END
    RETURN r
  END Size;

  PROCEDURE MakeDirS*(s: ARRAY OF CHAR): BOOLEAN;
  BEGIN Start
    RETURN stick & Fat9.MakeDir(s)
  END MakeDirS;

  PROCEDURE DeleteS*(s: ARRAY OF CHAR): BOOLEAN;
    VAR k: INTEGER; ok: BOOLEAN;
  BEGIN Start;
    IF stick & ~Passing(s) THEN ok := Fat9.Delete(s) ELSE k := Find(s); ok := k >= 0; IF ok THEN Forget(k) END END
    RETURN ok
  END DeleteS;

  (* ---------- for the server (Toor7-91) ---------- *)

  PROCEDURE Put*(h, adr, n: INTEGER): BOOLEAN;   (* n bytes at once *)
    VAR ok: BOOLEAN; i: INTEGER;
  BEGIN ok := Valid(h);
    IF ok THEN
      IF kind[h] = FWRITE THEN ok := Fat9.Put(fh[h], adr, n)
      ELSE i := 0; WHILE ok & (i < n) DO ok := Write(h, SYSTEM.GET8(adr + i)) >= 0; INC(i) END
      END
    END
    RETURN ok
  END Put;

  PROCEDURE End*(h: INTEGER): BOOLEAN;   (* closes a written file; FALSE = it is not there *)
    VAR ok: BOOLEAN;
  BEGIN ok := Valid(h);
    IF ok THEN ok := kind[h] # FWRITE; Close(h); ok := ok OR Fat9.closedOk END
    RETURN ok
  END End;

  PROCEDURE Drop*(h: INTEGER);   (* a file that did not come to its end leaves nothing behind *)
  BEGIN IF Valid(h) THEN IF kind[h] = FWRITE THEN Fat9.Drop(fh[h]); kind[h] := FREE ELSE Close(h) END END
  END Drop;

  PROCEDURE Dir*(s: ARRAY OF CHAR): BOOLEAN;
  BEGIN Start
    RETURN stick & Fat9.Dir(s)
  END Dir;

  PROCEDURE Next*(VAR name: ARRAY OF CHAR; VAR sz, dir: INTEGER): BOOLEAN;
  BEGIN RETURN stick & Fat9.Next(name, sz, dir)
  END Next;

  PROCEDURE Room*(): INTEGER;   (* free, in KB *)
    VAR r: INTEGER;
  BEGIN Start; r := 0; IF stick THEN r := Fat9.Room() END
    RETURN r
  END Room;

  PROCEDURE Idle*; BEGIN IF stick THEN Fat9.Idle END END Idle;   (* Toor7-102: the room is counted little by little *)

  PROCEDURE OnDisk*(): BOOLEAN;   (* the internal disk? *)
  BEGIN Start
    RETURN stick & Fat9.onDisk
  END OnDisk;

  PROCEDURE RenameS*(s, t: ARRAY OF CHAR): BOOLEAN;
  BEGIN Start
    RETURN stick & Fat9.Rename(s, t)
  END RenameS;

  PROCEDURE RemoveDirS*(s: ARRAY OF CHAR): BOOLEAN;
  BEGIN Start
    RETURN stick & Fat9.RemoveDir(s)
  END RemoveDirS;

  PROCEDURE Append*(adrName: INTEGER): INTEGER;   (* like Open, to write at the end *)
    VAR h, k: INTEGER; s: ARRAY 256 OF CHAR;
  BEGIN Start; PathOf(adrName, s); h := 0;
    IF ~stick THEN k := Find(s); h := Open(adrName, k < 0); IF (k >= 0) & (h > 0) THEN kind[h] := MWRITE END
    ELSE h := FreeHandle(); IF h > 0 THEN k := Fat9.Append(s); IF k < 0 THEN h := 0 ELSE kind[h] := FWRITE; fh[h] := k; pos[h] := 0 END END
    END
    RETURN h
  END Append;

  PROCEDURE OnStick*(): BOOLEAN;   (* do files go to the stick? *)
  BEGIN Start; RETURN stick
  END OnStick;

END Files2.
