MODULE Pipe1;  (* PIPE 1 (15 dec 2026): English edition of Teava8 - the pipes of the Linux programs on Toor7.
     A pipe = a 64 KB ring inside the kernel, with a read end and a write end (the bridge gives out the fds). Data comes
     and goes straight from the program's memory (Nucleu36). 16 pipes.
     A pipe can be held by several programs (shell: "ls | wc" - ls has the write end, wc the read end). Each end knows
     which groups hold it; Give(p, end, g) hands it to another one too (the bridge, at execve), Close takes it back;
     the end really closes when nobody holds it any more (end of data / EPIPE).
     Pion & Claude, 14.12.2026 / 15.12.2026 *)
  IMPORT SYSTEM, KSpace;

  CONST NT = 16; B = 65536;

  VAR
    buf: ARRAY NT * B OF CHAR;
    rd, n, readers, writers: ARRAY NT OF INTEGER;   (* where we read, how many bytes; how many groups hold the read / write end *)
    holds: ARRAY NT, 2, 64 OF BOOLEAN;   (* holds[p, end, g]: group g has the end *)
    tmp: ARRAY 4096 OF CHAR;

  PROCEDURE New*(g: INTEGER): INTEGER;   (* a free pipe, -1 *)
    VAR p, r: INTEGER;
  BEGIN
    r := -1; p := NT - 1;
    WHILE p >= 0 DO IF (readers[p] = 0) & (writers[p] = 0) THEN r := p END; DEC(p) END;
    IF (r >= 0) & (g >= 0) & (g < 64) THEN
      rd[r] := 0; n[r] := 0; readers[r] := 1; writers[r] := 1;
      FOR p := 0 TO 63 DO holds[r, 0, p] := FALSE; holds[r, 1, p] := FALSE END;
      holds[r, 0, g] := TRUE; holds[r, 1, g] := TRUE
    ELSE r := -1
    END
    RETURN r
  END New;

  PROCEDURE Has(p, c, g: INTEGER): BOOLEAN;   (* group g holds end c of pipe p *)
  BEGIN RETURN (p >= 0) & (p < NT) & (g >= 0) & (g < 64) & holds[p, c, g]
  END Has;

  PROCEDURE Give*(p, c, g: INTEGER);   (* group g holds end c as well *)
  BEGIN
    IF (p >= 0) & (p < NT) & (c >= 0) & (c < 2) & (g >= 0) & (g < 64) & ((readers[p] > 0) OR (writers[p] > 0)) & ~holds[p, c, g] THEN
      holds[p, c, g] := TRUE; IF c = 0 THEN INC(readers[p]) ELSE INC(writers[p]) END
    END
  END Give;

  PROCEDURE Write*(p, off, count, g: INTEGER): INTEGER;   (* how many went in (0 = full); -32: nobody reads any more *)
    VAR k, i, w, piece, f: INTEGER;
  BEGIN
    f := -9;
    IF Has(p, 1, g) THEN
      IF readers[p] = 0 THEN f := -32
      ELSE
        f := 0;
        WHILE (count > 0) & (n[p] < B) DO
          piece := count; IF piece > LEN(tmp) THEN piece := LEN(tmp) END; IF piece > B - n[p] THEN piece := B - n[p] END;
          KSpace.FromProgram(SYSTEM.ADR(tmp[0]), off, piece);
          w := (rd[p] + n[p]) MOD B;
          FOR i := 0 TO piece - 1 DO buf[p * B + (w + i) MOD B] := tmp[i] END;
          n[p] := n[p] + piece; off := off + piece; count := count - piece; f := f + piece
        END
      END
    END
    RETURN f
  END Write;

  PROCEDURE Read*(p, off, count, g: INTEGER): INTEGER;   (* how many bytes; 0 = end (nobody writes any more); -11 = nothing yet *)
    VAR k, i, piece, f: INTEGER;
  BEGIN
    f := -9;
    IF Has(p, 0, g) THEN
      IF n[p] = 0 THEN IF writers[p] = 0 THEN f := 0 ELSE f := -11 END
      ELSE
        f := 0;
        WHILE (count > 0) & (n[p] > 0) DO
          piece := count; IF piece > LEN(tmp) THEN piece := LEN(tmp) END; IF piece > n[p] THEN piece := n[p] END;
          FOR i := 0 TO piece - 1 DO tmp[i] := buf[p * B + (rd[p] + i) MOD B] END;
          KSpace.ToProgram(off, SYSTEM.ADR(tmp[0]), piece);
          rd[p] := (rd[p] + piece) MOD B; n[p] := n[p] - piece; off := off + piece; count := count - piece; f := f + piece
        END
      END
    END
    RETURN f
  END Read;

  PROCEDURE State*(p, g: INTEGER): INTEGER;   (* 1 readable (data or end), 2 writable, 4 the other end is closed *)
    VAR s: INTEGER;
  BEGIN
    s := 0;
    IF Has(p, 0, g) OR Has(p, 1, g) THEN
      IF (n[p] > 0) OR (writers[p] = 0) THEN s := s + 1 END;
      IF (n[p] < B) & (readers[p] > 0) THEN s := s + 2 END;
      IF (writers[p] = 0) OR (readers[p] = 0) THEN s := s + 4 END
    END
    RETURN s
  END State;

  PROCEDURE Close*(p, end, g: INTEGER);   (* end 0 = read, 1 = write *)
  BEGIN
    IF (end >= 0) & (end < 2) & Has(p, end, g) THEN
      holds[p, end, g] := FALSE; IF end = 0 THEN DEC(readers[p]) ELSE DEC(writers[p]) END
    END
  END Close;

  PROCEDURE ForgetGroup*(g: INTEGER);   (* the program has ended: its pipes are freed *)
    VAR p: INTEGER;
  BEGIN FOR p := 0 TO NT - 1 DO Close(p, 0, g); Close(p, 1, g) END
  END ForgetGroup;

  PROCEDURE Init;
    VAR p: INTEGER;
  BEGIN FOR p := 0 TO NT - 1 DO readers[p] := 0; writers[p] := 0 END
  END Init;

BEGIN Init
END Pipe1.
