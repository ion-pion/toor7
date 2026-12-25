MODULE Avc1;  (* AVC 1 (25 Dec 2026, Toor7-100): the pictures of an H.264 film (ITU-T H.264, 2003), for Nora and Juno.
     Baseline, Main and High, 8 bits, 4:2:0, whole pictures (no interlaced ones): I, P and B slices, CAVLC and CABAC, 8x8 transform, weights, long references.
     Config takes the box "avcC" of an MP4 film; Decode takes a sample (one picture) and says in which place of the store it is; the player keeps it with
     Hold and lets it go with Drop. What the film says is never trusted: a broken film gives broken pictures, not a stopped program.
     Pion & Claude, 25.12.2026 *)

  IMPORT AvcB1, AvcP1;

  CONST
    MAXMB = 8704;                 (* squares of 16 x 16: up to 1920 x 1088 and a little *)
    MAXF* = 20;                   (* pictures in the store *)
    MVS = 3000000; RFS = 800000;  (* the motion of all pictures *)
    NS = 32; NP = 64; SF = 32; PF = 32;
    (* fields of a sequence set *)
    sOK = 0; sW = 1; sH = 2; sFN = 3; sPT = 4; sPL = 5; sRef = 6; sFMO = 7; sAFF = 8; sD8 = 9; sCL = 10; sCR = 11; sCT = 12; sCB = 13; sDZ = 14; sNR = 15; sTB = 16;
    sNC = 17; sGap = 18; sMat = 19; sFull = 20; sSW = 21; sSH = 22; sBad = 23; sList = 24;
    (* fields of a picture set *)
    pOK = 0; pS = 1; pCab = 2; pPO = 3; pL0 = 4; pL1 = 5; pWP = 6; pWB = 7; pQP = 8; pQC = 9; pDF = 10; pCI = 11; pRd = 12; pT8 = 13; pQ2 = 14; pBad = 15; pList = 16;
    (* kinds of squares *)
    I4 = 0; I8 = 1; I16 = 2; RAW = 3; INTER = 4; PSKIP = 5; BDIR = 6; BSKIP = 7;

  VAR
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
    fnum, fwrap, ltix, poc, uid: ARRAY MAXF OF INTEGER;
    mv: ARRAY MVS OF INTEGER;             (* y * 65536 + x + 32768, for each 4x4 *)
    rfI, rfU: ARRAY RFS OF INTEGER;       (* for each 8x8: the index of the reference, and which picture it was *)
    cur, last, uids: INTEGER;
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
    tp, qpv, cbp, t8f, icp, dcf: ARRAY MAXMB OF CHAR; plain: ARRAY MAXMB OF BOOLEAN;   (* plain: one motion, no coefficients: no edges inside *)
    soff, sA, sB: ARRAY MAXMB OF INTEGER;      (* softening, for each slice *)
    nz, nzf, i4m: ARRAY MAXMB * 16 OF CHAR;   (* how many coefficients; not 0 for the softening; the direction guessed from + 1 (0: none) *)
    nzc: ARRAY 2 * MAXMB * 4 OF CHAR;
    mdx, mdy: ARRAY 2 * MAXMB * 16 OF CHAR;   (* the size of the motion differences *)
    rgt: ARRAY 2 * MAXMB * 4 OF CHAR;         (* 1: the reference is not the first one *)
    done: INTEGER;
    (* the square *)
    mb, mx, my, x4, y4, b4, b8, bc: INTEGER;  (* its number, place, place in the 4x4s, the first 4x4, 8x8, colour 4x4 *)
    avA, avB, avC, avD: BOOLEAN;
    cab: BOOLEAN; lastDq: INTEGER;
    co: ARRAY 384 OF INTEGER; dc: ARRAY 16 OF INTEGER; cf: ARRAY 24 OF INTEGER;   (* coefficients; what a block has: 0 nothing, 1 only the first, 2 more *)
    mc: ARRAY 2 * 40 OF INTEGER; rc: ARRAY 2 * 40 OF INTEGER;    (* motion and references around and in the square: 9 + x + y * 8 *)
    dirSub: ARRAY 4 OF BOOLEAN; subT, subM: ARRAY 4 OF INTEGER;
    dRef: ARRAY 2 OF INTEGER; dMv: ARRAY 2 OF INTEGER;           (* spatial direct *)
    zz4, zz8, bx, by, ord: ARRAY 64 OF INTEGER;                  (* the zigzags; the place of the 4x4 number k *)
    cbI, cbP, alT, beT: ARRAY 64 OF INTEGER; tcT: ARRAY 156 OF INTEGER; qcT: ARRAY 64 OF INTEGER;
    dfl: ARRAY 224 OF CHAR;                                      (* the standard's own weights *)
    fast*: BOOLEAN;      (* skip the pictures nobody needs *)
    softOff*: BOOLEAN;   (* for tests: no softening *)
    errors*: INTEGER;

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
        IF AvcB1.Bit() THEN
          lastS := 8; next := 8; own := TRUE; j := 0;
          WHILE j < size DO
            IF k < 6 THEN i := zz4[j] ELSE i := zz8[j] END;
            IF next # 0 THEN next := (lastS + AvcB1.SE() + 256) MOD 256; IF (j = 0) & (next = 0) THEN own := FALSE; j := size END END;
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
    p := AvcB1.Bits(8); v := AvcB1.Bits(8); lv := AvcB1.Bits(8); id := AvcB1.UE();
    IF id < NS THEN
      o := id * SF; FOR i := 0 TO SF - 1 DO sp[o + i] := 0 END; FOR i := 0 TO 223 DO sl[id * 224 + i] := 0X END;
      sp[o + sSW] := 1; sp[o + sSH] := 1; sp[o + sMat] := 2;
      IF (p = 100) OR (p = 110) OR (p = 122) OR (p = 244) OR (p = 44) OR (p = 83) OR (p = 86) OR (p = 118) OR (p = 128) THEN
        v := AvcB1.UE(); IF v # 1 THEN sp[o + sBad] := 2 END; IF v = 3 THEN b := AvcB1.Bit() END;
        IF AvcB1.UE() # 0 THEN sp[o + sBad] := 2 END; IF AvcB1.UE() # 0 THEN sp[o + sBad] := 2 END; IF AvcB1.Bit() THEN sp[o + sBad] := 2 END;
        IF AvcB1.Bit() THEN sp[o + sList] := 1; IF v = 3 THEN n := 12 ELSE n := 8 END; Lists(sl, id * 224, n) END
      END;
      sp[o + sFN] := Min(AvcB1.UE() + 4, 16); sp[o + sPT] := AvcB1.UE();
      IF sp[o + sPT] = 0 THEN sp[o + sPL] := Min(AvcB1.UE() + 4, 16)
      ELSIF sp[o + sPT] = 1 THEN
        sp[o + sDZ] := AvcB1.Bits(1); sp[o + sNR] := AvcB1.SE(); sp[o + sTB] := AvcB1.SE(); n := Min(AvcB1.UE(), 255); sp[o + sNC] := n;
        FOR i := 0 TO n - 1 DO offs[id * 256 + i] := AvcB1.SE() END
      END;
      sp[o + sRef] := Min(AvcB1.UE(), 16); sp[o + sGap] := AvcB1.Bits(1); sp[o + sW] := AvcB1.UE() + 1; sp[o + sH] := AvcB1.UE() + 1; sp[o + sFMO] := AvcB1.Bits(1);
      IF sp[o + sFMO] = 0 THEN sp[o + sAFF] := AvcB1.Bits(1); IF sp[o + sH] < 10000 THEN sp[o + sH] := sp[o + sH] * 2 END END;
      sp[o + sD8] := AvcB1.Bits(1);
      IF AvcB1.Bit() THEN k := 2 * (2 - sp[o + sFMO]); sp[o + sCL] := AvcB1.UE() * 2; sp[o + sCR] := AvcB1.UE() * 2; sp[o + sCT] := AvcB1.UE() * k; sp[o + sCB] := AvcB1.UE() * k END;
      IF AvcB1.Bit() THEN   (* how to show it *)
        IF AvcB1.Bit() THEN
          v := AvcB1.Bits(8);
          IF v = 255 THEN sp[o + sSW] := AvcB1.Bits(16); sp[o + sSH] := AvcB1.Bits(16)
          ELSIF v = 2 THEN sp[o + sSW] := 12; sp[o + sSH] := 11 ELSIF v = 3 THEN sp[o + sSW] := 10; sp[o + sSH] := 11
          ELSIF v = 4 THEN sp[o + sSW] := 16; sp[o + sSH] := 11 ELSIF v = 5 THEN sp[o + sSW] := 40; sp[o + sSH] := 33
          ELSIF v = 14 THEN sp[o + sSW] := 4; sp[o + sSH] := 3 ELSIF v = 15 THEN sp[o + sSW] := 3; sp[o + sSH] := 2 ELSIF v = 16 THEN sp[o + sSW] := 2 END
        END;
        IF AvcB1.Bit() THEN b := AvcB1.Bit() END;
        IF AvcB1.Bit() THEN v := AvcB1.Bits(3); sp[o + sFull] := AvcB1.Bits(1); IF AvcB1.Bit() THEN v := AvcB1.Bits(16); sp[o + sMat] := AvcB1.Bits(8) END END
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
    id := AvcB1.UE();
    IF id < NP THEN
      o := id * PF; FOR i := 0 TO PF - 1 DO pp[o + i] := 0 END; FOR i := 0 TO 223 DO pl[id * 224 + i] := 0X END;
      pp[o + pS] := Min(AvcB1.UE(), NS - 1); pp[o + pCab] := AvcB1.Bits(1); pp[o + pPO] := AvcB1.Bits(1);
      IF AvcB1.UE() > 0 THEN pp[o + pBad] := 4
      ELSE
        pp[o + pL0] := Min(AvcB1.UE() + 1, 32); pp[o + pL1] := Min(AvcB1.UE() + 1, 32); pp[o + pWP] := AvcB1.Bits(1); pp[o + pWB] := AvcB1.Bits(2);
        pp[o + pQP] := 26 + AvcB1.SE(); i := AvcB1.SE(); pp[o + pQC] := Near(AvcB1.SE(), -12, 12); pp[o + pQ2] := pp[o + pQC];
        pp[o + pDF] := AvcB1.Bits(1); pp[o + pCI] := AvcB1.Bits(1); pp[o + pRd] := AvcB1.Bits(1);
        IF AvcB1.More() THEN
          pp[o + pT8] := AvcB1.Bits(1);
          IF AvcB1.Bit() THEN pp[o + pList] := 1; n := 6; IF pp[o + pT8] = 1 THEN n := 8 END; Lists(pl, id * 224, n) END;
          pp[o + pQ2] := Near(AvcB1.SE(), -12, 12)
        END
      END;
      pp[o + pOK] := 1; IF aP = id THEN aP := -1 END
    END
  END PicSet;

  PROCEDURE Scales(s, p: INTEGER);   (* dq4, dq8 for the active sets *)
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
        FOR k := 0 TO 5 DO dq4[(k * 52 + q) * 16 + i] := LSL(m[k * 16 + i] * v, q DIV 6) END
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
        FOR k := 0 TO 1 DO dq8[(k * 52 + q) * 64 + i] := LSL(m[96 + k * 64 + i] * v, q DIV 6) END
      END
    END
  END Scales;

  PROCEDURE Forget*;   (* no picture is needed any more (a jump in the film) *)
    VAR i: INTEGER;
  BEGIN FOR i := 0 TO MAXF - 1 DO ref[i] := 0; hold[i] := 0 END; cur := -1; last := -1; prevFN := 0; prevFNO := 0; prevPocH := 0; prevPocL := 0; ltMax := 0; prevRef := 0; lost := TRUE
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
        nf := Min(Min(MAXF, AvcP1.POOL DIV fs), Min(MVS DIV (n4 * 2), RFS DIV (n8 * 2)));
        AvcP1.Grey(0, nf * fs, 128); FOR i := 0 TO nf * n8 * 2 - 1 DO rfI[i] := -1; rfU[i] := -1 END; FOR i := 0 TO nf * n4 * 2 - 1 DO mv[i] := 32768 END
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
      FOR k := 1 TO c DO IF i + 2 <= e THEN l := ORD(b[i]) * 256 + ORD(b[i + 1]); i := i + 2; IF i + l <= e THEN AvcB1.Load(b, i, l); SeqSet END; i := i + l END END;
      IF i < e THEN
        c := ORD(b[i]); INC(i);
        FOR k := 1 TO c DO IF i + 2 <= e THEN l := ORD(b[i]) * 256 + ORD(b[i + 1]); i := i + 2; IF i + l <= e THEN AvcB1.Load(b, i, l); PicSet END; i := i + l END END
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
    k := -1; FOR i := 0 TO nf - 1 DO IF (ref[i] = 0) & (hold[i] = 0) & (i # last) & (k < 0) THEN k := i END END;
    IF k < 0 THEN FOR i := 0 TO nf - 1 DO IF (ref[i] = 0) & (hold[i] = 0) THEN k := i END END END;
    IF k < 0 THEN INC(errors); k := 0; FOR i := 1 TO nf - 1 DO IF uid[i] < uid[k] THEN k := i END END; ref[k] := 0; hold[k] := 0 END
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
    IF AvcB1.Bit() THEN
      o := l * 33; max := LSL(1, sp[aS * SF + sFN]); pred := fn; i := 0; go := TRUE; k := 0;
      WHILE go & (k < 70) DO
        INC(k); op := AvcB1.UE();
        IF op > 2 THEN go := FALSE
        ELSE
          v := AvcB1.UE(); c := -1;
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
    lgY := Min(AvcB1.UE(), 7); lgC := Min(AvcB1.UE(), 7);
    FOR l := 0 TO ty DO FOR i := 0 TO nr[l] - 1 DO
      o := (l * 33 + i) * 3; wW[o] := LSL(1, lgY); wW[o + 1] := LSL(1, lgC); wW[o + 2] := wW[o + 1]; FOR k := 0 TO 2 DO wO[o + k] := 0 END;
      IF AvcB1.Bit() THEN wW[o] := Near(AvcB1.SE(), -128, 128); wO[o] := Near(AvcB1.SE(), -128, 127) END;
      IF AvcB1.Bit() THEN FOR k := 1 TO 2 DO wW[o + k] := Near(AvcB1.SE(), -128, 128); wO[o + k] := Near(AvcB1.SE(), -128, 127) END END
    END END
  END Weights;

  PROCEDURE Marks(idr: BOOLEAN);   (* dec_ref_pic_marking: only read here *)
    VAR op: INTEGER; b: BOOLEAN;
  BEGIN
    nmm := 0; idrLong := FALSE;
    IF idr THEN b := AvcB1.Bit(); idrLong := AvcB1.Bit()
    ELSIF AvcB1.Bit() THEN
      REPEAT
        op := AvcB1.UE(); mm[nmm * 3] := op; mm[nmm * 3 + 1] := 0; mm[nmm * 3 + 2] := 0;
        IF (op = 1) OR (op = 3) THEN mm[nmm * 3 + 1] := AvcB1.UE() END;
        IF op = 2 THEN mm[nmm * 3 + 1] := AvcB1.UE() END;
        IF (op = 3) OR (op = 6) OR (op = 4) THEN mm[nmm * 3 + 2] := AvcB1.UE() END;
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
    slc[k] := sNo; INC(done)
  END Go;

  PROCEDURE Nothing;   (* a square without coefficients *)
    VAR i, j: INTEGER;
  BEGIN
    FOR j := 0 TO 3 DO FOR i := 0 TO 3 DO nz[b4 + j * w4 + i] := 0X; nzf[b4 + j * w4 + i] := 0X END END;
    FOR j := 0 TO 1 DO FOR i := 0 TO 1 DO nzc[bc + j * w2 + i] := 0X; nzc[MAXMB * 4 + bc + j * w2 + i] := 0X END END;
    cbp[mb] := 0X; dcf[mb] := 0X; t8f[mb] := 0X
  END Nothing;

  PROCEDURE NoDirs(v: CHAR);
    VAR i, j: INTEGER;
  BEGIN FOR j := 0 TO 3 DO FOR i := 0 TO 3 DO i4m[b4 + j * w4 + i] := v END END
  END NoDirs;

  PROCEDURE NoDiffs;
    VAR i, j, l, o: INTEGER;
  BEGIN
    IF cab THEN FOR l := 0 TO ty DO
      o := l * MAXMB * 16 + b4; FOR j := 0 TO 3 DO FOR i := 0 TO 3 DO mdx[o + i] := 0X; mdy[o + i] := 0X END; o := o + w4 END;
      o := l * MAXMB * 4 + b8; rgt[o] := 0X; rgt[o + 1] := 0X; rgt[o + w2] := 0X; rgt[o + w2 + 1] := 0X
    END END
  END NoDiffs;

  PROCEDURE StoreMotion;   (* from the small square mc, rc into the picture *)
    VAR l, i, j, o, c, r, u: INTEGER;
  BEGIN
    FOR l := 0 TO 1 DO
      o := (cur * 2 + l) * n4 + b4; c := l * 40 + 9;
      FOR j := 0 TO 3 DO FOR i := 0 TO 3 DO mv[o + i] := mc[c + i] END; o := o + w4; c := c + 8 END;
      o := (cur * 2 + l) * n8 + b8; c := l * 40 + 9;
      FOR j := 0 TO 1 DO FOR i := 0 TO 1 DO
        r := rc[c + i * 2 + j * 16]; u := -1; IF r >= 0 THEN u := uid[rl[l * 33 + r]] END;
        rfI[o + j * w2 + i] := r; rfU[o + j * w2 + i] := u
      END END
    END
  END StoreMotion;

  PROCEDURE NoMotion;   (* a square guessed from its neighbours *)
    VAR l, i, j, o: INTEGER;
  BEGIN
    FOR l := 0 TO 1 DO
      o := (cur * 2 + l) * n4 + b4; FOR j := 0 TO 3 DO FOR i := 0 TO 3 DO mv[o + i] := 32768 END; o := o + w4 END;
      o := (cur * 2 + l) * n8 + b8; FOR j := 0 TO 1 DO FOR i := 0 TO 1 DO rfI[o + j * w2 + i] := -1; rfU[o + j * w2 + i] := -1 END END
    END
  END NoMotion;

  PROCEDURE Around;   (* the motion of the neighbours into mc, rc; the square itself: nothing yet *)
    VAR l, i, o, r, c: INTEGER;
  BEGIN
    FOR l := 0 TO 1 DO
      c := l * 40; FOR i := 0 TO 39 DO rc[c + i] := -2; mc[c + i] := 32768 END;
      IF l <= ty THEN
        o := (cur * 2 + l) * n4 + b4; r := (cur * 2 + l) * n8 + b8;
        IF avA THEN FOR i := 0 TO 3 DO mc[c + 8 + i * 8] := mv[o + i * w4 - 1]; rc[c + 8 + i * 8] := rfI[r + i DIV 2 * w2 - 1] END END;
        IF avB THEN FOR i := 0 TO 3 DO mc[c + 1 + i] := mv[o - w4 + i]; rc[c + 1 + i] := rfI[r - w2 + i DIV 2] END END;
        IF avC THEN mc[c + 5] := mv[o - w4 + 4]; rc[c + 5] := rfI[r - w2 + 2] END;
        IF avD THEN mc[c] := mv[o - w4 - 1]; rc[c] := rfI[r - w2 - 1] END
      END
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

  (* ---------- the picture of an inter square ---------- *)

  PROCEDURE Piece(x, y, w, h: INTEGER);   (* in 4x4s: one motion for all of it *)
    VAR c, r0, r1, m, at, k, st, from, ww, hh, w0, w1, o, lg, p, base: INTEGER;
  BEGIN
    c := 9 + x + y * 8; r0 := rc[c]; r1 := rc[40 + c]; ww := w * 4; hh := h * 4;
    IF r0 >= 0 THEN m := mc[c]; AvcP1.Take(0, rl[r0] * fs, W, H, (x4 + x) * 16 + MX(m), (y4 + y) * 16 + MY(m), x * 4, y * 4, ww, hh) END;
    IF r1 >= 0 THEN m := mc[40 + c]; AvcP1.Take(1, rl[33 + r1] * fs, W, H, (x4 + x) * 16 + MX(m), (y4 + y) * 16 + MY(m), x * 4, y * 4, ww, hh) END;
    base := cur * fs;
    FOR k := 0 TO 2 DO
      IF k = 0 THEN at := base + (y4 + y) * 4 * W + (x4 + x) * 4; st := W; from := y * 64 + x * 4; lg := lgY
      ELSE IF k = 1 THEN ww := ww DIV 2; hh := hh DIV 2; st := W DIV 2; lg := lgC END; at := base + W * H + (k - 1) * st * (H DIV 2) + (y4 + y) * 2 * st + (x4 + x) * 2; from := 256 + (k - 1) * 8 + y * 32 + x * 2 END;
      IF (r0 >= 0) & (r1 >= 0) THEN
        IF wmode = 0 THEN AvcP1.LayMean(at, st, from, ww, hh)
        ELSIF wmode = 2 THEN w1 := imp[r0 * 33 + r1]; IF w1 = 32 THEN AvcP1.LayMean(at, st, from, ww, hh) ELSE AvcP1.LayTwo(at, st, from, ww, hh, 64 - w1, w1, 0, 5) END
        ELSE p := r0 * 3 + k; w0 := wW[p]; o := wO[p]; p := (33 + r1) * 3 + k; AvcP1.LayTwo(at, st, from, ww, hh, w0, wW[p], ASR(o + wO[p] + 1, 1), lg)
        END
      ELSE
        IF r0 >= 0 THEN p := r0 * 3 + k ELSE p := (33 + Max(r1, 0)) * 3 + k; from := from + 384 END;
        IF (wmode = 1) & ((wW[p] # LSL(1, lg)) OR (wO[p] # 0)) THEN AvcP1.LayOne(at, st, from, ww, hh, wW[p], wO[p], lg) ELSE AvcP1.Lay(at, st, from, ww, hh) END
      END
    END
  END Piece;

  PROCEDURE Alike(c, d: INTEGER): BOOLEAN;
  BEGIN RETURN (mc[c] = mc[d]) & (rc[c] = rc[d]) & (mc[40 + c] = mc[40 + d]) & (rc[40 + c] = rc[40 + d])
  END Alike;

  PROCEDURE Motion;   (* cuts the square into the largest pieces with one motion *)
    VAR k, c, x, y, i: INTEGER; u: ARRAY 4 OF BOOLEAN;
  BEGIN
    plain[mb] := FALSE;
    FOR k := 0 TO 3 DO c := 9 + k MOD 2 * 2 + k DIV 2 * 16; u[k] := Alike(c, c + 1) & Alike(c, c + 8) & Alike(c, c + 9) END;
    IF u[0] & u[1] & Alike(9, 11) THEN
      IF u[2] & u[3] & Alike(25, 27) THEN IF Alike(9, 25) THEN Piece(0, 0, 4, 4); plain[mb] := TRUE ELSE Piece(0, 0, 4, 2); Piece(0, 2, 4, 2) END; k := 4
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
    VAR m, k: INTEGER;
  BEGIN
    Nothing; NoDirs(3X); NoDiffs; icp[mb] := 0X; qpv[mb] := CHR(qp); lastDq := 0; Around;
    IF ty = 0 THEN
      tp[mb] := CHR(PSKIP); m := 32768;
      IF avA & avB & ~((rc[8] = 0) & (mc[8] = 32768)) & ~((rc[1] = 0) & (mc[1] = 32768)) THEN m := Guess(0, 0, 0, 4, 0, 0) END;
      SetPart(0, 0, 0, 4, 4, 0, m); SetPart(1, 0, 0, 4, 4, -1, 32768)
    ELSE tp[mb] := CHR(BSKIP); DirectHead; FOR k := 0 TO 3 DO Direct(k) END
    END;
    StoreMotion; Motion
  END Skip;

  (* ---------- reading the elements, both ways ---------- *)

  PROCEDURE IsIntra(k: INTEGER): BOOLEAN; BEGIN RETURN ORD(tp[k]) < INTER END IsIntra;

  PROCEDURE IType(base: INTEGER; own: BOOLEAN): INTEGER;   (* the kind of an intra square, CABAC *)
    VAR c, t, s: INTEGER;
  BEGIN
    t := 1;
    IF own THEN
      c := 0; IF avA & (ORD(tp[mb - 1]) > I8) THEN INC(c) END; IF avB & (ORD(tp[mb - mbw]) > I8) THEN INC(c) END;
      t := AvcB1.Bin(base + c); base := base + 2; s := 1
    ELSE t := AvcB1.Bin(base); s := 0
    END;
    IF t = 1 THEN
      IF AvcB1.Last() THEN t := 25
      ELSE
        t := 1 + 12 * AvcB1.Bin(base + 1); IF AvcB1.Bin(base + 2) = 1 THEN t := t + 4 + 4 * AvcB1.Bin(base + 2 + s) END;
        t := t + 2 * AvcB1.Bin(base + 3 + s); t := t + AvcB1.Bin(base + 3 + 2 * s)
      END
    END
    RETURN t
  END IType;

  PROCEDURE MbType(): INTEGER;   (* P: 0 .. 3, 5 + intra; B: 0 .. 22, 23 + intra; I: 0 .. 25 *)
    VAR t, c: INTEGER;
  BEGIN
    IF ~cab THEN t := AvcB1.UE()
    ELSIF ty = 2 THEN t := IType(3, TRUE)
    ELSIF ty = 0 THEN
      IF AvcB1.Bin(14) = 0 THEN IF AvcB1.Bin(15) = 0 THEN t := 3 * AvcB1.Bin(16) ELSE t := 2 - AvcB1.Bin(17) END
      ELSE t := 5 + IType(17, FALSE)
      END
    ELSE
      c := 27; IF avA & (ORD(tp[mb - 1]) < BDIR) THEN INC(c) END; IF avB & (ORD(tp[mb - mbw]) < BDIR) THEN INC(c) END;
      IF AvcB1.Bin(c) = 0 THEN t := 0
      ELSIF AvcB1.Bin(30) = 0 THEN t := 1 + AvcB1.Bin(32)
      ELSE
        t := 8 * AvcB1.Bin(31); t := t + 4 * AvcB1.Bin(32); t := t + 2 * AvcB1.Bin(32); t := t + AvcB1.Bin(32);
        IF t < 8 THEN t := t + 3 ELSIF t = 13 THEN t := 23 + IType(32, FALSE) ELSIF t = 14 THEN t := 11 ELSIF t = 15 THEN t := 22
        ELSE t := t * 2 + AvcB1.Bin(32) - 4 END
      END
    END
    RETURN t
  END MbType;

  PROCEDURE SubType(): INTEGER;
    VAR t: INTEGER;
  BEGIN
    IF ~cab THEN t := AvcB1.UE()
    ELSIF ty = 0 THEN IF AvcB1.Bin(21) = 1 THEN t := 0 ELSIF AvcB1.Bin(22) = 0 THEN t := 1 ELSIF AvcB1.Bin(23) = 1 THEN t := 2 ELSE t := 3 END
    ELSE
      IF AvcB1.Bin(36) = 0 THEN t := 0
      ELSIF AvcB1.Bin(37) = 0 THEN t := 1 + AvcB1.Bin(39)
      ELSE t := 3;
        IF AvcB1.Bin(38) = 1 THEN IF AvcB1.Bin(39) = 1 THEN t := 11 + AvcB1.Bin(39) ELSE t := 7 END END;
        IF t < 11 THEN t := t + 2 * AvcB1.Bin(39); t := t + AvcB1.Bin(39) END
      END
    END
    RETURN t
  END SubType;

  PROCEDURE RefIx(l, k, w, h: INTEGER): INTEGER;   (* for the quarter k (w x h quarters) *)
    VAR r, c, o, i, j: INTEGER;
  BEGIN
    r := 0; o := l * MAXMB * 4 + b8 + k DIV 2 * w2 + k MOD 2;
    IF nr[l] > 1 THEN
      IF ~cab THEN IF nr[l] = 2 THEN r := 1 - AvcB1.Bits(1) ELSE r := AvcB1.UE() END
      ELSE
        c := 0; IF (ODD(k) OR avA) & (rgt[Max(o - 1, 0)] = 1X) THEN c := 1 END; IF ((k > 1) OR avB) & (rgt[Max(o - w2, 0)] = 1X) THEN c := c + 2 END;
        WHILE (r < 32) & (AvcB1.Bin(54 + c) = 1) DO INC(r); c := c DIV 4 + 4 END
      END
    END;
    IF r >= nr[l] THEN AvcB1.Fail; r := 0 END;
    IF cab & (r > 0) THEN FOR j := 0 TO h - 1 DO FOR i := 0 TO w - 1 DO rgt[o + j * w2 + i] := 1X END END END
    RETURN r
  END RefIx;

  PROCEDURE Diff(base, sum: INTEGER): INTEGER;
    VAR v, c, k: INTEGER;
  BEGIN
    c := base; IF sum > 32 THEN c := c + 2 ELSIF sum > 2 THEN INC(c) END; v := 0;
    IF AvcB1.Bin(c) = 1 THEN
      v := 1; c := base + 3;
      WHILE (v < 9) & (AvcB1.Bin(c) = 1) DO IF v < 4 THEN INC(c) END; INC(v) END;
      IF v = 9 THEN k := 3; WHILE (k < 20) & (AvcB1.Pass() = 1) DO v := v + LSL(1, k); INC(k) END; WHILE k > 0 DO DEC(k); v := v + LSL(AvcB1.Pass(), k) END END;
      IF AvcB1.Pass() = 1 THEN v := -v END
    END
    RETURN v
  END Diff;

  PROCEDURE MvDiff(l, x, y, w, h, g: INTEGER): INTEGER;   (* the motion g + the difference that is read *)
    VAR dx, dy, o, i, j, sx, sy: INTEGER; cx, cy: CHAR;
  BEGIN
    IF ~cab THEN dx := AvcB1.SE(); dy := AvcB1.SE()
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
    IF ~cab THEN v := AvcB1.UE(); IF v > 47 THEN AvcB1.Fail; v := 0 END; IF intra THEN v := cbI[v] ELSE v := cbP[v] END
    ELSE
      a := 15; b := 15; IF avA THEN a := ORD(cbp[mb - 1]) END; IF avB THEN b := ORD(cbp[mb - mbw]) END; v := 0;
      FOR k := 0 TO 3 DO
        c := 73;
        IF ODD(k) THEN i := ASR(v, k - 1) ELSE i := ASR(a, k + 1) END; IF ~ODD(i) THEN INC(c) END;
        IF k > 1 THEN i := ASR(v, k - 2) ELSE i := ASR(b, k + 2) END; IF ~ODD(i) THEN c := c + 2 END;
        v := v + LSL(AvcB1.Bin(c), k)
      END;
      a := 0; b := 0; IF avA THEN a := ORD(cbp[mb - 1]) DIV 16 END; IF avB THEN b := ORD(cbp[mb - mbw]) DIV 16 END;
      c := 77; IF a > 0 THEN INC(c) END; IF b > 0 THEN c := c + 2 END;
      IF AvcB1.Bin(c) = 1 THEN c := 81; IF a = 2 THEN INC(c) END; IF b = 2 THEN c := c + 2 END; v := v + 16 + 16 * AvcB1.Bin(c) END
    END
    RETURN v
  END ReadCbp;

  PROCEDURE ReadT8(): CHAR;
    VAR c: INTEGER;
  BEGIN
    IF ~cab THEN c := AvcB1.Bits(1)
    ELSE c := 399; IF avA & (t8f[mb - 1] = 1X) THEN INC(c) END; IF avB & (t8f[mb - mbw] = 1X) THEN INC(c) END; c := AvcB1.Bin(c)
    END
    RETURN CHR(c)
  END ReadT8;

  PROCEDURE ReadQp;
    VAR d, c: INTEGER;
  BEGIN
    IF ~cab THEN d := AvcB1.SE()
    ELSE
      d := 0; c := 60; IF lastDq # 0 THEN INC(c) END;
      WHILE (d < 110) & (AvcB1.Bin(c) = 1) DO INC(d); IF c < 62 THEN c := 62 ELSE c := 63 END END;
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

  PROCEDURE Luma(kind: INTEGER; t8, intra: BOOLEAN);   (* the coefficients of the light: cf, co *)
    VAR k, i, j, n, x, y, q, c, o, cat, list, dcs, a, b, e, f: INTEGER; has: BOOLEAN;
  BEGIN
    IF intra THEN list := 0 ELSE list := 3 END;
    q := (list * 52 + qp) * 16;
    IF kind = I16 THEN
      FOR i := 0 TO 15 DO dc[i] := 0 END; n := 0;
      IF cab THEN IF AvcB1.Bin(85 + DcCtx(1, TRUE)) = 1 THEN n := AvcB1.Block(dc, 0, zz4, 0, 1, one, 0, 0, 16, -9); dcf[mb] := 1X END
      ELSE n := AvcB1.Block(dc, 0, zz4, 0, 1, one, 0, 0, 16, Ctx(nz, b4, w4, avA, avB, TRUE))
      END;
      IF n > 0 THEN   (* the first coefficients of the 16 blocks have a transform of their own *)
        FOR i := 0 TO 3 DO a := dc[i * 4] + dc[i * 4 + 1]; b := dc[i * 4] - dc[i * 4 + 1]; c := dc[i * 4 + 2] + dc[i * 4 + 3]; e := dc[i * 4 + 2] - dc[i * 4 + 3];
          dc[i * 4] := a + c; dc[i * 4 + 1] := a - c; dc[i * 4 + 2] := b - e; dc[i * 4 + 3] := b + e END;
        f := dq4[qp * 16];
        FOR i := 0 TO 3 DO a := dc[i] + dc[i + 4]; b := dc[i] - dc[i + 4]; c := dc[i + 8] + dc[i + 12]; e := dc[i + 8] - dc[i + 12];
          dc[i] := ASR((a + c) * f + 32, 6); dc[i + 4] := ASR((a - c) * f + 32, 6); dc[i + 8] := ASR((b - e) * f + 32, 6); dc[i + 12] := ASR((b + e) * f + 32, 6) END;
        FOR k := 0 TO 15 DO c := dc[by[k] * 4 + bx[k]]; IF c # 0 THEN co[k * 16] := c; cf[k] := 1 END END
      END
    END;
    FOR k := 0 TO 3 DO
      IF ODD(ASR(ORD(cbp[mb]), k)) THEN
        IF t8 THEN
          dcs := (list DIV 3 * 52 + qp) * 64; o := b4 + k DIV 2 * 2 * w4 + k MOD 2 * 2;
          IF cab THEN
            n := AvcB1.Block(co, k * 64, zz8, 0, 1, dq8, dcs, 5, 64, -9); cf[k * 4] := 2;
            FOR j := 0 TO 1 DO FOR i := 0 TO 1 DO nz[o + j * w4 + i] := CHR(n); nzf[o + j * w4 + i] := 1X END END
          ELSE
            c := 0;
            FOR i := 0 TO 3 DO
              x := i MOD 2; y := i DIV 2; j := o + y * w4 + x;
              n := AvcB1.Block(co, k * 64, zz8, i, 4, dq8, dcs, 5, 16, Ctx(nz, j, w4, (k MOD 2 * 2 + x > 0) OR avA, (k DIV 2 * 2 + y > 0) OR avB, intra));
              nz[j] := CHR(n); c := c + n
            END;
            IF c > 0 THEN cf[k * 4] := 2; FOR j := 0 TO 1 DO FOR i := 0 TO 1 DO nzf[o + j * w4 + i] := 1X END END END
          END
        ELSE
          FOR i := k * 4 TO k * 4 + 3 DO
            x := bx[i]; y := by[i]; o := b4 + y * w4 + x; c := Ctx(nz, o, w4, (x > 0) OR avA, (y > 0) OR avB, intra);
            IF kind = I16 THEN cat := 1 ELSE cat := 2 END; has := TRUE; IF cab THEN has := AvcB1.Bin(85 + cat * 4 + c) = 1; c := -9 END;
            IF has THEN
              IF cat = 1 THEN n := AvcB1.Block(co, i * 16, zz4, 1, 1, dq4, q, 1, 15, c) ELSE n := AvcB1.Block(co, i * 16, zz4, 0, 1, dq4, q, 2, 16, c) END;
              IF n > 0 THEN cf[i] := 2; IF (n = 1) & (cat = 2) & (co[i * 16] # 0) THEN cf[i] := 1 END; nz[o] := CHR(n); nzf[o] := 1X END
            END
          END
        END
      END
    END
  END Luma;

  PROCEDURE Colours(intra: BOOLEAN);
    VAR p, k, i, n, c, x, y, o, q, a, b, d, e, f, list, base: INTEGER; has: BOOLEAN; t: ARRAY 4 OF INTEGER;
  BEGIN
    IF ORD(cbp[mb]) >= 16 THEN
      FOR p := 0 TO 1 DO
        FOR i := 0 TO 3 DO t[i] := 0 END;
        has := TRUE; IF cab THEN has := AvcB1.Bin(97 + DcCtx(2 + 2 * p, intra)) = 1; c := -9 ELSE c := -1 END; n := 0;
        IF has THEN n := AvcB1.Block(t, 0, ord, 0, 1, one, 0, 3, 4, c); IF cab THEN dcf[mb] := CHR(ORD(dcf[mb]) + 2 + 2 * p) END END;
        IF n > 0 THEN
          list := 1 + p; IF ~intra THEN list := list + 3 END; IF p = 0 THEN k := pp[aP * PF + pQC] ELSE k := pp[aP * PF + pQ2] END;
          f := dq4[(list * 52 + qcT[Near(qp + k, 0, 51)]) * 16];
          a := t[0] + t[1]; b := t[0] - t[1]; d := t[2] + t[3]; e := t[2] - t[3];
          t[0] := ASR((a + d) * f, 5); t[1] := ASR((b + e) * f, 5); t[2] := ASR((a - d) * f, 5); t[3] := ASR((b - e) * f, 5);
          FOR i := 0 TO 3 DO IF t[i] # 0 THEN co[256 + p * 64 + i * 16] := t[i]; cf[16 + p * 4 + i] := 1 END END
        END
      END;
      IF ORD(cbp[mb]) >= 32 THEN
        FOR p := 0 TO 1 DO
          list := 1 + p; IF ~intra THEN list := list + 3 END; IF p = 0 THEN k := pp[aP * PF + pQC] ELSE k := pp[aP * PF + pQ2] END;
          q := (list * 52 + qcT[Near(qp + k, 0, 51)]) * 16; base := p * MAXMB * 4 + bc;
          FOR i := 0 TO 3 DO
            x := i MOD 2; y := i DIV 2; o := base + y * w2 + x; c := Ctx(nzc, o, w2, (x > 0) OR avA, (y > 0) OR avB, intra);
            has := TRUE; IF cab THEN has := AvcB1.Bin(101 + c) = 1; c := -9 END;
            IF has THEN n := AvcB1.Block(co, 256 + p * 64 + i * 16, zz4, 1, 1, dq4, q, 4, 15, c); nzc[o] := CHR(n); IF n > 0 THEN cf[16 + p * 4 + i] := 2 END END
          END
        END
      END
    END
  END Colours;

  PROCEDURE AddColours;
    VAR p, i, at, st: INTEGER;
  BEGIN
    IF ORD(cbp[mb]) >= 16 THEN
      st := W DIV 2;
      FOR p := 0 TO 1 DO
        at := cur * fs + W * H + p * st * (H DIV 2) + my * 8 * st + mx * 8;
        FOR i := 0 TO 3 DO
          IF cf[16 + p * 4 + i] = 2 THEN AvcP1.Add4(co, 256 + p * 64 + i * 16, at + i DIV 2 * 4 * st + i MOD 2 * 4, st)
          ELSIF cf[16 + p * 4 + i] = 1 THEN AvcP1.AddDC(co, 256 + p * 64 + i * 16, at + i DIV 2 * 4 * st + i MOD 2 * 4, st, 4) END
        END
      END
    END
  END AddColours;

  PROCEDURE AddLuma(k, at: INTEGER; t8: BOOLEAN);   (* the block k (4x4; or the 8x8 number k) *)
  BEGIN
    IF t8 THEN IF cf[k * 4] # 0 THEN AvcP1.Add8(co, k * 64, at, W) END
    ELSIF cf[k] = 2 THEN AvcP1.Add4(co, k * 16, at, W) ELSIF cf[k] = 1 THEN AvcP1.AddDC(co, k * 16, at, W, 4) END
  END AddLuma;

  PROCEDURE Raw;   (* 384 points as they are *)
    VAR i, j, p, at, st: INTEGER;
  BEGIN
    IF cab THEN AvcB1.Raw ELSE AvcB1.Align END;
    at := cur * fs + my * 16 * W + mx * 16; FOR j := 0 TO 15 DO FOR i := 0 TO 15 DO AvcP1.Put(at + i, AvcB1.Bits(8)) END; at := at + W END;
    st := W DIV 2;
    FOR p := 0 TO 1 DO at := cur * fs + W * H + p * st * (H DIV 2) + my * 8 * st + mx * 8; FOR j := 0 TO 7 DO FOR i := 0 TO 7 DO AvcP1.Put(at + i, AvcB1.Bits(8)) END; at := at + st END END;
    IF cab THEN AvcB1.Start END;
    FOR j := 0 TO 3 DO FOR i := 0 TO 3 DO nz[b4 + j * w4 + i] := 10X; nzf[b4 + j * w4 + i] := 1X END END;
    FOR p := 0 TO 1 DO FOR j := 0 TO 1 DO FOR i := 0 TO 1 DO nzc[p * MAXMB * 4 + bc + j * w2 + i] := 10X END END END;
    cbp[mb] := CHR(47); dcf[mb] := 7X; t8f[mb] := 0X; qpv[mb] := 0X; lastDq := 0; tp[mb] := CHR(RAW); icp[mb] := 0X
  END Raw;

  PROCEDURE Intra(t: INTEGER);   (* 0: 4x4 or 8x8; 1 .. 24: 16x16; 25: raw *)
    VAR k, i, j, x, y, o, m, a, b, kind, mode, cm, at, st: INTEGER; iA, iB, iC, iD, t8, ci: BOOLEAN; dir: ARRAY 16 OF INTEGER;
  BEGIN
    NoMotion; IF ty < 2 THEN NoDiffs END; plain[mb] := FALSE;
    IF t >= 25 THEN NoDirs(3X); Raw
    ELSE
      ci := pp[aP * PF + pCI] = 1;
      iA := avA; iB := avB; iC := avC; iD := avD;
      IF ci THEN iA := iA & IsIntra(Max(mb - 1, 0)); iB := iB & IsIntra(Max(mb - mbw, 0)); iC := iC & IsIntra(Max(mb - mbw + 1, 0)); iD := iD & IsIntra(Max(mb - mbw - 1, 0)) END;
      Nothing; t8 := FALSE;
      IF t = 0 THEN
        IF pp[aP * PF + pT8] = 1 THEN t8f[mb] := ReadT8(); t8 := t8f[mb] = 1X END;
        IF t8 THEN kind := I8 ELSE kind := I4 END; k := 0;
        WHILE k < 16 DO
          x := bx[k]; y := by[k]; o := b4 + y * w4 + x;
          (* the neighbours' directions + 1; 0: there is none *)
          a := 0; b := 0;
          IF (x > 0) OR avA THEN a := ORD(i4m[o - 1]); IF (x = 0) & ci & ~IsIntra(mb - 1) THEN a := 0 END END;
          IF (y > 0) OR avB THEN b := ORD(i4m[o - w4]); IF (y = 0) & ci & ~IsIntra(mb - mbw) THEN b := 0 END END;
          m := Min(a, b); IF m = 0 THEN m := 3 END; DEC(m);
          IF cab THEN
            IF AvcB1.Bin(68) = 0 THEN i := AvcB1.Bin(69); i := i + 2 * AvcB1.Bin(69); i := i + 4 * AvcB1.Bin(69); IF i >= m THEN INC(i) END; m := i END
          ELSIF ~AvcB1.Bit() THEN i := AvcB1.Bits(3); IF i >= m THEN INC(i) END; m := i
          END;
          dir[k] := m; i4m[o] := CHR(m + 1);
          IF t8 THEN i4m[o + 1] := CHR(m + 1); i4m[o + w4] := CHR(m + 1); i4m[o + w4 + 1] := CHR(m + 1); k := k + 4 ELSE INC(k) END
        END;
        mode := 0
      ELSE kind := I16; NoDirs(3X); mode := (t - 1) MOD 4
      END;
      tp[mb] := CHR(kind);
      IF cab THEN
        k := 64; IF avA & (icp[mb - 1] # 0X) THEN INC(k) END; IF avB & (icp[mb - mbw] # 0X) THEN INC(k) END;
        cm := AvcB1.Bin(k); IF cm = 1 THEN cm := 1 + AvcB1.Bin(67); IF cm = 2 THEN cm := 2 + AvcB1.Bin(67) END END
      ELSE cm := AvcB1.UE(); IF cm > 3 THEN AvcB1.Fail; cm := 0 END
      END;
      icp[mb] := CHR(cm);
      IF kind = I16 THEN i := (t - 1) DIV 4; k := i MOD 3 * 16; IF i >= 3 THEN k := k + 15 END ELSE k := ReadCbp(TRUE) END;
      cbp[mb] := CHR(k);
      IF (k > 0) OR (kind = I16) THEN ReadQp ELSE lastDq := 0 END;
      qpv[mb] := CHR(qp);
      FOR i := 0 TO 23 DO cf[i] := 0 END;
      IF (k > 0) OR (kind = I16) THEN Luma(kind, t8, TRUE); Colours(TRUE) END;
      at := cur * fs + my * 16 * W + mx * 16;
      IF kind = I16 THEN
        AvcP1.Guess16(at, W, mode, iA, iB); FOR k := 0 TO 15 DO AddLuma(k, at + by[k] * 4 * W + bx[k] * 4, FALSE) END
      ELSIF t8 THEN
        FOR k := 0 TO 3 DO
          o := at + k DIV 2 * 8 * W + k MOD 2 * 8;
          IF k = 0 THEN AvcP1.Guess8(o, W, dir[0], iA, iB, iB, iD) ELSIF k = 1 THEN AvcP1.Guess8(o, W, dir[4], TRUE, iB, iC, iB)
          ELSIF k = 2 THEN AvcP1.Guess8(o, W, dir[8], iA, TRUE, TRUE, iA) ELSE AvcP1.Guess8(o, W, dir[12], TRUE, TRUE, FALSE, TRUE) END;
          AddLuma(k, o, TRUE)
        END
      ELSE
        FOR k := 0 TO 15 DO
          x := bx[k]; y := by[k]; o := at + y * 4 * W + x * 4;
          AvcP1.Guess4(o, W, dir[k], (x > 0) OR iA, (y > 0) OR iB, (y = 0) & (x < 3) & iB OR (y = 0) & (x = 3) & iC OR (y > 0) & (k # 3) & (k # 11) & (k # 7) & (k # 13) & (k # 15),
            (x > 0) & (y > 0) OR (x > 0) & (y = 0) & iB OR (x = 0) & (y > 0) & iA OR (x = 0) & (y = 0) & iD);
          AddLuma(k, o, FALSE)
        END
      END;
      st := W DIV 2; at := cur * fs + W * H + my * 8 * st + mx * 8;
      AvcP1.GuessC(at, st, cm, iA, iB); AvcP1.GuessC(at + st * (H DIV 2), st, cm, iA, iB); AddColours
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
      IF ty = 0 THEN IF t > 3 THEN AvcB1.Fail; t := 0 END; subM[k] := 1; subT[k] := t
      ELSE
        IF t > 12 THEN AvcB1.Fail; t := 1 END;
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
    VAR k, a, b: INTEGER; may, one16: BOOLEAN;
  BEGIN
    Nothing; NoDirs(3X); NoDiffs; icp[mb] := 0X; tp[mb] := CHR(INTER); Around; may := TRUE;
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
    IF may & (k MOD 16 # 0) & (pp[aP * PF + pT8] = 1) THEN t8f[mb] := ReadT8() END;
    IF k > 0 THEN ReadQp ELSE lastDq := 0 END;
    qpv[mb] := CHR(qp); Motion;
    IF k > 0 THEN
      plain[mb] := FALSE; FOR a := 0 TO 23 DO cf[a] := 0 END;
      Luma(INTER, t8f[mb] = 1X, FALSE); Colours(FALSE);
      a := cur * fs + my * 16 * W + mx * 16;
      IF t8f[mb] = 1X THEN FOR k := 0 TO 3 DO AddLuma(k, a + k DIV 2 * 8 * W + k MOD 2 * 8, TRUE) END
      ELSE FOR k := 0 TO 15 DO AddLuma(k, a + by[k] * 4 * W + bx[k] * 4, FALSE) END END;
      AddColours
    END
  END Inter;

  PROCEDURE Square;
    VAR t: INTEGER;
  BEGIN
    t := MbType();
    IF ty = 2 THEN IF t > 25 THEN AvcB1.Fail; t := 1 END; Intra(t)
    ELSIF ty = 0 THEN IF t > 30 THEN AvcB1.Fail; t := 0 END; IF t < 5 THEN Inter(t) ELSE Intra(t - 5) END
    ELSE IF t > 48 THEN AvcB1.Fail; t := 1 END; IF t < 23 THEN Inter(t) ELSE Intra(t - 23) END
    END
  END Square;

  PROCEDURE Squares(first: INTEGER);   (* the squares of the slice *)
    VAR k, all, run, c: INTEGER; end: BOOLEAN;
  BEGIN
    all := mbw * mbh; k := first; end := FALSE; lastDq := 0;
    IF cab THEN
      WHILE ~end & (k < all) & ~AvcB1.bad DO
        IF slc[k] >= 0 THEN DEC(done) END; Go(k); c := 0;
        IF ty < 2 THEN
          c := 11 + 13 * ty; IF avA & (ORD(tp[mb - 1]) # PSKIP) & (ORD(tp[mb - 1]) # BSKIP) THEN INC(c) END;
          IF avB & (ORD(tp[mb - mbw]) # PSKIP) & (ORD(tp[mb - mbw]) # BSKIP) THEN INC(c) END; c := AvcB1.Bin(c)
        END;
        IF c = 1 THEN Skip ELSE Square END;
        end := AvcB1.Last(); INC(k)
      END
    ELSE
      WHILE ~end & (k < all) & ~AvcB1.bad DO
        IF ty < 2 THEN
          run := AvcB1.UE(); IF run > all - k THEN AvcB1.Fail; run := all - k END;
          IF run > 0 THEN WHILE run > 0 DO IF slc[k] >= 0 THEN DEC(done) END; Go(k); Skip; INC(k); DEC(run) END; end := ~AvcB1.More() END
        END;
        IF ~end & (k < all) THEN IF slc[k] >= 0 THEN DEC(done) END; Go(k); Square; INC(k); end := ~AvcB1.More() END
      END
    END
  END Squares;

  (* ---------- softening the edges of the whole picture ---------- *)

  PROCEDURE Apart(p, q, p8, q8: INTEGER): BOOLEAN;   (* do two neighbouring 4x4s move differently? *)
    VAR a, b, c, d, u, v, w, x: INTEGER; r: BOOLEAN;

  BEGIN
    a := rfU[p8]; b := rfU[p8 + n8]; c := rfU[q8]; d := rfU[q8 + n8]; u := mv[p]; v := mv[p + n4]; w := mv[q]; x := mv[q + n4];
    IF (u = w) & (v = x) & (a = c) & (b = d) THEN r := FALSE
    ELSE
    r := ~((a = c) & (b = d) & (ABS(MX(u) - MX(w)) < 4) & (ABS(MY(u) - MY(w)) < 4) & (ABS(MX(v) - MX(x)) < 4) & (ABS(MY(v) - MY(x)) < 4));
    IF r & (a = d) & (b = c) THEN r := ~((ABS(MX(u) - MX(x)) < 4) & (ABS(MY(u) - MY(x)) < 4) & (ABS(MX(v) - MX(w)) < 4) & (ABS(MY(v) - MY(w)) < 4)) END
    END
    RETURN r
  END Apart;

  PROCEDURE Soften;
    VAR k, s, x, y, e, j, dir, n, a4, a8, o, q, p, m, pq, pc, al, be, ia, step, line, d4, at, st, c, x0, y0, any: INTEGER; intra, iq, strong, t8: BOOLEAN;
      tc, t2: ARRAY 4 OF INTEGER;
  BEGIN
    a4 := cur * 2 * n4; a8 := cur * 2 * n8; st := W DIV 2; pq := pp[aP * PF + pQC]; pc := pp[aP * PF + pQ2];
    FOR k := 0 TO mbw * mbh - 1 DO
      s := slc[k];
      IF (s >= 0) & (soff[s] # 1) THEN
        x := k MOD mbw; y := k DIV mbw; o := y * 4 * w4 + x * 4; iq := ORD(tp[k]) < INTER; t8 := t8f[k] = 1X;
        FOR dir := 0 TO 1 DO
          IF dir = 0 THEN n := k - 1; d4 := 1; step := 1; line := W ELSE n := k - mbw; d4 := w4; step := W; line := 1 END;
          IF plain[k] THEN any := 0 ELSE any := 3 END;
          FOR e := 0 TO any DO
            IF (e > 0) OR ((dir = 0) & (x > 0) OR (dir = 1) & (y > 0)) & (slc[Max(n, 0)] >= 0) & ((soff[s] = 0) OR (slc[Max(n, 0)] = s)) THEN
              IF e = 0 THEN m := n ELSE m := k END;
              IF ~t8 OR ~ODD(e) THEN
                intra := iq OR (ORD(tp[m]) < INTER); strong := intra & (e = 0); c := 0;
                IF intra THEN FOR j := 0 TO 3 DO tc[j] := 3 END; c := 1
                ELSE
                  FOR j := 0 TO 3 DO
                    IF dir = 0 THEN q := o + j * w4 + e; x0 := x * 4 + e; y0 := y * 4 + j ELSE q := o + e * w4 + j; x0 := x * 4 + j; y0 := y * 4 + e END;
                    p := q - d4;
                    IF (nzf[q] # 0X) OR (nzf[p] # 0X) THEN tc[j] := 2; c := 1
                    ELSIF Apart(a4 + p, a4 + q, a8 + (y0 - dir) DIV 2 * w2 + (x0 - 1 + dir) DIV 2, a8 + y0 DIV 2 * w2 + x0 DIV 2) THEN tc[j] := 1; c := 1
                    ELSE tc[j] := 0
                    END
                  END
                END;
                IF c = 1 THEN
                  ia := (ORD(qpv[k]) + ORD(qpv[m]) + 1) DIV 2; al := alT[Near(ia + sA[s], 0, 51)]; be := beT[Near(ia + sB[s], 0, 51)];
                  IF (al > 0) & (be > 0) THEN
                    FOR j := 0 TO 3 DO IF tc[j] = 0 THEN t2[j] := -1 ELSE t2[j] := tcT[Near(ia + sA[s], 0, 51) * 3 + tc[j] - 1] END END;
                    AvcP1.SoftY(cur * fs + y * 16 * W + x * 16 + e * 4 * step, step, line, al, be, t2, 0, strong)
                  END;
                  IF ~ODD(e) THEN
                    FOR p := 0 TO 1 DO
                      IF p = 0 THEN q := pq ELSE q := pc END;
                      ia := (qcT[Near(ORD(qpv[k]) + q, 0, 51)] + qcT[Near(ORD(qpv[m]) + q, 0, 51)] + 1) DIV 2;
                      al := alT[Near(ia + sA[s], 0, 51)]; be := beT[Near(ia + sB[s], 0, 51)];
                      IF (al > 0) & (be > 0) THEN
                        FOR j := 0 TO 3 DO IF tc[j] = 0 THEN t2[j] := -1 ELSE t2[j] := tcT[Near(ia + sA[s], 0, 51) * 3 + tc[j] - 1] END END;
                        at := cur * fs + W * H + p * st * (H DIV 2) + y * 8 * st + x * 8;
                        IF dir = 0 THEN AvcP1.SoftC(at + e * 2, 1, st, al, be, t2, 0, strong) ELSE AvcP1.SoftC(at + e * 2 * st, st, 1, al, be, t2, 0, strong) END
                      END
                    END
                  END
                END
              END
            END
          END
        END
      END
    END
  END Soften;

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
        cur := -1; fn := from; Wraps; Slide(1); cur := Spare(); INC(uids); uid[cur] := uids; IF last >= 0 THEN AvcP1.Same(last * fs, cur * fs, fs, fs, 1); poc[cur] := poc[last] ELSE poc[cur] := 0 END;
        ref[cur] := 1; fnum[cur] := from; fwrap[cur] := from; from := (from + 1) MOD LSL(1, sp[aS * SF + sFN]); DEC(k)
      END;
      fn := max
    END;
    lost := FALSE; cur := -1; cur := Spare(); INC(uids); uid[cur] := uids; ref[cur] := 0; hold[cur] := 0; fnum[cur] := fn; fwrap[cur] := fn; sNo := -1; done := 0;
    FOR i := 0 TO mbw * mbh - 1 DO slc[i] := -1 END
  END Fresh;

  PROCEDURE Slice(): INTEGER;   (* 0 done, 1 skipped, 2 broken *)
    VAR first, p, s, res, i, j, v, set, dis: INTEGER; new: BOOLEAN;
  BEGIN
    res := 2; first := AvcB1.UE(); ty := AvcB1.UE() MOD 5; IF ty > 2 THEN ty := (ty - 3) * 2 END; p := AvcB1.UE(); new := cur < 0;
    IF ~AvcB1.bad & (new OR (p < NP) & (pp[p * PF + pS] = aS)) & Activate(p) & (first < mbw * mbh) THEN
      s := aS * SF; rfc := AvcB1.refIdc; isIdr := AvcB1.kind = 5; res := 0;
      fn := AvcB1.Bits(sp[s + sFN]);
      IF sp[s + sFMO] = 0 THEN IF AvcB1.Bit() THEN why := 1; res := 2 ELSIF sp[s + sAFF] = 1 THEN why := 1; res := 2 END END;
      IF isIdr THEN idrPic := AvcB1.UE() END;
      pocL := 0; pocD := 0; pocD1 := 0;
      IF sp[s + sPT] = 0 THEN pocL := AvcB1.Bits(sp[s + sPL]); IF pp[p * PF + pPO] = 1 THEN pocD := AvcB1.SE() END
      ELSIF (sp[s + sPT] = 1) & (sp[s + sDZ] = 0) THEN pocD := AvcB1.SE(); IF pp[p * PF + pPO] = 1 THEN pocD1 := AvcB1.SE() END
      END;
      IF (pp[p * PF + pRd] = 1) & (AvcB1.UE() > 0) THEN res := 2 END;
      IF (res = 0) & new THEN
        v := PocOf(isIdr);
        IF fast & (rfc = 0) & ~isIdr THEN res := 1; prevFN := fn ELSE Fresh; poc[cur] := v END
      END
    END;
    IF res = 0 THEN
      spatial := 0; IF ty = 1 THEN spatial := AvcB1.Bits(1) END;
      nr[0] := pp[p * PF + pL0]; nr[1] := pp[p * PF + pL1];
      IF ty < 2 THEN IF AvcB1.Bit() THEN nr[0] := Min(AvcB1.UE() + 1, 32); IF ty = 1 THEN nr[1] := Min(AvcB1.UE() + 1, 32) END END END;
      RefLists; wmode := 0; lgY := 0; lgC := 0;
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
      cab := pp[p * PF + pCab] = 1; set := 0; IF cab & (ty < 2) THEN set := AvcB1.UE() + 1; IF set > 3 THEN AvcB1.Fail; set := 1 END END;
      qp := Near(pp[p * PF + pQP] + AvcB1.SE(), 0, 51);
      dis := 0; dbA := 0; dbB := 0;
      IF pp[p * PF + pDF] = 1 THEN dis := AvcB1.UE(); IF dis # 1 THEN dbA := Near(AvcB1.SE(), -6, 6) * 2; dbB := Near(AvcB1.SE(), -6, 6) * 2 END END;
      IF AvcB1.bad OR (sNo >= MAXMB - 2) THEN res := 2
      ELSE
        INC(sNo); soff[sNo] := dis; sA[sNo] := dbA; sB[sNo] := dbB;
        IF cab THEN AvcB1.Begin(set, qp); AvcB1.Start END;
        Squares(first); IF AvcB1.bad THEN INC(errors) END
      END
    END
    RETURN res
  END Slice;

  PROCEDURE Missing;   (* squares that did not come: from the picture before *)
    VAR k, a, i, st: INTEGER;
  BEGIN
    IF done < mbw * mbh THEN
      INC(errors); st := W DIV 2;
      FOR k := 0 TO mbw * mbh - 1 DO
        IF slc[k] < 0 THEN
          Go(k); slc[k] := -1; NoMotion; tp[k] := CHR(INTER);
          IF (last >= 0) & (last # cur) THEN
            a := my * 16 * W + mx * 16; AvcP1.Same(last * fs + a, cur * fs + a, W, 16, 16);
            FOR i := 0 TO 1 DO a := W * H + i * st * (H DIV 2) + my * 8 * st + mx * 8; AvcP1.Same(last * fs + a, cur * fs + a, st, 8, 8) END
          END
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
        AvcB1.Load(b, at, l);
        IF (AvcB1.kind = 1) OR (AvcB1.kind = 5) THEN r := Slice(); IF r = 1 THEN out := -2; go := FALSE ELSIF r = 2 THEN INC(errors) END
        ELSIF (AvcB1.kind = 7) & (cur < 0) THEN SeqSet ELSIF (AvcB1.kind = 8) & (cur < 0) THEN PicSet
        END
      END;
      at := at + l
    END;
    IF cur >= 0 THEN Missing; IF ~softOff THEN Soften END; Mark(isIdr); out := cur; last := cur; cur := -1 END
    RETURN out
  END Decode;

  PROCEDURE SetFast*(on: BOOLEAN); BEGIN fast := on END SetFast;
  PROCEDURE Hold*(f: INTEGER); BEGIN IF (f >= 0) & (f < MAXF) THEN hold[f] := 1 END END Hold;
  PROCEDURE Drop*(f: INTEGER); BEGIN IF (f >= 0) & (f < MAXF) THEN hold[f] := 0 END END Drop;
  PROCEDURE Place*(f: INTEGER): INTEGER; BEGIN RETURN f * fs END Place;   (* where its points begin in AvcP1.Y *)

  (* ---------- the tables, once ---------- *)

  PROCEDURE Two(VAR a: ARRAY OF INTEGER; s: ARRAY OF CHAR; from, count: INTEGER);
    VAR i: INTEGER;
  BEGIN FOR i := 0 TO count - 1 DO a[from + i] := (ORD(s[i * 2]) - 48) * 10 + ORD(s[i * 2 + 1]) - 48 END
  END Two;

  PROCEDURE Tables;
    VAR i, k: INTEGER; t: ARRAY 64 OF INTEGER; s: ARRAY 170 OF CHAR;
  BEGIN
    Two(zz4, "00010408050203060912131007111415", 0, 16);
    Two(zz8, "00010816090203101724322518110405121926334048413427201306071421283542495657504336292215233037445158595245383139465360615447556263", 0, 64);
    Two(cbI, "473115002327293007111314394345461603051012192126283537424401020408171820240609222532333436403841", 0, 48);
    Two(cbP, "001601020408320305101215470711131406093135374244333436403943454617182024192126282327293022253841", 0, 48);
    Two(beT, "00000000000000000000000000000000020202030303030404040606070708080909101011111212131314141515161617171818", 0, 52);
    Two(tcT, "000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000001000001000001000001000101000101010101", 0, 72);
    Two(tcT, "010101010101010101010102010102010102010102010203010203020203020204020304020304030305030406030406040507040508040609050710060811060813071014081116091218101320111523131725", 72, 84);
    s := "000000000000000000000000000000000000000000000000004004005006007008009010012013015017020022025028032036040045050056063071080090101113127144162182203226255255";
    FOR i := 0 TO 51 DO alT[i] := (ORD(s[i * 3]) - 48) * 100 + (ORD(s[i * 3 + 1]) - 48) * 10 + ORD(s[i * 3 + 2]) - 48 END;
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
  aS := -1; aP := -1; mbw := 0; mbh := 0; why := 0; uids := 0; nf := 0; fs := 0; lenSize := 4; fast := FALSE; softOff := FALSE; errors := 0; Tables; Forget
END Avc1.
