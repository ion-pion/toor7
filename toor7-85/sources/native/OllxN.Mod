MODULE OllxN;  (* OLLX 13 NATIVE (15 Dec 2026): the compiler compiled by itself, a program without Java.
     ollx A.Mod B.Mod Prog.Mod        -> A.ll B.ll Prog.ll (the last one is the main program)
     ollx -k A.Mod B.Mod              no main program (kernel modules), like OLLX_NO_MAIN=1
     ollx -d DIR ...                  the sources, the .ll and the .smb are in the folder DIR (Toor7 has no cd yet)
     ollx @list.txt                   the module names are in list.txt (spaces or lines between them)
     It runs on Linux (x86-64) and on Toor7, from the shell. Pion & Claude, 15.12.2026 *)
  IMPORT Out, File, Arg, XLS, XLIO, XLP;
  CONST MAXN = 512;
  VAR n, i, j, k, e, bad, h, c, nn: INTEGER; src, dst: ARRAY 256 OF CHAR; noMain: BOOLEAN;
    names: ARRAY MAXN, 128 OF CHAR;

  PROCEDURE Add(s: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN IF nn < MAXN THEN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) & (i < 127) DO names[nn][i] := s[i]; INC(i) END; names[nn][i] := 0X; INC(nn) END
  END Add;

BEGIN
  n := Arg.N(); noMain := FALSE; bad := 0; nn := 0; j := 1;
  WHILE j < n DO
    Arg.Ia(j, src);
    IF (src[0] = "-") & (src[1] = "k") THEN noMain := TRUE
    ELSIF (src[0] = "-") & (src[1] = "d") & (j + 1 < n) THEN INC(j); Arg.Ia(j, src); XLIO.SetDir(src)
    ELSIF src[0] = "@" THEN   (* a list of names in a file *)
      k := 0; WHILE src[k + 1] # 0X DO dst[k] := src[k + 1]; INC(k) END; dst[k] := 0X;
      h := File.Open(dst);
      IF h < 0 THEN Out.String("cannot find "); Out.String(dst); Out.Ln; INC(bad)
      ELSE
        k := 0; c := File.Read(h);
        WHILE c >= 0 DO
          IF c > 32 THEN IF k < 127 THEN dst[k] := CHR(c); INC(k) END
          ELSIF k > 0 THEN dst[k] := 0X; Add(dst); k := 0
          END;
          c := File.Read(h)
        END;
        IF k > 0 THEN dst[k] := 0X; Add(dst) END;
        File.Close(h)
      END
    ELSE Add(src)
    END;
    INC(j)
  END;
  IF (nn = 0) & (bad = 0) THEN
    Out.String("ollx - OLLX 13, Oberon-07 -> LLVM IR (native)"); Out.Ln;
    Out.String("  ollx A.Mod B.Mod Prog.Mod    -> .ll files (the last one is the main program)"); Out.Ln;
    Out.String("  ollx -k A.Mod B.Mod          no main program (kernel modules)"); Out.Ln;
    Out.String("  ollx -d DIR @list.txt        the modules listed in list.txt, all in the folder DIR"); Out.Ln
  END;
  FOR j := 0 TO nn - 1 DO
    k := 0; WHILE names[j][k] # 0X DO src[k] := names[j][k]; dst[k] := names[j][k]; INC(k) END; src[k] := 0X; dst[k] := 0X;
    WHILE (k > 0) & (dst[k - 1] # ".") DO DEC(k) END;
    dst[k] := "l"; dst[k + 1] := "l"; dst[k + 2] := 0X;
    e := XLP.Compile(src, dst, (j = nn - 1) & ~noMain);
    IF e # 0 THEN
      INC(bad);
      IF e < 0 THEN Out.String("cannot find "); Out.String(src); Out.Ln END;
      FOR i := 0 TO e - 1 DO
        Out.String(src); Out.Char(":"); Out.Int(XLS.errLine[i], 0); Out.Char(":"); Out.Int(XLS.errCol[i], 0);
        Out.String(": "); Out.String(XLS.errMsg[i]); Out.Ln
      END
    ELSE Out.String(dst); Out.Ln
    END
  END;
  IF bad > 0 THEN Out.Int(bad, 0); Out.String(" module(s) with errors"); Out.Ln END
END OllxN.
