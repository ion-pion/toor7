MODULE Ilyrium2;  (* ILYRIUM 2 (25 Dec 2026, Toor7-101): the same cipher, the same bytes, about six times quicker, for the files of VIOLA.
     What was slow is the Gaussian step: ln and cos from long series, 154 times for every byte. Now both come from tables of 4096 places with
     a short series around each (right to about 1e-15); only the whole number near mu + sigma * g counts, so if a value is nearer than 1e-7 to the
     place where that number changes, the old long way decides. Step works on a piece of a file: where it is and the last byte are given.
     A FINDING, written here because it matters: the trajectory enters the key only through KeySeed, a number of 32 bits, and the six cubes have
     3^6 * 7^6 = 2^26 settings; so whoever knows a piece of the text has at most 2^58 keys to try, however long the trajectory is, not 343^n.
     This is why VIOLA puts ChaCha20-Poly1305 around it (Ily1).
   ILYRIUM 1 (15 dec 2026): the ILYRIUM v1 cipher (the Salamandra cipher) in Oberon, for Toor7 and Pixipogo.
     A faithful port of ilyrium_v1.html (github.com/ion-pion/Ilyrium-cifer): the same key gives the same bytes,
     so a message made here decrypts in the browser page and the other way round (checked with test vectors).
     The cipher, as in v1:
       7 Z7 cubes: cube 0 is the static reference (Nephilim), cubes 1..6 rotate - axis X/Y/Z and 0..6 steps (secret);
       the Nephilim trajectory: n >= 5 nodes (x, y, z) of the 7x7x7 lattice (secret);
       salt (8 bytes, public) and IV (16 bytes, public); key seed = FNV-1a over cubes + salt + trajectory;
       every byte: a walk of 154 steps (LCM(11, 14)) through Z7^3 - the 6 rotations in turn, a Gaussian step
       (mu = 154, sigma depends on the step and on the previous byte), the Opal phase (clocks 1, 3, 5, 7, 11) -
       the positions XOR-ed together give the key byte; CBC: the next byte depends on this ciphertext byte.
     Limits (as in v1, known and accepted): the generator is an LCG, not a cryptographic one; there is no
       integrity check (a changed byte gives a wrong text, not an error); no formal cryptanalysis. Byte positions
       above 3 MB follow exact 32-bit arithmetic, where the browser (JavaScript doubles) would round.
     No floating point library is needed: ln and cos are computed here (only sqrt comes from the processor).
     Pion & Claude, 15.12.2026 *)

  IMPORT Math;

  CONST N7 = 7; STEPS = 154; MU = 154.0; MAXPATH = 13;
    TWO32 = 4294967296.0; T = 4096;   (* T: places of the tables *)

  TYPE Key* = RECORD
      axis*: ARRAY 7 OF CHAR;   (* cubes 1..6: "X", "Y" or "Z" (cube 0 is the static Nephilim) *)
      steps*: ARRAY 7 OF INTEGER;   (* cubes 1..6: 0..6 *)
      n*: INTEGER;   (* how many nodes in the trajectory (5..13) *)
      px*, py*, pz*: ARRAY MAXPATH OF INTEGER   (* the Nephilim trajectory *)
    END;

  VAR lnT, inv: ARRAY T OF REAL;                      (* the middle of place i of [1, 2): its ln, 1 / it *)
    cosT, sinT: ARRAY T + 1 OF REAL;                 (* of 2 pi i / T *)
    opal, three: ARRAY STEPS OF INTEGER; sig: ARRAY 49 OF REAL;
    ax, st: ARRAY 6 OF INTEGER;                      (* the cubes of the key in hand *)
    slow*: INTEGER;                                  (* how often the long way had to decide *)
    xt: ARRAY 65536 OF CHAR;   (* xt[a * 256 + b] = a XOR b, for bytes *)
    fib7: ARRAY 16 OF INTEGER;
    ls: INTEGER;   (* the state of the LCG *)

  (* ---------- 32-bit arithmetic as in JavaScript (unsigned, wrapping) ---------- *)

  PROCEDURE X8(a, b: INTEGER): INTEGER;
  BEGIN RETURN ORD(xt[a * 256 + b])
  END X8;

  PROCEDURE Xor*(a, b: INTEGER): INTEGER;   (* a XOR b, all 32 bits *)
    VAR r, k, m: INTEGER;
  BEGIN r := 0; m := 1;
    FOR k := 0 TO 3 DO
      r := r + X8(a MOD 256, b MOD 256) * m;   (* MOD is never negative in Oberon *)
      a := (a - a MOD 256) DIV 256; b := (b - b MOD 256) DIV 256;
      IF k < 3 THEN m := m * 256 END
    END;
    RETURN r   (* the last term wraps, as 32-bit arithmetic does *)
  END Xor;

  PROCEDURE Unsigned(s: INTEGER): REAL;   (* s seen as an unsigned 32-bit number *)
    VAR r: REAL;
  BEGIN r := FLT(s); IF s < 0 THEN r := r + TWO32 END; RETURN r
  END Unsigned;

  (* ---------- ln and cos, accurate to about 1e-16 ---------- *)

  PROCEDURE Ln(x: REAL): REAL;   (* x > 0 *)
    VAR e, k: INTEGER; t, t2, s, p: REAL;
  BEGIN e := 0;
    WHILE x < 0.5 DO x := x * 2.0; DEC(e) END;
    WHILE x >= 1.0 DO x := x * 0.5; INC(e) END;
    IF x < 0.70710678118654752 THEN x := x * 2.0; DEC(e) END;   (* now x in [0.707, 1.414) *)
    t := (x - 1.0) / (x + 1.0); t2 := t * t;
    s := 0.0; p := t; k := 1;
    WHILE k <= 41 DO s := s + p / FLT(k); p := p * t2; k := k + 2 END;   (* atanh(t) *)
    RETURN FLT(e) * 6.93147180369123816490E-1 + (FLT(e) * 1.90821492927058770002E-10 + 2.0 * s)
  END Ln;

  PROCEDURE SinCos(r: REAL; VAR sn, cs: REAL);   (* |r| <= pi/4 *)
    VAR r2, ts, tc: REAL; k: INTEGER;
  BEGIN r2 := r * r; ts := r; tc := 1.0; sn := r; cs := 1.0;
    FOR k := 1 TO 10 DO
      ts := -ts * r2 / FLT((2 * k) * (2 * k + 1)); sn := sn + ts;
      tc := -tc * r2 / FLT((2 * k - 1) * (2 * k)); cs := cs + tc
    END
  END SinCos;

  PROCEDURE Cos(x: REAL): REAL;   (* x >= 0, not too large (here: 0 .. 2 pi) *)
    VAR q: INTEGER; r, sn, cs, c: REAL;
  BEGIN
    q := FLOOR(x / 1.57079632679489661923 + 0.5);
    r := (x - FLT(q) * 1.57079632673412561417) - FLT(q) * 6.07710050650619224932E-11;
    SinCos(r, sn, cs);
    q := q MOD 4;
    IF q = 0 THEN c := cs ELSIF q = 1 THEN c := -sn ELSIF q = 2 THEN c := -cs ELSE c := sn END;
    RETURN c
  END Cos;

  (* ---------- the pieces of v1 ---------- *)

  PROCEDURE Mod7(v: INTEGER): INTEGER;
  BEGIN RETURN v MOD N7
  END Mod7;

  PROCEDURE Rotate(VAR k: Key; c: INTEGER; VAR x, y, z: INTEGER);   (* cube c (1..6) *)
    VAR s: INTEGER;
  BEGIN s := Mod7(k.steps[c]);
    IF k.axis[c] = "X" THEN y := Mod7(y + s); z := Mod7(z + s)
    ELSIF k.axis[c] = "Y" THEN x := Mod7(x + s); z := Mod7(z + s)
    ELSE x := Mod7(x + s); y := Mod7(y + s)
    END
  END Rotate;

  PROCEDURE Opal(step: INTEGER): INTEGER;   (* the five prime clocks 1, 3, 5, 7, 11 *)
    VAR a: INTEGER;
  BEGIN a := step;
    a := Xor(a, step MOD 3); a := Xor(a, step MOD 5); a := Xor(a, step MOD 7); a := Xor(a, step MOD 11);
    RETURN a
  END Opal;

  PROCEDURE Rnd(): REAL;   (* the LCG: s := 1664525 * s + 1013904223, as a number in [0, 1) *)
  BEGIN ls := 1664525 * ls + 1013904223; RETURN Unsigned(ls) / TWO32
  END Rnd;

  PROCEDURE Gauss(sigma: REAL): REAL;   (* Box-Muller, as in v1 *)
    VAR u, v: REAL;
  BEGIN u := 0.0; v := 0.0;
    WHILE u = 0.0 DO u := Rnd() END;
    WHILE v = 0.0 DO v := Rnd() END;
    RETURN MU + sigma * Math.sqrt(-2.0 * Ln(u)) * Cos(6.283185307179586 * v)
  END Gauss;

  PROCEDURE Fnv(h, b: INTEGER): INTEGER;   (* one step of FNV-1a *)
  BEGIN RETURN Xor(h, b) * 16777619
  END Fnv;

  PROCEDURE KeySeed*(VAR k: Key; VAR salt: ARRAY OF CHAR): INTEGER;   (* cubes (secret) + salt (public) + trajectory (secret) *)
    VAR h, i: INTEGER;
  BEGIN h := -2128831035;   (* 0x811c9dc5 *)
    FOR i := 1 TO 6 DO h := Fnv(h, ORD(k.axis[i]) * 31 + k.steps[i] * 127); h := Fnv(h, (i - 1) * 7 + 3) END;
    FOR i := 0 TO 7 DO h := Fnv(h, ORD(salt[i])) END;
    FOR i := 0 TO k.n - 1 DO h := Fnv(h, k.px[i] * 49 + k.py[i] * 7 + k.pz[i]); h := Fnv(h, i * 17 + 3) END;
    RETURN h
  END KeySeed;

  PROCEDURE KeyByte(VAR k: Key; i, prev, seed: INTEGER; VAR iv: ARRAY OF CHAR): INTEGER;   (* the Roler walk for byte i *)
    VAR s, x, y, z, step, acc: INTEGER; sigma, g: REAL;
  BEGIN
    s := Xor(seed, i * (-1640531535));   (* i * 2654435761 *)
    s := Xor(s, prev * 1664525 + 1013904223);
    s := Xor(s, ORD(iv[i MOD 16]) * 2069168927);   (* iv * 6364136223, modulo 2^32 *)
    ls := Xor(s, -559038737);   (* 0xdeadbeef *)
    x := Mod7(i MOD 7 + ORD(iv[i MOD 16]) MOD 7);
    y := Mod7((i DIV 2) MOD 7 + ORD(iv[(i + 1) MOD 16]) MOD 7 + prev MOD 7);
    z := Mod7((i DIV 4) MOD 7 + ORD(iv[(i + 2) MOD 16]) MOD 7);
    acc := 0;
    FOR step := 0 TO STEPS - 1 DO
      Rotate(k, step MOD 6 + 1, x, y, z);
      sigma := 3.0 + FLT(step MOD 7) * 0.7 + FLT(prev MOD 7) * 0.3;
      g := Gauss(sigma);
      x := Mod7(x + FLOOR(ABS(g) + 0.5) MOD N7);
      y := Mod7(y + (Opal(step) DIV 2) MOD 4);
      z := Mod7(z + (step * 3 + 1) MOD N7);
      acc := Xor(acc, x * 49 + y * 7 + z)
    END;
    RETURN acc MOD 256
  END KeyByte;

  (* ---------- the quick way ---------- *)

  PROCEDURE Take(VAR k: Key);
    VAR i: INTEGER;
  BEGIN FOR i := 0 TO 5 DO IF k.axis[i + 1] = "X" THEN ax[i] := 0 ELSIF k.axis[i + 1] = "Y" THEN ax[i] := 1 ELSE ax[i] := 2 END; st[i] := Mod7(k.steps[i + 1]) END
  END Take;

  PROCEDURE Quick(i, prev, seed: INTEGER; VAR iv: ARRAY OF CHAR): INTEGER;   (* KeyByte, with the key of Take *)
    VAR s, x, y, z, step, acc, l, p7, c, m, h: INTEGER; u, g, r, d, d2, ln: REAL;
  BEGIN
    s := Xor(seed, i * (-1640531535)); s := Xor(s, prev * 1664525 + 1013904223); s := Xor(s, ORD(iv[i MOD 16]) * 2069168927); l := Xor(s, -559038737);
    x := (i MOD 7 + ORD(iv[i MOD 16]) MOD 7) MOD 7; y := (i DIV 2 MOD 7 + ORD(iv[(i + 1) MOD 16]) MOD 7 + prev MOD 7) MOD 7; z := (i DIV 4 MOD 7 + ORD(iv[(i + 2) MOD 16]) MOD 7) MOD 7;
    acc := 0; p7 := prev MOD 7 * 7; c := 0;
    FOR step := 0 TO STEPS - 1 DO
      m := st[c]; IF ax[c] = 0 THEN y := y + m; z := z + m ELSIF ax[c] = 1 THEN x := x + m; z := z + m ELSE x := x + m; y := y + m END; INC(c); IF c = 6 THEN c := 0 END;
      s := l;
      REPEAT l := 1664525 * l + 1013904223 UNTIL l # 0;
      m := l; ln := 21.487562597358305 - 22.18070977791825;   (* 31 ln 2 - 32 ln 2 *)
      WHILE m > 0 DO m := m + m; ln := ln - 0.6931471805599453 END;   (* the highest bit at its place: m is negative now *)
      u := (FLT(m) + TWO32) * 4.656612873077393E-10; m := ASR(m, 19) MOD 4096; r := u * inv[m] - 1.0;   (* u is in [1, 2) *)
      ln := ln + lnT[m] + (r - r * r * 0.5 + r * r * r * 0.3333333333333333);
      REPEAT l := 1664525 * l + 1013904223 UNTIL l # 0;
      m := ASR(l, 20) MOD 4096; d := FLT(l MOD 1048576) * 1.4629180792671596E-9; d2 := d * d;   (* 2 pi / 2^32 *)
      g := sig[p7 + step MOD 7] * Math.sqrt(-2.0 * ln) * (cosT[m] * (1.0 - d2 * 0.5 + d2 * d2 * 0.041666666666666664) - sinT[m] * (d - d * d2 * 0.16666666666666666 + d * d2 * d2 * 0.008333333333333333)) + 154.5;
      h := FLOOR(g); d := g - FLT(h);
      IF (d < 1.0E-7) OR (d > 0.9999999) OR (g < 1.0) THEN INC(slow); ls := s; h := FLOOR(ABS(Gauss(3.0 + FLT(step MOD 7) * 0.7 + FLT(prev MOD 7) * 0.3)) + 0.5) END;
      x := (x + h) MOD 7; y := (y + opal[step]) MOD 7; z := (z + three[step]) MOD 7;
      acc := ORD(xt[acc * 256 + (x * 49 + y * 7 + z) MOD 256])
    END
    RETURN acc
  END Quick;

  PROCEDURE Step*(VAR k: Key; VAR iv: ARRAY OF CHAR; seed: INTEGER; VAR d: ARRAY OF CHAR; from, n, at: INTEGER; VAR prev: INTEGER; open: BOOLEAN);
    (* d[from .. from + n), which is the piece of the message from byte at on; seed = KeySeed; prev = ORD(iv[0]) at the beginning, then as it was left *)
    VAR i, c: INTEGER;
  BEGIN Take(k);
    FOR i := 0 TO n - 1 DO
      IF open THEN c := ORD(d[from + i]); d[from + i] := CHR(X8(X8(c, Quick(at + i, prev, seed, iv)), ORD(iv[(at + i) MOD 16]))); prev := c
      ELSE prev := X8(X8(ORD(d[from + i]), Quick(at + i, prev, seed, iv)), ORD(iv[(at + i) MOD 16])); d[from + i] := CHR(prev)
      END
    END
  END Step;

  PROCEDURE Encrypt*(VAR k: Key; VAR iv, salt, data: ARRAY OF CHAR; n: INTEGER);   (* data[0..n) in place *)
    VAR p: INTEGER;
  BEGIN p := ORD(iv[0]); Step(k, iv, KeySeed(k, salt), data, 0, n, 0, p, FALSE)
  END Encrypt;

  PROCEDURE Decrypt*(VAR k: Key; VAR iv, salt, data: ARRAY OF CHAR; n: INTEGER);
    VAR p: INTEGER;
  BEGIN p := ORD(iv[0]); Step(k, iv, KeySeed(k, salt), data, 0, n, 0, p, TRUE)
  END Decrypt;

  PROCEDURE Long*(VAR k: Key; VAR iv, salt, data: ARRAY OF CHAR; n: INTEGER);   (* Encrypt, the old way: to compare *)
    VAR seed, i, prev: INTEGER;
  BEGIN seed := KeySeed(k, salt); prev := ORD(iv[0]);
    FOR i := 0 TO n - 1 DO prev := X8(X8(ORD(data[i]), KeyByte(k, i, prev, seed, iv)), ORD(iv[i MOD 16])); data[i] := CHR(prev) END
  END Long;

  PROCEDURE Trajectory*(VAR k: Key; n: INTEGER; VAR sb: ARRAY OF CHAR);   (* as v1 makes it: +2 Fibonacci spiral, from 24 random bytes *)
    VAR i, x, y, z: INTEGER;
  BEGIN
    IF n < 5 THEN n := 5 ELSIF n > MAXPATH THEN n := MAXPATH END;
    k.n := n;
    x := ORD(sb[0]) MOD 7; y := ORD(sb[1]) MOD 7; z := ORD(sb[2]) MOD 7;
    k.px[0] := x; k.py[0] := y; k.pz[0] := z;
    FOR i := 1 TO n - 1 DO
      x := Mod7(x + fib7[i MOD 16] + 2);
      y := Mod7(y + ORD(sb[(i * 2) MOD 24]) MOD 7 + 1);
      z := Mod7(z + fib7[(i + 3) MOD 16]);
      k.px[i] := x; k.py[i] := y; k.pz[i] := z
    END
  END Trajectory;

  PROCEDURE Init;
    VAR a, b, r, m, i: INTEGER; x: REAL;
  BEGIN
    slow := 0;
    FOR i := 0 TO T - 1 DO x := 1.0 + (FLT(i) + 0.5) / 4096.0; lnT[i] := Ln(x); inv[i] := 1.0 / x END;
    FOR i := 0 TO T DO x := FLT(i) / 4096.0 * 6.283185307179586; cosT[i] := Cos(x); IF i >= 1024 THEN sinT[i] := Cos(FLT(i - 1024) / 4096.0 * 6.283185307179586) ELSE sinT[i] := Cos(FLT(i + 3072) / 4096.0 * 6.283185307179586) END END;
    FOR a := 0 TO 6 DO FOR b := 0 TO 6 DO sig[a * 7 + b] := 3.0 + FLT(b) * 0.7 + FLT(a) * 0.3 END END;
    FOR a := 0 TO 255 DO FOR b := 0 TO 255 DO
      r := 0; m := 1;
      FOR i := 0 TO 7 DO
        IF ODD(a DIV m) # ODD(b DIV m) THEN r := r + m END; m := m * 2
      END;
      xt[a * 256 + b] := CHR(r)
    END END;
    fib7[0] := 0; fib7[1] := 1;
    FOR i := 2 TO 15 DO fib7[i] := (fib7[i - 1] + fib7[i - 2]) MOD 7 END   (* 0 1 1 2 3 5 1 6 0 6 6 5 4 2 6 1 *)
  END Init;

  PROCEDURE Later;   (* these need XOR *)
    VAR i: INTEGER;
  BEGIN FOR i := 0 TO STEPS - 1 DO opal[i] := Opal(i) DIV 2 MOD 4; three[i] := (i * 3 + 1) MOD 7 END
  END Later;

BEGIN Init; Later
END Ilyrium2.
