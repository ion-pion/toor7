MODULE Mp31;  (* MP3 1 (23 Dec 2026, Toor7-90): MPEG layer 3 in Oberon, so that PHILOMEL sings with nobody under it.
     Written after minimp3 (Lieff and others, public domain, CC0); its tables are here as strings of numbers. MPEG 1, 2 and 2.5,
     mono, stereo, joint stereo (middle/side and intensity), any bit rate, also variable.
       Mp31.Reset;
       n := Mp31.Frame(b, len, at)   (* the frame at b[at] (or the first after it): n samples in left, right (-32768 .. 32767);
                                        "at" goes after it; 0 = a frame without sound yet, -1 = no whole frame there *)
     rate, channels, kbps: of the last frame.
     Pion & Claude, 23.12.2026 *)

  CONST
    MAIN = 3000;     (* in d: the frame at 0, the main data (what was kept + this frame's) here *)
    MAXRES = 511;

  VAR
    left*, right*: ARRAY 1152 OF INTEGER; rate*, channels*, kbps*: INTEGER;
    d: ARRAY 6200 OF INTEGER; p, limit: INTEGER;                  (* the bytes that are read bit by bit; p, limit in bits *)
    keep: ARRAY 512 OF INTEGER; kept: INTEGER;                     (* the bit reservoir *)
    h1, h2, h3: INTEGER; mpeg1, mono, msOn, isOn, ms: BOOLEAN; sr: INTEGER;   (* the header *)
    (* the granules: 0, 1 = the two channels of the first one, 2, 3 = of the second *)
    part23, bigv, gGain, sfComp, kind, nLong, nShort, btype, mixed, pre, sfScale, c1, scfsi: ARRAY 4 OF INTEGER;
    regions, select, sbGain: ARRAY 4, 3 OF INTEGER;
    ist: ARRAY 2, 44 OF INTEGER; iscf: ARRAY 44 OF INTEGER; scf: ARRAY 44 OF REAL;
    x, tmp: ARRAY 1152 OF REAL; overlap: ARRAY 2, 288 OF REAL;
    lins: ARRAY 2120 OF REAL; state: ARRAY 960 OF REAL;
    co, si: ARRAY 9 OF REAL; top: ARRAY 3 OF INTEGER; t: ARRAY 32 OF REAL;
    (* tables *)
    n: INTEGER;
    tabs: ARRAY 2164 OF INTEGER; c32, c33: ARRAY 28 OF INTEGER; tabAt, linb: ARRAY 32 OF INTEGER;
    sfb: ARRAY 24, 40 OF INTEGER; parts: ARRAY 3, 28 OF INTEGER; scfc: ARRAY 16 OF INTEGER; gmod: ARRAY 24 OF INTEGER; preamp: ARRAY 10 OF INTEGER;
    aa: ARRAY 16 OF REAL; twid9: ARRAY 18 OF REAL; twid3: ARRAY 6 OF REAL; window: ARRAY 36 OF REAL; sec: ARRAY 24 OF REAL; win: ARRAY 240 OF INTEGER; pan: ARRAY 14 OF REAL;
    pow43: ARRAY 145 OF REAL; q2: ARRAY 700 OF REAL;   (* q2[k + 600] = 2 ^ (k / 4) *)
    two: ARRAY 25 OF INTEGER;

  (* ---------- bits ---------- *)

  PROCEDURE Look(at, k: INTEGER): INTEGER;   (* k bits (at most 16) from bit "at" *)
    VAR a: INTEGER;
  BEGIN a := at DIV 8
    RETURN (d[a] * 65536 + d[a + 1] * 256 + d[a + 2]) DIV two[24 - at MOD 8 - k] MOD two[k]
  END Look;

  PROCEDURE Bits(k: INTEGER): INTEGER;
    VAR v: INTEGER;
  BEGIN v := 0; IF k > 0 THEN v := Look(p, k); p := p + k END
    RETURN v
  END Bits;

  (* ---------- the side information ---------- *)

  PROCEDURE Side(): INTEGER;   (* how many bytes of the reservoir this frame uses; -1 = broken *)
    VAR gn, g, back, sf, sum, tables: INTEGER; ok: BOOLEAN;
  BEGIN
    IF mono THEN gn := 1 ELSE gn := 2 END;
    sf := 0; sum := 0; ok := TRUE;
    IF mpeg1 THEN gn := gn * 2; back := Bits(9); sf := Bits(7 + gn) ELSE back := Bits(8 + gn) DIV two[gn] END;
    g := 0;
    WHILE ok & (g < gn) DO
      IF mono THEN sf := sf * 16 END;
      part23[g] := Bits(12); sum := sum + part23[g]; bigv[g] := Bits(9); IF bigv[g] > 288 THEN ok := FALSE END;
      gGain[g] := Bits(8); IF mpeg1 THEN sfComp[g] := Bits(4) ELSE sfComp[g] := Bits(9) END;
      kind[g] := 0; nLong[g] := 22; nShort[g] := 0; sbGain[g, 0] := 0; sbGain[g, 1] := 0; sbGain[g, 2] := 0;
      IF Bits(1) = 1 THEN
        btype[g] := Bits(2); IF btype[g] = 0 THEN ok := FALSE END;
        mixed[g] := Bits(1); regions[g, 0] := 7; regions[g, 1] := 255; regions[g, 2] := 255;
        IF btype[g] = 2 THEN
          sf := sf DIV 256 MOD 16 * 256 + sf MOD 16;
          IF mixed[g] = 0 THEN regions[g, 0] := 8; kind[g] := 1; nLong[g] := 0; nShort[g] := 39
          ELSE kind[g] := 2; nShort[g] := 30; IF mpeg1 THEN nLong[g] := 8 ELSE nLong[g] := 6 END
          END
        END;
        tables := Bits(10) * 32; sbGain[g, 0] := Bits(3); sbGain[g, 1] := Bits(3); sbGain[g, 2] := Bits(3)
      ELSE
        btype[g] := 0; mixed[g] := 0; tables := Bits(15); regions[g, 0] := Bits(4); regions[g, 1] := Bits(3); regions[g, 2] := 255
      END;
      select[g, 0] := tables DIV 1024; select[g, 1] := tables DIV 32 MOD 32; select[g, 2] := tables MOD 32;
      IF mpeg1 THEN pre[g] := Bits(1) ELSIF sfComp[g] >= 500 THEN pre[g] := 1 ELSE pre[g] := 0 END;
      sfScale[g] := Bits(1); c1[g] := Bits(1); scfsi[g] := sf DIV 4096 MOD 16; sf := sf * 16 MOD 65536;
      INC(g)
    END;
    IF ~ok OR (sum + p > limit + back * 8) THEN back := -1 END
    RETURN back
  END Side;

  (* ---------- the scale factors ---------- *)

  PROCEDURE Q2(e: INTEGER): REAL;   (* 2 ^ (e / 4) *)
  BEGIN IF e < -600 THEN e := -600 ELSIF e > 99 THEN e := 99 END
    RETURN q2[e + 600]
  END Q2;

  PROCEDURE Factors(g, ch: INTEGER);
    VAR size: ARRAY 4 OF INTEGER; i, k, q, row, at, sf, m, cnt, s, most, sh: INTEGER; gain: INTEGER;
  BEGIN
    row := 0; IF nShort[g] # 0 THEN INC(row) END; IF nLong[g] = 0 THEN INC(row) END;
    at := 0; sf := scfsi[g];
    IF mpeg1 THEN
      k := scfc[sfComp[g]]; size[0] := k DIV 4; size[1] := size[0]; size[2] := k MOD 4; size[3] := size[2]
    ELSE
      s := sfComp[g]; IF isOn & (ch = 1) THEN s := s DIV 2; at := 12 END;
      WHILE s >= 0 DO
        m := 1; FOR i := 3 TO 0 BY -1 DO size[i] := s DIV m MOD gmod[at + i]; m := m * gmod[at + i] END;
        s := s - m; at := at + 4
      END;
      sf := -16
    END;
    q := 0; i := 0;
    WHILE (i < 4) & (parts[row, at + i] # 0) DO
      cnt := parts[row, at + i];
      IF ODD(sf DIV 8) THEN FOR k := q TO q + cnt - 1 DO iscf[k] := ist[ch, k] END
      ELSIF size[i] = 0 THEN FOR k := q TO q + cnt - 1 DO iscf[k] := 0; ist[ch, k] := 0 END
      ELSE
        IF sf < 0 THEN most := two[size[i]] - 1 ELSE most := -1 END;
        FOR k := q TO q + cnt - 1 DO s := Bits(size[i]); iscf[k] := s; IF s = most THEN ist[ch, k] := 255 ELSE ist[ch, k] := s END END
      END;
      q := q + cnt; sf := sf * 2; INC(i)
    END;
    iscf[q] := 0; iscf[q + 1] := 0; iscf[q + 2] := 0;
    sh := two[2 - sfScale[g]];
    IF nShort[g] # 0 THEN
      i := 0;
      WHILE i < nShort[g] DO FOR k := 0 TO 2 DO iscf[nLong[g] + i + k] := iscf[nLong[g] + i + k] + sbGain[g, k] * sh END; i := i + 3 END
    ELSIF pre[g] # 0 THEN FOR i := 0 TO 9 DO iscf[11 + i] := iscf[11 + i] + preamp[i] END
    END;
    gain := gGain[g] - 214; IF ms THEN gain := gain - 2 END;
    sh := two[sfScale[g] + 1];
    FOR i := 0 TO nLong[g] + nShort[g] - 1 DO scf[i] := Q2(gain - iscf[i] * sh) END;
    FOR i := nLong[g] + nShort[g] TO 43 DO scf[i] := 0.0 END
  END Factors;

  (* ---------- the Huffman codes ---------- *)

  PROCEDURE Pow43(v: INTEGER): REAL;   (* v ^ (4 / 3) *)
    VAR s, m: INTEGER; f, r: REAL;
  BEGIN
    IF v < 129 THEN r := pow43[16 + v]
    ELSE
      m := 256; IF v < 1024 THEN m := 16; v := v * 8 END;
      IF v MOD 64 >= 32 THEN s := 64 ELSE s := 0 END;
      f := FLT(v MOD 64 - s) / FLT(v - v MOD 64 + s);
      r := pow43[16 + (v + s) DIV 64] * (1.0 + f * (4.0 / 3.0 + f * (2.0 / 9.0))) * FLT(m)
    END
    RETURN r
  END Pow43;

  PROCEDURE Codes(g, dst, stop: INTEGER);
    VAR reg, left0, tb, cnt, base, lin, np, pairs, s, c, leaf, w, j, v, rw, last, ck: INTEGER; one: REAL; go: BOOLEAN;
  BEGIN
    reg := 0; left0 := bigv[g]; s := 0; c := 0; rw := kind[g] * 8 + sr; one := 0.0; last := dst + 576;
    WHILE (left0 > 0) & (p <= stop) & (reg < 3) DO
      tb := select[g, reg]; cnt := regions[g, reg]; INC(reg); base := tabAt[tb]; lin := linb[tb];
      REPEAT
        np := sfb[rw, s] DIV 2; INC(s); pairs := left0; IF np < pairs THEN pairs := np END; one := scf[c]; INC(c);
        WHILE (pairs > 0) & (p <= stop) DO
          w := 5; leaf := tabs[base + Look(p, w)];
          WHILE leaf < 0 DO p := p + w; w := leaf MOD 8; leaf := tabs[base + Look(p, w) - leaf DIV 8] END;
          p := p + leaf DIV 256;
          FOR j := 0 TO 1 DO
            v := leaf MOD 16; leaf := leaf DIV 16;
            IF v # 0 THEN
              IF (v = 15) & (lin > 0) THEN v := v + Look(p, lin); p := p + lin; x[dst] := one * Pow43(v) ELSE x[dst] := one * pow43[16 + v] END;
              IF Look(p, 1) = 1 THEN x[dst] := -x[dst] END; INC(p)
            END;
            INC(dst)
          END;
          DEC(pairs)
        END;
        left0 := left0 - np; DEC(cnt)
      UNTIL (left0 <= 0) OR (cnt < 0) OR (np = 0) OR (p > stop)
    END;
    np := 1 - left0; go := (left0 <= 0) & (p <= stop);
    WHILE go & (dst + 4 <= last) DO
      ck := Look(p, 4); IF c1[g] # 0 THEN leaf := c33[ck] ELSE leaf := c32[ck] END;
      IF leaf DIV 8 MOD 2 = 0 THEN ck := leaf DIV 8 + Look(p + 4, leaf MOD 4); IF c1[g] # 0 THEN leaf := c33[ck] ELSE leaf := c32[ck] END END;
      p := p + leaf MOD 8;
      IF p > stop THEN go := FALSE
      ELSE
        j := 0;
        WHILE go & (j < 4) DO
          IF ~ODD(j) THEN DEC(np); IF np = 0 THEN np := sfb[rw, s] DIV 2; INC(s); IF np = 0 THEN go := FALSE ELSE one := scf[c]; INC(c) END END END;
          IF go & ODD(leaf DIV two[7 - j]) THEN IF Look(p, 1) = 1 THEN x[dst + j] := -one ELSE x[dst + j] := one END; INC(p) END;
          INC(j)
        END;
        dst := dst + 4
      END
    END;
    p := stop
  END Codes;

  (* ---------- the two channels ---------- *)

  PROCEDURE MidSide(at, k: INTEGER);
    VAR a, b: REAL; i: INTEGER;
  BEGIN FOR i := at TO at + k - 1 DO a := x[i]; b := x[i + 576]; x[i] := a + b; x[i + 576] := a - b END
  END MidSide;

  PROCEDURE Intensity(g: INTEGER);
    VAR rw, ns, i, k, at, blocks, def, it, prev, m, pos, most: INTEGER; kl, kr, s: REAL; hit: BOOLEAN;
  BEGIN
    rw := kind[g] * 8 + sr; ns := nLong[g] + nShort[g]; IF nShort[g] # 0 THEN blocks := 3 ELSE blocks := 1 END;
    top[0] := -1; top[1] := -1; top[2] := -1; at := 576;
    FOR i := 0 TO ns - 1 DO
      hit := FALSE; FOR k := at TO at + sfb[rw, i] - 1 DO IF x[k] # 0.0 THEN hit := TRUE END END;
      IF hit THEN top[i MOD 3] := i END; at := at + sfb[rw, i]
    END;
    IF nLong[g] # 0 THEN m := top[0]; IF top[1] > m THEN m := top[1] END; IF top[2] > m THEN m := top[2] END; top[0] := m; top[1] := m; top[2] := m END;
    IF mpeg1 THEN def := 3; most := 7 ELSE def := 0; most := 64 END;
    FOR i := 0 TO blocks - 1 DO
      it := ns - blocks + i; prev := it - blocks;
      IF top[i] >= prev THEN ist[1, it] := def ELSE ist[1, it] := ist[1, prev] END
    END;
    at := 0; i := 0;
    WHILE (i < 40) & (sfb[rw, i] # 0) DO
      pos := ist[1, i];
      IF (i > top[i MOD 3]) & (pos < most) THEN
        IF msOn THEN s := 1.41421356 ELSE s := 1.0 END;
        IF mpeg1 THEN kl := pan[2 * pos]; kr := pan[2 * pos + 1]
        ELSE kl := 1.0; kr := Q2(-((pos + 1) DIV 2 * two[sfComp[g + 1] MOD 2])); IF ODD(pos) THEN kl := kr; kr := 1.0 END
        END;
        FOR k := at TO at + sfb[rw, i] - 1 DO x[k + 576] := x[k] * kr * s; x[k] := x[k] * kl * s END
      ELSIF msOn THEN MidSide(at, sfb[rw, i])
      END;
      at := at + sfb[rw, i]; INC(i)
    END
  END Intensity;

  (* ---------- back to the time ---------- *)

  PROCEDURE Reorder(at, rw, i: INTEGER);
    VAR src, dst, len, k: INTEGER;
  BEGIN src := at; dst := 0;
    WHILE (i < 40) & (sfb[rw, i] # 0) DO
      len := sfb[rw, i];
      FOR k := 0 TO len - 1 DO tmp[dst] := x[src]; tmp[dst + 1] := x[src + len]; tmp[dst + 2] := x[src + 2 * len]; dst := dst + 3; INC(src) END;
      src := src + 2 * len; i := i + 3
    END;
    FOR k := 0 TO dst - 1 DO x[at + k] := tmp[k] END
  END Reorder;

  PROCEDURE Alias(at, bands: INTEGER);
    VAR i: INTEGER; u, v: REAL;
  BEGIN
    WHILE bands > 0 DO
      FOR i := 0 TO 7 DO
        u := x[at + 18 + i]; v := x[at + 17 - i];
        x[at + 18 + i] := u * aa[i] - v * aa[8 + i]; x[at + 17 - i] := u * aa[8 + i] + v * aa[i]
      END;
      at := at + 18; DEC(bands)
    END
  END Alias;

  PROCEDURE Dct9(VAR y: ARRAY OF REAL);
    VAR s0, s1, s2, s3, s4, s5, s6, s7, s8, t0, t2, t4: REAL;
  BEGIN
    s0 := y[0]; s2 := y[2]; s4 := y[4]; s6 := y[6]; s8 := y[8];
    t0 := s0 + s6 * 0.5; s0 := s0 - s6; t4 := (s4 + s2) * 0.93969262; t2 := (s8 + s2) * 0.76604444; s6 := (s4 - s8) * 0.17364818; s4 := s4 + s8 - s2;
    s2 := s0 - s4 * 0.5; y[4] := s4 + s0; s8 := t0 - t2 + s6; s0 := t0 - t4 + t2; s4 := t0 + t4 - s6;
    s1 := y[1]; s3 := y[3]; s5 := y[5]; s7 := y[7];
    s3 := s3 * 0.86602540; t0 := (s5 + s1) * 0.98480775; t4 := (s5 - s7) * 0.34202014; t2 := (s1 + s7) * 0.64278761; s1 := (s1 - s5 - s7) * 0.86602540;
    s5 := t0 - s3 - t2; s7 := t4 - s3 - t0; s3 := t4 + s3 - t2;
    y[0] := s4 - s7; y[1] := s2 + s1; y[2] := s0 - s3; y[3] := s8 + s5; y[5] := s8 - s5; y[6] := s0 + s3; y[7] := s2 - s1; y[8] := s4 + s7
  END Dct9;

  PROCEDURE Imdct36(at, ch, ov, w, bands: INTEGER);
    VAR i: INTEGER; o, s: REAL;
  BEGIN
    WHILE bands > 0 DO
      co[0] := -x[at]; si[0] := x[at + 17];
      FOR i := 0 TO 3 DO
        si[8 - 2 * i] := x[at + 4 * i + 1] - x[at + 4 * i + 2]; co[1 + 2 * i] := x[at + 4 * i + 1] + x[at + 4 * i + 2];
        si[7 - 2 * i] := x[at + 4 * i + 4] - x[at + 4 * i + 3]; co[2 + 2 * i] := -(x[at + 4 * i + 3] + x[at + 4 * i + 4])
      END;
      Dct9(co); Dct9(si);
      si[1] := -si[1]; si[3] := -si[3]; si[5] := -si[5]; si[7] := -si[7];
      FOR i := 0 TO 8 DO
        o := overlap[ch, ov + i]; s := co[i] * twid9[9 + i] + si[i] * twid9[i];
        overlap[ch, ov + i] := co[i] * twid9[i] - si[i] * twid9[9 + i];
        x[at + i] := o * window[w + i] - s * window[w + 9 + i]; x[at + 17 - i] := o * window[w + 9 + i] + s * window[w + i]
      END;
      at := at + 18; ov := ov + 9; DEC(bands)
    END
  END Imdct36;

  PROCEDURE Idct3(x0, x1, x2: REAL; VAR y: ARRAY OF REAL);
    VAR m, a: REAL;
  BEGIN m := x1 * 0.86602540; a := x0 - x2 * 0.5; y[1] := x0 + x2; y[0] := a + m; y[2] := a - m
  END Idct3;

  PROCEDURE Imdct12(a, dst, ch, ov: INTEGER; into: BOOLEAN);   (* from tmp[a..]; into x[dst..], or (into = FALSE) into overlap[dst..] *)
    VAR i: INTEGER; o, s, u, v: REAL;
  BEGIN
    Idct3(-tmp[a], tmp[a + 6] + tmp[a + 3], tmp[a + 12] + tmp[a + 9], co); Idct3(tmp[a + 15], tmp[a + 12] - tmp[a + 9], tmp[a + 6] - tmp[a + 3], si);
    si[1] := -si[1];
    FOR i := 0 TO 2 DO
      o := overlap[ch, ov + i]; s := co[i] * twid3[3 + i] + si[i] * twid3[i];
      overlap[ch, ov + i] := co[i] * twid3[i] - si[i] * twid3[3 + i];
      u := o * twid3[2 - i] - s * twid3[5 - i]; v := o * twid3[5 - i] + s * twid3[2 - i];
      IF into THEN x[dst + i] := u; x[dst + 5 - i] := v ELSE overlap[ch, dst + i] := u; overlap[ch, dst + 5 - i] := v END
    END
  END Imdct12;

  PROCEDURE ImdctShort(at, ch, ov, bands: INTEGER);
    VAR i: INTEGER;
  BEGIN
    WHILE bands > 0 DO
      FOR i := 0 TO 17 DO tmp[i] := x[at + i] END; FOR i := 0 TO 5 DO x[at + i] := overlap[ch, ov + i] END;
      Imdct12(0, at + 6, ch, ov + 6, TRUE); Imdct12(1, at + 12, ch, ov + 6, TRUE); Imdct12(2, ov, ch, ov + 6, FALSE);
      at := at + 18; ov := ov + 9; DEC(bands)
    END
  END ImdctShort;

  PROCEDURE Granule(g0, nch: INTEGER);
    VAR ch, g, i, k, long, bands: INTEGER;
  BEGIN
    FOR ch := 0 TO nch - 1 DO i := p + part23[g0 + ch]; Factors(g0 + ch, ch); Codes(g0 + ch, ch * 576, i) END;
    IF isOn & (nch = 2) THEN Intensity(g0) ELSIF ms THEN MidSide(0, 576) END;
    FOR ch := 0 TO nch - 1 DO
      g := g0 + ch; bands := 31; long := 0;
      IF mixed[g] # 0 THEN long := 2; IF h1 DIV 8 MOD 4 + 0 = 0 THEN IF h2 DIV 4 MOD 4 = 2 THEN long := 4 END END END;
      IF nShort[g] # 0 THEN bands := long - 1; Reorder(ch * 576 + long * 18, kind[g] * 8 + sr, nLong[g]) END;
      Alias(ch * 576, bands);
      IF long > 0 THEN Imdct36(ch * 576, ch, 0, 0, long) END;
      IF btype[g] = 2 THEN ImdctShort(ch * 576 + 18 * long, ch, 9 * long, 32 - long)
      ELSIF btype[g] = 3 THEN Imdct36(ch * 576 + 18 * long, ch, 9 * long, 18, 32 - long)
      ELSE Imdct36(ch * 576 + 18 * long, ch, 9 * long, 0, 32 - long)
      END;
      i := ch * 576 + 18; WHILE i < ch * 576 + 576 DO k := i + 1; WHILE k < i + 18 DO x[k] := -x[k]; k := k + 2 END; i := i + 36 END
    END
  END Granule;

  PROCEDURE Dct32(at: INTEGER);   (* the 18 columns of one channel *)
    VAR k, i, y, a: INTEGER; x0, x1, x2, x3, x4, x5, x6, x7, xt, t0, t1, t2, t3: REAL;
  BEGIN
    FOR k := 0 TO 17 DO
      y := at + k;
      FOR i := 0 TO 7 DO
        x0 := x[y + i * 18]; x1 := x[y + (15 - i) * 18]; x2 := x[y + (16 + i) * 18]; x3 := x[y + (31 - i) * 18];
        t0 := x0 + x3; t1 := x1 + x2; t2 := (x1 - x2) * sec[3 * i]; t3 := (x0 - x3) * sec[3 * i + 1];
        t[i] := t0 + t1; t[8 + i] := (t0 - t1) * sec[3 * i + 2]; t[16 + i] := t3 + t2; t[24 + i] := (t3 - t2) * sec[3 * i + 2]
      END;
      FOR i := 0 TO 3 DO
        a := i * 8; x0 := t[a]; x1 := t[a + 1]; x2 := t[a + 2]; x3 := t[a + 3]; x4 := t[a + 4]; x5 := t[a + 5]; x6 := t[a + 6]; x7 := t[a + 7];
        xt := x0 - x7; x0 := x0 + x7; x7 := x1 - x6; x1 := x1 + x6; x6 := x2 - x5; x2 := x2 + x5; x5 := x3 - x4; x3 := x3 + x4;
        x4 := x0 - x3; x0 := x0 + x3; x3 := x1 - x2; x1 := x1 + x2;
        t[a] := x0 + x1; t[a + 4] := (x0 - x1) * 0.70710677;
        x5 := x5 + x6; x6 := (x6 + x7) * 0.70710677; x7 := x7 + xt; x3 := (x3 + x4) * 0.70710677;
        x5 := x5 - x7 * 0.198912367; x7 := x7 + x5 * 0.382683432; x5 := x5 - x7 * 0.198912367;
        x0 := xt - x6; xt := xt + x6;
        t[a + 1] := (xt + x7) * 0.50979561; t[a + 2] := (x4 + x3) * 0.54119611; t[a + 3] := (x0 - x5) * 0.60134488;
        t[a + 5] := (x0 + x5) * 0.89997619; t[a + 6] := (x4 - x3) * 1.30656302; t[a + 7] := (xt - x7) * 2.56291556
      END;
      FOR i := 0 TO 6 DO
        x[y] := t[i]; x[y + 18] := t[16 + i] + t[24 + i] + t[25 + i]; x[y + 36] := t[8 + i] + t[9 + i]; x[y + 54] := t[17 + i] + t[24 + i] + t[25 + i];
        y := y + 72
      END;
      x[y] := t[7]; x[y + 18] := t[23] + t[31]; x[y + 36] := t[15]; x[y + 54] := t[31]
    END
  END Dct32;

  PROCEDURE Whole(a: REAL): INTEGER;
    VAR r: INTEGER;
  BEGIN IF a >= 32766.5 THEN r := 32767 ELSIF a <= -32767.5 THEN r := -32768 ELSE r := FLOOR(a + 0.5) END
    RETURN r
  END Whole;

  PROCEDURE Out(ch, k: INTEGER; a: REAL);
  BEGIN IF ch = 0 THEN left[k] := Whole(a) ELSE right[k] := Whole(a) END
  END Out;

  PROCEDURE Pair(ch, k, z: INTEGER);
    VAR a: REAL;
  BEGIN
    a := (lins[z + 896] - lins[z]) * 29.0 + (lins[z + 64] + lins[z + 832]) * 213.0 + (lins[z + 768] - lins[z + 128]) * 459.0 + (lins[z + 192] + lins[z + 704]) * 2037.0
       + (lins[z + 640] - lins[z + 256]) * 5153.0 + (lins[z + 320] + lins[z + 576]) * 6574.0 + (lins[z + 512] - lins[z + 384]) * 37489.0 + lins[z + 448] * 75038.0;
    Out(ch, k, a); z := z + 2;
    a := lins[z + 896] * 104.0 + lins[z + 768] * 1567.0 + lins[z + 640] * 9727.0 + lins[z + 512] * 64019.0 - lins[z + 384] * 9975.0 - lins[z + 256] * 45.0 + lins[z + 128] * 146.0 - lins[z] * 5.0;
    Out(ch, k + 16, a)
  END Pair;

  PROCEDURE Synth(xl, xr, k0, ln: INTEGER);   (* two rows of the 18: 64 samples a channel *)
    VAR i, j, k, z, w, vz, vy: INTEGER; w0, w1: REAL; a, b: ARRAY 4 OF REAL;
  BEGIN
    z := ln + 960; w := 0;
    lins[z + 60] := x[xl + 288]; lins[z + 61] := x[xr + 288]; lins[z + 62] := x[xl]; lins[z + 63] := x[xr];
    lins[z + 124] := x[xl + 289]; lins[z + 125] := x[xr + 289]; lins[z + 126] := x[xl + 1]; lins[z + 127] := x[xr + 1];
    Pair(1, k0, ln + 61); Pair(1, k0 + 32, ln + 125); Pair(0, k0, ln + 60); Pair(0, k0 + 32, ln + 124);
    FOR i := 14 TO 0 BY -1 DO
      lins[z + 4 * i] := x[xl + 18 * (31 - i)]; lins[z + 4 * i + 1] := x[xr + 18 * (31 - i)];
      lins[z + 4 * i + 2] := x[xl + 1 + 18 * (31 - i)]; lins[z + 4 * i + 3] := x[xr + 1 + 18 * (31 - i)];
      lins[z + 4 * (i + 16)] := x[xl + 1 + 18 * (1 + i)]; lins[z + 4 * (i + 16) + 1] := x[xr + 1 + 18 * (1 + i)];
      lins[z + 4 * (i - 16) + 2] := x[xl + 18 * (1 + i)]; lins[z + 4 * (i - 16) + 3] := x[xr + 18 * (1 + i)];
      FOR j := 0 TO 3 DO a[j] := 0.0; b[j] := 0.0 END;
      FOR k := 0 TO 7 DO
        w0 := FLT(win[w]); w1 := FLT(win[w + 1]); w := w + 2; vz := z + 4 * i - k * 64; vy := z + 4 * i - (15 - k) * 64;
        FOR j := 0 TO 3 DO
          b[j] := b[j] + lins[vz + j] * w1 + lins[vy + j] * w0;
          IF ODD(k) THEN a[j] := a[j] + lins[vy + j] * w1 - lins[vz + j] * w0 ELSE a[j] := a[j] + lins[vz + j] * w0 - lins[vy + j] * w1 END
        END
      END;
      Out(1, k0 + 15 - i, a[1]); Out(1, k0 + 17 + i, b[1]); Out(0, k0 + 15 - i, a[0]); Out(0, k0 + 17 + i, b[0]);
      Out(1, k0 + 47 - i, a[3]); Out(1, k0 + 49 + i, b[3]); Out(0, k0 + 47 - i, a[2]); Out(0, k0 + 49 + i, b[2])
    END
  END Synth;

  PROCEDURE Sound(nch, k0: INTEGER);
    VAR i, xr: INTEGER;
  BEGIN
    FOR i := 0 TO nch - 1 DO Dct32(576 * i) END;
    FOR i := 0 TO 959 DO lins[i] := state[i] END; FOR i := 960 TO 2111 DO lins[i] := 0.0 END;
    IF nch = 2 THEN xr := 576 ELSE xr := 0 END;
    i := 0; WHILE i < 18 DO Synth(i, xr + i, k0 + 32 * i, i * 64); i := i + 2 END;
    i := 0; WHILE i < 960 DO state[i] := lins[1152 + i]; i := i + 3 - nch END   (* mono: the right channel stays as it was, for files that go from one to the other *)
  END Sound;

  (* ---------- the frames ---------- *)

  PROCEDURE Reset*;
    VAR i: INTEGER;
  BEGIN kept := 0; FOR i := 0 TO 959 DO state[i] := 0.0 END; FOR i := 0 TO 287 DO overlap[0, i] := 0.0; overlap[1, i] := 0.0 END;
    FOR i := 0 TO 43 DO ist[0, i] := 0; ist[1, i] := 0 END
  END Reset;

  PROCEDURE Head(VAR b: ARRAY OF CHAR; len, at: INTEGER): INTEGER;   (* the length of the frame whose header is at b[at]; 0 = no header there *)
    VAR a1, a2, k, f, r: INTEGER;
  BEGIN r := 0;
    IF (at + 4 <= len) & (ORD(b[at]) = 255) THEN
      a1 := ORD(b[at + 1]); a2 := ORD(b[at + 2]);
      IF (a1 DIV 32 = 7) & (a1 DIV 2 MOD 4 = 1) & (a1 DIV 8 MOD 4 # 1) & (a2 DIV 16 # 0) & (a2 DIV 16 # 15) & (a2 DIV 4 MOD 4 # 3) THEN
        k := a2 DIV 16;
        IF a1 DIV 8 MOD 2 = 1 THEN IF k < 5 THEN k := 24 + 8 * k ELSIF k = 5 THEN k := 64 ELSIF k < 9 THEN k := 80 + 16 * (k - 6) ELSIF k = 9 THEN k := 128 ELSIF k < 13 THEN k := 160 + 32 * (k - 10) ELSE k := 256 + 64 * (k - 13) END
        ELSIF k <= 8 THEN k := 8 * k ELSE k := 80 + 16 * (k - 9)
        END;
        IF a2 DIV 4 MOD 4 = 0 THEN f := 44100 ELSIF a2 DIV 4 MOD 4 = 1 THEN f := 48000 ELSE f := 32000 END;
        r := 144000; IF a1 DIV 8 MOD 2 = 0 THEN f := f DIV 2; r := 72000; IF a1 DIV 16 MOD 2 = 0 THEN f := f DIV 2 END END;
        r := r * k DIV f + a2 DIV 2 MOD 2; kbps := k; rate := f
      END
    END
    RETURN r
  END Head;

  PROCEDURE Skip*(VAR b: ARRAY OF CHAR; len: INTEGER): INTEGER;   (* where the music begins: after the ID3v2 tag *)
    VAR r: INTEGER;
  BEGIN r := 0;
    IF (len > 10) & (b[0] = "I") & (b[1] = "D") & (b[2] = "3") THEN r := ((ORD(b[6]) * 128 + ORD(b[7])) * 128 + ORD(b[8])) * 128 + ORD(b[9]) + 10 END
    RETURN r
  END Skip;

  PROCEDURE Frame*(VAR b: ARRAY OF CHAR; len: INTEGER; VAR at: INTEGER): INTEGER;
    VAR size, r, i, back, side, have, bytes, nch, gr: INTEGER; found: BOOLEAN;
  BEGIN
    r := -1; found := FALSE;
    WHILE ~found & (at + 4 <= len) DO
      size := Head(b, len, at);
      IF size > 0 THEN found := (at + size = len) OR (at + size + 4 > len) OR (Head(b, len, at + size) > 0) END;
      IF ~found THEN INC(at) END
    END;
    IF found THEN size := Head(b, len, at) END;
    IF found & (at + size <= len) THEN
      h1 := ORD(b[at + 1]); h2 := ORD(b[at + 2]); h3 := ORD(b[at + 3]);
      mpeg1 := h1 DIV 8 MOD 2 = 1; mono := h3 DIV 64 = 3; ms := h3 DIV 32 = 3; msOn := h3 DIV 32 MOD 2 = 1; isOn := (h3 DIV 64 = 1) & (h3 DIV 16 MOD 2 = 1);
      sr := h2 DIV 4 MOD 4 + (h1 DIV 8 MOD 2 + h1 DIV 16 MOD 2) * 3; IF sr # 0 THEN DEC(sr) END;
      IF mono THEN nch := 1 ELSE nch := 2 END; channels := nch;
      FOR i := 4 TO size - 1 DO d[i - 4] := ORD(b[at + i]) END; FOR i := size - 4 TO size DO d[i] := 0 END;
      p := 0; limit := (size - 4) * 8; IF ~ODD(h1) THEN p := 16 END;
      back := Side(); r := 0;
      IF back < 0 THEN Reset
      ELSE
        side := (p + 7) DIV 8; bytes := size - 4 - side; have := back; IF kept < have THEN have := kept END;
        FOR i := 0 TO have - 1 DO d[MAIN + i] := keep[kept - have + i] END; FOR i := 0 TO bytes - 1 DO d[MAIN + have + i] := d[side + i] END;
        FOR i := MAIN + have + bytes TO MAIN + have + bytes + 5 DO d[i] := 0 END;
        p := MAIN * 8; limit := (MAIN + have + bytes) * 8;
        IF kept >= back THEN
          IF mpeg1 THEN gr := 2 ELSE gr := 1 END;
          FOR i := 0 TO 1151 DO x[i] := 0.0 END; Granule(0, nch); Sound(nch, 0);
          IF gr = 2 THEN FOR i := 0 TO 1151 DO x[i] := 0.0 END; Granule(nch, nch); Sound(nch, 576) END;
          r := 576 * gr;
          IF mono THEN FOR i := 0 TO r - 1 DO right[i] := left[i] END END
        END;
        i := (p + 7) DIV 8; have := limit DIV 8 - i; IF have > MAXRES THEN i := i + have - MAXRES; have := MAXRES END; IF have < 0 THEN have := 0 END;
        kept := have; FOR bytes := 0 TO have - 1 DO keep[bytes] := d[i + bytes] END
      END;
      at := at + size
    END
    RETURN r
  END Frame;

  (* ---------- the tables ---------- *)

  PROCEDURE T(VAR a: ARRAY OF INTEGER; s: ARRAY OF CHAR);   (* the numbers of s go on at a[n] *)
    VAR i, v: INTEGER; neg: BOOLEAN;
  BEGIN i := 0;
    WHILE (i < LEN(s)) & (s[i] # 0X) DO
      WHILE (i < LEN(s)) & (s[i] = " ") DO INC(i) END;
      IF (i < LEN(s)) & (s[i] # 0X) THEN
        neg := s[i] = "-"; IF neg THEN INC(i) END; v := 0;
        WHILE (i < LEN(s)) & (s[i] >= "0") & (s[i] <= "9") DO v := v * 10 + ORD(s[i]) - ORD("0"); INC(i) END;
        IF neg THEN v := -v END; IF n < LEN(a) THEN a[n] := v END; INC(n)
      END
    END
  END T;

  PROCEDURE TR(VAR a: ARRAY OF REAL; s: ARRAY OF CHAR);   (* the same, in hundred millionths *)
    VAR v: ARRAY 40 OF INTEGER; k, m: INTEGER;
  BEGIN k := n; n := 0; T(v, s); m := n; n := k;
    FOR k := 0 TO m - 1 DO a[n] := FLT(v[k]) * 0.00000001; INC(n) END
  END TR;

  PROCEDURE Tables;
    VAR k: INTEGER; r, f: REAL;
  BEGIN
    n := 0;
    T(tabs, "0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 785 785 785 785 784 784 784 784 ");
    T(tabs, "513 513 513 513 513 513 513 513 256 256 256 256 256 256 256 256 256 256 256 256 256 256 256 256 ");
    T(tabs, "-255 1313 1298 1282 785 785 785 785 784 784 784 784 769 769 769 769 256 256 256 256 256 256 256 ");
    T(tabs, "256 256 256 256 256 256 256 256 256 290 288 -255 1313 1298 1282 769 769 769 769 529 529 529 529 ");
    T(tabs, "529 529 529 529 528 528 528 528 528 528 528 528 512 512 512 512 512 512 512 512 290 288 -253 ");
    T(tabs, "-318 -351 -367 785 785 785 785 784 784 784 784 769 769 769 769 256 256 256 256 256 256 256 256 ");
    T(tabs, "256 256 256 256 256 256 256 256 819 818 547 547 275 275 275 275 561 560 515 546 289 274 288 258 ");
    T(tabs, "-254 -287 1329 1299 1314 1312 1057 1057 1042 1042 1026 1026 784 784 784 784 529 529 529 529 529 ");
    T(tabs, "529 529 529 769 769 769 769 768 768 768 768 563 560 306 306 291 259 -252 -413 -477 -542 1298 ");
    T(tabs, "-575 1041 1041 784 784 784 784 769 769 769 769 256 256 256 256 256 256 256 256 256 256 256 256 ");
    T(tabs, "256 256 256 256 -383 -399 1107 1092 1106 1061 849 849 789 789 1104 1091 773 773 1076 1075 341 ");
    T(tabs, "340 325 309 834 804 577 577 532 532 516 516 832 818 803 816 561 561 531 531 515 546 289 289 288 ");
    T(tabs, "258 -252 -429 -493 -559 1057 1057 1042 1042 529 529 529 529 529 529 529 529 784 784 784 784 769 ");
    T(tabs, "769 769 769 512 512 512 512 512 512 512 512 -382 1077 -415 1106 1061 1104 849 849 789 789 1091 ");
    T(tabs, "1076 1029 1075 834 834 597 581 340 340 339 324 804 833 532 532 832 772 818 803 817 787 816 771 ");
    T(tabs, "290 290 290 290 288 258 -253 -349 -414 -447 -463 1329 1299 -479 1314 1312 1057 1057 1042 1042 ");
    T(tabs, "1026 1026 785 785 785 785 784 784 784 784 769 769 769 769 768 768 768 768 -319 851 821 -335 836 ");
    T(tabs, "850 805 849 341 340 325 336 533 533 579 579 564 564 773 832 578 548 563 516 321 276 306 291 304 ");
    T(tabs, "259 -251 -572 -733 -830 -863 -879 1041 1041 784 784 784 784 769 769 769 769 256 256 256 256 256 ");
    T(tabs, "256 256 256 256 256 256 256 256 256 256 256 -511 -527 -543 1396 1351 1381 1366 1395 1335 1380 ");
    T(tabs, "-559 1334 1138 1138 1063 1063 1350 1392 1031 1031 1062 1062 1364 1363 1120 1120 1333 1348 881 ");
    T(tabs, "881 881 881 375 374 359 373 343 358 341 325 791 791 1123 1122 -703 1105 1045 -719 865 865 790 ");
    T(tabs, "790 774 774 1104 1029 338 293 323 308 -799 -815 833 788 772 818 803 816 322 292 307 320 561 531 ");
    T(tabs, "515 546 289 274 288 258 -251 -525 -605 -685 -765 -831 -846 1298 1057 1057 1312 1282 785 785 785 ");
    T(tabs, "785 784 784 784 784 769 769 769 769 512 512 512 512 512 512 512 512 1399 1398 1383 1367 1382 ");
    T(tabs, "1396 1351 -511 1381 1366 1139 1139 1079 1079 1124 1124 1364 1349 1363 1333 882 882 882 882 807 ");
    T(tabs, "807 807 807 1094 1094 1136 1136 373 341 535 535 881 775 867 822 774 -591 324 338 -671 849 550 ");
    T(tabs, "550 866 864 609 609 293 336 534 534 789 835 773 -751 834 804 308 307 833 788 832 772 562 562 547 ");
    T(tabs, "547 305 275 560 515 290 290 -252 -397 -477 -557 -622 -653 -719 -735 -750 1329 1299 1314 1057 ");
    T(tabs, "1057 1042 1042 1312 1282 1024 1024 785 785 785 785 784 784 784 784 769 769 769 769 -383 1127 ");
    T(tabs, "1141 1111 1126 1140 1095 1110 869 869 883 883 1079 1109 882 882 375 374 807 868 838 881 791 -463 ");
    T(tabs, "867 822 368 263 852 837 836 -543 610 610 550 550 352 336 534 534 865 774 851 821 850 805 593 533 ");
    T(tabs, "579 564 773 832 578 578 548 548 577 577 307 276 306 291 516 560 259 259 -250 -2107 -2507 -2764 ");
    T(tabs, "-2909 -2974 -3007 -3023 1041 1041 1040 1040 769 769 769 769 256 256 256 256 256 256 256 256 256 ");
    T(tabs, "256 256 256 256 256 256 256 -767 -1052 -1213 -1277 -1358 -1405 -1469 -1535 -1550 -1582 -1614 ");
    T(tabs, "-1647 -1662 -1694 -1726 -1759 -1774 -1807 -1822 -1854 -1886 1565 -1919 -1935 -1951 -1967 1731 ");
    T(tabs, "1730 1580 1717 -1983 1729 1564 -1999 1548 -2015 -2031 1715 1595 -2047 1714 -2063 1610 -2079 1609 ");
    T(tabs, "-2095 1323 1323 1457 1457 1307 1307 1712 1547 1641 1700 1699 1594 1685 1625 1442 1442 1322 1322 ");
    T(tabs, "-780 -973 -910 1279 1278 1277 1262 1276 1261 1275 1215 1260 1229 -959 974 974 989 989 -943 735 ");
    T(tabs, "478 478 495 463 506 414 -1039 1003 958 1017 927 942 987 957 431 476 1272 1167 1228 -1183 1256 ");
    T(tabs, "-1199 895 895 941 941 1242 1227 1212 1135 1014 1014 490 489 503 487 910 1013 985 925 863 894 970 ");
    T(tabs, "955 1012 847 -1343 831 755 755 984 909 428 366 754 559 -1391 752 486 457 924 997 698 698 983 893 ");
    T(tabs, "740 740 908 877 739 739 667 667 953 938 497 287 271 271 683 606 590 712 726 574 302 302 738 736 ");
    T(tabs, "481 286 526 725 605 711 636 724 696 651 589 681 666 710 364 467 573 695 466 466 301 465 379 379 ");
    T(tabs, "709 604 665 679 316 316 634 633 436 436 464 269 424 394 452 332 438 363 347 408 393 448 331 422 ");
    T(tabs, "362 407 392 421 346 406 391 376 375 359 1441 1306 -2367 1290 -2383 1337 -2399 -2415 1426 1321 ");
    T(tabs, "-2431 1411 1336 -2447 -2463 -2479 1169 1169 1049 1049 1424 1289 1412 1352 1319 -2495 1154 1154 ");
    T(tabs, "1064 1064 1153 1153 416 390 360 404 403 389 344 374 373 343 358 372 327 357 342 311 356 326 1395 ");
    T(tabs, "1394 1137 1137 1047 1047 1365 1392 1287 1379 1334 1364 1349 1378 1318 1363 792 792 792 792 1152 ");
    T(tabs, "1152 1032 1032 1121 1121 1046 1046 1120 1120 1030 1030 -2895 1106 1061 1104 849 849 789 789 1091 ");
    T(tabs, "1076 1029 1090 1060 1075 833 833 309 324 532 532 832 772 818 803 561 561 531 560 515 546 289 274 ");
    T(tabs, "288 258 -250 -1179 -1579 -1836 -1996 -2124 -2253 -2333 -2413 -2477 -2542 -2574 -2607 -2622 -2655 ");
    T(tabs, "1314 1313 1298 1312 1282 785 785 785 785 1040 1040 1025 1025 768 768 768 768 -766 -798 -830 -862 ");
    T(tabs, "-895 -911 -927 -943 -959 -975 -991 -1007 -1023 -1039 -1055 -1070 1724 1647 -1103 -1119 1631 1767 ");
    T(tabs, "1662 1738 1708 1723 -1135 1780 1615 1779 1599 1677 1646 1778 1583 -1151 1777 1567 1737 1692 1765 ");
    T(tabs, "1722 1707 1630 1751 1661 1764 1614 1736 1676 1763 1750 1645 1598 1721 1691 1762 1706 1582 1761 ");
    T(tabs, "1566 -1167 1749 1629 767 766 751 765 494 494 735 764 719 749 734 763 447 447 748 718 477 506 431 ");
    T(tabs, "491 446 476 461 505 415 430 475 445 504 399 460 489 414 503 383 474 429 459 502 502 746 752 488 ");
    T(tabs, "398 501 473 413 472 486 271 480 270 -1439 -1455 1357 -1471 -1487 -1503 1341 1325 -1519 1489 1463 ");
    T(tabs, "1403 1309 -1535 1372 1448 1418 1476 1356 1462 1387 -1551 1475 1340 1447 1402 1386 -1567 1068 ");
    T(tabs, "1068 1474 1461 455 380 468 440 395 425 410 454 364 467 466 464 453 269 409 448 268 432 1371 1473 ");
    T(tabs, "1432 1417 1308 1460 1355 1446 1459 1431 1083 1083 1401 1416 1458 1445 1067 1067 1370 1457 1051 ");
    T(tabs, "1051 1291 1430 1385 1444 1354 1415 1400 1443 1082 1082 1173 1113 1186 1066 1185 1050 -1967 1158 ");
    T(tabs, "1128 1172 1097 1171 1081 -1983 1157 1112 416 266 375 400 1170 1142 1127 1065 793 793 1169 1033 ");
    T(tabs, "1156 1096 1141 1111 1155 1080 1126 1140 898 898 808 808 897 897 792 792 1095 1152 1032 1125 1110 ");
    T(tabs, "1139 1079 1124 882 807 838 881 853 791 -2319 867 368 263 822 852 837 866 806 865 -2399 851 352 ");
    T(tabs, "262 534 534 821 836 594 594 549 549 593 593 533 533 848 773 579 579 564 578 548 563 276 276 577 ");
    T(tabs, "576 306 291 516 560 305 305 275 259 -251 -892 -2058 -2620 -2828 -2957 -3023 -3039 1041 1041 1040 ");
    T(tabs, "1040 769 769 769 769 256 256 256 256 256 256 256 256 256 256 256 256 256 256 256 256 -511 -527 ");
    T(tabs, "-543 -559 1530 -575 -591 1528 1527 1407 1526 1391 1023 1023 1023 1023 1525 1375 1268 1268 1103 ");
    T(tabs, "1103 1087 1087 1039 1039 1523 -604 815 815 815 815 510 495 509 479 508 463 507 447 431 505 415 ");
    T(tabs, "399 -734 -782 1262 -815 1259 1244 -831 1258 1228 -847 -863 1196 -879 1253 987 987 748 -767 493 ");
    T(tabs, "493 462 477 414 414 686 669 478 446 461 445 474 429 487 458 412 471 1266 1264 1009 1009 799 799 ");
    T(tabs, "-1019 -1276 -1452 -1581 -1677 -1757 -1821 -1886 -1933 -1997 1257 1257 1483 1468 1512 1422 1497 ");
    T(tabs, "1406 1467 1496 1421 1510 1134 1134 1225 1225 1466 1451 1374 1405 1252 1252 1358 1480 1164 1164 ");
    T(tabs, "1251 1251 1238 1238 1389 1465 -1407 1054 1101 -1423 1207 -1439 830 830 1248 1038 1237 1117 1223 ");
    T(tabs, "1148 1236 1208 411 426 395 410 379 269 1193 1222 1132 1235 1221 1116 976 976 1192 1162 1177 1220 ");
    T(tabs, "1131 1191 963 963 -1647 961 780 -1663 558 558 994 993 437 408 393 407 829 978 813 797 947 -1743 ");
    T(tabs, "721 721 377 392 844 950 828 890 706 706 812 859 796 960 948 843 934 874 571 571 -1919 690 555 ");
    T(tabs, "689 421 346 539 539 944 779 918 873 932 842 903 888 570 570 931 917 674 674 -2575 1562 -2591 ");
    T(tabs, "1609 -2607 1654 1322 1322 1441 1441 1696 1546 1683 1593 1669 1624 1426 1426 1321 1321 1639 1680 ");
    T(tabs, "1425 1425 1305 1305 1545 1668 1608 1623 1667 1592 1638 1666 1320 1320 1652 1607 1409 1409 1304 ");
    T(tabs, "1304 1288 1288 1664 1637 1395 1395 1335 1335 1622 1636 1394 1394 1319 1319 1606 1621 1392 1392 ");
    T(tabs, "1137 1137 1137 1137 345 390 360 375 404 373 1047 -2751 -2767 -2783 1062 1121 1046 -2799 1077 ");
    T(tabs, "-2815 1106 1061 789 789 1105 1104 263 355 310 340 325 354 352 262 339 324 1091 1076 1029 1090 ");
    T(tabs, "1060 1075 833 833 788 788 1088 1028 818 818 803 803 561 561 531 531 816 771 546 546 289 274 288 ");
    T(tabs, "258 -253 -317 -381 -446 -478 -509 1279 1279 -811 -1179 -1451 -1756 -1900 -2028 -2189 -2253 -2333 ");
    T(tabs, "-2414 -2445 -2511 -2526 1313 1298 -2559 1041 1041 1040 1040 1025 1025 1024 1024 1022 1007 1021 ");
    T(tabs, "991 1020 975 1019 959 687 687 1018 1017 671 671 655 655 1016 1015 639 639 758 758 623 623 757 ");
    T(tabs, "607 756 591 755 575 754 559 543 543 1009 783 -575 -621 -685 -749 496 -590 750 749 734 748 974 ");
    T(tabs, "989 1003 958 988 973 1002 942 987 957 972 1001 926 986 941 971 956 1000 910 985 925 999 894 970 ");
    T(tabs, "-1071 -1087 -1102 1390 -1135 1436 1509 1451 1374 -1151 1405 1358 1480 1420 -1167 1507 1494 1389 ");
    T(tabs, "1342 1465 1435 1450 1326 1505 1310 1493 1373 1479 1404 1492 1464 1419 428 443 472 397 736 526 ");
    T(tabs, "464 464 486 457 442 471 484 482 1357 1449 1434 1478 1388 1491 1341 1490 1325 1489 1463 1403 1309 ");
    T(tabs, "1477 1372 1448 1418 1433 1476 1356 1462 1387 -1439 1475 1340 1447 1402 1474 1324 1461 1371 1473 ");
    T(tabs, "269 448 1432 1417 1308 1460 -1711 1459 -1727 1441 1099 1099 1446 1386 1431 1401 -1743 1289 1083 ");
    T(tabs, "1083 1160 1160 1458 1445 1067 1067 1370 1457 1307 1430 1129 1129 1098 1098 268 432 267 416 266 ");
    T(tabs, "400 -1887 1144 1187 1082 1173 1113 1186 1066 1050 1158 1128 1143 1172 1097 1171 1081 420 391 ");
    T(tabs, "1157 1112 1170 1142 1127 1065 1169 1049 1156 1096 1141 1111 1155 1080 1126 1154 1064 1153 1140 ");
    T(tabs, "1095 1048 -2159 1125 1110 1137 -2175 823 823 1139 1138 807 807 384 264 368 263 868 838 853 791 ");
    T(tabs, "867 822 852 837 866 806 865 790 -2319 851 821 836 352 262 850 805 849 -2399 533 533 835 820 336 ");
    T(tabs, "261 578 548 563 577 532 532 832 772 562 562 547 547 305 275 560 515 290 290 288 258");
    n := 0;
    T(c32, "130 162 193 209 44 28 76 140 9 9 9 9 9 9 9 9 190 254 222 238 126 94 157 157 109 61 173 205");
    n := 0;
    T(c33, "252 236 220 204 188 172 156 140 124 108 92 76 60 44 28 12");
    n := 0;
    T(tabAt, "0 32 64 98 0 132 180 218 292 364 426 538 648 746 0 1126 1460 1460 1460 1460 1460 1460 1460 1460 ");
    T(tabAt, "1842 1842 1842 1842 1842 1842 1842 1842");
    n := 0;
    T(linb, "0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 1 2 3 4 6 8 10 13 4 5 6 7 8 9 11 13");
    n := 0;
    T(sfb[0], "6 6 6 6 6 6 8 10 12 14 16 20 24 28 32 38 46 52 60 68 58 54 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0");
    n := 0;
    T(sfb[1], "12 12 12 12 12 12 16 20 24 28 32 40 48 56 64 76 90 2 2 2 2 2 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0");
    n := 0;
    T(sfb[2], "6 6 6 6 6 6 8 10 12 14 16 20 24 28 32 38 46 52 60 68 58 54 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0");
    n := 0;
    T(sfb[3], "6 6 6 6 6 6 8 10 12 14 16 18 22 26 32 38 46 54 62 70 76 36 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0");
    n := 0;
    T(sfb[4], "6 6 6 6 6 6 8 10 12 14 16 20 24 28 32 38 46 52 60 68 58 54 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0");
    n := 0;
    T(sfb[5], "4 4 4 4 4 4 6 6 8 8 10 12 16 20 24 28 34 42 50 54 76 158 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0");
    n := 0;
    T(sfb[6], "4 4 4 4 4 4 6 6 6 8 10 12 16 18 22 28 34 40 46 54 54 192 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0");
    n := 0;
    T(sfb[7], "4 4 4 4 4 4 6 6 8 10 12 16 20 24 30 38 46 56 68 84 102 26 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0");
    n := 0;
    T(sfb[8], "4 4 4 4 4 4 4 4 4 6 6 6 8 8 8 10 10 10 12 12 12 14 14 14 18 18 18 24 24 24 30 30 30 40 40 40 18 ");
    T(sfb[8], "18 18 0");
    n := 0;
    T(sfb[9], "8 8 8 8 8 8 8 8 8 12 12 12 16 16 16 20 20 20 24 24 24 28 28 28 36 36 36 2 2 2 2 2 2 2 2 2 26 26 ");
    T(sfb[9], "26 0");
    n := 0;
    T(sfb[10], "4 4 4 4 4 4 4 4 4 6 6 6 6 6 6 8 8 8 10 10 10 14 14 14 18 18 18 26 26 26 32 32 32 42 42 42 18 18 ");
    T(sfb[10], "18 0");
    n := 0;
    T(sfb[11], "4 4 4 4 4 4 4 4 4 6 6 6 8 8 8 10 10 10 12 12 12 14 14 14 18 18 18 24 24 24 32 32 32 44 44 44 12 ");
    T(sfb[11], "12 12 0");
    n := 0;
    T(sfb[12], "4 4 4 4 4 4 4 4 4 6 6 6 8 8 8 10 10 10 12 12 12 14 14 14 18 18 18 24 24 24 30 30 30 40 40 40 18 ");
    T(sfb[12], "18 18 0");
    n := 0;
    T(sfb[13], "4 4 4 4 4 4 4 4 4 4 4 4 6 6 6 8 8 8 10 10 10 12 12 12 14 14 14 18 18 18 22 22 22 30 30 30 56 56 ");
    T(sfb[13], "56 0");
    n := 0;
    T(sfb[14], "4 4 4 4 4 4 4 4 4 4 4 4 6 6 6 6 6 6 10 10 10 12 12 12 14 14 14 16 16 16 20 20 20 26 26 26 66 66 ");
    T(sfb[14], "66 0");
    n := 0;
    T(sfb[15], "4 4 4 4 4 4 4 4 4 4 4 4 6 6 6 8 8 8 12 12 12 16 16 16 20 20 20 26 26 26 34 34 34 42 42 42 12 12 ");
    T(sfb[15], "12 0");
    n := 0;
    T(sfb[16], "6 6 6 6 6 6 6 6 6 8 8 8 10 10 10 12 12 12 14 14 14 18 18 18 24 24 24 30 30 30 40 40 40 18 18 18 ");
    T(sfb[16], "0 0 0 0");
    n := 0;
    T(sfb[17], "12 12 12 4 4 4 8 8 8 12 12 12 16 16 16 20 20 20 24 24 24 28 28 28 36 36 36 2 2 2 2 2 2 2 2 2 26 ");
    T(sfb[17], "26 26 0");
    n := 0;
    T(sfb[18], "6 6 6 6 6 6 6 6 6 6 6 6 8 8 8 10 10 10 14 14 14 18 18 18 26 26 26 32 32 32 42 42 42 18 18 18 0 0 ");
    T(sfb[18], "0 0");
    n := 0;
    T(sfb[19], "6 6 6 6 6 6 6 6 6 8 8 8 10 10 10 12 12 12 14 14 14 18 18 18 24 24 24 32 32 32 44 44 44 12 12 12 ");
    T(sfb[19], "0 0 0 0");
    n := 0;
    T(sfb[20], "6 6 6 6 6 6 6 6 6 8 8 8 10 10 10 12 12 12 14 14 14 18 18 18 24 24 24 30 30 30 40 40 40 18 18 18 ");
    T(sfb[20], "0 0 0 0");
    n := 0;
    T(sfb[21], "4 4 4 4 4 4 6 6 4 4 4 6 6 6 8 8 8 10 10 10 12 12 12 14 14 14 18 18 18 22 22 22 30 30 30 56 56 56 ");
    T(sfb[21], "0 0");
    n := 0;
    T(sfb[22], "4 4 4 4 4 4 6 6 4 4 4 6 6 6 6 6 6 10 10 10 12 12 12 14 14 14 16 16 16 20 20 20 26 26 26 66 66 66 ");
    T(sfb[22], "0 0");
    n := 0;
    T(sfb[23], "4 4 4 4 4 4 6 6 4 4 4 6 6 6 8 8 8 12 12 12 16 16 16 20 20 20 26 26 26 34 34 34 42 42 42 12 12 12 ");
    T(sfb[23], "0 0");
    n := 0;
    T(parts[0], "6 5 5 5 6 5 5 5 6 5 7 3 11 10 0 0 7 7 7 0 6 6 6 3 8 8 5 0");
    n := 0;
    T(parts[1], "8 9 6 12 6 9 9 9 6 9 12 6 15 18 0 0 6 15 12 0 6 12 9 6 6 18 9 0");
    n := 0;
    T(parts[2], "9 9 6 12 9 9 9 9 9 9 12 6 18 18 0 0 12 12 12 0 12 9 9 6 15 12 9 0");
    n := 0;
    T(scfc, "0 1 2 3 12 5 6 7 9 10 11 13 14 15 18 19");
    n := 0;
    T(gmod, "5 5 4 4 5 5 4 1 4 3 1 1 5 6 6 1 4 4 4 1 4 3 1 1");
    n := 0;
    T(preamp, "1 1 1 1 2 2 3 3 3 2");
    n := 0;
    TR(aa, "85749293 88174200 94962865 98331459 99551782 99916056 99989920 99999316 51449576 47173197 ");
    TR(aa, "31337745 18191320 9457419 4096558 1419856 369997");
    n := 0;
    TR(twid9, "73727734 79335334 84339145 88701083 92387953 95371695 97629601 99144486 99904822 67559021 ");
    TR(twid9, "60876143 53729961 46174861 38268343 30070580 21643961 13052619 4361938");
    n := 0;
    TR(twid3, "79335334 92387953 99144486 60876143 38268343 13052619");
    n := 0;
    TR(window, "99904822 99144486 97629601 95371695 92387953 88701083 84339145 79335334 73727734 4361938 ");
    TR(window, "13052619 21643961 30070580 38268343 46174861 53729961 60876143 67559021 100000000 100000000 ");
    TR(window, "100000000 100000000 100000000 100000000 99144486 92387953 79335334 0 0 0 0 0 0 13052619 38268343 ");
    TR(window, "60876143");
    n := 0;
    TR(sec, "1019000816 50060302 50241929 340760851 50547093 52249861 205778098 51544732 56694406 148416460 ");
    TR(sec, "53104258 64682180 116943991 55310392 78815460 97256821 58293498 106067765 83934963 62250412 ");
    TR(sec, "172244716 74453628 67480832 510114861");
    n := 0;
    T(win, "-1 26 -31 208 218 401 -519 2063 2000 4788 -5517 7134 5959 35640 -39336 74992 -1 24 -35 202 222 ");
    T(win, "347 -581 2080 1952 4425 -5879 7640 5288 33791 -41176 74856 -1 21 -38 196 225 294 -645 2087 1893 ");
    T(win, "4063 -6237 8092 4561 31947 -43006 74630 -1 19 -41 190 227 244 -711 2085 1822 3705 -6589 8492 ");
    T(win, "3776 30112 -44821 74313 -1 17 -45 183 228 197 -779 2075 1739 3351 -6935 8840 2935 28289 -46617 ");
    T(win, "73908 -1 16 -49 176 228 153 -848 2057 1644 3004 -7271 9139 2037 26482 -48390 73415 -2 14 -53 169 ");
    T(win, "227 111 -919 2032 1535 2663 -7597 9389 1082 24694 -50137 72835 -2 13 -58 161 224 72 -991 2001 ");
    T(win, "1414 2330 -7910 9592 70 22929 -51853 72169 -2 11 -63 154 221 36 -1064 1962 1280 2006 -8209 9750 ");
    T(win, "-998 21189 -53534 71420 -2 10 -68 147 215 2 -1137 1919 1131 1692 -8491 9863 -2122 19478 -55178 ");
    T(win, "70590 -3 9 -73 139 208 -29 -1210 1870 970 1388 -8755 9935 -3300 17799 -56778 69679 -3 8 -79 132 ");
    T(win, "200 -57 -1283 1817 794 1095 -8998 9966 -4533 16155 -58333 68692 -4 7 -85 125 189 -83 -1356 1759 ");
    T(win, "605 814 -9219 9959 -5818 14548 -59838 67629 -4 7 -91 117 177 -106 -1428 1698 402 545 -9416 9916 ");
    T(win, "-7154 12980 -61289 66494 -5 6 -97 111 163 -127 -1498 1634 185 288 -9585 9838 -8540 11455 -62684 ");
    T(win, "65290");
    n := 0;
    TR(pan, "0 100000000 21132487 78867513 36602540 63397460 50000000 50000000 63397460 36602540 78867513 ");
    TR(pan, "21132487 100000000 0");
    two[0] := 1; FOR k := 1 TO 24 DO two[k] := two[k - 1] * 2 END;
    r := 1.0; f := 1.189207115002721; FOR k := 600 TO 699 DO q2[k] := r; r := r * f END;
    r := 1.0; FOR k := 600 TO 0 BY -1 DO q2[k] := r; r := r / f END;
    FOR k := 0 TO 128 DO   (* k ^ (4/3), by Newton: r ^ 3 = k ^ 4 *)
      f := FLT(k); r := f * 2.0 + 1.0; IF k = 0 THEN r := 0.0 ELSE n := 0; WHILE n < 60 DO r := r - (r - f * f / r * (f * f / r)) / 3.0; INC(n) END END; pow43[16 + k] := r
    END;
    FOR k := 0 TO 15 DO pow43[k] := -pow43[16 + k] END
  END Tables;

BEGIN Tables; Reset; rate := 44100; channels := 2; kbps := 0
END Mp31.
