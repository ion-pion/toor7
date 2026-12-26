MODULE Load1;  (* LOAD 1 (25 Dec 2026, Toor7-101): files brought from the net, one after the other, while everything else goes on.
     Until Toor7-100 a download went through Nora's own requests: one file, no word about how far it was, and the pictures of the page waited.
     Now a download has its own connection (Tls8 has two) and its own list:
       Add puts a file in the list; Poll, in every frame, brings it; Stop leaves it, Go takes it up again from where it was (Range);
       what is not whole is called NAME.part; every 2 MB it is closed on the stick, so little is lost if the power goes; after a break of the
       line it tries again by itself. The list is kept in load.txt: after a restart the files that were not whole wait there, stopped.
     It follows redirects, reads Content-Length and chunked answers, asks for the bytes as they are (identity).
     Pion & Claude, 25.12.2026 *)

  IMPORT Clock, File, Mesh8, Tcp3, Tls8, Cert4, Http11, Host5;

  CONST
    NQ* = 24;
    Waits* = 0; Comes* = 1; Done* = 2; Failed* = 3; Stopped* = 4;
    OUT = 65536; HEAD = 16384; SAFE = 2097152;

  VAR
    n*, cur*, news*, last*, speed*: INTEGER;   (* how many; the one that comes (-1); how many came whole since the start, the last of them; KB/s *)
    lost: ARRAY 160 OF CHAR;
    url: ARRAY NQ, 1400 OF CHAR; path*, why*: ARRAY NQ, 160 OF CHAR;
    tries, when: ARRAY NQ OF INTEGER;   (* how often the line broke; not before this time again *)
    state*, got*, size*: ARRAY NQ OF INTEGER;   (* size: -1 = the site did not say *)
    adr, host, way: ARRAY 4096 OF CHAR; req: ARRAY 6000 OF CHAR; tls, sent: BOOLEAN; port, conn, ph, redirs, at0: INTEGER;   (* ph: 0 nothing, 1 the head, 2 the body *)
    head: ARRAY HEAD OF CHAR; hn, code: INTEGER;
    out: ARRAY OUT OF CHAR; on, h, since: INTEGER;
    cst, left, line: INTEGER; rest, fin: BOOLEAN;   (* a chunked body, as in Http11 *)
    tLast, tSpeed, nSpeed: INTEGER;
    part: ARRAY 170 OF CHAR;

  (* ---------- words ---------- *)

  PROCEDURE Len(VAR s: ARRAY OF CHAR): INTEGER;
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO INC(i) END
    RETURN i
  END Len;

  PROCEDURE Copy(s: ARRAY OF CHAR; VAR d: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (i < LEN(d) - 1) & (s[i] # 0X) DO d[i] := s[i]; INC(i) END; d[i] := 0X
  END Copy;

  PROCEDURE Add2(VAR d: ARRAY OF CHAR; s: ARRAY OF CHAR);
    VAR i, k: INTEGER;
  BEGIN k := Len(d); i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) & (k < LEN(d) - 1) DO d[k] := s[i]; INC(k); INC(i) END; d[k] := 0X
  END Add2;

  PROCEDURE AddN(VAR d: ARRAY OF CHAR; v: INTEGER);
    VAR t: ARRAY 12 OF CHAR; k, j: INTEGER;
  BEGIN k := 0; IF v < 0 THEN v := 0 END; REPEAT t[k] := CHR(48 + v MOD 10); v := v DIV 10; INC(k) UNTIL v = 0;
    j := Len(d); WHILE (k > 0) & (j < LEN(d) - 1) DO DEC(k); d[j] := t[k]; INC(j) END; d[j] := 0X
  END AddN;

  PROCEDURE Low(c: CHAR): CHAR; BEGIN IF (c >= "A") & (c <= "Z") THEN c := CHR(ORD(c) + 32) END RETURN c END Low;

  PROCEDURE Starts(VAR s: ARRAY OF CHAR; at: INTEGER; w: ARRAY OF CHAR): BOOLEAN;
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(w)) & (w[i] # 0X) & (at + i < LEN(s)) & (Low(s[at + i]) = Low(w[i])) DO INC(i) END
    RETURN (i >= LEN(w)) OR (w[i] = 0X)
  END Starts;

  PROCEDURE Ends*(VAR s: ARRAY OF CHAR; w: ARRAY OF CHAR): BOOLEAN;   (* small or capital alike *)
    VAR a, b: INTEGER;
  BEGIN a := Len(s); b := 0; WHILE (b < LEN(w)) & (w[b] # 0X) DO INC(b) END
    RETURN (a > b) & Starts(s, a - b, w)
  END Ends;

  PROCEDURE Same(VAR a: ARRAY OF CHAR; b: ARRAY OF CHAR): BOOLEAN;
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(a)) & (i < LEN(b)) & (a[i] = b[i]) & (a[i] # 0X) DO INC(i) END
    RETURN (i < LEN(a)) & (i < LEN(b)) & (a[i] = b[i])
  END Same;

  (* ---------- the place of a file ---------- *)

  PROCEDURE Free*(VAR p: ARRAY OF CHAR);   (* a name that nobody has yet: NAME-2.EXT, NAME-3.EXT ... *)
    VAR q, ext: ARRAY 170 OF CHAR; i, k: INTEGER;
  BEGIN
    IF Mesh8.Info(p) >= 0 THEN
      i := Len(p); WHILE (i > 0) & (p[i] # ".") & (p[i] # "/") DO DEC(i) END; ext[0] := 0X;
      IF p[i] = "." THEN k := 0; WHILE p[i + k] # 0X DO ext[k] := p[i + k]; INC(k) END; ext[k] := 0X; p[i] := 0X END;
      k := 2; REPEAT Copy(p, q); Add2(q, "-"); AddN(q, k); Add2(q, ext); INC(k) UNTIL (Mesh8.Info(q) < 0) OR (k > 999);
      Copy(q, p)
    END
  END Free;

  PROCEDURE Place*(VAR name, p: ARRAY OF CHAR);   (* the folder of its kind, the same ones as in the page toor7.local/files; the whole path *)
    VAR d: ARRAY 12 OF CHAR;
  BEGIN
    IF Ends(name, ".mp3") OR Ends(name, ".wav") OR Ends(name, ".flac") OR Ends(name, ".cri") OR Ends(name, ".m4a") OR Ends(name, ".ogg") OR Ends(name, ".aac") THEN d := "/MUSIC"
    ELSIF Ends(name, ".jpg") OR Ends(name, ".jpeg") OR Ends(name, ".png") OR Ends(name, ".gif") OR Ends(name, ".webp") OR Ends(name, ".bmp") THEN d := "/PICTURES"
    ELSIF Ends(name, ".pdf") OR Ends(name, ".epub") OR Ends(name, ".mobi") OR Ends(name, ".djvu") OR Ends(name, ".txt") THEN d := "/BOOKS"
    ELSIF Ends(name, ".mp4") OR Ends(name, ".m4v") OR Ends(name, ".mov") THEN d := "/FILMS"
    ELSIF Ends(name, ".pxp") THEN d := "/UPDATE"
    ELSE d := "/SHARED"
    END;
    Mesh8.MakeDir(d); Copy(d, p); Add2(p, "/"); Add2(p, name)
  END Place;

  PROCEDURE NameOf*(u: ARRAY OF CHAR; VAR nm: ARRAY OF CHAR);   (* the last part of an address, only with safe letters *)
    VAR i, k, j: INTEGER; c: CHAR;

    PROCEDURE Hex(c: CHAR): INTEGER;
      VAR v: INTEGER;
    BEGIN v := -1; IF (c >= "0") & (c <= "9") THEN v := ORD(c) - 48 ELSIF (c >= "a") & (c <= "f") THEN v := ORD(c) - 87 ELSIF (c >= "A") & (c <= "F") THEN v := ORD(c) - 55 END
      RETURN v
    END Hex;

  BEGIN
    i := 0; k := 0; j := 0;
    WHILE (i < LEN(u)) & (u[i] # 0X) & (u[i] # "?") & (u[i] # "#") DO IF u[i] = "/" THEN k := i + 1 END; INC(i) END;
    WHILE (k < i) & (j < LEN(nm) - 1) & (j < 100) DO
      c := u[k];
      IF (c = "%") & (k + 2 < i) & (Hex(u[k + 1]) >= 0) & (Hex(u[k + 2]) >= 0) THEN c := CHR(Hex(u[k + 1]) * 16 + Hex(u[k + 2])); k := k + 2 END;
      IF (c >= "a") & (c <= "z") OR (c >= "A") & (c <= "Z") OR (c >= "0") & (c <= "9") OR (c = ".") OR (c = "-") OR (c = "_") OR (c = "(") OR (c = ")") THEN nm[j] := c; INC(j)
      ELSIF (c = " ") OR (c = "+") THEN nm[j] := " "; INC(j)
      ELSIF (j > 0) & (nm[j - 1] # "_") THEN nm[j] := "_"; INC(j)
      END;
      INC(k)
    END;
    WHILE (j > 0) & ((nm[j - 1] = ".") OR (nm[j - 1] = " ")) DO DEC(j) END; nm[j] := 0X;
    IF (j = 0) OR (nm[0] = ".") THEN Copy("file.bin", nm) END
  END NameOf;

  (* ---------- the list ---------- *)

  PROCEDURE Save;
    VAR f, i: INTEGER;

    PROCEDURE W(f: INTEGER; s: ARRAY OF CHAR; e: INTEGER);
      VAR i: INTEGER;
    BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO File.Write(f, ORD(s[i])); INC(i) END; File.Write(f, e)
    END W;

    PROCEDURE N(f, v: INTEGER);
      VAR s: ARRAY 16 OF CHAR;
    BEGIN s[0] := 0X; IF v < 0 THEN s := "-" ELSE AddN(s, v) END; W(f, s, 9)
    END N;

  BEGIN
    f := File.Create("load.txt");
    IF f >= 0 THEN FOR i := 0 TO n - 1 DO N(f, state[i]); N(f, size[i]); W(f, path[i], 9); W(f, url[i], 10) END; File.Close(f) END
  END Save;

  PROCEDURE Part(i: INTEGER); BEGIN Copy(path[i], part); Add2(part, ".part") END Part;

  PROCEDURE Load;   (* the list of last time: state TAB size TAB path TAB address LF *)
    VAR f, c, k: INTEGER; a, b, p: ARRAY 160 OF CHAR; u: ARRAY 1400 OF CHAR;

    PROCEDURE Piece(f, e: INTEGER; VAR c: INTEGER; VAR s: ARRAY OF CHAR);   (* up to the byte e *)
      VAR k: INTEGER;
    BEGIN
      k := 0; WHILE (c >= 0) & (c # e) & (c # 10) DO IF k < LEN(s) - 1 THEN s[k] := CHR(c); INC(k) END; c := File.Read(f) END; s[k] := 0X;
      IF (c >= 0) & (c = e) THEN c := File.Read(f) END
    END Piece;

    PROCEDURE Val(VAR s: ARRAY OF CHAR): INTEGER;
      VAR k, v: INTEGER;
    BEGIN v := -1; k := 0; WHILE (s[k] >= "0") & (s[k] <= "9") DO IF v < 0 THEN v := 0 END; IF v < 214748364 THEN v := v * 10 + ORD(s[k]) - 48 END; INC(k) END
      RETURN v
    END Val;

  BEGIN
    f := File.Open("load.txt"); n := 0;
    IF f >= 0 THEN
      c := File.Read(f);
      WHILE (c >= 0) & (n < NQ) DO
        Piece(f, 9, c, a); Piece(f, 9, c, b); Piece(f, 9, c, p); Piece(f, 10, c, u);
        IF (p[0] = "/") & (u[0] = "h") THEN
          Copy(p, path[n]); Copy(u, url[n]); state[n] := Val(a); size[n] := Val(b); why[n, 0] := 0X; got[n] := 0;
          IF state[n] = Done THEN k := Mesh8.Bytes(path[n]); IF k >= 0 THEN got[n] := k; INC(n) END   (* what was taken away meanwhile leaves the list too *)
          ELSE Part(n); k := Mesh8.Bytes(part); IF k > 0 THEN got[n] := k END; IF state[n] # Failed THEN state[n] := Stopped END; INC(n)
          END
        END
      END;
      File.Close(f)
    END
  END Load;

  (* ---------- one file ---------- *)

  PROCEDURE Shut;
  BEGIN IF conn >= 0 THEN IF tls THEN Tls8.Close(conn) ELSE Tcp3.Close(conn) END; conn := -1 END
  END Shut;

  PROCEDURE Spill(): BOOLEAN;   (* what waits goes to the stick *)
    VAR k: INTEGER;
  BEGIN k := 0;
    IF (h >= 0) & (on > 0) THEN k := Mesh8.Store(h, out, 0, on); IF k < 0 THEN k := 0 END; got[cur] := got[cur] + k; since := since + k END;
    IF k < on THEN on := 0; k := -1 ELSE on := 0 END;
    IF (k >= 0) & (since >= SAFE) THEN Mesh8.CloseFile(h); h := Mesh8.Append(part); since := 0; IF h < 0 THEN k := -1 END END
    RETURN k >= 0
  END Spill;

  PROCEDURE Lost(VAR w: ARRAY OF CHAR);   (* Toor7-105: why a piece could not be kept; "full" was said even when there was room *)
    VAR k: INTEGER;
  BEGIN k := Mesh8.Room();
    IF (k >= 0) & (k < 2048) THEN IF Mesh8.OnDisk() = 1 THEN Copy("THE DISK IS FULL", w) ELSE Copy("THE STICK IS FULL", w) END
    ELSIF Mesh8.OnDisk() = 1 THEN Copy("THE DISK DID NOT TAKE A PIECE: START TOOR7 AGAIN, IT GOES ON FROM THERE", w)
    ELSE Copy("THE STICK DID NOT TAKE A PIECE: START TOOR7 AGAIN, IT GOES ON FROM THERE", w) END
  END Lost;

  PROCEDURE End(st: INTEGER; w: ARRAY OF CHAR);   (* the one that comes is finished with, well or not *)
  BEGIN
    IF h >= 0 THEN IF Spill() THEN END; IF h >= 0 THEN Mesh8.CloseFile(h) END; h := -1 END; Shut;
    IF cur >= 0 THEN state[cur] := st; Copy(w, why[cur]) END; cur := -1; ph := 0; speed := 0; Save
  END End;

  PROCEDURE Aside(w: ARRAY OF CHAR; ms: INTEGER);   (* the one that comes waits again, for so many ms at least; the others may come meanwhile *)
  BEGIN
    IF h >= 0 THEN IF Spill() THEN END; IF h >= 0 THEN Mesh8.CloseFile(h) END; h := -1 END; Shut;
    Copy(w, why[cur]); state[cur] := Waits; when[cur] := Clock.Ms() + ms; cur := -1; ph := 0; speed := 0
  END Aside;

  PROCEDURE Broke(w: ARRAY OF CHAR);   (* the line broke: again from here, a little later each time *)
  BEGIN
    IF got[cur] + on > at0 + 65536 THEN tries[cur] := 0 END; INC(tries[cur]);
    IF (tries[cur] > 6) OR (w[0] = "c") & (w[1] = "e") & (w[2] = "r") & (w[3] = "t") THEN End(Failed, w)   (* a site that cannot prove who it is does not get better by asking again *)
    ELSE Aside(w, 700 * LSL(1, tries[cur])) END
  END Broke;

  PROCEDURE Split(): BOOLEAN;   (* adr -> tls, host, port, way *)
    VAR i, j: INTEGER; ok: BOOLEAN;
  BEGIN
    ok := TRUE; i := 0; j := 0;
    IF Starts(adr, 0, "https://") THEN tls := TRUE; i := 8; port := 443 ELSIF Starts(adr, 0, "http://") THEN tls := FALSE; i := 7; port := 80 ELSE ok := FALSE END;
    WHILE (adr[i] # 0X) & (adr[i] # "/") & (adr[i] # ":") & (adr[i] # "?") & (adr[i] # "#") & (j < 250) DO host[j] := Low(adr[i]); INC(i); INC(j) END; host[j] := 0X; ok := ok & (j > 0);
    IF adr[i] = ":" THEN INC(i); port := 0; WHILE (adr[i] >= "0") & (adr[i] <= "9") & (port < 100000) DO port := port * 10 + ORD(adr[i]) - 48; INC(i) END END;
    j := 0; IF adr[i] # "/" THEN way[0] := "/"; j := 1 END;
    WHILE (adr[i] # 0X) & (adr[i] # "#") & (j < LEN(way) - 4) DO
      IF adr[i] = " " THEN way[j] := "%"; way[j + 1] := "2"; way[j + 2] := "0"; j := j + 3 ELSE way[j] := adr[i]; INC(j) END; INC(i)
    END;
    way[j] := 0X
    RETURN ok & (port > 0) & (port < 65536)
  END Split;

  PROCEDURE Connect;   (* the request for adr, from the byte got[cur] on *)
    VAR e: ARRAY 3 OF CHAR;
  BEGIN
    e[0] := 0DX; e[1] := 0AX; e[2] := 0X; hn := 0; sent := FALSE; on := 0; conn := -1; ph := 1; tLast := Clock.Ms(); at0 := got[cur];
    IF ~Split() THEN End(Failed, "THIS IS NOT AN ADDRESS OF THE WEB")
    ELSIF tls & ~Http11.Fit() THEN End(Failed, "THE CIPHERS DO NOT WORK ON THIS MACHINE")
    ELSE
      req := "GET "; Add2(req, way); Add2(req, " HTTP/1.1"); Add2(req, e); Add2(req, "Host: "); Add2(req, host);
      IF tls & (port # 443) OR ~tls & (port # 80) THEN Add2(req, ":"); AddN(req, port) END; Add2(req, e);
      Add2(req, "User-Agent: Mozilla/5.0 (Toor7) Nora/53 (own HTTPS, Oberon)"); Add2(req, e); Add2(req, "Accept: */*"); Add2(req, e); Add2(req, "Accept-Encoding: identity"); Add2(req, e);
      IF got[cur] > 0 THEN Add2(req, "Range: bytes="); AddN(req, got[cur]); Add2(req, "-"); Add2(req, e) END;
      Add2(req, "Connection: close"); Add2(req, e); Add2(req, e);
      IF tls THEN conn := Tls8.Open(host, port); IF conn >= 0 THEN Tls8.Send(conn, req, Len(req)); sent := TRUE END ELSE conn := Tcp3.Open(host, port) END;
      IF conn < 0 THEN Broke("THERE IS NO WAY TO THE NET NOW") END
    END
  END Connect;

  PROCEDURE Begin(i: INTEGER);
    VAR k: INTEGER;
  BEGIN
    cur := i; state[i] := Comes; why[i, 0] := 0X; redirs := 0; since := 0; nSpeed := 0; tSpeed := Clock.Ms(); Copy(url[i], adr);
    Part(i); k := Mesh8.Bytes(part); IF k > 0 THEN got[i] := k ELSE got[i] := 0 END;
    IF Host5.HasClock() THEN Cert4.SetNow(Host5.DateTime(0), Host5.DateTime(1), Host5.DateTime(2), Host5.DateTime(3), Host5.DateTime(4)) END;
    Connect
  END Begin;

  PROCEDURE Field(w: ARRAY OF CHAR; VAR v: ARRAY OF CHAR): BOOLEAN;   (* the value of a line of the head *)
    VAR i, k, l: INTEGER; r: BOOLEAN;
  BEGIN
    r := FALSE; i := 0; l := 0; v[0] := 0X; WHILE (l < LEN(w)) & (w[l] # 0X) DO INC(l) END;
    WHILE ~r & (i + l < hn) DO
      IF ((i = 0) OR (head[i - 1] = 0AX)) & Starts(head, i, w) & (head[i + l] = ":") THEN
        r := TRUE; i := i + l + 1; WHILE (i < hn) & (head[i] = " ") DO INC(i) END; k := 0;
        WHILE (i < hn) & (head[i] # 0DX) & (head[i] # 0AX) & (k < LEN(v) - 1) DO v[k] := head[i]; INC(k); INC(i) END; v[k] := 0X
      END;
      INC(i)
    END
    RETURN r
  END Field;

  PROCEDURE Num(VAR s: ARRAY OF CHAR; VAR i: INTEGER): INTEGER;   (* the next number in s; -2: over 2 GB *)
    VAR v: INTEGER;
  BEGIN
    WHILE (s[i] # 0X) & ((s[i] < "0") OR (s[i] > "9")) DO INC(i) END; IF s[i] = 0X THEN v := -1 ELSE v := 0 END;
    WHILE (s[i] >= "0") & (s[i] <= "9") DO IF (v >= 214748364) OR (v = -2) THEN v := -2 ELSE v := v * 10 + ORD(s[i]) - 48 END; INC(i) END
    RETURN v
  END Num;

  PROCEDURE Resolve(VAR loc: ARRAY OF CHAR);   (* the address after a redirect *)
    VAR b: ARRAY 4096 OF CHAR; i, k, s: INTEGER;
  BEGIN
    IF Starts(loc, 0, "http://") OR Starts(loc, 0, "https://") THEN Copy(loc, adr)
    ELSE
      IF tls THEN b := "https:" ELSE b := "http:" END;
      IF (loc[0] = "/") & (loc[1] = "/") THEN Add2(b, loc)
      ELSE
        Add2(b, "//"); Add2(b, host); IF tls & (port # 443) OR ~tls & (port # 80) THEN Add2(b, ":"); AddN(b, port) END;
        IF loc[0] # "/" THEN s := 0; i := 0; WHILE (way[i] # 0X) & (way[i] # "?") DO IF way[i] = "/" THEN s := i END; INC(i) END; k := Len(b); FOR i := 0 TO s DO IF k < LEN(b) - 1 THEN b[k] := way[i]; INC(k) END END; b[k] := 0X END;
        Add2(b, loc)
      END;
      Copy(b, adr)
    END;
    s := 0; i := 0; WHILE (adr[i] # 0X) & (s < 3) DO IF adr[i] = "/" THEN INC(s) END; INC(i) END;   (* after "https://host/": the parts . and .. of the way *)
    k := i; s := i;
    WHILE (adr[i] # 0X) & (adr[i] # "?") & (adr[i] # "#") DO
      IF (i = k) & (adr[i] = ".") & ((adr[i + 1] = "/") OR (adr[i + 1] = 0X)) THEN i := i + 1; IF adr[i] = "/" THEN INC(i) END; k := i
      ELSIF (i = k) & (adr[i] = ".") & (adr[i + 1] = ".") & ((adr[i + 2] = "/") OR (adr[i + 2] = 0X)) THEN i := i + 2; IF adr[i] = "/" THEN INC(i) END; k := i; IF adr[s - 2] # "/" THEN DEC(s) END; WHILE adr[s - 1] # "/" DO DEC(s) END
      ELSE adr[s] := adr[i]; INC(s); IF adr[i] = "/" THEN k := i + 1 END; INC(i)
      END
    END;
    WHILE adr[i] # 0X DO adr[s] := adr[i]; INC(s); INC(i) END; adr[s] := 0X
  END Resolve;

  PROCEDURE Rename0;   (* the address had no real name: the one of the head (Content-Disposition), if there is one *)
    VAR v, nm: ARRAY 200 OF CHAR; i, j: INTEGER; f: ARRAY 160 OF CHAR;
  BEGIN
    j := Len(path[cur]); WHILE (j > 0) & (path[cur, j] # ".") & (path[cur, j] # "/") DO DEC(j) END;
    IF ((path[cur, j] = "/") OR Ends(path[cur], "/file.bin") OR Ends(path[cur], ".php") OR Ends(path[cur], ".aspx")) & (got[cur] = 0) & Field("Content-Disposition", v) THEN
      i := 0; WHILE (v[i] # 0X) & ~Starts(v, i, "filename=") DO INC(i) END;
      IF v[i] # 0X THEN i := i + 9; IF v[i] = 22X THEN INC(i) END; j := 0; WHILE (v[i] # 0X) & (v[i] # 22X) & (v[i] # ";") DO nm[j] := v[i]; INC(j); INC(i) END; nm[j] := 0X;
        IF j > 0 THEN NameOf(nm, v); Place(v, f); Free(f); Copy(f, path[cur]); Part(cur) END
      END
    END;
    j := Len(path[cur]); WHILE (j > 0) & (path[cur, j] # ".") & (path[cur, j] # "/") DO DEC(j) END;
    IF (path[cur, j] = "/") & (got[cur] = 0) & Field("Content-Type", v) THEN   (* still no ending: the one of its kind *)
      f[0] := 0X; IF Starts(v, 0, "image/jpeg") THEN f := ".jpg" ELSIF Starts(v, 0, "image/png") THEN f := ".png" ELSIF Starts(v, 0, "image/webp") THEN f := ".webp" ELSIF Starts(v, 0, "image/gif") THEN f := ".gif"
      ELSIF Starts(v, 0, "audio/mpeg") THEN f := ".mp3" ELSIF Starts(v, 0, "video/mp4") THEN f := ".mp4" ELSIF Starts(v, 0, "application/pdf") THEN f := ".pdf" ELSIF Starts(v, 0, "application/zip") THEN f := ".zip" ELSIF Starts(v, 0, "text/plain") THEN f := ".txt" END;
      IF f[0] # 0X THEN i := 0; INC(j); WHILE path[cur, j] # 0X DO nm[i] := path[cur, j]; INC(i); INC(j) END; nm[i] := 0X; Add2(nm, f); Place(nm, f); Free(f); Copy(f, path[cur]); Part(cur) END
    END
  END Rename0;

  PROCEDURE HeadCame;
    VAR v: ARRAY 4096 OF CHAR; i, from, all, k: INTEGER; w: ARRAY 100 OF CHAR;
  BEGIN
    code := 0; i := 0; WHILE (i < hn) & (head[i] # " ") DO INC(i) END; code := Num(head, i);
    IF (code >= 300) & (code < 400) & Field("Location", v) THEN
      INC(redirs); Shut; IF redirs > 10 THEN End(Failed, "TOO MANY REDIRECTS") ELSE Resolve(v); Connect END
    ELSIF (code = 200) OR (code = 206) THEN
      from := 0; all := -1; cst := 0; left := 0; line := 0; rest := FALSE; fin := FALSE;
      IF Field("Content-Length", v) THEN i := 0; all := Num(v, i) END;
      IF Field("Transfer-Encoding", v) & Starts(v, 0, "chunked") THEN cst := 1; all := -1 END;
      IF (code = 206) & Field("Content-Range", v) THEN i := 0; from := Num(v, i); k := Num(v, i); all := Num(v, i) END;
      IF Field("Content-Type", v) & Starts(v, 0, "text/html") & ~Ends(path[cur], ".html") & ~Ends(path[cur], ".htm") THEN End(Failed, "THE SITE GAVE A PAGE, NOT THE FILE")
      ELSIF all = -2 THEN End(Failed, "THE FILE IS BIGGER THAN 2 GB")
      ELSIF (from # got[cur]) & (from # 0) OR (got[cur] > 0) & (from > 0) & (size[cur] >= 0) & (all # size[cur]) THEN   (* not the same file any more: from the beginning *)
        IF Mesh8.Delete(part) THEN END; got[cur] := 0; Broke("THE FILE CHANGED ON THE SITE")
      ELSE
        IF from = 0 THEN got[cur] := 0; Rename0 END;
        size[cur] := all; k := Mesh8.Room();
        IF (all > 0) & (k >= 0) & ((all - got[cur]) DIV 1024 + 2048 > k) THEN
          w := "NOT ENOUGH ROOM: IT NEEDS "; AddN(w, (all - got[cur]) DIV 1048576 + 1); Add2(w, " MB, FREE ARE "); AddN(w, k DIV 1024); Add2(w, " MB"); End(Failed, w)
        ELSE
          IF got[cur] = 0 THEN h := Mesh8.Create(part) ELSE h := Mesh8.Append(part) END; since := 0; on := 0;
          IF h < 0 THEN End(Failed, "THE FILE CANNOT BE WRITTEN ON THE STICK") ELSE ph := 2; Save; IF (all = 0) OR (all > 0) & (got[cur] = all) THEN fin := TRUE END END
        END
      END
    ELSIF (code = 416) & (got[cur] > 0) THEN IF Mesh8.Delete(part) THEN END; got[cur] := 0; Broke("THE SITE WANTS IT FROM THE BEGINNING")
    ELSE
      w := "THE SITE DOES NOT GIVE IT: ANSWER "; AddN(w, code); IF (code = 429) OR (code >= 500) THEN Broke(w) ELSE End(Failed, w) END
    END
  END HeadCame;

  PROCEDURE Keep(b: INTEGER);   (* a byte of the file *)
  BEGIN out[on] := CHR(b); INC(on); IF on = OUT THEN IF ~Spill() THEN Lost(lost); End(Failed, lost) END END
  END Keep;

  PROCEDURE Body(b: INTEGER);
    VAR d: INTEGER; c: CHAR;
  BEGIN
    IF cst = 0 THEN Keep(b); IF (cur >= 0) & (size[cur] >= 0) & (got[cur] + on >= size[cur]) THEN fin := TRUE END
    ELSIF cst = 1 THEN
      c := Low(CHR(b)); d := -1; IF (c >= "0") & (c <= "9") THEN d := ORD(c) - 48 ELSIF (c >= "a") & (c <= "f") THEN d := ORD(c) - 87 END;
      IF b = 10 THEN rest := FALSE; line := 0; IF left = 0 THEN cst := 4 ELSE cst := 2 END
      ELSIF rest OR (d < 0) OR (left >= 134217728) THEN rest := TRUE
      ELSE left := left * 16 + d
      END
    ELSIF cst = 2 THEN DEC(left); IF left = 0 THEN cst := 3 END; Keep(b)
    ELSIF cst = 3 THEN IF b = 10 THEN cst := 1; left := 0 END
    ELSIF b = 10 THEN IF line = 0 THEN fin := TRUE END; line := 0
    ELSIF b # 13 THEN INC(line)
    END
  END Body;

  PROCEDURE Whole;   (* all of it came: the name without .part *)
    VAR i, k: INTEGER; p: ARRAY 160 OF CHAR;
  BEGIN
    i := cur;
    IF ~Spill() THEN Lost(lost); End(Failed, lost)
    ELSE
      Mesh8.CloseFile(h); h := -1; k := Mesh8.Bytes(part);
      IF k # got[i] THEN End(Failed, "THE STICK DID NOT KEEP IT WHOLE")
      ELSE
        Copy(path[i], p); Free(p); Copy(p, path[i]);
        IF Mesh8.Rename(part, p) THEN size[i] := got[i]; INC(news); last := i; End(Done, "") ELSE End(Failed, "IT CAME, BUT COULD NOT BE GIVEN ITS NAME") END
      END
    END
  END Whole;

  PROCEDURE Poll*(ms: INTEGER);   (* in every frame, for so many ms at most *)
    VAR t0, b, k, s: INTEGER; w: ARRAY 160 OF CHAR;
  BEGIN
    IF cur < 0 THEN
      b := -1; FOR k := n - 1 TO 0 BY -1 DO IF (state[k] = Waits) & (Clock.Ms() - when[k] >= 0) & ((b < 0) OR ~Starts(path[b], 0, "/UPDATE/") OR Starts(path[k], 0, "/UPDATE/")) THEN b := k END END;   (* the first of them; a new Toor7 before all *)
      IF b >= 0 THEN Begin(b) END
    ELSIF ph > 0 THEN
      t0 := Clock.Ms(); IF tls THEN Tls8.Poll ELSE Tcp3.Poll; IF ~sent & (Tcp3.State(conn) = Tcp3.Opened) THEN Tcp3.Send(conn, req, Len(req)); sent := TRUE END END;
      k := 0; b := 0;
      WHILE (b >= 0) & (cur >= 0) & (ph > 0) & ~((ph = 2) & fin) DO
        IF tls THEN b := Tls8.Get(conn) ELSE b := Tcp3.Get(conn) END;
        IF b >= 0 THEN INC(k);
          IF ph = 2 THEN Body(b)
          ELSIF hn >= HEAD THEN End(Failed, "THE HEAD OF THE ANSWER IS TOO LONG")
          ELSE head[hn] := CHR(b); INC(hn); IF (b = 10) & (hn >= 4) & (head[hn - 2] = 0DX) & (head[hn - 3] = 0AX) & (head[hn - 4] = 0DX) THEN HeadCame END
          END;
          IF k MOD 4096 = 0 THEN IF Clock.Ms() - t0 >= ms THEN b := -1 ELSIF tls THEN IF Tls8.Avail(conn) < 1024 THEN Tls8.Poll END END END
        END
      END;
      IF k > 0 THEN tLast := Clock.Ms(); nSpeed := nSpeed + k END;
      IF Clock.Ms() - tSpeed >= 1000 THEN speed := FLOOR(FLT(nSpeed) / 1.024 / FLT(Clock.Ms() - tSpeed)); nSpeed := 0; tSpeed := Clock.Ms() END;
      IF (cur >= 0) & (ph = 2) & fin THEN Whole
      ELSIF (cur >= 0) & ((ph = 1) OR (ph = 2)) & (conn >= 0) THEN
        IF tls THEN s := Tls8.State(conn); IF (s = Tls8.Failed) OR (s = Tls8.Closed) & (Tls8.Avail(conn) = 0) THEN s := -1 END; Tls8.Error(conn, w)
        ELSE s := Tcp3.State(conn); IF s = Tcp3.Closed THEN Tcp3.Poll END;   (* the last bytes may have come between Get and State *)
          IF (s = Tcp3.Failed) OR (s = Tcp3.Closed) & (Tcp3.Avail(conn) = 0) THEN s := -1 END; Tcp3.Error(conn, w) END;
        IF s = -1 THEN
          IF (ph = 2) & (cst = 0) & (size[cur] < 0) & (w[0] = 0X) THEN Whole   (* no length was given: the end of the line is the end of the file *)
          ELSIF w[0] # 0X THEN Broke(w) ELSE Broke("THE LINE BROKE") END
        ELSIF Clock.Ms() - tLast > 25000 THEN Broke("NOTHING CAME FOR 25 S")
        END
      END
    END
  END Poll;

  (* ---------- for the others ---------- *)

  PROCEDURE Find*(p: ARRAY OF CHAR): INTEGER;   (* the last one with this path; -1 *)
    VAR i: INTEGER;
  BEGIN i := n - 1; WHILE (i >= 0) & ~Same(path[i], p) DO DEC(i) END
    RETURN i
  END Find;

  PROCEDURE Out(i: INTEGER);   (* i leaves the list *)
    VAR k: INTEGER;
  BEGIN
    FOR k := i TO n - 2 DO Copy(url[k + 1], url[k]); Copy(path[k + 1], path[k]); Copy(why[k + 1], why[k]); state[k] := state[k + 1]; got[k] := got[k + 1]; size[k] := size[k + 1]; tries[k] := tries[k + 1]; when[k] := when[k + 1] END;
    DEC(n); IF cur > i THEN DEC(cur) END; IF last > i THEN DEC(last) ELSIF last = i THEN last := -1 END
  END Out;

  PROCEDURE Stop*(i: INTEGER);   (* it stays in the list; what came stays too *)
  BEGIN IF (i >= 0) & (i < n) THEN IF i = cur THEN End(Stopped, "") ELSIF state[i] = Waits THEN state[i] := Stopped; Save END END
  END Stop;

  PROCEDURE Go*(i: INTEGER);   (* on again *)
  BEGIN IF (i >= 0) & (i < n) & (state[i] >= Failed) THEN state[i] := Waits; why[i, 0] := 0X; tries[i] := 0; when[i] := Clock.Ms(); Save END
  END Go;

  PROCEDURE Drop*(i: INTEGER);   (* out of the list; a file that did not come whole goes too, a whole one stays on the stick *)
  BEGIN
    IF (i >= 0) & (i < n) THEN
      IF i = cur THEN End(Stopped, "") END; IF state[i] # Done THEN Part(i); IF Mesh8.Delete(part) THEN END END;
      Out(i); Save
    END
  END Drop;

  PROCEDURE Add*(u, p: ARRAY OF CHAR): INTEGER;   (* address u into the file p; its number in the list, -1 = no room, or it is there already and comes *)
    VAR i, r: INTEGER;
  BEGIN
    r := Find(p); IF r >= 0 THEN IF state[r] = Done THEN Out(r); r := -1 ELSE Copy(u, url[r]); Go(r) END END;
    IF r < 0 THEN
      IF n = NQ THEN i := 0; WHILE (i < n) & (state[i] # Done) DO INC(i) END; IF i < n THEN Out(i) END END;   (* the oldest that is whole makes room *)
      IF (n < NQ) & (LEN(u) > 0) THEN Copy(u, url[n]); Copy(p, path[n]); why[n, 0] := 0X; state[n] := Waits; got[n] := 0; size[n] := -1; tries[n] := 0; when[n] := Clock.Ms(); r := n; INC(n); Save END
    END;
    IF (r >= 0) & (cur >= 0) & (cur # r) & Starts(path[r], 0, "/UPDATE/") THEN Aside("", 0) END   (* a new Toor7 does not wait for a film *)
    RETURN r
  END Add;

  PROCEDURE Fetch*(u: ARRAY OF CHAR; VAR p: ARRAY OF CHAR): INTEGER;   (* the same, into the folder of its kind; p = the path *)
    VAR nm: ARRAY 120 OF CHAR;
  BEGIN NameOf(u, nm); Place(nm, p); IF Find(p) < 0 THEN Free(p) END
    RETURN Add(u, p)
  END Fetch;

  PROCEDURE Busy*(): BOOLEAN; BEGIN RETURN cur >= 0 END Busy;

  PROCEDURE Hold*; BEGIN tLast := Clock.Ms() END Hold;   (* a film needs the line: nobody looked at the download now, and it did not fall silent *)

  PROCEDURE Start*; BEGIN Load END Start;   (* once, when the files can be read *)

  PROCEDURE Percent*(i: INTEGER): INTEGER;   (* 0 .. 100, -1 = not known *)
    VAR r, g: INTEGER;
  BEGIN r := -1; g := got[i]; IF i = cur THEN g := g + on END; IF size[i] > 0 THEN r := FLOOR(FLT(g) * 100.0 / FLT(size[i])); IF r > 100 THEN r := 100 END ELSIF state[i] = Done THEN r := 100 END
    RETURN r
  END Percent;

  PROCEDURE Here*(i: INTEGER): INTEGER;   (* bytes that came *)
    VAR g: INTEGER;
  BEGIN g := got[i]; IF i = cur THEN g := g + on END
    RETURN g
  END Here;

BEGIN n := 0; cur := -1; news := 0; last := -1; speed := 0; ph := 0; h := -1; conn := -1; on := 0; hn := 0; since := 0
END Load1.
