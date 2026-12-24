MODULE Cipher3;  (* CIFRU 2 (1 Dec 2026): Cifru 1 without RECORDs, for OLL on the phone.
     In Ozana 6 the own HTTPS said "no free connection" on the phone, while the same code works under oberonc. The
     one thing in it that Pion's working OLL code never uses is RECORD (and arrays of records, and whole-array copies).
     So Cifru 2 keeps everything in plain arrays of INTEGER and CHAR, the way Pic6 and Nora do:
       - a 32-bit word is a "register" r: RH[r] * 65536 + RL[r] (two halves of 16 bits);
       - a SHA-256 state is a "context" number 0 .. NCTX - 1, its state in global arrays (Ctx* for the users);
       - a number mod 2^255 - 19 is ARRAY 32 OF INTEGER, copied with loops.
     Same arithmetic as Cifru 1 (no number past 2^31, no SYSTEM, + - * DIV MOD on numbers >= 0, tables for XOR / AND).
     SelfTest checks the published test vectors at run time, so the phone can say if something is wrong here.
   CIFRU 1 (1 Dec 2026): SHA-256, HMAC, HKDF, ChaCha20, Poly1305, ChaCha20-Poly1305, X25519. Step 2 of Ozana's own
     HTTPS.  Pion & Claude, 1.12.2026 *)

  CONST
    B16 = 65536;
    NCTX* = 10;   (* SHA-256 contexts: 0 .. 5 are used here inside; 6 .. 9 are for the users (Tls2 takes 9) *)
    cTmp = 0; cHi = 1; cHo = 2; cHo2 = 3; cHash = 4; cTmp2 = 5;
    rW = 0; rA = 64; rT = 72; rK = 80; rH0 = 144; rCs = 160; rCx = 176; NREG = 192;   (* the registers *)

  VAR
    xt, at: ARRAY 65536 OF CHAR;   (* XOR and AND of two bytes: [a * 256 + b] *)
    P2: ARRAY 17 OF INTEGER;
    RH, RL: ARRAY NREG OF INTEGER;
    SH, SL: ARRAY NCTX * 8 OF INTEGER;   (* the SHA-256 states *)
    SB: ARRAY NCTX * 64 OF INTEGER;   (* the bytes waiting for a block *)
    SN, ST: ARRAY NCTX OF INTEGER;   (* how many waiting; bytes in all *)
    fe1, fe2: ARRAY 63 OF INTEGER;

  (* ---------- bytes and words ---------- *)

  PROCEDURE X8*(a, b: INTEGER): INTEGER;   (* a XOR b, for 0 .. 255 *)
  BEGIN RETURN ORD(xt[a * 256 + b]) MOD 256
  END X8;

  PROCEDURE X16(a, b: INTEGER): INTEGER;
  BEGIN RETURN ORD(xt[(a DIV 256) * 256 + b DIV 256]) MOD 256 * 256 + ORD(xt[(a MOD 256) * 256 + b MOD 256]) MOD 256
  END X16;

  PROCEDURE A16(a, b: INTEGER): INTEGER;
  BEGIN RETURN ORD(at[(a DIV 256) * 256 + b DIV 256]) MOD 256 * 256 + ORD(at[(a MOD 256) * 256 + b MOD 256]) MOD 256
  END A16;

  PROCEDURE Set(r: INTEGER; hex: ARRAY OF CHAR);   (* register r := the 8 hex digits *)
    VAR i, d, v: INTEGER;
  BEGIN
    v := 0; RH[r] := 0;
    FOR i := 0 TO 7 DO
      IF hex[i] <= "9" THEN d := ORD(hex[i]) - ORD("0") ELSE d := ORD(hex[i]) - ORD("a") + 10 END;
      v := v * 16 + d; IF i = 3 THEN RH[r] := v; v := 0 END
    END;
    RL[r] := v
  END Set;

  PROCEDURE Add(r, a, b: INTEGER);   (* r may be a or b *)
    VAR l, h: INTEGER;
  BEGIN l := RL[a] + RL[b]; h := RH[a] + RH[b] + l DIV B16; RH[r] := h MOD B16; RL[r] := l MOD B16
  END Add;

  PROCEDURE Xor(r, a, b: INTEGER);
    VAR l, h: INTEGER;
  BEGIN h := X16(RH[a], RH[b]); l := X16(RL[a], RL[b]); RH[r] := h; RL[r] := l
  END Xor;

  PROCEDURE Rotl(r, a, n: INTEGER);   (* rotate left by n, 0 <= n < 32 *)
    VAR h, l, h2, l2: INTEGER;
  BEGIN
    IF n >= 16 THEN h := RL[a]; l := RH[a]; n := n - 16 ELSE h := RH[a]; l := RL[a] END;
    IF n = 0 THEN h2 := h; l2 := l
    ELSE h2 := (h * P2[n]) MOD B16 + l DIV P2[16 - n]; l2 := (l * P2[n]) MOD B16 + h DIV P2[16 - n]
    END;
    RH[r] := h2; RL[r] := l2
  END Rotl;

  PROCEDURE Rotr(r, a, n: INTEGER);
  BEGIN Rotl(r, a, (32 - n) MOD 32)
  END Rotr;

  PROCEDURE Shr(r, a, n: INTEGER);   (* shift right by n, 0 < n < 32 *)
    VAR h, l: INTEGER;
  BEGIN
    IF n >= 16 THEN l := RH[a] DIV P2[n - 16]; h := 0
    ELSE l := RL[a] DIV P2[n] + (RH[a] MOD P2[n]) * P2[16 - n]; h := RH[a] DIV P2[n]
    END;
    RH[r] := h; RL[r] := l
  END Shr;

  PROCEDURE Mov(r, a: INTEGER);
  BEGIN RH[r] := RH[a]; RL[r] := RL[a]
  END Mov;

  (* ---------- SHA-256, in contexts ---------- *)

  PROCEDURE ShaInit*(c: INTEGER);
    VAR i: INTEGER;
  BEGIN FOR i := 0 TO 7 DO SH[c * 8 + i] := RH[rH0 + i]; SL[c * 8 + i] := RL[rH0 + i] END; SN[c] := 0; ST[c] := 0
  END ShaInit;

  PROCEDURE ShaCopy*(dst, src: INTEGER);   (* context dst := context src *)
    VAR i: INTEGER;
  BEGIN
    FOR i := 0 TO 7 DO SH[dst * 8 + i] := SH[src * 8 + i]; SL[dst * 8 + i] := SL[src * 8 + i] END;
    FOR i := 0 TO 63 DO SB[dst * 64 + i] := SB[src * 64 + i] END;
    SN[dst] := SN[src]; ST[dst] := ST[src]
  END ShaCopy;

  PROCEDURE ShaBlock(c: INTEGER);
    VAR i, x, y, z, t1, t2, ch: INTEGER;
  BEGIN
    x := rT; y := rT + 1; z := rT + 2; t1 := rT + 3; t2 := rT + 4; ch := rT + 5;
    FOR i := 0 TO 15 DO
      RH[rW + i] := SB[c * 64 + 4 * i] * 256 + SB[c * 64 + 4 * i + 1]; RL[rW + i] := SB[c * 64 + 4 * i + 2] * 256 + SB[c * 64 + 4 * i + 3]
    END;
    FOR i := 16 TO 63 DO
      Rotr(x, rW + i - 15, 7); Rotr(y, rW + i - 15, 18); Xor(x, x, y); Shr(y, rW + i - 15, 3); Xor(t1, x, y);   (* s0 *)
      Rotr(x, rW + i - 2, 17); Rotr(y, rW + i - 2, 19); Xor(x, x, y); Shr(y, rW + i - 2, 10); Xor(t2, x, y);   (* s1 *)
      Add(x, rW + i - 16, t1); Add(x, x, rW + i - 7); Add(rW + i, x, t2)
    END;
    FOR i := 0 TO 7 DO RH[rA + i] := SH[c * 8 + i]; RL[rA + i] := SL[c * 8 + i] END;   (* a .. h = rA + 0 .. 7 *)
    FOR i := 0 TO 63 DO
      Rotr(x, rA + 4, 6); Rotr(y, rA + 4, 11); Xor(x, x, y); Rotr(y, rA + 4, 25); Xor(z, x, y);   (* S1 *)
      RH[ch] := X16(A16(RH[rA + 4], RH[rA + 5]), A16(65535 - RH[rA + 4], RH[rA + 6]));   (* ch *)
      RL[ch] := X16(A16(RL[rA + 4], RL[rA + 5]), A16(65535 - RL[rA + 4], RL[rA + 6]));
      Add(t1, rA + 7, z); Add(t1, t1, ch); Add(t1, t1, rK + i); Add(t1, t1, rW + i);
      Rotr(x, rA, 2); Rotr(y, rA, 13); Xor(x, x, y); Rotr(y, rA, 22); Xor(z, x, y);   (* S0 *)
      RH[ch] := X16(X16(A16(RH[rA], RH[rA + 1]), A16(RH[rA], RH[rA + 2])), A16(RH[rA + 1], RH[rA + 2]));   (* maj *)
      RL[ch] := X16(X16(A16(RL[rA], RL[rA + 1]), A16(RL[rA], RL[rA + 2])), A16(RL[rA + 1], RL[rA + 2]));
      Add(t2, z, ch);
      Mov(rA + 7, rA + 6); Mov(rA + 6, rA + 5); Mov(rA + 5, rA + 4); Add(rA + 4, rA + 3, t1);
      Mov(rA + 3, rA + 2); Mov(rA + 2, rA + 1); Mov(rA + 1, rA); Add(rA, t1, t2)
    END;
    FOR i := 0 TO 7 DO
      RH[x] := SH[c * 8 + i]; RL[x] := SL[c * 8 + i]; Add(x, x, rA + i); SH[c * 8 + i] := RH[x]; SL[c * 8 + i] := RL[x]
    END;
    SN[c] := 0
  END ShaBlock;

  PROCEDURE ShaByte*(c, b: INTEGER);
  BEGIN SB[c * 64 + SN[c]] := b MOD 256; INC(SN[c]); INC(ST[c]); IF SN[c] = 64 THEN ShaBlock(c) END
  END ShaByte;

  PROCEDURE ShaData*(c: INTEGER; d: ARRAY OF CHAR; off, n: INTEGER);   (* the bytes d[off .. off + n - 1] *)
    VAR i: INTEGER;
  BEGIN FOR i := off TO off + n - 1 DO ShaByte(c, ORD(d[i]) MOD 256) END
  END ShaData;

  PROCEDURE ShaDone*(c: INTEGER; VAR out: ARRAY OF CHAR; off: INTEGER);   (* 32 bytes into out[off ..]; c stays as it was *)
    VAR i, n, k, t: INTEGER; len: ARRAY 8 OF INTEGER;
  BEGIN
    t := cTmp; IF c = cTmp THEN t := cTmp2 END;
    ShaCopy(t, c);
    n := ST[t]; FOR i := 7 TO 0 BY -1 DO len[i] := n MOD 256; n := n DIV 256 END;   (* bytes, big end first *)
    k := 0; FOR i := 7 TO 0 BY -1 DO n := len[i] * 8 + k; len[i] := n MOD 256; k := n DIV 256 END;   (* bits *)
    SB[t * 64 + SN[t]] := 128; INC(SN[t]); IF SN[t] = 64 THEN ShaBlock(t) END;
    WHILE SN[t] # 56 DO SB[t * 64 + SN[t]] := 0; INC(SN[t]); IF SN[t] = 64 THEN ShaBlock(t) END END;
    FOR i := 0 TO 7 DO SB[t * 64 + 56 + i] := len[i] END; ShaBlock(t);
    FOR i := 0 TO 7 DO
      out[off + 4 * i] := CHR(SH[t * 8 + i] DIV 256); out[off + 4 * i + 1] := CHR(SH[t * 8 + i] MOD 256);
      out[off + 4 * i + 2] := CHR(SL[t * 8 + i] DIV 256); out[off + 4 * i + 3] := CHR(SL[t * 8 + i] MOD 256)
    END
  END ShaDone;

  PROCEDURE Hash*(d: ARRAY OF CHAR; off, n: INTEGER; VAR out: ARRAY OF CHAR; oo: INTEGER);   (* SHA-256 at once *)
  BEGIN ShaInit(cHash); ShaData(cHash, d, off, n); ShaDone(cHash, out, oo)
  END Hash;

  (* ---------- HMAC-SHA256 and HKDF ---------- *)

  PROCEDURE HmacStart(inner, outer: INTEGER; key: ARRAY OF CHAR; ko, kn: INTEGER);
    VAR k: ARRAY 64 OF CHAR; i: INTEGER;
  BEGIN
    FOR i := 0 TO 63 DO k[i] := 0X END;
    IF kn > 64 THEN Hash(key, ko, kn, k, 0) ELSE FOR i := 0 TO kn - 1 DO k[i] := key[ko + i] END END;
    ShaInit(inner); ShaInit(outer);
    FOR i := 0 TO 63 DO ShaByte(inner, X8(ORD(k[i]) MOD 256, 36H)); ShaByte(outer, X8(ORD(k[i]) MOD 256, 5CH)) END
  END HmacStart;

  PROCEDURE HmacDone(inner, outer: INTEGER; VAR out: ARRAY OF CHAR; off: INTEGER);   (* outer is used up *)
    VAR t: ARRAY 32 OF CHAR;
  BEGIN ShaDone(inner, t, 0); ShaData(outer, t, 0, 32); ShaDone(outer, out, off)
  END HmacDone;

  PROCEDURE Hmac*(key: ARRAY OF CHAR; ko, kn: INTEGER; msg: ARRAY OF CHAR; mo, mn: INTEGER; VAR out: ARRAY OF CHAR; oo: INTEGER);
  BEGIN HmacStart(cHi, cHo, key, ko, kn); ShaData(cHi, msg, mo, mn); HmacDone(cHi, cHo, out, oo)
  END Hmac;

  PROCEDURE HkdfExtract*(salt: ARRAY OF CHAR; so, sn: INTEGER; ikm: ARRAY OF CHAR; io, inn: INTEGER; VAR prk: ARRAY OF CHAR);
    VAR t: ARRAY 32 OF CHAR; i: INTEGER;
  BEGIN Hmac(salt, so, sn, ikm, io, inn, t, 0); FOR i := 0 TO 31 DO prk[i] := t[i] END
  END HkdfExtract;

  PROCEDURE HkdfExpand*(prk: ARRAY OF CHAR; info: ARRAY OF CHAR; io, inn: INTEGER; VAR out: ARRAY OF CHAR; n: INTEGER);
    VAR t, key: ARRAY 32 OF CHAR; c, k, got: INTEGER;   (* out[0 .. n - 1], n <= 255 * 32; out may be prk *)
  BEGIN
    FOR k := 0 TO 31 DO key[k] := prk[k] END;
    got := 0; c := 1;
    WHILE got < n DO
      HmacStart(cHi, cHo2, key, 0, 32);
      IF c > 1 THEN ShaData(cHi, t, 0, 32) END;
      ShaData(cHi, info, io, inn); ShaByte(cHi, c); HmacDone(cHi, cHo2, t, 0);
      k := 0; WHILE (k < 32) & (got < n) DO out[got] := t[k]; INC(got); INC(k) END;
      INC(c)
    END
  END HkdfExpand;

  (* ---------- ChaCha20 ---------- *)

  PROCEDURE Le32(r: INTEGER; d: ARRAY OF CHAR; o: INTEGER);   (* 4 bytes, little end first *)
  BEGIN
    RL[r] := ORD(d[o]) MOD 256 + (ORD(d[o + 1]) MOD 256) * 256; RH[r] := ORD(d[o + 2]) MOD 256 + (ORD(d[o + 3]) MOD 256) * 256
  END Le32;

  PROCEDURE QR(a, b, c, d: INTEGER);
  BEGIN
    a := rCx + a; b := rCx + b; c := rCx + c; d := rCx + d;
    Add(a, a, b); Xor(d, d, a); Rotl(d, d, 16);
    Add(c, c, d); Xor(b, b, c); Rotl(b, b, 12);
    Add(a, a, b); Xor(d, d, a); Rotl(d, d, 8);
    Add(c, c, d); Xor(b, b, c); Rotl(b, b, 7)
  END QR;

  PROCEDURE ChaBlock*(key: ARRAY OF CHAR; counter: INTEGER; nonce: ARRAY OF CHAR; VAR out: ARRAY OF CHAR);
    VAR i, r: INTEGER;   (* 64 bytes of key stream: key 32 bytes, nonce 12 bytes, counter >= 0 *)
  BEGIN
    Set(rCs, "61707865"); Set(rCs + 1, "3320646e"); Set(rCs + 2, "79622d32"); Set(rCs + 3, "6b206574");
    FOR i := 0 TO 7 DO Le32(rCs + 4 + i, key, 4 * i) END;
    RH[rCs + 12] := counter DIV B16; RL[rCs + 12] := counter MOD B16;
    FOR i := 0 TO 2 DO Le32(rCs + 13 + i, nonce, 4 * i) END;
    FOR i := 0 TO 15 DO Mov(rCx + i, rCs + i) END;
    FOR i := 1 TO 10 DO
      QR(0, 4, 8, 12); QR(1, 5, 9, 13); QR(2, 6, 10, 14); QR(3, 7, 11, 15);
      QR(0, 5, 10, 15); QR(1, 6, 11, 12); QR(2, 7, 8, 13); QR(3, 4, 9, 14)
    END;
    FOR i := 0 TO 15 DO
      r := rCx + i; Add(r, r, rCs + i);
      out[4 * i] := CHR(RL[r] MOD 256); out[4 * i + 1] := CHR(RL[r] DIV 256);
      out[4 * i + 2] := CHR(RH[r] MOD 256); out[4 * i + 3] := CHR(RH[r] DIV 256)
    END
  END ChaBlock;

  PROCEDURE ChaXor*(key: ARRAY OF CHAR; counter: INTEGER; nonce: ARRAY OF CHAR; VAR d: ARRAY OF CHAR; off, n: INTEGER);
    VAR ks: ARRAY 64 OF CHAR; i, k: INTEGER;   (* d[off .. off + n - 1] XOR the key stream from block counter *)
  BEGIN
    i := 0;
    WHILE i < n DO
      ChaBlock(key, counter, nonce, ks); INC(counter); k := 0;
      WHILE (k < 64) & (i < n) DO
        d[off + i] := CHR(X8(ORD(d[off + i]) MOD 256, ORD(ks[k]) MOD 256)); INC(i); INC(k)
      END
    END
  END ChaXor;

  (* ---------- Poly1305 (numbers in limbs of 8 bits) ---------- *)

  PROCEDURE PolyMulR(VAR h: ARRAY OF INTEGER; r: ARRAY OF INTEGER);   (* h := h * r mod 2^130 - 5 (h: 17 limbs) *)
    VAR t: ARRAY 34 OF INTEGER; hi: ARRAY 18 OF INTEGER; i, j, c: INTEGER; more: BOOLEAN;
  BEGIN
    FOR i := 0 TO 33 DO t[i] := 0 END;
    FOR i := 0 TO 16 DO FOR j := 0 TO 15 DO t[i + j] := t[i + j] + h[i] * r[j] END END;
    c := 0; FOR i := 0 TO 33 DO c := c + t[i]; t[i] := c MOD 256; c := c DIV 256 END;
    more := TRUE;
    WHILE more DO   (* t = low + 2^130 * high  ->  low + 5 * high *)
      more := FALSE;
      FOR j := 0 TO 16 DO hi[j] := t[16 + j] DIV 4 + (t[17 + j] MOD 4) * 64 END;
      t[16] := t[16] MOD 4; FOR j := 17 TO 33 DO t[j] := 0 END;
      c := 0;
      FOR j := 0 TO 33 DO
        IF j <= 16 THEN c := c + t[j] + 5 * hi[j] ELSE c := c + t[j] END;
        t[j] := c MOD 256; c := c DIV 256
      END;
      IF t[16] >= 4 THEN more := TRUE END;
      FOR j := 17 TO 33 DO IF t[j] # 0 THEN more := TRUE END END
    END;
    FOR i := 0 TO 16 DO h[i] := t[i] END
  END PolyMulR;

  PROCEDURE PolyBlock(VAR h: ARRAY OF INTEGER; r: ARRAY OF INTEGER; m: ARRAY OF CHAR; o, n: INTEGER);
    VAR i, c, v: INTEGER;   (* h := (h + block + 2^(8n)) * r, a block of n <= 16 bytes *)
  BEGIN
    c := 0;
    FOR i := 0 TO 16 DO
      IF i < n THEN v := ORD(m[o + i]) MOD 256 ELSIF i = n THEN v := 1 ELSE v := 0 END;
      c := c + h[i] + v; h[i] := c MOD 256; c := c DIV 256
    END;
    h[16] := h[16] + c * 256;
    PolyMulR(h, r)
  END PolyBlock;

  PROCEDURE PolyStart(VAR h, r, s: ARRAY OF INTEGER; key: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN
    FOR i := 0 TO 15 DO r[i] := ORD(key[i]) MOD 256; s[i] := ORD(key[16 + i]) MOD 256 END;
    r[3] := r[3] MOD 16; r[7] := r[7] MOD 16; r[11] := r[11] MOD 16; r[15] := r[15] MOD 16;   (* clamp *)
    r[4] := r[4] DIV 4 * 4; r[8] := r[8] DIV 4 * 4; r[12] := r[12] DIV 4 * 4;
    FOR i := 0 TO 16 DO h[i] := 0 END
  END PolyStart;

  PROCEDURE PolyEnd(VAR h: ARRAY OF INTEGER; s: ARRAY OF INTEGER; VAR tag: ARRAY OF CHAR; to: INTEGER);
    VAR g: ARRAY 17 OF INTEGER; i, c: INTEGER;
  BEGIN
    c := 5; FOR i := 0 TO 16 DO c := c + h[i]; g[i] := c MOD 256; c := c DIV 256 END;   (* g = h + 5 *)
    IF g[16] >= 4 THEN FOR i := 0 TO 15 DO h[i] := g[i] END END;   (* h >= p: h - p = g - 2^130 *)
    c := 0; FOR i := 0 TO 15 DO c := c + h[i] + s[i]; tag[to + i] := CHR(c MOD 256); c := c DIV 256 END
  END PolyEnd;

  PROCEDURE Poly1305*(key: ARRAY OF CHAR; m: ARRAY OF CHAR; o, n: INTEGER; VAR tag: ARRAY OF CHAR; to: INTEGER);
    VAR h: ARRAY 17 OF INTEGER; r, s: ARRAY 16 OF INTEGER; i, k: INTEGER;
  BEGIN
    PolyStart(h, r, s, key); i := 0;
    WHILE i < n DO IF n - i >= 16 THEN k := 16 ELSE k := n - i END; PolyBlock(h, r, m, o + i, k); i := i + k END;
    PolyEnd(h, s, tag, to)
  END Poly1305;

  (* ---------- ChaCha20-Poly1305 (RFC 8439, 2.8) ---------- *)

  PROCEDURE PolyPadded(VAR h: ARRAY OF INTEGER; r: ARRAY OF INTEGER; m: ARRAY OF CHAR; o, n: INTEGER);
    VAR z: ARRAY 16 OF CHAR; i, k: INTEGER;   (* the bytes, then zeros up to a multiple of 16 *)
  BEGIN
    i := 0;
    WHILE i < n DO
      IF n - i >= 16 THEN PolyBlock(h, r, m, o + i, 16); i := i + 16
      ELSE
        FOR k := 0 TO 15 DO IF k < n - i THEN z[k] := m[o + i + k] ELSE z[k] := 0X END END;
        PolyBlock(h, r, z, 0, 16); i := n
      END
    END
  END PolyPadded;

  PROCEDURE AeadTag(key, nonce: ARRAY OF CHAR; aad: ARRAY OF CHAR; ao, an: INTEGER; ct: ARRAY OF CHAR; co, cn: INTEGER;
      VAR tag: ARRAY OF CHAR; to: INTEGER);
    VAR pk: ARRAY 64 OF CHAR; lens: ARRAY 16 OF CHAR; h: ARRAY 17 OF INTEGER; r, s: ARRAY 16 OF INTEGER; i, a, c: INTEGER;
  BEGIN
    ChaBlock(key, 0, nonce, pk); PolyStart(h, r, s, pk);
    PolyPadded(h, r, aad, ao, an); PolyPadded(h, r, ct, co, cn);
    a := an; c := cn; FOR i := 0 TO 7 DO lens[i] := CHR(a MOD 256); a := a DIV 256; lens[8 + i] := CHR(c MOD 256); c := c DIV 256 END;
    PolyBlock(h, r, lens, 0, 16); PolyEnd(h, s, tag, to)
  END AeadTag;

  PROCEDURE Seal*(key, nonce: ARRAY OF CHAR; aad: ARRAY OF CHAR; ao, an: INTEGER; VAR d: ARRAY OF CHAR; off, n: INTEGER);
  BEGIN   (* encrypts d[off .. off + n - 1] in place and puts the 16 bytes of the tag right after it *)
    ChaXor(key, 1, nonce, d, off, n); AeadTag(key, nonce, aad, ao, an, d, off, n, d, off + n)
  END Seal;

  PROCEDURE Open*(key, nonce: ARRAY OF CHAR; aad: ARRAY OF CHAR; ao, an: INTEGER; VAR d: ARRAY OF CHAR; off, n: INTEGER): BOOLEAN;
    VAR tag: ARRAY 16 OF CHAR; i, diff: INTEGER;   (* d[off .. off + n - 1] = the encrypted bytes, then 16 of tag *)
  BEGIN
    AeadTag(key, nonce, aad, ao, an, d, off, n, tag, 0);
    diff := 0; FOR i := 0 TO 15 DO diff := diff + X8(ORD(tag[i]) MOD 256, ORD(d[off + n + i]) MOD 256) END;
    IF diff = 0 THEN ChaXor(key, 1, nonce, d, off, n) END
    RETURN diff = 0
  END Open;

  (* ---------- X25519 (RFC 7748); numbers: ARRAY 32 OF INTEGER, limbs of 8 bits ---------- *)

  PROCEDURE FeCarry(VAR a: ARRAY OF INTEGER);   (* limbs back into 0 .. 255 (the same number mod p); 2^256 = 38 mod p *)
    VAR i, c, q: INTEGER;
  BEGIN
    REPEAT
      c := 0;
      FOR i := 0 TO 31 DO
        c := c + a[i];
        IF c >= 0 THEN q := c DIV 256 ELSE q := -((255 - c) DIV 256) END;   (* floor, with DIV only on numbers >= 0 *)
        a[i] := c - q * 256; c := q
      END;
      a[0] := a[0] + 38 * c
    UNTIL c = 0
  END FeCarry;

  PROCEDURE FeCopy(VAR r: ARRAY OF INTEGER; a: ARRAY OF INTEGER);
    VAR i: INTEGER;
  BEGIN FOR i := 0 TO 31 DO r[i] := a[i] END
  END FeCopy;

  PROCEDURE FeAdd(VAR r: ARRAY OF INTEGER; a, b: ARRAY OF INTEGER);
    VAR i: INTEGER;
  BEGIN FOR i := 0 TO 31 DO fe1[i] := a[i] + b[i] END; FeCarry(fe1); FeCopy(r, fe1)
  END FeAdd;

  PROCEDURE FeSub(VAR r: ARRAY OF INTEGER; a, b: ARRAY OF INTEGER);
    VAR i: INTEGER;
  BEGIN FOR i := 0 TO 31 DO fe1[i] := a[i] - b[i] END; FeCarry(fe1); FeCopy(r, fe1)
  END FeSub;

  PROCEDURE FeMul(VAR r: ARRAY OF INTEGER; a, b: ARRAY OF INTEGER);   (* r may be a or b *)
    VAR i, j: INTEGER;
  BEGIN
    FOR i := 0 TO 62 DO fe2[i] := 0 END;
    FOR i := 0 TO 31 DO FOR j := 0 TO 31 DO fe2[i + j] := fe2[i + j] + a[i] * b[j] END END;
    FOR i := 0 TO 30 DO fe2[i] := fe2[i] + 38 * fe2[i + 32] END;
    FOR i := 0 TO 31 DO fe1[i] := fe2[i] END; FeCarry(fe1); FeCopy(r, fe1)
  END FeMul;

  PROCEDURE FeSmall(VAR r: ARRAY OF INTEGER; a: ARRAY OF INTEGER; k: INTEGER);   (* r := a * k, k < 2^16 *)
    VAR i: INTEGER;
  BEGIN FOR i := 0 TO 31 DO fe1[i] := a[i] * k END; FeCarry(fe1); FeCopy(r, fe1)
  END FeSmall;

  PROCEDURE FeInv(VAR r: ARRAY OF INTEGER; a: ARRAY OF INTEGER);   (* a^(p - 2) *)
    VAR c, a0: ARRAY 32 OF INTEGER; i: INTEGER;
  BEGIN
    FeCopy(a0, a); FeCopy(c, a);
    FOR i := 253 TO 0 BY -1 DO FeMul(c, c, c); IF (i # 2) & (i # 4) THEN FeMul(c, c, a0) END END;
    FeCopy(r, c)
  END FeInv;

  PROCEDURE FePack(a0: ARRAY OF INTEGER; VAR out: ARRAY OF CHAR; oo: INTEGER);   (* the one number < p, 32 bytes *)
    VAR a, m: ARRAY 32 OF INTEGER; i, k, c, top: INTEGER;
  BEGIN
    FeCopy(a, a0); FeCarry(a);
    FOR k := 1 TO 2 DO   (* subtract p = 2^255 - 19 while a >= p *)
      c := 19;
      FOR i := 0 TO 31 DO c := c + a[i]; m[i] := c MOD 256; c := c DIV 256 END;   (* m = a + 19 *)
      top := m[31] + 256 * c;
      IF top >= 128 THEN m[31] := top - 128; FeCopy(a, m) END   (* a + 19 >= 2^255: a - p = a + 19 - 2^255 *)
    END;
    FOR i := 0 TO 31 DO out[oo + i] := CHR(a[i]) END
  END FePack;

  PROCEDURE CSwap(VAR p, q: ARRAY OF INTEGER; doit: INTEGER);   (* not in constant time: Ozana is a client, the key is fresh *)
    VAR i, w: INTEGER;
  BEGIN IF doit = 1 THEN FOR i := 0 TO 31 DO w := p[i]; p[i] := q[i]; q[i] := w END END
  END CSwap;

  PROCEDURE X25519*(scalar: ARRAY OF CHAR; u: ARRAY OF CHAR; VAR out: ARRAY OF CHAR);   (* 32 bytes each *)
    VAR k: ARRAY 32 OF INTEGER; x1, x2, z2, x3, z3, a, aa, b, bb, e, c, d, da, cb, t: ARRAY 32 OF INTEGER;
      i, bit, swap, s: INTEGER;
  BEGIN
    FOR i := 0 TO 31 DO k[i] := ORD(scalar[i]) MOD 256; x1[i] := ORD(u[i]) MOD 256 END;
    k[0] := k[0] DIV 8 * 8; k[31] := k[31] MOD 128; IF k[31] < 64 THEN k[31] := k[31] + 64 END;   (* clamp *)
    x1[31] := x1[31] MOD 128;   (* the top bit of u is ignored *)
    FOR i := 0 TO 31 DO x2[i] := 0; z2[i] := 0; z3[i] := 0; x3[i] := x1[i] END; x2[0] := 1; z3[0] := 1;
    swap := 0;
    FOR i := 254 TO 0 BY -1 DO
      bit := k[i DIV 8] DIV P2[i MOD 8] MOD 2;
      s := (swap + bit) MOD 2; CSwap(x2, x3, s); CSwap(z2, z3, s); swap := bit;
      FeAdd(a, x2, z2); FeMul(aa, a, a); FeSub(b, x2, z2); FeMul(bb, b, b); FeSub(e, aa, bb);
      FeAdd(c, x3, z3); FeSub(d, x3, z3); FeMul(da, d, a); FeMul(cb, c, b);
      FeAdd(t, da, cb); FeMul(x3, t, t);
      FeSub(t, da, cb); FeMul(t, t, t); FeMul(z3, x1, t);
      FeMul(x2, aa, bb);
      FeSmall(t, e, 121665); FeAdd(t, aa, t); FeMul(z2, e, t)
    END;
    CSwap(x2, x3, swap); CSwap(z2, z3, swap);
    FeInv(t, z2); FeMul(t, x2, t); FePack(t, out, 0)
  END X25519;

  PROCEDURE X25519Base*(scalar: ARRAY OF CHAR; VAR out: ARRAY OF CHAR);   (* the public key of a secret one *)
    VAR nine: ARRAY 32 OF CHAR; i: INTEGER;
  BEGIN FOR i := 0 TO 31 DO nine[i] := 0X END; nine[0] := 9X; X25519(scalar, nine, out)
  END X25519Base;

  (* ---------- the self-test: the published vectors, on the phone itself ---------- *)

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

  PROCEDURE FromHex(h: ARRAY OF CHAR; VAR o: ARRAY OF CHAR);
    VAR i, d1, d2: INTEGER;
  BEGIN
    i := 0;
    WHILE h[2 * i] # 0X DO
      IF h[2 * i] <= "9" THEN d1 := ORD(h[2 * i]) - ORD("0") ELSE d1 := ORD(h[2 * i]) - ORD("a") + 10 END;
      IF h[2 * i + 1] <= "9" THEN d2 := ORD(h[2 * i + 1]) - ORD("0") ELSE d2 := ORD(h[2 * i + 1]) - ORD("a") + 10 END;
      o[i] := CHR(d1 * 16 + d2); INC(i)
    END
  END FromHex;

  PROCEDURE SelfTest*(): INTEGER;   (* 0 = all right; else the number of the first test that went wrong *)
    VAR a, b, c: ARRAY 80 OF CHAR; r: INTEGER;
  BEGIN
    r := 0;
    a[0] := "a"; a[1] := "b"; a[2] := "c"; Hash(a, 0, 3, b, 0);
    IF ~HexIs(b, 32, "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad") THEN r := 1 END;
    IF r = 0 THEN
      a[0] := "J"; a[1] := "e"; a[2] := "f"; a[3] := "e"; FromHex("7768617420646f2079612077616e7420666f72206e6f7468696e673f", b);
      Hmac(a, 0, 4, b, 0, 28, c, 0);
      IF ~HexIs(c, 32, "5bdcc146bf60754e6a042426089575c75a003f089d2739839dec58b964ec3843") THEN r := 2 END
    END;
    IF r = 0 THEN
      FromHex("000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f", a); FromHex("000000090000004a00000000", b);
      ChaBlock(a, 1, b, c);
      IF ~HexIs(c, 32, "10f1e7e4d13b5915500fdd1fa32071c4c7d1f4c733c068030422aa9ac3d46c4e") THEN r := 3 END
    END;
    IF r = 0 THEN
      FromHex("85d6be7857556d337f4452fe42d506a80103808afb0db2fd4abff6af4149f51b", a);
      FromHex("43727970746f6772617068696320466f72756d2052657365617263682047726f7570", b);
      Poly1305(a, b, 0, 34, c, 0);
      IF ~HexIs(c, 16, "a8061dc1305136c6c22b8baf0c0127a9") THEN r := 4 END
    END;
    IF r = 0 THEN
      FromHex("a546e36bf0527c9d3b16154b82465edd62144c0ac1fc5a18506a2244ba449ac4", a);
      FromHex("e6db6867583030db3594c1a424b15f7c726624ec26b3353b10a903a6d0ab1c4c", b);
      X25519(a, b, c);
      IF ~HexIs(c, 32, "c3da55379de9c6908e94ea4df28d084f32eccf03491c71f754b4075577a28552") THEN r := 5 END
    END
    RETURN r
  END SelfTest;

  (* ---------- start ---------- *)

  PROCEDURE Tables;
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
    END
  END Tables;

  PROCEDURE Constants;
  BEGIN
    Set(rH0, "6a09e667"); Set(rH0 + 1, "bb67ae85"); Set(rH0 + 2, "3c6ef372"); Set(rH0 + 3, "a54ff53a");
    Set(rH0 + 4, "510e527f"); Set(rH0 + 5, "9b05688c"); Set(rH0 + 6, "1f83d9ab"); Set(rH0 + 7, "5be0cd19");
    Set(rK, "428a2f98"); Set(rK + 1, "71374491"); Set(rK + 2, "b5c0fbcf"); Set(rK + 3, "e9b5dba5");
    Set(rK + 4, "3956c25b"); Set(rK + 5, "59f111f1"); Set(rK + 6, "923f82a4"); Set(rK + 7, "ab1c5ed5");
    Set(rK + 8, "d807aa98"); Set(rK + 9, "12835b01"); Set(rK + 10, "243185be"); Set(rK + 11, "550c7dc3");
    Set(rK + 12, "72be5d74"); Set(rK + 13, "80deb1fe"); Set(rK + 14, "9bdc06a7"); Set(rK + 15, "c19bf174");
    Set(rK + 16, "e49b69c1"); Set(rK + 17, "efbe4786"); Set(rK + 18, "0fc19dc6"); Set(rK + 19, "240ca1cc");
    Set(rK + 20, "2de92c6f"); Set(rK + 21, "4a7484aa"); Set(rK + 22, "5cb0a9dc"); Set(rK + 23, "76f988da");
    Set(rK + 24, "983e5152"); Set(rK + 25, "a831c66d"); Set(rK + 26, "b00327c8"); Set(rK + 27, "bf597fc7");
    Set(rK + 28, "c6e00bf3"); Set(rK + 29, "d5a79147"); Set(rK + 30, "06ca6351"); Set(rK + 31, "14292967");
    Set(rK + 32, "27b70a85"); Set(rK + 33, "2e1b2138"); Set(rK + 34, "4d2c6dfc"); Set(rK + 35, "53380d13");
    Set(rK + 36, "650a7354"); Set(rK + 37, "766a0abb"); Set(rK + 38, "81c2c92e"); Set(rK + 39, "92722c85");
    Set(rK + 40, "a2bfe8a1"); Set(rK + 41, "a81a664b"); Set(rK + 42, "c24b8b70"); Set(rK + 43, "c76c51a3");
    Set(rK + 44, "d192e819"); Set(rK + 45, "d6990624"); Set(rK + 46, "f40e3585"); Set(rK + 47, "106aa070");
    Set(rK + 48, "19a4c116"); Set(rK + 49, "1e376c08"); Set(rK + 50, "2748774c"); Set(rK + 51, "34b0bcb5");
    Set(rK + 52, "391c0cb3"); Set(rK + 53, "4ed8aa4a"); Set(rK + 54, "5b9cca4f"); Set(rK + 55, "682e6ff3");
    Set(rK + 56, "748f82ee"); Set(rK + 57, "78a5636f"); Set(rK + 58, "84c87814"); Set(rK + 59, "8cc70208");
    Set(rK + 60, "90befffa"); Set(rK + 61, "a4506ceb"); Set(rK + 62, "bef9a3f7"); Set(rK + 63, "c67178f2")
  END Constants;

BEGIN
  Tables; Constants
END Cipher3.
