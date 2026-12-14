MODULE Real7;  (* REAL, NEW si recursie intr-un program Oberon de Linux (rt7) *)
  IMPORT Out;
  TYPE Nod = POINTER TO NodR; NodR = RECORD v: INTEGER; urm: Nod END;
  VAR x, r: REAL; i, s: INTEGER; l, p: Nod;
  PROCEDURE Fib(n: INTEGER): INTEGER;
    VAR r: INTEGER;
  BEGIN IF n < 2 THEN r := n ELSE r := Fib(n - 1) + Fib(n - 2) END
    RETURN r
  END Fib;
BEGIN
  x := 2.0; r := 1.0; FOR i := 1 TO 20 DO r := (r + x / r) / 2.0 END; Out.String("radical din 2 = "); Out.Real(r, 0); Out.Ln;
  x := 343.0 / 7.0; Out.String("343 / 7 = "); Out.Real(x, 0); Out.Ln;
  Out.String("pi ~ "); Out.Real(355.0 / 113.0, 0); Out.Ln;
  Out.String("floor(-2.5) = "); Out.Int(FLOOR(-2.5), 0); Out.Ln;
  l := NIL; FOR i := 1 TO 1000 DO NEW(p); p.v := i; p.urm := l; l := p END;
  s := 0; p := l; WHILE p # NIL DO s := s + p.v; p := p.urm END;
  Out.String("1000 de noduri (NEW): suma "); Out.Int(s, 0); Out.Ln;
  Out.String("Fib(25) = "); Out.Int(Fib(25), 0); Out.Ln
END Real7.
