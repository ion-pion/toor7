MODULE XLS; (* OLL v7 - Oberon-07 scanner, after Wirth's ORS *)

  IMPORT XLIO, XLR;

  CONST
    IdLen* = 32; MaxErr = 20; StrMax* = 256;
    (* symbols *)
    null* = 0; times* = 1; rdiv* = 2; div* = 3; mod* = 4; and* = 5;
    plus* = 6; minus* = 7; or* = 8;
    eql* = 9; neq* = 10; lss* = 11; leq* = 12; gtr* = 13; geq* = 14;
    in* = 15; is* = 16; arrow* = 17; period* = 18;
    char* = 20; int* = 21; real* = 22; false* = 23; true* = 24; nil* = 25;
    string* = 26; not* = 27; lparen* = 28; lbrak* = 29; lbrace* = 30;
    ident* = 31;
    if* = 32; while* = 34; repeat* = 35; case* = 36; for* = 37;
    comma* = 40; colon* = 41; becomes* = 42; upto* = 43; rparen* = 44;
    rbrak* = 45; rbrace* = 46; then* = 47; of* = 48; do* = 49;
    to* = 50; by* = 51; semicolon* = 52; end* = 53; bar* = 54;
    else* = 55; elsif* = 56; until* = 57; return* = 58;
    array* = 60; record* = 61; pointer* = 62; const* = 63; type* = 64;
    var* = 65; procedure* = 66; begin* = 67; import* = 68; module* = 69;
    eot* = 70;

  TYPE
    Ident* = ARRAY IdLen OF CHAR;
    Msg* = ARRAY 64 OF CHAR;

  VAR
    ival*: INTEGER;   (* the value of the last integer / character *)
    rv*: XLR.Real;    (* the value of the last real number, exact *)
    id*: Ident;       (* the last identifier *)
    str*: ARRAY StrMax OF CHAR; slen*: INTEGER; (* the last string, without 0X *)
    errcnt*: INTEGER;
    errLine*, errCol*: ARRAY MaxErr OF INTEGER;
    errMsg*: ARRAY MaxErr OF Msg;
    line*, col*: INTEGER;    (* the position of the current symbol *)

    ch: CHAR; cline, ccol: INTEGER; lastErrLine: INTEGER;
    nkw: INTEGER;
    kw: ARRAY 40 OF Ident; kwsym: ARRAY 40 OF INTEGER;

  PROCEDURE Equal*(a, b: ARRAY OF CHAR): BOOLEAN;
    VAR i: INTEGER;
  BEGIN i := 0;
    WHILE (i < LEN(a)) & (i < LEN(b)) & (a[i] = b[i]) & (a[i] # 0X) DO INC(i) END
    RETURN ((i = LEN(a)) OR (a[i] = 0X)) & ((i = LEN(b)) OR (b[i] = 0X))
  END Equal;

  PROCEDURE Copy*(src: ARRAY OF CHAR; VAR dst: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0;
    WHILE (i < LEN(src)) & (i < LEN(dst) - 1) & (src[i] # 0X) DO dst[i] := src[i]; INC(i) END;
    dst[i] := 0X
  END Copy;

  PROCEDURE Mark*(msg: ARRAY OF CHAR);
  BEGIN
    IF (errcnt < MaxErr) & (line # lastErrLine) THEN
      errLine[errcnt] := line; errCol[errcnt] := col;
      Copy(msg, errMsg[errcnt]); INC(errcnt); lastErrLine := line
    END
  END Mark;

  PROCEDURE Next;
  BEGIN
    XLIO.Read(ch);
    IF ch = 0AX THEN INC(cline); ccol := 0 ELSE INC(ccol) END
  END Next;

  PROCEDURE Identifier(VAR sym: INTEGER);
    VAR i, k: INTEGER;
  BEGIN i := 0;
    REPEAT
      IF i < IdLen - 1 THEN id[i] := ch; INC(i) END;
      Next
    UNTIL ~(((ch >= "A") & (ch <= "Z")) OR ((ch >= "a") & (ch <= "z")) OR ((ch >= "0") & (ch <= "9")));
    id[i] := 0X;
    sym := ident; k := 0;
    WHILE (k < nkw) & ~Equal(kw[k], id) DO INC(k) END;
    IF k < nkw THEN sym := kwsym[k] END
  END Identifier;

  PROCEDURE String;
  BEGIN slen := 0; Next;
    WHILE (ch # 22X) & (ch # 0X) & (ch # 0AX) DO
      IF slen < StrMax - 1 THEN str[slen] := ch; INC(slen) END;
      Next
    END;
    str[slen] := 0X;
    IF ch = 22X THEN Next ELSE Mark("unterminated string") END
  END String;

  PROCEDURE Number(VAR sym: INTEGER);
    CONST max = 32;
    VAR i, k, n, e, d, nr: INTEGER; neg, sticky: BOOLEAN;
      dig: ARRAY max OF INTEGER; rd: ARRAY 64 OF CHAR;
  BEGIN n := 0; ival := 0; sym := int;
    REPEAT
      IF n < max THEN
        IF ch <= "9" THEN dig[n] := ORD(ch) - 30H ELSE dig[n] := ORD(ch) - 37H END;
        INC(n)
      ELSE Mark("number too long")
      END;
      Next
    UNTIL ~(((ch >= "0") & (ch <= "9")) OR ((ch >= "A") & (ch <= "F")));
    IF (ch = "H") OR (ch = "X") THEN (* hexadecimal or character *)
      k := 0;
      FOR i := 0 TO n - 1 DO k := k * 16 + dig[i] END;
      ival := k;
      IF ch = "X" THEN sym := char;
        IF k > 255 THEN Mark("invalid character") END
      END;
      Next
    ELSIF ch = "." THEN Next;
      IF ch = "." THEN (* actually "..": an integer followed by upto *)
        ch := 7FX;  (* a signal for Get *)
        k := 0;
        FOR i := 0 TO n - 1 DO
          IF dig[i] > 9 THEN Mark("invalid digit") END;
          k := k * 10 + dig[i]
        END;
        ival := k
      ELSE (* real number: the digits are kept exactly, XLR does the conversion *)
        nr := 0; e := 0; sticky := FALSE;
        FOR i := 0 TO n - 1 DO
          IF dig[i] > 9 THEN Mark("invalid digit") END;
          IF (nr = 0) & (dig[i] = 0) THEN (* the leading zeros do not count *)
          ELSIF nr < 60 THEN rd[nr] := CHR(dig[i] + 30H); INC(nr)
          ELSE INC(e); IF dig[i] # 0 THEN sticky := TRUE END
          END
        END;
        WHILE (ch >= "0") & (ch <= "9") DO
          IF (nr = 0) & (ch = "0") THEN DEC(e)
          ELSIF nr < 60 THEN rd[nr] := ch; INC(nr); DEC(e)
          ELSIF ch # "0" THEN sticky := TRUE
          END;
          Next
        END;
        IF (ch = "E") OR (ch = "D") THEN Next; neg := FALSE; d := 0;
          IF ch = "-" THEN neg := TRUE; Next ELSIF ch = "+" THEN Next END;
          IF (ch >= "0") & (ch <= "9") THEN
            REPEAT IF d < 10000 THEN d := d * 10 + ORD(ch) - 30H END; Next UNTIL (ch < "0") OR (ch > "9")
          ELSE Mark("missing exponent")
          END;
          IF neg THEN e := e - d ELSE e := e + d END
        END;
        XLR.FromDecimal(rd, nr, e, sticky, rv);
        IF XLR.overflow THEN Mark("real number too large") END;
        sym := real
      END
    ELSE (* decimal *)
      k := 0;
      FOR i := 0 TO n - 1 DO
        IF dig[i] > 9 THEN Mark("invalid digit") END;
        k := k * 10 + dig[i]
      END;
      ival := k
    END
  END Number;

  PROCEDURE Comment;
    VAR level: INTEGER;
  BEGIN level := 1; Next;
    WHILE (level > 0) & (ch # 0X) DO
      IF ch = "*" THEN Next;
        IF ch = ")" THEN DEC(level); Next END
      ELSIF ch = "(" THEN Next;
        IF ch = "*" THEN INC(level); Next END
      ELSE Next
      END
    END;
    IF level > 0 THEN Mark("unterminated comment") END
  END Comment;

  PROCEDURE Get*(VAR sym: INTEGER);
  BEGIN
    IF errcnt >= MaxErr THEN sym := eot
    ELSIF ch = 7FX THEN (* left over from "n.." *)
      ch := "."; Next; sym := upto
    ELSE
      sym := null;
      REPEAT
        WHILE (ch # 0X) & (ch <= " ") DO Next END;
        line := cline; col := ccol;
        IF ch = 0X THEN sym := eot
        ELSIF ((ch >= "A") & (ch <= "Z")) OR ((ch >= "a") & (ch <= "z")) THEN Identifier(sym)
        ELSIF (ch >= "0") & (ch <= "9") THEN Number(sym)
        ELSIF ch = 22X THEN String; sym := string
        ELSIF ch = "(" THEN Next;
          IF ch = "*" THEN Comment ELSE sym := lparen END
        ELSIF ch = ")" THEN Next; sym := rparen
        ELSIF ch = "*" THEN Next; sym := times
        ELSIF ch = "+" THEN Next; sym := plus
        ELSIF ch = "-" THEN Next; sym := minus
        ELSIF ch = "/" THEN Next; sym := rdiv
        ELSIF ch = "&" THEN Next; sym := and
        ELSIF ch = "~" THEN Next; sym := not
        ELSIF ch = "=" THEN Next; sym := eql
        ELSIF ch = "#" THEN Next; sym := neq
        ELSIF ch = "<" THEN Next;
          IF ch = "=" THEN Next; sym := leq ELSE sym := lss END
        ELSIF ch = ">" THEN Next;
          IF ch = "=" THEN Next; sym := geq ELSE sym := gtr END
        ELSIF ch = ":" THEN Next;
          IF ch = "=" THEN Next; sym := becomes ELSE sym := colon END
        ELSIF ch = "." THEN Next;
          IF ch = "." THEN Next; sym := upto ELSE sym := period END
        ELSIF ch = "," THEN Next; sym := comma
        ELSIF ch = ";" THEN Next; sym := semicolon
        ELSIF ch = "|" THEN Next; sym := bar
        ELSIF ch = "[" THEN Next; sym := lbrak
        ELSIF ch = "]" THEN Next; sym := rbrak
        ELSIF ch = "{" THEN Next; sym := lbrace
        ELSIF ch = "}" THEN Next; sym := rbrace
        ELSIF ch = "^" THEN Next; sym := arrow
        ELSE Next; sym := null; Mark("unknown character")
        END
      UNTIL sym # null
    END
  END Get;

  PROCEDURE KW(name: ARRAY OF CHAR; sym: INTEGER);
  BEGIN Copy(name, kw[nkw]); kwsym[nkw] := sym; INC(nkw)
  END KW;

  PROCEDURE Init*;
  BEGIN
    errcnt := 0; lastErrLine := -1; cline := 1; ccol := 0; line := 1; col := 0;
    Next
  END Init;

BEGIN nkw := 0;
  KW("IF", if); KW("DO", do); KW("OF", of); KW("OR", or); KW("TO", to);
  KW("IN", in); KW("IS", is); KW("BY", by); KW("END", end); KW("NIL", nil);
  KW("VAR", var); KW("DIV", div); KW("MOD", mod); KW("FOR", for);
  KW("ELSE", else); KW("THEN", then); KW("TRUE", true); KW("TYPE", type);
  KW("CASE", case); KW("ELSIF", elsif); KW("FALSE", false); KW("ARRAY", array);
  KW("BEGIN", begin); KW("CONST", const); KW("UNTIL", until); KW("WHILE", while);
  KW("RECORD", record); KW("REPEAT", repeat); KW("RETURN", return);
  KW("IMPORT", import); KW("MODULE", module); KW("POINTER", pointer);
  KW("PROCEDURE", procedure)
END XLS.
