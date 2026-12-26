MODULE Aes1;  (* AES 1 (1 Dec 2026): AES-128-GCM, for the sites that do not speak ChaCha20 (TLS_AES_128_GCM_SHA256).
     Pion: "1 2 3 in order" -> 1: AES-GCM. AES on bytes (S-box made at the start, MixColumns with the 2x table);
     GCM's GHASH with 4-bit tables (Shoup's way, as in mbed TLS), on 16 bytes, big end first.
     Same rules as Cifru 2: no RECORD, no number past 2^31, tables for XOR. Same calls as Cifru2.Seal / Open.
   Pion & Claude, 1.12.2026 *)

  VAR
    xt: ARRAY 65536 OF CHAR;   (* a XOR b *)
    sb, m2: ARRAY 256 OF INTEGER;   (* the S-box, times 2 in GF(2^8) *)
    rk: ARRAY 176 OF INTEGER;   (* the round keys *)
    keyNow: ARRAY 16 OF INTEGER; keySet: BOOLEAN;
    ht: ARRAY 16 * 16 OF INTEGER;   (* GHASH: n * H, n = 0 .. 15 *)
    last4: ARRAY 16 OF INTEGER;
    st, tmp, z: ARRAY 16 OF INTEGER;

  PROCEDURE X(a, b: INTEGER): INTEGER;
  BEGIN RETURN ORD(xt[a * 256 + b]) MOD 256
  END X;

  (* ---------- AES-128 ---------- *)

  PROCEDURE Expand(key: ARRAY OF CHAR);
    VAR i, k, t0, t1, t2, t3, rc, same: INTEGER;
  BEGIN
    same := 0; FOR i := 0 TO 15 DO IF ~keySet OR (keyNow[i] # ORD(key[i]) MOD 256) THEN same := 1 END END;
    IF same = 1 THEN
      FOR i := 0 TO 15 DO rk[i] := ORD(key[i]) MOD 256; keyNow[i] := rk[i] END; keySet := TRUE;
      rc := 1;
      FOR i := 4 TO 43 DO
        k := 4 * i; t0 := rk[k - 4]; t1 := rk[k - 3]; t2 := rk[k - 2]; t3 := rk[k - 1];
        IF i MOD 4 = 0 THEN   (* RotWord, SubWord, Rcon *)
          k := t0; t0 := X(sb[t1], rc); t1 := sb[t2]; t2 := sb[t3]; t3 := sb[k]; rc := m2[rc]; k := 4 * i
        END;
        rk[k] := X(rk[k - 16], t0); rk[k + 1] := X(rk[k - 15], t1); rk[k + 2] := X(rk[k - 14], t2); rk[k + 3] := X(rk[k - 13], t3)
      END
    END
  END Expand;

  PROCEDURE Block;   (* st := AES(st) with rk *)
    VAR r, i, c, a0, a1, a2, a3, t: INTEGER;
  BEGIN
    FOR i := 0 TO 15 DO st[i] := X(st[i], rk[i]) END;
    FOR r := 1 TO 10 DO
      (* SubBytes and ShiftRows: tmp[c*4 + row] := sb[st[((c + row) mod 4)*4 + row]] *)
      FOR c := 0 TO 3 DO FOR i := 0 TO 3 DO tmp[c * 4 + i] := sb[st[((c + i) MOD 4) * 4 + i]] END END;
      IF r < 10 THEN   (* MixColumns *)
        FOR c := 0 TO 3 DO
          a0 := tmp[c * 4]; a1 := tmp[c * 4 + 1]; a2 := tmp[c * 4 + 2]; a3 := tmp[c * 4 + 3];
          t := X(X(a0, a1), X(a2, a3));
          st[c * 4] := X(X(a0, t), m2[X(a0, a1)]);
          st[c * 4 + 1] := X(X(a1, t), m2[X(a1, a2)]);
          st[c * 4 + 2] := X(X(a2, t), m2[X(a2, a3)]);
          st[c * 4 + 3] := X(X(a3, t), m2[X(a3, a0)])
        END
      ELSE FOR i := 0 TO 15 DO st[i] := tmp[i] END
      END;
      FOR i := 0 TO 15 DO st[i] := X(st[i], rk[16 * r + i]) END
    END
  END Block;

  (* ---------- GHASH ---------- *)

  PROCEDURE Shr1(VAR v: ARRAY OF INTEGER);   (* v := v * x in GCM's bit order: right by 1, reduce with E1 *)
    VAR i, low: INTEGER;
  BEGIN
    low := v[15] MOD 2;
    FOR i := 15 TO 1 BY -1 DO v[i] := v[i] DIV 2 + (v[i - 1] MOD 2) * 128 END; v[0] := v[0] DIV 2;
    IF low = 1 THEN v[0] := X(v[0], 0E1H) END
  END Shr1;

  PROCEDURE Tables;   (* ht[n] = n * H, H = AES(0) in st *)
    VAR i, j, k: INTEGER; v: ARRAY 16 OF INTEGER;
  BEGIN
    FOR k := 0 TO 15 DO ht[k] := 0; v[k] := st[k]; ht[8 * 16 + k] := st[k] END;
    i := 4; WHILE i > 0 DO Shr1(v); FOR k := 0 TO 15 DO ht[i * 16 + k] := v[k] END; i := i DIV 2 END;
    i := 2;
    WHILE i <= 8 DO
      FOR j := 1 TO i - 1 DO FOR k := 0 TO 15 DO ht[(i + j) * 16 + k] := X(ht[i * 16 + k], ht[j * 16 + k]) END END;
      i := i * 2
    END
  END Tables;

  PROCEDURE Mul;   (* z := z * H *)
    VAR i, k, lo, hi, rem, n, step: INTEGER; x: ARRAY 16 OF INTEGER;
  BEGIN
    FOR k := 0 TO 15 DO x[k] := z[k] END;
    lo := x[15] MOD 16; FOR k := 0 TO 15 DO z[k] := ht[lo * 16 + k] END;
    FOR i := 15 TO 0 BY -1 DO
      lo := x[i] MOD 16; hi := x[i] DIV 16;
      FOR step := 0 TO 1 DO
        IF (step = 1) OR (i # 15) THEN
          IF step = 0 THEN n := lo ELSE n := hi END;
          rem := z[15] MOD 16;
          FOR k := 15 TO 1 BY -1 DO z[k] := z[k] DIV 16 + (z[k - 1] MOD 16) * 16 END; z[0] := z[0] DIV 16;
          z[0] := X(z[0], last4[rem] DIV 256); z[1] := X(z[1], last4[rem] MOD 256);
          FOR k := 0 TO 15 DO z[k] := X(z[k], ht[n * 16 + k]) END
        END
      END
    END
  END Mul;

  PROCEDURE Ghash(d: ARRAY OF CHAR; off, n: INTEGER);   (* the bytes, zeros up to a multiple of 16 *)
    VAR i, k: INTEGER;
  BEGIN
    i := 0;
    WHILE i < n DO
      FOR k := 0 TO 15 DO IF i + k < n THEN z[k] := X(z[k], ORD(d[off + i + k]) MOD 256) END END;
      Mul; i := i + 16
    END
  END Ghash;

  PROCEDURE Start(key, nonce: ARRAY OF CHAR; VAR j0: ARRAY OF INTEGER);   (* H, its tables, J0 *)
    VAR k: INTEGER;
  BEGIN
    Expand(key);
    FOR k := 0 TO 15 DO st[k] := 0 END; Block; Tables;
    FOR k := 0 TO 11 DO j0[k] := ORD(nonce[k]) MOD 256 END; j0[12] := 0; j0[13] := 0; j0[14] := 0; j0[15] := 1;
    FOR k := 0 TO 15 DO z[k] := 0 END
  END Start;

  PROCEDURE Ctr(VAR j0: ARRAY OF INTEGER; VAR d: ARRAY OF CHAR; off, n: INTEGER);   (* d XOR AES(J0 + 1, J0 + 2, ...) *)
    VAR i, k, c, cnt: INTEGER; cb: ARRAY 16 OF INTEGER;
  BEGIN
    FOR k := 0 TO 15 DO cb[k] := j0[k] END;
    i := 0;
    WHILE i < n DO
      k := 15; cnt := 1; WHILE (k >= 12) & (cnt = 1) DO c := cb[k] + 1; cb[k] := c MOD 256; cnt := c DIV 256; DEC(k) END;
      FOR k := 0 TO 15 DO st[k] := cb[k] END; Block;
      k := 0; WHILE (k < 16) & (i < n) DO d[off + i] := CHR(X(ORD(d[off + i]) MOD 256, st[k])); INC(i); INC(k) END
    END
  END Ctr;

  PROCEDURE Tag(VAR j0: ARRAY OF INTEGER; an, cn: INTEGER; VAR tag: ARRAY OF INTEGER);
    VAR k, a, c: INTEGER; len: ARRAY 16 OF CHAR;
  BEGIN
    a := an * 8; c := cn * 8;   (* bits; both < 2^31 here *)
    FOR k := 0 TO 15 DO len[k] := 0X END;
    FOR k := 7 TO 4 BY -1 DO len[k] := CHR(a MOD 256); a := a DIV 256; len[8 + k] := CHR(c MOD 256); c := c DIV 256 END;
    Ghash(len, 0, 16);
    FOR k := 0 TO 15 DO st[k] := j0[k] END; Block;
    FOR k := 0 TO 15 DO tag[k] := X(z[k], st[k]) END
  END Tag;

  PROCEDURE Seal*(key, nonce: ARRAY OF CHAR; aad: ARRAY OF CHAR; ao, an: INTEGER; VAR d: ARRAY OF CHAR; off, n: INTEGER);
    VAR j0, t: ARRAY 16 OF INTEGER; k: INTEGER;   (* key 16 bytes, nonce 12; the tag after the text, as Cifru2.Seal *)
  BEGIN
    Start(key, nonce, j0); Ctr(j0, d, off, n);
    Ghash(aad, ao, an); Ghash(d, off, n); Tag(j0, an, n, t);
    FOR k := 0 TO 15 DO d[off + n + k] := CHR(t[k]) END
  END Seal;

  PROCEDURE Open*(key, nonce: ARRAY OF CHAR; aad: ARRAY OF CHAR; ao, an: INTEGER; VAR d: ARRAY OF CHAR; off, n: INTEGER): BOOLEAN;
    VAR j0, t: ARRAY 16 OF INTEGER; k, diff: INTEGER;
  BEGIN
    Start(key, nonce, j0);
    Ghash(aad, ao, an); Ghash(d, off, n); Tag(j0, an, n, t);
    diff := 0; FOR k := 0 TO 15 DO IF t[k] # ORD(d[off + n + k]) MOD 256 THEN diff := 1 END END;
    IF diff = 0 THEN Ctr(j0, d, off, n) END
    RETURN diff = 0
  END Open;

  (* ---------- the self-test (FIPS-197 C.1 and GCM test case 4) ---------- *)

  PROCEDURE FromHex(h: ARRAY OF CHAR; VAR o: ARRAY OF CHAR; at: INTEGER): INTEGER;
    VAR i, d1, d2: INTEGER;
  BEGIN
    i := 0;
    WHILE h[2 * i] # 0X DO
      d1 := ORD(h[2 * i]) - ORD("0"); IF h[2 * i] > "9" THEN d1 := ORD(h[2 * i]) - ORD("a") + 10 END;
      d2 := ORD(h[2 * i + 1]) - ORD("0"); IF h[2 * i + 1] > "9" THEN d2 := ORD(h[2 * i + 1]) - ORD("a") + 10 END;
      o[at + i] := CHR(d1 * 16 + d2); INC(i)
    END
    RETURN at + i
  END FromHex;

  PROCEDURE SelfTest*(): INTEGER;   (* 0 = right; 9 = AES wrong, 10 = GCM wrong *)
    VAR k, n, r: INTEGER; key: ARRAY 16 OF CHAR; iv: ARRAY 12 OF CHAR; aad: ARRAY 20 OF CHAR; d, w: ARRAY 100 OF CHAR;
  BEGIN
    r := 0;
    n := FromHex("000102030405060708090a0b0c0d0e0f", key, 0); keySet := FALSE; Expand(key);
    n := FromHex("00112233445566778899aabbccddeeff", d, 0); FOR k := 0 TO 15 DO st[k] := ORD(d[k]) END; Block;
    n := FromHex("69c4e0d86a7b0430d8cdb78070b4c55a", w, 0);
    FOR k := 0 TO 15 DO IF st[k] # ORD(w[k]) THEN r := 9 END END;
    IF r = 0 THEN
      n := FromHex("feffe9928665731c6d6a8f9467308308", key, 0); n := FromHex("cafebabefacedbaddecaf888", iv, 0);
      n := FromHex("feedfacedeadbeeffeedfacedeadbeefabaddad2", aad, 0);
      n := FromHex("d9313225f88406e5a55909c5aff5269a86a7a9531534f7da2e4c303d8a318a72", d, 0);
      n := FromHex("1c3c0c95956809532fcf0e2449a6b525b16aedf5aa0de657ba637b39", d, n);
      Seal(key, iv, aad, 0, 20, d, 0, 60);
      n := FromHex("42831ec2217774244b7221b784d0d49ce3aa212f2c02a4e035c17e2329aca12e", w, 0);
      n := FromHex("21d514b25466931c7d8f6a5aac84aa051ba30b396a0aac973d58e091", w, n);
      n := FromHex("5bc94fbc3221a5db94fae95ae7121a47", w, n);
      FOR k := 0 TO 75 DO IF d[k] # w[k] THEN r := 10 END END
    END
    RETURN r
  END SelfTest;

  PROCEDURE Init;
    VAR a, b, x, y, r, p, i, inv, q: INTEGER;
  BEGIN
    FOR a := 0 TO 255 DO FOR b := 0 TO 255 DO
      x := a; y := b; r := 0; p := 1;
      FOR i := 0 TO 7 DO IF (x MOD 2) # (y MOD 2) THEN r := r + p END; x := x DIV 2; y := y DIV 2; p := p * 2 END;
      xt[a * 256 + b] := CHR(r)
    END END;
    FOR a := 0 TO 255 DO IF a < 128 THEN m2[a] := a * 2 ELSE m2[a] := X((a * 2) MOD 256, 1BH) END END;
    (* the S-box: the inverse in GF(2^8) (by search over 3^k), then the affine map *)
    FOR a := 0 TO 255 DO
      inv := 0;
      IF a # 0 THEN
        b := 1; WHILE inv = 0 DO   (* b * a = 1 ? *)
          x := a; y := b; r := 0;
          FOR i := 0 TO 7 DO IF y MOD 2 = 1 THEN r := X(r, x) END; x := m2[x]; y := y DIV 2 END;
          IF r = 1 THEN inv := b END; INC(b)
        END
      END;
      x := inv; q := inv;
      FOR i := 1 TO 4 DO q := (q * 2) MOD 256 + q DIV 128; x := X(x, q) END;   (* rotations left by 1 .. 4 *)
      sb[a] := X(x, 63H)
    END;
    last4[0] := 0000H; last4[1] := 1C20H; last4[2] := 3840H; last4[3] := 2460H; last4[4] := 7080H; last4[5] := 6CA0H;
    last4[6] := 48C0H; last4[7] := 54E0H; last4[8] := 0E100H; last4[9] := 0FD20H; last4[10] := 0D940H; last4[11] := 0C560H;
    last4[12] := 9180H; last4[13] := 8DA0H; last4[14] := 0A9C0H; last4[15] := 0B5E0H;
    keySet := FALSE
  END Init;

BEGIN
  Init
END Aes1.
