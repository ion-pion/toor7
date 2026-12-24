MODULE OmakeN;  (* OMAKE (23 Dec 2026): omake A.Mod B.Mod ... -> A.Obj B.Obj ..., in import order; a program around Obj7, for Linux and the bridge.
     Inside the Oberon of Toor7 the same work is Compiler.Compile. Pion & Claude *)
  IMPORT Out, Arg, Obj7;
  VAR i, bad: INTEGER; a: ARRAY 256 OF CHAR;
BEGIN bad := 0;
  FOR i := 1 TO Arg.N() - 1 DO
    Arg.Ia(i, a); Out.String(a); Out.Ln; IF ~Obj7.Make(a) THEN INC(bad) END
  END;
  IF bad > 0 THEN Out.Int(bad, 0); Out.String(" module(s) with errors"); Out.Ln END
END OmakeN.
