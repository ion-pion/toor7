MODULE Aac1;  (* AAC 1 (25 Dec 2026, Toor7-100): the sound of a film (ISO/IEC 14496-3), for Nora and Juno: AAC-LC, 1 to 8 channels.
     Of the "HE" kinds only the plain part is played (the deep half of the tones). Config takes the AudioSpecificConfig; Frame a frame (1024 samples a channel).
     Whatever the bytes say, nothing here reads or writes outside its arrays.
     Pion & Claude, 25.12.2026 *)

  IMPORT Math, AacT1;

  CONST
    RB = 16384;           (* the longest frame, in bytes *)
    CH = 8;               (* channels *)
    PI = 3.14159265358979323846;

  VAR
    r: ARRAY RB + 16 OF CHAR; n, p: INTEGER; bad*: BOOLEAN;
    rate*, chans*: INTEGER;       (* samples a second; channels in the last frame *)
    why*: INTEGER;                (* 0; 1 another kind of AAC *)
    sfi: INTEGER;                 (* 0 .. 12: the row of the rate *)
    out*: ARRAY CH * 1024 OF REAL;    (* the samples, -32768 .. 32767, a channel after the other *)
    (* the codes *)
    fast: ARRAY 12 * 512 OF INTEGER;   (* 9 bits: length * 1024 + value *)
    base, first: ARRAY 12 * 20 OF INTEGER;
    (* one channel, two for a pair *)
    seq, shape: ARRAY 2 OF INTEGER; maxSfb, groups: ARRAY 2 OF INTEGER; glen: ARRAY 2 * 8 OF INTEGER;
    cb: ARRAY 2 * 8 * 52 OF INTEGER; sf: ARRAY 2 * 8 * 52 OF INTEGER;
    x: ARRAY 2 * 1024 OF REAL;
    q: ARRAY 1024 OF INTEGER;
    tnsN: ARRAY 2 * 8 OF INTEGER; tnsLen, tnsOrd, tnsDir: ARRAY 2 * 8 * 4 OF INTEGER; tnsC: ARRAY 2 * 8 * 4 * 32 OF REAL;
    ms: ARRAY 8 * 52 OF BOOLEAN; msOn: INTEGER;
    npulse, pstart: INTEGER; poff, pamp: ARRAY 4 OF INTEGER;
    (* from frame to frame *)
    over: ARRAY CH * 1024 OF REAL; shapeWas: ARRAY CH OF INTEGER;
    seed: INTEGER;
    (* tables *)
    p43: ARRAY 8192 OF REAL; p2: ARRAY 400 OF REAL;             (* v ^ (4 / 3); 2 ^ ((i - 200) / 4) *)
    win: ARRAY 2 * 1024 OF REAL; winS: ARRAY 2 * 128 OF REAL;   (* the rising halves: 0 sine, 1 Kaiser-Bessel *)
    tcL, tsL: ARRAY 512 OF REAL; tcS, tsS: ARRAY 64 OF REAL;    (* the turns of the transform *)
    fc, fs: ARRAY 256 OF REAL;                                  (* cos, sin (2 pi k / 512) *)
    re, im: ARRAY 512 OF REAL; w: ARRAY 2048 OF REAL; tmp: ARRAY 2048 OF REAL;

  PROCEDURE Min(a, b: INTEGER): INTEGER; BEGIN IF b < a THEN a := b END RETURN a END Min;
  PROCEDURE Max(a, b: INTEGER): INTEGER; BEGIN IF b > a THEN a := b END RETURN a END Max;

  (* ---------- the bits ---------- *)

  PROCEDURE Show(k: INTEGER): INTEGER;   (* 1 .. 25 *)
    VAR a, v: INTEGER;
  BEGIN
    a := p DIV 8; IF a > n THEN a := n + 4 END;
    v := LSL(ORD(r[a]), 24) + ORD(r[a + 1]) * 65536 + ORD(r[a + 2]) * 256 + ORD(r[a + 3]); v := LSL(v, p MOD 8)
    RETURN ASR(ASR(v, 2) MOD 40000000H, 30 - k)
  END Show;

  PROCEDURE Bits(k: INTEGER): INTEGER;   (* 0 .. 24 *)
    VAR v: INTEGER;
  BEGIN v := 0; IF k > 0 THEN v := Show(k); p := p + k; IF p > n * 8 THEN bad := TRUE; p := Min(p, n * 8 + 32) END END
    RETURN v
  END Bits;

  PROCEDURE Code(b: INTEGER): INTEGER;   (* a value of the book b *)
    VAR v, l, c, k: INTEGER;
  BEGIN
    v := fast[b * 512 + Show(9)];
    IF v > 0 THEN p := p + v DIV 1024; v := v MOD 1024
    ELSE
      c := Show(19); l := 10; k := -1;
      WHILE (l <= 19) & (k < 0) DO
        k := ASR(c, 19 - l) - first[b * 20 + l]; IF (k < 0) OR (k >= AacT1.cnt[b * 19 + l - 1]) THEN k := -1; INC(l) END
      END;
      IF k < 0 THEN bad := TRUE; v := 0 ELSE p := p + l; v := AacT1.sym[base[b * 20 + l] + k] END
    END;
    IF p > n * 8 THEN bad := TRUE; p := Min(p, n * 8 + 32) END
    RETURN v
  END Code;

  (* ---------- the head ---------- *)

  PROCEDURE RateOf(i: INTEGER): INTEGER;
    VAR v: INTEGER;
  BEGIN
    CASE i OF 0: v := 96000 | 1: v := 88200 | 2: v := 64000 | 3: v := 48000 | 4: v := 44100 | 5: v := 32000 | 6: v := 24000 | 7: v := 22050 | 8: v := 16000
    | 9: v := 12000 | 10: v := 11025 | 11: v := 8000 | 12: v := 7350 ELSE v := 44100 END
    RETURN v
  END RateOf;

  PROCEDURE Forget*;   (* a jump in the film *)
    VAR i: INTEGER;
  BEGIN FOR i := 0 TO CH * 1024 - 1 DO over[i] := 0.0 END; FOR i := 0 TO CH - 1 DO shapeWas[i] := 0 END
  END Forget;

  PROCEDURE Load(b: ARRAY OF CHAR; at, len: INTEGER);
    VAR i: INTEGER;
  BEGIN
    n := 0; p := 0; bad := FALSE;
    IF (at >= 0) & (len > 0) & (at + len <= LEN(b)) THEN n := Min(len, RB); FOR i := 0 TO n - 1 DO r[i] := b[at + i] END END;
    FOR i := 0 TO 15 DO r[n + i] := 0X END
  END Load;

  PROCEDURE Config*(b: ARRAY OF CHAR; at, len: INTEGER): BOOLEAN;   (* the AudioSpecificConfig *)
    VAR k, i: INTEGER;
  BEGIN
    Load(b, at, len); why := 0;
    k := Bits(5); IF k = 31 THEN k := 32 + Bits(6) END;
    sfi := Bits(4); IF sfi = 15 THEN rate := Bits(24) ELSE rate := RateOf(sfi) END; chans := Bits(4);
    IF (k = 5) OR (k = 29) THEN i := Bits(4); IF i = 15 THEN i := Bits(24) END; k := Bits(5); IF k = 31 THEN k := 32 + Bits(6) END END;
    IF k # 2 THEN why := 1 ELSIF Bits(1) = 1 THEN why := 1 END;   (* 960 samples a frame: not here *)
    IF (rate < 4000) OR (rate > 96000) THEN rate := 44100 END;
    IF sfi > 12 THEN   (* the row nearest to an unusual rate *)
      IF rate >= 92017 THEN sfi := 0 ELSIF rate >= 75132 THEN sfi := 1 ELSIF rate >= 55426 THEN sfi := 2 ELSIF rate >= 46009 THEN sfi := 3 ELSIF rate >= 37566 THEN sfi := 4
      ELSIF rate >= 27713 THEN sfi := 5 ELSIF rate >= 23004 THEN sfi := 6 ELSIF rate >= 18783 THEN sfi := 7 ELSIF rate >= 13856 THEN sfi := 8 ELSIF rate >= 11502 THEN sfi := 9
      ELSIF rate >= 9391 THEN sfi := 10 ELSE sfi := 11 END
    END;
    Forget; bad := FALSE
    RETURN why = 0
  END Config;

  PROCEDURE LongRow(): INTEGER;
    VAR v: INTEGER;
  BEGIN IF sfi < 2 THEN v := 0 ELSIF sfi = 2 THEN v := 1 ELSIF sfi < 5 THEN v := 2 ELSIF sfi = 5 THEN v := 3 ELSIF sfi < 8 THEN v := 4 ELSIF sfi < 11 THEN v := 5 ELSE v := 6 END
    RETURN v
  END LongRow;

  PROCEDURE ShortRow(): INTEGER;
    VAR v: INTEGER;
  BEGIN IF sfi < 3 THEN v := 7 ELSIF sfi < 6 THEN v := 8 ELSIF sfi < 8 THEN v := 9 ELSIF sfi < 11 THEN v := 10 ELSE v := 11 END
    RETURN v
  END ShortRow;

  PROCEDURE Row(c: INTEGER): INTEGER;
    VAR v: INTEGER;
  BEGIN IF seq[c] = 2 THEN v := ShortRow() ELSE v := LongRow() END
    RETURN v
  END Row;

  (* ---------- one channel ---------- *)

  PROCEDURE Info(c: INTEGER);   (* ics_info *)
    VAR g, i: INTEGER;
  BEGIN
    i := Bits(1); seq[c] := Bits(2); shape[c] := Bits(1); FOR i := 0 TO 7 DO glen[c * 8 + i] := 1 END;
    IF seq[c] = 2 THEN
      maxSfb[c] := Bits(4); g := 0; FOR i := 0 TO 6 DO IF Bits(1) = 1 THEN INC(glen[c * 8 + g]) ELSE INC(g) END END; groups[c] := g + 1
    ELSE maxSfb[c] := Bits(6); groups[c] := 1; IF Bits(1) = 1 THEN why := 1; bad := TRUE END
    END;
    IF maxSfb[c] > AacT1.nswb[Row(c)] THEN maxSfb[c] := AacT1.nswb[Row(c)]; bad := TRUE END
  END Info;

  PROCEDURE Sections(c: INTEGER);
    VAR g, k, i, b, l, e, w0: INTEGER;
  BEGIN
    IF seq[c] = 2 THEN w0 := 3; e := 7 ELSE w0 := 5; e := 31 END;
    FOR g := 0 TO groups[c] - 1 DO
      k := 0;
      WHILE (k < maxSfb[c]) & ~bad DO
        b := Bits(4); l := 0; i := Bits(w0); WHILE (i = e) & ~bad DO l := l + e; i := Bits(w0) END; l := l + i;
        IF (k + l > maxSfb[c]) OR (b = 12) THEN bad := TRUE; l := maxSfb[c] - k; b := 0 END;
        IF l = 0 THEN IF b > 15 THEN bad := TRUE END END;
        FOR i := k TO k + l - 1 DO cb[(c * 8 + g) * 52 + i] := b END; k := k + l
      END
    END
  END Sections;

  PROCEDURE Factors(c, global: INTEGER);
    VAR g, k, b, noise, side, o: INTEGER; firstN: BOOLEAN;
  BEGIN
    noise := global - 90; side := 0; firstN := TRUE;
    FOR g := 0 TO groups[c] - 1 DO
      FOR k := 0 TO maxSfb[c] - 1 DO
        o := (c * 8 + g) * 52 + k; b := cb[o];
        IF bad OR (b = 0) THEN sf[o] := 0; IF bad THEN cb[o] := 0 END
        ELSIF b >= 14 THEN side := side + Code(11) - 60; sf[o] := side
        ELSIF b = 13 THEN IF firstN THEN noise := noise + Bits(9) - 256; firstN := FALSE ELSE noise := noise + Code(11) - 60 END; sf[o] := noise
        ELSE global := global + Code(11) - 60; IF (global < 0) OR (global > 255) THEN bad := TRUE; global := 100 END; sf[o] := global
        END
      END
    END
  END Factors;

  PROCEDURE Q4(e: INTEGER): REAL;   (* 2 ^ (e / 4) *)
  BEGIN IF e < -200 THEN e := -200 ELSIF e > 199 THEN e := 199 END
    RETURN p2[e + 200]
  END Q4;

  PROCEDURE Tns(c: INTEGER);
    VAR w0, f, i, k, o, nb, lb, ob, res, back, v, cc: INTEGER; t, u: REAL; a, b: ARRAY 34 OF REAL; tc: ARRAY 34 OF REAL;
  BEGIN
    IF seq[c] = 2 THEN w0 := 8; nb := 1; lb := 4; ob := 3 ELSE w0 := 1; nb := 2; lb := 6; ob := 5 END;
    FOR k := 0 TO w0 - 1 DO
      tnsN[c * 8 + k] := Bits(nb);
      IF tnsN[c * 8 + k] > 0 THEN
        res := Bits(1) + 3;
        FOR f := 0 TO tnsN[c * 8 + k] - 1 DO
          o := (c * 8 + k) * 4 + f; tnsLen[o] := Bits(lb); v := Bits(ob); IF v > 20 THEN bad := TRUE; v := 0 END; tnsOrd[o] := v; back := 0;
          IF v > 0 THEN
            tnsDir[o] := Bits(1); back := Bits(1);
            FOR i := 0 TO v - 1 DO
              cc := Bits(res - back); IF cc >= LSL(1, res - back - 1) THEN cc := cc - LSL(1, res - back) END;
              IF cc >= 0 THEN u := (FLT(LSL(1, res - 1)) - 0.5) / (PI / 2.0) ELSE u := (FLT(LSL(1, res - 1)) + 0.5) / (PI / 2.0) END;
              tc[i] := Math.sin(FLT(cc) / u)
            END;
            a[0] := 1.0;
            FOR cc := 1 TO v DO
              t := tc[cc - 1]; FOR i := 1 TO cc - 1 DO b[i] := a[i] + t * a[cc - i] END; FOR i := 1 TO cc - 1 DO a[i] := b[i] END; a[cc] := t
            END;
            FOR i := 1 TO v DO tnsC[o * 32 + i] := a[i] END
          END
        END
      END
    END
  END Tns;

  PROCEDURE Esc(v: INTEGER): INTEGER;
    VAR k: INTEGER;
  BEGIN
    IF v = 16 THEN k := 4; WHILE (k < 13) & (Bits(1) = 1) DO INC(k) END; IF k >= 13 THEN bad := TRUE; k := 12 END; v := LSL(1, k) + Bits(k) END
    RETURN v
  END Esc;

  PROCEDURE Noise(c, g, k, w0, row: INTEGER);   (* a band of hiss, as loud as asked *)
    VAR j, i, a, e: INTEGER; s, v: REAL;
  BEGIN
    FOR j := 0 TO glen[c * 8 + g] - 1 DO
      a := c * 1024 + (w0 + j) * 128 + AacT1.swb[row * 52 + k]; e := c * 1024 + (w0 + j) * 128 + AacT1.swb[row * 52 + k + 1] - 1; s := 0.0;
      FOR i := a TO e DO seed := seed * 1664525 + 1013904223; v := FLT(ASR(seed, 8)); x[i] := v; s := s + v * v END;
      IF s > 0.0 THEN s := Q4(sf[(c * 8 + g) * 52 + k]) / Math.sqrt(s) END;
      FOR i := a TO e DO x[i] := x[i] * s END
    END
  END Noise;

  PROCEDURE Spectrum(c: INTEGER);   (* the quantised lines into x[c * 1024 ..], with their gains *)
    VAR g, k, b, j, i, a, e, o, row, v, y, z, u, t, w0, s: INTEGER; f: REAL;
  BEGIN
    row := Row(c); FOR i := 0 TO 1023 DO q[i] := 0; x[c * 1024 + i] := 0.0 END; w0 := 0;
    FOR g := 0 TO groups[c] - 1 DO
      FOR k := 0 TO maxSfb[c] - 1 DO
        o := (c * 8 + g) * 52 + k; b := cb[o];
        IF (b > 0) & (b < 12) THEN
          FOR j := 0 TO glen[c * 8 + g] - 1 DO
            a := (w0 + j) * 128 + AacT1.swb[row * 52 + k]; e := (w0 + j) * 128 + AacT1.swb[row * 52 + k + 1];
            WHILE (a < e) & ~bad DO
              v := Code(b - 1);
              IF b < 5 THEN
                z := v DIV 27; y := v DIV 9 MOD 3; u := v DIV 3 MOD 3; t := v MOD 3;
                IF b < 3 THEN DEC(z); DEC(y); DEC(u); DEC(t)
                ELSE
                  IF (z # 0) & (Bits(1) = 1) THEN z := -z END; IF (y # 0) & (Bits(1) = 1) THEN y := -y END;
                  IF (u # 0) & (Bits(1) = 1) THEN u := -u END; IF (t # 0) & (Bits(1) = 1) THEN t := -t END
                END;
                q[a] := z; q[a + 1] := y; q[a + 2] := u; q[a + 3] := t; a := a + 4
              ELSE
                IF b < 7 THEN z := v DIV 9 - 4; y := v MOD 9 - 4
                ELSE
                  IF b < 9 THEN z := v DIV 8; y := v MOD 8 ELSIF b < 11 THEN z := v DIV 13; y := v MOD 13 ELSE z := v DIV 17; y := v MOD 17 END;
                  s := 0; IF (z # 0) & (Bits(1) = 1) THEN s := 1 END; IF (y # 0) & (Bits(1) = 1) THEN s := s + 2 END;
                  IF b = 11 THEN z := Esc(z); y := Esc(y) END;
                  IF ODD(s) THEN z := -z END; IF s >= 2 THEN y := -y END
                END;
                q[a] := z; q[a + 1] := y; a := a + 2
              END
            END
          END
        END
      END;
      w0 := w0 + glen[c * 8 + g]
    END;
    IF (npulse > 0) & (seq[c] # 2) THEN
      a := AacT1.swb[row * 52 + Min(pstart, 51)]; 
      FOR i := 0 TO npulse - 1 DO a := a + poff[i]; IF a < 1024 THEN IF q[a] > 0 THEN q[a] := q[a] + pamp[i] ELSE q[a] := q[a] - pamp[i] END END END
    END;
    w0 := 0;
    FOR g := 0 TO groups[c] - 1 DO
      FOR k := 0 TO maxSfb[c] - 1 DO
        o := (c * 8 + g) * 52 + k; b := cb[o];
        IF (b > 0) & (b < 12) THEN
          f := Q4(sf[o] - 100);
          FOR j := 0 TO glen[c * 8 + g] - 1 DO
            FOR i := (w0 + j) * 128 + AacT1.swb[row * 52 + k] TO (w0 + j) * 128 + AacT1.swb[row * 52 + k + 1] - 1 DO
              v := q[i]; IF v > 0 THEN x[c * 1024 + i] := p43[v MOD 8192] * f ELSIF v < 0 THEN x[c * 1024 + i] := -p43[(-v) MOD 8192] * f END
            END
          END
        ELSIF b = 13 THEN Noise(c, g, k, w0, row)
        END
      END;
      w0 := w0 + glen[c * 8 + g]
    END
  END Spectrum;

  PROCEDURE Channel(c: INTEGER; common: BOOLEAN);
    VAR g, i: INTEGER;
  BEGIN
    g := Bits(8); IF ~common THEN Info(c) END; Sections(c); Factors(c, g);
    npulse := 0; FOR i := 0 TO 7 DO tnsN[c * 8 + i] := 0 END;
    IF Bits(1) = 1 THEN npulse := Bits(2) + 1; pstart := Bits(6); FOR i := 0 TO npulse - 1 DO poff[i] := Bits(5); pamp[i] := Bits(4) END; IF seq[c] = 2 THEN bad := TRUE END END;
    IF Bits(1) = 1 THEN Tns(c) END;
    IF Bits(1) = 1 THEN why := 1; bad := TRUE END;
    Spectrum(c)
  END Channel;

  PROCEDURE Shape(c: INTEGER);   (* the filters over the lines *)
    VAR k, f, top, bot, o, i, a, e, m, nb, row, maxB, j, d: INTEGER; s: REAL;
  BEGIN
    row := Row(c); nb := AacT1.nswb[row];
    IF seq[c] = 2 THEN
      IF sfi < 2 THEN maxB := 9 ELSIF sfi = 2 THEN maxB := 10 ELSE maxB := 14 END
    ELSE CASE sfi OF 0, 1: maxB := 31 | 2: maxB := 34 | 3: maxB := 40 | 4: maxB := 42 | 5: maxB := 51 | 6, 7: maxB := 46 | 8, 9, 10: maxB := 42 ELSE maxB := 39 END
    END;
    maxB := Min(maxB, maxSfb[c]);
    FOR k := 0 TO 7 DO
      bot := nb;
      FOR f := 0 TO tnsN[c * 8 + k] - 1 DO
        o := (c * 8 + k) * 4 + f; top := bot; bot := Max(top - tnsLen[o], 0); m := tnsOrd[o];
        IF m > 0 THEN
          a := c * 1024 + k * 128 + AacT1.swb[row * 52 + Min(bot, maxB)]; e := c * 1024 + k * 128 + AacT1.swb[row * 52 + Min(top, maxB)] - 1;
          IF e >= a THEN
            d := 1; IF tnsDir[o] = 1 THEN i := a; a := e; e := i; d := -1 END;
            i := 0;
            WHILE i <= ABS(e - a) DO
              s := x[a + i * d]; FOR j := 1 TO Min(m, i) DO s := s - tnsC[o * 32 + j] * x[a + (i - j) * d] END; x[a + i * d] := s; INC(i)
            END
          END
        END
      END
    END
  END Shape;

  (* ---------- from lines to samples ---------- *)

  PROCEDURE Fft(m: INTEGER);   (* m = 64 or 512 points in re, im; e ^ (+i ..) *)
    VAR i, j, k, h, st, a, b, z: INTEGER; tr, ti, c, s: REAL;
  BEGIN
    j := 0;
    FOR i := 1 TO m - 1 DO
      k := m DIV 2; WHILE j >= k DO j := j - k; k := k DIV 2 END; j := j + k;
      IF i < j THEN tr := re[i]; re[i] := re[j]; re[j] := tr; ti := im[i]; im[i] := im[j]; im[j] := ti END
    END;
    h := 1;
    WHILE h < m DO
      st := 256 DIV h; z := h * 2;
      FOR k := 0 TO h - 1 DO
        c := fc[k * st]; s := fs[k * st]; a := k;
        WHILE a < m DO
          b := a + h; tr := re[b] * c - im[b] * s; ti := re[b] * s + im[b] * c;
          re[b] := re[a] - tr; im[b] := im[a] - ti; re[a] := re[a] + tr; im[a] := im[a] + ti; a := a + z
        END
      END;
      h := z
    END
  END Fft;

  PROCEDURE Back(at, m, to: INTEGER; tc, ts: ARRAY OF REAL);   (* m = 1024 or 128 lines from x[at] -> 2 m samples in tmp[to ..] *)
    VAR k, q4, q8: INTEGER; a, b, s: REAL;
  BEGIN
    q4 := m DIV 2; q8 := m DIV 4; s := 1.0 / FLT(m);
    FOR k := 0 TO q4 - 1 DO a := x[at + 2 * k]; b := x[at + m - 1 - 2 * k]; im[k] := a * tc[k] + b * ts[k]; re[k] := b * tc[k] - a * ts[k] END;
    Fft(q4);
    FOR k := 0 TO q4 - 1 DO a := im[k] * tc[k] + re[k] * ts[k]; b := re[k] * tc[k] - im[k] * ts[k]; im[k] := a * s; re[k] := b * s END;
    FOR k := 0 TO q8 - 1 DO
      tmp[to + 2 * k] := im[q8 + k]; tmp[to + 1 + 2 * k] := -re[q8 - 1 - k]; tmp[to + q4 + 2 * k] := re[k]; tmp[to + q4 + 1 + 2 * k] := -im[q4 - 1 - k];
      tmp[to + m + 2 * k] := re[q8 + k]; tmp[to + m + 1 + 2 * k] := -im[q8 - 1 - k]; tmp[to + m + q4 + 2 * k] := -im[k]; tmp[to + m + q4 + 1 + 2 * k] := re[q4 - 1 - k]
    END
  END Back;

  PROCEDURE Sound(c, ch: INTEGER);   (* the lines of c -> out[ch * 1024 ..], with what was left from the frame before *)
    VAR i, k, a, b, o, s: INTEGER;
  BEGIN
    a := shapeWas[ch]; b := shape[c]; s := seq[c]; o := ch * 1024;
    IF s = 2 THEN
      FOR i := 0 TO 2047 DO w[i] := 0.0 END;
      FOR k := 0 TO 7 DO
        Back(c * 1024 + k * 128, 128, 0, tcS, tsS); IF k > 0 THEN a := b END;
        FOR i := 0 TO 127 DO
          w[448 + k * 128 + i] := w[448 + k * 128 + i] + tmp[i] * winS[a * 128 + i];
          w[448 + k * 128 + 128 + i] := w[448 + k * 128 + 128 + i] + tmp[128 + i] * winS[b * 128 + 127 - i]
        END
      END
    ELSE
      Back(c * 1024, 1024, 0, tcL, tsL);
      IF s = 3 THEN
        FOR i := 0 TO 447 DO w[i] := 0.0 END; FOR i := 0 TO 127 DO w[448 + i] := tmp[448 + i] * winS[a * 128 + i] END; FOR i := 576 TO 1023 DO w[i] := tmp[i] END
      ELSE FOR i := 0 TO 1023 DO w[i] := tmp[i] * win[a * 1024 + i] END
      END;
      IF s = 1 THEN
        FOR i := 1024 TO 1471 DO w[i] := tmp[i] END; FOR i := 0 TO 127 DO w[1472 + i] := tmp[1472 + i] * winS[b * 128 + 127 - i] END; FOR i := 1600 TO 2047 DO w[i] := 0.0 END
      ELSE FOR i := 0 TO 1023 DO w[1024 + i] := tmp[1024 + i] * win[b * 1024 + 1023 - i] END
      END
    END;
    FOR i := 0 TO 1023 DO out[o + i] := w[i] + over[o + i]; over[o + i] := w[1024 + i] END;
    shapeWas[ch] := b
  END Sound;

  PROCEDURE Pair;   (* what two channels share *)
    VAR g, k, j, i, w0, o, a, e, row, l: INTEGER; s, t: REAL; m: BOOLEAN;
  BEGIN
    row := Row(1); w0 := 0;
    FOR g := 0 TO groups[1] - 1 DO
      FOR k := 0 TO maxSfb[1] - 1 DO
        o := g * 52 + k; m := (msOn = 2) OR (msOn = 1) & ms[o]; l := cb[8 * 52 + o];
        FOR j := 0 TO glen[8 + g] - 1 DO
          a := (w0 + j) * 128 + AacT1.swb[row * 52 + k]; e := (w0 + j) * 128 + AacT1.swb[row * 52 + k + 1] - 1;
          IF l >= 14 THEN   (* the second one is the first one, louder or softer *)
            s := Q4(-sf[8 * 52 + o]); IF l = 14 THEN s := -s END; IF m THEN s := -s END;   (* as the well-known players do, also when msOn = 2 *)
            FOR i := a TO e DO x[1024 + i] := x[i] * s END
          ELSIF m & (cb[o] < 13) & (l < 13) THEN
            FOR i := a TO e DO s := x[i]; t := x[1024 + i]; x[i] := s + t; x[1024 + i] := s - t END
          END
        END
      END;
      w0 := w0 + glen[8 + g]
    END
  END Pair;

  PROCEDURE Program;   (* the list of channels: only passed over *)
    VAR i, k, c: INTEGER;
  BEGIN
    i := Bits(10); k := Bits(4) + 0; c := Bits(4); i := Bits(4); c := (k + c + i) * 5; k := Bits(2); i := Bits(3); c := c + (k + i) * 4 + Bits(4) * 5;
    IF Bits(1) = 1 THEN i := Bits(4) END; IF Bits(1) = 1 THEN i := Bits(4) END; IF Bits(1) = 1 THEN i := Bits(3) END;
    WHILE c > 0 DO i := Bits(Min(c, 16)); c := c - 16 END;
    p := (p + 7) DIV 8 * 8; i := Bits(8); WHILE (i > 0) & ~bad DO DEC(i); k := Bits(8) END
  END Program;

  PROCEDURE Frame*(b: ARRAY OF CHAR; at, len: INTEGER): BOOLEAN;   (* 1024 samples for each of "chans" channels in out *)
    VAR id, i, g, k, c: INTEGER; end, common: BOOLEAN;
  BEGIN
    Load(b, at, len); end := FALSE; c := 0;
    WHILE ~end & ~bad DO
      id := Bits(3);
      IF (id = 0) OR (id = 3) THEN
        i := Bits(4); Channel(0, FALSE);
        IF ~bad THEN Shape(0); IF c < CH THEN Sound(0, c); INC(c) END END
      ELSIF id = 1 THEN
        i := Bits(4); common := Bits(1) = 1; msOn := 0;
        IF common THEN
          Info(0); seq[1] := seq[0]; shape[1] := shape[0]; maxSfb[1] := maxSfb[0]; groups[1] := groups[0]; FOR i := 0 TO 7 DO glen[8 + i] := glen[i] END;
          msOn := Bits(2); IF msOn = 3 THEN bad := TRUE; msOn := 0 END;
          IF msOn = 1 THEN FOR g := 0 TO groups[0] - 1 DO FOR k := 0 TO maxSfb[0] - 1 DO ms[g * 52 + k] := Bits(1) = 1 END END END
        END;
        IF ~bad THEN Channel(0, common) END; IF ~bad THEN Channel(1, common) END;
        IF ~bad THEN IF common THEN Pair END; Shape(0); Shape(1); IF c < CH - 1 THEN Sound(0, c); Sound(1, c + 1); c := c + 2 END END
      ELSIF id = 4 THEN
        i := Bits(4); g := Bits(1); k := Bits(8); IF k = 255 THEN k := k + Bits(8) END; IF g = 1 THEN p := (p + 7) DIV 8 * 8 END; WHILE (k > 0) & ~bad DO DEC(k); i := Bits(8) END
      ELSIF id = 5 THEN Program
      ELSIF id = 6 THEN k := Bits(4); IF k = 15 THEN k := 14 + Bits(8) END; WHILE (k > 0) & ~bad DO DEC(k); i := Bits(8) END
      ELSIF id = 7 THEN end := TRUE
      ELSE end := TRUE   (* a coupling channel: what came before it is enough *)
      END
    END;
    IF c > 0 THEN chans := c END
    RETURN c > 0
  END Frame;

  (* ---------- the tables, once ---------- *)

  PROCEDURE Bessel(v: REAL): REAL;
    VAR s, t: REAL; k: INTEGER;
  BEGIN s := 1.0; t := 1.0; FOR k := 1 TO 50 DO t := t * (v / 2.0 / FLT(k)) * (v / 2.0 / FLT(k)); s := s + t END
    RETURN s
  END Bessel;

  PROCEDURE Kaiser(VAR d: ARRAY OF REAL; at, m: INTEGER; alpha: REAL);
    VAR i: INTEGER; s, u: REAL;
  BEGIN
    s := 0.0; FOR i := 0 TO m DO u := 2.0 * FLT(i) / FLT(m) - 1.0; s := s + Bessel(PI * alpha * Math.sqrt(1.0 - u * u)); IF i < m THEN d[at + i] := s END END;
    FOR i := 0 TO m - 1 DO d[at + i] := Math.sqrt(d[at + i] / s) END
  END Kaiser;

  PROCEDURE Books;
    VAR b, l, i, k, c, s: INTEGER;
  BEGIN
    s := 0;
    FOR b := 0 TO 11 DO
      FOR i := 0 TO 511 DO fast[b * 512 + i] := 0 END; c := 0;
      FOR l := 1 TO 19 DO
        c := c * 2; first[b * 20 + l] := c; base[b * 20 + l] := s;
        FOR k := 0 TO AacT1.cnt[b * 19 + l - 1] - 1 DO
          IF l <= 9 THEN FOR i := LSL(c, 9 - l) TO LSL(c + 1, 9 - l) - 1 DO fast[b * 512 + i] := l * 1024 + AacT1.sym[s] END END;
          INC(c); INC(s)
        END
      END
    END
  END Books;

  PROCEDURE Tables;
    VAR i, k: INTEGER; v, y: REAL;
  BEGIN
    p43[0] := 0.0; y := 1.0;
    FOR i := 1 TO 8191 DO v := FLT(i); FOR k := 1 TO 5 DO y := y - (y * y * y - v) / (3.0 * y * y) END; p43[i] := v * y END;
    FOR i := 0 TO 399 DO p2[i] := Math.exp(FLT(i - 200) * 0.25 * Math.ln(2.0)) END;
    FOR i := 0 TO 1023 DO win[i] := Math.sin(PI / 2048.0 * (FLT(i) + 0.5)) END; FOR i := 0 TO 127 DO winS[i] := Math.sin(PI / 256.0 * (FLT(i) + 0.5)) END;
    Kaiser(win, 1024, 1024, 4.0); Kaiser(winS, 128, 128, 6.0);
    FOR i := 0 TO 511 DO v := 2.0 * PI / 2048.0 * (FLT(i) + 0.125); tcL[i] := Math.cos(v); tsL[i] := Math.sin(v) END;
    FOR i := 0 TO 63 DO v := 2.0 * PI / 256.0 * (FLT(i) + 0.125); tcS[i] := Math.cos(v); tsS[i] := Math.sin(v) END;
    FOR i := 0 TO 255 DO v := 2.0 * PI / 512.0 * FLT(i); fc[i] := Math.cos(v); fs[i] := Math.sin(v) END
  END Tables;

BEGIN n := 0; p := 0; bad := FALSE; rate := 44100; chans := 0; why := 0; sfi := 4; seed := 1; Books; Tables; Forget
END Aac1.
