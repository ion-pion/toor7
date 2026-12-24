MODULE Hash5;  (* HASH 5 for Toor7 (14 dec 2026): SHA-384 and SHA-512 (FIPS 180-4), needed by Big4.
     Made again after Ozana's one could not be found any more, with the same rules as Cipher3: no RECORD, no number above 2^31.
     A 64-bit word = 4 pieces of 16 bits (piece 0 = the lowest), in "registers" R[r * 4 .. r * 4 + 3].
     XOR and AND through byte tables. SelfTest: the published vectors ("abc", and a two-block message).
     Pion & Claude, 14.12.2026 *)

  CONST
    B16 = 65536;
    rW = 0; rA = 80; rT = 88; rK = 96; rI5 = 176; rI3 = 184; rH = 192; NREG = 200;

  VAR
    xt, at: ARRAY 65536 OF CHAR;
    P2: ARRAY 17 OF INTEGER;
    R: ARRAY NREG * 4 OF INTEGER;
    blk: ARRAY 128 OF INTEGER; nb: INTEGER;

  PROCEDURE X16(a, b: INTEGER): INTEGER;
  BEGIN RETURN ORD(xt[(a DIV 256) * 256 + b DIV 256]) MOD 256 * 256 + ORD(xt[(a MOD 256) * 256 + b MOD 256]) MOD 256
  END X16;

  PROCEDURE A16(a, b: INTEGER): INTEGER;
  BEGIN RETURN ORD(at[(a DIV 256) * 256 + b DIV 256]) MOD 256 * 256 + ORD(at[(a MOD 256) * 256 + b MOD 256]) MOD 256
  END A16;

  PROCEDURE S(r: INTEGER; hex: ARRAY OF CHAR);   (* register r := the 16 hex digits *)
    VAR i, d, v, j: INTEGER;
  BEGIN
    FOR j := 0 TO 3 DO
      v := 0;
      FOR i := 0 TO 3 DO
        IF hex[j * 4 + i] <= "9" THEN d := ORD(hex[j * 4 + i]) - ORD("0") ELSE d := ORD(hex[j * 4 + i]) - ORD("a") + 10 END;
        v := v * 16 + d
      END;
      R[r * 4 + 3 - j] := v
    END
  END S;

  PROCEDURE Mov(r, a: INTEGER);
    VAR j: INTEGER;
  BEGIN FOR j := 0 TO 3 DO R[r * 4 + j] := R[a * 4 + j] END
  END Mov;

  PROCEDURE Add(r, a, b: INTEGER);   (* r := a + b mod 2^64; r may be a or b *)
    VAR j, c, t: INTEGER;
  BEGIN c := 0; FOR j := 0 TO 3 DO t := R[a * 4 + j] + R[b * 4 + j] + c; R[r * 4 + j] := t MOD B16; c := t DIV B16 END
  END Add;

  PROCEDURE Xor(r, a, b: INTEGER);
    VAR j: INTEGER;
  BEGIN FOR j := 0 TO 3 DO R[r * 4 + j] := X16(R[a * 4 + j], R[b * 4 + j]) END
  END Xor;

  PROCEDURE Rot(r, a, n: INTEGER; roll: BOOLEAN);   (* r := a rotated (roll) or shifted right by n bits; r # a *)
    VAR q, s, j, lo, hi: INTEGER; t: ARRAY 5 OF INTEGER;
  BEGIN
    q := n DIV 16; s := n MOD 16;
    FOR j := 0 TO 3 DO
      IF roll THEN t[j] := R[a * 4 + (j + q) MOD 4] ELSIF j + q < 4 THEN t[j] := R[a * 4 + j + q] ELSE t[j] := 0 END
    END;
    IF roll THEN t[4] := t[0] ELSE t[4] := 0 END;
    FOR j := 0 TO 3 DO
      lo := t[j] DIV P2[s]; hi := (t[j + 1] MOD P2[s]) * P2[16 - s] MOD B16;
      R[r * 4 + j] := lo + hi
    END
  END Rot;

  PROCEDURE Block;   (* blk[0 .. 127] into the state rH *)
    VAR i, j, x, y, z, t1, t2, ch: INTEGER;
  BEGIN
    x := rT; y := rT + 1; z := rT + 2; t1 := rT + 3; t2 := rT + 4; ch := rT + 5;
    FOR i := 0 TO 15 DO
      FOR j := 0 TO 3 DO R[(rW + i) * 4 + 3 - j] := blk[8 * i + 2 * j] * 256 + blk[8 * i + 2 * j + 1] END
    END;
    FOR i := 16 TO 79 DO
      Rot(x, rW + i - 15, 1, TRUE); Rot(y, rW + i - 15, 8, TRUE); Xor(x, x, y); Rot(y, rW + i - 15, 7, FALSE); Xor(t1, x, y);
      Rot(x, rW + i - 2, 19, TRUE); Rot(y, rW + i - 2, 61, TRUE); Xor(x, x, y); Rot(y, rW + i - 2, 6, FALSE); Xor(t2, x, y);
      Add(x, rW + i - 16, t1); Add(x, x, rW + i - 7); Add(rW + i, x, t2)
    END;
    FOR i := 0 TO 7 DO Mov(rA + i, rH + i) END;
    FOR i := 0 TO 79 DO
      Rot(x, rA + 4, 14, TRUE); Rot(y, rA + 4, 18, TRUE); Xor(x, x, y); Rot(y, rA + 4, 41, TRUE); Xor(z, x, y);   (* S1 *)
      FOR j := 0 TO 3 DO
        R[ch * 4 + j] := X16(A16(R[(rA + 4) * 4 + j], R[(rA + 5) * 4 + j]), A16(65535 - R[(rA + 4) * 4 + j], R[(rA + 6) * 4 + j]))
      END;
      Add(t1, rA + 7, z); Add(t1, t1, ch); Add(t1, t1, rK + i); Add(t1, t1, rW + i);
      Rot(x, rA, 28, TRUE); Rot(y, rA, 34, TRUE); Xor(x, x, y); Rot(y, rA, 39, TRUE); Xor(z, x, y);   (* S0 *)
      FOR j := 0 TO 3 DO
        R[ch * 4 + j] := X16(X16(A16(R[rA * 4 + j], R[(rA + 1) * 4 + j]), A16(R[rA * 4 + j], R[(rA + 2) * 4 + j])), A16(R[(rA + 1) * 4 + j], R[(rA + 2) * 4 + j]))
      END;
      Add(t2, z, ch);
      Mov(rA + 7, rA + 6); Mov(rA + 6, rA + 5); Mov(rA + 5, rA + 4); Add(rA + 4, rA + 3, t1);
      Mov(rA + 3, rA + 2); Mov(rA + 2, rA + 1); Mov(rA + 1, rA); Add(rA, t1, t2)
    END;
    FOR i := 0 TO 7 DO Add(rH + i, rH + i, rA + i) END;
    nb := 0
  END Block;

  PROCEDURE Byte(b: INTEGER);
  BEGIN blk[nb] := b MOD 256; INC(nb); IF nb = 128 THEN Block END
  END Byte;

  PROCEDURE Run(iv: INTEGER; d: ARRAY OF CHAR; off, n: INTEGER; VAR out: ARRAY OF CHAR; oo, words: INTEGER);
    VAR i, j, bits, k: INTEGER; len: ARRAY 4 OF INTEGER;
  BEGIN
    FOR i := 0 TO 7 DO Mov(rH + i, iv + i) END; nb := 0;
    FOR i := off TO off + n - 1 DO Byte(ORD(d[i]) MOD 256) END;
    Byte(128); WHILE nb # 112 DO Byte(0) END;
    bits := n; FOR i := 0 TO 3 DO len[i] := 0 END;   (* n * 8, the low 4 bytes are enough (n < 2^28) *)
    k := bits * 8; FOR i := 3 TO 0 BY -1 DO len[i] := k MOD 256; k := k DIV 256 END;
    FOR i := 0 TO 11 DO Byte(0) END; FOR i := 0 TO 3 DO Byte(len[i]) END;
    FOR i := 0 TO words - 1 DO
      FOR j := 0 TO 3 DO
        out[oo + 8 * i + 2 * j] := CHR(R[(rH + i) * 4 + 3 - j] DIV 256); out[oo + 8 * i + 2 * j + 1] := CHR(R[(rH + i) * 4 + 3 - j] MOD 256)
      END
    END
  END Run;

  PROCEDURE Sha512*(d: ARRAY OF CHAR; off, n: INTEGER; VAR out: ARRAY OF CHAR; oo: INTEGER);   (* 64 bytes *)
  BEGIN Run(rI5, d, off, n, out, oo, 8)
  END Sha512;

  PROCEDURE Sha384*(d: ARRAY OF CHAR; off, n: INTEGER; VAR out: ARRAY OF CHAR; oo: INTEGER);   (* 48 bytes *)
  BEGIN Run(rI3, d, off, n, out, oo, 6)
  END Sha384;

  PROCEDURE HexIs(VAR got: ARRAY OF CHAR; n: INTEGER; want: ARRAY OF CHAR): BOOLEAN;
    VAR i, d1, d2: INTEGER; same: BOOLEAN;
  BEGIN
    same := TRUE;
    FOR i := 0 TO n - 1 DO
      IF want[2 * i] <= "9" THEN d1 := ORD(want[2 * i]) - ORD("0") ELSE d1 := ORD(want[2 * i]) - ORD("a") + 10 END;
      IF want[2 * i + 1] <= "9" THEN d2 := ORD(want[2 * i + 1]) - ORD("0") ELSE d2 := ORD(want[2 * i + 1]) - ORD("a") + 10 END;
      IF ORD(got[i]) MOD 256 # d1 * 16 + d2 THEN same := FALSE END
    END
    RETURN same
  END HexIs;

  PROCEDURE SelfTest*(): INTEGER;   (* 0 = good; 1 SHA-512 "abc", 2 SHA-384 "abc", 3 SHA-512 on two blocks *)
    VAR a: ARRAY 120 OF CHAR; o: ARRAY 64 OF CHAR; r, i: INTEGER;
  BEGIN
    r := 0; a[0] := "a"; a[1] := "b"; a[2] := "c";
    Sha512(a, 0, 3, o, 0);
    IF ~HexIs(o, 64, "ddaf35a193617abacc417349ae20413112e6fa4e89a97ea20a9eeee64b55d39a2192992a274fc1a836ba3c23a3feebbd454d4423643ce80e2a9ac94fa54ca49f") THEN r := 1 END;
    Sha384(a, 0, 3, o, 0);
    IF (r = 0) & ~HexIs(o, 48, "cb00753f45a35e8bb5a03d699ac65007272c32ab0eded1631a8b605a43ff5bed8086072ba1e7cc2358baeca134c825a7") THEN r := 2 END;
    FOR i := 0 TO 111 DO a[i] := CHR(ORD("a") + i MOD 26) END;
    Sha512(a, 0, 112, o, 0);
    IF (r = 0) & ~HexIs(o, 64, "a473c93732eef627d02e86d19047a422b586110848ec17dcea13af282a152f7654b0c711e277fd42c1d94bea8b7fed615c52bb0f849227e16240afffc7c56e29") THEN r := 3 END
    RETURN r
  END SelfTest;

  PROCEDURE Init;
    VAR a, b, x, y, r, s, p, i: INTEGER;
  BEGIN
    P2[0] := 1; FOR i := 1 TO 16 DO P2[i] := P2[i - 1] * 2 END;
    FOR a := 0 TO 255 DO
      FOR b := 0 TO 255 DO
        x := a; y := b; r := 0; s := 0; p := 1;
        FOR i := 0 TO 7 DO
          IF (x MOD 2) # (y MOD 2) THEN r := r + p END;
          IF (x MOD 2 = 1) & (y MOD 2 = 1) THEN s := s + p END;
          x := x DIV 2; y := y DIV 2; p := p * 2
        END;
        xt[a * 256 + b] := CHR(r); at[a * 256 + b] := CHR(s)
      END
    END;
    S(rK + 0, "428a2f98d728ae22");
    S(rK + 1, "7137449123ef65cd");
    S(rK + 2, "b5c0fbcfec4d3b2f");
    S(rK + 3, "e9b5dba58189dbbc");
    S(rK + 4, "3956c25bf348b538");
    S(rK + 5, "59f111f1b605d019");
    S(rK + 6, "923f82a4af194f9b");
    S(rK + 7, "ab1c5ed5da6d8118");
    S(rK + 8, "d807aa98a3030242");
    S(rK + 9, "12835b0145706fbe");
    S(rK + 10, "243185be4ee4b28c");
    S(rK + 11, "550c7dc3d5ffb4e2");
    S(rK + 12, "72be5d74f27b896f");
    S(rK + 13, "80deb1fe3b1696b1");
    S(rK + 14, "9bdc06a725c71235");
    S(rK + 15, "c19bf174cf692694");
    S(rK + 16, "e49b69c19ef14ad2");
    S(rK + 17, "efbe4786384f25e3");
    S(rK + 18, "0fc19dc68b8cd5b5");
    S(rK + 19, "240ca1cc77ac9c65");
    S(rK + 20, "2de92c6f592b0275");
    S(rK + 21, "4a7484aa6ea6e483");
    S(rK + 22, "5cb0a9dcbd41fbd4");
    S(rK + 23, "76f988da831153b5");
    S(rK + 24, "983e5152ee66dfab");
    S(rK + 25, "a831c66d2db43210");
    S(rK + 26, "b00327c898fb213f");
    S(rK + 27, "bf597fc7beef0ee4");
    S(rK + 28, "c6e00bf33da88fc2");
    S(rK + 29, "d5a79147930aa725");
    S(rK + 30, "06ca6351e003826f");
    S(rK + 31, "142929670a0e6e70");
    S(rK + 32, "27b70a8546d22ffc");
    S(rK + 33, "2e1b21385c26c926");
    S(rK + 34, "4d2c6dfc5ac42aed");
    S(rK + 35, "53380d139d95b3df");
    S(rK + 36, "650a73548baf63de");
    S(rK + 37, "766a0abb3c77b2a8");
    S(rK + 38, "81c2c92e47edaee6");
    S(rK + 39, "92722c851482353b");
    S(rK + 40, "a2bfe8a14cf10364");
    S(rK + 41, "a81a664bbc423001");
    S(rK + 42, "c24b8b70d0f89791");
    S(rK + 43, "c76c51a30654be30");
    S(rK + 44, "d192e819d6ef5218");
    S(rK + 45, "d69906245565a910");
    S(rK + 46, "f40e35855771202a");
    S(rK + 47, "106aa07032bbd1b8");
    S(rK + 48, "19a4c116b8d2d0c8");
    S(rK + 49, "1e376c085141ab53");
    S(rK + 50, "2748774cdf8eeb99");
    S(rK + 51, "34b0bcb5e19b48a8");
    S(rK + 52, "391c0cb3c5c95a63");
    S(rK + 53, "4ed8aa4ae3418acb");
    S(rK + 54, "5b9cca4f7763e373");
    S(rK + 55, "682e6ff3d6b2b8a3");
    S(rK + 56, "748f82ee5defb2fc");
    S(rK + 57, "78a5636f43172f60");
    S(rK + 58, "84c87814a1f0ab72");
    S(rK + 59, "8cc702081a6439ec");
    S(rK + 60, "90befffa23631e28");
    S(rK + 61, "a4506cebde82bde9");
    S(rK + 62, "bef9a3f7b2c67915");
    S(rK + 63, "c67178f2e372532b");
    S(rK + 64, "ca273eceea26619c");
    S(rK + 65, "d186b8c721c0c207");
    S(rK + 66, "eada7dd6cde0eb1e");
    S(rK + 67, "f57d4f7fee6ed178");
    S(rK + 68, "06f067aa72176fba");
    S(rK + 69, "0a637dc5a2c898a6");
    S(rK + 70, "113f9804bef90dae");
    S(rK + 71, "1b710b35131c471b");
    S(rK + 72, "28db77f523047d84");
    S(rK + 73, "32caab7b40c72493");
    S(rK + 74, "3c9ebe0a15c9bebc");
    S(rK + 75, "431d67c49c100d4c");
    S(rK + 76, "4cc5d4becb3e42b6");
    S(rK + 77, "597f299cfc657e2a");
    S(rK + 78, "5fcb6fab3ad6faec");
    S(rK + 79, "6c44198c4a475817");
    S(rI5 + 0, "6a09e667f3bcc908");
    S(rI5 + 1, "bb67ae8584caa73b");
    S(rI5 + 2, "3c6ef372fe94f82b");
    S(rI5 + 3, "a54ff53a5f1d36f1");
    S(rI5 + 4, "510e527fade682d1");
    S(rI5 + 5, "9b05688c2b3e6c1f");
    S(rI5 + 6, "1f83d9abfb41bd6b");
    S(rI5 + 7, "5be0cd19137e2179");
    S(rI3 + 0, "cbbb9d5dc1059ed8");
    S(rI3 + 1, "629a292a367cd507");
    S(rI3 + 2, "9159015a3070dd17");
    S(rI3 + 3, "152fecd8f70e5939");
    S(rI3 + 4, "67332667ffc00b31");
    S(rI3 + 5, "8eb44a8768581511");
    S(rI3 + 6, "db0c2e0d64f98fa7");
    S(rI3 + 7, "47b5481dbefa4fa4");
  END Init;

BEGIN
  Init
END Hash5.
