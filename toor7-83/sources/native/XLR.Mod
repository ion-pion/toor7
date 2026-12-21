MODULE XLR; (* OLL v7 - IEEE-754 double real numbers computed exactly, with INTEGER only.
  The compiler does not use the host's REAL (on oberonc / JVM REAL has only 32 bits),
  so it produces the same .ll on any system: OBNC, oberonc, Eula Oberon.
  A real = sign+exponent (top, 12 bits) and a 52-bit mantissa in two pieces of 26.
  The computations run on big integers (digits in base 2^15), rounding to nearest (even). *)

  CONST B = 32768; L = 190;  (* 190 digits of 15 bits = 2850 bits *)

  TYPE
    Real* = RECORD top*, hi*, lo*: INTEGER END;
    Big = RECORD n: INTEGER; d: ARRAY L OF INTEGER END;

  VAR
    overflow*: BOOLEAN;   (* the last result came out too large *)
    divZero*: BOOLEAN;    (* division by zero in a constant *)
    pow2: ARRAY 31 OF INTEGER; k0: INTEGER;

  (* ---------- big integers ---------- *)

  PROCEDURE Norm(VAR a: Big);
  BEGIN WHILE (a.n > 0) & (a.d[a.n - 1] = 0) DO DEC(a.n) END
  END Norm;

  PROCEDURE SetInt(VAR a: Big; v: INTEGER); (* v >= 0 *)
  BEGIN a.n := 0;
    WHILE v > 0 DO a.d[a.n] := v MOD B; v := v DIV B; INC(a.n) END
  END SetInt;

  PROCEDURE MulSmall(VAR a: Big; m: INTEGER); (* m <= 10 *)
    VAR i, c, t: INTEGER;
  BEGIN c := 0;
    FOR i := 0 TO a.n - 1 DO t := a.d[i] * m + c; a.d[i] := t MOD B; c := t DIV B END;
    IF (c > 0) & (a.n < L) THEN a.d[a.n] := c; INC(a.n) END
  END MulSmall;

  PROCEDURE AddSmall(VAR a: Big; v: INTEGER); (* v < B *)
    VAR i, t: INTEGER;
  BEGIN i := 0;
    WHILE v > 0 DO
      IF i = a.n THEN a.d[i] := 0; INC(a.n) END;
      t := a.d[i] + v; a.d[i] := t MOD B; v := t DIV B; INC(i)
    END
  END AddSmall;

  PROCEDURE Add(VAR a: Big; b: Big);
    VAR i, c, t: INTEGER;
  BEGIN c := 0;
    WHILE a.n < b.n DO a.d[a.n] := 0; INC(a.n) END;
    FOR i := 0 TO a.n - 1 DO
      t := a.d[i] + c; IF i < b.n THEN t := t + b.d[i] END;
      a.d[i] := t MOD B; c := t DIV B
    END;
    IF (c > 0) & (a.n < L) THEN a.d[a.n] := c; INC(a.n) END
  END Add;

  PROCEDURE Sub(VAR a: Big; b: Big); (* a >= b *)
    VAR i, c, t: INTEGER;
  BEGIN c := 0;
    FOR i := 0 TO a.n - 1 DO
      t := a.d[i] - c; IF i < b.n THEN t := t - b.d[i] END;
      IF t < 0 THEN t := t + B; c := 1 ELSE c := 0 END;
      a.d[i] := t
    END;
    Norm(a)
  END Sub;

  PROCEDURE Cmp(VAR a, b: Big): INTEGER;
    VAR i, r: INTEGER;
  BEGIN
    IF a.n # b.n THEN
      IF a.n > b.n THEN r := 1 ELSE r := -1 END
    ELSE i := a.n - 1;
      WHILE (i >= 0) & (a.d[i] = b.d[i]) DO DEC(i) END;
      IF i < 0 THEN r := 0 ELSIF a.d[i] > b.d[i] THEN r := 1 ELSE r := -1 END
    END
    RETURN r
  END Cmp;

  PROCEDURE Mul(VAR r: Big; VAR a, b: Big);
    VAR i, j, c, t: INTEGER;
  BEGIN
    r.n := a.n + b.n; IF r.n > L THEN r.n := L END;
    FOR i := 0 TO r.n - 1 DO r.d[i] := 0 END;
    FOR i := 0 TO a.n - 1 DO
      c := 0;
      FOR j := 0 TO b.n - 1 DO
        IF i + j < L THEN t := r.d[i + j] + a.d[i] * b.d[j] + c; r.d[i + j] := t MOD B; c := t DIV B END
      END;
      j := i + b.n;
      WHILE (c > 0) & (j < L) DO t := r.d[j] + c; r.d[j] := t MOD B; c := t DIV B; INC(j) END
    END;
    Norm(r)
  END Mul;

  PROCEDURE BitLen(VAR a: Big): INTEGER;
    VAR k, t: INTEGER;
  BEGIN
    IF a.n = 0 THEN k := 0
    ELSE k := (a.n - 1) * 15; t := a.d[a.n - 1];
      WHILE t > 0 DO INC(k); t := t DIV 2 END
    END
    RETURN k
  END BitLen;

  PROCEDURE Bit(VAR a: Big; j: INTEGER): BOOLEAN;
    VAR r: BOOLEAN;
  BEGIN
    IF (j < 0) OR (j DIV 15 >= a.n) THEN r := FALSE
    ELSE r := ODD(a.d[j DIV 15] DIV pow2[j MOD 15])
    END
    RETURN r
  END Bit;

  PROCEDURE LowNonZero(VAR a: Big; k: INTEGER): BOOLEAN; (* any bit below position k? *)
    VAR i: INTEGER; r: BOOLEAN;
  BEGIN r := FALSE; i := 0;
    WHILE ~r & (i < k) & (i DIV 15 < a.n) DO
      IF (i MOD 15 = 0) & (i + 15 <= k) THEN r := a.d[i DIV 15] # 0; i := i + 15
      ELSE r := Bit(a, i); INC(i)
      END
    END
    RETURN r
  END LowNonZero;

  PROCEDURE Shl(VAR a: Big; k: INTEGER);
    VAR q, s, i, v: INTEGER;
  BEGIN
    IF (a.n > 0) & (k > 0) THEN
      q := k DIV 15; s := k MOD 15;
      IF a.n + q + 1 > L THEN overflow := TRUE; q := L - a.n - 1 END;
      a.d[a.n + q] := 0;
      FOR i := a.n - 1 TO 0 BY -1 DO
        v := a.d[i] * pow2[s];
        a.d[i + q + 1] := a.d[i + q + 1] + v DIV B;
        a.d[i + q] := v MOD B
      END;
      FOR i := 0 TO q - 1 DO a.d[i] := 0 END;
      a.n := a.n + q + 1; Norm(a)
    END
  END Shl;

  PROCEDURE Shr(VAR a: Big; k: INTEGER);
    VAR q, s, i, v: INTEGER;
  BEGIN
    IF k > 0 THEN
      q := k DIV 15; s := k MOD 15;
      IF q >= a.n THEN a.n := 0
      ELSE
        FOR i := 0 TO a.n - q - 1 DO
          v := a.d[i + q] DIV pow2[s];
          IF i + q + 1 < a.n THEN v := v + (a.d[i + q + 1] MOD pow2[s]) * pow2[15 - s] END;
          a.d[i] := v
        END;
        a.n := a.n - q; Norm(a)
      END
    END
  END Shr;

  PROCEDURE DivRem(VAR a, b: Big; VAR q: Big; VAR remNZ: BOOLEAN); (* q = a DIV b *)
    VAR j: INTEGER; r: Big;
  BEGIN q.n := 0; r.n := 0;
    FOR j := BitLen(a) - 1 TO 0 BY -1 DO
      Shl(r, 1); IF Bit(a, j) THEN AddSmall(r, 1) END;
      Shl(q, 1);
      IF Cmp(r, b) >= 0 THEN Sub(r, b); AddSmall(q, 1) END
    END;
    remNZ := r.n > 0
  END DivRem;

  PROCEDURE GetBits(VAR a: Big; from, count: INTEGER): INTEGER;
    VAR i, v: INTEGER;
  BEGIN v := 0;
    FOR i := count - 1 TO 0 BY -1 DO v := v * 2; IF Bit(a, from + i) THEN INC(v) END END
    RETURN v
  END GetBits;

  (* ---------- reals ---------- *)

  PROCEDURE Zero*(VAR r: Real; neg: BOOLEAN);
  BEGIN r.hi := 0; r.lo := 0; IF neg THEN r.top := 2048 ELSE r.top := 0 END
  END Zero;

  PROCEDURE IsZero*(x: Real): BOOLEAN;
  BEGIN RETURN (x.top MOD 2048 = 0) & (x.hi = 0) & (x.lo = 0)
  END IsZero;

  PROCEDURE IsNeg(x: Real): BOOLEAN;
  BEGIN RETURN x.top >= 2048
  END IsNeg;

  (* the value = (m + something below 1 if sticky) * 2^e, rounded to double *)
  PROCEDURE Round(VAR m: Big; e: INTEGER; sticky, neg: BOOLEAN; VAR r: Real);
    VAR len, p, s, biased: INTEGER; half, rest: BOOLEAN; one: Big;
  BEGIN
    IF m.n = 0 THEN Zero(r, neg)
    ELSE
      len := BitLen(m);
      p := len - 1 + e - 52; IF p < -1074 THEN p := -1074 END;
      s := p - e;
      IF s <= 0 THEN Shl(m, -s)
      ELSE
        half := Bit(m, s - 1); rest := sticky OR LowNonZero(m, s - 1);
        Shr(m, s);
        IF half & (rest OR Bit(m, 0)) THEN AddSmall(m, 1) END
      END;
      IF BitLen(m) > 53 THEN Shr(m, 1); INC(p) END;
      IF m.n = 0 THEN Zero(r, neg)
      ELSE
        IF BitLen(m) = 53 THEN
          biased := p + 52 + 1023;
          SetInt(one, 1); Shl(one, 52); Sub(m, one)
        ELSE biased := 0
        END;
        IF biased >= 2047 THEN overflow := TRUE; biased := 2047; m.n := 0 END;
        r.hi := GetBits(m, 26, 26); r.lo := GetBits(m, 0, 26);
        r.top := biased; IF neg THEN r.top := r.top + 2048 END
      END
    END
  END Round;

  PROCEDURE Unpack(x: Real; VAR m: Big; VAR e: INTEGER);
    VAR t: Big; ex: INTEGER;
  BEGIN ex := x.top MOD 2048;
    SetInt(m, x.hi); Shl(m, 26); SetInt(t, x.lo); Add(m, t);
    IF ex # 0 THEN SetInt(t, 1); Shl(t, 52); Add(m, t); e := ex - 1075 ELSE e := -1074 END
  END Unpack;

  (* decimal digits (without the point) * 10^e10; sticky = non-zero digits were dropped *)
  PROCEDURE FromDecimal*(dig: ARRAY OF CHAR; nd, e10: INTEGER; sticky: BOOLEAN; VAR r: Real);
    VAR m, den, q: Big; i, k: INTEGER; nz: BOOLEAN;
  BEGIN overflow := FALSE; m.n := 0;
    FOR i := 0 TO nd - 1 DO MulSmall(m, 10); AddSmall(m, ORD(dig[i]) - 30H) END;
    IF m.n = 0 THEN Zero(r, FALSE)
    ELSIF nd + e10 > 312 THEN overflow := TRUE; r.top := 2047; r.hi := 0; r.lo := 0
    ELSIF nd + e10 < -330 THEN Zero(r, FALSE)
    ELSIF e10 >= 0 THEN
      FOR i := 1 TO e10 DO MulSmall(m, 10) END;
      Round(m, 0, sticky, FALSE, r)
    ELSE
      SetInt(den, 1);
      FOR i := 1 TO -e10 DO MulSmall(den, 10) END;
      k := 56 + BitLen(den) - BitLen(m); IF k < 0 THEN k := 0 END;
      Shl(m, k); DivRem(m, den, q, nz);
      Round(q, -k, nz OR sticky, FALSE, r)
    END
  END FromDecimal;

  PROCEDURE FromInt*(i: INTEGER; VAR r: Real);
    VAR m: Big; neg: BOOLEAN;
  BEGIN overflow := FALSE; neg := i < 0;
    IF neg THEN SetInt(m, -(i + 1)); AddSmall(m, 1) (* this way it works for the smallest integer too *)
    ELSE SetInt(m, i)
    END;
    Round(m, 0, FALSE, neg, r)
  END FromInt;

  PROCEDURE Neg*(VAR x: Real);
  BEGIN IF x.top >= 2048 THEN x.top := x.top - 2048 ELSE x.top := x.top + 2048 END
  END Neg;

  PROCEDURE Abs*(VAR x: Real);
  BEGIN x.top := x.top MOD 2048
  END Abs;

  PROCEDURE AddR*(VAR z: Real; x, y: Real); (* z := x + y *)
    VAR mx, my: Big; ex, ey, e0, c: INTEGER; nx, ny: BOOLEAN;
  BEGIN overflow := FALSE; nx := IsNeg(x); ny := IsNeg(y);
    IF IsZero(x) & IsZero(y) THEN Zero(z, nx & ny)
    ELSIF IsZero(x) THEN z := y
    ELSIF IsZero(y) THEN z := x
    ELSE
      Unpack(x, mx, ex); Unpack(y, my, ey);
      IF ex < ey THEN e0 := ex ELSE e0 := ey END;
      Shl(mx, ex - e0); Shl(my, ey - e0);
      IF nx = ny THEN Add(mx, my); Round(mx, e0, FALSE, nx, z)
      ELSE c := Cmp(mx, my);
        IF c = 0 THEN Zero(z, FALSE)
        ELSIF c > 0 THEN Sub(mx, my); Round(mx, e0, FALSE, nx, z)
        ELSE Sub(my, mx); Round(my, e0, FALSE, ny, z)
        END
      END
    END
  END AddR;

  PROCEDURE SubR*(VAR z: Real; x, y: Real);
    VAR t: Real;
  BEGIN t := y; Neg(t); AddR(z, x, t)
  END SubR;

  PROCEDURE MulR*(VAR z: Real; x, y: Real);
    VAR mx, my, m: Big; ex, ey: INTEGER; neg: BOOLEAN;
  BEGIN overflow := FALSE; neg := IsNeg(x) # IsNeg(y);
    IF IsZero(x) OR IsZero(y) THEN Zero(z, neg)
    ELSE Unpack(x, mx, ex); Unpack(y, my, ey); Mul(m, mx, my); Round(m, ex + ey, FALSE, neg, z)
    END
  END MulR;

  PROCEDURE DivR*(VAR z: Real; x, y: Real);
    VAR mx, my, q: Big; ex, ey, k: INTEGER; neg, nz: BOOLEAN;
  BEGIN overflow := FALSE; divZero := FALSE; neg := IsNeg(x) # IsNeg(y);
    IF IsZero(y) THEN divZero := TRUE; z := x
    ELSIF IsZero(x) THEN Zero(z, neg)
    ELSE Unpack(x, mx, ex); Unpack(y, my, ey);
      k := 56 + BitLen(my) - BitLen(mx); IF k < 0 THEN k := 0 END;
      Shl(mx, k); DivRem(mx, my, q, nz);
      Round(q, ex - ey - k, nz, neg, z)
    END
  END DivR;

  PROCEDURE CmpR*(x, y: Real): INTEGER; (* -1, 0, 1 *)
    VAR r, ax, ay: INTEGER;
  BEGIN
    IF IsZero(x) & IsZero(y) THEN r := 0
    ELSIF IsNeg(x) # IsNeg(y) THEN
      IF IsNeg(x) THEN r := -1 ELSE r := 1 END
    ELSE ax := x.top MOD 2048; ay := y.top MOD 2048;
      IF ax # ay THEN IF ax > ay THEN r := 1 ELSE r := -1 END
      ELSIF x.hi # y.hi THEN IF x.hi > y.hi THEN r := 1 ELSE r := -1 END
      ELSIF x.lo # y.lo THEN IF x.lo > y.lo THEN r := 1 ELSE r := -1 END
      ELSE r := 0
      END;
      IF IsNeg(x) THEN r := -r END
    END
    RETURN r
  END CmpR;

  PROCEDURE Floor*(x: Real; VAR i: INTEGER): BOOLEAN; (* FALSE = does not fit in INTEGER *)
    VAR m: Big; e, k, v: INTEGER; ok, frac: BOOLEAN;
  BEGIN i := 0; ok := TRUE;
    IF ~IsZero(x) THEN
      Unpack(x, m, e); frac := FALSE;
      IF e >= 0 THEN Shl(m, e) ELSE frac := LowNonZero(m, -e); Shr(m, -e) END;
      IF BitLen(m) > 31 THEN ok := FALSE
      ELSE v := 0;
        FOR k := m.n - 1 TO 0 BY -1 DO v := v * B + m.d[k] END;
        IF IsNeg(x) THEN v := -v; IF frac THEN DEC(v) END END;
        i := v
      END
    END
    RETURN ok
  END Floor;

BEGIN
  pow2[0] := 1;
  FOR k0 := 1 TO 30 DO pow2[k0] := pow2[k0 - 1] * 2 END;
  overflow := FALSE; divZero := FALSE
END XLR.
