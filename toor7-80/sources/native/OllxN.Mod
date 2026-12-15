MODULE OllxN;  (* OLLX 13 NATIVE (15 Dec 2026): the compiler compiled by itself, a program without Java.
     ollx A.Mod B.Mod Prog.Mod        -> A.ll B.ll Prog.ll (the last one is the main program)
     ollx -k A.Mod B.Mod              no main program (kernel modules), like OLLX_NO_MAIN=1
     It runs on Linux (x86-64) and on Toor7, from the shell. Pion & Claude, 15.12.2026 *)
  IMPORT Out, Arg, XLS, XLP;
  VAR n, i, j, k, e, first, bad: INTEGER; src, dst: ARRAY 256 OF CHAR; noMain: BOOLEAN;
BEGIN
  n := Arg.N(); first := 1; noMain := FALSE; bad := 0;
  IF n > 1 THEN Arg.Ia(1, src); IF (src[0] = "-") & (src[1] = "k") THEN noMain := TRUE; first := 2 END END;
  IF n <= first THEN
    Out.String("ollx - OLLX 13, Oberon-07 -> LLVM IR (native)"); Out.Ln;
    Out.String("  ollx A.Mod B.Mod Prog.Mod    -> .ll files (the last one is the main program)"); Out.Ln;
    Out.String("  ollx -k A.Mod B.Mod          no main program (kernel modules)"); Out.Ln
  END;
  j := first;
  WHILE j < n DO
    Arg.Ia(j, src);
    k := 0; WHILE src[k] # 0X DO dst[k] := src[k]; INC(k) END; dst[k] := 0X;
    WHILE (k > 0) & (dst[k - 1] # ".") DO DEC(k) END;
    dst[k] := "l"; dst[k + 1] := "l"; dst[k + 2] := 0X;
    e := XLP.Compile(src, dst, (j = n - 1) & ~noMain);
    IF e # 0 THEN
      INC(bad);
      IF e < 0 THEN Out.String("cannot find "); Out.String(src); Out.Ln END;
      FOR i := 0 TO e - 1 DO
        Out.String(src); Out.Char(":"); Out.Int(XLS.errLine[i], 0); Out.Char(":"); Out.Int(XLS.errCol[i], 0);
        Out.String(": "); Out.String(XLS.errMsg[i]); Out.Ln
      END
    ELSE Out.String(dst); Out.Ln
    END;
    INC(j)
  END;
  IF bad > 0 THEN Out.Int(bad, 0); Out.String(" module(s) with errors"); Out.Ln END
END OllxN.
