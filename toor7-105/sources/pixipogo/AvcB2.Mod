MODULE AvcB2;  (* AVC BITS 2 (26 Dec 2026, Toor7-103; AVC BITS 1: 25 Dec, Toor7-100): reading the bits of an H.264 film, for Avc2: numbers of variable length, the arithmetic decoder (CABAC)
     and the coefficients of a block, in both ways (CAVLC, CABAC). The arithmetic decoder itself is in assembly now (Mesh8: Bin, Pass, End, Some). Whatever the bytes say, nothing here reads outside its arrays: after the end come zeros.
     Pion & Claude, 25.12.2026 / 26.12.2026 *)

  IMPORT Mesh8, AvcT1;

  CONST
    RB = 3000000;   (* the longest piece (NAL) *)
    NC = 472;

  VAR
    r: ARRAY RB + 16 OF CHAR;   (* the piece, without its 3s *)
    n*: INTEGER;                (* its bytes *)
    p*: INTEGER;                (* where we are, in bits *)
    kind*, refIdc*: INTEGER;    (* nal_unit_type, nal_ref_idc *)
    bad*: BOOLEAN;                     (* the film says something impossible *)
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

  PROCEDURE Begin*(set, qp: INTEGER);   (* the contexts. set 0: I; 1 .. 3: cabac_init_idc + 1 *)
  BEGIN IF qp < 0 THEN qp := 0 ELSIF qp > 51 THEN qp := 51 END; Mesh8.CabNew(AvcT1.cab, set * NC * 2, qp)
  END Begin;

  PROCEDURE Start*;   (* the arithmetic decoder, from the next whole byte *)
    VAR c: INTEGER;
  BEGIN c := (p + 7) DIV 8; IF c > n THEN c := n END; Mesh8.CabGo(r, c, n)
  END Start;

  PROCEDURE Raw*;   (* after Mesh8.End() = TRUE: p at the bytes that follow *)
    VAR c: INTEGER;
  BEGIN c := Mesh8.CabAt(); IF c > n THEN c := n; bad := TRUE END; p := c * 8
  END Raw;

  (* ---------- CAVLC ---------- *)

  PROCEDURE Codes(VAR q: ARRAY OF INTEGER; at: INTEGER; zz: ARRAY OF INTEGER; zat, step: INTEGER; dq: ARRAY OF INTEGER; dat, cat, nC: INTEGER): INTEGER;
    VAR max, v, total, ones, i, sl, pre, code, sz, zeros, run, pos, m, sh, add, t: INTEGER;
  BEGIN
    max := 16; IF (cat = 1) OR (cat = 4) THEN max := 15 ELSIF cat = 3 THEN max := 4 END;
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
        m := zz[zat + pos * step];
        IF (cat = 0) OR (cat = 3) THEN q[at + m] := lev[i]
        ELSE v := ASR(lev[i] * dq[dat + m] + add, sh); IF ODD(m) THEN m := at + m DIV 2; q[m] := q[m] MOD 65536 + LSL(v, 16) ELSE m := at + m DIV 2; q[m] := ASR(q[m], 16) * 65536 + v MOD 65536 END
        END;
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

  (* the coefficients of a block; the answer: how many are not 0. cat: 0 DC of 16x16, 3 DC of the colours: as they are, an INTEGER each, in q[at + zz[..]];
     1 the rest of a 16x16, 2 a 4x4, 4 the rest of a colour, 5 an 8x8: already multiplied with dq, two in an INTEGER (words of 16 bits), from q[at] on.
     nC: -9 = CABAC, -1 = the DC of the colours in CAVLC. An 8x8 comes in CAVLC as four times 16: zat = 0 .. 3, step = 4 *)
  PROCEDURE Block*(VAR q: ARRAY OF INTEGER; at: INTEGER; zz: ARRAY OF INTEGER; zat, step: INTEGER; dq: ARRAY OF INTEGER; dat, cat, nC: INTEGER): INTEGER;
    VAR k, i, m: INTEGER;
  BEGIN
    IF nC = -9 THEN k := Mesh8.Some(q, at, zz, zat, dq, dat, cat)
    ELSE
      IF cat = 5 THEN IF zat = 0 THEN m := 32 ELSE m := 0 END ELSIF cat = 0 THEN m := 16 ELSIF cat = 3 THEN m := 4 ELSE m := 8 END;
      FOR i := at TO at + m - 1 DO q[i] := 0 END;
      k := Codes(q, at, zz, zat, step, dq, dat, cat, nC)
    END
    RETURN k
  END Block;

  (* ---------- the tables, once ---------- *)

  PROCEDURE States;   (* the tables of the arithmetic decoder (see the head of film.s): a context is state * 2 + the likelier bit *)
    VAR s: ARRAY 130 OF CHAR; k, m, v, c: INTEGER;
  BEGIN
    s := "00000102020404050607080909111112131315151616181819192121222223242425262627272829293030303132323333333434353535363636373737383863";
    FOR k := 0 TO 63 DO
      v := (ORD(s[k * 2]) - 48) * 10 + ORD(s[k * 2 + 1]) - 48;   (* the state after the other bit *)
      FOR m := 0 TO 1 DO
        c := k * 2 + m; FOR n := 0 TO 3 DO Mesh8.CabTab(n * 128 + c, ORD(AvcT1.lps[k * 4 + n])) END;
        IF k < 62 THEN Mesh8.CabTab(512 + 128 + c, c + 2) ELSE Mesh8.CabTab(512 + 128 + c, c) END;
        IF k = 0 THEN Mesh8.CabTab(512 + 127 - c, 1 - m) ELSE Mesh8.CabTab(512 + 127 - c, v * 2 + m) END
      END
    END;
    FOR k := 0 TO 511 DO v := 0; c := k; IF c = 0 THEN c := 1 END; WHILE c < 256 DO c := c * 2; INC(v) END; Mesh8.CabTab(768 + k, v) END;
    FOR k := 0 TO 62 DO Mesh8.CabTab(1344 + k, ORD(AvcT1.sig[k])); Mesh8.CabTab(1408 + k, ORD(AvcT1.las[k])) END;
    n := 0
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

BEGIN n := 0; p := 0; bad := FALSE; kind := 0; refIdc := 0; States; Tables
END AvcB2.
