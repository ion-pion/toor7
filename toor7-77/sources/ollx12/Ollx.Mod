MODULE Ollx; (* OLLX pe calculator (oberonc): OLLX_MODULE="A.Mod B.Mod Prog.Mod" java Ollx -> A.ll B.ll Prog.ll
  (OLLX_FARA_MAIN=1: niciun modul nu e programul principal - pentru module de nucleu)
  Doar compilarea Oberon -> LLVM IR, cu XLS/XLB/XLG/XLP din Sys1.zip, neschimbate.
  (Lista vine prin variabila OLLX_MODULE: corpul modulului ruleaza inainte ca Java sa dea argumentele.) *)
  IMPORT Out, Os, XLS, XLP;
  VAR n, i, j, k, r, e: INTEGER; lista: ARRAY 4096 OF CHAR; src, dst, fm: ARRAY 256 OF CHAR;
BEGIN
  Os.GetEnv(lista, "OLLX_MODULE"); Os.GetEnv(fm, "OLLX_FARA_MAIN"); r := 0; n := 0;
  i := 0; WHILE lista[i] # 0X DO IF (lista[i] # " ") & ((i = 0) OR (lista[i - 1] = " ")) THEN INC(n) END; INC(i) END;
  i := 0; j := 0;
  WHILE j < n DO
    WHILE lista[i] = " " DO INC(i) END;
    k := 0; WHILE (lista[i] # " ") & (lista[i] # 0X) DO src[k] := lista[i]; INC(k); INC(i) END; src[k] := 0X;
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
