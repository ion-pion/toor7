MODULE Tcp3;  (* TCP 3 FOR TOOR7 (14 dec 2026): the same procedures as Tcp3 on the phone (the ones
     Http11 needs), but there is no socket under them: every connection is a cell of the cube (Mesh8, the layer z = 5).
     Open("site", port) -> a connection; Dice gives the random bytes for TLS; Poll in every frame moves what came from the cell here; Get gives byte by byte.
     Pion & Claude, 14.12.2026 *)
  IMPORT Mesh8;

  CONST
    NC* = 8;
    Free* = 0; Opening* = 1; Connecting* = 1; Opened* = 2; Closed* = 3; Failed* = 4;
    NIN = 65536; NOUT = 32768;

  VAR
    cell, rd, wr, ono: ARRAY NC OF INTEGER;   (* the cell; the input: read / written (ring); how much waits to leave *)
    inb: ARRAY NC, NIN OF CHAR;
    outb: ARRAY NC, NOUT OF CHAR;
    tmp: ARRAY 16384 OF CHAR;
    adr: ARRAY 300 OF CHAR;

  PROCEDURE Open*(host: ARRAY OF CHAR; port: INTEGER): INTEGER;   (* -1 = no free connection *)
    VAR c, i, j, k: INTEGER; d: ARRAY 8 OF CHAR;
  BEGIN
    c := 0; WHILE (c < NC) & (cell[c] >= 0) DO INC(c) END;
    IF c < NC THEN
      i := 0; WHILE (i < LEN(host)) & (host[i] # 0X) & (i < 250) DO adr[i] := host[i]; INC(i) END;
      adr[i] := ":"; INC(i); k := 0; REPEAT d[k] := CHR(ORD("0") + port MOD 10); port := port DIV 10; INC(k) UNTIL port = 0;
      WHILE k > 0 DO DEC(k); adr[i] := d[k]; INC(i) END; adr[i] := 0X;
      j := Mesh8.Open(adr);
      IF j < 0 THEN c := -1 ELSE cell[c] := j; rd[c] := 0; wr[c] := 0; ono[c] := 0 END
    ELSE c := -1
    END
    RETURN c
  END Open;

  PROCEDURE Push(c: INTEGER);   (* what waits here goes into the cell, as much as fits *)
    VAR k, i: INTEGER;
  BEGIN
    IF ono[c] > 0 THEN
      k := Mesh8.Send(cell[c], outb[c], ono[c]);
      IF k > 0 THEN FOR i := k TO ono[c] - 1 DO outb[c][i - k] := outb[c][i] END; ono[c] := ono[c] - k END
    END
  END Push;

  PROCEDURE Pull(c: INTEGER);   (* what came into the cell, into the input ring *)
    VAR slot, k, i: INTEGER;
  BEGIN
    slot := NIN - (wr[c] - rd[c]); IF slot > LEN(tmp) THEN slot := LEN(tmp) END;
    IF slot > 0 THEN
      k := Mesh8.Receive(cell[c], tmp);
      IF k > slot THEN k := slot END;   (* does not happen: Receive gives at most LEN(tmp) *)
      FOR i := 0 TO k - 1 DO inb[c][(wr[c] + i) MOD NIN] := tmp[i] END;
      IF k > 0 THEN wr[c] := wr[c] + k END
    END
  END Pull;

  PROCEDURE State*(c: INTEGER): INTEGER;
    VAR s: INTEGER;
  BEGIN
    IF (c < 0) OR (c >= NC) OR (cell[c] < 0) THEN s := Free
    ELSE s := Mesh8.State(cell[c]); IF s = 0 THEN s := Closed END
    END
    RETURN s
  END State;

  PROCEDURE Send*(c: INTEGER; b: ARRAY OF CHAR; n: INTEGER);
    VAR i: INTEGER;
  BEGIN
    IF (c >= 0) & (c < NC) & (cell[c] >= 0) THEN
      i := 0; WHILE (i < n) & (i < LEN(b)) & (ono[c] < NOUT) DO outb[c][ono[c]] := b[i]; INC(ono[c]); INC(i) END;
      Push(c)
    END
  END Send;

  PROCEDURE Avail*(c: INTEGER): INTEGER;
    VAR r: INTEGER;
  BEGIN IF (c >= 0) & (c < NC) & (cell[c] >= 0) THEN r := wr[c] - rd[c] ELSE r := 0 END
    RETURN r
  END Avail;

  PROCEDURE Get*(c: INTEGER): INTEGER;   (* the next byte, -1 = nothing now *)
    VAR r: INTEGER;
  BEGIN
    r := -1;
    IF (c >= 0) & (c < NC) & (cell[c] >= 0) THEN
      IF rd[c] = wr[c] THEN Pull(c) END;
      IF rd[c] < wr[c] THEN r := ORD(inb[c][rd[c] MOD NIN]) MOD 256; INC(rd[c]) END
    END
    RETURN r
  END Get;

  PROCEDURE Close*(c: INTEGER);
  BEGIN IF (c >= 0) & (c < NC) & (cell[c] >= 0) THEN Mesh8.Close(cell[c]); cell[c] := -1 END
  END Close;

  PROCEDURE Error*(c: INTEGER; VAR why: ARRAY OF CHAR);
  BEGIN IF (c >= 0) & (c < NC) & (cell[c] >= 0) THEN Mesh8.Reason(cell[c], why) ELSIF LEN(why) > 0 THEN why[0] := 0X END
  END Error;

  PROCEDURE Cell*(c: INTEGER): INTEGER;   (* the cell of the cube where the connection sits (y * 7 + x, on z = 5), -1 *)
    VAR r: INTEGER;
  BEGIN IF (c >= 0) & (c < NC) THEN r := cell[c] ELSE r := -1 END
    RETURN r
  END Cell;

  PROCEDURE Dice*(c: INTEGER; VAR d: ARRAY OF CHAR): BOOLEAN;   (* 64 random bytes (RDRAND, otherwise TSC), for Tls8 *)
  BEGIN Mesh8.Dice(d)
    RETURN TRUE
  END Dice;

  PROCEDURE Poll*;   (* in every frame *)
    VAR c: INTEGER;
  BEGIN FOR c := 0 TO NC - 1 DO IF cell[c] >= 0 THEN Push(c); Pull(c) END END
  END Poll;

  PROCEDURE Init;
    VAR c: INTEGER;
  BEGIN FOR c := 0 TO NC - 1 DO cell[c] := -1 END
  END Init;

BEGIN Init
END Tcp3.
