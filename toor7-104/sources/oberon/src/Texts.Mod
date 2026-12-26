MODULE Texts;  (* TEXTS (23 Dec 2026, Toor7-93): the text as an object of the system, after Project Oberon (N. Wirth, J. Gutknecht): programs, tools, the log
     and what the user writes are all the same thing, a Text. A text is a chain of blocks; a position counts bytes; the signs are UTF-8 (so
     Romanian letters are allowed), a line ends with 0AX. Who shows a text is told about every change (SetNotifier).
     Reader: sign by sign. Scanner: names, numbers, strings - a command reads its parameters with it. Writer: what a command says, Append puts it
     at the end of a text (the log). Every text remembers its last changes (Undo).
     Pion & Claude, 23.12.2026 *)

  IMPORT File, Kern;

  CONST
    B = 1000;                                     (* bytes in a block *)
    replace* = 0; insert* = 1; delete* = 2;       (* what the notifier is told *)
    Inval* = 0; Name* = 1; String* = 2; Int* = 3; Real* = 4; Char* = 6;   (* the classes of a Scanner *)
    LF* = 0AX; TAB = 9X;

  TYPE
    Block = POINTER TO BlockDesc; BlockDesc = RECORD next, prev: Block; n: INTEGER; b: ARRAY B OF CHAR END;
    Change = POINTER TO ChangeDesc;
    Text* = POINTER TO TextDesc;
    TextDesc* = RECORD
      len*: INTEGER; changed*: BOOLEAN;           (* since Open or Store *)
      ring: Block; at: Block; atPos: INTEGER;     (* ring: the empty block that closes the chain; at: the block used last and its position *)
      undo: Change; nundo: INTEGER; keep: BOOLEAN   (* keep: changes are remembered *)
    END;
    ChangeDesc = RECORD next: Change; pos, len: INTEGER; old: Text END;   (* old = NIL: len bytes were put at pos; else old was taken out *)
    Notifier* = PROCEDURE (T: Text; op, beg, end: INTEGER);
    Reader* = RECORD t: Text; b: Block; off: INTEGER; pos*: INTEGER; eot*: BOOLEAN END;   (* pos: of the next byte *)
    Scanner* = RECORD R*: Reader; next*: CHAR; line*, class*: INTEGER; i*: INTEGER; x*: REAL; c*: CHAR; len*: INTEGER; s*: ARRAY 256 OF CHAR; beg*: INTEGER END;
    Writer* = RECORD buf*: Text END;

  VAR notify: Notifier; tmp: ARRAY 4096 OF CHAR;

  PROCEDURE Nobody(T: Text; op, beg, end: INTEGER); BEGIN END Nobody;
  PROCEDURE SetNotifier*(n: Notifier); BEGIN notify := n END SetNotifier;

  PROCEDURE New*(): Text;
    VAR T: Text; b: Block;
  BEGIN NEW(T); NEW(b); b.next := b; b.prev := b; b.n := 0; T.ring := b; T.at := b; T.atPos := 0; T.len := 0; T.keep := TRUE
    RETURN T
  END New;

  PROCEDURE Find(T: Text; pos: INTEGER; VAR b: Block; VAR off: INTEGER);   (* the block with byte pos; at the end: the ring *)
    VAR p: INTEGER;
  BEGIN b := T.at; p := T.atPos;
    IF (b = T.ring) OR (pos < p DIV 2) THEN b := T.ring.next; p := 0 END;
    WHILE (b # T.ring) & (pos >= p + b.n) DO p := p + b.n; b := b.next END;
    WHILE pos < p DO b := b.prev; p := p - b.n END;
    off := pos - p; IF b # T.ring THEN T.at := b; T.atPos := p END
  END Find;

  PROCEDURE Forget(T: Text); BEGIN T.at := T.ring; T.atPos := 0 END Forget;

  PROCEDURE NewAfter(a: Block): Block;
    VAR b: Block;
  BEGIN NEW(b); b.next := a.next; b.prev := a; a.next.prev := b; a.next := b; b.n := 0; RETURN b
  END NewAfter;

  PROCEDURE PutIn(T: Text; pos: INTEGER; VAR s: ARRAY OF CHAR; n: INTEGER);   (* n bytes at pos, n <= B *)
    VAR b, c: Block; off, i: INTEGER;
  BEGIN
    IF n > 0 THEN
      Find(T, pos, b, off);
      IF (off = 0) & (b.prev # T.ring) & (b.prev.n + n <= B) THEN b := b.prev; off := b.n END;   (* at a border: the end of the block before *)
      IF b = T.ring THEN b := NewAfter(T.ring.prev); off := 0 END;
      IF b.n + n > B THEN   (* two blocks of it *)
        c := NewAfter(b); FOR i := off TO b.n - 1 DO c.b[i - off] := b.b[i] END; c.n := b.n - off; b.n := off;
        IF off + n > B THEN b := NewAfter(b); off := 0 END
      END;
      FOR i := b.n - 1 TO off BY -1 DO b.b[i + n] := b.b[i] END;
      FOR i := 0 TO n - 1 DO b.b[off + i] := s[i] END; b.n := b.n + n; T.len := T.len + n; Forget(T)
    END
  END PutIn;

  PROCEDURE TakeOut(T: Text; beg, end: INTEGER);
    VAR b: Block; off, n, i: INTEGER;
  BEGIN
    WHILE beg < end DO
      Find(T, beg, b, off); n := b.n - off; IF n > end - beg THEN n := end - beg END;
      FOR i := off TO b.n - n - 1 DO b.b[i] := b.b[i + n] END; b.n := b.n - n; T.len := T.len - n; end := end - n;
      IF b.n = 0 THEN b.prev.next := b.next; b.next.prev := b.prev END; Forget(T)
    END
  END TakeOut;

  (* ---------- reading ---------- *)

  PROCEDURE OpenReader*(VAR R: Reader; T: Text; pos: INTEGER);
  BEGIN IF pos < 0 THEN pos := 0 ELSIF pos > T.len THEN pos := T.len END; R.t := T; R.pos := pos; R.eot := FALSE; Find(T, pos, R.b, R.off)
  END OpenReader;

  PROCEDURE Read*(VAR R: Reader; VAR ch: CHAR);   (* a byte; at the end 0X and eot *)
  BEGIN
    IF R.b = R.t.ring THEN ch := 0X; R.eot := TRUE
    ELSE ch := R.b.b[R.off]; INC(R.off); INC(R.pos); IF R.off = R.b.n THEN R.b := R.b.next; R.off := 0 END
    END
  END Read;

  PROCEDURE ReadSign*(VAR R: Reader; VAR u: INTEGER);   (* a whole sign (Unicode); at the end 0 and eot *)
    VAR ch: CHAR; n: INTEGER;
  BEGIN Read(R, ch); u := ORD(ch);
    IF u >= 128 THEN
      IF u >= 240 THEN u := u MOD 8; n := 3 ELSIF u >= 224 THEN u := u MOD 16; n := 2 ELSIF u >= 192 THEN u := u MOD 32; n := 1 ELSE n := 0 END;
      WHILE (n > 0) & (R.b # R.t.ring) & (ORD(R.b.b[R.off]) DIV 64 = 2) DO Read(R, ch); u := u * 64 + ORD(ch) MOD 64; DEC(n) END;
      IF n > 0 THEN u := 65533 END
    END
  END ReadSign;

  PROCEDURE At*(T: Text; pos: INTEGER): CHAR;
    VAR b: Block; off: INTEGER; r: CHAR;
  BEGIN r := 0X; IF (pos >= 0) & (pos < T.len) THEN Find(T, pos, b, off); r := b.b[off] END; RETURN r
  END At;

  PROCEDURE Before*(T: Text; pos: INTEGER): INTEGER;   (* where the sign before pos begins *)
  BEGIN IF pos > 0 THEN DEC(pos); WHILE (pos > 0) & (ORD(At(T, pos)) DIV 64 = 2) DO DEC(pos) END END; RETURN pos
  END Before;

  PROCEDURE After*(T: Text; pos: INTEGER): INTEGER;
  BEGIN IF pos < T.len THEN INC(pos); WHILE (pos < T.len) & (ORD(At(T, pos)) DIV 64 = 2) DO INC(pos) END END; RETURN pos
  END After;

  PROCEDURE LineOf*(T: Text; pos: INTEGER): INTEGER;   (* where the line of pos begins *)
    VAR b: Block; off: INTEGER; found: BOOLEAN;
  BEGIN IF pos > T.len THEN pos := T.len END; Find(T, pos, b, off); found := FALSE;
    WHILE ~found & (pos > 0) DO
      IF off = 0 THEN b := b.prev; off := b.n END;
      IF b.b[off - 1] = LF THEN found := TRUE ELSE DEC(off); DEC(pos) END
    END
    RETURN pos
  END LineOf;

  PROCEDURE EndOf*(T: Text; pos: INTEGER): INTEGER;   (* the end of that line: its LF, or the end of the text *)
    VAR R: Reader; ch: CHAR;
  BEGIN OpenReader(R, T, pos); REPEAT pos := R.pos; Read(R, ch) UNTIL R.eot OR (ch = LF); RETURN pos
  END EndOf;

  PROCEDURE LineNo*(T: Text; pos: INTEGER): INTEGER;   (* 1, 2 ... *)
    VAR R: Reader; ch: CHAR; n: INTEGER;
  BEGIN n := 1; OpenReader(R, T, 0); WHILE (R.pos < pos) & ~R.eot DO Read(R, ch); IF ch = LF THEN INC(n) END END; RETURN n
  END LineNo;

  PROCEDURE LinePos*(T: Text; n: INTEGER): INTEGER;   (* where line n begins *)
    VAR R: Reader; ch: CHAR;
  BEGIN OpenReader(R, T, 0); WHILE (n > 1) & ~R.eot DO Read(R, ch); IF ch = LF THEN DEC(n) END END; RETURN R.pos
  END LinePos;

  (* ---------- changing ---------- *)

  PROCEDURE CopyTo(T: Text; beg, end: INTEGER; U: Text; pos: INTEGER);
    VAR R: Reader; n: INTEGER; s: ARRAY B OF CHAR;
  BEGIN OpenReader(R, T, beg);
    WHILE beg < end DO n := 0; WHILE (n < B) & (beg < end) DO Read(R, s[n]); INC(n); INC(beg) END; PutIn(U, pos, s, n); pos := pos + n END
  END CopyTo;

  PROCEDURE Remember(T: Text; pos, len: INTEGER; old: Text);
    VAR c: Change; i: INTEGER;
  BEGIN
    T.changed := TRUE;
    IF T.keep THEN
      c := T.undo;
      IF (c # NIL) & (old = NIL) & (c.old = NIL) & (c.pos + c.len = pos) & (len = 1) & (c.len < 60) & (At(T, pos) > " ") THEN INC(c.len)   (* typing: a word at a time *)
      ELSE NEW(c); c.pos := pos; c.len := len; c.old := old; c.next := T.undo; T.undo := c; INC(T.nundo);
        IF T.nundo > 1000 THEN FOR i := 1 TO 500 DO c := c.next END; c.next := NIL; T.nundo := 501 END
      END
    END
  END Remember;

  PROCEDURE InsertChars*(T: Text; pos: INTEGER; VAR s: ARRAY OF CHAR; n: INTEGER);
    VAR i, k, at: INTEGER;
  BEGIN
    IF n > 0 THEN at := pos; i := 0;
      WHILE i < n DO k := 0; WHILE (k < B) & (i < n) DO tmp[k] := s[i]; INC(k); INC(i) END; PutIn(T, at, tmp, k); at := at + k END;
      Remember(T, pos, n, NIL); notify(T, insert, pos, pos + n)
    END
  END InsertChars;

  PROCEDURE Insert*(T: Text; pos: INTEGER; U: Text);   (* a copy of U *)
    VAR n: INTEGER;
  BEGIN n := U.len; IF n > 0 THEN CopyTo(U, 0, n, T, pos); Remember(T, pos, n, NIL); notify(T, insert, pos, pos + n) END
  END Insert;

  PROCEDURE Copy*(T: Text; beg, end: INTEGER): Text;   (* a piece, as a new text *)
    VAR U: Text;
  BEGIN U := New(); U.keep := FALSE; IF end > T.len THEN end := T.len END; IF beg < 0 THEN beg := 0 END; CopyTo(T, beg, end, U, 0); RETURN U
  END Copy;

  PROCEDURE Delete*(T: Text; beg, end: INTEGER);
    VAR U: Text;
  BEGIN IF end > T.len THEN end := T.len END;
    IF beg < end THEN U := NIL; IF T.keep THEN U := Copy(T, beg, end) END; TakeOut(T, beg, end); IF U # NIL THEN Remember(T, beg, end - beg, U) END; T.changed := TRUE; notify(T, delete, beg, end) END
  END Delete;

  PROCEDURE Undo*(T: Text): INTEGER;   (* the last change back; where it was, -1 = nothing left *)
    VAR c: Change; r: INTEGER;
  BEGIN r := -1; c := T.undo;
    IF c # NIL THEN
      T.undo := c.next; DEC(T.nundo); T.changed := TRUE;
      IF c.old = NIL THEN TakeOut(T, c.pos, c.pos + c.len); r := c.pos; notify(T, delete, c.pos, c.pos + c.len)
      ELSE CopyTo(c.old, 0, c.old.len, T, c.pos); r := c.pos + c.old.len; notify(T, insert, c.pos, r)
      END
    END
    RETURN r
  END Undo;

  PROCEDURE Search*(T: Text; pos: INTEGER; pat: ARRAY OF CHAR; n: INTEGER): INTEGER;   (* where pat[0..n) is after pos, -1 = nowhere *)
    VAR R, Q: Reader; ch: CHAR; r, i: INTEGER;
  BEGIN r := -1; OpenReader(R, T, pos);
    IF n > 0 THEN
      WHILE (r < 0) & (R.b # T.ring) DO
        Read(R, ch);
        IF ch = pat[0] THEN Q := R; i := 1; WHILE (i < n) & (Q.b # T.ring) & (Q.b.b[Q.off] = pat[i]) DO Read(Q, ch); INC(i) END; IF i = n THEN r := R.pos - 1 END END
      END
    END
    RETURN r
  END Search;

  (* ---------- files ---------- *)

  PROCEDURE Open*(name: ARRAY OF CHAR): Text;   (* the file as a text; NIL = no such file *)
    VAR T: Text; h, c, n: INTEGER; last: Block;
  BEGIN T := NIL; h := File.Open(name);
    IF h >= 0 THEN
      T := New(); last := T.ring; n := B; c := File.Read(h);
      WHILE c >= 0 DO
        IF c # 13 THEN IF n = B THEN last := NewAfter(last); n := 0 END; last.b[n] := CHR(c); INC(n); last.n := n; INC(T.len) END;
        c := File.Read(h)
      END;
      File.Close(h)
    END
    RETURN T
  END Open;

  PROCEDURE Add(a: ARRAY OF CHAR; b: ARRAY OF CHAR; VAR c: ARRAY OF CHAR);
    VAR i, k: INTEGER;
  BEGIN i := 0; k := 0; WHILE (i < LEN(a)) & (a[i] # 0X) & (k < LEN(c) - 1) DO c[k] := a[i]; INC(i); INC(k) END;
    i := 0; WHILE (i < LEN(b)) & (b[i] # 0X) & (k < LEN(c) - 1) DO c[k] := b[i]; INC(i); INC(k) END; c[k] := 0X
  END Add;

  PROCEDURE Store*(T: Text; name: ARRAY OF CHAR): BOOLEAN;   (* first into Name.New; the file that was there becomes Name.Bak: nothing is lost if the stick is full *)
    VAR f, g: ARRAY 160 OF CHAR; h: INTEGER; b: Block; i: INTEGER; ok: BOOLEAN;
  BEGIN Add(name, ".New", f); h := File.Create(f); ok := h >= 0;
    IF ok THEN
      b := T.ring.next; WHILE b # T.ring DO FOR i := 0 TO b.n - 1 DO File.Write(h, ORD(b.b[i])) END; b := b.next END; File.Close(h);
      ok := Kern.Info(f) = 2 * T.len;
      IF ok THEN
        IF Kern.Info(name) >= 0 THEN Add(name, ".Bak", g); IF Kern.Info(g) >= 0 THEN ok := Kern.Delete(g) END; ok := Kern.Rename(name, g) END;
        ok := Kern.Rename(f, name); IF ok THEN T.changed := FALSE END
      ELSIF Kern.Delete(f) THEN END
    END
    RETURN ok
  END Store;

  PROCEDURE Clean*(T: Text); BEGIN T.changed := FALSE END Clean;
  PROCEDURE NoUndo*(T: Text); BEGIN T.keep := FALSE; T.undo := NIL; T.nundo := 0 END NoUndo;   (* for the log *)

  (* ---------- scanning ---------- *)

  PROCEDURE OpenScanner*(VAR S: Scanner; T: Text; pos: INTEGER);
  BEGIN OpenReader(S.R, T, pos); S.line := 0; S.class := Inval; S.beg := pos; Read(S.R, S.next)
  END OpenScanner;

  PROCEDURE Letter(ch: CHAR): BOOLEAN; BEGIN RETURN (ch >= "a") & (ch <= "z") OR (ch >= "A") & (ch <= "Z") OR (ch = "_") OR (ch >= 80X) END Letter;
  PROCEDURE Digit(ch: CHAR): BOOLEAN; BEGIN RETURN (ch >= "0") & (ch <= "9") END Digit;

  PROCEDURE Scan*(VAR S: Scanner);   (* the next thing: a name (also of a file: / . - are allowed in it), a string, a number, or a sign *)
    VAR ch: CHAR; k, v: INTEGER; neg, hex: BOOLEAN; y, d: REAL;
  BEGIN
    WHILE ~S.R.eot & (S.next <= " ") DO IF S.next = LF THEN INC(S.line) END; Read(S.R, S.next) END;
    S.beg := S.R.pos - 1; S.len := 0; S.s[0] := 0X; ch := S.next;
    IF S.R.eot THEN S.class := Inval; S.beg := S.R.pos
    ELSIF Letter(ch) OR (ch = "/") OR (ch = ".") THEN
      k := 0; REPEAT IF k < LEN(S.s) - 1 THEN S.s[k] := ch; INC(k) END; Read(S.R, ch) UNTIL S.R.eot OR ~(Letter(ch) OR Digit(ch) OR (ch = ".") OR (ch = "/") OR (ch = "-"));
      S.s[k] := 0X; S.len := k; S.next := ch; S.class := Name
    ELSIF ch = 22X THEN
      k := 0; Read(S.R, ch); WHILE ~S.R.eot & (ch # 22X) & (ch # LF) DO IF k < LEN(S.s) - 1 THEN S.s[k] := ch; INC(k) END; Read(S.R, ch) END;
      S.s[k] := 0X; S.len := k; IF ch = 22X THEN Read(S.R, S.next) ELSE S.next := ch END; S.class := String
    ELSE
      neg := FALSE; IF ch = "-" THEN neg := TRUE; Read(S.R, ch) END;
      IF Digit(ch) THEN
        k := 0; hex := FALSE;
        REPEAT IF k < 30 THEN S.s[k] := ch; INC(k) END; IF ch >= "A" THEN hex := TRUE END; Read(S.R, ch) UNTIL S.R.eot OR ~(Digit(ch) OR (ch >= "A") & (ch <= "F"));
        S.s[k] := 0X; S.len := k; v := 0;
        IF (ch = "H") OR hex THEN FOR k := 0 TO S.len - 1 DO IF S.s[k] >= "A" THEN v := v * 16 + ORD(S.s[k]) - 55 ELSE v := v * 16 + ORD(S.s[k]) - 48 END END; IF ch = "H" THEN Read(S.R, ch) END; S.class := Int
        ELSE
          y := 0.0; FOR k := 0 TO S.len - 1 DO v := v * 10 + ORD(S.s[k]) - 48; y := y * 10.0 + FLT(ORD(S.s[k]) - 48) END; S.class := Int;
          IF ch = "." THEN Read(S.R, ch); d := 0.1; WHILE Digit(ch) DO y := y + d * FLT(ORD(ch) - 48); d := d / 10.0; Read(S.R, ch) END; S.class := Real END;
          IF neg THEN y := -y END; S.x := y
        END;
        IF neg THEN v := -v END; S.i := v; S.next := ch
      ELSIF neg THEN S.c := "-"; S.class := Char; S.next := ch
      ELSE S.c := ch; S.class := Char; Read(S.R, S.next)
      END
    END
  END Scan;

  (* ---------- writing ---------- *)

  PROCEDURE OpenWriter*(VAR W: Writer); BEGIN W.buf := New(); W.buf.keep := FALSE END OpenWriter;

  PROCEDURE Write*(VAR W: Writer; ch: CHAR);
    VAR s: ARRAY 1 OF CHAR;
  BEGIN s[0] := ch; PutIn(W.buf, W.buf.len, s, 1)
  END Write;

  PROCEDURE WriteLn*(VAR W: Writer); BEGIN Write(W, LF) END WriteLn;

  PROCEDURE WriteString*(VAR W: Writer; s: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO Write(W, s[i]); INC(i) END
  END WriteString;

  PROCEDURE WriteSign*(VAR W: Writer; u: INTEGER);   (* UTF-8 *)
  BEGIN
    IF u < 128 THEN Write(W, CHR(u))
    ELSIF u < 2048 THEN Write(W, CHR(192 + u DIV 64)); Write(W, CHR(128 + u MOD 64))
    ELSIF u < 65536 THEN Write(W, CHR(224 + u DIV 4096)); Write(W, CHR(128 + u DIV 64 MOD 64)); Write(W, CHR(128 + u MOD 64))
    ELSE Write(W, CHR(240 + u DIV 262144)); Write(W, CHR(128 + u DIV 4096 MOD 64)); Write(W, CHR(128 + u DIV 64 MOD 64)); Write(W, CHR(128 + u MOD 64))
    END
  END WriteSign;

  PROCEDURE WriteInt*(VAR W: Writer; x, n: INTEGER);   (* in n places *)
    VAR a: ARRAY 12 OF CHAR; i: INTEGER; neg: BOOLEAN;
  BEGIN i := 0; neg := x < 0;
    IF x = 80000000H THEN WriteString(W, "-2147483648")   (* it has no positive one *)
    ELSE
      x := ABS(x); REPEAT a[i] := CHR(x MOD 10 + 48); x := x DIV 10; INC(i) UNTIL x = 0; IF neg THEN a[i] := "-"; INC(i) END;
      WHILE n > i DO Write(W, " "); DEC(n) END; WHILE i > 0 DO DEC(i); Write(W, a[i]) END
    END
  END WriteInt;

  PROCEDURE WriteHex*(VAR W: Writer; x: INTEGER);
    VAR i, d: INTEGER;
  BEGIN FOR i := 7 TO 0 BY -1 DO d := ASR(x, 4 * i) MOD 16; IF d < 10 THEN Write(W, CHR(48 + d)) ELSE Write(W, CHR(55 + d)) END END
  END WriteHex;

  PROCEDURE WriteReal*(VAR W: Writer; x: REAL; n: INTEGER);   (* n digits after the point *)
    VAR i: INTEGER; r: REAL;
  BEGIN IF x < 0.0 THEN Write(W, "-"); x := -x END; r := 0.5; FOR i := 1 TO n DO r := r / 10.0 END; x := x + r;
    IF x < 2000000000.0 THEN i := FLOOR(x); WriteInt(W, i, 0); x := x - FLT(i); IF n > 0 THEN Write(W, ".") END; WHILE n > 0 DO x := x * 10.0; i := FLOOR(x); IF i > 9 THEN i := 9 END; Write(W, CHR(48 + i)); x := x - FLT(i); DEC(n) END
    ELSE i := 0; WHILE x >= 10.0 DO x := x / 10.0; INC(i) END; WriteReal(W, x, 6); Write(W, "E"); WriteInt(W, i, 0)
    END
  END WriteReal;

  PROCEDURE Append*(T: Text; VAR W: Writer);   (* what was written goes to the end of T; the writer is empty again *)
    VAR n: INTEGER;
  BEGIN n := T.len; IF W.buf.len > 0 THEN Insert(T, n, W.buf); OpenWriter(W) END
  END Append;

BEGIN notify := Nobody
END Texts.
