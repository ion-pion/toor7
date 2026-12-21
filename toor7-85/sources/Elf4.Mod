MODULE Elf4;  (* ELF 4 (15 dec 2026): English edition of Elf3 - the program loader of the Toor7 kernel, in Oberon.
     Reads NAME.ELF from the stick and checks it: ELF64, x86-64, executable, linked at 512 GB (0x8000000000), segments
     fit in the program's memory (the last MB is the stack); copies the PT_LOAD segments and starts the program in ring 3.
     Start("NAME.ELF@full" / "@half" / "@quarter", quantum) -> the task id, or:
       -1 no such file, -2 not a good ELF, -3 segment outside memory, -4 no memory / no tasks.
     Memory follows what the program needs: segments + 32 MB of heap + 1 MB of stack, rounded to 2 MB,
     between 32 MB and 768 MB (Pixipogo has ~190 MB of arrays).
     LINUX programs too: a Linux static-pie ELF (x86-64, ET_DYN, no interpreter: musl-gcc -static-pie,
     Rust/Zig/Go static-pie) is loaded at 512 GB like any fairy, gets the Linux start stack
     (argc, argv - the name and the words in NAME.ARG, if present -, env, auxv: AT_PHDR AT_PHENT AT_PHNUM AT_PAGESZ AT_ENTRY AT_RANDOM)
     and is marked "speaks Linux": its system calls are translated by the bridge (assembly) into Toor7 calls
     (files, screen, time, the network cells). The program relocates itself (static-pie), it need not know about Toor7.
     A Linux program gets 64 MB for brk + mmap: a shell with a pipe of 4 programs fits even in 1 GB.
     For execve: Args(adr, n, argc) sets the argv and env the next started Linux program gets
     (instead of name + NAME.ARG). The default environment has PATH=/PIXIPOGO and HOME=/PIXIPOGO. Up to 78 strings, ~1180 bytes.
     64-bit addresses do not fit in INTEGER: we work with offsets from 512 GB (the upper half must be 80H).
     History: Elf1 10.12.2026 (replaced sarcina22_fisier, C), Elf2 and Elf3 14.12.2026.
     Pion & Claude, 10.12.2026 / 15.12.2026 *)

  IMPORT SYSTEM, File, Sched1, KCube, KSpace, KLinux;

  CONST
    SIZE = 2000000H;   (* 32 MB, at least *)
    MAXSIZE = 30000000H;   (* 768 MB, at most (below 513 GB, where the fairy's screen is) *)
    HEAP = 2000000H;     (* 32 MB of heap above the segments *)
    HEAPL = 4000000H;    (* 64 MB for a Linux program *)
    STACK = 100000H;     (* 1 MB *)
    HIGH = 80H;           (* 0x8000000000 = 80H * 2^32 *)

  VAR names: ARRAY 64 OF ARRAY 64 OF CHAR;   (* the names of the tasks started from here (without @...) *)
    aB: ARRAY 1700 OF CHAR; aL, aC: INTEGER;   (* the arguments from execve: 0-terminated strings, the first aC are argv *)

  PROCEDURE Args*(adr, n, argc: INTEGER);   (* adr in the kernel; used by the next Linux program started *)
    VAR i: INTEGER;
  BEGIN
    IF n > LEN(aB) THEN n := LEN(aB) END;
    FOR i := 0 TO n - 1 DO aB[i] := CHR(SYSTEM.GET8(adr + i)) END;
    aL := n; aC := argc
  END Args;

  PROCEDURE PutString(VAR st: ARRAY OF CHAR; VAR sp: INTEGER; s: ARRAY OF CHAR): INTEGER;   (* where the string is *)
    VAR i, r: INTEGER;
  BEGIN r := sp; i := 0; WHILE s[i] # 0X DO st[sp] := s[i]; INC(sp); INC(i) END; st[sp] := 0X; INC(sp)
    RETURN r
  END PutString;

  PROCEDURE G(a: INTEGER): INTEGER;
  BEGIN RETURN SYSTEM.GET8(a)
  END G;

  PROCEDURE GL(a, k: INTEGER): INTEGER;   (* k bytes, least significant first *)
    VAR v, i: INTEGER;
  BEGIN v := 0; FOR i := k - 1 TO 0 BY -1 DO v := LSL(v, 8) + G(a + i) END; RETURN v
  END GL;

  (* a 64-bit number that must be small (upper half 0, lower half 0 .. 2^31) *)
  PROCEDURE Small(a: INTEGER; VAR v: INTEGER): BOOLEAN;
  BEGIN v := GL(a, 4); RETURN (GL(a + 4, 4) = 0) & (v >= 0)
  END Small;

  (* an address in the program: 512 GB + v, with v in [0, SIZE] *)
  PROCEDURE Address(a: INTEGER; VAR v: INTEGER): BOOLEAN;
  BEGIN v := GL(a, 4); RETURN (GL(a + 4, 4) = HIGH) & (v >= 0) & (v <= SIZE)
  END Address;

  (* the whole file, in memory below 2 GB; n = the length. First I count it, then I read it (no doubled pieces). Returns the address, 0 if there is no memory (n = -1) or the file does not exist (n = -2). *)
  PROCEDURE ReadAll(nm: ARRAY OF CHAR; VAR n: INTEGER): INTEGER;
    VAR f, c, b, k: INTEGER;
  BEGIN
    n := 0; b := 0;
    Sched1.Lock;
    f := File.Open(nm);
    IF f >= 0 THEN
      WHILE File.Read(f) >= 0 DO INC(n) END;
      File.Close(f);
      b := KCube.Alloc(n + 16);
      IF b # 0 THEN
        f := File.Open(nm); k := 0;
        IF f >= 0 THEN
          c := File.Read(f);
          WHILE (c >= 0) & (k < n) DO SYSTEM.PUT8(b + k, c); INC(k); c := File.Read(f) END;
          File.Close(f)
        END;
        n := k
      ELSE n := -1
      END
    ELSE n := -2
    END;
    Sched1.Unlock
    RETURN b
  END ReadAll;

  PROCEDURE Adr(a: INTEGER; VAR v: INTEGER; linux: BOOLEAN): BOOLEAN;   (* Linux static-pie: addresses from 0 *)
    VAR r: BOOLEAN;
  BEGIN IF linux THEN r := Small(a, v) & (v <= MAXSIZE) ELSE r := Address(a, v) END
    RETURN r
  END Adr;

  PROCEDURE P64(a, v: INTEGER);   (* a small 64-bit word (< 2^31) *)
  BEGIN SYSTEM.PUT32(a, v); SYSTEM.PUT32(a + 4, 0)
  END P64;

  PROCEDURE PA(a, v: INTEGER);   (* an address in the program: 512 GB + v *)
  BEGIN SYSTEM.PUT32(a, v); SYSTEM.PUT32(a + 4, HIGH)
  END PA;

  PROCEDURE LinuxStack(s, size, entry, phAdr, nph: INTEGER; nm: ARRAY OF CHAR): INTEGER;   (* the start stack; returns where it is *)
    CONST S0 = 768; S1 = 1950;   (* the strings; below S0: argc, argv, envp, auxv *)
    VAR t, k, i, c, x, na, ne, sp, f, j, q, m: INTEGER; st: ARRAY 4096 OF CHAR; an: ARRAY 64 OF CHAR; arg: ARRAY 80 OF INTEGER; word: BOOLEAN;
  BEGIN
    t := size - 8192; k := SYSTEM.ADR(st[0]);
    FOR i := 0 TO 4095 DO st[i] := 0X END;
    sp := S0; na := 0; ne := 0;
    IF aC > 0 THEN   (* execve: argv, then env *)
      q := 0; m := 0;
      WHILE (q < aL) & (na + ne < 78) DO
        i := q; WHILE (i < aL) & (aB[i] # 0X) DO INC(i) END;
        IF sp + i - q + 1 <= S1 THEN
          arg[na + ne] := sp; j := q; WHILE j < i DO st[sp] := aB[j]; INC(sp); INC(j) END; st[sp] := 0X; INC(sp);
          IF m < aC THEN INC(na) ELSE INC(ne) END;
          q := i + 1
        ELSIF m < aC THEN q := aL   (* an argument no longer fits: we stop *)
        ELSE q := i + 1             (* an environment variable no longer fits: we skip it *)
        END;
        INC(m)
      END;
      aC := 0
    ELSE   (* argv[0] = the name, then the words in NAME.ARG *)
      arg[0] := PutString(st, sp, nm); na := 1;
      i := 0; WHILE (nm[i] # 0X) & (i < 59) DO an[i] := nm[i]; INC(i) END; an[i] := 0X;
      IF (i > 4) & (an[i - 4] = ".") THEN an[i - 3] := "A"; an[i - 2] := "R"; an[i - 1] := "G" END;
      f := File.Open(an);
      IF f >= 0 THEN
        word := FALSE; c := File.Read(f);
        WHILE (c >= 0) & (sp < S1 - 2) DO
          IF c > 32 THEN
            IF ~word & (na < 40) THEN arg[na] := sp; INC(na); word := TRUE END;
            IF word THEN st[sp] := CHR(c); INC(sp) END
          ELSIF word THEN st[sp] := 0X; INC(sp); word := FALSE
          END;
          c := File.Read(f)
        END;
        IF word THEN st[sp] := 0X; INC(sp) END;
        File.Close(f)
      END;
      arg[na] := PutString(st, sp, "TOOR7=1"); arg[na + 1] := PutString(st, sp, "PATH=/PIXIPOGO"); arg[na + 2] := PutString(st, sp, "HOME=/PIXIPOGO");
      ne := 3
    END;
    P64(k, na); FOR j := 0 TO na - 1 DO PA(k + 8 + 8 * j, t + arg[j]) END; P64(k + 8 + 8 * na, 0);
    x := k + 16 + 8 * na;
    FOR j := 0 TO ne - 1 DO PA(x + 8 * j, t + arg[na + j]) END; P64(x + 8 * ne, 0);
    x := x + 8 * ne + 8;
    P64(x, 3); PA(x + 8, phAdr); P64(x + 16, 4); P64(x + 24, 56); P64(x + 32, 5); P64(x + 40, nph);
    P64(x + 48, 6); P64(x + 56, 4096); P64(x + 64, 9); PA(x + 72, entry); P64(x + 80, 25); PA(x + 88, t + 2048);
    P64(x + 96, 0); P64(x + 104, 0);   (* AT_NULL *)
    x := Sched1.Current() * 7919 + entry;   (* AT_RANDOM: 16 bytes (musl's canary) *)
    FOR i := 0 TO 15 DO x := (x * 1103515245 + 12345) MOD 2147483647; IF x < 0 THEN x := -x END; st[2048 + i] := CHR(x MOD 256) END;
    KSpace.ToSpace(s, t, k, 4096)   (* from t + 3072: the bridge's scratch area *)
    RETURN t
  END LinuxStack;

  PROCEDURE Load(nm: ARRAY OF CHAR; nameAdr, quantum: INTEGER): INTEGER;
    VAR b, n, r, entry, ph, nph, mph, i, p, off, va, fs, ms, sf, s, size, phAdr, t: INTEGER; good, linux: BOOLEAN;
  BEGIN
    b := ReadAll(nm, n);
    IF n = -2 THEN r := -1
    ELSIF b = 0 THEN r := -4
    ELSE
      linux := (n >= 64) & (GL(b + 16, 2) = 3);   (* ET_DYN: Linux static-pie *)
      r := -2; good := (n >= 64) & (G(b) = 7FH) & (G(b + 1) = ORD("E")) & (G(b + 2) = ORD("L")) & (G(b + 3) = ORD("F")) & (G(b + 4) = 2)
        & ((GL(b + 16, 2) = 2) OR linux) & (GL(b + 18, 2) = 62) & Adr(b + 24, entry, linux) & Small(b + 32, ph);
      IF good THEN
        mph := GL(b + 54, 2); nph := GL(b + 56, 2);
        good := (mph >= 56) & (ph + nph * mph <= n)
      END;
      IF good THEN   (* first I check everything *)
        r := -3; sf := 0; i := 0; phAdr := -1;
        WHILE good & (i < nph) DO
          p := b + ph + i * mph;
          IF GL(p, 4) = 1 THEN   (* PT_LOAD *)
            good := Small(p + 8, off) & Adr(p + 16, va, linux) & Small(p + 32, fs) & Small(p + 40, ms)
              & (fs <= ms) & (off + fs <= n) & (va + ms <= MAXSIZE - HEAPL - STACK);
            IF good & (va + ms > sf) THEN sf := va + ms END;
            IF good & (phAdr < 0) & (off <= ph) & (ph < off + fs) THEN phAdr := va + ph - off END
          ELSIF GL(p, 4) = 3 THEN good := FALSE   (* PT_INTERP: needs ld.so, not static *)
          END;
          INC(i)
        END;
        IF linux & (phAdr < 0) THEN good := FALSE END;
        good := good & (entry < sf)
      END;
      IF good THEN
        IF linux THEN size := (sf + HEAPL + STACK + 1FFFFFH) DIV 200000H * 200000H   (* Linux programs: brk + mmap room *)
        ELSE size := (sf + HEAP + STACK + 1FFFFFH) DIV 200000H * 200000H
        END;
        IF size < SIZE THEN size := SIZE END;
        r := -4; s := KSpace.Space(size);
        IF s >= 0 THEN
          FOR i := 0 TO nph - 1 DO
            p := b + ph + i * mph;
            IF GL(p, 4) = 1 THEN
              off := GL(p + 8, 4); va := GL(p + 16, 4); fs := GL(p + 32, 4);
              KSpace.ToSpace(s, va, b + off, fs)   (* the rest (bss) is already 0 *)
            END
          END;
          IF linux THEN
            t := LinuxStack(s, size, entry, phAdr, nph, nm);
            r := KLinux.Create2(s, entry, t, nameAdr, quantum);
            IF r >= 0 THEN KLinux.Linux(r, (sf + 4095) DIV 4096 * 4096, size - STACK) END
          ELSE
            r := KSpace.Create(s, entry, (sf + 4095) DIV 4096 * 4096, nameAdr, quantum);
            IF r >= 0 THEN KLinux.Linux(r, -1, 0) END   (* a Toor7 fairy (maybe in the place of an old Linux program) *)
          END;
          IF r < 0 THEN KSpace.Free(s); r := -4 END
        END
      END;
      Sched1.Lock; KCube.Free(b); Sched1.Unlock
    END
    RETURN r
  END Load;

  (* "NAME.ELF@full" -> the fairy on a whole panel (or @half, @quarter; the Romanian @tot, @jumatate, @sfert work too) *)
  PROCEDURE Start*(nameAdr, quantum: INTEGER): INTEGER;
    VAR nm: ARRAY 64 OF CHAR; i, c, kind, id, j: INTEGER;
  BEGIN
    i := 0; c := G(nameAdr);
    WHILE (c # 0) & (c # ORD("@")) & (i < 63) DO nm[i] := CHR(c); INC(i); c := G(nameAdr + i) END; nm[i] := 0X;
    kind := 0;
    IF c = ORD("@") THEN
      c := G(nameAdr + i + 1);
      IF (c = ORD("h")) OR (c = ORD("j")) THEN kind := 1 ELSIF (c = ORD("q")) OR (c = ORD("s")) THEN kind := 2 END   (* @half / @quarter (and the Romanian @jumatate / @sfert) *)
    END;
    Sched1.Lock;   (* the fairy does not start until it knows which cell it wants *)
    id := Load(nm, nameAdr, quantum);
    IF (id >= 0) & (id < 64) THEN
      FOR j := 0 TO 63 DO names[id][j] := nm[j] END;
      Sched1.SetName(id, SYSTEM.ADR(names[id]));
      KSpace.Kind(id, kind)
    END;
    Sched1.Unlock
    RETURN id
  END Start;

END Elf4.
