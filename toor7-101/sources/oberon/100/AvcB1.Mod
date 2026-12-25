MODULE AvcB1;  (* AVC BITS 1 (25 Dec 2026, Toor7-100): reading the bits of an H.264 film, for Avc1: numbers of variable length, the arithmetic decoder (CABAC)
     and the coefficients of a block, in both ways (CAVLC, CABAC). Whatever the bytes say, nothing here reads outside its arrays: after the end come zeros.
     Pion & Claude, 25.12.2026 *)

  IMPORT AvcT1;

  CONST
    RB = 3000000;   (* the longest piece (NAL) *)
    NC = 472;

  VAR
    r: ARRAY RB + 16 OF CHAR;   (* the piece, without its 3s *)
    n*: INTEGER;                (* its bytes *)
    p*: INTEGER;                (* where we are, in bits *)
    kind*, refIdc*: INTEGER;    (* nal_unit_type, nal_ref_idc *)
    bad*: BOOLEAN;
    (* the arithmetic decoder *)
    st: ARRAY NC OF CHAR;       (* state * 2 + the likelier bit *)
    nm, nl: ARRAY 128 OF CHAR;  (* the next state, after the likelier / the other bit *)
    lp: ARRAY 256 OF CHAR; rn: ARRAY 256 OF CHAR;
    rg, val, bn, cp: INTEGER;
    ix: ARRAY 64 OF INTEGER;
    so, lo, ao: ARRAY 6 OF INTEGER;
    sMap, lMap: ARRAY 192 OF CHAR;   (* which context a place of the map has: 0 .. 63 plain blocks, 64 .. the DC of the colours, 128 .. 8x8 *)
    (* the codes of variable length: for 16 bits v: v >= 1024 -> a[v DIV 64], otherwise b[v]; len * 256 + ones * 32 + total *)
    ta, tb: ARRAY 4 * 1024 OF INTEGER;
    cd: ARRAY 256 OF INTEGER;             (* the DC of the colours, 8 bits *)
    tz: ARRAY 16 * 512 OF INTEGER;        (* total_zeros, 9 bits: len * 256 + zeros *)
    lev: ARRAY 16 OF INTEGER;

  (* ---------- the piece ---------- *)

  PROCEDURE Load*(b: ARRAY OF CHAR; at, len: INTEGER);   (* a NAL: its head byte, then the rest without the "emulation" 3s *)
    VAR i, e, z, h, c: INTEGER;
  BEGIN
    n := 0; p := 0; bad := FALSE; kind := 0; refIdc := 0;
    IF (len > 0) & (at >= 0) & (at + len <= LEN(b)) THEN
      h := ORD(b[at]); kind := h MOD 32; refIdc := h DIV 32 MOD 4; e := at + len; IF len > RB THEN e := at + RB END;
      i := at + 1; z := 0;
      WHILE i < e DO
        c := ORD(b[i]);
        IF (z >= 2) & (c = 3) THEN z := 0 ELSE r[n] := b[i]; INC(n); IF c = 0 THEN INC(z) ELSE z := 0 END END;
        INC(i)
      END
    END;
    FOR i := 0 TO 15 DO r[n + i] := 0X END
  END Load;

  PROCEDURE Fail*; BEGIN bad := TRUE END Fail;   (* the film says something impossible *)

  PROCEDURE Show(k: INTEGER): INTEGER;   (* the next k bits, 1 .. 25; does not move *)
    VAR q, w: INTEGER;
  BEGIN
    q := p DIV 8; IF q > n THEN q := n + 4 END;
    w := LSL(ORD(r[q]), 24) + ORD(r[q + 1]) * 65536 + ORD(r[q + 2]) * 256 + ORD(r[q + 3]);
    w := LSL(w, p MOD 8)
    RETURN ASR(ASR(w, 2) MOD 40000000H, 30 - k)
  END Show;

  PROCEDURE Bits*(k: INTEGER): INTEGER;   (* 0 .. 32 *)
    VAR v: INTEGER;
  BEGIN
    IF k <= 0 THEN v := 0
    ELSIF k <= 16 THEN v := Show(k); p := p + k
    ELSE v := Show(16); p := p + 16; k := k - 16; IF k > 16 THEN k := 16 END; v := LSL(v, k) + Show(k); p := p + k
    END;
    IF p > n * 8 + 64 THEN p := n * 8 + 64; bad := TRUE END
    RETURN v
  END Bits;

  PROCEDURE Bit*(): BOOLEAN;
  BEGIN RETURN Bits(1) = 1
  END Bit;

  PROCEDURE UE*(): INTEGER;
    VAR z, v: INTEGER;
  BEGIN
    v := Show(16); z := 0;
    IF v = 0 THEN WHILE (z < 32) & (Bits(1) = 0) DO INC(z) END; IF z > 30 THEN bad := TRUE; z := 30 END; v := Bits(z) + LSL(1, z) - 1
    ELSE WHILE v < 8000H DO v := v * 2; INC(z) END; p := p + z + 1; v := Bits(z) + LSL(1, z) - 1
    END
    RETURN v
  END UE;

  PROCEDURE SE*(): INTEGER;
    VAR v: INTEGER;
  BEGIN v := UE(); IF ODD(v) THEN v := (v + 1) DIV 2 ELSE v := -(v DIV 2) END
    RETURN v
  END SE;

  PROCEDURE More*(): BOOLEAN;   (* is there more than the closing 1? *)
    VAR e, k, c: INTEGER;
  BEGIN
    e := n; WHILE (e > 0) & (r[e - 1] = 0X) DO DEC(e) END;
    IF e = 0 THEN k := 0 ELSE c := ORD(r[e - 1]); k := e * 8 - 1; WHILE ~ODD(c) DO c := c DIV 2; DEC(k) END END
    RETURN p < k
  END More;

  PROCEDURE Align*; BEGIN p := (p + 7) DIV 8 * 8 END Align;

  (* ---------- CABAC ---------- *)

  PROCEDURE Begin*(set, qp: INTEGER);   (* set 0: I; 1 .. 3: cabac_init_idc + 1. From the next whole byte *)
    VAR c, m, k, v: INTEGER;
  BEGIN
    IF qp < 0 THEN qp := 0 ELSIF qp > 51 THEN qp := 51 END;
    FOR c := 0 TO NC - 1 DO
      m := ORD(AvcT1.cab[(set * NC + c) * 2]); k := ORD(AvcT1.cab[(set * NC + c) * 2 + 1]);
      IF m > 127 THEN m := m - 256 END; IF k > 127 THEN k := k - 256 END;
      v := ASR(m * qp, 4) + k; IF v < 1 THEN v := 1 ELSIF v > 126 THEN v := 126 END;
      IF v <= 63 THEN st[c] := CHR((63 - v) * 2) ELSE st[c] := CHR((v - 64) * 2 + 1) END
    END
  END Begin;

  PROCEDURE Start*;   (* the arithmetic decoder, from the next whole byte *)
  BEGIN
    cp := (p + 7) DIV 8; IF cp > n THEN cp := n END;
    rg := 510; val := ORD(r[cp]) * 256 + ORD(r[cp + 1]); cp := cp + 2; bn := -8
  END Start;

  PROCEDURE Byte(): INTEGER;
    VAR v: INTEGER;
  BEGIN v := 0; IF cp < n THEN v := ORD(r[cp]) ELSIF cp > n + 64 THEN bad := TRUE; DEC(cp) END; INC(cp)
    RETURN v
  END Byte;

  PROCEDURE Bin*(c: INTEGER): INTEGER;
    VAR s, l, q, b, k: INTEGER;
  BEGIN
    s := ORD(st[c]); l := ORD(lp[(s DIV 2 * 4 + rg DIV 64 MOD 4) MOD 256]); rg := rg - l; q := rg * 128;
    IF val < q THEN
      b := s MOD 2; st[c] := nm[s MOD 128];
      IF q < 32768 THEN rg := rg * 2; val := val * 2; INC(bn); IF bn = 0 THEN bn := -8; val := val + Byte() END END
    ELSE
      b := 1 - s MOD 2; st[c] := nl[s MOD 128]; k := ORD(rn[l]); val := LSL(val - q, k); rg := LSL(l, k); bn := bn + k;
      IF bn >= 0 THEN val := val + LSL(Byte(), bn); bn := bn - 8 END
    END
    RETURN b
  END Bin;

  PROCEDURE Pass*(): INTEGER;   (* a bit without context *)
    VAR b, q: INTEGER;
  BEGIN
    val := val * 2; INC(bn); IF bn >= 0 THEN bn := -8; val := val + Byte() END;
    q := rg * 128; IF val >= q THEN val := val - q; b := 1 ELSE b := 0 END
    RETURN b
  END Pass;

  PROCEDURE Last*(): BOOLEAN;   (* the bit that ends the slice, or begins raw points *)
    VAR q: INTEGER; e: BOOLEAN;
  BEGIN
    rg := rg - 2; q := rg * 128; e := val >= q;
    IF ~e & (q < 32768) THEN rg := rg * 2; val := val * 2; INC(bn); IF bn = 0 THEN bn := -8; val := val + Byte() END END
    RETURN e
  END Last;

  PROCEDURE Raw*;   (* after Last() = TRUE: p at the bytes that follow *)
  BEGIN IF cp > n THEN cp := n; bad := TRUE END; p := cp * 8
  END Raw;

  (* the coefficients of a block; "Bin" and "Pass" are written out here, on copies of rg, val, bn, cp: this is where most of the bits of a film go *)
  PROCEDURE Arith(VAR co: ARRAY OF INTEGER; at: INTEGER; zz: ARRAY OF INTEGER; zat: INTEGER; dq: ARRAY OF INTEGER; dat, cat, max: INTEGER): INTEGER;
    VAR i, m, k, s, q, t, b, c, one, big, v, j, e, sh, add, top, so0, lo0, ao0, g, w, f, a, tab: INTEGER;
  BEGIN
    g := rg; w := val; f := bn; a := cp;
    so0 := so[cat]; lo0 := lo[cat]; m := 0; i := 0; e := max - 1; tab := 0; IF cat = 5 THEN tab := 128 ELSIF cat = 3 THEN tab := 64 END;
    WHILE i < e DO
      c := so0 + ORD(sMap[tab + i]);
      s := ORD(st[c]); q := ORD(lp[(s DIV 2 * 4 + g DIV 64 MOD 4) MOD 256]); g := g - q; t := g * 128;
      IF w < t THEN
        b := s MOD 2; st[c] := nm[s MOD 128]; IF t < 32768 THEN g := g * 2; w := w * 2; INC(f); IF f = 0 THEN f := -8; IF a < n THEN w := w + ORD(r[a]) END; INC(a) END END
      ELSE b := 1 - s MOD 2; st[c] := nl[s MOD 128]; k := ORD(rn[q]); w := LSL(w - t, k); g := LSL(q, k); f := f + k; IF f >= 0 THEN IF a < n THEN w := w + LSL(ORD(r[a]), f) END; INC(a); f := f - 8 END
      END;
      IF b = 1 THEN
        ix[m] := i; INC(m); c := lo0 + ORD(lMap[tab + i]);
        s := ORD(st[c]); q := ORD(lp[(s DIV 2 * 4 + g DIV 64 MOD 4) MOD 256]); g := g - q; t := g * 128;
        IF w < t THEN
          b := s MOD 2; st[c] := nm[s MOD 128]; IF t < 32768 THEN g := g * 2; w := w * 2; INC(f); IF f = 0 THEN f := -8; IF a < n THEN w := w + ORD(r[a]) END; INC(a) END END
        ELSE b := 1 - s MOD 2; st[c] := nl[s MOD 128]; k := ORD(rn[q]); w := LSL(w - t, k); g := LSL(q, k); f := f + k; IF f >= 0 THEN IF a < n THEN w := w + LSL(ORD(r[a]), f) END; INC(a); f := f - 8 END
        END;
        IF b = 1 THEN e := -1 END
      END;
      INC(i)
    END;
    IF e >= 0 THEN ix[m] := max - 1; INC(m) END;
    IF cat = 5 THEN sh := 6; add := 32 ELSE sh := 4; add := 8 END;
    ao0 := ao[cat]; one := 1; big := 0; top := 4; IF cat = 3 THEN top := 3 END;
    j := m - 1;
    WHILE j >= 0 DO
      IF big > 0 THEN c := ao0 ELSIF one > 4 THEN c := ao0 + 4 ELSE c := ao0 + one END;
      v := 1;
      s := ORD(st[c]); q := ORD(lp[(s DIV 2 * 4 + g DIV 64 MOD 4) MOD 256]); g := g - q; t := g * 128;
      IF w < t THEN
        b := s MOD 2; st[c] := nm[s MOD 128]; IF t < 32768 THEN g := g * 2; w := w * 2; INC(f); IF f = 0 THEN f := -8; IF a < n THEN w := w + ORD(r[a]) END; INC(a) END END
      ELSE b := 1 - s MOD 2; st[c] := nl[s MOD 128]; k := ORD(rn[q]); w := LSL(w - t, k); g := LSL(q, k); f := f + k; IF f >= 0 THEN IF a < n THEN w := w + LSL(ORD(r[a]), f) END; INC(a); f := f - 8 END
      END;
      IF b = 1 THEN
        c := big; IF c > top THEN c := top END; c := ao0 + 5 + c;
        v := 2;
        WHILE (v < 15) & (b = 1) DO
          s := ORD(st[c]); q := ORD(lp[(s DIV 2 * 4 + g DIV 64 MOD 4) MOD 256]); g := g - q; t := g * 128;
          IF w < t THEN
            b := s MOD 2; st[c] := nm[s MOD 128]; IF t < 32768 THEN g := g * 2; w := w * 2; INC(f); IF f = 0 THEN f := -8; IF a < n THEN w := w + ORD(r[a]) END; INC(a) END END
          ELSE b := 1 - s MOD 2; st[c] := nl[s MOD 128]; k := ORD(rn[q]); w := LSL(w - t, k); g := LSL(q, k); f := f + k; IF f >= 0 THEN IF a < n THEN w := w + LSL(ORD(r[a]), f) END; INC(a); f := f - 8 END
          END;
          IF b = 1 THEN INC(v) END
        END;
        IF v = 15 THEN
          rg := g; val := w; bn := f; cp := a;   (* a very big one: rare *)
          i := 0; WHILE (i < 24) & (Pass() = 1) DO v := v + LSL(1, i); INC(i) END; IF i = 24 THEN bad := TRUE; i := 0 END;
          WHILE i > 0 DO DEC(i); v := v + LSL(Pass(), i) END;
          g := rg; w := val; f := bn; a := cp
        END;
        INC(big)
      ELSE INC(one)
      END;
      w := w * 2; INC(f); IF f >= 0 THEN f := -8; IF a < n THEN w := w + ORD(r[a]) END; INC(a) END;   (* the sign *)
      t := g * 128; IF w >= t THEN w := w - t; v := -v END;
      i := zz[zat + ix[j]]; co[at + i] := ASR(v * dq[dat + i] + add, sh);
      DEC(j)
    END;
    IF a > n + 64 THEN bad := TRUE; a := n + 64 END;
    rg := g; val := w; bn := f; cp := a
    RETURN m
  END Arith;

  (* ---------- CAVLC ---------- *)

  PROCEDURE Codes(VAR co: ARRAY OF INTEGER; at: INTEGER; zz: ARRAY OF INTEGER; zat, step: INTEGER; dq: ARRAY OF INTEGER; dat, cat, max, nC: INTEGER): INTEGER;
    VAR v, total, ones, i, sl, pre, code, sz, zeros, run, pos, m, sh, add, t: INTEGER;
  BEGIN
    v := Show(16);
    IF nC < 0 THEN v := cd[v DIV 256]
    ELSE IF nC < 2 THEN t := 0 ELSIF nC < 4 THEN t := 1024 ELSIF nC < 8 THEN t := 2048 ELSE t := 3072 END;
      IF v >= 1024 THEN v := ta[t + v DIV 64] ELSE v := tb[t + v] END
    END;
    IF v = 0 THEN bad := TRUE; total := 0 ELSE p := p + v DIV 256; total := v MOD 32; ones := v DIV 32 MOD 8 END;
    IF total > max THEN bad := TRUE; total := 0 END;
    IF total > 0 THEN
      FOR i := 0 TO ones - 1 DO IF Bits(1) = 1 THEN lev[i] := -1 ELSE lev[i] := 1 END END;
      IF (total > 10) & (ones < 3) THEN sl := 1 ELSE sl := 0 END;
      FOR i := ones TO total - 1 DO
        v := Show(16); pre := 0;
        IF v = 0 THEN p := p + 16; pre := 16; WHILE (pre < 28) & (Bits(1) = 0) DO INC(pre) END ELSE WHILE v < 8000H DO v := v * 2; INC(pre) END; p := p + pre + 1 END;
        code := pre; IF code > 15 THEN code := 15 END; code := LSL(code, sl);
        IF (pre = 14) & (sl = 0) THEN sz := 4 ELSIF pre >= 15 THEN sz := pre - 3 ELSE sz := sl END;
        IF sz > 0 THEN code := code + Bits(sz) END;
        IF (pre >= 15) & (sl = 0) THEN code := code + 15 END;
        IF pre >= 16 THEN code := code + LSL(1, pre - 3) - 4096 END;
        IF (i = ones) & (ones < 3) THEN code := code + 2 END;
        IF ODD(code) THEN lev[i] := -(code + 1) DIV 2 ELSE lev[i] := (code + 2) DIV 2 END;
        IF sl = 0 THEN sl := 1 END;
        IF (sl < 6) & (ABS(lev[i]) > LSL(3, sl - 1)) THEN INC(sl) END
      END;
      IF total = max THEN zeros := 0
      ELSIF nC < 0 THEN
        zeros := 0; WHILE (zeros < 4 - total) & (Bits(1) = 0) DO INC(zeros) END
      ELSE v := tz[total * 512 + Show(9)]; IF v = 0 THEN bad := TRUE END; p := p + v DIV 256; zeros := v MOD 256
      END;
      IF zeros + total > max THEN bad := TRUE; zeros := max - total END;
      IF cat = 5 THEN sh := 6; add := 32 ELSE sh := 4; add := 8 END;
      pos := zeros + total - 1; i := 0;
      WHILE i < total DO
        m := zz[zat + pos * step]; co[at + m] := ASR(lev[i] * dq[dat + m] + add, sh);
        IF (zeros > 0) & (i < total - 1) THEN
          v := Show(3);
          IF zeros > 6 THEN
            IF v > 0 THEN run := 7 - v; p := p + 3 ELSE run := 7; p := p + 3; WHILE (run < 15) & (Bits(1) = 0) DO INC(run) END END
          ELSIF zeros = 6 THEN
            IF v >= 6 THEN run := 0; p := p + 2
            ELSE p := p + 3; IF v = 0 THEN run := 1 ELSIF v = 1 THEN run := 2 ELSIF v = 3 THEN run := 3 ELSIF v = 2 THEN run := 4 ELSIF v = 5 THEN run := 5 ELSE run := 6 END
            END
          ELSIF zeros = 5 THEN IF v >= 4 THEN run := 3 - v DIV 2; p := p + 2 ELSE run := 5 - v; p := p + 3 END
          ELSIF zeros = 4 THEN IF v >= 2 THEN run := 3 - v DIV 2; p := p + 2 ELSE run := 4 - v; p := p + 3 END
          ELSIF zeros = 3 THEN run := 3 - v DIV 2; p := p + 2
          ELSIF zeros = 2 THEN IF v >= 4 THEN run := 0; INC(p) ELSE run := 2 - v DIV 2; p := p + 2 END
          ELSE run := 1 - v DIV 4; INC(p)
          END;
          IF run > zeros THEN bad := TRUE; run := zeros END;
          zeros := zeros - run; pos := pos - run
        END;
        DEC(pos); INC(i)
      END
    END
    RETURN total
  END Codes;

  (* the coefficients of a block, put in co[at + zz[..]], already multiplied with dq; the answer: how many are not 0.
     cat: 0 DC of 16x16, 1 its AC, 2 4x4, 3 DC of the colours, 4 their AC, 5 8x8. nC: -9 = CABAC, -1 = the DC of the colours in CAVLC *)
  PROCEDURE Block*(VAR co: ARRAY OF INTEGER; at: INTEGER; zz: ARRAY OF INTEGER; zat, step: INTEGER; dq: ARRAY OF INTEGER; dat, cat, max, nC: INTEGER): INTEGER;
    VAR k: INTEGER;
  BEGIN IF nC = -9 THEN k := Arith(co, at, zz, zat, dq, dat, cat, max) ELSE k := Codes(co, at, zz, zat, step, dq, dat, cat, max, nC) END
    RETURN k
  END Block;

  (* ---------- the tables, once ---------- *)

  PROCEDURE L(k, v: INTEGER);   (* the next state after the less likely bit, for state k *)
    VAR m: INTEGER;
  BEGIN
    FOR m := 0 TO 1 DO
      IF k = 0 THEN nl[k * 2 + m] := CHR(v * 2 + 1 - m) ELSE nl[k * 2 + m] := CHR(v * 2 + m) END;
      IF k < 62 THEN nm[k * 2 + m] := CHR((k + 1) * 2 + m) ELSE nm[k * 2 + m] := CHR(k * 2 + m) END
    END
  END L;

  PROCEDURE States;
    VAR s: ARRAY 130 OF CHAR; k: INTEGER;
  BEGIN
    s := "00000102020404050607080909111112131315151616181819192121222223242425262627272829293030303132323333333434353535363636373737383863";
    FOR k := 0 TO 63 DO L(k, (ORD(s[k * 2]) - 48) * 10 + ORD(s[k * 2 + 1]) - 48) END;
    FOR k := 0 TO 255 DO lp[k] := AvcT1.lps[k];
      IF k >= 128 THEN rn[k] := 1X ELSIF k >= 64 THEN rn[k] := 2X ELSIF k >= 32 THEN rn[k] := 3X ELSIF k >= 16 THEN rn[k] := 4X
      ELSIF k >= 8 THEN rn[k] := 5X ELSIF k >= 4 THEN rn[k] := 6X ELSE rn[k] := 7X END
    END
  END States;

  PROCEDURE Token(t: INTEGER);   (* the table t of coeff_token *)
    VAR total, ones, l, c, v, e, w: INTEGER;
  BEGIN
    FOR total := 0 TO 16 DO
      FOR ones := 0 TO 3 DO
        l := ORD(AvcT1.ctl[t * 68 + total * 4 + ones]); c := ORD(AvcT1.ctb[t * 68 + total * 4 + ones]);
        IF l > 0 THEN
          w := l * 256 + ones * 32 + total; v := LSL(c, 16 - l); e := v + LSL(1, 16 - l);
          WHILE v < e DO IF v >= 1024 THEN ta[t * 1024 + v DIV 64] := w; v := (v DIV 64 + 1) * 64 ELSE tb[t * 1024 + v] := w; INC(v) END END
        END
      END
    END
  END Token;

  PROCEDURE Tables;
    VAR t, total, ones, l, v, e: INTEGER;
  BEGIN
    FOR t := 0 TO 4095 DO ta[t] := 0; tb[t] := 0 END;
    FOR t := 0 TO 3 DO Token(t) END;
    FOR v := 0 TO 255 DO cd[v] := 0 END; FOR v := 0 TO 8191 DO tz[v] := 0 END;
    FOR total := 0 TO 4 DO FOR ones := 0 TO 3 DO
      l := ORD(AvcT1.cdl[total * 4 + ones]);
      IF l > 0 THEN v := LSL(ORD(AvcT1.cdb[total * 4 + ones]), 8 - l); e := v + LSL(1, 8 - l); WHILE v < e DO cd[v] := l * 256 + ones * 32 + total; INC(v) END END
    END END;
    FOR total := 1 TO 15 DO FOR ones := 0 TO 15 DO
      l := ORD(AvcT1.tzl[(total - 1) * 16 + ones]);
      IF l > 0 THEN v := LSL(ORD(AvcT1.tzb[(total - 1) * 16 + ones]), 9 - l); e := v + LSL(1, 9 - l); WHILE v < e DO tz[total * 512 + v] := l * 256 + ones; INC(v) END END
    END END
  END Tables;

BEGIN
  n := 0; p := 0; bad := FALSE; rg := 510; val := 0; bn := -8; cp := 0; States; Tables;
  FOR p := 0 TO 63 DO sMap[p] := CHR(p); lMap[p] := CHR(p); sMap[64 + p] := 2X; IF p < 2 THEN sMap[64 + p] := CHR(p) END; lMap[64 + p] := sMap[64 + p];
    IF p < 63 THEN sMap[128 + p] := AvcT1.sig[p]; lMap[128 + p] := AvcT1.las[p] ELSE sMap[191] := 0X; lMap[191] := 0X END END; p := 0;
  so[0] := 105; so[1] := 120; so[2] := 134; so[3] := 149; so[4] := 152; so[5] := 402;
  lo[0] := 166; lo[1] := 181; lo[2] := 195; lo[3] := 210; lo[4] := 213; lo[5] := 417;
  ao[0] := 227; ao[1] := 237; ao[2] := 247; ao[3] := 257; ao[4] := 266; ao[5] := 426
END AvcB1.
