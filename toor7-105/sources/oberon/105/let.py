import re
p='/home/claude/w5/pix/Letters1.Mod'; s=open('/home/claude/k104/pixipogo/Letters1.Mod').read()
def rep(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a); s=s.replace(a,b)
rep('''     With w = 6 m a sign takes''','''       Letters1.Adv(w, ch, bold)           Toor7-105, the letters as wide as they are (Flow): how far it is from ch to the next letter; the sign itself is
       Letters1.Flow(ch)                   drawn as the sign Flow(ch), and what does not fit in a cell (m, w, M ...) as Flow(ch) + 1 in the cell after it
     With w = 6 m a sign takes''')
rep('''    POOL = 3000000; HN = 8192;''','''    PN = 240; FLOW = 57344;   (* the letters as wide as they are: signs 0E000H .. of the part of Unicode that is nobody's *)
    POOL = 3000000; HN = 8192;''')
rep('''    fw: INTEGER;
''','''    fw: INTEGER;
    pdef: ARRAY PN, 72 OF CHAR; pcode, pright, pside, pof: ARRAY PN OF INTEGER; pn: INTEGER; pquick: ARRAY 1024 OF INTEGER;   (* the strokes, the sign, the last place with ink, the place after it (in 1/15 of w); the first letter an accent sits on *)
    flow: BOOLEAN; half: INTEGER;                      (* what is being drawn: one of them; its first or second cell *)
''')
rep('''  BEGIN IF c >= "A" THEN v := ORD(c) - 55 ELSE v := ORD(c) - 48 END
    RETURN 0.5 + FLT(v) * FLT(fw - 1) / 16.0
  END X;''','''    VAR r: REAL;
  BEGIN IF c >= "A" THEN v := ORD(c) - 55 ELSE v := ORD(c) - 48 END;
    IF ~flow THEN r := 0.5 + FLT(v) * FLT(fw - 1) / 16.0
    ELSE r := FLT(v) * FLT(fw) / 15.0; IF fw < 22 THEN r := FLT(FLOOR(r + 0.5)) END; r := r + 0.5 - FLT(half * fw)   (* small letters: the stems on whole points *)
    END
    RETURN r
  END X;''')
s=s.replace('''  PROCEDURE X(c: CHAR): REAL;
    VAR v: INTEGER;
    VAR r: REAL;''','''  PROCEDURE X(c: CHAR): REAL;
    VAR v: INTEGER; r: REAL;''')
s=s.replace('''  PROCEDURE X(c: CHAR): REAL;
    VAR v: INTEGER;
''','''  PROCEDURE X(c: CHAR): REAL;
    VAR v: INTEGER; r: REAL;
''').replace('    VAR v: INTEGER; r: REAL;\n    VAR r: REAL;\n','    VAR v: INTEGER; r: REAL;\n')
rep('''    ELSE r := lev[3] + (lev[4] - lev[3]) * FLT(v - 20) / 5.0
    END
''','''    ELSE r := lev[3] + (lev[4] - lev[3]) * FLT(v - 20) / 5.0
    END;
    IF flow & (fw < 22) THEN r := FLT(FLOOR(r)) + 0.5 END
''')
rep('''    WHILE def[k][i] # 0X DO
      mode := " "; IF (def[k][i] = "~") OR (def[k][i] = "@") THEN mode := def[k][i]; INC(i) END;
      j := i; WHILE (def[k][j] # 0X) & (def[k][j] # " ") DO INC(j) END;
      Stroke(k, i, j, mode); i := j; IF def[k][i] = " " THEN INC(i) END
    END;''','''    IF flow THEN i := 0; WHILE pdef[k][i] # 0X DO cur[i] := pdef[k][i]; INC(i) END ELSE i := 0; WHILE def[k][i] # 0X DO cur[i] := def[k][i]; INC(i) END END; cur[i] := 0X; i := 0;
    WHILE cur[i] # 0X DO
      mode := " "; IF (cur[i] = "~") OR (cur[i] = "@") THEN mode := cur[i]; INC(i) END;
      j := i; WHILE (cur[j] # 0X) & (cur[j] # " ") DO INC(j) END;
      Stroke(i, j, mode); i := j; IF cur[i] = " " THEN INC(i) END
    END;''')
rep('''  PROCEDURE Stroke(k, from, to: INTEGER; mode: CHAR);   (* def[k][from .. to) *)''','''  PROCEDURE Stroke(from, to: INTEGER; mode: CHAR);   (* cur[from .. to) *)''')
rep('''x[m] := X(def[k][i]); y[m] := Y(def[k][i + 1]);''','''x[m] := X(cur[i]); y[m] := Y(cur[i + 1]);''')
rep('''    sx, sy, ex, ey: ARRAY 200 OF REAL;''','''    cur: ARRAY 72 OF CHAR;                             (* the strokes of the sign being drawn *)
    sx, sy, ex, ey: ARRAY 200 OF REAL;''')
rep('''      k := 0; IF (ch >= 0) & (ch < 1024)''','''      flow := (ch >= FLOW) & (ch < FLOW + 2 * PN); half := 0;
      k := 0; IF flow THEN k := (ch - FLOW) DIV 2; half := (ch - FLOW) MOD 2 ELSIF (ch >= 0) & (ch < 1024)''')
rep('''      r := FLT(w) * 0.07; IF r < 0.62 THEN r := 0.62 END; IF bold THEN r := r * 1.55 END;''','''      r := FLT(w) * 0.07; IF r < 0.62 THEN r := 0.62 END; IF bold THEN r := r * 1.55 END; IF flow & bold & (w > 14) THEN r := r * 0.9 END; IF flow THEN lev[4] := FLT(h) - r - 0.6 END;''')
rep('''r0 := used; Draw(k, used, w, h, r); used''','''r0 := used; Draw(k, used, w, h, r); flow := FALSE; half := 0; used''')
rep('''  (* ---------- words ---------- *)
''','''  (* ---------- the letters as wide as they are ---------- *)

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
    P(55, 2, "1fBf5u"); P(56, 2, "@3f3m Am Af"); P(57, 2, "~3s4u6uBuBmBf6f2f2k2o6oBoBk");
    P(46, 3, "3t3u"); P(44, 3, "3t3u2x"); P(COLON, 3, "3k3l 3t3u"); P(59, 3, "3k3l 3t3u2x"); P(33, 3, "3f3p 3t3u"); P(63, 2, "~1i2f5fAfAiAl5m5q 5t5u"); P(45, 2, "1o6o"); P(40, 1, "~6d2h2n2s6x"); P(41, 2, "~1d5h5n5s1x"); P(47, 1, "7f1x"); P(92, 1, "1f7x");
    P(39, 2, "2f2j"); P(34, 2, "2f2j 6f6j"); P(91, 1, "5d2d2x5x"); P(93, 2, "1d4d4x1x"); P(43, 2, "1oDo 7i7u"); P(61, 2, "1mDm 1qDq"); P(60, 2, "Di2oDu"); P(62, 2, "2iDo2u"); P(95, 0, "0wCw"); P(42, 2, "4f4k 1g7j 7g1j"); P(124, 3, "2d2x"); P(126, 2, "~1p3m5m7oAqCqDn");
    P(123, 1, "~6d3d3h3n1n ~1n3n3s3x6x"); P(125, 2, "~1d4d4h4n6n ~6n4n4s4x1x"); P(35, 2, "5f3u Af8u 2kCk 1pBp"); P(37, 2, "@1f1l6l6f @AoAuFuFo Df3u"); P(38, 1, "~EuCu9r4k3f7fAfBj4lBn1o1u6uBuDn"); P(36, 2, "~BhAf6f2f2j2m6mBmBqBu6u2u1s 6d6w"); P(64, 2, "~DqBrBnBj7j5j5n5s8sBsBo ~BnBsFsFnFf9f1f1n1xAx");
    P(94, 2, "1l5fAl"); P(96, 2, "2f5h");
    P(8211, 2, "1oAo"); P(8212, 1, "1oJo"); P(8216, 2, "4f2h2j"); P(8217, 2, "3f3h1j"); P(8218, 2, "3s3u1x"); P(8220, 2, "4f2h2j 9f7h7j"); P(8221, 2, "3f3h1j 8f8h6j"); P(8222, 2, "3s3u1x 8s8u6x"); P(8226, 3, "3m6m 3n6n 3o6o"); P(8230, 3, "2t2u 7t7u Ct Cu"); P(183, 3, "2n2o");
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
''')
rep('''  n := 0; used := 0; nk := 0; fw := 9; Latin; Capitals; Small; Others;''','''  n := 0; used := 0; nk := 0; fw := 9; flow := FALSE; half := 0; Latin; Capitals; Small; Others;
  pn := 0; WHILE pn < 1024 DO pquick[pn] := -1; INC(pn) END; pn := 0; FlowSmall; FlowCapitals; FlowSigns; FlowMarks;''')
s=s.replace('P(56, 2, "@3f3m Am Af")','P(56, 2, "@3f3mAmAf @1m1uBuBm")').replace('7t7u Ct Cu','7t7u CtCu').replace('pof: ARRAY PN','pspare: ARRAY PN').replace('pcode, pright, pside, pspare: ARRAY PN OF INTEGER','pcode, pright, pside: ARRAY PN OF INTEGER').replace('; the first letter an accent sits on *)',' *)')
open(p,'w').write(s)
g=open('/home/claude/k104/pixipogo/OllGL7.Mod').read()
a='''  PROCEDURE Raw2D*('''
assert g.count(a)==1
g=g.replace(a,'''  PROCEDURE Flow2D*(x, y, ch, wd, c: INTEGER): INTEGER;   (* Toor7-105: the letter ch as wide as it is; how far the next one is *)
    VAR a, f: INTEGER;
  BEGIN a := Letters1.Adv(wd, ch, bold);
    IF ch > 32 THEN f := Letters1.Flow(ch); Thing(SIGNK, x, y - Letters1.Cap(wd), wd, f, ORD(bold), 0, c); IF (a > wd) & (f # ch) THEN Thing(SIGNK, x + wd, y - Letters1.Cap(wd), wd, f + 1, ORD(bold), 0, c) END END
    RETURN a
  END Flow2D;

'''+a)
open('/home/claude/w5/pix/OllGL7.Mod','w').write(g)
