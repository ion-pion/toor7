MODULE Ollx; (* OLLX on the computer (oberonc): OLLX_MODULE="A.Mod B.Mod Prog.Mod" java Ollx -> A.ll B.ll Prog.ll
  (OLLX_NO_MAIN=1: no module is the main program - for kernel modules; the old name OLLX_FARA_MAIN=1 still works)
  Only the compilation Oberon -> LLVM IR, with XLS/XLB/XLG/XLP.
  (The list comes through the variable OLLX_MODULE: the module body runs before Java hands over the arguments.)
  English edition: OLLX 13, 15.12.2026. *)
  IMPORT Out, Os, XLS, XLP;
  VAR n, i, j, k, r, e: INTEGER; list: ARRAY 4096 OF CHAR; src, dst, fm, fm2: ARRAY 256 OF CHAR;
BEGIN
  Os.GetEnv(list, "OLLX_MODULE"); Os.GetEnv(fm, "OLLX_NO_MAIN"); Os.GetEnv(fm2, "OLLX_FARA_MAIN"); r := 0; n := 0;
  IF fm2[0] = "1" THEN fm[0] := "1" END;
  i := 0; WHILE list[i] # 0X DO IF (list[i] # " ") & ((i = 0) OR (list[i - 1] = " ")) THEN INC(n) END; INC(i) END;
  i := 0; j := 0;
  WHILE j < n DO
    WHILE list[i] = " " DO INC(i) END;
    k := 0; WHILE (list[i] # " ") & (list[i] # 0X) DO src[k] := list[i]; INC(k); INC(i) END; src[k] := 0X;
    dst := src; WHILE (k > 0) & (dst[k - 1] # ".") DO DEC(k) END;
    dst[k] := "l"; dst[k + 1] := "l"; dst[k + 2] := 0X;
    e := XLP.Compile(src, dst, (j = n - 1) & (fm[0] # "1"));
    IF e # 0 THEN
      r := 1;
      IF e < 0 THEN Out.String("cannot find "); Out.String(src); Out.Ln END;
      FOR k := 0 TO e - 1 DO
        Out.String(src); Out.Char(":"); Out.Int(XLS.errLine[k], 0); Out.Char(":"); Out.Int(XLS.errCol[k], 0);
        Out.String(": "); Out.String(XLS.errMsg[k]); Out.Ln
      END
    ELSE Out.String(dst); Out.Ln
    END;
    INC(j)
  END;
  IF r # 0 THEN Os.Exit(1) END
END Ollx.
