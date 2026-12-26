MODULE Sum1;  (* SUM 1 (25 Dec 2026, Toor7-101): SHA-256 (FIPS 180-4), HMAC and PBKDF2 (RFC 8018) over Mesh8.Blocks, the assembly loop.
     Cipher3 has SHA-256 too, in plain Oberon for every machine; this one is for much data at once: the package of an update (Renew1),
     the key made from a password (Ily1).
     A sum lives in a context 0 .. NC - 1: Init, Data, Done. Four contexts, plain arrays.
     Pion & Claude, 25.12.2026 *)

  IMPORT Mesh8;

  CONST NC* = 4;

  VAR
    S: ARRAY NC, 8 OF INTEGER;
    B: ARRAY NC, 128 OF CHAR; bn, blocks: ARRAY NC OF INTEGER;   (* the bytes waiting; how many blocks went *)
    H0: ARRAY 8 OF INTEGER; X: ARRAY 256 OF INTEGER;
    inner, outer: ARRAY 8 OF INTEGER;                            (* of the password, for Rounds *)
    U, T: ARRAY 32 OF CHAR;

  PROCEDURE Init*(c: INTEGER);
    VAR i: INTEGER;
  BEGIN FOR i := 0 TO 7 DO S[c, i] := H0[i] END; bn[c] := 0; blocks[c] := 0
  END Init;

  PROCEDURE Data*(c: INTEGER; d: ARRAY OF CHAR; off, n: INTEGER);   (* d[off .. off + n) *)
    VAR k: INTEGER;
  BEGIN
    IF (off < 0) OR (n > LEN(d) - off) THEN n := 0 END;
    WHILE (n > 0) & (bn[c] > 0) DO
      B[c, bn[c]] := d[off]; INC(off); DEC(n); INC(bn[c]);
      IF bn[c] = 64 THEN Mesh8.Blocks(S[c], B[c], 0, 1); INC(blocks[c]); bn[c] := 0 END
    END;
    k := n DIV 64; IF k > 0 THEN Mesh8.Blocks(S[c], d, off, k); blocks[c] := blocks[c] + k; off := off + k * 64; n := n - k * 64 END;
    WHILE n > 0 DO B[c, bn[c]] := d[off]; INC(off); DEC(n); INC(bn[c]) END
  END Data;

  PROCEDURE Done*(c: INTEGER; VAR out: ARRAY OF CHAR; off: INTEGER);   (* 32 bytes into out; the context is used up *)
    VAR i, k, n: INTEGER;
  BEGIN
    k := bn[c]; B[c, k] := 80X; INC(k); n := 64; IF k > 56 THEN n := 128 END;
    WHILE k < n DO B[c, k] := 0X; INC(k) END;
    (* the length in bits: blocks * 512 + bn * 8; blocks < 2^31, so 40 bits *)
    i := blocks[c]; B[c, n - 5] := CHR(i DIV 8388608 MOD 256); B[c, n - 4] := CHR(i DIV 32768 MOD 256); B[c, n - 3] := CHR(i DIV 128 MOD 256);
    B[c, n - 2] := CHR(i MOD 128 * 2 + bn[c] DIV 32); B[c, n - 1] := CHR(bn[c] MOD 32 * 8);
    Mesh8.Blocks(S[c], B[c], 0, n DIV 64);
    FOR i := 0 TO 7 DO k := S[c, i];
      out[off + 4 * i] := CHR(k DIV 16777216 MOD 256); out[off + 4 * i + 1] := CHR(k DIV 65536 MOD 256); out[off + 4 * i + 2] := CHR(k DIV 256 MOD 256); out[off + 4 * i + 3] := CHR(k MOD 256)
    END
  END Done;

  PROCEDURE Hex*(d: ARRAY OF CHAR; n: INTEGER; VAR s: ARRAY OF CHAR);   (* n bytes as small hex letters *)
    VAR i, k: INTEGER;
    PROCEDURE Dig(v: INTEGER): CHAR; VAR c: CHAR; BEGIN IF v < 10 THEN c := CHR(48 + v) ELSE c := CHR(87 + v) END RETURN c END Dig;
  BEGIN
    IF n * 2 >= LEN(s) THEN n := (LEN(s) - 1) DIV 2 END;
    FOR i := 0 TO n - 1 DO k := ORD(d[i]) MOD 256; s[2 * i] := Dig(k DIV 16); s[2 * i + 1] := Dig(k MOD 16) END; s[2 * n] := 0X
  END Hex;

  (* ---------- HMAC, PBKDF2 ---------- *)

  PROCEDURE X8*(a, b: INTEGER): INTEGER;   (* a XOR b, 0 .. 255 *)
  BEGIN RETURN X[a DIV 16 * 16 + b DIV 16] * 16 + X[a MOD 16 * 16 + b MOD 16]
  END X8;

  PROCEDURE Key*(key: ARRAY OF CHAR; n: INTEGER);   (* the password for Mac and Rounds *)
    VAR k: ARRAY 64 OF CHAR; i: INTEGER;
  BEGIN
    FOR i := 0 TO 63 DO k[i] := 0X END;
    IF n > 64 THEN Init(2); Data(2, key, 0, n); Done(2, k, 0) ELSE FOR i := 0 TO n - 1 DO k[i] := key[i] END END;
    FOR i := 0 TO 63 DO k[i] := CHR(X8(ORD(k[i]) MOD 256, 36H)) END; Init(2); Data(2, k, 0, 64); FOR i := 0 TO 7 DO inner[i] := S[2, i] END;
    FOR i := 0 TO 63 DO k[i] := CHR(X8(X8(ORD(k[i]) MOD 256, 36H), 5CH)) END; Init(2); Data(2, k, 0, 64); FOR i := 0 TO 7 DO outer[i] := S[2, i] END
  END Key;

  PROCEDURE From(c: INTEGER; VAR s: ARRAY OF INTEGER);
    VAR i: INTEGER;
  BEGIN FOR i := 0 TO 7 DO S[c, i] := s[i] END; bn[c] := 0; blocks[c] := 1
  END From;

  PROCEDURE Mac*(d: ARRAY OF CHAR; n: INTEGER; VAR out: ARRAY OF CHAR);   (* HMAC-SHA256 with the key of Key *)
    VAR t: ARRAY 32 OF CHAR;
  BEGIN From(2, inner); Data(2, d, 0, n); Done(2, t, 0); From(3, outer); Data(3, t, 0, 32); Done(3, out, 0)
  END Mac;

  PROCEDURE First*(salt: ARRAY OF CHAR; n, block: INTEGER);   (* PBKDF2, block 1, 2 ...: the first round; then Rounds *)
    VAR s: ARRAY 80 OF CHAR; i: INTEGER;
  BEGIN FOR i := 0 TO n - 1 DO s[i] := salt[i] END; s[n] := 0X; s[n + 1] := 0X; s[n + 2] := 0X; s[n + 3] := CHR(block);
    Mac(s, n + 4, U); FOR i := 0 TO 31 DO T[i] := U[i] END
  END First;

  PROCEDURE Rounds*(k: INTEGER);   (* k rounds more *)
    VAR i, j: INTEGER;
  BEGIN FOR j := 1 TO k DO Mac(U, 32, U); FOR i := 0 TO 31 DO T[i] := CHR(X8(ORD(T[i]) MOD 256, ORD(U[i]) MOD 256)) END END
  END Rounds;

  PROCEDURE Made*(VAR out: ARRAY OF CHAR; off: INTEGER);   (* the 32 bytes of this block *)
    VAR i: INTEGER;
  BEGIN FOR i := 0 TO 31 DO out[off + i] := T[i] END
  END Made;

  PROCEDURE Setup;
    VAR a, b, r, m, i: INTEGER;
  BEGIN
    H0[0] := 6A09E667H; H0[1] := -1150833019; H0[2] := 3C6EF372H; H0[3] := -1521486534; H0[4] := 510E527FH; H0[5] := -1694144372; H0[6] := 1F83D9ABH; H0[7] := 5BE0CD19H;
    FOR a := 0 TO 15 DO FOR b := 0 TO 15 DO r := 0; m := 1; FOR i := 0 TO 3 DO IF ODD(a DIV m) # ODD(b DIV m) THEN r := r + m END; m := m * 2 END; X[a * 16 + b] := r END END
  END Setup;

BEGIN Setup
END Sum1.
