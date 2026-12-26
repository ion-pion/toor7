MODULE LlxN;  (* LLX 3 (23 Dec 2026): the back end as a program (LLX.ELF); the work is in Llx2.
       llx Prog.elf A.ll B.ll Prog.ll       a program for Linux / Toor7's bridge, the modules in import order (rt.bin, rt.sym here)
       llx -t FAIRY.ELF A.ll ... Prog.ll    a Toor7 fairy at 512 GB, like Pixipogo (rtu.bin, rtu.sym here)
       llx -o OBERON.ELF A.ll ...           the same, with the names of everything at its end (rto.bin, rto.sym; the .smb of the modules too)
       llx ... @list.txt                    the .ll names are in list.txt
     Pion & Claude, 15.12.2026 / 23.12.2026 *)

  IMPORT Out, File, Arg, Llx2;

  VAR n, i, k: INTEGER; a, out: ARRAY 256 OF CHAR; ok: BOOLEAN;

  PROCEDURE List(a: ARRAY OF CHAR);   (* @list.txt *)
    VAR h, c, k, m: INTEGER; nmf: ARRAY 256 OF CHAR; names: ARRAY 16384 OF CHAR; nn: INTEGER;
  BEGIN
    k := 0; WHILE a[k + 1] # 0X DO nmf[k] := a[k + 1]; INC(k) END; nmf[k] := 0X;
    h := File.Open(nmf); nn := 0;
    IF h < 0 THEN Llx2.Source(nmf)   (* it says that it cannot be read *)
    ELSE
      c := File.Read(h); WHILE (c >= 0) & (nn < 16382) DO names[nn] := CHR(c); INC(nn); c := File.Read(h) END; File.Close(h);
      names[nn] := 0X; k := 0;
      WHILE k < nn DO
        WHILE (k < nn) & (names[k] <= " ") DO INC(k) END;
        m := 0; WHILE (k < nn) & (names[k] > " ") DO nmf[m] := names[k]; INC(m); INC(k) END; nmf[m] := 0X;
        IF m > 0 THEN Llx2.Source(nmf) END
      END
    END
  END List;

BEGIN
  n := Arg.N();
  IF n < 3 THEN
    Out.String("llx - LLX 3, LLVM IR (from OLLX) -> x86-64 ELF, without clang"); Out.Ln;
    Out.String("  llx Prog.elf A.ll B.ll Prog.ll       a program for Linux / the bridge (rt.bin, rt.sym here)"); Out.Ln;
    Out.String("  llx -t FAIRY.ELF A.ll ... Prog.ll    a Toor7 fairy at 512 GB, like Pixipogo (rtu.bin, rtu.sym here)"); Out.Ln;
    Out.String("  llx -o OBERON.ELF A.ll ...           the kernel of the Oberon, with its table of names (rto.bin, rto.sym here)"); Out.Ln;
    Out.String("  llx ... @list.txt                    the .ll names written in list.txt"); Out.Ln
  ELSE
    k := 1; Arg.Ia(1, out);
    IF (out[0] = "-") & ((out[1] = "t") OR (out[1] = "o")) THEN
      Llx2.Fairy(out[1] = "o"); IF out[1] = "o" THEN ok := Llx2.Runtime("rto.bin", "rto.sym") ELSE ok := Llx2.Runtime("rtu.bin", "rtu.sym") END; k := 2; Arg.Ia(2, out)
    ELSE ok := Llx2.Runtime("rt.bin", "rt.sym")
    END;
    IF ~ok THEN Out.String("llx: the runtime (rt, rtu or rto: .bin + .sym) is missing"); Out.Ln
    ELSE
      FOR i := k + 1 TO n - 1 DO Arg.Ia(i, a); IF a[0] = "@" THEN List(a) ELSE Llx2.Source(a) END END;
      Llx2.Count;
      IF Llx2.errors = 0 THEN Llx2.Link(out) END;
      IF Llx2.errors > 0 THEN Out.Int(Llx2.errors, 0); Out.String(" error(s)"); Out.Ln END
    END
  END
END LlxN.
