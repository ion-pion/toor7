MODULE Letters1;  (* LETTERS 1 (24 Dec 2026, Toor7-99): smooth letters for Pixipogo. Pion: "the phone's screen, stretched, does not look good"; "raise the
     resolution, if it can be". The panel has no more points, but the letters were 5 x 7 squares made larger; now they are the strokes of the letters of
     the Oberon (module Fonts, written here, taken from nowhere), drawn with soft edges in whatever size is asked for.
     A sign is a cell of w x 2 w points, each 0 .. 255 (how much of the ink), made the first time it is needed and kept.
       at := Letters1.At(w, ch, bold)      where the sign ch (Unicode) of width w begins in Letters1.pix
       Letters1.Cap(w)                     how far below the top of the cell the capitals begin
       Letters1.Nice(s, d)                 "WAKING THE FAIRIES . ARIEL" -> "Waking the fairies . Ariel": the old letters had only capitals, so all the
                                           words of Pixipogo are written in capitals; what has small letters or digits stays as it is
       Letters1.Adv(w, ch, bold)           Toor7-105, the letters as wide as they are (Flow): how far it is from ch to the next letter; the sign itself is
       Letters1.Flow(ch)                   drawn as the sign Flow(ch), and what does not fit in a cell (m, w, M ...) as Flow(ch) + 1 in the cell after it
     With w = 6 m a sign takes the place of a 5 x 7 letter of size m: the same step, capitals as high (7 m).  Pion & Claude, 24.12.2026 *)

  IMPORT Math;

  CONST
    N = 224; COLON = 58;
    PN = 240; FLOW = 57344;   (* the letters as wide as they are: signs 0E000H .. of the part of Unicode that is nobody's *)
    POOL = 3000000; HN = 8192;   (* the points kept; the places of the table (a power of 2) *)

  VAR
    pix*: ARRAY POOL OF CHAR; used: INTEGER;
    key, where: ARRAY HN OF INTEGER; nk: INTEGER;      (* w * 131072 + bold * 65536 + sign -> where it is; 0 = empty *)
    def: ARRAY N, 72 OF CHAR;                          (* the strokes *)
    code: ARRAY N OF INTEGER; n: INTEGER;              (* which sign (Unicode) *)
    quick: ARRAY 1024 OF INTEGER;                      (* sign -> its number, for the first 1024 *)
    lev: ARRAY 5 OF REAL;                              (* where a f j u z are, in points *)
    cur: ARRAY 72 OF CHAR;                             (* the strokes of the sign being drawn *)
    sx, sy, ex, ey: ARRAY 200 OF REAL; ns: INTEGER;    (* the pieces of the sign being drawn *)
    fw: INTEGER;
    pdef: ARRAY PN, 72 OF CHAR; pcode, pright, pside: ARRAY PN OF INTEGER; pn: INTEGER; pquick: ARRAY 1024 OF INTEGER;   (* the strokes, the sign, the last place with ink, the place after it (in 1/15 of w) *)
    flow: BOOLEAN; half: INTEGER;                      (* what is being drawn: one of them; its first or second cell *)
    names, dates: ARRAY 320 OF CHAR; keep, sevens: ARRAY 160 OF CHAR; carry, titles: BOOLEAN;   (* the words of Nice: with a capital everywhere; left as they are *)

  PROCEDURE D(c: INTEGER; s: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO def[n][i] := s[i]; INC(i) END; def[n][i] := 0X; code[n] := c; IF c < 1024 THEN quick[c] := n END; INC(n)
  END D;

  PROCEDURE X(c: CHAR): REAL;
    VAR v: INTEGER; r: REAL;
  BEGIN IF c >= "A" THEN v := ORD(c) - 55 ELSE v := ORD(c) - 48 END;
    IF ~flow THEN r := 0.5 + FLT(v) * FLT(fw - 1) / 16.0
    ELSE r := FLT(v) * FLT(fw) / 15.0; IF fw < 22 THEN r := FLT(FLOOR(r + 0.5)) END; r := r + 0.5 - FLT(half * fw)   (* small letters: the stems on whole points *)
    END
    RETURN r
  END X;

  PROCEDURE Y(c: CHAR): REAL;
    VAR v: INTEGER; r: REAL;
  BEGIN v := ORD(c) - 97;
    IF v < 5 THEN r := lev[0] + (lev[1] - lev[0]) * FLT(v) / 5.0
    ELSIF v < 9 THEN r := lev[1] + (lev[2] - lev[1]) * FLT(v - 5) / 4.0
    ELSIF v < 20 THEN r := lev[2] + (lev[3] - lev[2]) * FLT(v - 9) / 11.0
    ELSE r := lev[3] + (lev[4] - lev[3]) * FLT(v - 20) / 5.0
    END;
    IF flow & (fw < 22) THEN r := FLT(FLOOR(r)) + 0.5 END
    RETURN r
  END Y;

  PROCEDURE Piece(ax, ay, bx, by: REAL);
  BEGIN IF ns < 200 THEN sx[ns] := ax; sy[ns] := ay; ex[ns] := bx; ey[ns] := by; INC(ns) END
  END Piece;

  PROCEDURE Bend(ax, ay, cx, cy, bx, by: REAL);   (* from a to b, pulled by c *)
    VAR k: INTEGER; t, u, px, py, qx, qy: REAL;
  BEGIN px := ax; py := ay;
    FOR k := 1 TO 6 DO t := FLT(k) / 6.0; u := 1.0 - t; qx := u * u * ax + 2.0 * u * t * cx + t * t * bx; qy := u * u * ay + 2.0 * u * t * cy + t * t * by; Piece(px, py, qx, qy); px := qx; py := qy END
  END Bend;

  PROCEDURE Stroke(from, to: INTEGER; mode: CHAR);   (* cur[from .. to) *)
    VAR x, y: ARRAY 24 OF REAL; m, i, j: INTEGER;
  BEGIN m := 0; i := from; WHILE (i + 1 < to) & (m < 22) DO x[m] := X(cur[i]); y[m] := Y(cur[i + 1]); INC(m); i := i + 2 END;
    IF m = 1 THEN Piece(x[0], y[0], x[0], y[0])
    ELSIF mode = "@" THEN
      FOR i := 0 TO m - 1 DO j := (i + 1) MOD m; Bend((x[i] + x[j]) / 2.0, (y[i] + y[j]) / 2.0, x[j], y[j], (x[j] + x[(j + 1) MOD m]) / 2.0, (y[j] + y[(j + 1) MOD m]) / 2.0) END
    ELSIF (mode = "~") & (m > 2) THEN
      FOR i := 1 TO m - 2 DO
        IF (i = 1) & (i = m - 2) THEN Bend(x[0], y[0], x[1], y[1], x[2], y[2])
        ELSIF i = 1 THEN Bend(x[0], y[0], x[1], y[1], (x[1] + x[2]) / 2.0, (y[1] + y[2]) / 2.0)
        ELSIF i = m - 2 THEN Bend((x[i - 1] + x[i]) / 2.0, (y[i - 1] + y[i]) / 2.0, x[i], y[i], x[i + 1], y[i + 1])
        ELSE Bend((x[i - 1] + x[i]) / 2.0, (y[i - 1] + y[i]) / 2.0, x[i], y[i], (x[i] + x[i + 1]) / 2.0, (y[i] + y[i + 1]) / 2.0)
        END
      END
    ELSE FOR i := 0 TO m - 2 DO Piece(x[i], y[i], x[i + 1], y[i + 1]) END
    END
  END Stroke;

  PROCEDURE Draw(k, at, w, h: INTEGER; r: REAL);   (* sign k -> pix[at ..], strokes of thickness 2 r *)
    VAR i, j, x, y, v, xa, xb, ya, yb: INTEGER; mode: CHAR; px, py, dx, dy, l, t, d, m: REAL;
  BEGIN
    ns := 0; i := 0;
    IF flow THEN i := 0; WHILE pdef[k][i] # 0X DO cur[i] := pdef[k][i]; INC(i) END ELSE i := 0; WHILE def[k][i] # 0X DO cur[i] := def[k][i]; INC(i) END END; cur[i] := 0X; i := 0;
    WHILE cur[i] # 0X DO
      mode := " "; IF (cur[i] = "~") OR (cur[i] = "@") THEN mode := cur[i]; INC(i) END;
      j := i; WHILE (cur[j] # 0X) & (cur[j] # " ") DO INC(j) END;
      Stroke(i, j, mode); i := j; IF cur[i] = " " THEN INC(i) END
    END;
    FOR i := at TO at + w * h - 1 DO pix[i] := 0X END; m := r + 0.5;
    FOR i := 0 TO ns - 1 DO   (* each piece only where it can reach *)
      dx := ex[i] - sx[i]; dy := ey[i] - sy[i]; l := dx * dx + dy * dy;
      IF dx > 0.0 THEN xa := FLOOR(sx[i] - m); xb := FLOOR(ex[i] + m) ELSE xa := FLOOR(ex[i] - m); xb := FLOOR(sx[i] + m) END;
      IF dy > 0.0 THEN ya := FLOOR(sy[i] - m); yb := FLOOR(ey[i] + m) ELSE ya := FLOOR(ey[i] - m); yb := FLOOR(sy[i] + m) END;
      IF xa < 0 THEN xa := 0 END; IF ya < 0 THEN ya := 0 END; IF xb > w - 1 THEN xb := w - 1 END; IF yb > h - 1 THEN yb := h - 1 END;
      FOR y := ya TO yb DO FOR x := xa TO xb DO
        px := FLT(x) + 0.5; py := FLT(y) + 0.5; t := 0.0;
        IF l > 0.000001 THEN t := ((px - sx[i]) * dx + (py - sy[i]) * dy) / l; IF t < 0.0 THEN t := 0.0 ELSIF t > 1.0 THEN t := 1.0 END END;
        d := (sx[i] + t * dx - px) * (sx[i] + t * dx - px) + (sy[i] + t * dy - py) * (sy[i] + t * dy - py);
        IF d < m * m THEN
          v := FLOOR((m - Math.sqrt(d)) * 255.0 + 0.5); IF v > 255 THEN v := 255 END;
          IF v > ORD(pix[at + y * w + x]) MOD 256 THEN pix[at + y * w + x] := CHR(v) END
        END
      END END
    END
  END Draw;

  PROCEDURE Cap*(w: INTEGER): INTEGER;
  BEGIN RETURN FLOOR(FLT(2 * w) * 0.195)
  END Cap;

  PROCEDURE At*(w, ch: INTEGER; bold: BOOLEAN): INTEGER;
    VAR k, h, q, i, r0: INTEGER; r: REAL;
  BEGIN
    IF w < 6 THEN w := 6 ELSIF w > 120 THEN w := 120 END;
    q := w * 131072 + ch; IF bold THEN q := q + 65536 END;
    i := (q * 7 + q DIV 131072 * 389) MOD HN; WHILE (key[i] # 0) & (key[i] # q) DO i := (i + 1) MOD HN END;
    IF key[i] = q THEN r0 := where[i]
    ELSE
      h := 2 * w;
      IF (used + w * h > POOL) OR (nk > HN * 3 DIV 4) THEN   (* full: from the beginning again *)
        FOR k := 0 TO HN - 1 DO key[k] := 0 END; nk := 0; used := 0; i := (q * 7 + q DIV 131072 * 389) MOD HN
      END;
      flow := (ch >= FLOW) & (ch < FLOW + 2 * PN); half := 0;
      k := 0; IF flow THEN k := (ch - FLOW) DIV 2; half := (ch - FLOW) MOD 2 ELSIF (ch >= 0) & (ch < 1024) THEN k := quick[ch] ELSE k := 1; WHILE (k < n) & (code[k] # ch) DO INC(k) END; IF k = n THEN k := 0 END END;
      fw := w; lev[1] := FLT(FLOOR(FLT(h) * 0.195)) + 0.5; lev[0] := 0.5; lev[3] := FLT(FLOOR(FLT(h) * 0.76)) + 0.5;
      lev[2] := lev[3] - FLT(FLOOR((lev[3] - lev[1]) * 0.71 + 0.5)); lev[4] := FLT(h) - 0.7;
      r := FLT(w) * 0.07; IF r < 0.62 THEN r := 0.62 END; IF bold THEN r := r * 1.55 END; IF flow & bold & (w > 14) THEN r := r * 0.9 END; IF flow THEN lev[4] := FLT(h) - r - 0.6 END;
      r0 := used; Draw(k, used, w, h, r); flow := FALSE; half := 0; used := used + w * h; key[i] := q; where[i] := r0; INC(nk)
    END
    RETURN r0
  END At;

  (* ---------- the letters as wide as they are ---------- *)

  PROCEDURE Which(ch: INTEGER): INTEGER;   (* which of them it is; -1 = there is none *)
    VAR k: INTEGER;
  BEGIN
    IF ch < 0 THEN k := -1 ELSIF ch < 1024 THEN k := pquick[ch] ELSE k := 0; WHILE (k < pn) & (pcode[k] # ch) DO INC(k) END; IF k = pn THEN k := -1 END END
    RETURN k
  END Which;

  PROCEDURE Flow*(ch: INTEGER): INTEGER;   (* the sign to draw *)
    VAR k: INTEGER;
  BEGIN k := Which(ch); IF k >= 0 THEN ch := FLOW + 2 * k END
    RETURN ch
  END Flow;

  PROCEDURE Adv*(w, ch: INTEGER; bold: BOOLEAN): INTEGER;   (* from it to the next one, in points *)
    VAR k, r: INTEGER; u: REAL;
  BEGIN k := Which(ch); r := w;
    IF k >= 0 THEN u := FLT(w) / 15.0;
      IF w < 22 THEN r := FLOOR(FLT(pright[k]) * u + 0.5) + FLOOR(FLT(pside[k]) * u + 0.5) ELSE r := FLOOR(FLT(pright[k] + pside[k]) * u + 0.5) END;
      IF r < 1 THEN r := 1 END; IF bold & (ch # 32) THEN r := r + (w + 5) DIV 14 END
    END
    RETURN r
  END Adv;

  PROCEDURE P(c, side: INTEGER; s: ARRAY OF CHAR);   (* sign c, side: how far the next one begins from its last ink *)
    VAR i, v, r: INTEGER; x: BOOLEAN;
  BEGIN i := 0; r := 0; x := TRUE;
    WHILE (i < LEN(s)) & (s[i] # 0X) DO
      pdef[pn][i] := s[i];
      IF (s[i] = " ") OR (s[i] = "~") OR (s[i] = "@") THEN x := TRUE
      ELSE IF x THEN IF s[i] >= "A" THEN v := ORD(s[i]) - 55 ELSE v := ORD(s[i]) - 48 END; IF v > r THEN r := v END END; x := ~x
      END;
      INC(i)
    END;
    pdef[pn][i] := 0X; pcode[pn] := c; pright[pn] := r; pside[pn] := side; IF c < 1024 THEN pquick[c] := pn END; INC(pn)
  END P;

  PROCEDURE P2(c, base, mid: INTEGER; mark: ARRAY OF CHAR);   (* the letter base with something more; the mark is written around x = 8, mid is the middle of the letter *)
    VAR s: ARRAY 72 OF CHAR; i, j, k, v: INTEGER; x: BOOLEAN;
  BEGIN k := pquick[base]; i := 0; WHILE pdef[k][i] # 0X DO s[i] := pdef[k][i]; INC(i) END; s[i] := " "; INC(i); j := 0; x := TRUE;
    WHILE (j < LEN(mark)) & (mark[j] # 0X) & (i < 71) DO
      s[i] := mark[j];
      IF (mark[j] = " ") OR (mark[j] = "~") OR (mark[j] = "@") THEN x := TRUE
      ELSE
        IF x THEN IF mark[j] >= "A" THEN v := ORD(mark[j]) - 55 ELSE v := ORD(mark[j]) - 48 END; v := v + mid - 8; IF v < 0 THEN v := 0 END; IF v < 10 THEN s[i] := CHR(v + 48) ELSE s[i] := CHR(v + 55) END END; x := ~x
      END;
      INC(i); INC(j)
    END;
    s[i] := 0X; P(c, pside[k], s); pright[pn - 1] := pright[k]
  END P2;

  PROCEDURE FlowSmall;
  BEGIN
    P(97, 3, "~2k4j8jAkAnAu ~An7n1n1r1u4u8uAqAp"); P(98, 2, "2f2u ~2o2j7jBjBoBu7u2u2p"); P(99, 2, "~AlAj6j1j1o1u6uAuAs"); P(100, 3, "BfBu ~BoBj6j1j1o1u6uBuBp"); P(101, 2, "1oBo ~BoBj6j1j1o1u6u9uAs");
    P(102, 1, "~8f7f4f4i4u 1j7j"); P(103, 3, "~BoBj6j1j1o1u6uBuBp ~BjBuBz6z3z2y"); P(104, 3, "2f2u ~2o2j7jBjBoBu"); P(105, 3, "2f2g 2j2u"); P(106, 3, "3f3g ~3j3u3z1z0z"); P(107, 1, "2f2u Aj2q 5nBu"); P(108, 3, "2f2u");
    P(109, 3, "2j2u ~2o2j6jAjAoAu ~AoAjEjIjIoIu"); P(110, 3, "2j2u ~2o2j7jBjBoBu"); P(111, 2, "@1j1uBuBj"); P(112, 2, "2j2z ~2o2j7jBjBoBu7u2u2p"); P(113, 3, "BjBz ~BoBj6j1j1o1u6uBuBp"); P(114, 1, "2j2u ~2o2j6j8j");
    P(115, 2, "~9l9j5j1j1l1n5n9oAoAu5u1u1s"); P(116, 1, "~4g4o4u6u8u 1j8j"); P(117, 3, "~2j2o2u7uBuBp BjBu"); P(118, 1, "1j6uBj"); P(119, 1, "1j5u9jDuHj"); P(120, 1, "1jBu Bj1u"); P(121, 1, "1j6u Bj6u ~6u5z1z"); P(122, 2, "1jAj1uAu")
  END FlowSmall;

  PROCEDURE FlowCapitals;
  BEGIN
    P(65, 1, "1u8fFu 3pDp"); P(66, 2, "2f2u ~2f8fDfDjDm8m2m ~2m9mEmEqEu8u2u"); P(67, 2, "~FiEf8f1f1n1u8uEuFr"); P(68, 2, "2f2u ~2f7fGfGnGu7u2u"); P(69, 2, "Df2f2uDu 2mCm"); P(70, 1, "Df2f2u 2mBm"); P(71, 3, "~FiEf8f1f1n1u8uFuFn Fn9n"); P(72, 3, "2f2u FfFu 2mFm");
    P(73, 3, "2f2u"); P(74, 3, "~AfAoAu5u1u1q"); P(75, 1, "2f2u Ef2o 6kFu"); P(76, 1, "2f2uCu"); P(77, 3, "2u2fAsIfIu"); P(78, 3, "2u2fFuFf"); P(79, 2, "@1f1uHuHf"); P(80, 2, "2u2f ~2f8fEfEjEn8n2n"); P(81, 2, "@1f1uHuHf BqHw"); P(82, 1, "2u2f ~2f8fEfEjEn8n2n 8nFu");
    P(83, 2, "~DiCf7f2f2i2m7mDmDqDu7u2u1r"); P(84, 1, "1fFf 8f8u"); P(85, 3, "~2f2o2u8uEuEoEf"); P(86, 1, "1f8uFf"); P(87, 1, "1f6uBfGuLf"); P(88, 1, "1fEu Ef1u"); P(89, 1, "1f8nFf 8n8u"); P(90, 2, "1fDf1uDu")
  END FlowCapitals;

  PROCEDURE FlowSigns;
  BEGIN
    P(32, 8, ""); P(48, 2, "@2f2uBuBf"); P(49, 4, "3i8f8u"); P(50, 2, "~2i3f7fBfBjBl8p2u 2uBu"); P(51, 2, "~2h4f7fBfBiBm6m ~6mBmBqBu6u3u1s"); P(52, 2, "8f1qCq 9m9u"); P(53, 2, "Af3f2l ~2l4k7kBkBpBu6u3u1s"); P(54, 2, "~Ah9f7f2f2n2u7uBuBpBl7l2l2p");
    P(55, 2, "1fBf5u"); P(56, 2, "@3f3mAmAf @1m1uBuBm"); P(57, 2, "~3s4u6uBuBmBf6f2f2k2o6oBoBk");
    P(46, 3, "3t3u"); P(44, 3, "3t3u2x"); P(COLON, 3, "3k3l 3t3u"); P(59, 3, "3k3l 3t3u2x"); P(33, 3, "3f3p 3t3u"); P(63, 2, "~1i2f5fAfAiAl5m5q 5t5u"); P(45, 2, "1o6o"); P(40, 1, "~6d2h2n2s6x"); P(41, 2, "~1d5h5n5s1x"); P(47, 1, "7f1x"); P(92, 1, "1f7x");
    P(39, 2, "2f2j"); P(34, 2, "2f2j 6f6j"); P(91, 1, "5d2d2x5x"); P(93, 2, "1d4d4x1x"); P(43, 2, "1oDo 7i7u"); P(61, 2, "1mDm 1qDq"); P(60, 2, "Di2oDu"); P(62, 2, "2iDo2u"); P(95, 0, "0wCw"); P(42, 2, "4f4k 1g7j 7g1j"); P(124, 3, "2d2x"); P(126, 2, "~1p3m5m7oAqCqDn");
    P(123, 1, "~6d3d3h3n1n ~1n3n3s3x6x"); P(125, 2, "~1d4d4h4n6n ~6n4n4s4x1x"); P(35, 2, "5f3u Af8u 2kCk 1pBp"); P(37, 2, "@1f1l6l6f @AoAuFuFo Df3u"); P(38, 1, "~EuCu9r4k3f7fAfBj4lBn1o1u6uBuDn"); P(36, 2, "~BhAf6f2f2j2m6mBmBqBu6u2u1s 6d6w"); P(64, 2, "~DqBrBnBj7j5j5n5s8sBsBo ~BnBsFsFnFf9f1f1n1xAx");
    P(94, 2, "1l5fAl"); P(96, 2, "2f5h");
    P(8211, 2, "1oAo"); P(8212, 1, "1oJo"); P(8216, 2, "4f2h2j"); P(8217, 2, "3f3h1j"); P(8218, 2, "3s3u1x"); P(8220, 2, "4f2h2j 9f7h7j"); P(8221, 2, "3f3h1j 8f8h6j"); P(8222, 2, "3s3u1x 8s8u6x"); P(8226, 3, "3m6m 3n6n 3o6o"); P(8230, 3, "2t2u 7t7u CtCu"); P(183, 3, "2n2o");
    P(176, 2, "@1f1j6j6f"); P(171, 2, "5k1o5s Ak6oAs"); P(187, 2, "1k5o1s 6kAo6s"); P(169, 2, "@1f1uHuHf ~CkBj9j6j6n6r9rBrCq"); P(215, 2, "2jBt Bj2t"); P(8594, 2, "1oFo AjFoAt"); P(8592, 2, "1oFo 6j1o6t"); P(8364, 2, "~DiCf9f4f4n4u9uCuDs 1lAl 1pAp"); P(163, 2, "~AiAf7f3f3j3n4u1uCu 1nAn");
    P(223, 2, "2u2j ~2j2f6fAfAiAm6m ~6mBnBqBu7u5u")
  END FlowSigns;

  PROCEDURE FlowMarks;
  BEGIN
    P2(259, 97, 6, "~5e8hBe"); P2(258, 65, 8, "~5a8dBa"); P2(226, 97, 6, "5h8eBh"); P2(194, 65, 8, "5c8aBc"); P(238, 3, "3j3u 1h3e5h"); P2(206, 73, 2, "6c8aAc");
    P2(537, 115, 5, "8w7z"); P2(536, 83, 7, "8w7z"); P2(539, 116, 6, "8w7z"); P2(538, 84, 8, "8w7z"); P2(351, 115, 5, "8w7z"); P2(350, 83, 7, "8w7z"); P2(355, 116, 6, "8w7z"); P2(354, 84, 8, "8w7z");
    P2(233, 101, 6, "7hAe"); P2(232, 101, 6, "9h6e"); P2(234, 101, 6, "5h8eBh"); P2(235, 101, 6, "6g6h AgAh"); P2(225, 97, 6, "7hAe"); P2(224, 97, 6, "9h6e"); P2(228, 97, 6, "6g6h AgAh"); P2(229, 97, 6, "@7e7h9h9e"); P2(227, 97, 6, "~5h6f8g9hBf"); P2(201, 69, 8, "7dAb");
    P2(243, 111, 6, "7hAe"); P2(242, 111, 6, "9h6e"); P2(244, 111, 6, "5h8eBh"); P2(246, 111, 6, "6g6h AgAh"); P2(214, 79, 9, "6c6d AcAd"); P2(245, 111, 6, "~5h6f8g9hBf"); P2(250, 117, 6, "7hAe"); P2(249, 117, 6, "9h6e"); P2(252, 117, 6, "6g6h AgAh"); P2(220, 85, 8, "6c6d AcAd"); P2(196, 65, 8, "6c6d AcAd");
    P(237, 3, "3j3u 2h5e"); P(239, 3, "3j3u 1g1h 5g5h"); P2(241, 110, 6, "~5h6f8g9hBf"); P2(231, 99, 6, "8u8x6z"); P2(248, 111, 6, "3uDj"); P2(353, 115, 5, "5e8hBe"); P2(269, 99, 6, "5e8hBe"); P2(382, 122, 5, "5e8hBe"); P2(345, 114, 5, "5e8hBe"); P2(283, 101, 6, "5e8hBe"); P2(263, 99, 6, "7hAe"); P2(324, 110, 6, "7hAe"); P2(347, 115, 5, "7hAe"); P2(380, 122, 5, "8g8h"); P(322, 3, "3f3u 1o5m")
  END FlowMarks;

  (* ---------- words ---------- *)

  PROCEDURE In(VAR list, s: ARRAY OF CHAR; a, z: INTEGER): BOOLEAN;   (* is the word s[a .. z) in the list (with blanks between the words)? *)
    VAR i, k: INTEGER; yes: BOOLEAN;
  BEGIN i := 0; yes := FALSE;
    WHILE ~yes & (list[i] # 0X) DO
      k := a; WHILE (k < z) & (list[i] = s[k]) DO INC(i); INC(k) END;
      IF (k = z) & (list[i] = " ") THEN yes := TRUE ELSE WHILE list[i] > " " DO INC(i) END; IF list[i] = " " THEN INC(i) END END
    END
    RETURN yes
  END In;

  PROCEDURE Titles*(on: BOOLEAN); BEGIN titles := on END Titles;   (* TRUE: after a number a sentence begins too, 1 The desk *)
  PROCEDURE Carry*(on: BOOLEAN); BEGIN carry := on END Carry;   (* TRUE: the texts go on a sentence begun before *)

  PROCEDURE Nice*(s: ARRAY OF CHAR; VAR d: ARRAY OF CHAR);
    VAR i, a, k: INTEGER; c: CHAR; first, change, vowel, up, digit, tied: BOOLEAN;
  BEGIN
    i := 0; WHILE (i < LEN(s)) & (i < LEN(d) - 1) & (s[i] # 0X) DO d[i] := s[i]; INC(i) END; d[i] := 0X;
    IF i > 2 THEN
      i := 0; first := ~carry;
      WHILE d[i] # 0X DO
        c := d[i];
        IF (c >= "A") & (c <= "Z") OR (c >= "a") & (c <= "z") OR (c >= "0") & (c <= "9") THEN
          a := i; change := TRUE; vowel := FALSE; digit := TRUE; tied := (a > 0) & ((d[a - 1] = ".") OR (d[a - 1] = "'"));   (* .TXT, OPAL'S *)
          WHILE (d[i] >= "A") & (d[i] <= "Z") OR (d[i] >= "a") & (d[i] <= "z") OR (d[i] >= "0") & (d[i] <= "9") DO
            c := d[i]; IF (c < "A") OR (c > "Z") THEN change := FALSE END; IF (c < "0") OR (c > "9") THEN digit := FALSE END;
            IF (c = "A") OR (c = "E") OR (c = "I") OR (c = "O") OR (c = "U") OR (c = "Y") THEN vowel := TRUE END; INC(i)
          END;
          IF (i = a + 1) & (d[a] = "S") & (a > 1) & ((d[a - 1] = "/") OR (d[a - 2] >= "0") & (d[a - 2] <= "9")) THEN d[a] := "s"   (* seconds *)
          ELSIF change & (vowel OR tied) & ~In(keep, d, a, i) OR In(sevens, d, a, i) THEN
            up := ~tied & (first OR In(names, d, a, i) OR In(dates, d, a, i) OR In(sevens, d, a, i)); IF up THEN INC(a) END;
            FOR k := a TO i - 1 DO IF (d[k] >= "A") & (d[k] <= "Z") THEN d[k] := CHR(ORD(d[k]) + 32) END END
          END;
          IF ~(digit & titles) THEN first := FALSE END
        ELSE
          IF (c = ".") & (d[i + 1] = " ") THEN first := TRUE END; INC(i)
        END
      END
    END
  END Nice;

  PROCEDURE Latin;
  BEGIN
    D(0, "2fEfEu2u2f");                                         (* what it does not know: a box *)
    D(32, ""); D(33, "8f8p 8t8u"); D(34, "6f6j AfAj"); D(35, "6g4t CgAt 2kFk 1pEp"); D(36, "~DhBg8g3g3k3m8nDoDsDu8u4u2s 8d8w"); D(37, "@1f7f7l1l Df3u @9oFoFu9u");
    D(38, "~CiAf7f4f4i4kEu ~7l2n2q2u7uDuDn"); D(39, "8f8j"); D(40, "~Bd6h6p6sBx"); D(41, "~5dAhApAs5x"); D(42, "8f8n 3hDl Dh3l"); D(43, "8k8s 3oDo"); D(44, "8s8u6x"); D(45, "4oCo"); D(46, "8t8u"); D(47, "Df3x");
    D(48, "@8f2f2m2u8uEuEmEf 8m8n"); D(49, "3i8f8u 3uDu"); D(50, "~2i3f8fDfDjDl9o2u 2uEu"); D(51, "~3g5f8fDfDiDm8m ~8mEmEqEu8u4u2t"); D(52, "BuBf2qEq"); D(53, "Df4f3l ~3l5k8kEkEpEu8u4u2t");
    D(54, "~DhBf8f2f2n2u8uEuEpEl8l3l2p"); D(55, "2fEf6u"); D(56, "@8f3f3i3m8mDmDiDf @8m2m2q2u8uEuEqEm"); D(57, "~4t6u8uEuEmEf8f2f2j2n8nDnEj"); D(COLON, "8l8m 8t8u"); D(59, "8l8m 8s8u6x"); D(60, "Dj3oDt"); D(61, "3mDm 3qDq"); D(62, "3jDo3t"); D(63, "~3h4f8fDfDjDl8m8q 8t8u");
    D(64, "~BtAu7u1u1m1f8fFfFmFqBqBnBk ~Bn Bk8k5k5n5q8qBqBn")
  END Latin;

  PROCEDURE Capitals;
  BEGIN
    D(65, "1u8fFu 4pCp"); D(66, "2f2u ~2f8fDfDiDm8m2m ~2m9mEmEqEu8u2u"); D(67, "~EhCf9f2f2m2u9uCuEs"); D(68, "2f2u ~2f7fEfEmEu7u2u"); D(69, "Ef3f3uEu 3mCm"); D(70, "Ef3f3u 3mCm"); D(71, "~EhCf8f1f1m1u8uEuEn 9nEn"); D(72, "2f2u EfEu 2mEm");
    D(73, "3fDf 8f8u 3uDu"); D(74, "5fDf ~DfDpDu8u4u2s"); D(75, "2f2u Ef2o 6lEu"); D(76, "3f3uEu"); D(77, "1u1f8oFfFu"); D(78, "2u2fEuEf"); D(79, "@8f1f1m1u8uFuFmFf"); D(80, "2u2f ~2f8fEfEjEn8n2n"); D(81, "@8f1f1m1u8uFuFmFf 9rEx"); D(82, "2u2f ~2f8fDfDjDm8m2m 8mEu");
    D(83, "~DhBf8f2f2j2m8mEnEqEu8u4u2s"); D(84, "1fFf 8f8u"); D(85, "~2f2p2u8uEuEpEf"); D(86, "1f8uFf"); D(87, "0f4u8jCuGf"); D(88, "1fEu Ef1u"); D(89, "1f8nFf 8n8u"); D(90, "2fEf2uEu"); D(91, "Bd6d6xBx"); D(92, "3fDx"); D(93, "5dAdAx5x"); D(94, "3l8fDl"); D(95, "0xGx"); D(96, "5d9h")
  END Capitals;

  PROCEDURE Small;
  BEGIN
    D(97, "~3k6j8jDjDnDu ~DoAn7n2n2q2u7uDuDq"); D(98, "3f3u ~3o4j8jEjEoEu8u4u3p"); D(99, "~DkBj9j2j2o2u9uBuDt"); D(100, "DfDu ~DoCj8j2j2o2u8uCuDp"); D(101, "2nEn ~EnEj8j2j2o2u9uCuEt"); D(102, "~DfBf8f8i8u 3kDk"); D(103, "~DoCj8j2j2o2u8uCuDp ~DjDuDz8z5z3y"); D(104, "3f3u ~3p4j9jDjDnDu");
    D(105, "8f8g 4j8j8u 3uDu"); D(106, "9f9g 5j9j ~9j9u9z6z3z"); D(107, "3f3u Dj3q 7nEu"); D(108, "3f7f7p ~7p7uAuDu"); D(109, "1j1u ~1n2j5j8j8n8u ~8n9jCjFjFnFu"); D(110, "3j3u ~3p4j9jDjDnDu"); D(111, "@8j2j2o2u8uEuEoEj"); D(112, "3j3z ~3o4j8jEjEoEu8u4u3p"); D(113, "DjDz ~DoCj8j2j2o2u8uCuDp"); D(114, "4j4u ~4p5jAjCjDk");
    D(115, "~DkBj8j3j3l3nAoDoDrDu8u5u2t"); D(116, "~7g7o7uBuDu 3jDj"); D(117, "~3j3q3u7uCuDp DjDu"); D(118, "2j8uEj"); D(119, "0j4u8mCuGj"); D(120, "2jEu Ej2u"); D(121, "2j8u Ej7w ~7w6z2z"); D(122, "3jDj3uDu"); D(123, "~Cd8d8h8m4n ~4n8n8r8xCx"); D(124, "8d8y"); D(125, "~4d8d8h8mCn ~Cn8n8r8x4x"); D(126, "~2p4m8oCqEn")
  END Small;

  PROCEDURE Copy2(c, base: INTEGER; mark: ARRAY OF CHAR);   (* a letter with something more *)
    VAR s: ARRAY 72 OF CHAR; i, j: INTEGER;
  BEGIN i := 0; WHILE def[quick[base]][i] # 0X DO s[i] := def[quick[base]][i]; INC(i) END; s[i] := " "; INC(i);
    j := 0; WHILE (j < LEN(mark)) & (mark[j] # 0X) & (i < 71) DO s[i] := mark[j]; INC(i); INC(j) END; s[i] := 0X; D(c, s)
  END Copy2;

  PROCEDURE Others;
  BEGIN
    (* Romanian, both ways of writing s and t *)
    Copy2(259, 97, "~4e8iCe"); Copy2(258, 65, "~4a8dCa"); Copy2(226, 97, "4h8eCh"); Copy2(194, 65, "4c8aCc"); D(238, "4j8j8u 3uDu 4h8eCh"); Copy2(206, 73, "4c8aCc");
    Copy2(537, 115, "8w7z"); Copy2(536, 83, "8w7z"); Copy2(539, 116, "Aw9z"); Copy2(538, 84, "8w7z"); Copy2(351, 115, "8w7z"); Copy2(350, 83, "8w7z"); Copy2(355, 116, "Aw9z"); Copy2(354, 84, "8w7z");
    Copy2(233, 101, "7hBe"); Copy2(232, 101, "9h5e"); Copy2(225, 97, "7hBe"); Copy2(224, 97, "9h5e"); Copy2(234, 101, "4h8eCh"); Copy2(243, 111, "7hBe"); Copy2(246, 111, "5g5h BgBh"); Copy2(252, 117, "5g5h BgBh"); Copy2(228, 97, "5g5h BgBh"); Copy2(231, 99, "9w8z"); Copy2(241, 110, "~4h6e9hCe");
    (* signs *)
    D(8211, "2oEo"); D(8212, "0oGo"); D(8222, "5s5u3x BsBu9x"); D(8220, "5f3h3j Bf9h9j"); D(8221, "5f5h3j BfBh9j"); D(8217, "8f8h6j"); D(8216, "9f7h7j"); D(8230, "3t3u 8t8u DtDu"); D(8226, "7n9n9p7p7n 8o"); D(183, "8n8o"); D(176, "@8f5f5i5l8lBlBiBf"); D(171, "7k3o7s Dk9oDs"); D(187, "3k7o3s 9kDo9s");
    D(215, "3kDs Dk3s"); D(247, "3oDo 8j8k 8s8t"); D(177, "8h8p 3lDl 3tDt"); D(178, "~4e6b8bBbBe4i 4iBi"); D(179, "5bBb8e ~8eBeBi8i5i"); D(185, "5d8b8i"); D(189, "5d8b8i"); D(8315, "4hCh"); D(955, "3f6fEu 8l2u"); D(960, "1kFk 5k5u BkBu"); D(916, "8f1uFu8f"); D(8712, "~Dj8j3j3o3u8uDu 3oDo"); D(8801, "3lDl 3oDo 3rDr"); D(8800, "3mDm 3qDq Bj5t"); D(8804, "Dg3lDq 3uDu"); D(8805, "3gDl3q 3uDu");
    D(8592, "1oFo 6j1o6t"); D(8594, "1oFo AjFoAt"); D(8593, "8f8u 3k8fDk"); D(8595, "8f8u 3p8uDp"); D(8596, "1oFo 5k1o5s BkFoBs"); D(10003, "2o6uEh"); D(9679, "7m9m Bo9q7q5o7m 6o Ao 8n8p 7n9p 9n7p"); D(9650, "8i2tEt8i 8k4sCs8k 8n6r Ar8n 8o8q"); D(9632, "3jDjDt3t3j 5l Bl Br5r5l 7n9n9p7p7n");
    (* lines, for programs that draw tables *)
    D(9472, "0nGn"); D(9474, "8a8z"); D(9484, "8z8nGn"); D(9488, "0n8n8z"); D(9492, "8a8nGn"); D(9496, "8a8n0n"); D(9500, "8a8z 8nGn"); D(9508, "8a8z 0n8n"); D(9516, "0nGn 8n8z"); D(9524, "0nGn 8a8n"); D(9532, "0nGn 8a8z")
  END Others;

BEGIN
  n := 0; used := 0; nk := 0; fw := 9; flow := FALSE; half := 0; Latin; Capitals; Small; Others;
  pn := 0; WHILE pn < 1024 DO pquick[pn] := -1; INC(pn) END; pn := 0; FlowSmall; FlowCapitals; FlowSigns; FlowMarks;
  names := "ARIEL ECHO OBERON MAB COBWEB TITANIA PUCK MUSTARDSEED MOTH IRIS PHILOMEL PEASEBLOSSOM JUNO QUINCE CERES NORA HERNE ROBIN PIXIPOGO PION CLAUDE JAHBALON CUBICUM SALAMANDRA ANDROID FEDORA YOUTUBE WIKIPEDIA I VIOLA PORTIA ILYRIUM AUTOLYCUS GITHUB ARCH CHACHA20 POLY1305 ";
  dates := "JANUARY FEBRUARY MARCH APRIL MAY JUNE JULY AUGUST SEPTEMBER OCTOBER NOVEMBER DECEMBER MONDAY TUESDAY WEDNESDAY THURSDAY FRIDAY SATURDAY SUNDAY ";
  sevens := "TOOR7 TOR7 BYZ7 "; carry := FALSE; titles := FALSE;
  keep := "FPS LFO OLLX OLL OK PI PDF URL NEP APK SEQ AAC AVI HLS OGG WEBM SHA IV ELF USB SATA AHCI NVME RAID BIOS ERASE "
END Letters1.
