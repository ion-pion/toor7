MODULE Gz2;  (* GZ 2 (2 Dec 2026, Ozana Solo 24): a page bigger than her room is kept as far as it fits (cut, as before
     when it came unpacked), no longer refused; she stops unpacking there. (CNN's page did not come in Gz 1.)
   GZ 1 (2 Dec 2026, Ozana Solo 23): gzip, unpacked in Oberon (DEFLATE, RFC 1951 and 1952), so that a site
     can send its page packed: often 5 to 8 times fewer bytes over the net. The way of Mark Adler's puff: the codes of
     each block as counts of lengths, read a bit at a time.
     Unpack(src, from, len, dst, out): the gzip (or zlib, or bare DEFLATE) in src[from .. from + len) -> dst[0 .. out).
   Pion & Claude, 2.12.2026 *)

  CONST
    MAXBITS = 15; MAXLCODES = 286; MAXDCODES = 30; FIXLCODES = 288;

  VAR
    inp, inEnd, bitBuf, bitCnt, outN, outMax: INTEGER; bad: BOOLEAN;
    lenCount, distCount: ARRAY MAXBITS + 1 OF INTEGER;
    lenSym: ARRAY FIXLCODES OF INTEGER; distSym: ARRAY MAXDCODES OF INTEGER;
    lens: ARRAY MAXLCODES + MAXDCODES OF INTEGER;
    lBase, lExtra, dBase, dExtra: ARRAY 30 OF INTEGER;
    order: ARRAY 19 OF INTEGER;
    why*: ARRAY 60 OF CHAR;
    cut*: BOOLEAN;   (* the last page was bigger than the room: kept as far as it fits *)

  PROCEDURE Fail(s: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN
    IF ~bad THEN i := 0; WHILE (i < LEN(why) - 1) & (i < LEN(s)) & (s[i] # 0X) DO why[i] := s[i]; INC(i) END; why[i] := 0X END;
    bad := TRUE
  END Fail;

  PROCEDURE Bits(VAR src: ARRAY OF CHAR; need: INTEGER): INTEGER;   (* the next need bits, the first one lowest *)
    VAR v: INTEGER;
  BEGIN
    v := bitBuf;
    WHILE bitCnt < need DO
      IF inp >= inEnd THEN Fail("the packed page ends too soon"); bitCnt := need
      ELSE v := v + (ORD(src[inp]) MOD 256) * LSL(1, bitCnt); INC(inp); bitCnt := bitCnt + 8
      END
    END;
    bitBuf := ASR(v, need); bitCnt := bitCnt - need
    RETURN v MOD LSL(1, need)
  END Bits;

  PROCEDURE Build(VAR count: ARRAY OF INTEGER; VAR sym: ARRAY OF INTEGER; VAR length: ARRAY OF INTEGER; from, n: INTEGER): INTEGER;
    (* the code of the lengths length[from .. from + n) as counts and symbols; 0: complete, > 0: incomplete, < 0: too many *)
    VAR len, s, left: INTEGER; offs: ARRAY MAXBITS + 1 OF INTEGER;
  BEGIN
    FOR len := 0 TO MAXBITS DO count[len] := 0 END;
    FOR s := 0 TO n - 1 DO INC(count[length[from + s]]) END;
    left := 1;
    IF count[0] # n THEN
      len := 1;
      WHILE (len <= MAXBITS) & (left >= 0) DO left := left * 2 - count[len]; INC(len) END
    ELSE left := 0
    END;
    IF left >= 0 THEN
      offs[1] := 0; FOR len := 1 TO MAXBITS - 1 DO offs[len + 1] := offs[len] + count[len] END;
      FOR s := 0 TO n - 1 DO IF length[from + s] # 0 THEN sym[offs[length[from + s]]] := s; INC(offs[length[from + s]]) END END
    END
    RETURN left
  END Build;

  PROCEDURE Decode(VAR src: ARRAY OF CHAR; VAR count: ARRAY OF INTEGER; VAR sym: ARRAY OF INTEGER): INTEGER;   (* one symbol *)
    VAR code, first, index, len, c, r: INTEGER;
  BEGIN
    code := 0; first := 0; index := 0; len := 1; r := -1;
    WHILE (r < 0) & (len <= MAXBITS) & ~bad DO
      code := code + Bits(src, 1); c := count[len];
      IF code - c < first THEN r := sym[index + (code - first)]
      ELSE index := index + c; first := (first + c) * 2; code := code * 2; INC(len)
      END
    END;
    IF r < 0 THEN Fail("a code that is not there"); r := 256 END
    RETURN r
  END Decode;

  PROCEDURE Put(VAR dst: ARRAY OF CHAR; c: INTEGER);
  BEGIN IF outN < outMax THEN dst[outN] := CHR(c) END; INC(outN)
  END Put;

  PROCEDURE Codes(VAR src, dst: ARRAY OF CHAR);   (* the data of a block, with the codes made *)
    VAR s, len, d, dist, k: INTEGER;
  BEGIN
    s := 0;
    WHILE (s # 256) & ~bad & (outN < outMax) DO
      s := Decode(src, lenCount, lenSym);
      IF s < 256 THEN Put(dst, s)
      ELSIF s > 256 THEN
        s := s - 257;
        IF s >= 29 THEN Fail("a length that is not there")
        ELSE
          len := lBase[s] + Bits(src, lExtra[s]);
          d := Decode(src, distCount, distSym);
          IF d >= 30 THEN Fail("a distance that is not there")
          ELSE
            dist := dBase[d] + Bits(src, dExtra[d]);
            IF dist > outN THEN Fail("a distance too far back")
            ELSE
              FOR k := 1 TO len DO
                IF outN - dist < outMax THEN Put(dst, ORD(dst[outN - dist]) MOD 256) ELSE INC(outN) END
              END
            END
          END
        END
      END
    END
  END Codes;

  PROCEDURE Fixed(VAR src, dst: ARRAY OF CHAR);
    VAR s, r: INTEGER;
  BEGIN
    FOR s := 0 TO 143 DO lens[s] := 8 END; FOR s := 144 TO 255 DO lens[s] := 9 END;
    FOR s := 256 TO 279 DO lens[s] := 7 END; FOR s := 280 TO FIXLCODES - 1 DO lens[s] := 8 END;
    r := Build(lenCount, lenSym, lens, 0, FIXLCODES);
    FOR s := 0 TO MAXDCODES - 1 DO lens[s] := 5 END;
    r := Build(distCount, distSym, lens, 0, MAXDCODES);
    Codes(src, dst)
  END Fixed;

  PROCEDURE Dynamic(VAR src, dst: ARRAY OF CHAR);
    VAR nlen, ndist, ncode, index, sym, len, rep, r: INTEGER;
  BEGIN
    nlen := Bits(src, 5) + 257; ndist := Bits(src, 5) + 1; ncode := Bits(src, 4) + 4;
    IF (nlen > MAXLCODES) OR (ndist > MAXDCODES) THEN Fail("too many codes")
    ELSE
      FOR index := 0 TO 18 DO lens[order[index]] := 0 END;
      FOR index := 0 TO ncode - 1 DO lens[order[index]] := Bits(src, 3) END;
      r := Build(lenCount, lenSym, lens, 0, 19);
      IF r # 0 THEN Fail("the code of the lengths is not whole") END;
      index := 0;
      WHILE (index < nlen + ndist) & ~bad DO
        sym := Decode(src, lenCount, lenSym);
        IF sym < 16 THEN lens[index] := sym; INC(index)
        ELSE
          len := 0;
          IF sym = 16 THEN IF index = 0 THEN Fail("a repeat with nothing before") ELSE len := lens[index - 1] END; rep := 3 + Bits(src, 2)
          ELSIF sym = 17 THEN rep := 3 + Bits(src, 3)
          ELSE rep := 11 + Bits(src, 7)
          END;
          IF index + rep > nlen + ndist THEN Fail("too many lengths")
          ELSE WHILE rep > 0 DO lens[index] := len; INC(index); DEC(rep) END
          END
        END
      END;
      IF ~bad & (lens[256] = 0) THEN Fail("no end of block") END;
      IF ~bad THEN
        r := Build(lenCount, lenSym, lens, 0, nlen);
        IF (r < 0) OR (r > 0) & (nlen - lenCount[0] # 1) THEN Fail("an unfit code of lengths") END;
        r := Build(distCount, distSym, lens, nlen, ndist);
        IF (r < 0) OR (r > 0) & (ndist - distCount[0] # 1) THEN Fail("an unfit code of distances") END;
        IF ~bad THEN Codes(src, dst) END
      END
    END
  END Dynamic;

  PROCEDURE Stored(VAR src, dst: ARRAY OF CHAR);
    VAR len, nlen: INTEGER;
  BEGIN
    bitBuf := 0; bitCnt := 0;
    IF inp + 4 > inEnd THEN Fail("the packed page ends too soon")
    ELSE
      len := ORD(src[inp]) MOD 256 + (ORD(src[inp + 1]) MOD 256) * 256;
      nlen := ORD(src[inp + 2]) MOD 256 + (ORD(src[inp + 3]) MOD 256) * 256; inp := inp + 4;
      IF len + nlen # 65535 THEN Fail("a stored block that is not right")
      ELSIF inp + len > inEnd THEN Fail("the packed page ends too soon")
      ELSE WHILE len > 0 DO Put(dst, ORD(src[inp]) MOD 256); INC(inp); DEC(len) END
      END
    END
  END Stored;

  PROCEDURE Inflate(VAR src, dst: ARRAY OF CHAR);   (* DEFLATE blocks from inp *)
    VAR last, type: INTEGER;
  BEGIN
    bitBuf := 0; bitCnt := 0; last := 0;
    WHILE (last = 0) & ~bad & (outN < outMax) DO
      last := Bits(src, 1); type := Bits(src, 2);
      IF type = 0 THEN Stored(src, dst)
      ELSIF type = 1 THEN Fixed(src, dst)
      ELSIF type = 2 THEN Dynamic(src, dst)
      ELSE Fail("a block of a kind that is not there")
      END
    END
  END Inflate;

  PROCEDURE Unpack*(VAR src: ARRAY OF CHAR; from, len: INTEGER; VAR dst: ARRAY OF CHAR; VAR out: INTEGER): BOOLEAN;
    VAR flg, k, b0, b1: INTEGER;
  BEGIN
    bad := FALSE; cut := FALSE; why[0] := 0X; inp := from; inEnd := from + len; outN := 0; outMax := LEN(dst);
    b0 := ORD(src[from]) MOD 256; b1 := ORD(src[from + 1]) MOD 256;
    IF (len >= 18) & (b0 = 31) & (b1 = 139) THEN   (* gzip: its head *)
      IF ORD(src[from + 2]) MOD 256 # 8 THEN Fail("not DEFLATE inside gzip")
      ELSE
        flg := ORD(src[from + 3]) MOD 256; inp := from + 10;
        IF (flg DIV 4) MOD 2 = 1 THEN k := ORD(src[inp]) MOD 256 + (ORD(src[inp + 1]) MOD 256) * 256; inp := inp + 2 + k END;   (* extra *)
        IF (flg DIV 8) MOD 2 = 1 THEN WHILE (inp < inEnd) & (src[inp] # 0X) DO INC(inp) END; INC(inp) END;   (* name *)
        IF (flg DIV 16) MOD 2 = 1 THEN WHILE (inp < inEnd) & (src[inp] # 0X) DO INC(inp) END; INC(inp) END;   (* comment *)
        IF (flg DIV 2) MOD 2 = 1 THEN inp := inp + 2 END;   (* crc of the head *)
        Inflate(src, dst)
      END
    ELSIF (len >= 2) & (b0 MOD 16 = 8) & ((b0 * 256 + b1) MOD 31 = 0) THEN inp := from + 2; Inflate(src, dst)   (* zlib *)
    ELSE Inflate(src, dst)   (* bare DEFLATE *)
    END;
    IF outN >= outMax THEN cut := TRUE; outN := outMax; bad := FALSE END;
    out := outN
    RETURN ~bad
  END Unpack;

  PROCEDURE Table(VAR t: ARRAY OF INTEGER; a0, a1, a2, a3, a4, a5, a6, a7, a8, a9: INTEGER; at: INTEGER);
  BEGIN t[at] := a0; t[at + 1] := a1; t[at + 2] := a2; t[at + 3] := a3; t[at + 4] := a4; t[at + 5] := a5; t[at + 6] := a6; t[at + 7] := a7; t[at + 8] := a8; t[at + 9] := a9
  END Table;

BEGIN
  Table(lBase, 3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 0); Table(lBase, 15, 17, 19, 23, 27, 31, 35, 43, 51, 59, 10);
  Table(lBase, 67, 83, 99, 115, 131, 163, 195, 227, 258, 0, 20);
  Table(lExtra, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 0); Table(lExtra, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 10);
  Table(lExtra, 4, 4, 4, 4, 5, 5, 5, 5, 0, 0, 20);
  Table(dBase, 1, 2, 3, 4, 5, 7, 9, 13, 17, 25, 0); Table(dBase, 33, 49, 65, 97, 129, 193, 257, 385, 513, 769, 10);
  Table(dBase, 1025, 1537, 2049, 3073, 4097, 6145, 8193, 12289, 16385, 24577, 20);
  Table(dExtra, 0, 0, 0, 0, 1, 1, 2, 2, 3, 3, 0); Table(dExtra, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 10);
  Table(dExtra, 9, 9, 10, 10, 11, 11, 12, 12, 13, 13, 20);
  order[0] := 16; order[1] := 17; order[2] := 18; order[3] := 0; order[4] := 8; order[5] := 7; order[6] := 9; order[7] := 6;
  order[8] := 10; order[9] := 5; order[10] := 11; order[11] := 4; order[12] := 12; order[13] := 3; order[14] := 13;
  order[15] := 2; order[16] := 14; order[17] := 1; order[18] := 15;
  why[0] := 0X
END Gz2.
