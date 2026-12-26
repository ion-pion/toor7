MODULE Avc2;  (* AVC 2 (26 Dec 2026, Toor7-103; AVC 1: 25 Dec 2026, Toor7-100): the pictures of an H.264 film (ITU-T H.264, 2003), for Nora and Juno.
     Baseline, Main and High, 8 bits, 4:2:0, whole pictures (no interlaced ones): I, P and B slices, CAVLC and CABAC, 8x8 transform, weights, long references.
     Config takes the box "avcC" of an MP4 film; Decode takes a sample (one picture) and says in which place of the store it is; the player keeps it with
     Hold and lets it go with Drop. What the film says is never trusted: a broken film gives broken pictures, not a stopped program.
     The work has two halves. The reader (Decode) goes through the bits of the film and writes a list of what has to be done, square after square (Q).
     The worker (Step) does it: takes blocks from other pictures, guesses from the neighbours, adds the transforms, softens the edges - on the points of the
     pictures (Y, then U, then V, one byte each). The two halves can go at the same time: the second processor of the computer runs Worker, which follows the
     list; without it the reader does the list itself. They share the list, a few numbers (sh) and, for each picture, what the softening has to know
     (inf, nzm, mv, rfU); a place in the store is used again only after all pictures that take from it are done (busy). Ready says if a picture is done.
     Nothing between "the worker" and "the writer" may call the system or another module, only the assembly (Mesh8): it may run on the other processor.
     Pion & Claude, 25.12.2026 / 26.12.2026 *)

  IMPORT Mesh8, AvcB2;

  CONST
    POOL = 67108864;              (* all the pictures: 64 MB *)
    MAXMB = 8704;                 (* squares of 16 x 16: up to 1920 x 1088 and a little *)
    MAXF* = 20;                   (* pictures in the store *)
    MVS = 3000000; RFS = 800000;  (* the motion of all pictures *)
    QN = 4194304;                 (* the list *)
    MOST = 1200;                  (* no square needs more of it *)
    ES = 32;
    (* what stands in the list: the kind in the first 4 bits *)
    PIC = 1; ROWS = 2; ENDS = 3; DUP = 4; SAME = 5; SMALL = 6; BIG = 7; RAWS = 8; INTERS = 9; WRAP = 10;
    (* sh *)
    HEAD = 0; TAIL = 16; DONE = 32; STOP = 48; LAST = 49; QUIT = 50;
    NS = 32; NP = 64; SF = 32; PF = 32;
    (* fields of a sequence set *)
    sOK = 0; sW = 1; sH = 2; sFN = 3; sPT = 4; sPL = 5; sRef = 6; sFMO = 7; sAFF = 8; sD8 = 9; sCL = 10; sCR = 11; sCT = 12; sCB = 13; sDZ = 14; sNR = 15; sTB = 16;
    sNC = 17; sGap = 18; sMat = 19; sFull = 20; sSW = 21; sSH = 22; sBad = 23; sList = 24;
    (* fields of a picture set *)
    pOK = 0; pS = 1; pCab = 2; pPO = 3; pL0 = 4; pL1 = 5; pWP = 6; pWB = 7; pQP = 8; pQC = 9; pDF = 10; pCI = 11; pRd = 12; pT8 = 13; pQ2 = 14; pBad = 15; pList = 16;
    (* kinds of squares *)
    I4 = 0; I8 = 1; I16 = 2; RAW = 3; INTER = 4; PSKIP = 5; BDIR = 6; BSKIP = 7;


  VAR
    (* the list and what belongs to it *)
    Y*: ARRAY POOL + 64 OF CHAR;
    Q*: ARRAY QN OF INTEGER;
    sh*: ARRAY 64 OF INTEGER;     (* HEAD: the list is written up to here; TAIL: and done up to here; DONE: how many pictures; STOP: leave all that waits; QUIT: the worker goes home *)
    inf*, nzm*: ARRAY MAXF * MAXMB OF INTEGER;   (* for each picture and square, see Smooth in film.s *)
    mv*: ARRAY MVS OF INTEGER;    (* y * 65536 + x + 32768, for each 4x4 *)
    rfU*: ARRAY RFS OF INTEGER;   (* for each 8x8: which picture *)
    qa, lim: INTEGER;             (* the writer: here, and up to there there is room *)
    two*: BOOLEAN;                (* the worker runs on the other processor *)
    waits*: INTEGER;              (* how often the writer had to wait for it *)
    tick, help: PROCEDURE; hasTick, hasHelp: BOOLEAN;   (* the reader calls tick after every row of squares; the worker calls help between two squares (it may not call the system) *)
    noSoft*: BOOLEAN;             (* leave the edges as they are: faster, not exact *)
    kr: INTEGER;                  (* the worker: where it is in the list *)
    kCur, kW, kH, kW2, kB, kU, kV, kSoft, kw, kh: INTEGER;   (* its picture; kSoft: rows already softened *)
    par: ARRAY 16 OF INTEGER;
    eb: ARRAY 1024 OF CHAR; t2: ARRAY 272 OF CHAR; pb: ARRAY 800 OF CHAR;   (* a block from past the edge; halves; the second guess: Y 16 x 16, U at 256, V at 264, 16 a line *)
    h4, h8: ARRAY 256 OF INTEGER; kx, ky: ARRAY 16 OF INTEGER;
    (* the reader *)
    sp: ARRAY NS * SF OF INTEGER; pp: ARRAY NP * PF OF INTEGER;
    sl: ARRAY NS * 224 OF CHAR; pl: ARRAY NP * 224 OF CHAR;       (* the weights of the coefficients: 6 lists of 16, 2 of 64 (0 = not said) *)
    offs: ARRAY NS * 256 OF INTEGER;                              (* POC type 1 *)
    lenSize: INTEGER;
    why*: INTEGER;       (* 0; 1 interlaced; 2 not 8 bits 4:2:0; 3 too big; 4 strange order of the squares; 5 nothing to begin with *)
    (* what is active *)
    aS, aP: INTEGER;
    mbw*, mbh*, W*, H*: INTEGER;          (* in squares; the store's line and height *)
    cx*, cy*, cw*, ch*: INTEGER;          (* the part that is shown *)
    sarW*, sarH*, matrix*, full*: INTEGER;
    nf*, fs: INTEGER;                     (* pictures in the store, bytes of one *)
    n4, n8, w4, w2: INTEGER;
    dq4: ARRAY 6 * 52 * 16 OF INTEGER; dq8: ARRAY 2 * 52 * 64 OF INTEGER; one: ARRAY 16 OF INTEGER;
    (* the pictures *)
    ref: ARRAY MAXF OF INTEGER;           (* 0 not needed, 1 short, 2 long *)
    hold: ARRAY MAXF OF INTEGER;          (* the player has it *)
    busy, seq: ARRAY MAXF OF INTEGER;     (* the last picture (number) that takes from this one; its own number *)
    dirty0, dirty1: ARRAY MAXF OF BOOLEAN;   (* there are motions in its first, in its second list *)
    fnum, fwrap, ltix, poc, uid: ARRAY MAXF OF INTEGER;
    rfI: ARRAY RFS OF INTEGER;            (* for each 8x8: the index of the reference *)
    cur, last, uids, pn: INTEGER;         (* pn: how many pictures were written into the list *)
    (* the slice *)
    ty: INTEGER;         (* 0 P, 1 B, 2 I *)
    fn, idrPic, pocL, pocD, pocD1, spatial, lgY, lgC, wmode, qp, dbOff, dbA, dbB, sNo: INTEGER;
    nr: ARRAY 2 OF INTEGER;                   (* references in use *)
    rl, rlong: ARRAY 2 * 33 OF INTEGER;       (* the lists *)
    wW, wO: ARRAY 2 * 33 * 3 OF INTEGER;      (* the weights *)
    imp: ARRAY 33 * 33 OF INTEGER;            (* implicit: w1 *)
    dsf: ARRAY 33 OF INTEGER;                 (* distance scale factors for the direct squares *)
    prevFN, prevFNO, prevPocH, prevPocL, prevRef, rfc: INTEGER; isIdr, lost: BOOLEAN;
    nmm: INTEGER; mm: ARRAY 3 * 66 OF INTEGER; idrLong: BOOLEAN;
    ltMax: INTEGER;
    (* the squares of the picture *)
    slc: ARRAY MAXMB OF INTEGER;              (* which slice, -1 not here yet *)
    tp, cbp, t8f, icp, dcf: ARRAY MAXMB OF CHAR;
    soff: ARRAY MAXMB OF INTEGER;             (* softening, for each slice *)
    nz, i4m: ARRAY MAXMB * 16 OF CHAR;        (* how many coefficients; the direction guessed from + 1 (0: none) *)
    nzc: ARRAY 2 * MAXMB * 4 OF CHAR;
    mdx, mdy: ARRAY 2 * MAXMB * 16 OF CHAR;   (* the size of the motion differences *)
    rgt: ARRAY 2 * MAXMB * 4 OF CHAR;         (* 1: the reference is not the first one *)
    done, nextMb: INTEGER; inOrder: BOOLEAN; lists: INTEGER;   (* lists: 1 = a B slice was there *)
    (* the square *)
    mb, mx, my, x4, y4, b4, b8, bc: INTEGER;  (* its number, place, place in the 4x4s, the first 4x4, 8x8, colour 4x4 *)
    avA, avB, avC, avD: BOOLEAN;
    cab: BOOLEAN; lastDq, qcOff: INTEGER;
    nzb, np: INTEGER; one1: BOOLEAN;          (* its blocks with coefficients (bits); how many parts; one motion for all of it *)
    dc: ARRAY 16 OF INTEGER; t: ARRAY 4 OF INTEGER;
    mc: ARRAY 2 * 40 OF INTEGER; rc: ARRAY 2 * 40 OF INTEGER;    (* motion and references around and in the square: 9 + x + y * 8 *)
    dirSub: ARRAY 4 OF BOOLEAN; subT, subM: ARRAY 4 OF INTEGER;
    dRef: ARRAY 2 OF INTEGER; dMv: ARRAY 2 OF INTEGER;           (* spatial direct *)
    zz4, zz8, zt4, zt8, bx, by, ord: ARRAY 64 OF INTEGER;        (* the zigzags, and turned; the place of the 4x4 number k *)
    cbI, cbP, qcT: ARRAY 64 OF INTEGER;
    dfl: ARRAY 224 OF CHAR;                                      (* the standard's own weights *)
    fast*: BOOLEAN;      (* skip the pictures nobody needs *)
    errors*: INTEGER;

  (* ---------- the worker ---------- *)

  PROCEDURE Quarter(d, ds: INTEGER; own: BOOLEAN; s: ARRAY OF CHAR; sa, ss, w, h, fx, fy: INTEGER);   (* the light, at quarters of a point: means of halves; own: into pb *)

    PROCEDURE Do(VAR o: ARRAY OF CHAR; d, ds: INTEGER; s: ARRAY OF CHAR; sa, ss, w, h, fx, fy: INTEGER);
    BEGIN
      IF fy = 0 THEN
        IF fx = 0 THEN Mesh8.Join(o, d, ds, s, sa, ss, s, sa, ss, w, h)
        ELSE Mesh8.Half(o, d, ds, s, sa, ss, w, h, 0); IF fx # 2 THEN Mesh8.Join(o, d, ds, o, d, ds, s, sa + fx DIV 2, ss, w, h) END
        END
      ELSIF fx = 0 THEN Mesh8.Half(o, d, ds, s, sa, ss, w, h, 1); IF fy # 2 THEN Mesh8.Join(o, d, ds, o, d, ds, s, sa + fy DIV 2 * ss, ss, w, h) END
      ELSIF fx = 2 THEN
        Mesh8.Half(o, d, ds, s, sa, ss, w, h, 2); IF fy # 2 THEN Mesh8.Half(t2, 0, 16, s, sa + fy DIV 2 * ss, ss, w, h, 0); Mesh8.Join(o, d, ds, o, d, ds, t2, 0, 16, w, h) END
      ELSIF fy = 2 THEN Mesh8.Half(o, d, ds, s, sa, ss, w, h, 2); Mesh8.Half(t2, 0, 16, s, sa + fx DIV 2, ss, w, h, 1); Mesh8.Join(o, d, ds, o, d, ds, t2, 0, 16, w, h)
      ELSE Mesh8.Half(o, d, ds, s, sa + fy DIV 2 * ss, ss, w, h, 0); Mesh8.Half(t2, 0, 16, s, sa + fx DIV 2, ss, w, h, 1); Mesh8.Join(o, d, ds, o, d, ds, t2, 0, 16, w, h)
      END
    END Do;

  BEGIN IF own THEN Do(pb, d, ds, s, sa, ss, w, h, fx, fy) ELSE Do(Y, d, ds, s, sa, ss, w, h, fx, fy) END
  END Quarter;

  PROCEDURE DoTake(own: BOOLEAN; from, m, dY, dC, w, h: INTEGER);   (* the block w x h (points of light) from the picture that begins at "from", at m = y * 65536 + x in quarters; to the place dY and dC (U; V follows), or into pb *)
    VAR x, y, ix, iy, k, cb, st: INTEGER;
  BEGIN
    x := m MOD 65536 - 32768; y := ASR(m, 16); ix := ASR(x, 2); iy := ASR(y, 2); st := kW; IF own THEN st := 16 END;
    IF (ix >= 2) & (iy >= 2) & (ix + w + 3 <= kW) & (iy + h + 3 <= kH) THEN Quarter(dY, st, own, Y, from + iy * kW + ix, kW, w, h, x MOD 4, y MOD 4)
    ELSE Mesh8.Edge(eb, Y, from, kW, kW, kH, ix - 2, iy - 2, w + 5, h + 5); Quarter(dY, st, own, eb, 2 * ES + 2, ES, w, h, x MOD 4, y MOD 4)
    END;
    w := w DIV 2; h := h DIV 2; ix := ASR(x, 3); iy := ASR(y, 3); cb := from + kW * kH;
    FOR k := 0 TO 1 DO
      IF (ix >= 0) & (iy >= 0) & (ix + w + 1 <= kW2) & (iy + h + 1 <= kH DIV 2) THEN
        IF own THEN Mesh8.Eighth(pb, dC, 16, Y, cb + iy * kW2 + ix, kW2, w, h, x MOD 8, y MOD 8) ELSE Mesh8.Eighth(Y, dC, kW2, Y, cb + iy * kW2 + ix, kW2, w, h, x MOD 8, y MOD 8) END
      ELSE Mesh8.Edge(eb, Y, cb, kW2, kW2, kH DIV 2, ix, iy, w + 1, h + 1);
        IF own THEN Mesh8.Eighth(pb, dC, 16, eb, 0, ES, w, h, x MOD 8, y MOD 8) ELSE Mesh8.Eighth(Y, dC, kW2, eb, 0, ES, w, h, x MOD 8, y MOD 8) END
      END;
      cb := cb + kW2 * (kH DIV 2); IF own THEN dC := dC + 8 ELSE dC := dC + kW2 * (kH DIV 2) END
    END
  END DoTake;

  PROCEDURE DoPiece(mx, my: INTEGER);   (* a part of a square with one motion, at Q[r] *)
    VAR v, x, y, w, h, dY, dC, k, p, w0, w1, lg, o, ww, hh, d, st, f: INTEGER; a, b: BOOLEAN;
  BEGIN
    v := Q[kr]; INC(kr);
    x := v MOD 4 * 4; y := v DIV 4 MOD 4 * 4; w := v DIV 16 MOD 4 * 4 + 4; h := v DIV 64 MOD 4 * 4 + 4; a := ODD(v DIV 256); b := ODD(v DIV 512);
    dY := kB + (my * 16 + y) * kW + mx * 16 + x; dC := kU + (my * 16 + y) DIV 2 * kW2 + mx * 8 + x DIV 2; f := y * 16 + x;
    IF a THEN DoTake(FALSE, v DIV 2048 MOD 32 * (kW * kH * 3 DIV 2), Q[kr], dY, dC, w, h); INC(kr) END;
    IF b THEN
      IF a THEN DoTake(TRUE, v DIV 65536 MOD 32 * (kW * kH * 3 DIV 2), Q[kr], f, 256 + y * 8 + x DIV 2, w, h); INC(kr);
        IF ~ODD(v DIV 1024) THEN   (* the mean of both *)
          Mesh8.Join(Y, dY, kW, Y, dY, kW, pb, f, 16, w, h); ww := w DIV 2; hh := h DIV 2;
          Mesh8.Join(Y, dC, kW2, Y, dC, kW2, pb, 256 + y * 8 + x DIV 2, 16, ww, hh); dC := dC + kW2 * (kH DIV 2); Mesh8.Join(Y, dC, kW2, Y, dC, kW2, pb, 264 + y * 8 + x DIV 2, 16, ww, hh)
        END
      ELSE DoTake(FALSE, v DIV 65536 MOD 32 * (kW * kH * 3 DIV 2), Q[kr], dY, dC, w, h); INC(kr)
      END
    END;
    IF ODD(v DIV 1024) THEN   (* with weights: for the light, U, V *)
      FOR k := 0 TO 2 DO
        p := Q[kr]; INC(kr); w0 := p MOD 512 - 256; w1 := p DIV 512 MOD 512 - 256; lg := p DIV 262144 MOD 8; o := ASR(p, 21);
        IF k = 0 THEN d := dY; st := kW; ww := w; hh := h ELSE d := dC + (k - 1) * (kW2 * (kH DIV 2)); st := kW2; ww := w DIV 2; hh := h DIV 2; f := 248 + k * 8 + y * 8 + x DIV 2 END;
        IF a & b THEN Mesh8.Two(Y, d, st, pb, f, ww, hh, w0, w1, o, lg) ELSE Mesh8.One(Y, d, st, ww, hh, w0, o, lg) END
      END
    END
  END DoPiece;

  PROCEDURE DoColours(at, c: INTEGER);   (* the coefficients of the colours: c: 2 bits for each of 8 blocks. at: the square in U *)
    VAR k, d: INTEGER;
  BEGIN
    k := 0;
    WHILE c # 0 DO
      IF c MOD 4 # 0 THEN
        d := at + k DIV 2 MOD 2 * 4 * kW2 + k MOD 2 * 4; IF k > 3 THEN d := d + kW2 * (kH DIV 2) END;
        IF c MOD 4 = 2 THEN Mesh8.Add4(Y, d, kW2, Q, kr); kr := kr + 8 ELSE Mesh8.AddDC(Y, d, kW2, 4, Q[kr]); INC(kr) END
      END;
      c := c DIV 4; INC(k)
    END
  END DoColours;

  PROCEDURE DoLight(at, c: INTEGER; t8: BOOLEAN);   (* the coefficients of the light *)
    VAR k, d: INTEGER;
  BEGIN
    k := 0;
    IF t8 THEN WHILE k < 4 DO IF ODD(ASR(c, k * 8 + 1)) THEN Mesh8.Add8(Y, at + k DIV 2 * 8 * kW + k MOD 2 * 8, kW, Q, kr); kr := kr + 32 END; INC(k) END
    ELSE
      WHILE c # 0 DO
        IF c MOD 4 # 0 THEN
          d := at + ky[k] * kW + kx[k];
          IF c MOD 4 = 2 THEN Mesh8.Add4(Y, d, kW, Q, kr); kr := kr + 8 ELSE Mesh8.AddDC(Y, d, kW, 4, Q[kr]); INC(kr) END
        END;
        c := ASR(c, 2) MOD 40000000H; INC(k)
      END
    END
  END DoLight;

  PROCEDURE DoSmall(v: INTEGER);   (* a square of 4x4s or 8x8s, each guessed from what is round it *)
    VAR k, mb, aY, aC, h, c, cc, d, m0, m1, m, cm: INTEGER;
  BEGIN
    mb := v DIV 16 MOD 16384; h := v DIV 262144 MOD 16; cm := v DIV 4194304 MOD 4;
    aY := kB + mb DIV kw * 16 * kW + mb MOD kw * 16; aC := kU + mb DIV kw * 8 * kW2 + mb MOD kw * 8;
    m0 := Q[kr + 1]; m1 := Q[kr + 2]; kr := kr + 3; c := 0; cc := 0; IF ODD(v DIV 134217728) THEN c := Q[kr]; cc := Q[kr + 1]; kr := kr + 2 END;
    IF ODD(v DIV 67108864) THEN
      FOR k := 0 TO 3 DO
        IF k < 2 THEN m := ASR(m0, k * 16) MOD 16 ELSE m := ASR(m1, k * 16 - 32) MOD 16 END;
        d := aY + k DIV 2 * 8 * kW + k MOD 2 * 8; Mesh8.Guess(Y, d, kW, 8, m, h8[h * 4 + k]);
        IF ODD(ASR(c, k * 8 + 1)) THEN Mesh8.Add8(Y, d, kW, Q, kr); kr := kr + 32 END
      END
    ELSE
      FOR k := 0 TO 15 DO
        IF k = 8 THEN m0 := m1 END;
        d := aY + ky[k] * kW + kx[k]; Mesh8.Guess(Y, d, kW, 4, m0 MOD 16, h4[h * 16 + k]); m0 := ASR(m0, 4);
        IF c MOD 4 = 2 THEN Mesh8.Add4(Y, d, kW, Q, kr); kr := kr + 8 ELSIF c MOD 4 = 1 THEN Mesh8.AddDC(Y, d, kW, 4, Q[kr]); INC(kr) END;
        c := ASR(c, 2)
      END
    END;
    Mesh8.GuessC(Y, aC, kW2, cm, h); Mesh8.GuessC(Y, aC + kW2 * (kH DIV 2), kW2, cm, h); IF cc # 0 THEN DoColours(aC, cc) END
  END DoSmall;

  PROCEDURE DoBig(v: INTEGER);   (* a square guessed as a whole *)
    VAR mb, aY, aC, h, cm: INTEGER;
  BEGIN
    mb := v DIV 16 MOD 16384; h := v DIV 262144 MOD 16; cm := v DIV 4194304 MOD 4;
    aY := kB + mb DIV kw * 16 * kW + mb MOD kw * 16; aC := kU + mb DIV kw * 8 * kW2 + mb MOD kw * 8; INC(kr);
    Mesh8.Guess16(Y, aY, kW, v DIV 16777216 MOD 4, h); Mesh8.GuessC(Y, aC, kW2, cm, h); Mesh8.GuessC(Y, aC + kW2 * (kH DIV 2), kW2, cm, h);
    IF ODD(v DIV 134217728) THEN mb := Q[kr]; cm := Q[kr + 1]; kr := kr + 2; DoLight(aY, mb, FALSE); DoColours(aC, cm) END
  END DoBig;

  PROCEDURE DoRaw(v: INTEGER);   (* 384 points as they are, four in an INTEGER *)
    VAR mb, i, j, p, d, st, w: INTEGER;
  BEGIN
    mb := v DIV 16 MOD 16384; INC(kr);
    FOR p := 0 TO 2 DO
      IF p = 0 THEN d := kB + mb DIV kw * 16 * kW + mb MOD kw * 16; st := kW; w := 16 ELSE d := kU + (p - 1) * (kW2 * (kH DIV 2)) + mb DIV kw * 8 * kW2 + mb MOD kw * 8; st := kW2; w := 8 END;
      FOR j := 0 TO w - 1 DO
        FOR i := 0 TO w - 1 DO Y[d + i] := CHR(ASR(Q[kr + i DIV 4], i MOD 4 * 8) MOD 256) END; kr := kr + w DIV 4; d := d + st
      END
    END
  END DoRaw;

  PROCEDURE DoInter(v: INTEGER);   (* a square from other pictures *)
    VAR mb, n, c, cc, aY: INTEGER;
  BEGIN
    mb := v DIV 16 MOD 16384; n := v DIV 262144 MOD 32; INC(kr); c := 0; cc := 0;
    IF ODD(v DIV 134217728) THEN c := Q[kr]; cc := Q[kr + 1]; kr := kr + 2 END;
    WHILE n > 0 DO DoPiece(mb MOD kw, mb DIV kw); DEC(n) END;
    IF c # 0 THEN aY := kB + mb DIV kw * 16 * kW + mb MOD kw * 16; DoLight(aY, c, ODD(v DIV 67108864)) END;
    IF cc # 0 THEN DoColours(kU + mb DIV kw * 8 * kW2 + mb MOD kw * 8, cc) END
  END DoInter;

  PROCEDURE Copied(from, to, st, w, h: INTEGER);
    VAR x, y: INTEGER;
  BEGIN FOR y := 0 TO h - 1 DO FOR x := 0 TO w - 1 DO Y[to + x] := Y[from + x] END; from := from + st; to := to + st END
  END Copied;

  PROCEDURE DoRows(to: INTEGER; lists: INTEGER);   (* softens the rows of squares before "to" *)
  BEGIN
    WHILE kSoft < to DO
      IF ~noSoft THEN
        par[0] := kB + kSoft * 16 * kW; par[1] := kU + kSoft * 8 * kW2; par[2] := kV + kSoft * 8 * kW2; par[3] := kW; par[4] := kw; par[5] := kCur * MAXMB + kSoft * kw;
        par[6] := (kCur * 2) * (kw * kh * 16) + kSoft * 16 * kw; par[7] := kw * kh * 16; par[8] := (kCur * 2) * (kw * kh * 4) + kSoft * 4 * kw; par[9] := kw * kh * 4;
        par[10] := kw * 4; par[11] := kw * 2; par[12] := lists;
        Mesh8.Smooth(Y, inf, nzm, mv, rfU, par)
      END;
      INC(kSoft)
    END
  END DoRows;

  PROCEDURE Step(): BOOLEAN;   (* does what stands next in the list; FALSE: there is nothing *)
    VAR v, k, a, b, i, h: INTEGER; any: BOOLEAN;
  BEGIN
    any := FALSE;
    IF Mesh8.Look(sh, STOP) = 1 THEN kr := Mesh8.Look(sh, HEAD); Mesh8.Tell(sh, DONE, Mesh8.Look(sh, LAST)); Mesh8.Tell(sh, TAIL, kr); Mesh8.Tell(sh, STOP, 0)
    ELSE
      h := Mesh8.Look(sh, HEAD);
      IF kr # h THEN
        any := TRUE; v := Q[kr]; k := v MOD 16;
        IF k = INTERS THEN DoInter(v) ELSIF k = SMALL THEN DoSmall(v) ELSIF k = BIG THEN DoBig(v)
        ELSIF k = ROWS THEN INC(kr); DoRows(v DIV 32, v DIV 16 MOD 2)
        ELSIF k = PIC THEN kCur := v DIV 16 MOD 32; kw := Q[kr + 1]; kh := Q[kr + 2]; kr := kr + 3; kW := kw * 16; kH := kh * 16; kW2 := kw * 8; kB := kCur * (kW * kH * 3 DIV 2); kU := kB + kW * kH; kV := kU + kW2 * (kH DIV 2); kSoft := 0
        ELSIF k = ENDS THEN INC(kr); DoRows(kh, v DIV 16 MOD 2); Mesh8.Tell(sh, DONE, Mesh8.Look(sh, DONE) + 1)
        ELSIF k = RAWS THEN DoRaw(v)
        ELSIF k = SAME THEN   (* a square that did not come: from another picture *)
          a := Q[kr + 1] * (kW * kH * 3 DIV 2) - kB; b := v DIV 16 MOD 16384; kr := kr + 2; i := kB + b DIV kw * 16 * kW + b MOD kw * 16; Copied(a + i, i, kW, 16, 16);
          i := kU + b DIV kw * 8 * kW2 + b MOD kw * 8; Copied(a + i, i, kW2, 8, 8); i := i + kW2 * (kH DIV 2); Copied(a + i, i, kW2, 8, 8)
        ELSIF k = DUP THEN   (* a whole picture *)
          a := Q[kr + 1]; b := Q[kr + 2]; i := Q[kr + 3]; kr := kr + 4; Copied(a * i, b * i, i, i, 1)
        ELSE kr := 0   (* WRAP *)
        END;
        Mesh8.Tell(sh, TAIL, kr)
      END
    END
    RETURN any
  END Step;

  PROCEDURE Worker*;   (* the life of the second processor *)
    VAR i: INTEGER;
  BEGIN WHILE Mesh8.Look(sh, QUIT) = 0 DO IF hasHelp THEN help END; IF ~Step() THEN i := 0; WHILE i < 8 DO Mesh8.Wink; INC(i) END END END
  END Worker;

  (* ---------- the writer ---------- *)

  PROCEDURE Send; BEGIN Mesh8.Tell(sh, HEAD, qa) END Send;   (* what is written may be done *)

  PROCEDURE SetTwo*(on: BOOLEAN);   (* the worker lives on the other processor now; or no more: the reader goes on with the list where the worker was *)
  BEGIN IF on THEN Mesh8.Tell(sh, QUIT, 0) ELSIF two THEN kr := Mesh8.Look(sh, TAIL) END; two := on
  END SetTwo;

  PROCEDURE Rest;   (* waits a little for the worker, or does its work *)
  BEGIN
    IF two THEN INC(waits); Mesh8.Wink; IF waits MOD 262144 = 0 THEN IF Mesh8.TwinState() # 2 THEN SetTwo(FALSE) END END   (* did it fall? *)
    ELSIF Step() THEN END
  END Rest;

  PROCEDURE Space;   (* room for one more square: or waits *)
    VAR t: INTEGER; go: BOOLEAN;
  BEGIN
    go := TRUE; Send;
    WHILE go DO
      t := Mesh8.Look(sh, TAIL);
      IF t <= qa THEN
        IF qa + MOST <= QN - 8 THEN lim := QN - 8; go := FALSE
        ELSIF t > MOST + 8 THEN Q[qa] := WRAP; qa := 0; Send; lim := t - 1; go := FALSE
        END
      ELSIF qa + MOST <= t - 1 THEN lim := t - 1; go := FALSE
      END;
      IF go THEN Rest END
    END
  END Space;

  PROCEDURE Need;   (* before each square *)
  BEGIN IF qa + MOST > lim THEN Space END
  END Need;

  PROCEDURE Finished(n: INTEGER): BOOLEAN;   (* is picture number n done? *)
  BEGIN RETURN Mesh8.Look(sh, DONE) >= n
  END Finished;

  PROCEDURE Until(n: INTEGER);   (* waits for picture number n *)
  BEGIN Send; WHILE Mesh8.Look(sh, DONE) < n DO Rest END
  END Until;

  PROCEDURE Pace;   (* after a picture: without a worker, its work is done now *)
    VAR n: INTEGER;
  BEGIN Send; IF ~two THEN n := 0; WHILE Step() DO INC(n); IF (n MOD 128 = 0) & hasTick THEN tick END END END
  END Pace;

  PROCEDURE Leave(n: INTEGER);   (* all that waits in the list is left; n: the number of the last picture written *)
  BEGIN
    Send; Mesh8.Tell(sh, LAST, n); Mesh8.Tell(sh, STOP, 1);
    WHILE Mesh8.Look(sh, STOP) = 1 DO Rest END; qa := Mesh8.Look(sh, HEAD); lim := qa
  END Leave;

  PROCEDURE Grey(at, n, v: INTEGER);   (* only when nothing waits in the list *)
    VAR i: INTEGER; c: CHAR;
  BEGIN c := CHR(v); FOR i := at TO at + n - 1 DO Y[i] := c END
  END Grey;

  (* ---------- the tables of the worker ---------- *)

  PROCEDURE Dirs(n, o: INTEGER);   (* which mean each point takes: j = mean of e[j], e[j + 1]; 32 + j = of e[j], twice e[j + 1], e[j + 2] *)
    VAR x, y, z, i, k: INTEGER;
  BEGIN
    FOR y := 0 TO n - 1 DO FOR x := 0 TO n - 1 DO
      k := o + y * 8 + x;
      Mesh8.Lut(k, 32 + n + 2 + x + y);                                   (* 3: down left *)
      Mesh8.Lut(k + 64, 32 + n + x - y);                                  (* 4: down right *)
      z := 2 * x - y; i := x - y DIV 2;                                   (* 5: vertical right *)
      IF (z >= 0) & ~ODD(z) THEN Mesh8.Lut(k + 128, n + i + 1) ELSIF z >= -1 THEN Mesh8.Lut(k + 128, 32 + n + i) ELSE Mesh8.Lut(k + 128, 32 + n + 1 - y + 2 * x) END;
      z := 2 * y - x; i := y - x DIV 2;                                   (* 6: horizontal down *)
      IF (z >= 0) & ~ODD(z) THEN Mesh8.Lut(k + 192, n - i) ELSIF z >= -1 THEN Mesh8.Lut(k + 192, 32 + n - i) ELSE Mesh8.Lut(k + 192, 32 + n - 1 + x - 2 * y) END;
      i := x + y DIV 2;                                                   (* 7: vertical left *)
      IF ~ODD(y) THEN Mesh8.Lut(k + 256, n + 2 + i) ELSE Mesh8.Lut(k + 256, 32 + n + 2 + i) END;
      z := x + 2 * y; i := y + x DIV 2;                                   (* 8: horizontal up *)
      IF z > 2 * n - 2 THEN Mesh8.Lut(k + 320, 0) ELSIF ~ODD(z) THEN Mesh8.Lut(k + 320, n - 1 - i) ELSE Mesh8.Lut(k + 320, 32 + n - 2 - i) END
    END END
  END Dirs;

  PROCEDURE Rounds;   (* what each small block has round it, for each case of the square (1 left, 2 above, 4 above and right, 8 the corner) *)
    VAR h, k, x, y, v: INTEGER; iA, iB, iC, iD: BOOLEAN;
  BEGIN
    FOR k := 0 TO 15 DO kx[k] := (k MOD 2 + k DIV 4 MOD 2 * 2) * 4; ky[k] := (k DIV 2 MOD 2 + k DIV 8 * 2) * 4 END;
    FOR h := 0 TO 15 DO
      iA := ODD(h); iB := ODD(h DIV 2); iC := ODD(h DIV 4); iD := ODD(h DIV 8);
      FOR k := 0 TO 15 DO
        x := kx[k] DIV 4; y := ky[k] DIV 4; v := 0;
        IF (x > 0) OR iA THEN v := 1 END; IF (y > 0) OR iB THEN v := v + 2 END;
        IF (y = 0) & (x < 3) & iB OR (y = 0) & (x = 3) & iC OR (y > 0) & (k # 3) & (k # 11) & (k # 7) & (k # 13) & (k # 15) THEN v := v + 4 END;
        IF (x > 0) & (y > 0) OR (x > 0) & (y = 0) & iB OR (x = 0) & (y > 0) & iA OR (x = 0) & (y = 0) & iD THEN v := v + 8 END;
        h4[h * 16 + k] := v
      END;
      v := 0; IF iA THEN v := 1 END; IF iB THEN v := v + 6 END; IF iD THEN v := v + 8 END; h8[h * 4] := v;
      v := 1; IF iB THEN v := v + 10 END; IF iC THEN v := v + 4 END; h8[h * 4 + 1] := v;
      v := 6; IF iA THEN v := v + 9 END; h8[h * 4 + 2] := v;
      h8[h * 4 + 3] := 11
    END
  END Rounds;

  PROCEDURE Min(a, b: INTEGER): INTEGER; BEGIN IF b < a THEN a := b END RETURN a END Min;
  PROCEDURE Max(a, b: INTEGER): INTEGER; BEGIN IF b > a THEN a := b END RETURN a END Max;
  PROCEDURE Near(v, a, b: INTEGER): INTEGER; BEGIN IF v < a THEN v := a ELSIF v > b THEN v := b END RETURN v END Near;

  PROCEDURE Pack(x, y: INTEGER): INTEGER; BEGIN RETURN y * 65536 + (x + 32768) MOD 65536 END Pack;
  PROCEDURE MX(m: INTEGER): INTEGER; BEGIN RETURN m MOD 65536 - 32768 END MX;
  PROCEDURE MY(m: INTEGER): INTEGER; BEGIN RETURN ASR(m, 16) END MY;

  (* ---------- the sets ---------- *)

  PROCEDURE Lists(VAR d: ARRAY OF CHAR; at, count: INTEGER);   (* scaling lists; what is not there stays 0 in its first place *)
    VAR k, i, j, size, a, lastS, next: INTEGER; own: BOOLEAN;
  BEGIN
    FOR k := 0 TO 7 DO
      IF k < 6 THEN size := 16; a := at + k * 16 ELSE size := 64; a := at + 96 + (k - 6) * 64 END;
      d[a] := 0X;
      IF k < count THEN
        IF AvcB2.Bit() THEN
          lastS := 8; next := 8; own := TRUE; j := 0;
          WHILE j < size DO
            IF k < 6 THEN i := zz4[j] ELSE i := zz8[j] END;
            IF next # 0 THEN next := (lastS + AvcB2.SE() + 256) MOD 256; IF (j = 0) & (next = 0) THEN own := FALSE; j := size END END;
            IF own THEN IF next # 0 THEN lastS := next END; d[a + i] := CHR(lastS) END;
            INC(j)
          END;
          IF ~own THEN   (* the standard's *) IF k < 6 THEN j := k * 16 ELSE j := 96 + (k - 6) * 64 END; FOR i := 0 TO size - 1 DO d[a + i] := dfl[j + i] END END
        END
      END
    END
  END Lists;

  PROCEDURE SeqSet;
    VAR p, lv, id, v, i, n, o, k: INTEGER; b: BOOLEAN;
  BEGIN
    p := AvcB2.Bits(8); v := AvcB2.Bits(8); lv := AvcB2.Bits(8); id := AvcB2.UE();
    IF id < NS THEN
      o := id * SF; FOR i := 0 TO SF - 1 DO sp[o + i] := 0 END; FOR i := 0 TO 223 DO sl[id * 224 + i] := 0X END;
      sp[o + sSW] := 1; sp[o + sSH] := 1; sp[o + sMat] := 2;
      IF (p = 100) OR (p = 110) OR (p = 122) OR (p = 244) OR (p = 44) OR (p = 83) OR (p = 86) OR (p = 118) OR (p = 128) THEN
        v := AvcB2.UE(); IF v # 1 THEN sp[o + sBad] := 2 END; IF v = 3 THEN b := AvcB2.Bit() END;
        IF AvcB2.UE() # 0 THEN sp[o + sBad] := 2 END; IF AvcB2.UE() # 0 THEN sp[o + sBad] := 2 END; IF AvcB2.Bit() THEN sp[o + sBad] := 2 END;
        IF AvcB2.Bit() THEN sp[o + sList] := 1; IF v = 3 THEN n := 12 ELSE n := 8 END; Lists(sl, id * 224, n) END
      END;
      sp[o + sFN] := Min(AvcB2.UE() + 4, 16); sp[o + sPT] := AvcB2.UE();
      IF sp[o + sPT] = 0 THEN sp[o + sPL] := Min(AvcB2.UE() + 4, 16)
      ELSIF sp[o + sPT] = 1 THEN
        sp[o + sDZ] := AvcB2.Bits(1); sp[o + sNR] := AvcB2.SE(); sp[o + sTB] := AvcB2.SE(); n := Min(AvcB2.UE(), 255); sp[o + sNC] := n;
        FOR i := 0 TO n - 1 DO offs[id * 256 + i] := AvcB2.SE() END
      END;
      sp[o + sRef] := Min(AvcB2.UE(), 16); sp[o + sGap] := AvcB2.Bits(1); sp[o + sW] := AvcB2.UE() + 1; sp[o + sH] := AvcB2.UE() + 1; sp[o + sFMO] := AvcB2.Bits(1);
      IF sp[o + sFMO] = 0 THEN sp[o + sAFF] := AvcB2.Bits(1); IF sp[o + sH] < 10000 THEN sp[o + sH] := sp[o + sH] * 2 END END;
      sp[o + sD8] := AvcB2.Bits(1);
      IF AvcB2.Bit() THEN k := 2 * (2 - sp[o + sFMO]); sp[o + sCL] := AvcB2.UE() * 2; sp[o + sCR] := AvcB2.UE() * 2; sp[o + sCT] := AvcB2.UE() * k; sp[o + sCB] := AvcB2.UE() * k END;
      IF AvcB2.Bit() THEN   (* how to show it *)
        IF AvcB2.Bit() THEN
          v := AvcB2.Bits(8);
          IF v = 255 THEN sp[o + sSW] := AvcB2.Bits(16); sp[o + sSH] := AvcB2.Bits(16)
          ELSIF v = 2 THEN sp[o + sSW] := 12; sp[o + sSH] := 11 ELSIF v = 3 THEN sp[o + sSW] := 10; sp[o + sSH] := 11
          ELSIF v = 4 THEN sp[o + sSW] := 16; sp[o + sSH] := 11 ELSIF v = 5 THEN sp[o + sSW] := 40; sp[o + sSH] := 33
          ELSIF v = 14 THEN sp[o + sSW] := 4; sp[o + sSH] := 3 ELSIF v = 15 THEN sp[o + sSW] := 3; sp[o + sSH] := 2 ELSIF v = 16 THEN sp[o + sSW] := 2 END
        END;
        IF AvcB2.Bit() THEN b := AvcB2.Bit() END;
        IF AvcB2.Bit() THEN v := AvcB2.Bits(3); sp[o + sFull] := AvcB2.Bits(1); IF AvcB2.Bit() THEN v := AvcB2.Bits(16); sp[o + sMat] := AvcB2.Bits(8) END END
      END;
      IF (sp[o + sW] * sp[o + sH] > MAXMB) OR (sp[o + sW] > 1000) OR (sp[o + sH] > 1000) OR (sp[o + sW] < 1) OR (sp[o + sH] < 1) THEN sp[o + sBad] := 3 END;
      IF sp[o + sCL] + sp[o + sCR] >= sp[o + sW] * 16 THEN sp[o + sCL] := 0; sp[o + sCR] := 0 END;
      IF sp[o + sCT] + sp[o + sCB] >= sp[o + sH] * 16 THEN sp[o + sCT] := 0; sp[o + sCB] := 0 END;
      IF (sp[o + sSW] < 1) OR (sp[o + sSH] < 1) THEN sp[o + sSW] := 1; sp[o + sSH] := 1 END;
      sp[o + sOK] := 1; IF aS = id THEN aS := -1; aP := -1 END
    END
  END SeqSet;

  PROCEDURE PicSet;
    VAR id, o, i, n: INTEGER;
  BEGIN
    id := AvcB2.UE();
    IF id < NP THEN
      o := id * PF; FOR i := 0 TO PF - 1 DO pp[o + i] := 0 END; FOR i := 0 TO 223 DO pl[id * 224 + i] := 0X END;
      pp[o + pS] := Min(AvcB2.UE(), NS - 1); pp[o + pCab] := AvcB2.Bits(1); pp[o + pPO] := AvcB2.Bits(1);
      IF AvcB2.UE() > 0 THEN pp[o + pBad] := 4
      ELSE
        pp[o + pL0] := Min(AvcB2.UE() + 1, 32); pp[o + pL1] := Min(AvcB2.UE() + 1, 32); pp[o + pWP] := AvcB2.Bits(1); pp[o + pWB] := AvcB2.Bits(2);
        pp[o + pQP] := 26 + AvcB2.SE(); i := AvcB2.SE(); pp[o + pQC] := Near(AvcB2.SE(), -12, 12); pp[o + pQ2] := pp[o + pQC];
        pp[o + pDF] := AvcB2.Bits(1); pp[o + pCI] := AvcB2.Bits(1); pp[o + pRd] := AvcB2.Bits(1);
        IF AvcB2.More() THEN
          pp[o + pT8] := AvcB2.Bits(1);
          IF AvcB2.Bit() THEN pp[o + pList] := 1; n := 6; IF pp[o + pT8] = 1 THEN n := 8 END; Lists(pl, id * 224, n) END;
          pp[o + pQ2] := Near(AvcB2.SE(), -12, 12)
        END
      END;
      pp[o + pOK] := 1; IF aP = id THEN aP := -1 END
    END
  END PicSet;

  PROCEDURE Scales(s, p: INTEGER);   (* dq4, dq8 for the active sets (turned: column after column) *)
    VAR m: ARRAY 224 OF INTEGER; k, i, a, size, q, r, x, y, v, bs, bp, f: INTEGER; n4a: ARRAY 40 OF CHAR; t: ARRAY 80 OF CHAR;
  BEGIN
    (* the lists: what the picture set says, else the sequence set, else the one before, else the standard's, else 16 *)
    IF (sp[s * SF + sList] = 0) & (pp[p * PF + pList] = 0) THEN FOR i := 0 TO 223 DO m[i] := 16 END
    ELSE
      bs := s * 224; bp := p * 224;
      FOR k := 0 TO 7 DO
        IF k < 6 THEN size := 16; a := k * 16 ELSE size := 64; a := 96 + (k - 6) * 64 END;
        IF (pp[p * PF + pList] = 1) & (pl[bp + a] # 0X) THEN f := 2
        ELSIF (pp[p * PF + pList] = 1) & (k # 0) & (k # 3) & (k < 6) THEN f := 0
        ELSIF (sp[s * SF + sList] = 1) & (sl[bs + a] # 0X) THEN f := 1
        ELSIF (sp[s * SF + sList] = 1) & (k # 0) & (k # 3) & (k < 6) THEN f := 0
        ELSE f := 3
        END;
        FOR i := 0 TO size - 1 DO
          IF f = 2 THEN m[a + i] := ORD(pl[bp + a + i]) ELSIF f = 1 THEN m[a + i] := ORD(sl[bs + a + i]) ELSIF f = 0 THEN m[a + i] := m[a - 16 + i] ELSE m[a + i] := ORD(dfl[a + i]) END
        END
      END
    END;
    n4a := "101613111814132016142318162520182923";
    FOR q := 0 TO 51 DO
      r := q MOD 6 * 6;
      FOR i := 0 TO 15 DO
        x := i MOD 4; y := i DIV 4;
        IF ~ODD(x) & ~ODD(y) THEN v := 0 ELSIF ODD(x) & ODD(y) THEN v := 1 ELSE v := 2 END;
        v := (ORD(n4a[r + v * 2]) - 48) * 10 + ORD(n4a[r + v * 2 + 1]) - 48;
        FOR k := 0 TO 5 DO dq4[(k * 52 + q) * 16 + x * 4 + y] := LSL(m[k * 16 + i] * v, q DIV 6) END
      END
    END;
    t := "201832192524221935212826262342243331282545263533322851304038363258344643";
    FOR q := 0 TO 51 DO
      r := q MOD 6 * 12;
      FOR i := 0 TO 63 DO
        x := i MOD 8; y := i DIV 8;
        IF (x MOD 4 = 0) & (y MOD 4 = 0) THEN v := 0 ELSIF ODD(x) & ODD(y) THEN v := 1 ELSIF (x MOD 4 = 2) & (y MOD 4 = 2) THEN v := 2
        ELSIF (x MOD 4 = 0) & ODD(y) OR ODD(x) & (y MOD 4 = 0) THEN v := 3 ELSIF ~ODD(x) & ~ODD(y) THEN v := 4 ELSE v := 5 END;
        v := (ORD(t[r + v * 2]) - 48) * 10 + ORD(t[r + v * 2 + 1]) - 48;
        FOR k := 0 TO 1 DO dq8[(k * 52 + q) * 64 + x * 8 + y] := LSL(m[96 + k * 64 + i] * v, q DIV 6) END
      END
    END
  END Scales;

  PROCEDURE Forget*;   (* no picture is needed any more (a jump in the film) *)
    VAR i: INTEGER;
  BEGIN Leave(pn); FOR i := 0 TO MAXF - 1 DO ref[i] := 0; hold[i] := 0 END; cur := -1; last := -1; prevFN := 0; prevFNO := 0; prevPocH := 0; prevPocL := 0; ltMax := 0; prevRef := 0; lost := TRUE
  END Forget;

  PROCEDURE Activate(p: INTEGER): BOOLEAN;
    VAR s, o, i, w, h: INTEGER; ok: BOOLEAN;
  BEGIN
    ok := (p >= 0) & (p < NP) & (pp[p * PF + pOK] = 1); s := 0;
    IF ok THEN s := pp[p * PF + pS]; ok := sp[s * SF + sOK] = 1 END;
    IF ok & (pp[p * PF + pBad] # 0) THEN why := pp[p * PF + pBad]; ok := FALSE END;
    IF ok & (sp[s * SF + sBad] # 0) THEN why := sp[s * SF + sBad]; ok := FALSE END;
    IF ok & (s # aS) THEN
      o := s * SF; w := sp[o + sW]; h := sp[o + sH];
      IF (w # mbw) OR (h # mbh) THEN Forget;
        mbw := w; mbh := h; W := w * 16; H := h * 16; fs := W * H * 3 DIV 2; n4 := w * h * 16; n8 := w * h * 4; w4 := w * 4; w2 := w * 2;
        nf := Min(Min(MAXF, POOL DIV fs), Min(MVS DIV (n4 * 2), RFS DIV (n8 * 2)));
        Grey(0, nf * fs, 128); FOR i := 0 TO nf * n8 * 2 - 1 DO rfI[i] := -1; rfU[i] := -1 END; FOR i := 0 TO nf * n4 * 2 - 1 DO mv[i] := 32768 END; FOR i := 0 TO MAXF - 1 DO dirty0[i] := FALSE; dirty1[i] := FALSE END
      END;
      cx := sp[o + sCL]; cy := sp[o + sCT]; cw := W - cx - sp[o + sCR]; ch := H - cy - sp[o + sCB];
      sarW := sp[o + sSW]; sarH := sp[o + sSH]; matrix := sp[o + sMat]; full := sp[o + sFull]; aS := s; aP := -1
    END;
    IF ok & (nf < Max(sp[s * SF + sRef], 1) + 2) THEN why := 3; ok := FALSE END;
    IF ok & (p # aP) THEN Scales(s, p); aP := p END
    RETURN ok
  END Activate;

  PROCEDURE Config*(b: ARRAY OF CHAR; at, n: INTEGER): BOOLEAN;   (* the box avcC *)
    VAR i, k, c, l, e: INTEGER; ok: BOOLEAN;
  BEGIN
    FOR i := 0 TO NS - 1 DO sp[i * SF] := 0 END; FOR i := 0 TO NP - 1 DO pp[i * PF] := 0 END;
    aS := -1; aP := -1; mbw := 0; mbh := 0; why := 0; errors := 0; Forget; ok := FALSE; e := at + n;
    IF (n >= 7) & (at >= 0) & (e <= LEN(b)) THEN
      lenSize := ORD(b[at + 4]) MOD 4 + 1; c := ORD(b[at + 5]) MOD 32; i := at + 6;
      FOR k := 1 TO c DO IF i + 2 <= e THEN l := ORD(b[i]) * 256 + ORD(b[i + 1]); i := i + 2; IF i + l <= e THEN AvcB2.Load(b, i, l); SeqSet END; i := i + l END END;
      IF i < e THEN
        c := ORD(b[i]); INC(i);
        FOR k := 1 TO c DO IF i + 2 <= e THEN l := ORD(b[i]) * 256 + ORD(b[i + 1]); i := i + 2; IF i + l <= e THEN AvcB2.Load(b, i, l); PicSet END; i := i + l END END
      END;
      i := 0; WHILE (i < NP) & ~ok & (why = 0) DO IF pp[i * PF] = 1 THEN ok := Activate(i) END; INC(i) END;
      IF ~ok & (why = 0) THEN ok := TRUE; why := 5; FOR i := 0 TO NP - 1 DO IF pp[i * PF] = 1 THEN ok := FALSE END END; IF ok THEN why := 0 END END
    END
    RETURN ok
  END Config;

  (* ---------- the lists of references ---------- *)

  PROCEDURE PocOf(idr: BOOLEAN): INTEGER;   (* the place of the picture in time *)
    VAR t, o, max, h, fno, abs, k, i, e, cyc, inC, sum, bot: INTEGER;
  BEGIN
    o := aS * SF; t := sp[o + sPT]; e := 0;
    IF t = 0 THEN
      max := LSL(1, sp[o + sPL]);
      IF idr THEN prevPocH := 0; prevPocL := 0 END;
      IF (pocL < prevPocL) & (prevPocL - pocL >= max DIV 2) THEN h := prevPocH + max ELSIF (pocL > prevPocL) & (pocL - prevPocL > max DIV 2) THEN h := prevPocH - max ELSE h := prevPocH END;
      e := h + pocL; bot := e + pocD; IF rfc # 0 THEN prevPocH := h; prevPocL := pocL END; e := Min(e, bot)
    ELSE
      max := LSL(1, sp[o + sFN]); IF idr THEN fno := 0 ELSIF prevFN > fn THEN fno := prevFNO + max ELSE fno := prevFNO END;
      IF t = 1 THEN
        IF sp[o + sNC] # 0 THEN abs := fno + fn ELSE abs := 0 END;
        IF (rfc = 0) & (abs > 0) THEN DEC(abs) END;
        sum := 0; FOR i := 0 TO sp[o + sNC] - 1 DO sum := sum + offs[aS * 256 + i] END;
        IF abs > 0 THEN
          cyc := (abs - 1) DIV sp[o + sNC]; inC := (abs - 1) MOD sp[o + sNC]; e := cyc * sum; FOR i := 0 TO inC DO e := e + offs[aS * 256 + i] END
        END;
        IF rfc = 0 THEN e := e + sp[o + sNR] END;
        e := e + pocD; bot := e + sp[o + sTB] + pocD1; e := Min(e, bot)
      ELSE IF idr THEN e := 0 ELSIF rfc = 0 THEN e := 2 * (fno + fn) - 1 ELSE e := 2 * (fno + fn) END
      END;
      prevFNO := fno
    END
    RETURN e
  END PocOf;

  PROCEDURE Slide(room: INTEGER);   (* the oldest short references go until there is room *)
    VAR i, n, k, max: INTEGER;
  BEGIN
    max := Max(sp[aS * SF + sRef], 1); 
    REPEAT
      n := 0; k := -1;
      FOR i := 0 TO nf - 1 DO IF (ref[i] # 0) & (i # cur) THEN INC(n); IF (ref[i] = 1) & ((k < 0) OR (fwrap[i] < fwrap[k])) THEN k := i END END END;
      IF (n + room > max) & (k >= 0) THEN ref[k] := 0 ELSE n := 0 END
    UNTIL n = 0
  END Slide;

  PROCEDURE Wraps;
    VAR i, max: INTEGER;
  BEGIN max := LSL(1, sp[aS * SF + sFN]); FOR i := 0 TO nf - 1 DO IF fnum[i] > fn THEN fwrap[i] := fnum[i] - max ELSE fwrap[i] := fnum[i] END END
  END Wraps;

  PROCEDURE Spare(): INTEGER;   (* a free place in the store; if there is none, the oldest one goes *)
    VAR i, k: INTEGER;
  BEGIN
    k := -1; FOR i := 0 TO nf - 1 DO IF (ref[i] = 0) & (hold[i] = 0) & (i # last) & (k < 0) & Finished(busy[i]) THEN k := i END END;
    IF k < 0 THEN FOR i := 0 TO nf - 1 DO IF (ref[i] = 0) & (hold[i] = 0) & (i # last) & ((k < 0) OR (busy[i] < busy[k])) THEN k := i END END END;   (* pictures that still wait take from it *)
    IF k < 0 THEN FOR i := 0 TO nf - 1 DO IF (ref[i] = 0) & (hold[i] = 0) THEN k := i END END END;
    IF k < 0 THEN INC(errors); k := 0; FOR i := 1 TO nf - 1 DO IF uid[i] < uid[k] THEN k := i END END; ref[k] := 0; hold[k] := 0 END;
    Until(busy[k])
    RETURN k
  END Spare;

  PROCEDURE Room*(): BOOLEAN;   (* is there a free place for one more picture? *)
    VAR i, n: INTEGER;
  BEGIN n := 0; FOR i := 0 TO nf - 1 DO IF (ref[i] = 0) & (hold[i] = 0) THEN INC(n) END END
    RETURN n >= 1
  END Room;

  PROCEDURE SortIn(l: INTEGER; VAR n: INTEGER; kind, how, ref0: INTEGER);   (* adds to list l the references of a kind (1, 2), in order; how: 0 newest first (fwrap), 1 ltix up, 2 poc down from ref0, 3 poc up *)
    VAR i, k, v, best: INTEGER; used: ARRAY MAXF OF BOOLEAN;
  BEGIN
    FOR i := 0 TO MAXF - 1 DO used[i] := (i >= nf) OR (ref[i] # kind) OR (i = cur) END;
    REPEAT
      k := -1; best := 0;
      FOR i := 0 TO nf - 1 DO
        IF ~used[i] THEN
          IF how = 0 THEN v := -fwrap[i] ELSIF how = 1 THEN v := ltix[i] ELSIF how = 2 THEN v := -poc[i] ELSE v := poc[i] END;
          IF ((how < 2) OR (how = 2) & (poc[i] <= ref0) OR (how = 3) & (poc[i] > ref0)) & ((k < 0) OR (v < best)) THEN k := i; best := v END
        END
      END;
      IF k >= 0 THEN used[k] := TRUE; IF n < 32 THEN rl[l * 33 + n] := k; INC(n) END END
    UNTIL k < 0
  END SortIn;

  PROCEDURE Reorder(l: INTEGER);   (* what the slice says about its list l *)
    VAR op, v, pred, i, k, c, n, max, o: INTEGER; go: BOOLEAN;
  BEGIN
    IF AvcB2.Bit() THEN
      o := l * 33; max := LSL(1, sp[aS * SF + sFN]); pred := fn; i := 0; go := TRUE; k := 0;
      WHILE go & (k < 70) DO
        INC(k); op := AvcB2.UE();
        IF op > 2 THEN go := FALSE
        ELSE
          v := AvcB2.UE(); c := -1;
          IF op < 2 THEN
            v := v MOD max + 1; IF op = 0 THEN pred := pred - v; IF pred < 0 THEN pred := pred + max END ELSE pred := pred + v; IF pred >= max THEN pred := pred - max END END;
            v := pred; IF v > fn THEN v := v - max END;
            FOR n := 0 TO nf - 1 DO IF (ref[n] = 1) & (n # cur) & (fwrap[n] = v) THEN c := n END END
          ELSE FOR n := 0 TO nf - 1 DO IF (ref[n] = 2) & (n # cur) & (ltix[n] = v) THEN c := n END END
          END;
          IF c < 0 THEN INC(errors)
          ELSIF i < nr[l] THEN
            FOR n := nr[l] TO i + 1 BY -1 DO rl[o + n] := rl[o + n - 1] END; rl[o + i] := c; INC(i);
            v := i; FOR n := i TO nr[l] DO IF rl[o + n] # c THEN rl[o + v] := rl[o + n]; INC(v) END END
          END
        END
      END
    END
  END Reorder;

  PROCEDURE RefLists;
    VAR i, n, l, k, any: INTEGER; same: BOOLEAN;
  BEGIN
    FOR i := 0 TO 65 DO rl[i] := -1 END; Wraps;
    IF ty = 0 THEN n := 0; SortIn(0, n, 1, 0, 0); SortIn(0, n, 2, 1, 0)
    ELSIF ty = 1 THEN
      n := 0; SortIn(0, n, 1, 2, poc[cur]); SortIn(0, n, 1, 3, poc[cur]); SortIn(0, n, 2, 1, 0);
      k := 0; SortIn(1, k, 1, 3, poc[cur]); SortIn(1, k, 1, 2, poc[cur]); SortIn(1, k, 2, 1, 0);
      IF k > 1 THEN same := TRUE; FOR i := 0 TO k - 1 DO IF rl[i] # rl[33 + i] THEN same := FALSE END END; IF same THEN i := rl[33]; rl[33] := rl[34]; rl[34] := i END END
    END;
    FOR l := 0 TO 1 DO IF l < ty + 1 THEN IF ty < 2 THEN
      FOR i := nr[l] TO 32 DO rl[l * 33 + i] := -1 END; Reorder(l)
    END END END;
    (* no empty places: a broken film, or one opened in the middle *)
    any := -1; FOR i := 0 TO nf - 1 DO IF (ref[i] # 0) & (i # cur) & ((any < 0) OR (uid[i] > uid[any])) THEN any := i END END;
    IF any < 0 THEN any := last END; IF (any < 0) OR (any = cur) THEN any := (cur + 1) MOD nf END;
    FOR l := 0 TO 1 DO FOR i := 0 TO 32 DO k := rl[l * 33 + i]; IF k < 0 THEN k := any END; rl[l * 33 + i] := k; rlong[l * 33 + i] := ref[k] DIV 2 END END
  END RefLists;

  PROCEDURE Quot(a, b: INTEGER): INTEGER;   (* towards 0 *)
    VAR q: INTEGER;
  BEGIN q := ABS(a) DIV ABS(b); IF (a < 0) # (b < 0) THEN q := -q END
    RETURN q
  END Quot;

  PROCEDURE Factor(p0, p1: INTEGER): INTEGER;   (* DistScaleFactor for the pictures in places p0, p1; 9999 = no *)
    VAR tb, td, f: INTEGER;
  BEGIN
    tb := Near(poc[cur] - poc[p0], -128, 127); td := Near(poc[p1] - poc[p0], -128, 127);
    IF td = 0 THEN f := 9999 ELSE f := Near(ASR(tb * Quot(16384 + ABS(td) DIV 2, td) + 32, 6), -1024, 1023) END
    RETURN f
  END Factor;

  PROCEDURE Weights;   (* pred_weight_table *)
    VAR l, i, k, o: INTEGER;
  BEGIN
    lgY := Min(AvcB2.UE(), 7); lgC := Min(AvcB2.UE(), 7);
    FOR l := 0 TO ty DO FOR i := 0 TO nr[l] - 1 DO
      o := (l * 33 + i) * 3; wW[o] := LSL(1, lgY); wW[o + 1] := LSL(1, lgC); wW[o + 2] := wW[o + 1]; FOR k := 0 TO 2 DO wO[o + k] := 0 END;
      IF AvcB2.Bit() THEN wW[o] := Near(AvcB2.SE(), -128, 128); wO[o] := Near(AvcB2.SE(), -128, 127) END;
      IF AvcB2.Bit() THEN FOR k := 1 TO 2 DO wW[o + k] := Near(AvcB2.SE(), -128, 128); wO[o + k] := Near(AvcB2.SE(), -128, 127) END END
    END END
  END Weights;

  PROCEDURE Marks(idr: BOOLEAN);   (* dec_ref_pic_marking: only read here *)
    VAR op: INTEGER; b: BOOLEAN;
  BEGIN
    nmm := 0; idrLong := FALSE;
    IF idr THEN b := AvcB2.Bit(); idrLong := AvcB2.Bit()
    ELSIF AvcB2.Bit() THEN
      REPEAT
        op := AvcB2.UE(); mm[nmm * 3] := op; mm[nmm * 3 + 1] := 0; mm[nmm * 3 + 2] := 0;
        IF (op = 1) OR (op = 3) THEN mm[nmm * 3 + 1] := AvcB2.UE() END;
        IF op = 2 THEN mm[nmm * 3 + 1] := AvcB2.UE() END;
        IF (op = 3) OR (op = 6) OR (op = 4) THEN mm[nmm * 3 + 2] := AvcB2.UE() END;
        INC(nmm)
      UNTIL (op = 0) OR (op > 6) OR (nmm >= 65)
    ELSE nmm := -1
    END
  END Marks;

  PROCEDURE Mark(idr: BOOLEAN);   (* after the picture: who is still needed *)
    VAR i, j, op, v: INTEGER; five: BOOLEAN;
  BEGIN
    five := FALSE;
    IF rfc # 0 THEN
      IF idr THEN
        FOR i := 0 TO nf - 1 DO ref[i] := 0 END; IF idrLong THEN ref[cur] := 2; ltix[cur] := 0; ltMax := 1 ELSE ref[cur] := 1; ltMax := 0 END
      ELSE
        ref[cur] := 1;
        IF nmm < 0 THEN Slide(1)
        ELSE
          FOR i := 0 TO nmm - 1 DO
            op := mm[i * 3]; v := fn - (mm[i * 3 + 1] + 1);
            IF op = 1 THEN FOR j := 0 TO nf - 1 DO IF (ref[j] = 1) & (j # cur) & (fwrap[j] = v) THEN ref[j] := 0 END END
            ELSIF op = 2 THEN FOR j := 0 TO nf - 1 DO IF (ref[j] = 2) & (j # cur) & (ltix[j] = mm[i * 3 + 1]) THEN ref[j] := 0 END END
            ELSIF op = 3 THEN
              FOR j := 0 TO nf - 1 DO IF (ref[j] = 2) & (ltix[j] = mm[i * 3 + 2]) THEN ref[j] := 0 END END;
              FOR j := 0 TO nf - 1 DO IF (ref[j] = 1) & (j # cur) & (fwrap[j] = v) THEN ref[j] := 2; ltix[j] := mm[i * 3 + 2] END END
            ELSIF op = 4 THEN ltMax := mm[i * 3 + 2]; FOR j := 0 TO nf - 1 DO IF (ref[j] = 2) & (ltix[j] >= ltMax) THEN ref[j] := 0 END END
            ELSIF op = 5 THEN FOR j := 0 TO nf - 1 DO IF j # cur THEN ref[j] := 0 END END; ltMax := 0; five := TRUE
            ELSIF op = 6 THEN FOR j := 0 TO nf - 1 DO IF (ref[j] = 2) & (j # cur) & (ltix[j] = mm[i * 3 + 2]) THEN ref[j] := 0 END END; ref[cur] := 2; ltix[cur] := mm[i * 3 + 2]
            END
          END;
          Slide(1)
        END
      END
    ELSE ref[cur] := 0
    END;
    IF five THEN poc[cur] := 0; fnum[cur] := 0; fwrap[cur] := 0; prevFN := 0; prevFNO := 0; prevPocH := 0; prevPocL := 0
    ELSE prevFN := fn
    END;
    IF rfc # 0 THEN prevRef := fnum[cur] END
  END Mark;

  (* ---------- the squares ---------- *)

  PROCEDURE Go(k: INTEGER);   (* to the square k *)
  BEGIN
    mb := k; mx := k MOD mbw; my := k DIV mbw; x4 := mx * 4; y4 := my * 4; b4 := y4 * w4 + x4; b8 := my * 2 * w2 + mx * 2; bc := b8;
    avA := (mx > 0) & (slc[Max(k - 1, 0)] = sNo); avB := (my > 0) & (slc[Max(k - mbw, 0)] = sNo);
    avC := (my > 0) & (mx < mbw - 1) & (slc[Max(k - mbw + 1, 0)] = sNo); avD := (my > 0) & (mx > 0) & (slc[Max(k - mbw - 1, 0)] = sNo);
    slc[k] := sNo; INC(done); nextMb := k + 1; Need
  END Go;

  PROCEDURE Note(v, q: INTEGER);   (* what the softening has to know; v: 1 guessed from its neighbours, 2 its transform is 8x8, 4 one motion, no coefficients; q: its qp *)
    VAR s, n: INTEGER;
  BEGIN
    s := soff[sNo]; v := v + q * 32 + (dbA + 12) * 2048 + (dbB + 12) * 65536 + qcOff;
    IF s = 1 THEN v := v + 2097152
    ELSE
      IF mx > 0 THEN n := slc[mb - 1]; IF (n >= 0) & ((s = 0) OR (n = sNo)) THEN v := v + 8 END END;
      IF my > 0 THEN n := slc[mb - mbw]; IF (n >= 0) & ((s = 0) OR (n = sNo)) THEN v := v + 16 END END
    END;
    inf[cur * MAXMB + mb] := v; nzm[cur * MAXMB + mb] := nzb
  END Note;

  PROCEDURE Nothing;   (* a square without coefficients *)
    VAR j, o: INTEGER;
  BEGIN
    o := b4; FOR j := 0 TO 3 DO nz[o] := 0X; nz[o + 1] := 0X; nz[o + 2] := 0X; nz[o + 3] := 0X; o := o + w4 END;
    o := bc; nzc[o] := 0X; nzc[o + 1] := 0X; nzc[o + w2] := 0X; nzc[o + w2 + 1] := 0X; o := o + MAXMB * 4; nzc[o] := 0X; nzc[o + 1] := 0X; nzc[o + w2] := 0X; nzc[o + w2 + 1] := 0X;
    cbp[mb] := 0X; dcf[mb] := 0X; t8f[mb] := 0X; nzb := 0
  END Nothing;

  PROCEDURE NoDiffs;
    VAR j, l, o: INTEGER;
  BEGIN
    IF cab THEN FOR l := 0 TO ty DO
      o := l * MAXMB * 16 + b4;
      FOR j := 0 TO 3 DO mdx[o] := 0X; mdx[o + 1] := 0X; mdx[o + 2] := 0X; mdx[o + 3] := 0X; mdy[o] := 0X; mdy[o + 1] := 0X; mdy[o + 2] := 0X; mdy[o + 3] := 0X; o := o + w4 END;
      o := l * MAXMB * 4 + b8; rgt[o] := 0X; rgt[o + 1] := 0X; rgt[o + w2] := 0X; rgt[o + w2 + 1] := 0X
    END END
  END NoDiffs;

  PROCEDURE StoreMotion;   (* from the small square mc, rc into the picture *)
    VAR l, i, j, o, c, r, u: INTEGER;
  BEGIN
    FOR l := 0 TO ty DO
      o := (cur * 2 + l) * n4 + b4; c := l * 40 + 9;
      FOR j := 0 TO 3 DO mv[o] := mc[c]; mv[o + 1] := mc[c + 1]; mv[o + 2] := mc[c + 2]; mv[o + 3] := mc[c + 3]; o := o + w4; c := c + 8 END;
      o := (cur * 2 + l) * n8 + b8; c := l * 40 + 9;
      FOR j := 0 TO 1 DO FOR i := 0 TO 1 DO
        r := rc[c + i * 2 + j * 16]; u := -1; IF r >= 0 THEN u := uid[rl[l * 33 + r]] END;
        rfI[o + j * w2 + i] := r; rfU[o + j * w2 + i] := u
      END END
    END
  END StoreMotion;

  PROCEDURE NoMotion;   (* a square guessed from its neighbours. The second list is clean, and in a picture of I slices the first one too *)
    VAR i, j, o: INTEGER;
  BEGIN
    IF dirty0[cur] THEN
      o := cur * 2 * n4 + b4; FOR j := 0 TO 3 DO FOR i := 0 TO 3 DO mv[o + i] := 32768 END; o := o + w4 END;
      o := cur * 2 * n8 + b8; FOR j := 0 TO 1 DO FOR i := 0 TO 1 DO rfI[o + j * w2 + i] := -1; rfU[o + j * w2 + i] := -1 END END
    END
  END NoMotion;

  PROCEDURE Clean(l: INTEGER);   (* no motions at all in the list l of the picture *)
    VAR i, o: INTEGER;
  BEGIN o := (cur * 2 + l) * n4; FOR i := o TO o + n4 - 1 DO mv[i] := 32768 END; o := (cur * 2 + l) * n8; FOR i := o TO o + n8 - 1 DO rfI[i] := -1; rfU[i] := -1 END
  END Clean;

  PROCEDURE Around;   (* the motion of the neighbours into mc, rc; what is at the right of the square is never there (-2) *)
    VAR l, i, o, r, c: INTEGER;
  BEGIN
    FOR l := 0 TO ty DO
      c := l * 40; o := (cur * 2 + l) * n4 + b4; r := (cur * 2 + l) * n8 + b8;
      IF avA THEN FOR i := 0 TO 3 DO mc[c + 8 + i * 8] := mv[o + i * w4 - 1]; rc[c + 8 + i * 8] := rfI[r + i DIV 2 * w2 - 1] END
      ELSE FOR i := 0 TO 3 DO mc[c + 8 + i * 8] := 32768; rc[c + 8 + i * 8] := -2 END END;
      IF avB THEN FOR i := 0 TO 3 DO mc[c + 1 + i] := mv[o - w4 + i]; rc[c + 1 + i] := rfI[r - w2 + i DIV 2] END
      ELSE FOR i := 1 TO 4 DO mc[c + i] := 32768; rc[c + i] := -2 END END;
      IF avC THEN mc[c + 5] := mv[o - w4 + 4]; rc[c + 5] := rfI[r - w2 + 2] ELSE mc[c + 5] := 32768; rc[c + 5] := -2 END;
      IF avD THEN mc[c] := mv[o - w4 - 1]; rc[c] := rfI[r - w2 - 1] ELSE mc[c] := 32768; rc[c] := -2 END
    END
  END Around;

  PROCEDURE Med(a, b, c: INTEGER): INTEGER;
    VAR t: INTEGER;
  BEGIN IF a > b THEN t := a; a := b; b := t END; IF b > c THEN b := c; IF a > b THEN b := a END END
    RETURN b
  END Med;

  PROCEDURE Guess(l, x, y, w, r, way: INTEGER): INTEGER;   (* the motion expected for a part at 4x4 (x, y), w wide, reference r; way: 0 median, 1 A first, 2 B first, 3 C first *)
    VAR c, a, b, d, ra, rb, rd, m: INTEGER;
  BEGIN
    c := l * 40 + 9 + x + y * 8; a := mc[c - 1]; ra := rc[c - 1]; b := mc[c - 8]; rb := rc[c - 8]; d := mc[c - 8 + w]; rd := rc[c - 8 + w];
    IF rd = -2 THEN d := mc[c - 9]; rd := rc[c - 9] END;
    IF (way = 1) & (ra = r) THEN m := a ELSIF (way = 2) & (rb = r) THEN m := b ELSIF (way = 3) & (rd = r) THEN m := d
    ELSIF (rb = -2) & (rd = -2) & (ra # -2) THEN m := a
    ELSIF (ra = r) & (rb # r) & (rd # r) THEN m := a ELSIF (rb = r) & (ra # r) & (rd # r) THEN m := b ELSIF (rd = r) & (ra # r) & (rb # r) THEN m := d
    ELSE m := Pack(Med(MX(a), MX(b), MX(d)), Med(MY(a), MY(b), MY(d)))
    END
    RETURN m
  END Guess;

  PROCEDURE SetPart(l, x, y, w, h, r, m: INTEGER);
    VAR i, j, c: INTEGER;
  BEGIN c := l * 40 + 9 + x + y * 8; FOR j := 0 TO h - 1 DO FOR i := 0 TO w - 1 DO rc[c + i] := r; mc[c + i] := m END; c := c + 8 END
  END SetPart;

  (* ---------- direct squares: the motion comes from the neighbours or from the next picture ---------- *)

  PROCEDURE DirectHead;   (* spatial: once for the square *)
    VAR l, c, a, b, d: INTEGER;
  BEGIN
    IF spatial = 1 THEN
      FOR l := 0 TO 1 DO
        c := l * 40 + 9; a := rc[c - 1]; b := rc[c - 8]; d := rc[c - 4]; IF d = -2 THEN d := rc[c - 9] END;
        IF a < 0 THEN a := 99 END; IF b < 0 THEN b := 99 END; IF d < 0 THEN d := 99 END; a := Min(a, Min(b, d)); IF a = 99 THEN a := -1 END;
        dRef[l] := a; dMv[l] := 32768
      END;
      IF (dRef[0] < 0) & (dRef[1] < 0) THEN dRef[0] := 0; dRef[1] := 0
      ELSE FOR l := 0 TO 1 DO IF dRef[l] >= 0 THEN dMv[l] := Guess(l, 0, 0, 4, dRef[l], 0) END END
      END
    END
  END DirectHead;

  PROCEDURE Direct(k: INTEGER);   (* the quarter k *)
    VAR x, y, qx, qy, n, i, px, py, col, o, r, m, u, ri, r0, m0, m1, f: INTEGER; zero, all: BOOLEAN;
  BEGIN
    x := k MOD 2 * 2; y := k DIV 2 * 2; col := rl[33];
    all := sp[aS * SF + sD8] = 1; IF all THEN n := 1 ELSE n := 4 END;
    FOR i := 0 TO n - 1 DO
      px := x + i MOD 2; py := y + i DIV 2; qx := px; qy := py; IF all THEN qx := k MOD 2 * 3; qy := k DIV 2 * 3 END;
      o := col * 2 * n8 + b8 + qy DIV 2 * w2 + qx DIV 2; r := rfI[o]; u := rfU[o]; m := mv[col * 2 * n4 + b4 + qy * w4 + qx];
      IF r < 0 THEN r := rfI[o + n8]; u := rfU[o + n8]; m := mv[(col * 2 + 1) * n4 + b4 + qy * w4 + qx] END;
      IF spatial = 1 THEN
        zero := (rlong[33] = 0) & (r = 0) & (ABS(MX(m)) <= 1) & (ABS(MY(m)) <= 1);
        r0 := dRef[0]; m0 := dMv[0]; m1 := dMv[1]; ri := dRef[1];
        IF zero THEN IF r0 = 0 THEN m0 := 32768 END; IF ri = 0 THEN m1 := 32768 END END
      ELSE
        r0 := 0; ri := 0; m0 := 32768; m1 := 32768;
        IF r >= 0 THEN
          f := 0; WHILE (f < nr[0]) & (uid[rl[f]] # u) DO INC(f) END; IF f < nr[0] THEN r0 := f ELSE INC(errors) END;
          f := dsf[r0];
          IF (f = 9999) OR (rlong[r0] = 1) THEN m0 := m
          ELSE m0 := Pack(ASR(f * MX(m) + 128, 8), ASR(f * MY(m) + 128, 8)); m1 := Pack(MX(m0) - MX(m), MY(m0) - MY(m))
          END
        END
      END;
      IF all THEN SetPart(0, x, y, 2, 2, r0, m0); SetPart(1, x, y, 2, 2, ri, m1) ELSE SetPart(0, px, py, 1, 1, r0, m0); SetPart(1, px, py, 1, 1, ri, m1) END
    END
  END Direct;

  (* ---------- an inter square, into the list ---------- *)

  PROCEDURE Piece(x, y, w, h: INTEGER);   (* in 4x4s: one motion for all of it *)
    VAR c, r0, r1, v, k, p, o, w1, at: INTEGER;

    PROCEDURE Where(x, y, m, W, H: INTEGER): INTEGER;   (* the place it is taken from, in quarters, not further than 25 points outside *)
    BEGIN RETURN Pack(Near(x + MX(m), -100, (W + 24) * 4), Near(y + MY(m), -100, (H + 24) * 4))
    END Where;

  BEGIN
    c := 9 + x + y * 8; r0 := rc[c]; r1 := rc[40 + c]; at := qa; INC(qa); INC(np); v := x + y * 4 + (w - 1) * 16 + (h - 1) * 64;
    IF r0 >= 0 THEN v := v + 256 + rl[r0] * 2048; Q[qa] := Where((x4 + x) * 16, (y4 + y) * 16, mc[c], W, H); INC(qa) END;
    IF r1 >= 0 THEN v := v + 512 + rl[33 + r1] * 65536; Q[qa] := Where((x4 + x) * 16, (y4 + y) * 16, mc[40 + c], W, H); INC(qa) END;
    IF wmode > 0 THEN
      IF (r0 >= 0) & (r1 >= 0) THEN
        IF wmode = 2 THEN
          w1 := imp[r0 * 33 + r1]; IF w1 # 32 THEN v := v + 1024; FOR k := 0 TO 2 DO Q[qa] := 64 - w1 + 256 + (w1 + 256) * 512 + 5 * 262144; INC(qa) END END
        ELSE
          v := v + 1024; p := r0 * 3; o := (33 + r1) * 3;
          FOR k := 0 TO 2 DO IF k = 0 THEN w1 := lgY ELSE w1 := lgC END; Q[qa] := wW[p + k] + 256 + (wW[o + k] + 256) * 512 + w1 * 262144 + LSL(ASR(wO[p + k] + wO[o + k] + 1, 1), 21); INC(qa) END
        END
      ELSIF wmode = 1 THEN
        IF r0 >= 0 THEN p := r0 * 3 ELSE p := (33 + Max(r1, 0)) * 3 END;
        IF (wW[p] # LSL(1, lgY)) OR (wO[p] # 0) OR (wW[p + 1] # LSL(1, lgC)) OR (wO[p + 1] # 0) OR (wW[p + 2] # LSL(1, lgC)) OR (wO[p + 2] # 0) THEN
          v := v + 1024; FOR k := 0 TO 2 DO IF k = 0 THEN w1 := lgY ELSE w1 := lgC END; Q[qa] := wW[p + k] + 256 + w1 * 262144 + LSL(wO[p + k], 21); INC(qa) END
        END
      END
    END;
    Q[at] := v
  END Piece;

  PROCEDURE Alike(c, d: INTEGER): BOOLEAN;
  BEGIN RETURN (mc[c] = mc[d]) & (rc[c] = rc[d]) & ((ty = 0) OR (mc[40 + c] = mc[40 + d]) & (rc[40 + c] = rc[40 + d]))
  END Alike;

  PROCEDURE Motion;   (* cuts the square into the largest pieces with one motion *)
    VAR k, c, x, y, i: INTEGER; u: ARRAY 4 OF BOOLEAN;
  BEGIN
    one1 := FALSE;
    FOR k := 0 TO 3 DO c := 9 + k MOD 2 * 2 + k DIV 2 * 16; u[k] := Alike(c, c + 1) & Alike(c, c + 8) & Alike(c, c + 9) END;
    IF u[0] & u[1] & Alike(9, 11) THEN
      IF u[2] & u[3] & Alike(25, 27) THEN IF Alike(9, 25) THEN Piece(0, 0, 4, 4); one1 := TRUE ELSE Piece(0, 0, 4, 2); Piece(0, 2, 4, 2) END; k := 4
      ELSE Piece(0, 0, 4, 2); k := 2
      END
    ELSIF u[0] & u[1] & u[2] & u[3] & Alike(9, 25) & Alike(11, 27) THEN Piece(0, 0, 2, 4); Piece(2, 0, 2, 4); k := 4
    ELSE k := 0
    END;
    WHILE k < 4 DO
      x := k MOD 2 * 2; y := k DIV 2 * 2;
      IF u[k] THEN Piece(x, y, 2, 2)
      ELSE c := 9 + x + y * 8;
        IF Alike(c, c + 1) & Alike(c + 8, c + 9) THEN Piece(x, y, 2, 1); Piece(x, y + 1, 2, 1)
        ELSIF Alike(c, c + 8) & Alike(c + 1, c + 9) THEN Piece(x, y, 1, 2); Piece(x + 1, y, 1, 2)
        ELSE FOR i := 0 TO 3 DO Piece(x + i MOD 2, y + i DIV 2, 1, 1) END
        END
      END;
      INC(k)
    END
  END Motion;

  PROCEDURE Skip;   (* a square of which nothing is said *)
    VAR m, k, at: INTEGER;
  BEGIN
    Nothing; NoDiffs; icp[mb] := 0X; lastDq := 0; Around; at := qa; INC(qa); np := 0;
    IF ty = 0 THEN
      tp[mb] := CHR(PSKIP); m := 32768;
      IF avA & avB & ~((rc[8] = 0) & (mc[8] = 32768)) & ~((rc[1] = 0) & (mc[1] = 32768)) THEN m := Guess(0, 0, 0, 4, 0, 0) END;
      SetPart(0, 0, 0, 4, 4, 0, m); StoreMotion; Piece(0, 0, 4, 4); one1 := TRUE
    ELSE tp[mb] := CHR(BSKIP); DirectHead; FOR k := 0 TO 3 DO Direct(k) END; StoreMotion; Motion
    END;
    Q[at] := INTERS + mb * 16 + np * 262144; IF one1 THEN Note(4, qp) ELSE Note(0, qp) END
  END Skip;

  (* ---------- reading the elements, both ways ---------- *)

  PROCEDURE IsIntra(k: INTEGER): BOOLEAN; BEGIN RETURN ORD(tp[k]) < INTER END IsIntra;

  PROCEDURE IType(base: INTEGER; own: BOOLEAN): INTEGER;   (* the kind of an intra square, CABAC *)
    VAR c, t, s: INTEGER;
  BEGIN
    t := 1;
    IF own THEN
      c := 0; IF avA & (ORD(tp[mb - 1]) > I8) THEN INC(c) END; IF avB & (ORD(tp[mb - mbw]) > I8) THEN INC(c) END;
      t := Mesh8.Bin(base + c); base := base + 2; s := 1
    ELSE t := Mesh8.Bin(base); s := 0
    END;
    IF t = 1 THEN
      IF Mesh8.End() THEN t := 25
      ELSE
        t := 1 + 12 * Mesh8.Bin(base + 1); IF Mesh8.Bin(base + 2) = 1 THEN t := t + 4 + 4 * Mesh8.Bin(base + 2 + s) END;
        t := t + 2 * Mesh8.Bin(base + 3 + s); t := t + Mesh8.Bin(base + 3 + 2 * s)
      END
    END
    RETURN t
  END IType;

  PROCEDURE MbType(): INTEGER;   (* P: 0 .. 3, 5 + intra; B: 0 .. 22, 23 + intra; I: 0 .. 25 *)
    VAR t, c: INTEGER;
  BEGIN
    IF ~cab THEN t := AvcB2.UE()
    ELSIF ty = 2 THEN t := IType(3, TRUE)
    ELSIF ty = 0 THEN
      IF Mesh8.Bin(14) = 0 THEN IF Mesh8.Bin(15) = 0 THEN t := 3 * Mesh8.Bin(16) ELSE t := 2 - Mesh8.Bin(17) END
      ELSE t := 5 + IType(17, FALSE)
      END
    ELSE
      c := 27; IF avA & (ORD(tp[mb - 1]) < BDIR) THEN INC(c) END; IF avB & (ORD(tp[mb - mbw]) < BDIR) THEN INC(c) END;
      IF Mesh8.Bin(c) = 0 THEN t := 0
      ELSIF Mesh8.Bin(30) = 0 THEN t := 1 + Mesh8.Bin(32)
      ELSE
        t := 8 * Mesh8.Bin(31); t := t + 4 * Mesh8.Bin(32); t := t + 2 * Mesh8.Bin(32); t := t + Mesh8.Bin(32);
        IF t < 8 THEN t := t + 3 ELSIF t = 13 THEN t := 23 + IType(32, FALSE) ELSIF t = 14 THEN t := 11 ELSIF t = 15 THEN t := 22
        ELSE t := t * 2 + Mesh8.Bin(32) - 4 END
      END
    END
    RETURN t
  END MbType;

  PROCEDURE SubType(): INTEGER;
    VAR t: INTEGER;
  BEGIN
    IF ~cab THEN t := AvcB2.UE()
    ELSIF ty = 0 THEN IF Mesh8.Bin(21) = 1 THEN t := 0 ELSIF Mesh8.Bin(22) = 0 THEN t := 1 ELSIF Mesh8.Bin(23) = 1 THEN t := 2 ELSE t := 3 END
    ELSE
      IF Mesh8.Bin(36) = 0 THEN t := 0
      ELSIF Mesh8.Bin(37) = 0 THEN t := 1 + Mesh8.Bin(39)
      ELSE t := 3;
        IF Mesh8.Bin(38) = 1 THEN IF Mesh8.Bin(39) = 1 THEN t := 11 + Mesh8.Bin(39) ELSE t := 7 END END;
        IF t < 11 THEN t := t + 2 * Mesh8.Bin(39); t := t + Mesh8.Bin(39) END
      END
    END
    RETURN t
  END SubType;

  PROCEDURE RefIx(l, k, w, h: INTEGER): INTEGER;   (* for the quarter k (w x h quarters) *)
    VAR r, c, o, i, j: INTEGER;
  BEGIN
    r := 0; o := l * MAXMB * 4 + b8 + k DIV 2 * w2 + k MOD 2;
    IF nr[l] > 1 THEN
      IF ~cab THEN IF nr[l] = 2 THEN r := 1 - AvcB2.Bits(1) ELSE r := AvcB2.UE() END
      ELSE
        c := 0; IF (ODD(k) OR avA) & (rgt[Max(o - 1, 0)] = 1X) THEN c := 1 END; IF ((k > 1) OR avB) & (rgt[Max(o - w2, 0)] = 1X) THEN c := c + 2 END;
        WHILE (r < 32) & (Mesh8.Bin(54 + c) = 1) DO INC(r); c := c DIV 4 + 4 END
      END
    END;
    IF r >= nr[l] THEN AvcB2.Fail; r := 0 END;
    IF cab & (r > 0) THEN FOR j := 0 TO h - 1 DO FOR i := 0 TO w - 1 DO rgt[o + j * w2 + i] := 1X END END END
    RETURN r
  END RefIx;

  PROCEDURE Diff(base, sum: INTEGER): INTEGER;
    VAR v, c, k: INTEGER;
  BEGIN
    c := base; IF sum > 32 THEN c := c + 2 ELSIF sum > 2 THEN INC(c) END; v := 0;
    IF Mesh8.Bin(c) = 1 THEN
      v := 1; c := base + 3;
      WHILE (v < 9) & (Mesh8.Bin(c) = 1) DO IF v < 4 THEN INC(c) END; INC(v) END;
      IF v = 9 THEN k := 3; WHILE (k < 20) & (Mesh8.Pass() = 1) DO v := v + LSL(1, k); INC(k) END; WHILE k > 0 DO DEC(k); v := v + LSL(Mesh8.Pass(), k) END END;
      IF Mesh8.Pass() = 1 THEN v := -v END
    END
    RETURN v
  END Diff;

  PROCEDURE MvDiff(l, x, y, w, h, g: INTEGER): INTEGER;   (* the motion g + the difference that is read *)
    VAR dx, dy, o, i, j, sx, sy: INTEGER; cx, cy: CHAR;
  BEGIN
    IF ~cab THEN dx := AvcB2.SE(); dy := AvcB2.SE()
    ELSE
      o := l * MAXMB * 16 + b4 + y * w4 + x; sx := 0; sy := 0;
      IF (x > 0) OR avA THEN sx := ORD(mdx[o - 1]); sy := ORD(mdy[o - 1]) END; IF (y > 0) OR avB THEN sx := sx + ORD(mdx[o - w4]); sy := sy + ORD(mdy[o - w4]) END;
      dx := Diff(40, sx); dy := Diff(47, sy);
      IF (dx # 0) OR (dy # 0) THEN
        cx := CHR(Min(ABS(dx), 99)); cy := CHR(Min(ABS(dy), 99)); FOR j := 0 TO h - 1 DO FOR i := 0 TO w - 1 DO mdx[o + i] := cx; mdy[o + i] := cy END; o := o + w4 END
      END
    END
    RETURN Pack(MX(g) + dx, MY(g) + dy)
  END MvDiff;

  PROCEDURE ReadCbp(intra: BOOLEAN): INTEGER;
    VAR a, b, c, v, k, i: INTEGER;
  BEGIN
    IF ~cab THEN v := AvcB2.UE(); IF v > 47 THEN AvcB2.Fail; v := 0 END; IF intra THEN v := cbI[v] ELSE v := cbP[v] END
    ELSE
      a := 15; b := 15; IF avA THEN a := ORD(cbp[mb - 1]) END; IF avB THEN b := ORD(cbp[mb - mbw]) END; v := 0;
      FOR k := 0 TO 3 DO
        c := 73;
        IF ODD(k) THEN i := ASR(v, k - 1) ELSE i := ASR(a, k + 1) END; IF ~ODD(i) THEN INC(c) END;
        IF k > 1 THEN i := ASR(v, k - 2) ELSE i := ASR(b, k + 2) END; IF ~ODD(i) THEN c := c + 2 END;
        v := v + LSL(Mesh8.Bin(c), k)
      END;
      a := 0; b := 0; IF avA THEN a := ORD(cbp[mb - 1]) DIV 16 END; IF avB THEN b := ORD(cbp[mb - mbw]) DIV 16 END;
      c := 77; IF a > 0 THEN INC(c) END; IF b > 0 THEN c := c + 2 END;
      IF Mesh8.Bin(c) = 1 THEN c := 81; IF a = 2 THEN INC(c) END; IF b = 2 THEN c := c + 2 END; v := v + 16 + 16 * Mesh8.Bin(c) END
    END
    RETURN v
  END ReadCbp;

  PROCEDURE ReadT8(): CHAR;
    VAR c: INTEGER;
  BEGIN
    IF ~cab THEN c := AvcB2.Bits(1)
    ELSE c := 399; IF avA & (t8f[mb - 1] = 1X) THEN INC(c) END; IF avB & (t8f[mb - mbw] = 1X) THEN INC(c) END; c := Mesh8.Bin(c)
    END
    RETURN CHR(c)
  END ReadT8;

  PROCEDURE ReadQp;
    VAR d, c: INTEGER;
  BEGIN
    IF ~cab THEN d := AvcB2.SE()
    ELSE
      d := 0; c := 60; IF lastDq # 0 THEN INC(c) END;
      WHILE (d < 110) & (Mesh8.Bin(c) = 1) DO INC(d); IF c < 62 THEN c := 62 ELSE c := 63 END END;
      IF ODD(d) THEN d := (d + 1) DIV 2 ELSE d := -(d DIV 2) END
    END;
    lastDq := d; qp := (qp + d + 104) MOD 52
  END ReadQp;

  PROCEDURE Ctx(VAR a: ARRAY OF CHAR; at, d: INTEGER; hasA, hasB, intra: BOOLEAN): INTEGER;   (* from the blocks at the left and above: CABAC the context 0 .. 3; CAVLC the number nC *)
    VAR l, t: INTEGER;
  BEGIN
    l := 0; t := 0; IF hasA THEN l := ORD(a[at - 1]) END; IF hasB THEN t := ORD(a[at - d]) END;
    IF cab THEN
      IF hasA THEN l := Min(l, 1) ELSIF intra THEN l := 1 END; IF hasB THEN t := Min(t, 1) ELSIF intra THEN t := 1 END; l := l + 2 * t
    ELSIF hasA & hasB THEN l := (l + t + 1) DIV 2 ELSE l := l + t
    END
    RETURN l
  END Ctx;

  PROCEDURE DcCtx(bit: INTEGER; intra: BOOLEAN): INTEGER;
    VAR c: INTEGER;
  BEGIN
    c := 0;
    IF avA THEN c := ORD(dcf[mb - 1]) DIV bit MOD 2 ELSIF intra THEN c := 1 END;
    IF avB THEN c := c + ORD(dcf[mb - mbw]) DIV bit MOD 2 * 2 ELSIF intra THEN c := c + 2 END
    RETURN c
  END DcCtx;

  PROCEDURE Luma(kind: INTEGER; t8, intra: BOOLEAN): INTEGER;   (* the coefficients of the light, into the list; the answer: 2 bits for each block: 0 nothing, 1 only the first (one INTEGER), 2 all (8; an 8x8: 32) *)
    VAR k, i, j, n, x, y, q, c, o, cat, list, dcs, a, b, e, f, cf: INTEGER; has: BOOLEAN;
  BEGIN
    IF intra THEN list := 0 ELSE list := 3 END;
    q := (list * 52 + qp) * 16; cf := 0; n := 0;
    IF kind = I16 THEN
      IF cab THEN IF Mesh8.Bin(85 + DcCtx(1, TRUE)) = 1 THEN n := AvcB2.Block(dc, 0, zz4, 0, 1, one, 0, 0, -9); dcf[mb] := 1X END
      ELSE n := AvcB2.Block(dc, 0, zz4, 0, 1, one, 0, 0, Ctx(nz, b4, w4, avA, avB, TRUE))
      END;
      IF n > 0 THEN   (* the first coefficients of the 16 blocks have a transform of their own *)
        FOR i := 0 TO 3 DO a := dc[i * 4] + dc[i * 4 + 1]; b := dc[i * 4] - dc[i * 4 + 1]; c := dc[i * 4 + 2] + dc[i * 4 + 3]; e := dc[i * 4 + 2] - dc[i * 4 + 3];
          dc[i * 4] := a + c; dc[i * 4 + 1] := a - c; dc[i * 4 + 2] := b - e; dc[i * 4 + 3] := b + e END;
        f := dq4[qp * 16];
        FOR i := 0 TO 3 DO a := dc[i] + dc[i + 4]; b := dc[i] - dc[i + 4]; c := dc[i + 8] + dc[i + 12]; e := dc[i + 8] - dc[i + 12];
          dc[i] := ASR((a + c) * f + 32, 6); dc[i + 4] := ASR((a - c) * f + 32, 6); dc[i + 8] := ASR((b - e) * f + 32, 6); dc[i + 12] := ASR((b + e) * f + 32, 6) END
      ELSE FOR i := 0 TO 15 DO dc[i] := 0 END
      END
    END;
    FOR k := 0 TO 3 DO
      IF ODD(ASR(ORD(cbp[mb]), k)) THEN
        IF t8 THEN
          dcs := (list DIV 3 * 52 + qp) * 64; o := b4 + k DIV 2 * 2 * w4 + k MOD 2 * 2;
          IF cab THEN
            n := AvcB2.Block(Q, qa, zt8, 0, 1, dq8, dcs, 5, -9); nz[o] := CHR(n); nz[o + 1] := CHR(n); nz[o + w4] := CHR(n); nz[o + w4 + 1] := CHR(n)
          ELSE
            n := 0;
            FOR i := 0 TO 3 DO
              x := i MOD 2; y := i DIV 2; j := o + y * w4 + x;
              c := AvcB2.Block(Q, qa, zt8, i, 4, dq8, dcs, 5, Ctx(nz, j, w4, (k MOD 2 * 2 + x > 0) OR avA, (k DIV 2 * 2 + y > 0) OR avB, intra));
              nz[j] := CHR(c); n := n + c
            END
          END;
          IF n > 0 THEN cf := cf + LSL(2, k * 8); nzb := nzb + LSL(33H, k DIV 2 * 8 + k MOD 2 * 2); qa := qa + 32 END
        ELSE
          FOR i := k * 4 TO k * 4 + 3 DO
            x := bx[i]; y := by[i]; o := b4 + y * w4 + x; c := Ctx(nz, o, w4, (x > 0) OR avA, (y > 0) OR avB, intra);
            IF kind = I16 THEN cat := 1 ELSE cat := 2 END; has := TRUE; n := 0; IF cab THEN has := Mesh8.Bin(85 + cat * 4 + c) = 1; c := -9 END;
            IF has THEN n := AvcB2.Block(Q, qa, zt4, 2 - cat, 1, dq4, q, cat, c) END;
            IF n > 0 THEN
              nz[o] := CHR(n); nzb := nzb + LSL(1, y * 4 + x);
              IF kind = I16 THEN Q[qa] := ASR(Q[qa], 16) * 65536 + dc[y * 4 + x] MOD 65536; cf := cf + LSL(2, i * 2); qa := qa + 8
              ELSIF (n = 1) & (Q[qa] MOD 65536 # 0) THEN Q[qa] := (Q[qa] + 32768) MOD 65536 - 32768; cf := cf + LSL(1, i * 2); INC(qa)
              ELSE cf := cf + LSL(2, i * 2); qa := qa + 8
              END
            ELSIF (kind = I16) & (dc[y * 4 + x] # 0) THEN Q[qa] := dc[y * 4 + x]; cf := cf + LSL(1, i * 2); INC(qa)
            END
          END
        END
      ELSIF kind = I16 THEN FOR i := k * 4 TO k * 4 + 3 DO c := dc[by[i] * 4 + bx[i]]; IF c # 0 THEN Q[qa] := c; cf := cf + LSL(1, i * 2); INC(qa) END END
      END
    END
    RETURN cf
  END Luma;

  PROCEDURE Colours(intra: BOOLEAN): INTEGER;   (* the same for the colours: U, then V, four blocks each *)
    VAR p, k, i, n, c, x, y, o, q, a, b, d, e, f, list, base, cf: INTEGER; has: BOOLEAN; tt: ARRAY 8 OF INTEGER;
  BEGIN
    cf := 0;
    IF ORD(cbp[mb]) >= 16 THEN
      FOR p := 0 TO 1 DO
        has := TRUE; IF cab THEN has := Mesh8.Bin(97 + DcCtx(2 + 2 * p, intra)) = 1; c := -9 ELSE c := -1 END; n := 0;
        IF has THEN n := AvcB2.Block(t, 0, ord, 0, 1, one, 0, 3, c); IF cab THEN dcf[mb] := CHR(ORD(dcf[mb]) + 2 + 2 * p) END END;
        IF n > 0 THEN
          list := 1 + p; IF ~intra THEN list := list + 3 END; IF p = 0 THEN k := pp[aP * PF + pQC] ELSE k := pp[aP * PF + pQ2] END;
          f := dq4[(list * 52 + qcT[Near(qp + k, 0, 51)]) * 16];
          a := t[0] + t[1]; b := t[0] - t[1]; d := t[2] + t[3]; e := t[2] - t[3];
          tt[p * 4] := ASR((a + d) * f, 5); tt[p * 4 + 1] := ASR((b + e) * f, 5); tt[p * 4 + 2] := ASR((a - d) * f, 5); tt[p * 4 + 3] := ASR((b - e) * f, 5)
        ELSE FOR i := 0 TO 3 DO tt[p * 4 + i] := 0 END
        END
      END;
      IF ORD(cbp[mb]) < 32 THEN FOR i := 0 TO 7 DO IF tt[i] # 0 THEN Q[qa] := tt[i]; INC(qa); cf := cf + LSL(1, i * 2) END END
      ELSE
        FOR p := 0 TO 1 DO
          list := 1 + p; IF ~intra THEN list := list + 3 END; IF p = 0 THEN k := pp[aP * PF + pQC] ELSE k := pp[aP * PF + pQ2] END;
          q := (list * 52 + qcT[Near(qp + k, 0, 51)]) * 16; base := p * MAXMB * 4 + bc;
          FOR i := 0 TO 3 DO
            x := i MOD 2; y := i DIV 2; o := base + y * w2 + x; c := Ctx(nzc, o, w2, (x > 0) OR avA, (y > 0) OR avB, intra);
            has := TRUE; n := 0; IF cab THEN has := Mesh8.Bin(101 + c) = 1; c := -9 END;
            IF has THEN n := AvcB2.Block(Q, qa, zt4, 1, 1, dq4, q, 4, c); nzc[o] := CHR(n) END;
            IF n > 0 THEN Q[qa] := ASR(Q[qa], 16) * 65536 + tt[p * 4 + i] MOD 65536; qa := qa + 8; cf := cf + LSL(2, p * 8 + i * 2)
            ELSIF tt[p * 4 + i] # 0 THEN Q[qa] := tt[p * 4 + i]; INC(qa); cf := cf + LSL(1, p * 8 + i * 2)
            END
          END
        END
      END
    END
    RETURN cf
  END Colours;

  PROCEDURE Raw;   (* 384 points as they are *)
    VAR i, j, v: INTEGER;
  BEGIN
    IF cab THEN AvcB2.Raw ELSE AvcB2.Align END;
    Q[qa] := RAWS + mb * 16; INC(qa);
    FOR i := 0 TO 95 DO v := AvcB2.Bits(8); v := v + AvcB2.Bits(8) * 256; v := v + AvcB2.Bits(8) * 65536; Q[qa] := v + LSL(AvcB2.Bits(8), 24); INC(qa) END;
    IF cab THEN AvcB2.Start END;
    FOR j := 0 TO 3 DO FOR i := 0 TO 3 DO nz[b4 + j * w4 + i] := 10X END END;
    FOR j := 0 TO 1 DO FOR i := 0 TO 1 DO nzc[bc + j * w2 + i] := 10X; nzc[MAXMB * 4 + bc + j * w2 + i] := 10X END END;
    cbp[mb] := CHR(47); dcf[mb] := 7X; t8f[mb] := 0X; lastDq := 0; tp[mb] := CHR(RAW); icp[mb] := 0X; nzb := 0; Note(1, 0)
  END Raw;

  PROCEDURE Dir(o, n: INTEGER; ci: BOOLEAN): INTEGER;   (* the direction + 1 of the block o in the neighbouring square n; 0: there is none *)
    VAR k, r: INTEGER;
  BEGIN k := ORD(tp[n]); IF k <= I8 THEN r := ORD(i4m[o]) ELSIF (k >= INTER) & ci THEN r := 0 ELSE r := 3 END
    RETURN r
  END Dir;

  PROCEDURE Intra(t: INTEGER);   (* 0: 4x4 or 8x8; 1 .. 24: 16x16; 25: raw *)
    VAR k, i, x, y, o, m, a, b, kind, cm, at, v: INTEGER; iA, iB, iC, iD, t8, ci: BOOLEAN;
  BEGIN
    NoMotion; IF ty < 2 THEN NoDiffs END;
    IF t >= 25 THEN Raw
    ELSE
      ci := pp[aP * PF + pCI] = 1;
      iA := avA; iB := avB; iC := avC; iD := avD;
      IF ci THEN iA := iA & IsIntra(Max(mb - 1, 0)); iB := iB & IsIntra(Max(mb - mbw, 0)); iC := iC & IsIntra(Max(mb - mbw + 1, 0)); iD := iD & IsIntra(Max(mb - mbw - 1, 0)) END;
      v := mb * 16; IF iA THEN v := v + 262144 END; IF iB THEN v := v + 524288 END; IF iC THEN v := v + 1048576 END; IF iD THEN v := v + 2097152 END;
      Nothing; t8 := FALSE; at := qa; INC(qa);
      IF t = 0 THEN
        IF pp[aP * PF + pT8] = 1 THEN t8f[mb] := ReadT8(); t8 := t8f[mb] = 1X END;
        IF t8 THEN kind := I8; v := v + 67108864 ELSE kind := I4 END; k := 0; v := v + SMALL; Q[qa] := 0; Q[qa + 1] := 0;
        WHILE k < 16 DO
          x := bx[k]; y := by[k]; o := b4 + y * w4 + x;
          (* the neighbours' directions + 1; 0: there is none *)
          IF x > 0 THEN a := ORD(i4m[o - 1]) ELSIF avA THEN a := Dir(o - 1, mb - 1, ci) ELSE a := 0 END;
          IF y > 0 THEN b := ORD(i4m[o - w4]) ELSIF avB THEN b := Dir(o - w4, mb - mbw, ci) ELSE b := 0 END;
          m := Min(a, b); IF m = 0 THEN m := 3 END; DEC(m);
          IF cab THEN
            IF Mesh8.Bin(68) = 0 THEN i := Mesh8.Bin(69); i := i + 2 * Mesh8.Bin(69); i := i + 4 * Mesh8.Bin(69); IF i >= m THEN INC(i) END; m := i END
          ELSIF ~AvcB2.Bit() THEN i := AvcB2.Bits(3); IF i >= m THEN INC(i) END; m := i
          END;
          Q[qa + k DIV 8] := Q[qa + k DIV 8] + LSL(m, k MOD 8 * 4); i4m[o] := CHR(m + 1);
          IF t8 THEN i4m[o + 1] := CHR(m + 1); i4m[o + w4] := CHR(m + 1); i4m[o + w4 + 1] := CHR(m + 1); k := k + 4 ELSE INC(k) END
        END;
        qa := qa + 2
      ELSE kind := I16; v := v + BIG + (t - 1) MOD 4 * 16777216
      END;
      tp[mb] := CHR(kind);
      IF cab THEN
        k := 64; IF avA & (icp[Max(mb - 1, 0)] # 0X) THEN INC(k) END; IF avB & (icp[Max(mb - mbw, 0)] # 0X) THEN INC(k) END;
        cm := Mesh8.Bin(k); IF cm = 1 THEN cm := 1 + Mesh8.Bin(67); IF cm = 2 THEN cm := 2 + Mesh8.Bin(67) END END
      ELSE cm := AvcB2.UE(); IF cm > 3 THEN AvcB2.Fail; cm := 0 END
      END;
      icp[mb] := CHR(cm); v := v + cm * 4194304;
      IF kind = I16 THEN i := (t - 1) DIV 4; k := i MOD 3 * 16; IF i >= 3 THEN k := k + 15 END ELSE k := ReadCbp(TRUE) END;
      cbp[mb] := CHR(k);
      IF (k > 0) OR (kind = I16) THEN ReadQp; v := v + 134217728; i := qa; qa := qa + 2; Q[i] := Luma(kind, t8, TRUE); Q[i + 1] := Colours(TRUE) ELSE lastDq := 0 END;
      Q[at] := v; IF t8 THEN Note(3, qp) ELSE Note(1, qp) END
    END
  END Intra;

  PROCEDURE Parts(t: INTEGER);   (* one or two parts: t = 0 one, 1 one over the other, 2 side by side; subM[0], subM[1]: which lists (1, 2, 3) *)
    VAR l, k, n, x, y, w, h, r, m: INTEGER; rr: ARRAY 4 OF INTEGER;
  BEGIN
    n := 2; w := 4; h := 4; IF t = 0 THEN n := 1 ELSIF t = 1 THEN h := 2 ELSE w := 2 END;
    FOR l := 0 TO 1 DO FOR k := 0 TO n - 1 DO
      rr[l * 2 + k] := -1;
      IF ODD(ASR(subM[k], l)) THEN IF t = 1 THEN r := k * 2 ELSE r := k END; rr[l * 2 + k] := RefIx(l, r, w DIV 2, h DIV 2) END
    END END;
    FOR l := 0 TO 1 DO
      FOR k := 0 TO n - 1 DO
        x := 0; y := 0; IF k = 1 THEN IF t = 1 THEN y := 2 ELSE x := 2 END END; r := rr[l * 2 + k]; m := 32768;
        IF r >= 0 THEN
          IF t = 0 THEN m := Guess(l, x, y, w, r, 0) ELSIF t = 1 THEN m := Guess(l, x, y, w, r, 2 - k) ELSE m := Guess(l, x, y, w, r, 1 + 2 * k) END;
          m := MvDiff(l, x, y, w, h, m)
        END;
        SetPart(l, x, y, w, h, r, m)
      END
    END
  END Parts;

  PROCEDURE Quarters(ref0: BOOLEAN): BOOLEAN;   (* four parts, each cut further; the answer: may the 8x8 transform be used? *)
    VAR k, l, t, x, y, i, n, w, h, r, m, px, py: INTEGER; ok, any: BOOLEAN; rr: ARRAY 8 OF INTEGER;
  BEGIN
    ok := TRUE; any := FALSE;
    FOR k := 0 TO 3 DO
      t := SubType(); dirSub[k] := FALSE;
      IF ty = 0 THEN IF t > 3 THEN AvcB2.Fail; t := 0 END; subM[k] := 1; subT[k] := t
      ELSE
        IF t > 12 THEN AvcB2.Fail; t := 1 END;
        IF t = 0 THEN dirSub[k] := TRUE; any := TRUE; subM[k] := 0; subT[k] := 0; IF sp[aS * SF + sD8] = 0 THEN ok := FALSE END
        ELSIF t < 4 THEN subM[k] := t; subT[k] := 0
        ELSIF t < 10 THEN subM[k] := t DIV 2 - 1; subT[k] := 1 + t MOD 2
        ELSE subM[k] := t - 9; subT[k] := 3 END
      END;
      IF subT[k] # 0 THEN ok := FALSE END
    END;
    IF any THEN DirectHead END;
    FOR l := 0 TO 1 DO FOR k := 0 TO 3 DO rr[l * 4 + k] := -1; IF ODD(ASR(subM[k], l)) THEN IF ref0 THEN rr[l * 4 + k] := 0 ELSE rr[l * 4 + k] := RefIx(l, k, 1, 1) END END END END;
    FOR l := 0 TO 1 DO
      SetPart(l, 0, 0, 4, 4, -2, 32768);   (* what is not read yet does not count for the others *)
      FOR k := 0 TO 3 DO
        x := k MOD 2 * 2; y := k DIV 2 * 2;
        IF dirSub[k] THEN Direct(k)   (* both lists at once, so twice *)
        ELSE
          r := rr[l * 4 + k]; SetPart(l, x, y, 2, 2, r, 32768);
          IF r >= 0 THEN
            t := subT[k]; n := 1; w := 2; h := 2; IF t = 1 THEN n := 2; h := 1 ELSIF t = 2 THEN n := 2; w := 1 ELSIF t = 3 THEN n := 4; w := 1; h := 1 END;
            FOR i := 0 TO n - 1 DO
              px := x; py := y; IF t = 1 THEN py := y + i ELSIF t > 1 THEN px := x + i MOD 2; py := y + i DIV 2 END;
              m := Guess(l, px, py, w, r, 0); m := MvDiff(l, px, py, w, h, m); SetPart(l, px, py, w, h, r, m)
            END
          END
        END
      END
    END
    RETURN ok
  END Quarters;

  PROCEDURE Inter(t: INTEGER);
    VAR k, a, b, at, v, i: INTEGER; may: BOOLEAN;
  BEGIN
    Nothing; NoDiffs; icp[mb] := 0X; tp[mb] := CHR(INTER); Around; may := TRUE; at := qa; np := 0; v := INTERS + mb * 16;
    IF ty = 0 THEN
      subM[0] := 1; subM[1] := 1; IF t < 3 THEN Parts(t) ELSE may := Quarters(t = 4) END
    ELSIF t = 0 THEN tp[mb] := CHR(BDIR); DirectHead; FOR k := 0 TO 3 DO Direct(k) END; may := sp[aS * SF + sD8] = 1
    ELSIF t < 4 THEN subM[0] := t; Parts(0)
    ELSIF t < 22 THEN
      k := (t - 4) DIV 2; a := 1; b := 1;
      IF (k = 1) OR (k = 3) OR (k = 5) THEN a := 2 ELSIF k >= 6 THEN a := 3 END;
      IF (k = 1) OR (k = 2) OR (k = 7) THEN b := 2 ELSIF (k = 4) OR (k = 5) OR (k = 8) THEN b := 3 END;
      subM[0] := a; subM[1] := b; Parts(1 + t MOD 2)
    ELSE may := Quarters(FALSE)
    END;
    StoreMotion;
    k := ReadCbp(FALSE); cbp[mb] := CHR(k);
    IF may & (k MOD 16 # 0) & (pp[aP * PF + pT8] = 1) THEN t8f[mb] := ReadT8(); IF t8f[mb] = 1X THEN v := v + 67108864 END END;
    IF k > 0 THEN ReadQp; v := v + 134217728; qa := at + 3 ELSE lastDq := 0; qa := at + 1 END;
    IF (ty = 0) & (t = 0) OR (ty = 1) & (t > 0) & (t < 4) THEN Piece(0, 0, 4, 4); one1 := TRUE ELSE Motion END;
    IF k > 0 THEN i := Luma(INTER, t8f[mb] = 1X, FALSE); Q[at + 1] := i; Q[at + 2] := Colours(FALSE) END;
    Q[at] := v + np * 262144; a := 0; IF t8f[mb] = 1X THEN a := 2 END; IF one1 & (k = 0) THEN a := a + 4 END; Note(a, qp)
  END Inter;

  PROCEDURE Square;
    VAR t: INTEGER;
  BEGIN
    t := MbType();
    IF ty = 2 THEN IF t > 25 THEN AvcB2.Fail; t := 1 END; Intra(t)
    ELSIF ty = 0 THEN IF t > 30 THEN AvcB2.Fail; t := 0 END; IF t < 5 THEN Inter(t) ELSE Intra(t - 5) END
    ELSE IF t > 48 THEN AvcB2.Fail; t := 1 END; IF t < 23 THEN Inter(t) ELSE Intra(t - 23) END
    END
  END Square;

  PROCEDURE RowEnd;   (* a row of squares is written: the rows above it may be softened, if they came in order *)
  BEGIN IF inOrder & (mx = mbw - 1) THEN Q[qa] := ROWS + lists * 16 + my * 32; INC(qa); Send END; IF hasTick & (mx = mbw - 1) THEN tick END
  END RowEnd;

  PROCEDURE Squares(first: INTEGER);   (* the squares of the slice *)
    VAR k, all, run, c: INTEGER; end: BOOLEAN;
  BEGIN
    all := mbw * mbh; k := first; end := FALSE; lastDq := 0;
    IF cab THEN
      WHILE ~end & (k < all) & ~AvcB2.bad DO
        IF slc[k] >= 0 THEN DEC(done) END; Go(k); c := 0;
        IF ty < 2 THEN
          c := 11 + 13 * ty; IF avA & (ORD(tp[Max(mb - 1, 0)]) # PSKIP) & (ORD(tp[Max(mb - 1, 0)]) # BSKIP) THEN INC(c) END;
          IF avB & (ORD(tp[Max(mb - mbw, 0)]) # PSKIP) & (ORD(tp[Max(mb - mbw, 0)]) # BSKIP) THEN INC(c) END; c := Mesh8.Bin(c)
        END;
        IF c = 1 THEN Skip ELSE Square END; RowEnd;
        end := Mesh8.End(); INC(k); IF Mesh8.CabBad() THEN AvcB2.Fail END
      END
    ELSE
      WHILE ~end & (k < all) & ~AvcB2.bad DO
        IF ty < 2 THEN
          run := AvcB2.UE(); IF run > all - k THEN AvcB2.Fail; run := all - k END;
          IF run > 0 THEN WHILE run > 0 DO IF slc[k] >= 0 THEN DEC(done) END; Go(k); Skip; RowEnd; INC(k); DEC(run) END; end := ~AvcB2.More() END
        END;
        IF ~end & (k < all) THEN IF slc[k] >= 0 THEN DEC(done) END; Go(k); Square; RowEnd; INC(k); end := ~AvcB2.More() END
      END
    END
  END Squares;

  (* ---------- a slice, a picture ---------- *)

  PROCEDURE Fresh;   (* a new picture *)
    VAR i, max, k, from: INTEGER;
  BEGIN
    max := LSL(1, sp[aS * SF + sFN]);
    IF isIdr THEN FOR i := 0 TO nf - 1 DO ref[i] := 0 END; lost := FALSE
    ELSIF ~lost & (fn # prevRef) & (fn # (prevRef + 1) MOD max) & (sp[aS * SF + sGap] = 1) THEN   (* numbers left out on purpose *)
      from := (prevRef + 1) MOD max; k := (fn - from) MOD max; IF k > sp[aS * SF + sRef] THEN from := (fn - sp[aS * SF + sRef]) MOD max; k := sp[aS * SF + sRef] END;
      max := fn;
      WHILE k > 0 DO
        cur := -1; fn := from; Wraps; Slide(1); cur := Spare(); INC(uids); uid[cur] := uids; IF last >= 0 THEN Need; Q[qa] := DUP; Q[qa + 1] := last; Q[qa + 2] := cur; Q[qa + 3] := fs; qa := qa + 4; busy[last] := pn + 1; poc[cur] := poc[last] ELSE poc[cur] := 0 END; busy[cur] := pn + 1;
        ref[cur] := 1; fnum[cur] := from; fwrap[cur] := from; from := (from + 1) MOD LSL(1, sp[aS * SF + sFN]); DEC(k)
      END;
      fn := max
    END;
    lost := FALSE; cur := -1; cur := Spare(); INC(uids); uid[cur] := uids; ref[cur] := 0; hold[cur] := 0; fnum[cur] := fn; fwrap[cur] := fn; sNo := -1; done := 0; nextMb := 0; inOrder := TRUE; lists := 0;
    INC(pn); seq[cur] := pn; busy[cur] := pn; Need; Q[qa] := PIC + cur * 16; Q[qa + 1] := mbw; Q[qa + 2] := mbh; qa := qa + 3; IF dirty1[cur] THEN Clean(1); dirty1[cur] := FALSE END;
    FOR i := 0 TO mbw * mbh - 1 DO slc[i] := -1 END
  END Fresh;

  PROCEDURE Slice(): INTEGER;   (* 0 done, 1 skipped, 2 broken *)
    VAR first, p, s, res, i, j, v, set, dis: INTEGER; new: BOOLEAN;
  BEGIN
    res := 2; first := AvcB2.UE(); ty := AvcB2.UE() MOD 5; IF ty > 2 THEN ty := (ty - 3) * 2 END; p := AvcB2.UE(); new := cur < 0;
    IF ~AvcB2.bad & (new OR (p < NP) & (pp[p * PF + pS] = aS)) & Activate(p) & (first < mbw * mbh) THEN
      s := aS * SF; rfc := AvcB2.refIdc; isIdr := AvcB2.kind = 5; res := 0;
      fn := AvcB2.Bits(sp[s + sFN]);
      IF sp[s + sFMO] = 0 THEN IF AvcB2.Bit() THEN why := 1; res := 2 ELSIF sp[s + sAFF] = 1 THEN why := 1; res := 2 END END;
      IF isIdr THEN idrPic := AvcB2.UE() END;
      pocL := 0; pocD := 0; pocD1 := 0;
      IF sp[s + sPT] = 0 THEN pocL := AvcB2.Bits(sp[s + sPL]); IF pp[p * PF + pPO] = 1 THEN pocD := AvcB2.SE() END
      ELSIF (sp[s + sPT] = 1) & (sp[s + sDZ] = 0) THEN pocD := AvcB2.SE(); IF pp[p * PF + pPO] = 1 THEN pocD1 := AvcB2.SE() END
      END;
      IF (pp[p * PF + pRd] = 1) & (AvcB2.UE() > 0) THEN res := 2 END;
      IF (res = 0) & new THEN
        v := PocOf(isIdr);
        IF fast & (rfc = 0) & ~isIdr THEN res := 1; prevFN := fn ELSE Fresh; poc[cur] := v END
      END
    END;
    IF res = 0 THEN
      spatial := 0; IF ty = 1 THEN spatial := AvcB2.Bits(1) END;
      nr[0] := pp[p * PF + pL0]; nr[1] := pp[p * PF + pL1];
      IF ty < 2 THEN IF AvcB2.Bit() THEN nr[0] := Min(AvcB2.UE() + 1, 32); IF ty = 1 THEN nr[1] := Min(AvcB2.UE() + 1, 32) END END END;
      IF ty = 2 THEN IF dirty0[cur] & (sNo < 0) THEN Clean(0); dirty0[cur] := FALSE END
      ELSE
        dirty0[cur] := TRUE; IF ty = 1 THEN dirty1[cur] := TRUE; lists := 1 ELSE FOR i := 40 TO 79 DO rc[i] := -1; mc[i] := 32768 END END;
        FOR i := 0 TO 3 DO rc[13 + i * 8] := -2; mc[13 + i * 8] := 32768; IF ty = 1 THEN rc[53 + i * 8] := -2; mc[53 + i * 8] := 32768 END END
      END;
      RefLists; IF ty < 2 THEN FOR i := 0 TO nr[0] - 1 DO busy[rl[i]] := pn END; IF ty = 1 THEN FOR i := 0 TO nr[1] - 1 DO busy[rl[33 + i]] := pn END END END; wmode := 0; lgY := 0; lgC := 0;
      IF (ty = 0) & (pp[p * PF + pWP] = 1) OR (ty = 1) & (pp[p * PF + pWB] = 1) THEN wmode := 1; Weights ELSIF (ty = 1) & (pp[p * PF + pWB] = 2) THEN wmode := 2 END;
      IF ty = 1 THEN
        FOR i := 0 TO nr[0] - 1 DO
          dsf[i] := Factor(rl[i], rl[33]);
          IF wmode = 2 THEN FOR j := 0 TO nr[1] - 1 DO
            v := Factor(rl[i], rl[33 + j]); IF v # 9999 THEN v := ASR(v, 2) END;
            IF (v < -64) OR (v > 128) OR (rlong[i] = 1) OR (rlong[33 + j] = 1) THEN v := 32 END; imp[i * 33 + j] := v
          END END
        END
      END;
      IF rfc # 0 THEN Marks(isIdr) END;
      cab := pp[p * PF + pCab] = 1; set := 0; IF cab & (ty < 2) THEN set := AvcB2.UE() + 1; IF set > 3 THEN AvcB2.Fail; set := 1 END END;
      qp := Near(pp[p * PF + pQP] + AvcB2.SE(), 0, 51);
      dis := 0; dbA := 0; dbB := 0;
      IF pp[p * PF + pDF] = 1 THEN dis := AvcB2.UE(); IF dis # 1 THEN dbA := Near(AvcB2.SE(), -6, 6) * 2; dbB := Near(AvcB2.SE(), -6, 6) * 2 END END;
      IF AvcB2.bad OR (sNo >= MAXMB - 2) THEN res := 2
      ELSE
        INC(sNo); soff[sNo] := dis; qcOff := (pp[p * PF + pQC] + 12) * 4194304 + LSL(pp[p * PF + pQ2] + 12, 27); IF first # nextMb THEN inOrder := FALSE END;
        IF cab THEN AvcB2.Begin(set, qp); AvcB2.Start END;
        Squares(first); IF AvcB2.bad THEN INC(errors) END
      END
    END
    RETURN res
  END Slice;

  PROCEDURE Missing;   (* squares that did not come: from the picture before *)
    VAR k, v, s: INTEGER;
  BEGIN
    IF done < mbw * mbh THEN
      INC(errors);
      FOR k := 0 TO mbw * mbh - 1 DO
        IF slc[k] < 0 THEN
          Go(k); slc[k] := -1; NoMotion; tp[k] := CHR(INTER); inf[cur * MAXMB + k] := 2097152; nzm[cur * MAXMB + k] := 0;
          IF (last >= 0) & (last # cur) THEN Q[qa] := SAME + k * 16; Q[qa + 1] := last; qa := qa + 2; busy[last] := pn END
        END
      END
    END;
    IF ~inOrder THEN   (* the slices came mixed: only now it is known which edges have both sides *)
      FOR k := 0 TO mbw * mbh - 1 DO
        IF slc[k] >= 0 THEN
          v := inf[cur * MAXMB + k]; v := v - v DIV 8 MOD 4 * 8; s := soff[slc[k]];
          IF s # 1 THEN
            IF k MOD mbw > 0 THEN IF (slc[k - 1] >= 0) & ((s = 0) OR (slc[k - 1] = slc[k])) THEN v := v + 8 END END;
            IF k >= mbw THEN IF (slc[k - mbw] >= 0) & ((s = 0) OR (slc[k - mbw] = slc[k])) THEN v := v + 16 END END
          END;
          inf[cur * MAXMB + k] := v
        END
      END
    END
  END Missing;

  PROCEDURE Decode*(b: ARRAY OF CHAR; at, n: INTEGER): INTEGER;   (* one sample; the answer: its place in the store, -1 nothing, -2 skipped *)
    VAR e, l, i, r, out: INTEGER; go: BOOLEAN;
  BEGIN
    cur := -1; out := -1; e := at + n; go := (at >= 0) & (e <= LEN(b)) & (e >= at) & (aS >= -1);
    WHILE go & (at + lenSize < e) DO
      l := 0; FOR i := 0 TO lenSize - 1 DO l := l * 256 + ORD(b[at + i]) END; at := at + lenSize;
      IF (l < 0) OR (l > e - at) THEN l := e - at END;
      IF l > 0 THEN
        AvcB2.Load(b, at, l);
        IF (AvcB2.kind = 1) OR (AvcB2.kind = 5) THEN r := Slice(); IF r = 1 THEN out := -2; go := FALSE ELSIF r = 2 THEN INC(errors) END
        ELSIF (AvcB2.kind = 7) & (cur < 0) THEN SeqSet ELSIF (AvcB2.kind = 8) & (cur < 0) THEN PicSet
        END
      END;
      at := at + l
    END;
    IF cur >= 0 THEN Missing; Need; Q[qa] := ENDS + lists * 16; INC(qa); Mark(isIdr); out := cur; last := cur; cur := -1; Pace END
    RETURN out
  END Decode;

  PROCEDURE SetFast*(on: BOOLEAN); BEGIN fast := on END SetFast;
  PROCEDURE SetSoft*(on: BOOLEAN); BEGIN noSoft := ~on END SetSoft;   (* FALSE: the edges are left as they are: faster, not exact *)
  PROCEDURE SetTick*(p: PROCEDURE); BEGIN tick := p; hasTick := TRUE END SetTick;
  PROCEDURE SetHelp*(p: PROCEDURE); BEGIN help := p; hasHelp := TRUE END SetHelp;
  PROCEDURE Quit*; BEGIN Mesh8.Tell(sh, QUIT, 1) END Quit;   (* the worker goes home; SetTwo(FALSE) when it is there *)
  PROCEDURE Hold*(f: INTEGER); BEGIN IF (f >= 0) & (f < MAXF) THEN hold[f] := 1 END END Hold;
  PROCEDURE Drop*(f: INTEGER); BEGIN IF (f >= 0) & (f < MAXF) THEN hold[f] := 0 END END Drop;
  PROCEDURE Ready*(f: INTEGER): BOOLEAN; BEGIN RETURN Finished(seq[f]) END Ready;   (* its points are all there *)
  PROCEDURE Behind*(): INTEGER; BEGIN RETURN pn - Mesh8.Look(sh, DONE) END Behind;   (* how many pictures wait for the worker *)
  PROCEDURE Place*(f: INTEGER): INTEGER; BEGIN RETURN f * fs END Place;   (* where its points begin in Y *)

  (* ---------- the tables, once ---------- *)

  PROCEDURE Two(VAR a: ARRAY OF INTEGER; s: ARRAY OF CHAR; from, count: INTEGER);
    VAR i: INTEGER;
  BEGIN FOR i := 0 TO count - 1 DO a[from + i] := (ORD(s[i * 2]) - 48) * 10 + ORD(s[i * 2 + 1]) - 48 END
  END Two;

  PROCEDURE Tables;
    VAR i, k: INTEGER; t: ARRAY 64 OF INTEGER;
  BEGIN
    Two(zz4, "00010408050203060912131007111415", 0, 16);
    Two(zz8, "00010816090203101724322518110405121926334048413427201306071421283542495657504336292215233037445158595245383139465360615447556263", 0, 64);
    FOR i := 0 TO 15 DO zt4[i] := zz4[i] MOD 4 * 4 + zz4[i] DIV 4 END; FOR i := 0 TO 63 DO zt8[i] := zz8[i] MOD 8 * 8 + zz8[i] DIV 8 END;
    Two(cbI, "473115002327293007111314394345461603051012192126283537424401020408171820240609222532333436403841", 0, 48);
    Two(cbP, "001601020408320305101215470711131406093135374244333436403943454617182024192126282327293022253841", 0, 48);
    FOR i := 0 TO 29 DO qcT[i] := i END; Two(qcT, "29303132323334343535363637373738383839393939", 30, 22);
    Two(t, "06131320202028282828323232373742", 0, 16); FOR k := 0 TO 2 DO FOR i := 0 TO 15 DO dfl[k * 16 + zz4[i]] := CHR(t[i]) END END;
    Two(t, "10141420202024242424272727303034", 0, 16); FOR k := 3 TO 5 DO FOR i := 0 TO 15 DO dfl[k * 16 + zz4[i]] := CHR(t[i]) END END;
    Two(t, "06101013111316161616181818181823232323232325252525252525272727272727272729292929292929313131313131333333333336363636383838404042", 0, 64);
    FOR i := 0 TO 63 DO dfl[96 + zz8[i]] := CHR(t[i]) END;
    Two(t, "09131315131517171717191919191921212121212122222222222222242424242424242425252525252525272727272727282828282830303030323232333335", 0, 64);
    FOR i := 0 TO 63 DO dfl[160 + zz8[i]] := CHR(t[i]) END;
    FOR i := 0 TO 15 DO one[i] := 16; bx[i] := i MOD 2 + i DIV 4 MOD 2 * 2; by[i] := i DIV 2 MOD 2 + i DIV 8 * 2 END;
    FOR i := 0 TO 63 DO ord[i] := i END
  END Tables;

BEGIN
  FOR kr := 0 TO 63 DO sh[kr] := 0 END; kr := 0; qa := 0; lim := 0; two := FALSE; waits := 0; hasTick := FALSE; hasHelp := FALSE; noSoft := FALSE; kCur := 0; kW := 16; kH := 16; kW2 := 8; kw := 1; kh := 1; kB := 0; kU := 0; kV := 0; kSoft := 0;
  Dirs(4, 0); Dirs(8, 384); Rounds;
  aS := -1; aP := -1; mbw := 0; mbh := 0; why := 0; uids := 0; nf := 0; fs := 0; lenSize := 4; fast := FALSE; errors := 0; pn := 0; lists := 0; sNo := -1; Tables;
  FOR cur := 0 TO MAXF - 1 DO busy[cur] := 0; seq[cur] := 0; dirty0[cur] := FALSE; dirty1[cur] := FALSE END; Forget
END Avc2.
