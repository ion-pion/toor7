MODULE Box1;  (* BOX 1 (25 Dec 2026, Toor7-100): the boxes of an MP4 / M4V / MOV / M4A film (ISO/IEC 14496-12): where every picture and every piece of sound is,
     and when it is seen or heard. Films whose list is at the beginning, at the end, or cut in fragments (moof). The bytes come through Reel1.
       Begin; Step in every frame until state = Ready; More(t, i) when the player comes near the end of what is known (fragments).
     Times are in tenths of a millisecond.  Pion & Claude, 25.12.2026 *)

  IMPORT Reel1;

  CONST
    NS* = 500000;                    (* samples of a track *)
    MB = 16777216;                   (* the biggest list *)
    NF = 20000;                      (* fragments in the index *)
    Reading* = 0; Ready* = 1; Failed* = 2;
    None* = 0; Avc* = 1; Aac* = 2; Mp3* = 3; Other* = 9;

  VAR
    state*: INTEGER; why*: ARRAY 100 OF CHAR;
    n*: ARRAY 2 OF INTEGER;                          (* 0 the pictures, 1 the sound: how many samples are known *)
    off*, siz*, dts*: ARRAY 2 * NS OF INTEGER;       (* where, how big, when it is decoded *)
    cto*: ARRAY NS OF INTEGER; key*: ARRAY NS OF BOOLEAN;   (* the pictures: seen how much later; can one begin here? *)
    codec*: ARRAY 2 OF INTEGER; name*: ARRAY 2 OF ARRAY 8 OF CHAR;
    cfg*: ARRAY 8192 OF CHAR; cfgAt*, cfgN*: ARRAY 2 OF INTEGER;   (* avcC; the AudioSpecificConfig, at 4096 *)
    dur*: INTEGER; all*: BOOLEAN; frag*: BOOLEAN;    (* the whole list is known; the film is cut in fragments *)
    w*, h*, turn*: INTEGER; parW*, parH*: INTEGER;   (* its size; turned by 90, 180, 270 degrees to the right; the shape of a point (0: not said) *)
    scale, shift: ARRAY 2 OF REAL; id: ARRAY 2 OF INTEGER; clock: ARRAY 2 OF REAL;   (* time units a second; what the edit list takes away *)
    dDur, dSize, dFlags: ARRAY 2 OF INTEGER;         (* trex *)
    mv: REAL; mvDur: REAL;
    pos: INTEGER; m: ARRAY MB OF CHAR; mn: INTEGER; moov, grow: BOOLEAN;
    nf: INTEGER; fAt, fT: ARRAY NF OF INTEGER;       (* where the fragments are, when they begin: from an index (sidx) of the whole film, or those met until now ("loose") *)
    loose, dated, hunting: BOOLEAN;                  (* loose: no such index (the films of PeerTube); dated: each fragment says its time; hunting: we look for one *)
    fLo: ARRAY NF OF INTEGER; loEnd: INTEGER;        (* loose: from here to this fragment (to the end of the film) none begins *)
    ht, hp, hFrom, hEnd, tries, first0, before: INTEGER;   (* the time wanted; where we look, from where, up to where; how many times we looked; where the first fragment is; the one just read *)
    told*: INTEGER;                                  (* how long the film is, if somebody else knows it (Movie1.Told); 0 *)
    (* the track being read *)
    tHand, tCodec, tId, tCfg, tCfgN: INTEGER; tScale, tDur, tEmpty, tStart: REAL; tName: ARRAY 8 OF CHAR; tTurn, tW, tH, tPw, tPh: INTEGER;
    pStts, nStts, pCtts, nCtts, pStss, nStss, pStsz, nStsz, fix, pStsc, nStsc, pStco, nStco: INTEGER; co64, v1: BOOLEAN;

  PROCEDURE Say(s: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN state := Failed; i := 0; WHILE (i < LEN(s)) & (i < 99) & (s[i] # 0X) DO why[i] := s[i]; INC(i) END; why[i] := 0X
  END Say;

  PROCEDURE U1(a: INTEGER): INTEGER; BEGIN IF (a < 0) OR (a >= mn) THEN a := 0 ELSE a := ORD(m[a]) END RETURN a END U1;
  PROCEDURE U2(a: INTEGER): INTEGER; BEGIN RETURN U1(a) * 256 + U1(a + 1) END U2;
  PROCEDURE U4(a: INTEGER): INTEGER; BEGIN RETURN LSL(U1(a), 24) + U1(a + 1) * 65536 + U1(a + 2) * 256 + U1(a + 3) END U4;   (* may come out below 0 *)
  PROCEDURE R4(a: INTEGER): REAL;
    VAR r: REAL;
  BEGIN r := FLT(U2(a)) * 65536.0 + FLT(U2(a + 2)) RETURN r END R4;
  PROCEDURE R8(a: INTEGER): REAL; BEGIN RETURN R4(a) * 4294967296.0 + R4(a + 4) END R8;
  PROCEDURE Count(a, one, end: INTEGER): INTEGER;   (* how many entries of "one" bytes, not more than fit *)
    VAR v, max: INTEGER;
  BEGIN v := U4(a); max := (end - a - 4) DIV one; IF (v < 0) OR (v > max) THEN v := max END; IF v < 0 THEN v := 0 END
    RETURN v
  END Count;

  PROCEDURE Is(a: INTEGER; s: ARRAY OF CHAR): BOOLEAN;
  BEGIN RETURN (U1(a) = ORD(s[0])) & (U1(a + 1) = ORD(s[1])) & (U1(a + 2) = ORD(s[2])) & (U1(a + 3) = ORD(s[3]))
  END Is;

  PROCEDURE Ticks(t: REAL): INTEGER;   (* seconds -> tenths of a millisecond *)
  BEGIN t := t * 10000.0 + 0.5; IF t > 2.0E9 THEN t := 2.0E9 ELSIF t < -2.0E9 THEN t := -2.0E9 END
    RETURN FLOOR(t)
  END Ticks;

  PROCEDURE Next(a, end: INTEGER): INTEGER;   (* the end of the box at a; its inside begins at a + 8 (sizes of 64 bits do not come inside a list) *)
    VAR s: INTEGER;
  BEGIN s := U4(a); IF s = 0 THEN s := end - a END; IF (s < 8) OR (s > end - a) THEN s := end - a END
    RETURN a + s
  END Next;

  PROCEDURE Esds(a, end: INTEGER);   (* the description of the sound *)
    VAR t, l, c: INTEGER; go: BOOLEAN;
  BEGIN
    go := TRUE;
    WHILE go & (a < end) DO
      t := U1(a); INC(a); l := 0; REPEAT c := U1(a); INC(a); l := l * 128 + c MOD 128 UNTIL (c < 128) OR (a >= end) OR (l > 100000);
      IF t = 3 THEN c := U1(a + 2); a := a + 3; IF ODD(c DIV 128) THEN a := a + 2 END; IF ODD(c DIV 64) THEN a := a + 1 + U1(a) END; IF ODD(c DIV 32) THEN a := a + 2 END
      ELSIF t = 4 THEN
        c := U1(a); IF (c = 40H) OR (c = 66H) OR (c = 67H) OR (c = 68H) THEN tCodec := Aac ELSIF (c = 69H) OR (c = 6BH) THEN tCodec := Mp3 ELSE tCodec := Other END; a := a + 13
      ELSIF t = 5 THEN tCfg := a; tCfgN := l; go := FALSE
      ELSE a := a + l
      END
    END
  END Esds;

  PROCEDURE Stsd(a, end: INTEGER);
    VAR e, x, v, i: INTEGER;
  BEGIN
    IF U4(a + 4) > 0 THEN
      a := a + 8; e := Next(a, end); FOR i := 0 TO 3 DO tName[i] := CHR(U1(a + 4 + i)); IF (tName[i] < " ") OR (tName[i] > "~") THEN tName[i] := " " END END; tName[4] := 0X;
      IF tHand = 0 THEN
        tCodec := Other; tW := U2(a + 32); tH := U2(a + 34); x := a + 86;
        IF Is(a + 4, "avc1") OR Is(a + 4, "avc3") THEN
          WHILE x + 8 <= e DO v := Next(x, e); IF Is(x + 4, "avcC") THEN tCodec := Avc; tCfg := x + 8; tCfgN := v - x - 8 ELSIF Is(x + 4, "pasp") THEN tPw := U4(x + 8); tPh := U4(x + 12) END; x := v END
        END
      ELSIF tHand = 1 THEN
        tCodec := Other; v := U2(a + 16); x := a + 36; IF v = 1 THEN x := x + 16 ELSIF v = 2 THEN x := x + 36 END;
        IF Is(a + 4, "mp4a") THEN
          WHILE x + 8 <= e DO
            v := Next(x, e);
            IF Is(x + 4, "esds") THEN Esds(x + 12, v) ELSIF Is(x + 4, "wave") THEN v := x + 8 END;   (* of QuickTime: the boxes are inside *)
            x := v
          END
        ELSIF Is(a + 4, ".mp3") THEN tCodec := Mp3
        END
      END
    END
  END Stsd;

  PROCEDURE Track(a, end: INTEGER);   (* the boxes of a trak, whatever their depth *)
    VAR e, b, v, k: INTEGER;
  BEGIN
    WHILE a + 8 <= end DO
      e := Next(a, end); b := a + 8; v := U1(b);
      IF Is(a + 4, "mdia") OR Is(a + 4, "minf") OR Is(a + 4, "stbl") OR Is(a + 4, "edts") THEN e := b   (* go inside *)
      ELSIF Is(a + 4, "tkhd") THEN
        IF v = 1 THEN k := b + 20; v := b + 36 ELSE k := b + 12; v := b + 24 END; tId := U4(k); v := v + 16;   (* the matrix *)
        IF (U4(v) = 0) & (U4(v + 4) = 65536) THEN tTurn := 90 ELSIF (U4(v) = -65536) THEN tTurn := 180 ELSIF (U4(v) = 0) & (U4(v + 4) = -65536) THEN tTurn := 270 ELSE tTurn := 0 END
      ELSIF Is(a + 4, "mdhd") THEN IF v = 1 THEN tScale := R4(b + 20); tDur := R8(b + 24) ELSE tScale := R4(b + 12); tDur := R4(b + 16) END; IF tScale < 1.0 THEN tScale := 1.0 END
      ELSIF Is(a + 4, "hdlr") & (tHand < 0) THEN IF Is(b + 8, "vide") THEN tHand := 0 ELSIF Is(b + 8, "soun") THEN tHand := 1 ELSE tHand := 2 END
      ELSIF Is(a + 4, "elst") THEN
        v := U1(b); k := Count(b + 4, 12, e); b := b + 8;
        IF k > 0 THEN
          IF v = 1 THEN IF (U4(b + 8) = -1) & (U4(b + 12) = -1) THEN tEmpty := R8(b) / mv; b := b + 20; DEC(k) END; IF k > 0 THEN tStart := R8(b + 8) END
          ELSE IF U4(b + 4) = -1 THEN tEmpty := R4(b) / mv; b := b + 12; DEC(k) END; IF k > 0 THEN tStart := R4(b + 4) END
          END
        END
      ELSIF Is(a + 4, "stsd") THEN Stsd(b, e)
      ELSIF Is(a + 4, "stts") THEN pStts := b + 8; nStts := Count(b + 4, 8, e)
      ELSIF Is(a + 4, "ctts") THEN pCtts := b + 8; nCtts := Count(b + 4, 8, e)
      ELSIF Is(a + 4, "stss") THEN pStss := b + 8; nStss := Count(b + 4, 4, e)
      ELSIF Is(a + 4, "stsz") THEN fix := U4(b + 4); pStsz := b + 12; IF fix > 0 THEN nStsz := U4(b + 8) ELSE nStsz := Count(b + 8, 4, e) END; v1 := FALSE
      ELSIF Is(a + 4, "stz2") THEN fix := U1(b + 7); v1 := TRUE; pStsz := b + 12; nStsz := U4(b + 8); IF (nStsz < 0) OR (nStsz > (e - b - 12) * 8 DIV (fix + 1) + 1) THEN nStsz := 0 END
      ELSIF Is(a + 4, "stsc") THEN pStsc := b + 8; nStsc := Count(b + 4, 12, e)
      ELSIF Is(a + 4, "stco") THEN pStco := b + 8; nStco := Count(b + 4, 4, e); co64 := FALSE
      ELSIF Is(a + 4, "co64") THEN pStco := b + 8; nStco := Count(b + 4, 8, e); co64 := TRUE
      END;
      a := e
    END
  END Track;

  PROCEDURE SizeOf(i: INTEGER): INTEGER;
    VAR s: INTEGER;
  BEGIN
    IF v1 THEN IF fix = 16 THEN s := U2(pStsz + i * 2) ELSIF fix = 8 THEN s := U1(pStsz + i) ELSE s := U1(pStsz + i DIV 2); IF ODD(i) THEN s := s MOD 16 ELSE s := s DIV 16 END END
    ELSIF fix > 0 THEN s := fix ELSE s := U4(pStsz + i * 4)
    END;
    IF (s < 0) OR (s > 100000000) THEN s := 0 END
    RETURN s
  END SizeOf;

  PROCEDURE Fill(t: INTEGER);   (* the samples of the track that was read *)
    VAR i, k, c, per, o, q, left, d, j, base: INTEGER; at: REAL; big: BOOLEAN;
  BEGIN
    base := t * NS; IF nStsz > NS THEN nStsz := NS END; IF nStsz < 0 THEN nStsz := 0 END; big := FALSE;
    (* where: the chunks *)
    i := 0; k := 0; c := 0; per := 1;
    WHILE (c < nStco) & (i < nStsz) DO
      WHILE (k < nStsc) & (U4(pStsc + k * 12) <= c + 1) DO per := U4(pStsc + k * 12 + 4); INC(k) END;
      IF co64 THEN IF U4(pStco + c * 8) # 0 THEN big := TRUE END; o := U4(pStco + c * 8 + 4) ELSE o := U4(pStco + c * 4) END; IF o < 0 THEN big := TRUE; o := 0 END;
      j := 0; WHILE (j < per) & (i < nStsz) DO off[base + i] := o; siz[base + i] := SizeOf(i); o := o + siz[base + i]; IF o < 0 THEN big := TRUE; o := 0 END; INC(i); INC(j) END;
      INC(c)
    END;
    n[t] := i;
    (* when *)
    at := 0.0; q := 0; left := 0; d := 0;
    FOR i := 0 TO n[t] - 1 DO
      WHILE (left <= 0) & (q < nStts) DO left := U4(pStts + q * 8); d := U4(pStts + q * 8 + 4); INC(q) END;
      dts[base + i] := Ticks(at / scale[t] - shift[t]); at := at + FLT(d); DEC(left)
    END;
    clock[t] := at;
    IF t = 0 THEN
      q := 0; left := 0; d := 0;
      FOR i := 0 TO n[0] - 1 DO
        WHILE (left <= 0) & (q < nCtts) DO left := U4(pCtts + q * 8); d := U4(pCtts + q * 8 + 4); INC(q) END;
        IF left <= 0 THEN d := 0 END; cto[i] := Ticks(FLT(d) / scale[0]); key[i] := nStss = 0; DEC(left)
      END;
      FOR i := 0 TO nStss - 1 DO k := U4(pStss + i * 4) - 1; IF (k >= 0) & (k < n[0]) THEN key[k] := TRUE END END
    END;
    IF big THEN Say("THE FILM IS BIGGER THAN 2 GB") END
  END Fill;

  PROCEDURE List(end: INTEGER);   (* the moov in m[0 .. end) *)
    VAR a, e, b, i, t: INTEGER; hasAudio: BOOLEAN;
  BEGIN
    a := 0; hasAudio := FALSE;
    WHILE (a + 8 <= end) & (state = Reading) DO
      e := Next(a, end); b := a + 8;
      IF Is(a + 4, "mvhd") THEN IF U1(b) = 1 THEN mv := R4(b + 20); mvDur := R8(b + 24) ELSE mv := R4(b + 12); mvDur := R4(b + 16) END; IF mv < 1.0 THEN mv := 1.0 END
      ELSIF Is(a + 4, "trak") THEN
        tPw := 0; tPh := 0; tTurn := 0; tHand := -1; tCodec := None; tId := 0; tCfg := 0; tCfgN := 0; tScale := 1000.0; tDur := 0.0; tEmpty := 0.0; tStart := 0.0; tName[0] := 0X; tTurn := 0; tW := 0; tH := 0;
        nStts := 0; nCtts := 0; nStss := 0; nStsz := 0; fix := 0; nStsc := 0; nStco := 0; v1 := FALSE; co64 := FALSE; pStts := 0; pCtts := 0; pStss := 0; pStsz := 0; pStsc := 0; pStco := 0;
        Track(b, e); t := tHand;
        IF ((t = 0) OR (t = 1)) & ((codec[t] = None) OR (codec[t] = Other) & (tCodec # Other)) & (tCodec # None) THEN
          codec[t] := tCodec; name[t] := tName; id[t] := tId; scale[t] := tScale; shift[t] := tStart / tScale - tEmpty; IF tCfgN > 4096 THEN tCfgN := 4096 END; cfgN[t] := tCfgN;
          FOR i := 0 TO tCfgN - 1 DO cfg[cfgAt[t] + i] := CHR(U1(tCfg + i)) END; IF t = 0 THEN w := tW; h := tH; turn := tTurn; parW := tPw; parH := tPh; IF (parW < 1) OR (parH < 1) OR (parW > 65535) OR (parH > 65535) THEN parW := 0; parH := 0 END END;
          IF Ticks(tDur / tScale) > dur THEN dur := Ticks(tDur / tScale) END;
          Fill(t)
        END
      ELSIF Is(a + 4, "mvex") THEN frag := TRUE; e := b
      ELSIF Is(a + 4, "mehd") THEN IF U1(b) = 1 THEN mvDur := R8(b + 4) ELSE mvDur := R4(b + 4) END
      ELSIF Is(a + 4, "trex") THEN
        FOR t := 0 TO 1 DO IF (codec[t] # None) & (id[t] = U4(b + 4)) THEN dDur[t] := U4(b + 12); dSize[t] := U4(b + 16); dFlags[t] := U4(b + 20) END END
      END;
      a := e
    END;
    IF frag & (Ticks(mvDur / mv) > 0) THEN dur := Ticks(mvDur / mv) END;
    grow := frag & (dur = 0); IF ~frag THEN all := TRUE END
  END List;

  PROCEDURE Fragment(end, base0: INTEGER);   (* the moof in m[0 .. end); base0: where it is in the film *)
    VAR a, e, b, t, fl, at, k, c, i, du, sz, ff, x, o, g: INTEGER; first: BOOLEAN;
  BEGIN
    a := 0; t := -1; at := base0; du := 0; sz := 0; ff := 0; o := base0;
    WHILE a + 8 <= end DO
      e := Next(a, end); b := a + 8; fl := U4(b) MOD 16777216;
      IF Is(a + 4, "traf") THEN e := b; t := -1
      ELSIF Is(a + 4, "tfhd") THEN
        t := -1; FOR k := 0 TO 1 DO IF (codec[k] # None) & (id[k] = U4(b + 4)) THEN t := k END END;
        IF t >= 0 THEN
          x := b + 8; du := dDur[t]; sz := dSize[t]; ff := dFlags[t];
          IF ODD(fl) THEN at := U4(x + 4); x := x + 8 ELSIF ODD(fl DIV 20000H) THEN at := base0 ELSE at := base0 END; o := at;
          IF ODD(fl DIV 2) THEN x := x + 4 END; IF ODD(fl DIV 8) THEN du := U4(x); x := x + 4 END; IF ODD(fl DIV 16) THEN sz := U4(x); x := x + 4 END; IF ODD(fl DIV 32) THEN ff := U4(x) END
        END
      ELSIF Is(a + 4, "tfdt") & (t >= 0) THEN dated := TRUE; IF U1(b) = 1 THEN clock[t] := R8(b + 4) ELSE clock[t] := R4(b + 4) END
      ELSIF Is(a + 4, "trun") & (t >= 0) THEN
        c := U4(b + 4); x := b + 8; IF ODD(fl) THEN o := at + U4(x); x := x + 4 END; first := ODD(fl DIV 4); g := ff; IF first THEN g := U4(x); x := x + 4 END;
        i := 0;
        WHILE (i < c) & (x <= e) & (n[t] < NS) DO
          k := t * NS + n[t]; off[k] := o; dts[k] := Ticks(clock[t] / scale[t] - shift[t]);
          IF ODD(fl DIV 256) THEN clock[t] := clock[t] + R4(x); x := x + 4 ELSE clock[t] := clock[t] + FLT(du) END;
          IF ODD(fl DIV 512) THEN siz[k] := U4(x); x := x + 4 ELSE siz[k] := sz END; IF (siz[k] < 0) OR (siz[k] > 100000000) THEN siz[k] := 0 END;
          IF ODD(fl DIV 1024) THEN g := U4(x); x := x + 4 ELSIF (i > 0) & first THEN g := ff END;
          IF t = 0 THEN key[n[0]] := ~ODD(ASR(g, 16)); cto[n[0]] := 0; IF ODD(fl DIV 2048) THEN cto[n[0]] := Ticks(FLT(U4(x)) / scale[0]) END END; IF ODD(fl DIV 2048) THEN x := x + 4 END;
          o := o + siz[k]; INC(n[t]); INC(i)
        END
      END;
      a := e
    END
  END Fragment;

  PROCEDURE Index(end, after: INTEGER);   (* sidx: the fragments; "after": where the first one can be *)
    VAR b, c, i, x: INTEGER; s, at: REAL;
  BEGIN
    b := 0; s := R4(b + 8); IF s < 1.0 THEN s := 1.0 END;
    IF U1(b) = 0 THEN at := R4(b + 12); after := after + U4(b + 16); x := b + 20 ELSE at := R8(b + 12); after := after + U4(b + 24); x := b + 28 END;
    c := U2(x + 2); x := x + 4;
    IF (c = 1) & (nf = 0) THEN IF (Reel1.size < 0) OR (FLT(after) + FLT(U4(x) MOD 40000000H) < FLT(Reel1.size) * 0.9) THEN loose := TRUE END END;   (* an index of one fragment only *)
    IF (nf = 0) & ~loose THEN i := 0;
      WHILE (i < c) & (x + 12 <= end) & (nf < NF) & (after > 0) DO
        fAt[nf] := after; fT[nf] := Ticks(at / s); INC(nf); IF U1(x) >= 128 THEN nf := 0; i := c END;   (* an index of indexes: without it *)
        after := after + U4(x) MOD 40000000H; at := at + R4(x + 4); INC(i); x := x + 12
      END;
      IF (nf > 0) & (dur = 0) THEN dur := Ticks(at / s); grow := FALSE END
    END
  END Index;

  PROCEDURE Begin*;
  BEGIN
    state := Reading; why[0] := 0X; n[0] := 0; n[1] := 0; codec[0] := None; codec[1] := None; name[0, 0] := 0X; name[1, 0] := 0X; cfgAt[0] := 0; cfgAt[1] := 4096; cfgN[0] := 0; cfgN[1] := 0;
    dur := 0; all := FALSE; frag := FALSE; grow := FALSE; moov := FALSE; pos := 0; nf := 0; loose := FALSE; dated := FALSE; hunting := FALSE; first0 := 0; before := 0; loEnd := 0; told := 0; mv := 1000.0; mvDur := 0.0; clock[0] := 0.0; clock[1] := 0.0; w := 0; h := 0; turn := 0;
    dDur[0] := 0; dDur[1] := 0; dSize[0] := 0; dSize[1] := 0; dFlags[0] := 0; dFlags[1] := 0; scale[0] := 1000.0; scale[1] := 1000.0; shift[0] := 0.0; shift[1] := 0.0
  END Begin;

  PROCEDURE Tell*(t: INTEGER); BEGIN told := t END Tell;

  PROCEDURE Meet(at, t, lo: INTEGER);   (* a fragment was met at "at", it begins at the time t; none begins from lo to it *)
    VAR i, k: INTEGER;
  BEGIN
    i := nf; WHILE (i > 0) & (fAt[i - 1] > at) DO DEC(i) END;
    IF (nf < NF) & ((i = 0) OR (fAt[i - 1] # at)) THEN
      IF nf = 0 THEN first0 := at END;
      FOR k := nf TO i + 1 BY -1 DO fAt[k] := fAt[k - 1]; fT[k] := fT[k - 1]; fLo[k] := fLo[k - 1] END; fAt[i] := at; fT[i] := t; fLo[i] := lo; INC(nf)
    ELSIF (i > 0) & (lo < fLo[i - 1]) THEN fLo[i - 1] := lo
    END
  END Meet;

  PROCEDURE Last(): INTEGER;   (* the time of the last sample known *)
    VAR t: INTEGER;
  BEGIN t := 0; IF n[0] > 0 THEN t := dts[n[0] - 1] END; IF n[1] > 0 THEN IF dts[NS + n[1] - 1] > t THEN t := dts[NS + n[1] - 1] END END
    RETURN t
  END Last;

  PROCEDURE Long;   (* how long is a film that does not say it? as somebody told, or as its bytes say, until its end is seen *)
    VAR r: REAL; e: INTEGER;
  BEGIN
    IF grow THEN
      e := 0; IF n[0] > 0 THEN e := off[n[0] - 1] + siz[n[0] - 1] END; IF n[1] > 0 THEN IF off[NS + n[1] - 1] + siz[NS + n[1] - 1] > e THEN e := off[NS + n[1] - 1] + siz[NS + n[1] - 1] END END;   (* so far go the bytes known *)
      IF all THEN dur := Last()
      ELSIF told > 0 THEN dur := told
      ELSIF loose & (Reel1.size > 0) & (e > first0 + 1000) THEN
        r := FLT(Last()) * (FLT(Reel1.size) - FLT(first0)) / (FLT(e) - FLT(first0)); IF r < 2.0E9 THEN dur := FLOOR(r) END
      END;
      IF Last() > dur THEN dur := Last() END
    END
  END Long;

  PROCEDURE Walk;   (* one box at the outside, if its bytes are here *)
    VAR s, hd, i, k: INTEGER; t: ARRAY 4 OF CHAR; big: BOOLEAN;
  BEGIN
    IF (Reel1.size >= 0) & (pos + 8 > Reel1.size) THEN
      all := TRUE; IF ~moov THEN Say("THIS IS NOT AN MP4 FILM") END
    ELSIF Reel1.Need(pos, 16) THEN
      s := LSL(Reel1.Get(pos), 24) + Reel1.Get(pos + 1) * 65536 + Reel1.Get(pos + 2) * 256 + Reel1.Get(pos + 3); hd := 8; big := s < 0;
      FOR i := 0 TO 3 DO t[i] := CHR(Reel1.Get(pos + 4 + i)) END;
      IF s = 1 THEN hd := 16; big := (Reel1.Get(pos + 8) + Reel1.Get(pos + 9) + Reel1.Get(pos + 10) + Reel1.Get(pos + 11) > 0) OR (Reel1.Get(pos + 12) > 127);
        s := LSL(Reel1.Get(pos + 12) MOD 128, 24) + Reel1.Get(pos + 13) * 65536 + Reel1.Get(pos + 14) * 256 + Reel1.Get(pos + 15)
      ELSIF s = 0 THEN IF Reel1.size > 0 THEN s := Reel1.size - pos ELSE big := TRUE END
      END;
      IF pos = 0 THEN
        i := Reel1.Get(0);
        IF (i = 1AH) & (Reel1.Get(1) = 45H) THEN Say("THIS IS A WEBM FILM (VP8, VP9): NOT KNOWN YET")
        ELSIF (i = ORD("#")) & (Reel1.Get(1) = ORD("E")) THEN Say("THIS IS ONLY A LIST OF PIECES (HLS): NOT KNOWN YET")
        ELSIF (i = ORD("O")) & (Reel1.Get(1) = ORD("g")) THEN Say("THIS IS AN OGG FILM: NOT KNOWN YET")
        ELSIF (i = ORD("R")) & (Reel1.Get(1) = ORD("I")) THEN Say("THIS IS AN AVI FILM: NOT KNOWN YET")
        ELSIF (i = ORD("<")) OR (i = 10) OR (i = 13) THEN Say("THIS IS A PAGE, NOT A FILM")
        ELSE FOR i := 0 TO 3 DO IF (t[i] < " ") OR (t[i] > "~") THEN Say("THIS IS NOT AN MP4 FILM") END END END
      END;
      IF state = Failed THEN (* said *)
      ELSIF big THEN IF moov THEN all := TRUE ELSE Say("THE FILM IS BIGGER THAN 2 GB") END
      ELSIF s < hd THEN IF moov THEN all := TRUE ELSE Say("THE FILM IS BROKEN") END
      ELSIF (t[0] = "m") & (t[1] = "o") & (t[2] = "o") & ((t[3] = "v") & ~moov OR (t[3] = "f") & moov) OR (t[0] = "s") & (t[1] = "i") & (t[2] = "d") & (t[3] = "x") THEN
        IF s - hd > MB THEN Say("THE LIST OF THE FILM IS TOO BIG")
        ELSIF Reel1.Need(pos, s) THEN
          mn := s - hd; Reel1.Copy(pos + hd, mn, m, 0);
          IF t[0] = "s" THEN Index(mn, pos + s) ELSIF t[3] = "v" THEN moov := TRUE; List(mn)
          ELSE
            IF nf = 0 THEN loose := TRUE END; i := n[0]; k := n[1]; Fragment(mn, pos);
            IF loose THEN IF n[0] > i THEN Meet(pos, dts[i], before); before := pos + 1 ELSIF (codec[0] = None) & (n[1] > k) THEN Meet(pos, dts[NS + k], before); before := pos + 1 END END
          END;
          pos := pos + s
        END
      ELSE pos := pos + s; IF pos < 0 THEN all := TRUE; IF ~moov THEN Say("THE FILM IS BROKEN") END END
      END
    END
  END Walk;

  PROCEDURE Step*;   (* until state # Reading *)
    VAR k, was: INTEGER;
  BEGIN
    k := 0; was := -1;
    WHILE (state = Reading) & (k < 50) & (pos # was) DO
      was := pos; Walk; INC(k);
      IF (state = Reading) & moov THEN
        IF ~frag THEN IF (n[0] + n[1] = 0) THEN Say("THERE IS NOTHING TO PLAY IN IT") ELSE state := Ready END
        ELSIF (n[0] > 0) OR (codec[0] = None) & (n[1] > 0) THEN state := Ready
        ELSIF all THEN Say("THERE IS NOTHING TO PLAY IN IT")
        END
      END
    END;
    IF state = Ready THEN Long END
  END Step;

  (* ---------- a jump in a film without an index: we look at the place where the fragment should be ---------- *)

  PROCEDURE Known(t: INTEGER): INTEGER;   (* the last fragment met that begins at t or before; the first one if there is none *)
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i + 1 < nf) & (fT[i + 1] <= t) DO INC(i) END
    RETURN i
  END Known;

  PROCEDURE Settle(i: INTEGER); BEGIN pos := fAt[i]; before := pos; hunting := FALSE; n[0] := 0; n[1] := 0; all := FALSE END Settle;

  PROCEDURE Guess;   (* where to look next, or: enough, from the best one that is known *)
    VAR i, t1: INTEGER; a0, a1, p: REAL;
  BEGIN
    i := Known(ht); a0 := FLT(fAt[i]); IF i + 1 < nf THEN a1 := FLT(fLo[i + 1]); t1 := fT[i + 1] ELSE a1 := FLT(loEnd); t1 := dur END;
    IF (ht - fT[i] <= 80000) OR (tries >= 12) OR ~dated OR (Reel1.size < 0) OR (a1 - a0 < 3000.0) OR (t1 <= fT[i]) THEN Settle(i)
    ELSE
      p := (FLT(ht - fT[i]) - 30000.0) / FLT(t1 - fT[i]); IF p > 0.98 THEN p := 0.98 END; IF ODD(tries) THEN p := 0.5 END;   (* by the time, then by halves *)
      p := a0 + 64.0 + (a1 - a0 - 1000.0) * p; IF p < a0 + 64.0 THEN p := a0 + 64.0 END;
      hp := FLOOR(p); hFrom := hp; hEnd := FLOOR(a1); hunting := TRUE; INC(tries); Reel1.Fresh
    END
  END Guess;

  PROCEDURE Hunt;   (* reads on from hp until a fragment begins there *)
    VAR k, i, w, s: INTEGER; go: BOOLEAN;
  BEGIN
    k := 0; go := TRUE;
    WHILE hunting & go & (k < 32) DO
      w := 4096; IF w > hEnd - hp THEN w := hEnd - hp END;
      IF w < 32 THEN   (* none begins here *)
        i := Known(ht) + 1; IF i < nf THEN IF hFrom < fLo[i] THEN fLo[i] := hFrom END ELSE loEnd := hFrom END; Guess
      ELSIF Reel1.Need(hp, w) THEN
        mn := w; Reel1.Copy(hp, w, m, 0); i := 0; WHILE (i + 16 <= w) & ~(Is(i + 4, "moof") & Is(i + 12, "mfhd")) DO INC(i) END;
        IF i + 16 > w THEN hp := hp + w - 15; INC(k)
        ELSE
          s := U4(i); hp := hp + i;
          IF (s < 16) OR (s > 2000000) THEN hp := hp + 16
          ELSIF Reel1.Need(hp, s) THEN
            mn := s - 8; Reel1.Copy(hp + 8, mn, m, 0); n[0] := 0; n[1] := 0; Fragment(mn, hp); i := -1;
            IF n[0] > 0 THEN i := dts[0] ELSIF (codec[0] = None) & (n[1] > 0) THEN i := dts[NS] END; n[0] := 0; n[1] := 0;
            IF i < 0 THEN hp := hp + 16 ELSE Meet(hp, i, hFrom); Guess END
          ELSE go := FALSE
          END
        END
      ELSE go := FALSE
      END
    END
  END Hunt;

  PROCEDURE More*;   (* the next fragment, if there is one *)
    VAR was, k, a: INTEGER;
  BEGIN
    IF hunting THEN Hunt END;
    was := -1; k := 0; a := n[0] + n[1];
    WHILE frag & ~hunting & ~all & (state = Ready) & (pos # was) & (k < 20) & (n[0] + n[1] = a) DO was := pos; Walk; INC(k); IF (n[0] >= NS) OR (n[1] >= NS) THEN all := TRUE END END;
    IF state = Failed THEN state := Ready; all := TRUE END;
    IF ~hunting THEN Long END
  END More;

  PROCEDURE Jump*(t: INTEGER): BOOLEAN;   (* fragments with an index: the list begins again at the fragment of time t *)
    VAR i: INTEGER;
  BEGIN
    IF frag & loose & (nf > 0) THEN n[0] := 0; n[1] := 0; all := FALSE; ht := t; tries := 0; IF loEnd = 0 THEN loEnd := Reel1.size END; Guess
    ELSIF frag & (nf > 0) THEN i := 0; WHILE (i + 1 < nf) & (fT[i + 1] <= t) DO INC(i) END; pos := fAt[i]; n[0] := 0; n[1] := 0; all := FALSE;
      FOR t := 0 TO 1 DO clock[t] := (FLT(fT[i]) / 10000.0 + shift[t]) * scale[t] END END
    RETURN frag & (nf > 0)
  END Jump;

BEGIN Begin; state := Failed
END Box1.
