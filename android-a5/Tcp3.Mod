MODULE Tcp3;  (* TCP 3 (1 Dec 2026): a slot given back with Close stayed taken ("no free connection (tls 0, tcp 3 3 3 3)"
     on the phone, after 5 or 6 pages): when the host had said "closed" before, the next Poll took the free slot for a
     closed connection again. Now Close forgets that too, and only a living connection can become Closed.
   TCP 2 (1 Dec 2026): Tcp 1, with the connection's ID made from the clock also when the phone's clock
     number is negative (a 32-bit count of milliseconds can be).
   TCP 1 (1 Dec 2026): a bare connection to any computer on the internet, for Ozana's own HTTPS.
     Pion: "can we make the browser Ozana a real browser? that is, able to reach https by itself".
     Until now the window fetched the pages (net.txt -> HttpURLConnection, the phone's HTTPS). Now the window only
     carries bytes, and knows nothing of what they mean: the HTTPS (TLS) is done here, in Oberon, above this module.

   The host (the window on the phone, or the virtual test bed on a computer) answers through little files in HOME,
   like the clipboard, the clock and the pages:
     tcp.txt + tcp-go     orders, one per line (the host deletes tcp-go when it has read them):
                            open ID HOST PORT     a connection
                            send ID N             the bytes of the file tcp-ID-oN.bin (the host deletes the file)
                            close ID
     tcp-ID.st            what the connection is: connecting / open / closed / error TEXT
     tcp-ID.rnd           64 random bytes of the host (written before tcp-ID.st), for the keys of TLS: Dice(c, ...)
     tcp-ID-iN.bin        what came, in pieces N = 0, 1, 2 ... (at most 16384 bytes each); read, then deleted here
   The host writes its files under another name first and then renames them, so a file seen is a whole file.
   ID is new for every connection (made from the clock), so the files of an older run never mix in.
   Nothing here knows Android: any host that answers the same files will do (the bare-metal one too, one day).

   State(c) = Closed comes only when every piece is here: then Avail(c) bytes are what is left to read.
   Use:  c := Open("lite.cnn.com", 443); ... Poll in every frame ...; State(c) = Opened -> Send(c, buf, n);
         WHILE Avail(c) > 0 DO b := Get(c) ... END; Close(c).
   Pion & Claude, 1.12.2026 *)

  IMPORT Fisier, Ceas;

  CONST
    NC* = 4;   (* connections at once *)
    RB = 131072;   (* bytes kept for every connection, not yet read *)
    NQ = 64;   (* orders waiting for the host *)
    Free* = 0; Connecting* = 1; Opened* = 2; Closed* = 3; Failed* = 4;

  VAR
    st: ARRAY NC OF INTEGER;   (* Free .. Failed *)
    cid, nOut, nIn: ARRAY NC OF INTEGER;   (* its ID; the next piece sent; the next piece to read *)
    err: ARRAY NC OF ARRAY 80 OF CHAR;
    rb: ARRAY NC * RB OF CHAR;   (* the bytes that came, in a ring for each connection *)
    rHead, rCnt: ARRAY NC OF INTEGER;
    eof: ARRAY NC OF BOOLEAN;   (* the host said "closed"; Closed comes once its last piece is read *)
    q: ARRAY NQ OF ARRAY 120 OF CHAR; nq: INTEGER;   (* orders not yet given to the host *)
    serial, tCheck: INTEGER;
    line: ARRAY 120 OF CHAR;

  PROCEDURE Append(VAR d: ARRAY OF CHAR; s: ARRAY OF CHAR);
    VAR i, j: INTEGER;
  BEGIN
    i := 0; WHILE d[i] # 0X DO INC(i) END;
    j := 0; WHILE (j < LEN(s)) & (s[j] # 0X) & (i < LEN(d) - 1) DO d[i] := s[j]; INC(i); INC(j) END;
    d[i] := 0X
  END Append;

  PROCEDURE AppendInt(VAR d: ARRAY OF CHAR; x: INTEGER);
    VAR s: ARRAY 12 OF CHAR; t: ARRAY 12 OF CHAR; i, j: INTEGER;
  BEGIN
    i := 0; IF x < 0 THEN x := 0 END;
    REPEAT t[i] := CHR(ORD("0") + x MOD 10); x := x DIV 10; INC(i) UNTIL x = 0;
    j := 0; WHILE i > 0 DO DEC(i); s[j] := t[i]; INC(j) END; s[j] := 0X;
    Append(d, s)
  END AppendInt;

  PROCEDURE Name(c: INTEGER; kind: CHAR; n: INTEGER; VAR s: ARRAY OF CHAR);   (* tcp-ID.st, tcp-ID-oN.bin, tcp-ID-iN.bin *)
  BEGIN
    s[0] := 0X; Append(s, "tcp-"); AppendInt(s, cid[c]);
    IF kind = "s" THEN Append(s, ".st") ELSIF kind = "r" THEN Append(s, ".rnd")
    ELSE IF kind = "o" THEN Append(s, "-o") ELSE Append(s, "-i") END; AppendInt(s, n); Append(s, ".bin")
    END
  END Name;

  PROCEDURE Order(VAR s: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN
    IF nq < NQ THEN i := 0; WHILE (i < LEN(q[nq]) - 1) & (s[i] # 0X) DO q[nq][i] := s[i]; INC(i) END; q[nq][i] := 0X; INC(nq) END
  END Order;

  PROCEDURE Exists(name: ARRAY OF CHAR): BOOLEAN;
    VAR h: INTEGER; r: BOOLEAN;
  BEGIN h := Fisier.Deschide(name); r := h >= 0; IF r THEN Fisier.Gata(h) END
    RETURN r
  END Exists;

  PROCEDURE Open*(host: ARRAY OF CHAR; port: INTEGER): INTEGER;   (* a slot, or -1 when all are taken *)
    VAR c, t: INTEGER; s: ARRAY 120 OF CHAR;
  BEGIN
    c := 0; WHILE (c < NC) & (st[c] # Free) DO INC(c) END;
    IF c < NC THEN
      INC(serial); t := Ceas.Ms(); IF t < 0 THEN t := -(t + 1) END;
      cid[c] := (t MOD 1000000) * 100 + serial MOD 100;
      st[c] := Connecting; eof[c] := FALSE; nOut[c] := 0; nIn[c] := 0; rHead[c] := 0; rCnt[c] := 0; err[c] := "";
      s := "open "; AppendInt(s, cid[c]); Append(s, " "); Append(s, host); Append(s, " "); AppendInt(s, port);
      Order(s)
    ELSE c := -1
    END
    RETURN c
  END Open;

  PROCEDURE State*(c: INTEGER): INTEGER;
    VAR r: INTEGER;
  BEGIN IF (c >= 0) & (c < NC) THEN r := st[c] ELSE r := Free END
    RETURN r
  END State;

  PROCEDURE Error*(c: INTEGER; VAR s: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s) - 1) & (err[c][i] # 0X) DO s[i] := err[c][i]; INC(i) END; s[i] := 0X
  END Error;

  PROCEDURE Send*(c: INTEGER; buf: ARRAY OF CHAR; n: INTEGER);   (* the first n bytes of buf go out (ORD MOD 256 each) *)
    VAR h, i: INTEGER; s: ARRAY 64 OF CHAR; o: ARRAY 120 OF CHAR;
  BEGIN
    IF (c >= 0) & (c < NC) & ((st[c] = Opened) OR (st[c] = Connecting)) & (n > 0) THEN
      Name(c, "o", nOut[c], s); h := Fisier.Creeaza(s);
      IF h >= 0 THEN
        FOR i := 0 TO n - 1 DO Fisier.Scrie(h, ORD(buf[i]) MOD 256) END; Fisier.Gata(h);
        o := "send "; AppendInt(o, cid[c]); Append(o, " "); AppendInt(o, nOut[c]); Order(o); INC(nOut[c])
      END
    END
  END Send;

  PROCEDURE Dice*(c: INTEGER; VAR d: ARRAY OF CHAR): BOOLEAN;   (* the host's 64 random bytes for this connection *)
    VAR h, i, b: INTEGER; s: ARRAY 64 OF CHAR;
  BEGIN
    i := 0;
    IF (c >= 0) & (c < NC) & (st[c] # Free) THEN
      Name(c, "r", 0, s); h := Fisier.Deschide(s);
      IF h >= 0 THEN
        b := Fisier.Citeste(h); WHILE (b >= 0) & (i < 64) & (i < LEN(d)) DO d[i] := CHR(b); INC(i); b := Fisier.Citeste(h) END;
        Fisier.Gata(h)
      END
    END
    RETURN i = 64
  END Dice;

  PROCEDURE Avail*(c: INTEGER): INTEGER;
    VAR r: INTEGER;
  BEGIN IF (c >= 0) & (c < NC) THEN r := rCnt[c] ELSE r := 0 END
    RETURN r
  END Avail;

  PROCEDURE Get*(c: INTEGER): INTEGER;   (* the next byte that came (0 .. 255), or -1 when none is waiting *)
    VAR r: INTEGER;
  BEGIN
    IF (c >= 0) & (c < NC) & (rCnt[c] > 0) THEN
      r := ORD(rb[c * RB + rHead[c]]) MOD 256; rHead[c] := (rHead[c] + 1) MOD RB; DEC(rCnt[c])
    ELSE r := -1
    END
    RETURN r
  END Get;

  PROCEDURE Close*(c: INTEGER);   (* the slot is free again; the host closes the connection *)
    VAR o: ARRAY 40 OF CHAR; k: INTEGER; nm: ARRAY 64 OF CHAR;
  BEGIN
    IF (c >= 0) & (c < NC) & (st[c] # Free) THEN
      FOR k := nIn[c] TO nIn[c] + 7 DO Name(c, "i", k, nm); Fisier.Sterge(nm) END;   (* pieces not read: no litter in HOME *)
      o := "close "; AppendInt(o, cid[c]); Order(o); st[c] := Free; rCnt[c] := 0; eof[c] := FALSE
    END
  END Close;

  PROCEDURE ReadState(c: INTEGER);
    VAR h, b, n, i: INTEGER; s: ARRAY 64 OF CHAR;
  BEGIN
    Name(c, "s", 0, s); h := Fisier.Deschide(s);
    IF h >= 0 THEN
      n := 0; b := Fisier.Citeste(h);
      WHILE (b >= 0) & (b # 10) & (n < LEN(line) - 1) DO line[n] := CHR(b); INC(n); b := Fisier.Citeste(h) END;
      line[n] := 0X; Fisier.Gata(h);
      IF (line[0] = "o") & (st[c] = Connecting) THEN st[c] := Opened
      ELSIF (line[0] = "c") & (line[1] = "l") & (st[c] # Failed) THEN eof[c] := TRUE
      ELSIF line[0] = "e" THEN
        st[c] := Failed; i := 0;
        WHILE (line[i + 6] # 0X) & (i < LEN(err[c]) - 1) & (i + 6 < n) DO err[c][i] := line[i + 6]; INC(i) END; err[c][i] := 0X
      END
    END
  END ReadState;

  PROCEDURE ReadPieces(c: INTEGER);   (* the pieces that came, while there is room for a whole piece *)
    VAR h, b, p: INTEGER; s: ARRAY 64 OF CHAR; more: BOOLEAN;
  BEGIN
    more := TRUE;
    WHILE more & (RB - rCnt[c] >= 16384) DO
      Name(c, "i", nIn[c], s); h := Fisier.Deschide(s);
      IF h >= 0 THEN
        p := (rHead[c] + rCnt[c]) MOD RB; b := Fisier.Citeste(h);
        WHILE b >= 0 DO
          rb[c * RB + p] := CHR(b); p := (p + 1) MOD RB; INC(rCnt[c]); b := Fisier.Citeste(h)
        END;
        Fisier.Gata(h); Fisier.Sterge(s); INC(nIn[c])
      ELSE more := FALSE
      END
    END
  END ReadPieces;

  PROCEDURE Poll*;   (* in every frame: gives the orders to the host, reads what came *)
    VAR h, i, j, c: INTEGER; s: ARRAY 64 OF CHAR;
  BEGIN
    IF (nq > 0) & ~Exists("tcp-go") THEN
      h := Fisier.Creeaza("tcp.txt");
      IF h >= 0 THEN
        FOR i := 0 TO nq - 1 DO
          j := 0; WHILE q[i][j] # 0X DO Fisier.Scrie(h, ORD(q[i][j]) MOD 256); INC(j) END; Fisier.Scrie(h, 10)
        END;
        Fisier.Gata(h); nq := 0;
        h := Fisier.Creeaza("tcp-go"); IF h >= 0 THEN Fisier.Scrie(h, 49); Fisier.Gata(h) END
      END
    END;
    FOR c := 0 TO NC - 1 DO
      IF st[c] # Free THEN ReadPieces(c) END;
      IF ((st[c] = Connecting) OR (st[c] = Opened)) & ~eof[c] THEN ReadState(c) END;
      IF eof[c] & ((st[c] = Connecting) OR (st[c] = Opened)) THEN   (* Closed only when no piece is left in HOME *)
        ReadPieces(c); Name(c, "i", nIn[c], s); IF ~Exists(s) THEN st[c] := Closed END
      END
    END;
    tCheck := Ceas.Ms()
  END Poll;

  PROCEDURE Busy*(): BOOLEAN;   (* orders still waiting to be given to the host *)
  BEGIN RETURN nq > 0
  END Busy;

BEGIN
  nq := 0; serial := 0; tCheck := 0;
  FOR serial := 0 TO NC - 1 DO st[serial] := Free; rCnt[serial] := 0 END; serial := 0
END Tcp3.
