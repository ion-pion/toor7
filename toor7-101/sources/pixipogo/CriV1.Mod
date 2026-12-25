MODULE CriV1;  (* CRI VOICES 1 (22 Dec 2026): the band of Cri Cri - 15 instruments, the room, the echo and the limiter,
     all computed here, sample by sample. A note is started with On and ends by itself after its length.
     The waves are tables made of a few harmonics, so nothing buzzes at the top. The drums are short and the lowest
     bass is cut (60 Hz) and held by a limiter, so a phone speaker is not torn (Pion, May 2026: "sa nu mai rupa difuzorul").
     Lead is the voice of the first Cri Cri: a sine with a triangle a little higher that fades sooner.
     Pion & Claude, 22.12.2026 *)

  IMPORT Math;

  CONST
    NV = 40; TS = 2048;
    Lead* = 0; Pad* = 1; Bass* = 2; Pluck* = 3; Bell* = 4; Flute* = 5; Tele* = 6; Cricket* = 7;
    Kick* = 8; Snare* = 9; Hat* = 10; Open* = 11; Tom* = 12; Shaker* = 13; Clap* = 14; Kinds* = 15;
    LC = 2400; LA = 900; LE = 65536; LD = 256;
    Pi2 = 6.283185307179586;

  VAR
    sr: REAL; isr, rnd: INTEGER;
    tSin, tReed, tSoft, tStr, tTri: ARRAY TS + 1 OF REAL;
    kind, age, dur, tag: ARRAY NV OF INTEGER;             (* kind -1 = a free voice *)
    f, p1, p2, p3, amp, e1, e2, e3, l1, l2: ARRAY NV OF REAL;
    level, toRoom, toEcho: ARRAY Kinds OF REAL;
    dClick, d20, d45, d70, d110, d160, d300, d900: REAL;    (* what is left after one sample, for a decay of so many ms *)
    comb: ARRAY 4, LC OF REAL; cLen, cPos: ARRAY 4 OF INTEGER; cLow: ARRAY 4 OF REAL;
    pass: ARRAY 2, LA OF REAL; aLen, aPos: ARRAY 2 OF INTEGER;
    echo: ARRAY LE OF REAL; echoW, echoLen: INTEGER; echoFb, echoLow: REAL;
    hold: ARRAY LD OF REAL; holdW, holdLen: INTEGER; peak, gain, hp1, hp2, x1, x2: REAL;
    volume*: REAL; loudest*: REAL;

  PROCEDURE Rnd(): REAL;   (* -1 .. 1 *)
  BEGIN rnd := rnd * 1103515245 + 12345
    RETURN FLT(ASR(rnd, 16) MOD 65536) / 32768.0 - 1.0
  END Rnd;

  PROCEDURE T(VAR w: ARRAY OF REAL; p: REAL): REAL;   (* the table at p = 0 .. 1, between two points *)
    VAR i: INTEGER; x: REAL;
  BEGIN x := p * 2048.0; i := FLOOR(x); x := x - FLT(i); IF i > TS - 1 THEN i := TS - 1 END
    RETURN w[i] + (w[i + 1] - w[i]) * x
  END T;

  PROCEDURE Step(VAR p: REAL; d: REAL);
  BEGIN p := p + d; IF p >= 1.0 THEN p := p - 1.0 END
  END Step;

  PROCEDURE Left(ms: REAL): REAL;
  BEGIN RETURN Math.exp(-1000.0 / (ms * sr))
  END Left;

  PROCEDURE Soft(x: REAL): REAL;   (* bends the peaks instead of cutting them *)
  BEGIN IF x > 1.5 THEN x := 1.0 ELSIF x < -1.5 THEN x := -1.0 ELSE x := x - x * x * x * 0.148148 END RETURN x
  END Soft;

  (* a note: instrument k, frequency hz (drums use it only for Tom), length in samples, loudness 0 .. 1; tg = a name for Off *)
  PROCEDURE On*(k: INTEGER; hz: REAL; len: INTEGER; loud: REAL; tg: INTEGER);
    VAR v, i, old: INTEGER;
  BEGIN
    v := -1; old := 0;
    FOR i := NV - 1 TO 0 BY -1 DO IF kind[i] < 0 THEN v := i END END;
    IF v < 0 THEN   (* all taken: the one nearest to its end *)
      FOR i := 1 TO NV - 1 DO IF age[i] - dur[i] > age[old] - dur[old] THEN old := i END END; v := old
    END;
    kind[v] := k; age[v] := 0; dur[v] := len; tag[v] := tg; amp[v] := loud * level[k]; f[v] := hz / sr;
    p1[v] := 0.0; p2[v] := 0.0; p3[v] := 0.0; e1[v] := 1.0; e2[v] := 1.0; e3[v] := 1.0; l1[v] := 0.0; l2[v] := 0.0;
    IF k = Pad THEN p2[v] := 0.33; p3[v] := 0.71 END
  END On;

  PROCEDURE Off*(tg: INTEGER);   (* the held notes with this name end now *)
    VAR i: INTEGER;
  BEGIN FOR i := 0 TO NV - 1 DO IF (kind[i] >= 0) & (tag[i] = tg) & (dur[i] > age[i]) THEN dur[i] := age[i] END END
  END Off;

  PROCEDURE Quiet*;   (* everything fades in a moment *)
    VAR i: INTEGER;
  BEGIN FOR i := 0 TO NV - 1 DO IF (kind[i] >= 0) & (dur[i] > age[i]) THEN dur[i] := age[i] END END
  END Quiet;

  PROCEDURE Echo*(ms, percent: INTEGER);
  BEGIN echoLen := FLOOR(FLT(ms) * sr / 1000.0);
    IF echoLen > LE - 2 THEN echoLen := LE - 2 ELSIF echoLen < 1 THEN echoLen := 1 END;
    echoFb := FLT(percent) / 100.0
  END Echo;

  PROCEDURE Shape(a, d: INTEGER; up, down: REAL; VAR over: BOOLEAN): REAL;   (* rises in up ms, stays, falls in down ms after the end *)
    VAR e, x: REAL;
  BEGIN
    e := FLT(a) * 1000.0 / (up * sr); IF e > 1.0 THEN e := 1.0 END;
    IF a > d THEN x := 1.0 - FLT(a - d) * 1000.0 / (down * sr); IF x <= 0.0 THEN x := 0.0; over := TRUE END; e := e * x * x END
    RETURN e
  END Shape;

  PROCEDURE Voice(v: INTEGER): REAL;   (* one sample of voice v *)
    VAR k, a: INTEGER; s, e, w, n, u: REAL; over: BOOLEAN;
  BEGIN
    k := kind[v]; a := age[v]; over := FALSE; s := 0.0;
    IF k = Lead THEN
      e := Shape(a, dur[v], 28.0, 90.0, over);
      u := FLT(a) / sr; IF u < 0.25 THEN w := 0.0 ELSIF u < 0.6 THEN w := (u - 0.25) * 2.857 ELSE w := 1.0 END;
      Step(p3[v], 5.3 / sr); w := 1.0 + 0.0042 * w * T(tSin, p3[v]);
      Step(p1[v], f[v] * w); Step(p2[v], f[v] * 1.005 * w);
      e2[v] := e2[v] * d300;
      s := 0.62 * T(tSin, p1[v]) + 0.36 * T(tReed, p1[v]) + (0.18 + 0.34 * e2[v]) * T(tTri, p2[v]) + 0.012 * Rnd();
      l1[v] := l1[v] + (s - l1[v]) * (0.16 + 0.22 * e2[v]); s := l1[v] * e * (0.86 + 0.14 * e2[v])
    ELSIF k = Pad THEN
      e := Shape(a, dur[v], 420.0, 900.0, over);
      Step(p1[v], f[v]); Step(p2[v], f[v] * 1.0042); Step(p3[v], f[v] * 0.9961);
      s := T(tSoft, p1[v]) + T(tSoft, p2[v]) + T(tSoft, p3[v]);
      l1[v] := l1[v] + (s - l1[v]) * 0.085; l2[v] := l2[v] + (l1[v] - l2[v]) * 0.12; s := l2[v] * e
    ELSIF k = Bass THEN
      e := Shape(a, dur[v], 5.0, 60.0, over);
      Step(p1[v], f[v]); e1[v] := e1[v] * d160; e2[v] := e2[v] * d900;
      s := 0.75 * T(tSin, p1[v]) + T(tSoft, p1[v]);
      l1[v] := l1[v] + (s - l1[v]) * (0.10 + 0.25 * e1[v]); s := Soft(2.1 * l1[v] + 0.25) - 0.248; s := s * e * (0.45 + 0.55 * e2[v])   (* bent on purpose: a small speaker plays the harmonics, the ear adds the root *)
    ELSIF k = Pluck THEN
      IF a < 60 THEN e := FLT(a) / 60.0 ELSE e := 1.0 END;
      Step(p1[v], f[v]); Step(p2[v], f[v] * 1.0031); e1[v] := e1[v] * d110; e2[v] := e2[v] * d300; e3[v] := e3[v] * d900;
      s := (0.85 * e1[v] * T(tStr, p1[v]) + 0.40 * e2[v] * T(tReed, p2[v]) + 0.40 * (0.6 * e2[v] + 0.4 * e3[v]) * T(tSin, p1[v])) * e;
      over := e3[v] < 0.006
    ELSIF k = Bell THEN
      IF a < 40 THEN e := FLT(a) / 40.0 ELSE e := 1.0 END;
      Step(p1[v], f[v]); Step(p2[v], f[v] * 3.007 - FLT(FLOOR(f[v] * 3.007))); e1[v] := e1[v] * d300; e2[v] := e2[v] * d900;
      w := p1[v] + 0.22 * e1[v] * T(tSin, p2[v]); w := w - FLT(FLOOR(w));
      s := T(tSin, w) * e2[v] * e; over := e2[v] < 0.004
    ELSIF k = Flute THEN
      e := Shape(a, dur[v], 75.0, 130.0, over);
      Step(p3[v], 4.9 / sr); Step(p1[v], f[v] * (1.0 + 0.003 * T(tSin, p3[v]))); p2[v] := p1[v] + p1[v]; IF p2[v] >= 1.0 THEN p2[v] := p2[v] - 1.0 END;
      l1[v] := l1[v] + (Rnd() - l1[v]) * 0.12; e2[v] := e2[v] * d110;
      s := (0.88 * T(tSin, p1[v]) + 0.13 * T(tSin, p2[v]) + l1[v] * (0.05 + 0.20 * e2[v])) * e
    ELSIF k = Tele THEN
      e := Shape(a, dur[v], 4.0, 9.0, over);
      Step(p1[v], f[v]); s := T(tReed, p1[v]); l1[v] := l1[v] + (s - l1[v]) * 0.22; s := l1[v] * e
    ELSIF k = Cricket THEN   (* cri: four short pulses of a very high note *)
      u := FLT(a) * 1000.0 / (sr * 23.0); n := u - FLT(FLOOR(u));
      Step(p1[v], f[v] * (1.0 - 0.010 * n));
      IF n < 0.62 THEN s := T(tSin, p1[v]) * T(tSin, n * 0.806) * (0.55 + 0.15 * FLT(FLOOR(u))) END;
      over := u >= 4.0
    ELSIF k = Kick THEN
      e1[v] := e1[v] * d20; e2[v] := e2[v] * d110; e3[v] := e3[v] * dClick;
      Step(p1[v], (54.0 + 210.0 * e1[v]) / sr); Step(p2[v], 340.0 / sr);
      IF a < 30 THEN e := FLT(a) / 30.0 ELSE e := 1.0 END;
      s := Soft(1.7 * T(tSin, p1[v]) * e2[v]) * e + 0.42 * T(tSin, p2[v]) * e1[v] * e + 0.30 * e3[v] * Rnd(); over := e2[v] < 0.004
    ELSIF k = Snare THEN
      e1[v] := e1[v] * d70; e2[v] := e2[v] * d45; Step(p1[v], (178.0 + 40.0 * e2[v]) / sr);
      n := Rnd(); l1[v] := l1[v] + (n - l1[v]) * 0.55; l2[v] := l2[v] + (l1[v] - l2[v]) * 0.12;
      s := (l1[v] - l2[v]) * e1[v] * 0.8 + 0.55 * T(tSin, p1[v]) * e2[v]; over := e1[v] < 0.004
    ELSIF (k = Hat) OR (k = Open) THEN
      IF k = Hat THEN e1[v] := e1[v] * d20 ELSE e1[v] := e1[v] * d110 END;
      n := Rnd(); l1[v] := l1[v] + (n - l1[v]) * 0.62; w := l1[v]; p3[v] := p3[v] + (w - p3[v]) * 0.50; s := (w - p3[v]) * e1[v]; over := e1[v] < 0.004
    ELSIF k = Tom THEN
      e1[v] := e1[v] * d45; e2[v] := e2[v] * d160; Step(p1[v], f[v] * (1.0 + 0.75 * e1[v]));
      l1[v] := l1[v] + (Rnd() - l1[v]) * 0.10; IF a < 30 THEN e := FLT(a) / 30.0 ELSE e := 1.0 END;
      s := (T(tSin, p1[v]) + 0.22 * T(tTri, p1[v])) * e2[v] * e + l1[v] * e1[v] * 0.5; over := e2[v] < 0.004
    ELSIF k = Shaker THEN
      u := FLT(a) * 1000.0 / sr; IF u < 14.0 THEN e := u / 14.0 ELSE e1[v] := e1[v] * d20; e := e1[v] END;
      n := Rnd(); l1[v] := l1[v] + (n - l1[v]) * 0.55; l2[v] := l2[v] + (l1[v] - l2[v]) * 0.35; s := (l1[v] - l2[v]) * e; over := e1[v] < 0.004
    ELSE   (* Clap *)
      u := FLT(a) * 1000.0 / sr;
      IF u < 9.0 THEN e := 1.0 - u / 9.0 ELSIF u < 18.0 THEN e := 1.0 - (u - 9.0) / 9.0 ELSE e1[v] := e1[v] * d45; e := e1[v] END;
      n := Rnd(); l1[v] := l1[v] + (n - l1[v]) * 0.30; l2[v] := l2[v] + (l1[v] - l2[v]) * 0.08; s := (l1[v] - l2[v]) * e * 1.5; over := e1[v] < 0.004
    END;
    age[v] := a + 1; s := s * amp[v];
    IF over THEN kind[v] := -1 END
    RETURN s
  END Voice;

  PROCEDURE Sample*(): INTEGER;   (* the next sample of everything, -32000 .. 32000 *)
    VAR v, k, i, r: INTEGER; s, dry, room, ec, x, y, g: REAL;
  BEGIN
    dry := 0.0; room := 0.0; ec := 0.0;
    FOR v := 0 TO NV - 1 DO
      k := kind[v];
      IF k >= 0 THEN s := Voice(v); dry := dry + s; room := room + s * toRoom[k]; ec := ec + s * toEcho[k] END
    END;
    (* the echo, darker every time *)
    i := echoW - echoLen; IF i < 0 THEN i := i + LE END;
    x := echo[i]; echoLow := echoLow + (x - echoLow) * 0.32; echo[echoW] := ec + echoLow * echoFb + 0.0000000001; INC(echoW); IF echoW = LE THEN echoW := 0 END;
    dry := dry + echoLow; room := room + echoLow * 0.25;
    (* the room *)
    y := 0.0; x := room * 0.055 + 0.0000000001;
    FOR i := 0 TO 3 DO
      s := comb[i, cPos[i]]; cLow[i] := s * 0.72 + cLow[i] * 0.28; comb[i, cPos[i]] := x + cLow[i] * 0.835;
      INC(cPos[i]); IF cPos[i] >= cLen[i] THEN cPos[i] := 0 END; y := y + s
    END;
    FOR i := 0 TO 1 DO
      s := pass[i, aPos[i]]; x := y; y := s - x; pass[i, aPos[i]] := x + s * 0.5;
      INC(aPos[i]); IF aPos[i] >= aLen[i] THEN aPos[i] := 0 END
    END;
    s := (dry + y) * volume;
    (* nothing under 60 Hz: the speaker cannot play it, it only shakes *)
    g := 1.0 - 60.0 * Pi2 / sr; hp1 := g * (hp1 + s - x1); x1 := s; hp2 := g * (hp2 + hp1 - x2); x2 := hp1; s := hp2;
    (* the limiter looks a few ms ahead and turns down in time *)
    x := ABS(s); IF x > peak THEN peak := x ELSE peak := peak * d160 END;
    IF peak > 0.86 THEN g := 0.86 / peak ELSE g := 1.0 END;
    IF g < gain THEN gain := gain + (g - gain) * 0.03 ELSE gain := gain + (g - gain) * 0.0006 END;
    i := holdW - holdLen; IF i < 0 THEN i := i + LD END;
    s := hold[i] * gain; hold[holdW] := hp2; INC(holdW); IF holdW = LD THEN holdW := 0 END;
    IF s > 0.98 THEN s := 0.98 ELSIF s < -0.98 THEN s := -0.98 END;
    IF ABS(s) > loudest THEN loudest := ABS(s) END;
    r := FLOOR(s * 32000.0)
    RETURN r
  END Sample;

  PROCEDURE Set(k: INTEGER; l, r, e: REAL);
  BEGIN level[k] := l; toRoom[k] := r; toEcho[k] := e
  END Set;

  PROCEDURE Start*(rate: INTEGER);
    VAR i, j: INTEGER; p, x: REAL;
  BEGIN
    isr := rate; sr := FLT(rate); rnd := 20261222; volume := 1.0; loudest := 0.0;
    FOR i := 0 TO TS DO
      p := FLT(i) / 2048.0 * Pi2;
      tSin[i] := Math.sin(p);
      tReed[i] := 0.55 * (Math.sin(p) + 0.52 * Math.sin(2.0 * p) + 0.40 * Math.sin(3.0 * p) + 0.20 * Math.sin(4.0 * p) + 0.15 * Math.sin(5.0 * p) + 0.07 * Math.sin(6.0 * p));
      tTri[i] := 0.81 * (Math.sin(p) - Math.sin(3.0 * p) / 9.0 + Math.sin(5.0 * p) / 25.0 - Math.sin(7.0 * p) / 49.0);
      x := 0.0; FOR j := 1 TO 9 DO x := x + Math.sin(FLT(j) * p) / FLT(j) * Math.exp(-0.10 * FLT(j)) END; tSoft[i] := 0.55 * x;
      x := 0.0; FOR j := 1 TO 10 DO x := x + Math.sin(FLT(j) * p) * ABS(Math.sin(FLT(j) * 0.57)) / FLT(j) * 1.5 END; tStr[i] := 0.60 * x
    END;
    dClick := Left(3.0); d20 := Left(20.0); d45 := Left(45.0); d70 := Left(70.0); d110 := Left(110.0); d160 := Left(160.0); d300 := Left(300.0); d900 := Left(900.0);
    Set(Lead, 0.275, 0.50, 0.20); Set(Pad, 0.105, 0.70, 0.0); Set(Bass, 0.330, 0.05, 0.0); Set(Pluck, 0.250, 0.40, 0.18);
    Set(Bell, 0.180, 0.70, 0.35); Set(Flute, 0.230, 0.65, 0.22); Set(Tele, 0.150, 0.35, 0.10); Set(Cricket, 0.110, 0.60, 0.10);
    Set(Kick, 0.440, 0.04, 0.0); Set(Snare, 0.660, 0.30, 0.0); Set(Hat, 0.600, 0.10, 0.0); Set(Open, 0.400, 0.20, 0.0);
    Set(Tom, 0.380, 0.40, 0.0); Set(Shaker, 0.440, 0.15, 0.0); Set(Clap, 0.450, 0.45, 0.05);
    FOR i := 0 TO NV - 1 DO kind[i] := -1; age[i] := 0; dur[i] := 0 END;
    cLen[0] := FLOOR(1557.0 * sr / 44100.0); cLen[1] := FLOOR(1617.0 * sr / 44100.0); cLen[2] := FLOOR(1491.0 * sr / 44100.0); cLen[3] := FLOOR(1422.0 * sr / 44100.0);
    aLen[0] := FLOOR(225.0 * sr / 44100.0); aLen[1] := FLOOR(556.0 * sr / 44100.0);
    FOR i := 0 TO 3 DO cPos[i] := 0; cLow[i] := 0.0; FOR j := 0 TO LC - 1 DO comb[i, j] := 0.0 END; IF cLen[i] > LC THEN cLen[i] := LC END END;
    FOR i := 0 TO 1 DO aPos[i] := 0; FOR j := 0 TO LA - 1 DO pass[i, j] := 0.0 END; IF aLen[i] > LA THEN aLen[i] := LA END END;
    FOR i := 0 TO LE - 1 DO echo[i] := 0.0 END; FOR i := 0 TO LD - 1 DO hold[i] := 0.0 END;
    echoW := 0; echoLow := 0.0; holdW := 0; holdLen := FLOOR(0.004 * sr); peak := 0.0; gain := 1.0; hp1 := 0.0; hp2 := 0.0; x1 := 0.0; x2 := 0.0;
    Echo(375, 30)
  END Start;

END CriV1.
