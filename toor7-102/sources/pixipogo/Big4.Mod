MODULE Big4;  (* MARE 3 (1 Dec 2026, Ozana Solo 7): Ecdh384 too, the key exchange on P-384 (sepiasearch.org chose it).
   MARE 2: MARE 2 (1 Dec 2026, Ozana Solo 3): Ecdh256, the key exchange on P-256 (ECDHE), for the servers that
     want it instead of x25519 (Pion's sepiasearch.org). The server's point is checked to be on the curve. The secret is
     fresh for each connection and lives only for it; this is not in constant time (as Cifru2's X25519 in a client).
   MARE 1: MARE 1 (1 Dec 2026): big numbers, for checking the certificates (step 4 of Ozana's own HTTPS):
     RSA (PKCS #1 v1.5 and PSS signatures, keys up to 4096 bits) and ECDSA on the curves P-256 and P-384.
     A big number is ARRAY OF INTEGER, limbs of 15 bits, little end first (so a product of two limbs stays below 2^30 and
     a sum of it with two more limbs below 2^31, on any Oberon). Products mod m by Montgomery's way (CIOS).
     Three moduli are kept at once, in slots: 0 RSA, 1 the curve's p, 2 the curve's n. No RECORD (see Cifru 2).
     Only checking: nothing secret is computed here, so nothing needs constant time.  Pion & Claude, 1.12.2026 *)

  IMPORT Cipher3, Hash5;

  CONST
    B = 32768; NL* = 300;   (* limbs: up to 4500 bits *)
    sRsa = 0; sP = 1; sN = 2;

  VAR
    M, R2, One: ARRAY 3 * NL OF INTEGER;   (* the moduli, R^2 mod m, R mod m (1 in Montgomery's form) *)
    ML, MI, MBits: ARRAY 3 OF INTEGER;   (* limbs, -1/m mod 2^15, bits *)
    P2: ARRAY 16 OF INTEGER;
    tt: ARRAY NL + 2 OF INTEGER;
    (* the curve *)
    cl, nBits, nBytes: INTEGER;   (* limbs of the curve's numbers, bits and bytes of n *)
    gx, gy, gz, qx, qy, qz, sx, sy, sz, rx, ry, rz: ARRAY NL OF INTEGER;   (* G, Q, G + Q, the sum *)
    t1, t2, t3, t4, t5, t6, t7, t8, t9: ARRAY NL OF INTEGER;
    curveHex: ARRAY 4 OF ARRAY 100 OF CHAR;

  (* ---------- plain numbers ---------- *)

  PROCEDURE Zero(VAR a: ARRAY OF INTEGER; len: INTEGER);
    VAR i: INTEGER;
  BEGIN FOR i := 0 TO len - 1 DO a[i] := 0 END
  END Zero;

  PROCEDURE Copy(VAR r: ARRAY OF INTEGER; a: ARRAY OF INTEGER; len: INTEGER);
    VAR i: INTEGER;
  BEGIN FOR i := 0 TO len - 1 DO r[i] := a[i] END
  END Copy;

  PROCEDURE IsZero(a: ARRAY OF INTEGER; len: INTEGER): BOOLEAN;
    VAR i: INTEGER; z: BOOLEAN;
  BEGIN z := TRUE; FOR i := 0 TO len - 1 DO IF a[i] # 0 THEN z := FALSE END END
    RETURN z
  END IsZero;

  PROCEDURE Cmp(a, b: ARRAY OF INTEGER; len: INTEGER): INTEGER;   (* -1, 0, 1 *)
    VAR i, r: INTEGER;
  BEGIN
    r := 0; i := len - 1;
    WHILE (r = 0) & (i >= 0) DO IF a[i] > b[i] THEN r := 1 ELSIF a[i] < b[i] THEN r := -1 END; DEC(i) END
    RETURN r
  END Cmp;

  PROCEDURE SubIn(VAR a: ARRAY OF INTEGER; b: ARRAY OF INTEGER; len: INTEGER);   (* a := a - b, a >= b *)
    VAR i, c, t: INTEGER;
  BEGIN
    c := 0;
    FOR i := 0 TO len - 1 DO t := a[i] - b[i] - c; IF t < 0 THEN t := t + B; c := 1 ELSE c := 0 END; a[i] := t END
  END SubIn;

  PROCEDURE FromBytes*(d: ARRAY OF CHAR; off, n: INTEGER; VAR x: ARRAY OF INTEGER; len: INTEGER);   (* big end first *)
    VAR i, bit, k, v, b: INTEGER;
  BEGIN
    Zero(x, len); bit := 0;
    FOR i := off + n - 1 TO off BY -1 DO
      v := ORD(d[i]) MOD 256;
      FOR b := 0 TO 7 DO
        k := bit DIV 15; IF (v MOD 2 = 1) & (k < len) THEN x[k] := x[k] + P2[bit MOD 15] END; v := v DIV 2; INC(bit)
      END
    END
  END FromBytes;

  PROCEDURE ToBytes*(x: ARRAY OF INTEGER; len: INTEGER; VAR d: ARRAY OF CHAR; off, n: INTEGER);   (* n bytes, big end first *)
    VAR i, b, bit, v, k: INTEGER;
  BEGIN
    bit := 0;
    FOR i := off + n - 1 TO off BY -1 DO
      v := 0;
      FOR b := 0 TO 7 DO
        k := bit DIV 15; IF (k < len) & (x[k] DIV P2[bit MOD 15] MOD 2 = 1) THEN v := v + P2[b] END; INC(bit)
      END;
      d[i] := CHR(v)
    END
  END ToBytes;

  PROCEDURE Bit(x: ARRAY OF INTEGER; i: INTEGER): INTEGER;
  BEGIN RETURN x[i DIV 15] DIV P2[i MOD 15] MOD 2
  END Bit;

  PROCEDURE BitLen(x: ARRAY OF INTEGER; len: INTEGER): INTEGER;
    VAR i, b: INTEGER;
  BEGIN
    i := len * 15 - 1; b := 0;
    WHILE (i >= 0) & (b = 0) DO IF Bit(x, i) = 1 THEN b := i + 1 END; DEC(i) END
    RETURN b
  END BitLen;

  (* ---------- numbers mod m, in a slot ---------- *)

  PROCEDURE MulM(s: INTEGER; VAR r: ARRAY OF INTEGER; a, b: ARRAY OF INTEGER);   (* r := a * b / R mod m; a, b < m; r may be a or b *)
    VAR i, j, len, c, t, q, mb: INTEGER;
  BEGIN
    len := ML[s]; mb := s * NL;
    FOR j := 0 TO len + 1 DO tt[j] := 0 END;
    FOR i := 0 TO len - 1 DO
      c := 0;
      FOR j := 0 TO len - 1 DO t := tt[j] + a[i] * b[j] + c; tt[j] := t MOD B; c := t DIV B END;
      t := tt[len] + c; tt[len] := t MOD B; tt[len + 1] := tt[len + 1] + t DIV B;
      q := tt[0] * MI[s] MOD B;
      t := tt[0] + q * M[mb]; c := t DIV B;
      FOR j := 1 TO len - 1 DO t := tt[j] + q * M[mb + j] + c; tt[j - 1] := t MOD B; c := t DIV B END;
      t := tt[len] + c; tt[len - 1] := t MOD B; c := t DIV B;
      tt[len] := tt[len + 1] + c; tt[len + 1] := 0
    END;
    (* tt < 2m: once more minus m *)
    t := 0; IF tt[len] > 0 THEN t := 1 ELSE
      i := len - 1; WHILE (i >= 0) & (tt[i] = M[mb + i]) DO DEC(i) END;
      IF (i < 0) OR (tt[i] > M[mb + i]) THEN t := 1 END
    END;
    IF t = 1 THEN
      c := 0;
      FOR j := 0 TO len - 1 DO q := tt[j] - M[mb + j] - c; IF q < 0 THEN q := q + B; c := 1 ELSE c := 0 END; tt[j] := q END
    END;
    FOR j := 0 TO len - 1 DO r[j] := tt[j] END
  END MulM;

  PROCEDURE Modulus(s: INTEGER; VAR mm: ARRAY OF INTEGER);
    VAR i: INTEGER;
  BEGIN FOR i := 0 TO ML[s] - 1 DO mm[i] := M[s * NL + i] END
  END Modulus;

  PROCEDURE Reduce(s: INTEGER; VAR a: ARRAY OF INTEGER);   (* a := a mod m, for a < 2^(15 len) with few multiples of m *)
    VAR mm: ARRAY NL OF INTEGER; k: INTEGER;
  BEGIN
    Modulus(s, mm); k := 0;
    WHILE (Cmp(a, mm, ML[s]) >= 0) & (k < 64) DO SubIn(a, mm, ML[s]); INC(k) END
  END Reduce;

  PROCEDURE ToM(s: INTEGER; VAR r: ARRAY OF INTEGER; a: ARRAY OF INTEGER);   (* into Montgomery's form *)
    VAR r2: ARRAY NL OF INTEGER; i: INTEGER;
  BEGIN FOR i := 0 TO ML[s] - 1 DO r2[i] := R2[s * NL + i] END; MulM(s, r, a, r2)
  END ToM;

  PROCEDURE FromM(s: INTEGER; VAR r: ARRAY OF INTEGER; a: ARRAY OF INTEGER);
    VAR one: ARRAY NL OF INTEGER;
  BEGIN Zero(one, ML[s]); one[0] := 1; MulM(s, r, a, one)
  END FromM;

  PROCEDURE AddM(s: INTEGER; VAR r: ARRAY OF INTEGER; a, b: ARRAY OF INTEGER);   (* (a + b) mod m *)
    VAR i, c, t, len: INTEGER; mm: ARRAY NL OF INTEGER; x: ARRAY NL + 1 OF INTEGER;
  BEGIN
    len := ML[s]; c := 0;
    FOR i := 0 TO len - 1 DO t := a[i] + b[i] + c; x[i] := t MOD B; c := t DIV B END; x[len] := c;
    Modulus(s, mm); mm[len] := 0;
    IF (c = 1) OR (Cmp(x, mm, len) >= 0) THEN SubIn(x, mm, len + 1) END;
    FOR i := 0 TO len - 1 DO r[i] := x[i] END
  END AddM;

  PROCEDURE SubM(s: INTEGER; VAR r: ARRAY OF INTEGER; a, b: ARRAY OF INTEGER);   (* (a - b) mod m *)
    VAR i, c, t, len: INTEGER; x: ARRAY NL OF INTEGER;
  BEGIN
    len := ML[s]; c := 0;
    FOR i := 0 TO len - 1 DO t := a[i] - b[i] - c; IF t < 0 THEN t := t + B; c := 1 ELSE c := 0 END; x[i] := t END;
    IF c = 1 THEN   (* add m back *)
      c := 0; FOR i := 0 TO len - 1 DO t := x[i] + M[s * NL + i] + c; x[i] := t MOD B; c := t DIV B END
    END;
    FOR i := 0 TO len - 1 DO r[i] := x[i] END
  END SubM;

  PROCEDURE SetMod(s: INTEGER; d: ARRAY OF CHAR; off, n: INTEGER);   (* the modulus, big end first, odd *)
    VAR i, x, len, c, t, k: INTEGER; r: ARRAY NL + 1 OF INTEGER; mm: ARRAY NL + 1 OF INTEGER;
  BEGIN
    WHILE (n > 0) & (d[off] = 0X) DO INC(off); DEC(n) END;
    len := (n * 8 + 14) DIV 15; IF len > NL - 1 THEN len := NL - 1 END;
    ML[s] := len; FromBytes(d, off, n, mm, len); FOR i := 0 TO len - 1 DO M[s * NL + i] := mm[i] END;
    MBits[s] := BitLen(mm, len);
    x := mm[0]; FOR i := 1 TO 5 DO x := x * ((2 - mm[0] * x MOD B + B) MOD B) MOD B END;   (* 1/m mod 2^15 (Newton) *)
    MI[s] := (B - x) MOD B;
    (* R mod m and R^2 mod m, by doubling: 1 -> 2^(15 len) -> 2^(30 len) *)
    Zero(r, len + 1); r[0] := 1; mm[len] := 0;
    FOR k := 1 TO 30 * len DO
      c := 0; FOR i := 0 TO len - 1 DO t := r[i] * 2 + c; r[i] := t MOD B; c := t DIV B END; r[len] := c;
      IF (c = 1) OR (Cmp(r, mm, len) >= 0) THEN SubIn(r, mm, len + 1) END;
      IF k = 15 * len THEN FOR i := 0 TO len - 1 DO One[s * NL + i] := r[i] END END
    END;
    FOR i := 0 TO len - 1 DO R2[s * NL + i] := r[i] END
  END SetMod;

  PROCEDURE PowM(s: INTEGER; VAR r: ARRAY OF INTEGER; base: ARRAY OF INTEGER; e: ARRAY OF INTEGER; eLen: INTEGER);
    VAR b, x: ARRAY NL OF INTEGER; i, k: INTEGER;   (* r := base^e mod m (all plain numbers; base < m) *)
  BEGIN
    ToM(s, b, base); FOR i := 0 TO ML[s] - 1 DO x[i] := One[s * NL + i] END;
    k := BitLen(e, eLen);
    FOR i := k - 1 TO 0 BY -1 DO MulM(s, x, x, x); IF Bit(e, i) = 1 THEN MulM(s, x, x, b) END END;
    FromM(s, r, x)
  END PowM;

  (* ---------- hashes ---------- *)

  PROCEDURE HashLen*(alg: INTEGER): INTEGER;   (* alg: 256, 384, 512 *)
  BEGIN RETURN alg DIV 8
  END HashLen;

  PROCEDURE Hash*(alg: INTEGER; d: ARRAY OF CHAR; off, n: INTEGER; VAR out: ARRAY OF CHAR; oo: INTEGER);
  BEGIN
    IF alg = 256 THEN Cipher3.Hash(d, off, n, out, oo)
    ELSIF alg = 384 THEN Hash5.Sha384(d, off, n, out, oo)
    ELSE Hash5.Sha512(d, off, n, out, oo)
    END
  END Hash;

  PROCEDURE HexNum(h: ARRAY OF CHAR; VAR x: ARRAY OF INTEGER; len: INTEGER);
    VAR b: ARRAY 64 OF CHAR; i, n, d1, d2: INTEGER;
  BEGIN
    n := 0; WHILE h[2 * n] # 0X DO
      d1 := ORD(h[2 * n]) - ORD("0"); IF h[2 * n] > "9" THEN d1 := ORD(h[2 * n]) - ORD("a") + 10 END;
      d2 := ORD(h[2 * n + 1]) - ORD("0"); IF h[2 * n + 1] > "9" THEN d2 := ORD(h[2 * n + 1]) - ORD("a") + 10 END;
      b[n] := CHR(d1 * 16 + d2); INC(n)
    END;
    i := 0; FromBytes(b, 0, n, x, len)
  END HexNum;

  PROCEDURE HexBytes(h: ARRAY OF CHAR; VAR b: ARRAY OF CHAR): INTEGER;
    VAR n, d1, d2: INTEGER;
  BEGIN
    n := 0; WHILE h[2 * n] # 0X DO
      d1 := ORD(h[2 * n]) - ORD("0"); IF h[2 * n] > "9" THEN d1 := ORD(h[2 * n]) - ORD("a") + 10 END;
      d2 := ORD(h[2 * n + 1]) - ORD("0"); IF h[2 * n + 1] > "9" THEN d2 := ORD(h[2 * n + 1]) - ORD("a") + 10 END;
      b[n] := CHR(d1 * 16 + d2); INC(n)
    END
    RETURN n
  END HexBytes;

  (* ---------- RSA ---------- *)

  PROCEDURE RsaOpen(nb: ARRAY OF CHAR; no, nn: INTEGER; eb: ARRAY OF CHAR; eo, en: INTEGER;
      sig: ARRAY OF CHAR; so, sn: INTEGER; VAR em: ARRAY OF CHAR; VAR k: INTEGER): BOOLEAN;   (* em := sig^e mod n, k bytes *)
    VAR x, e, y, mm: ARRAY NL OF INTEGER; ok: BOOLEAN;
  BEGIN
    WHILE (nn > 0) & (nb[no] = 0X) DO INC(no); DEC(nn) END;
    ok := (nn >= 128) & (nn <= 512) & (sn = nn) & (en >= 1) & (en <= 8);   (* RSA 1024 .. 4096 *)
    IF ok THEN
      SetMod(sRsa, nb, no, nn); k := nn;
      FromBytes(sig, so, sn, x, ML[sRsa]); Modulus(sRsa, mm);
      ok := Cmp(x, mm, ML[sRsa]) < 0;
      IF ok THEN FromBytes(eb, eo, en, e, 5); PowM(sRsa, y, x, e, 5); ToBytes(y, ML[sRsa], em, 0, k) END
    END
    RETURN ok
  END RsaOpen;

  PROCEDURE RsaPkcs1*(nb: ARRAY OF CHAR; no, nn: INTEGER; eb: ARRAY OF CHAR; eo, en: INTEGER;
      sig: ARRAY OF CHAR; so, sn: INTEGER; alg: INTEGER; hash: ARRAY OF CHAR): BOOLEAN;   (* PKCS #1 v1.5, alg 256/384/512 *)
    VAR em: ARRAY 520 OF CHAR; pre: ARRAY 40 OF CHAR; pb: ARRAY 20 OF CHAR; k, i, p, hl: INTEGER; ok: BOOLEAN;
  BEGIN
    ok := RsaOpen(nb, no, nn, eb, eo, en, sig, so, sn, em, k);
    IF ok THEN
      IF alg = 256 THEN pre := "3031300d060960864801650304020105000420"
      ELSIF alg = 384 THEN pre := "3041300d060960864801650304020205000430"
      ELSE pre := "3051300d060960864801650304020305000440"
      END;
      hl := alg DIV 8; p := k - hl - 19;   (* where the DigestInfo starts *)
      ok := (ORD(em[0]) = 0) & (ORD(em[1]) = 1) & (p >= 11) & (ORD(em[p - 1]) = 0);
      FOR i := 2 TO p - 2 DO IF ORD(em[i]) MOD 256 # 255 THEN ok := FALSE END END;
      i := HexBytes(pre, pb);
      FOR i := 0 TO 18 DO IF em[p + i] # pb[i] THEN ok := FALSE END END;
      FOR i := 0 TO hl - 1 DO IF em[p + 19 + i] # hash[i] THEN ok := FALSE END END
    END
    RETURN ok
  END RsaPkcs1;

  PROCEDURE RsaPss*(nb: ARRAY OF CHAR; no, nn: INTEGER; eb: ARRAY OF CHAR; eo, en: INTEGER;
      sig: ARRAY OF CHAR; so, sn: INTEGER; alg: INTEGER; mHash: ARRAY OF CHAR): BOOLEAN;   (* RSASSA-PSS, MGF1, salt = hash *)
    VAR em, db: ARRAY 520 OF CHAR; m2: ARRAY 140 OF CHAR; hh, t: ARRAY 64 OF CHAR;
      k, i, j, hl, emBits, emLen, st, dbLen, cnt, zb, mask: INTEGER; ok: BOOLEAN;
  BEGIN
    ok := RsaOpen(nb, no, nn, eb, eo, en, sig, so, sn, em, k);
    IF ok THEN
      hl := alg DIV 8; emBits := MBits[sRsa] - 1; emLen := (emBits + 7) DIV 8; st := k - emLen;   (* EM = em[st ..] *)
      ok := (emLen >= 2 * hl + 2) & (ORD(em[k - 1]) MOD 256 = 0BCH);
      IF st = 1 THEN ok := ok & (em[0] = 0X) END;
      IF ok THEN
        dbLen := emLen - hl - 1;
        FOR i := 0 TO hl - 1 DO hh[i] := em[st + dbLen + i] END;
        cnt := 0; i := 0;   (* db := maskedDB XOR MGF1(H) *)
        WHILE i < dbLen DO
          FOR j := 0 TO hl - 1 DO m2[j] := hh[j] END;
          m2[hl] := 0X; m2[hl + 1] := 0X; m2[hl + 2] := CHR(cnt DIV 256); m2[hl + 3] := CHR(cnt MOD 256);
          Hash(alg, m2, 0, hl + 4, t, 0); INC(cnt);
          j := 0; WHILE (j < hl) & (i < dbLen) DO db[i] := CHR(Cipher3.X8(ORD(em[st + i]) MOD 256, ORD(t[j]) MOD 256)); INC(i); INC(j) END
        END;
        zb := 8 * emLen - emBits;   (* the top zb bits of DB are 0 *)
        mask := 1; FOR i := 1 TO 8 - zb DO mask := mask * 2 END;   (* 2^(8 - zb) *)
        IF ORD(em[st]) MOD 256 >= mask THEN ok := FALSE END;
        db[0] := CHR(ORD(db[0]) MOD 256 MOD mask);
        FOR i := 0 TO dbLen - hl - 2 DO IF db[i] # 0X THEN ok := FALSE END END;
        IF ORD(db[dbLen - hl - 1]) # 1 THEN ok := FALSE END;
        FOR i := 0 TO 7 DO m2[i] := 0X END;
        FOR i := 0 TO hl - 1 DO m2[8 + i] := mHash[i]; m2[8 + hl + i] := db[dbLen - hl + i] END;
        Hash(alg, m2, 0, 8 + 2 * hl, t, 0);
        FOR i := 0 TO hl - 1 DO IF t[i] # hh[i] THEN ok := FALSE END END
      END
    END
    RETURN ok
  END RsaPss;

  (* ---------- the curves P-256, P-384 (Jacobian points, numbers in Montgomery's form mod p) ---------- *)

  PROCEDURE SetCurve(bits: INTEGER);
    VAR b: ARRAY 64 OF CHAR; n: INTEGER; x: ARRAY NL OF INTEGER;
  BEGIN
    IF bits = 256 THEN
      curveHex[0] := "ffffffff00000001000000000000000000000000ffffffffffffffffffffffff";
      curveHex[1] := "ffffffff00000000ffffffffffffffffbce6faada7179e84f3b9cac2fc632551";
      curveHex[2] := "6b17d1f2e12c4247f8bce6e563a440f277037d812deb33a0f4a13945d898c296";
      curveHex[3] := "4fe342e2fe1a7f9b8ee7eb4a7c0f9e162bce33576b315ececbb6406837bf51f5"
    ELSE
      curveHex[0] := "fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffeffffffff0000000000000000ffffffff";
      curveHex[1] := "ffffffffffffffffffffffffffffffffffffffffffffffffc7634d81f4372ddf581a0db248b0a77aecec196accc52973";
      curveHex[2] := "aa87ca22be8b05378eb1c71ef320ad746e1d3b628ba79b9859f741e082542a385502f25dbf55296c3a545e3872760ab7";
      curveHex[3] := "3617de4a96262c6f5d9e98bf9292dc29f8f41dbd289a147ce9da3113b5f0b8c00a60b1ce1d7e819d7a431d7c90ea0e5f"
    END;
    n := HexBytes(curveHex[0], b); SetMod(sP, b, 0, n);
    n := HexBytes(curveHex[1], b); SetMod(sN, b, 0, n);
    cl := ML[sP]; nBits := bits; nBytes := bits DIV 8;
    HexNum(curveHex[2], x, cl); ToM(sP, gx, x);
    HexNum(curveHex[3], x, cl); ToM(sP, gy, x);
    FOR n := 0 TO cl - 1 DO gz[n] := One[sP * NL + n] END
  END SetCurve;

  PROCEDURE Dbl(VAR x, y, z: ARRAY OF INTEGER);   (* 2P, a = -3 (dbl-2001-b) *)
  BEGIN
    IF ~IsZero(z, cl) THEN
      IF IsZero(y, cl) THEN Zero(z, cl)
      ELSE
        MulM(sP, t1, z, z);   (* delta *)
        MulM(sP, t2, y, y);   (* gamma *)
        MulM(sP, t3, x, t2);   (* beta *)
        SubM(sP, t4, x, t1); AddM(sP, t5, x, t1); MulM(sP, t4, t4, t5);
        AddM(sP, t5, t4, t4); AddM(sP, t4, t5, t4);   (* alpha = 3 (x - delta)(x + delta) *)
        AddM(sP, t5, y, z); MulM(sP, t5, t5, t5); SubM(sP, t5, t5, t2); SubM(sP, z, t5, t1);   (* z3 *)
        AddM(sP, t6, t3, t3); AddM(sP, t6, t6, t6);   (* 4 beta *)
        MulM(sP, t7, t4, t4); SubM(sP, t7, t7, t6); SubM(sP, x, t7, t6);   (* x3 = alpha^2 - 8 beta *)
        SubM(sP, t6, t6, x); MulM(sP, t6, t4, t6);
        MulM(sP, t2, t2, t2); AddM(sP, t2, t2, t2); AddM(sP, t2, t2, t2); AddM(sP, t2, t2, t2);   (* 8 gamma^2 *)
        SubM(sP, y, t6, t2)
      END
    END
  END Dbl;

  PROCEDURE AddP(VAR x1, y1, z1: ARRAY OF INTEGER; x2, y2, z2: ARRAY OF INTEGER);   (* P1 := P1 + P2 (add-2007-bl) *)
  BEGIN
    IF IsZero(z2, cl) THEN   (* P2 = infinity *)
    ELSIF IsZero(z1, cl) THEN Copy(x1, x2, cl); Copy(y1, y2, cl); Copy(z1, z2, cl)
    ELSE
      MulM(sP, t1, z1, z1); MulM(sP, t2, z2, z2);   (* Z1Z1, Z2Z2 *)
      MulM(sP, t3, x1, t2); MulM(sP, t4, x2, t1);   (* U1, U2 *)
      MulM(sP, t5, y1, z2); MulM(sP, t5, t5, t2);   (* S1 *)
      MulM(sP, t6, y2, z1); MulM(sP, t6, t6, t1);   (* S2 *)
      SubM(sP, t4, t4, t3);   (* H *)
      SubM(sP, t6, t6, t5);   (* S2 - S1 *)
      IF IsZero(t4, cl) THEN
        IF IsZero(t6, cl) THEN Dbl(x1, y1, z1) ELSE Zero(z1, cl) END
      ELSE
        AddM(sP, t7, t4, t4); MulM(sP, t7, t7, t7);   (* I = (2H)^2 *)
        MulM(sP, t8, t4, t7);   (* J *)
        AddM(sP, t6, t6, t6);   (* r *)
        MulM(sP, t9, t3, t7);   (* V *)
        AddM(sP, t7, z1, z2); MulM(sP, t7, t7, t7); SubM(sP, t7, t7, t1); SubM(sP, t7, t7, t2); MulM(sP, z1, t7, t4);   (* Z3 *)
        MulM(sP, t7, t6, t6); SubM(sP, t7, t7, t8); SubM(sP, t7, t7, t9); SubM(sP, x1, t7, t9);   (* X3 *)
        SubM(sP, t7, t9, x1); MulM(sP, t7, t6, t7);
        MulM(sP, t5, t5, t8); AddM(sP, t5, t5, t5); SubM(sP, y1, t7, t5)   (* Y3 *)
      END
    END
  END AddP;

  PROCEDURE Ecdsa*(bits: INTEGER; pub: ARRAY OF CHAR; po, pn: INTEGER; hash: ARRAY OF CHAR; hn: INTEGER;
      rb: ARRAY OF CHAR; ro, rn: INTEGER; sb: ARRAY OF CHAR; so, sn: INTEGER): BOOLEAN;
    VAR r, s, e, w, u1, u2, nm, nm2, x: ARRAY NL OF INTEGER; i, b1, b2: INTEGER; ok: BOOLEAN;
  BEGIN   (* pub: 04 X Y (uncompressed point); r, s: the two numbers of the signature, big end first *)
    ok := ((bits = 256) OR (bits = 384)) & (pn = 1 + 2 * (bits DIV 8)) & (ORD(pub[po]) = 4);
    IF ok THEN
      SetCurve(bits);
      WHILE (rn > 0) & (rb[ro] = 0X) DO INC(ro); DEC(rn) END; WHILE (sn > 0) & (sb[so] = 0X) DO INC(so); DEC(sn) END;
      ok := (rn > 0) & (sn > 0) & (rn <= nBytes) & (sn <= nBytes)
    END;
    IF ok THEN
      FromBytes(rb, ro, rn, r, cl); FromBytes(sb, so, sn, s, cl); Modulus(sN, nm);
      ok := (Cmp(r, nm, cl) < 0) & (Cmp(s, nm, cl) < 0) & ~IsZero(r, cl) & ~IsZero(s, cl)
    END;
    IF ok THEN
      IF hn > nBytes THEN hn := nBytes END;
      FromBytes(hash, 0, hn, e, cl); Reduce(sN, e);
      Copy(nm2, nm, cl); Zero(x, cl); x[0] := 2; SubIn(nm2, x, cl);
      PowM(sN, w, s, nm2, cl);   (* 1 / s *)
      ToM(sN, x, e); ToM(sN, u1, w); MulM(sN, u1, x, u1); FromM(sN, u1, u1);   (* e / s *)
      ToM(sN, x, r); ToM(sN, u2, w); MulM(sN, u2, x, u2); FromM(sN, u2, u2);   (* r / s *)
      FromBytes(pub, po + 1, nBytes, x, cl); ToM(sP, qx, x);
      FromBytes(pub, po + 1 + nBytes, nBytes, x, cl); ToM(sP, qy, x);
      FOR i := 0 TO cl - 1 DO qz[i] := One[sP * NL + i] END;
      Copy(sx, gx, cl); Copy(sy, gy, cl); Copy(sz, gz, cl); AddP(sx, sy, sz, qx, qy, qz);   (* G + Q *)
      Zero(rx, cl); Zero(ry, cl); Zero(rz, cl);
      FOR i := nBits - 1 TO 0 BY -1 DO
        Dbl(rx, ry, rz);
        b1 := Bit(u1, i); b2 := Bit(u2, i);
        IF (b1 = 1) & (b2 = 1) THEN AddP(rx, ry, rz, sx, sy, sz)
        ELSIF b1 = 1 THEN AddP(rx, ry, rz, gx, gy, gz)
        ELSIF b2 = 1 THEN AddP(rx, ry, rz, qx, qy, qz)
        END
      END;
      ok := ~IsZero(rz, cl);
      IF ok THEN   (* x(R) = X / Z^2: r * Z^2 = X (mod p)? (also r + n, when it is below p) *)
        MulM(sP, t1, rz, rz); ToM(sP, x, r); MulM(sP, x, x, t1);
        ok := Cmp(x, rx, cl) = 0;
        IF ~ok THEN
          Copy(e, r, cl); b1 := 0;
          FOR i := 0 TO cl - 1 DO b2 := e[i] + nm[i] + b1; e[i] := b2 MOD B; b1 := b2 DIV B END;
          Modulus(sP, w);
          IF (b1 = 0) & (Cmp(e, w, cl) < 0) THEN ToM(sP, x, e); MulM(sP, x, x, t1); ok := Cmp(x, rx, cl) = 0 END
        END
      END
    END
    RETURN ok
  END Ecdsa;

  PROCEDURE Times(k: ARRAY OF INTEGER);   (* (rx, ry, rz) := k * (qx, qy, qz) *)
    VAR i: INTEGER;
  BEGIN
    Zero(rx, cl); Zero(ry, cl); Zero(rz, cl);
    FOR i := nBits - 1 TO 0 BY -1 DO
      Dbl(rx, ry, rz);
      IF Bit(k, i) = 1 THEN AddP(rx, ry, rz, qx, qy, qz) END
    END
  END Times;

  PROCEDURE Affine(VAR d: ARRAY OF CHAR; off: INTEGER; withY: BOOLEAN);   (* (rx, ry, rz) -> x (and y), big end first *)
    VAR z, zi, e, mm, x: ARRAY NL OF INTEGER;
  BEGIN
    FromM(sP, z, rz); Modulus(sP, mm); Copy(e, mm, cl); Zero(x, cl); x[0] := 2; SubIn(e, x, cl);
    PowM(sP, zi, z, e, cl); ToM(sP, zi, zi);   (* 1 / Z *)
    MulM(sP, z, zi, zi);   (* 1 / Z^2 *)
    MulM(sP, x, rx, z); FromM(sP, x, x); ToBytes(x, cl, d, off, nBytes);
    IF withY THEN MulM(sP, z, z, zi); MulM(sP, x, ry, z); FromM(sP, x, x); ToBytes(x, cl, d, off + nBytes, nBytes) END
  END Affine;

  PROCEDURE Ecdh(bits: INTEGER; priv: ARRAY OF CHAR; peer: ARRAY OF CHAR; po, pn: INTEGER;
      VAR pub: ARRAY OF CHAR; VAR shared: ARRAY OF CHAR): BOOLEAN;
    VAR k, x, y, b, l, r, mm: ARRAY NL OF INTEGER; i, nb: INTEGER; ok: BOOLEAN;
  BEGIN   (* priv: nb random bytes; peer: 04 X Y; pub := 04 X Y of priv * G; shared := x of priv * peer (nb bytes) *)
    SetCurve(bits); nb := bits DIV 8;
    ok := (pn = 1 + 2 * nb) & (ORD(peer[po]) = 4);
    IF ok THEN
      FromBytes(peer, po + 1, nb, x, cl); FromBytes(peer, po + 1 + nb, nb, y, cl); Modulus(sP, mm);
      ok := (Cmp(x, mm, cl) < 0) & (Cmp(y, mm, cl) < 0)
    END;
    IF ok THEN   (* on the curve: y^2 = x^3 - 3x + b *)
      IF bits = 256 THEN HexNum("5ac635d8aa3a93e7b3ebbd55769886bc651d06b0cc53b0f63bce3c3e27d2604b", b, cl)
      ELSE HexNum("b3312fa7e23ee7e4988e056be3f82d19181d9c6efe8141120314088f5013875ac656398d8a2ed19d2a85c8edd3ec2aef", b, cl)
      END;
      ToM(sP, qx, x); ToM(sP, qy, y); ToM(sP, b, b);
      MulM(sP, l, qy, qy);
      MulM(sP, r, qx, qx); MulM(sP, r, r, qx);
      SubM(sP, r, r, qx); SubM(sP, r, r, qx); SubM(sP, r, r, qx); AddM(sP, r, r, b);
      ok := Cmp(l, r, cl) = 0
    END;
    IF ok THEN
      FromBytes(priv, 0, nb, k, cl); Reduce(sN, k); ok := ~IsZero(k, cl)
    END;
    IF ok THEN
      FOR i := 0 TO cl - 1 DO qz[i] := One[sP * NL + i] END;
      Times(k); ok := ~IsZero(rz, cl);   (* priv * peer *)
      IF ok THEN Affine(shared, 0, FALSE) END;
      Copy(qx, gx, cl); Copy(qy, gy, cl); Copy(qz, gz, cl);
      Times(k); pub[0] := 4X; Affine(pub, 1, TRUE)   (* priv * G *)
    END
    RETURN ok
  END Ecdh;

  PROCEDURE Public*(bits: INTEGER; priv: ARRAY OF CHAR; VAR pub: ARRAY OF CHAR): BOOLEAN;   (* pub := 04 X Y of priv * G, before the other side has said anything (Toor7-98) *)
    VAR k: ARRAY NL OF INTEGER; i: INTEGER; ok: BOOLEAN;
  BEGIN
    SetCurve(bits); FromBytes(priv, 0, bits DIV 8, k, cl); Reduce(sN, k); ok := ~IsZero(k, cl);
    IF ok THEN
      FOR i := 0 TO cl - 1 DO qz[i] := One[sP * NL + i] END; Copy(qx, gx, cl); Copy(qy, gy, cl); Copy(qz, gz, cl);
      Times(k); pub[0] := 4X; Affine(pub, 1, TRUE)
    END
    RETURN ok
  END Public;

  PROCEDURE Ecdh256*(priv: ARRAY OF CHAR; peer: ARRAY OF CHAR; po, pn: INTEGER; VAR pub: ARRAY OF CHAR; VAR shared: ARRAY OF CHAR): BOOLEAN;
  BEGIN RETURN Ecdh(256, priv, peer, po, pn, pub, shared)
  END Ecdh256;

  PROCEDURE Ecdh384*(priv: ARRAY OF CHAR; peer: ARRAY OF CHAR; po, pn: INTEGER; VAR pub: ARRAY OF CHAR; VAR shared: ARRAY OF CHAR): BOOLEAN;
  BEGIN RETURN Ecdh(384, priv, peer, po, pn, pub, shared)   (* priv: 48 bytes; pub: 97; shared: 48 *)
  END Ecdh384;

  PROCEDURE Init;
    VAR i: INTEGER;
  BEGIN P2[0] := 1; FOR i := 1 TO 15 DO P2[i] := P2[i - 1] * 2 END
  END Init;

BEGIN
  Init
END Big4.
