MODULE Reel1;  (* REEL 1 (25 Dec 2026, Toor7-100): the bytes of a film, wherever it is: on the net (pieces asked with Range, through Http11) or on the stick.
     640 pieces of 64 KB are kept here; what comes goes in its place, and the player reads what is there:
       Open(address or name); Work in every frame; Need(at, n): are these bytes here? if not, they are asked for; Get, Copy.
     When enough is here ahead of the player, the net waits (the connection holds back by itself); after a jump the film is asked again from there.
     Pion & Claude, 25.12.2026 *)

  IMPORT Clock, Mesh8, Http11;

  CONST
    BL = 65536; NB = 640; MAXB = 32768;
    AHEAD = 25165824;       (* 24 MB ahead are enough *)
    Nothing* = 0; Net* = 1; Stick* = 2;

  VAR
    d: ARRAY NB * BL OF CHAR;
    blk, have, used: ARRAY NB OF INTEGER;     (* which piece of the film is here (-1), how many bytes from its start, when it was used *)
    place: ARRAY MAXB OF INTEGER;             (* where piece b is: + 1; 0 = nowhere *)
    kind*, size*: INTEGER;                    (* the bytes of the film, -1: not known yet *)
    state*: INTEGER;                          (* 0 all right, 1 no hope (see why) *)
    why*: ARRAY 160 OF CHAR;
    url: ARRAY 2048 OF CHAR; h: INTEGER;
    rp, urgent, tick: INTEGER;                (* where the player reads; what it lacks now, -1 *)
    on: BOOLEAN; dl, came, fails, tFail, req: INTEGER;   (* a request goes; the next byte it brings; bytes since it began *)
    whole: BOOLEAN;                           (* the site knows no Range: everything comes from the beginning *)
    cb, cs: INTEGER;                          (* the piece that is filled now, and its place *)
    lazy: BOOLEAN;                            (* Toor7-103: the player has no time: from the stick only what it needs soon *)
    speed*, tSpeed, nSpeed, tAsk: INTEGER;          (* KB a second, about *)

  PROCEDURE Copy1(s: ARRAY OF CHAR; VAR t: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (i < LEN(t) - 1) & (s[i] # 0X) DO t[i] := s[i]; INC(i) END; t[i] := 0X
  END Copy1;

  PROCEDURE Slot(b: INTEGER): INTEGER;   (* the place of piece b; a new one if it has none: the one not used for the longest time, away from where we read *)
    VAR i, k, r: INTEGER;
  BEGIN
    k := place[b] - 1;
    IF k < 0 THEN
      r := rp DIV BL;
      FOR i := 0 TO NB - 1 DO
        IF (blk[i] < 0) OR (blk[i] < r - 8) OR (blk[i] > r + AHEAD DIV BL + 8) THEN IF (k < 0) OR (blk[k] >= 0) & ((blk[i] < 0) OR (used[i] < used[k])) THEN k := i END END
      END;
      IF k < 0 THEN k := 0 END;
      IF blk[k] >= 0 THEN place[blk[k]] := 0 END; blk[k] := b; have[k] := 0; used[k] := tick; place[b] := k + 1
    END
    RETURN k
  END Slot;

  PROCEDURE Take(b: INTEGER);   (* the next byte from the net *)
    VAR o, st, code, from, all: INTEGER;
  BEGIN
    IF came = 0 THEN   (* the first one: does it begin where we asked? *)
      Http11.Sunk(st, code, from, all);
      IF (code = 200) & (dl # 0) THEN whole := TRUE; dl := 0; cb := -1 ELSIF (code = 206) & (from >= 0) & (from # dl) THEN dl := from; cb := -1 END
    END;
    IF dl DIV BL # cb THEN IF dl DIV BL < MAXB THEN cb := dl DIV BL; cs := Slot(cb) END END;
    o := dl MOD BL; IF o = have[cs] THEN d[cs * BL + o] := CHR(b); INC(have[cs]) END;
    INC(dl); INC(came)
  END Take;

  PROCEDURE Close*;
    VAR i: INTEGER;
  BEGIN
    IF on THEN Http11.Stop; on := FALSE END; IF h >= 0 THEN Mesh8.CloseFile(h); h := -1 END;
    FOR i := 0 TO NB - 1 DO IF blk[i] >= 0 THEN place[blk[i]] := 0 END; blk[i] := -1; have[i] := 0; used[i] := 0 END;
    kind := Nothing; size := -1; state := 0; why[0] := 0X; rp := 0; urgent := -1; tick := 0; dl := 0; came := 0; fails := 0; whole := FALSE; cb := -1; cs := 0; speed := 0; nSpeed := 0
  END Close;

  PROCEDURE Open*(name: ARRAY OF CHAR);   (* http://..., https://..., or a file of the stick *)
  BEGIN
    Close; Copy1(name, url);
    IF (name[0] = "h") & (name[1] = "t") & (name[2] = "t") & (name[3] = "p") THEN kind := Net
    ELSE
      kind := Stick; h := Mesh8.OpenBig(name);
      IF h < 0 THEN state := 1; Copy1("CANNOT OPEN IT", why) ELSE size := Mesh8.Size(h); IF size < 0 THEN state := 1; Copy1("THE FILE IS TOO BIG", why) END END
    END
  END Open;

  PROCEDURE Need*(at, n: INTEGER): BOOLEAN;   (* are the bytes at .. at + n - 1 here? (past the end of the film: yes, they are 0) *)
    VAR b, e, s, o: INTEGER; ok: BOOLEAN;
  BEGIN
    e := at + n; IF (e < 0) OR (size >= 0) & (e > size) THEN e := size END; ok := at >= 0; INC(tick);
    WHILE ok & (at < e) DO
      b := at DIV BL; ok := b < MAXB;
      IF ok THEN
        s := place[b] - 1; o := e - b * BL; IF o > BL THEN o := BL END;
        IF s >= 0 THEN used[s] := tick END;
        IF (s < 0) OR (have[s] < o) THEN ok := FALSE; IF urgent < 0 THEN urgent := at END; IF (s >= 0) & (b * BL + have[s] > at) & (urgent = at) THEN urgent := b * BL + have[s] END ELSE at := (b + 1) * BL END
      END
    END
    RETURN ok
  END Need;

  PROCEDURE Get*(at: INTEGER): INTEGER;   (* one byte; 0 if it is not here *)
    VAR s, v: INTEGER;
  BEGIN v := 0;
    IF (at >= 0) & (at DIV BL < MAXB) THEN s := place[at DIV BL] - 1; IF (s >= 0) & (at MOD BL < have[s]) THEN v := ORD(d[s * BL + at MOD BL]) END END
    RETURN v
  END Get;

  PROCEDURE Copy*(at, n: INTEGER; VAR t: ARRAY OF CHAR; to: INTEGER);   (* t[to ..] := the n bytes at "at" *)
    VAR s, o, k, i: INTEGER;
  BEGIN
    IF n > LEN(t) - to THEN n := LEN(t) - to END;
    WHILE n > 0 DO
      o := at MOD BL; k := BL - o; IF k > n THEN k := n END; s := -1; IF (at >= 0) & (at DIV BL < MAXB) THEN s := place[at DIV BL] - 1 END;
      IF (s >= 0) & (have[s] >= o + k) THEN s := s * BL + o; FOR i := 0 TO k - 1 DO t[to + i] := d[s + i] END ELSE FOR i := 0 TO k - 1 DO t[to + i] := CHR(Get(at + i)) END END;
      at := at + k; to := to + k; n := n - k
    END
  END Copy;

  PROCEDURE Here*(at: INTEGER): INTEGER;   (* how many bytes are here one after the other from "at" *)
    VAR b, s, n: INTEGER; go: BOOLEAN;
  BEGIN
    n := 0; go := at >= 0; b := at DIV BL;
    WHILE go & (b < MAXB) DO
      s := place[b] - 1;
      IF (s < 0) OR (b * BL + have[s] <= at + n) THEN go := FALSE ELSE n := b * BL + have[s] - at; go := have[s] = BL; INC(b) END
    END
    RETURN n
  END Here;

  PROCEDURE Hint*(at: INTEGER);   (* the player reads here now; what it lacks a little further comes by itself *)
  BEGIN IF at >= 0 THEN rp := at; IF (urgent >= at) & (urgent - at < 8000000) THEN urgent := -1 END END
  END Hint;

  PROCEDURE Fresh*; BEGIN tAsk := Clock.Ms() - 100000 END Fresh;   (* the hand jumped: the next request need not wait *)

  PROCEDURE Ask(at: INTEGER);   (* a new request, from "at" *)
    VAR s: ARRAY 60 OF CHAR; t: ARRAY 12 OF CHAR; i, k, v: INTEGER;
  BEGIN
    IF on THEN Http11.Stop END;
    IF whole THEN at := 0 END;
    s := "Range: bytes="; i := 13; v := at; k := 0; REPEAT t[k] := CHR(ORD("0") + v MOD 10); v := v DIV 10; INC(k) UNTIL v = 0;
    WHILE k > 0 DO DEC(k); s[i] := t[k]; INC(i) END; s[i] := "-"; s[i + 1] := 0X;
    dl := at; came := 0; cb := -1; on := TRUE; tAsk := Clock.Ms(); INC(req); IF req > 9000 THEN req := 8000 END;
    Http11.Extra(s); Http11.ToSink(Take); Http11.AskWeb(req, "GET", url, "")
  END Ask;

  PROCEDURE Missing(): INTEGER;   (* the first byte that is not here, from where we read; -1: nothing to bring now *)
    VAR m, b, s: INTEGER;
  BEGIN
    b := rp DIV BL; s := -1; IF b < MAXB THEN s := place[b] - 1 END;
    IF s < 0 THEN m := b * BL ELSIF have[s] < rp MOD BL THEN m := b * BL + have[s] ELSE m := rp + Here(rp) END;   (* a piece is always filled from its beginning *)
    IF (size >= 0) & (m >= size) OR (m - rp > AHEAD) THEN m := -1 END
    RETURN m
  END Missing;

  PROCEDURE Lazy*(on: BOOLEAN); BEGIN lazy := on END Lazy;

  PROCEDURE Work*;   (* in every frame, and between two pictures *)
    VAR m, st, code, from, all, k, s, t, n: INTEGER; w: ARRAY 160 OF CHAR;
  BEGIN
    IF (kind # Nothing) & (state = 0) THEN
      IF urgent >= 0 THEN rp := urgent; urgent := -1 END;
      m := Missing();
      IF kind = Stick THEN
        t := Clock.Ms(); n := 0; IF lazy & (m > rp + 1500000) THEN m := -1 END;
        WHILE (m >= 0) & (Clock.Ms() - t < 6) & (n < 64) DO
          s := Slot(m DIV BL); IF Mesh8.Jump(h, m) # m THEN k := 0 ELSE k := BL - m MOD BL; IF k > 16384 THEN k := 16384 END; k := Mesh8.Fetch(h, d, s * BL + m MOD BL, k) END;
          IF k <= 0 THEN state := 1; Copy1("THE FILE CANNOT BE READ", why); m := -1 ELSE have[s] := have[s] + k; INC(n); m := Missing(); IF lazy & (m > rp + 1500000) THEN m := -1 END END
        END
      ELSE
        IF on THEN
          IF m < 0 THEN Http11.Allow(0) ELSE Http11.Allow(1048576) END;
          Http11.Poll; Http11.Sunk(st, code, from, all);
          IF (st >= 2) & (all >= 0) & (size < 0) & (code # 206) THEN size := all ELSIF (st >= 2) & (code = 206) & (all > 0) THEN size := all END;
          IF came > 0 THEN fails := 0 END;
          IF st = 3 THEN on := FALSE; IF size < 0 THEN size := dl END
          ELSIF st = 4 THEN
            on := FALSE; INC(fails); tFail := Clock.Ms();
            IF (code >= 400) & (code # 503) & (code # 429) & (fails > 1) OR (fails > 4) THEN state := 1; Http11.Why(w); Copy1(w, why); IF why[0] = 0X THEN Copy1("THE CONNECTION BROKE", why) END;
              IF code >= 400 THEN why := "THE SITE DOES NOT GIVE IT: ANSWER 000"; k := 0; WHILE why[k] # 0X DO INC(k) END;
                why[k - 1] := CHR(48 + code MOD 10); why[k - 2] := CHR(48 + code DIV 10 MOD 10); why[k - 3] := CHR(48 + code DIV 100 MOD 10) END END
          END;
          IF Clock.Ms() - tSpeed > 1000 THEN IF came > nSpeed THEN speed := (speed + (came - nSpeed) DIV 1024 * 1000 DIV (Clock.Ms() - tSpeed)) DIV 2 END; nSpeed := came; tSpeed := Clock.Ms() END
        END;
        IF state = 0 THEN
          m := Missing();
          IF m >= 0 THEN
            IF ~on THEN IF (fails = 0) OR (Clock.Ms() - tFail > 700 * fails) THEN Ask(m); nSpeed := 0; tSpeed := Clock.Ms() END
            ELSIF (came > 0) & ((came > 300000) OR (Clock.Ms() - tAsk > 1500)) & (m # dl) & ((m < dl) OR (m - dl > 1500000)) & ~(whole & (m > dl)) THEN Ask(m); nSpeed := 0 END   (* a jump *)
          END
        END
      END
    END
  END Work;

  PROCEDURE Coming*(): INTEGER; BEGIN RETURN came END Coming;

BEGIN lazy := FALSE; h := -1; on := FALSE; req := 8000; tFail := 0; tSpeed := 0; tAsk := 0; FOR cs := 0 TO MAXB - 1 DO place[cs] := 0 END; FOR cs := 0 TO NB - 1 DO blk[cs] := -1 END; Close
END Reel1.
