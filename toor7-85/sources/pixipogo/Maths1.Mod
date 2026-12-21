MODULE Maths1;  (* MATHS 1 (15 dec 2026): English edition of Mate1 - the mathematics of ring 3 programs on Toor7, in Oberon
     (it replaced the maths part of rtu23.c). rtu1.s sends sin, cos, tan, exp, log, pow, atan, atan2 here.
     It keeps nothing between calls (it needs no Maths1.init). floor and sqrt are in rtu1.s.
     Pion & Claude, 14.12.2026 / 15.12.2026 *)

  CONST PI = 3.14159265358979323846; LN2 = 0.69314718055994530942;
    BIG = 1.0E300;

  PROCEDURE Inf(): REAL;   (* +infinity, made at run time (a constant would complain) *)
    VAR m: REAL;
  BEGIN m := BIG; RETURN m * m
  END Inf;

  PROCEDURE NaN(): REAL;
    VAR z: REAL;
  BEGIN z := 0.0; RETURN z / z
  END NaN;

  PROCEDURE Abs(x: REAL): REAL;
  BEGIN IF x < 0.0 THEN x := -x END; RETURN x
  END Abs;

  PROCEDURE Sin*(x: REAL): REAL;
    VAR k, x2, t, s: REAL; i: INTEGER;
  BEGIN
    IF (x # x) OR (Abs(x) > 1.0E15) THEN s := NaN()
    ELSE
      k := FLT(FLOOR(x / (2.0 * PI) + 0.5));
      x := x - k * 2.0 * PI;                                (* now in [-pi, pi] *)
      IF x > PI / 2.0 THEN x := PI - x ELSIF x < -PI / 2.0 THEN x := -PI - x END;   (* [-pi/2, pi/2] *)
      x2 := x * x; t := x; s := x;
      FOR i := 1 TO 11 DO t := -t * x2 / FLT((2 * i) * (2 * i + 1)); s := s + t END
    END
    RETURN s
  END Sin;

  PROCEDURE Cos*(x: REAL): REAL;
  BEGIN RETURN Sin(x + PI / 2.0)
  END Cos;

  PROCEDURE Tan*(x: REAL): REAL;
  BEGIN RETURN Sin(x) / Cos(x)
  END Tan;

  PROCEDURE Exp*(x: REAL): REAL;
    VAR k, r, t, s: REAL; i, e: INTEGER;
  BEGIN
    IF x # x THEN s := x
    ELSIF x > 709.8 THEN s := Inf()
    ELSIF x < -745.2 THEN s := 0.0
    ELSE
      k := FLT(FLOOR(x / LN2 + 0.5));
      r := x - k * LN2; t := 1.0; s := 1.0;
      FOR i := 1 TO 19 DO t := t * r / FLT(i); s := s + t END;
      e := FLOOR(k);                                        (* s * 2^e, one doubling at a time *)
      WHILE e > 0 DO s := s * 2.0; DEC(e) END;
      WHILE e < 0 DO s := s * 0.5; INC(e) END
    END
    RETURN s
  END Exp;

  PROCEDURE Ln*(x: REAL): REAL;
    VAR f, z, z2, t, s: REAL; e, i: INTEGER;
  BEGIN
    IF (x # x) OR (x < 0.0) THEN s := NaN()
    ELSIF x = 0.0 THEN s := -Inf()
    ELSIF x > 1.7E308 THEN s := x
    ELSE
      f := x; e := 0;                                       (* f in [1, 2), x = f * 2^e *)
      WHILE f >= 2.0 DO f := f * 0.5; INC(e) END;
      WHILE f < 1.0 DO f := f * 2.0; DEC(e) END;
      IF f > 1.41421356237 THEN f := f * 0.5; INC(e) END;
      z := (f - 1.0) / (f + 1.0); z2 := z * z; t := z; s := 0.0;
      i := 1; WHILE i < 40 DO s := s + t / FLT(i); t := t * z2; i := i + 2 END;
      s := 2.0 * s + FLT(e) * LN2
    END
    RETURN s
  END Ln;

  PROCEDURE Pow*(x, y: REAL): REAL;
    VAR r, yi: REAL;
  BEGIN
    IF y = 0.0 THEN r := 1.0
    ELSIF x = 0.0 THEN IF y > 0.0 THEN r := 0.0 ELSE r := Inf() END
    ELSIF x < 0.0 THEN
      IF Abs(y) < 2.0E9 THEN yi := FLT(FLOOR(y)) ELSE yi := y END;
      IF yi # y THEN r := NaN()
      ELSE r := Exp(y * Ln(-x));
        IF (Abs(y) < 2.0E9) & ODD(FLOOR(y)) THEN r := -r END
      END
    ELSE r := Exp(y * Ln(x))
    END
    RETURN r
  END Pow;

  PROCEDURE Atan*(x: REAL): REAL;
    VAR neg, inv, red: BOOLEAN; x2, t, s: REAL; i: INTEGER;
  BEGIN
    neg := x < 0.0; IF neg THEN x := -x END;
    inv := x > 1.0; IF inv THEN x := 1.0 / x END;
    red := x > 0.2679491924;                                (* tan(15 degrees) *)
    IF red THEN x := (x * 1.7320508075688772 - 1.0) / (x + 1.7320508075688772) END;
    x2 := x * x; t := x; s := 0.0;
    FOR i := 0 TO 29 DO
      IF ODD(i) THEN s := s - t / FLT(2 * i + 1) ELSE s := s + t / FLT(2 * i + 1) END;
      t := t * x2
    END;
    IF red THEN s := s + PI / 6.0 END;
    IF inv THEN s := PI / 2.0 - s END;
    IF neg THEN s := -s END
    RETURN s
  END Atan;

  PROCEDURE Atan2*(y, x: REAL): REAL;
    VAR r: REAL;
  BEGIN
    IF x > 0.0 THEN r := Atan(y / x)
    ELSIF x < 0.0 THEN IF y >= 0.0 THEN r := Atan(y / x) + PI ELSE r := Atan(y / x) - PI END
    ELSIF y > 0.0 THEN r := PI / 2.0
    ELSIF y < 0.0 THEN r := -PI / 2.0
    ELSE r := 0.0
    END
    RETURN r
  END Atan2;

END Maths1.
