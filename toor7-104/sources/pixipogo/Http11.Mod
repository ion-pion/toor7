MODULE Http11;  (* Toor7-100 (25 Dec 2026): ToSink: the body of the next AskWeb goes, byte by byte, to a procedure (a film, Reel1); Allow says how many bytes may
     come (0: the connection waits); Sunk says how it goes. The clock is no longer asked for every byte.
   Toor7-98 (24 Dec 2026): ToFile: the body of the next AskWeb goes straight into a file, of any size (a song, a book), as it comes;
     Got says how much is here. The words for what went wrong no longer speak of the phone.
   HTTP 11 (2 Dec 2026, Ozana Solo 24): on Gz2 (a page too big is cut, not refused).
   HTTP 10 (2 Dec 2026, Ozana Solo 23): she asks the sites for their pages packed (Accept-Encoding:
     gzip, deflate) and unpacks them herself (Gz1): CNN came in 3.3 s, most of it the bytes of a page sent unpacked. Took
     says where the time of the last answer went (the first byte, the whole, the bytes over the net and unpacked).
   HTTP 9 (1 Dec 2026, Ozana Solo 7): Http 8 on Tls 8 (P-384 too) and Cert 4.
   HTTP 8: HTTP 8 (1 Dec 2026, Ozana Solo 3): Http 7 on Tls 7 (P-256 too) and Cert 3.
   HTTP 7: HTTP 7 (1 Dec 2026, Ozana Solo 2): quicker. Pion: "if the pages do not load almost at once, nobody cares".
     - The connection is kept (Connection: keep-alive): the end of an answer is known from Content-Length or the last
       chunk, so the next request to the same site (the pictures, the next page, a redirect) goes on the same
       connection, without a new TCP and TLS handshake. Kept 20 s; if the server closed it meanwhile, once again anew.
     - On Tls 6 (TLS 1.2 too) and Cert 2 (chains remembered).
   HTTP 6: HTTP 6 (1 Dec 2026, Ozana Solo): Http5 with SetSolo. Pion: "can't we make the browser stand alone,
     that she can go only by herself?". With SetSolo(TRUE) nothing goes the phone's way: where her own HTTPS cannot,
     the page fails and says why in plain words (TLS 1.2 only, HelloRetryRequest, no answer ...).
   Http5: *)  (* HTTP 5 (1 Dec 2026): everything over her own HTTPS. Pion: "1 2 3 in order" -> 2.
     Besides the pages (net.txt's way: net.html, net-ok.txt), now also what went through the window's Web1 files:
     the pictures, the searches of films (JSON), the downloads and the forms (POST). AskWeb answers exactly as the window
     did: web.dat (the bytes as they came) and web-ok.txt "1 ID CODE SIZE" or "0 ID WHY". Up to 4 MB, as the window.
     Cookies: the Set-Cookie of a site are kept (name=value, for its host or its Domain) and sent back to it, as the
     window's CookieManager did, so forms with a session work. Over Tls 5 (ChaCha20 or AES-GCM).
     When her own way cannot, the request goes to the window as before (net.txt or web.txt).
   HTTP 4 (1 Dec 2026): Http 3 on Tls 4 and Tcp 3 (after 5 or 6 pages, "no free connection": fixed in Tcp 3).
   HTTP 3 (1 Dec 2026): on Tls 3, which checks the certificates (Cert4). When a certificate does not
     pass, the page goes the phone's way and Why() says what was wrong (Nora 22 shows it). SetNow gives Cert4 the date.
   HTTP 2 (1 Dec 2026): Http 1 on Tls 2 and Cifru 2 (no RECORDs, for OLL), and it tells more:
     - the first time, Cifru 2 checks itself on the published vectors (SelfTest); if a number comes out wrong on the
       phone, the pages go the phone's way and Why() says which test (Nora 20 shows it);
     - "no free connection" now says what the TLS and TCP slots were doing.
   HTTP 1 (1 Dec 2026): a page fetched by Ozana herself, over her own TLS (Tls8) or plain TCP (Tcp3).
     It answers exactly as the window did for net.txt, so Nora does not see the difference:
       net.html      the page, in UTF-8 (text/plain inside <pre>)
       net-ok.txt    "1 ID CODE FINAL-URL"  or  "0 ID WHY ..."
     It follows up to 9 redirects, reads chunked answers, turns ISO-8859-1 / Windows-1252 letters into UTF-8.
     When her own HTTPS cannot talk with a server (e.g. one that knows only AES, not yet here), she hands the address
     to the window as before (net.txt + net-go: the phone's HTTPS), so the page still comes. Via() says which way.
     The certificate is NOT checked yet (step 4).  Pion & Claude, 1.12.2026 *)

  IMPORT File, Clock, Tcp3, Tls8, Cipher3, Cert4, Aes1, Gz2;

  CONST
    MAX = 4194304;   (* the biggest answer kept (as the window) *)
    NCK = 64;   (* cookies kept *)
    idle = 0; waiting = 1;
    Own* = 1; Phone* = 2;   (* Via() *)

    SINK = 1000000;   (* in fh: the body goes to "sink" *)

  TYPE Sink* = PROCEDURE(b: INTEGER);

  VAR
    sink, sinkNext: Sink; sunk, sunkNext: BOOLEAN; sSt, allow, rFrom, rAll: INTEGER;   (* Toor7-100; sSt: 0 no, 1 asked, 2 it comes, 3 all came, 4 no *)
    st, id, conn, port, redirs, via, tStart, n: INTEGER;
    tFirst, tAll, nWire, nBody: INTEGER;   (* the last answer: ms to its first byte, ms to the whole; bytes over the net, unpacked *)
    zb: ARRAY MAX OF CHAR;   (* a page unpacked *)
    tls, reqSent: BOOLEAN;
    url, host, path: ARRAY 2048 OF CHAR;
    ans: ARRAY MAX OF CHAR;   (* the answer as it came: head and body *)
    req: ARRAY 4096 OF CHAR;
    why: ARRAY 160 OF CHAR;
    solo: BOOLEAN;   (* Ozana Solo: never the phone's way *)
    kept, kTls, reused: BOOLEAN; kHost: ARRAY 256 OF CHAR; kPort, tKept: INTEGER;   (* the connection kept for the next request *)
    extra, reqExtra: ARRAY 1200 OF CHAR;   (* more header lines for the next request, | between them (Tub1: YouTube) *)
    headB, bodyLen: INTEGER;   (* where the body starts (-1: not yet); its length: >= 0, -2 chunked, -1 until the close *)
    selfTest: INTEGER;
    web, post: BOOLEAN;   (* a Web1 request (AskWeb): bytes as they come, into web.dat; POST with the body of web-body.txt *)
    ctype: ARRAY 200 OF CHAR;
    body: ARRAY 16000 OF CHAR; bodyN: INTEGER;
    ckDom: ARRAY NCK OF ARRAY 100 OF CHAR; ckNV: ARRAY NCK OF ARRAY 400 OF CHAR; nck: INTEGER;
    toFile, nextFile: ARRAY 160 OF CHAR;   (* where the body goes ("": into web.dat or net.html, through ans) *)
    fh, got, size, left, cst, line, fCode, tLast: INTEGER; fin, rest, seen: BOOLEAN;   (* the file open (-1: not yet); its bytes so far; of how many (-1: not said); see Body *)
    checked: BOOLEAN;   (* -1 = not yet; 0 = Cipher3 and Cert4 are right on this machine; else the test that went wrong (1-5 Cipher3, 6-8 Cert4) *)

  (* ---------- strings ---------- *)

  PROCEDURE Len(VAR s: ARRAY OF CHAR): INTEGER;
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO INC(i) END
    RETURN i
  END Len;

  PROCEDURE Copy(src: ARRAY OF CHAR; VAR d: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(d) - 1) & (i < LEN(src)) & (src[i] # 0X) DO d[i] := src[i]; INC(i) END; d[i] := 0X
  END Copy;

  PROCEDURE Add(VAR d: ARRAY OF CHAR; s: ARRAY OF CHAR);
    VAR i, j: INTEGER;
  BEGIN
    i := Len(d); j := 0;
    WHILE (j < LEN(s)) & (s[j] # 0X) & (i < LEN(d) - 1) DO d[i] := s[j]; INC(i); INC(j) END; d[i] := 0X
  END Add;

  PROCEDURE AddInt(VAR d: ARRAY OF CHAR; x: INTEGER);
    VAR t: ARRAY 12 OF CHAR; s: ARRAY 12 OF CHAR; i, j: INTEGER;
  BEGIN
    IF x < 0 THEN Add(d, "-"); x := -x END;
    i := 0; REPEAT t[i] := CHR(ORD("0") + x MOD 10); x := x DIV 10; INC(i) UNTIL x = 0;
    j := 0; WHILE i > 0 DO DEC(i); s[j] := t[i]; INC(j) END; s[j] := 0X; Add(d, s)
  END AddInt;

  PROCEDURE Low(c: CHAR): CHAR;
  BEGIN IF (c >= "A") & (c <= "Z") THEN c := CHR(ORD(c) + 32) END
    RETURN c
  END Low;

  PROCEDURE Starts(VAR s: ARRAY OF CHAR; p: ARRAY OF CHAR): BOOLEAN;   (* small or capital alike *)
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(p)) & (p[i] # 0X) & (Low(s[i]) = Low(p[i])) DO INC(i) END
    RETURN (i >= LEN(p)) OR (p[i] = 0X)
  END Starts;

  PROCEDURE Same(VAR a: ARRAY OF CHAR; b: ARRAY OF CHAR): BOOLEAN;
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (a[i] # 0X) & (a[i] = b[i]) DO INC(i) END
    RETURN a[i] = b[i]
  END Same;

  PROCEDURE Strn(VAR a: ARRAY OF CHAR; b: ARRAY OF CHAR; n: INTEGER): BOOLEAN;   (* the first n letters alike *)
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < n) & (a[i] = b[i]) & (a[i] # 0X) DO INC(i) END
    RETURN (i = n) OR (a[i] = b[i])
  END Strn;

  PROCEDURE EndsWith(VAR a: ARRAY OF CHAR; b: ARRAY OF CHAR): BOOLEAN;
    VAR la, lb, i: INTEGER; r: BOOLEAN;
  BEGIN
    la := Len(a); lb := 0; WHILE b[lb] # 0X DO INC(lb) END;
    r := la >= lb; i := 0; WHILE r & (i < lb) DO IF a[la - lb + i] # b[i] THEN r := FALSE END; INC(i) END
    RETURN r
  END EndsWith;

  (* ---------- the address ---------- *)

  PROCEDURE Split(VAR u: ARRAY OF CHAR): BOOLEAN;   (* u -> tls, host, port, path *)
    VAR i, j: INTEGER; ok: BOOLEAN;
  BEGIN
    ok := TRUE;
    IF Starts(u, "https://") THEN tls := TRUE; i := 8; port := 443
    ELSIF Starts(u, "http://") THEN tls := FALSE; i := 7; port := 80
    ELSE ok := FALSE; i := 0
    END;
    IF ok THEN
      j := 0;
      WHILE (u[i] # 0X) & (u[i] # "/") & (u[i] # ":") & (u[i] # "?") & (u[i] # "#") & (j < LEN(host) - 1) DO
        host[j] := Low(u[i]); INC(i); INC(j)
      END;
      host[j] := 0X; ok := j > 0;
      IF u[i] = ":" THEN
        INC(i); port := 0; WHILE (u[i] >= "0") & (u[i] <= "9") DO port := port * 10 + ORD(u[i]) - ORD("0"); INC(i) END
      END;
      j := 0; IF u[i] # "/" THEN path[0] := "/"; j := 1 END;
      WHILE (u[i] # 0X) & (u[i] # "#") & (j < LEN(path) - 1) DO
        IF u[i] = " " THEN path[j] := "%"; path[j + 1] := "2"; path[j + 2] := "0"; j := j + 3 ELSE path[j] := u[i]; INC(j) END;
        INC(i)
      END;
      path[j] := 0X
    END
    RETURN ok
  END Split;

  PROCEDURE Resolve(VAR loc: ARRAY OF CHAR);   (* the Location of a redirect, against url -> url *)
    VAR b: ARRAY 2048 OF CHAR; i, k, slash: INTEGER;
  BEGIN
    IF Starts(loc, "http://") OR Starts(loc, "https://") THEN Copy(loc, url)
    ELSE
      IF tls THEN b := "https://" ELSE b := "http://" END;
      IF (loc[0] = "/") & (loc[1] = "/") THEN
        IF tls THEN b := "https:" ELSE b := "http:" END; Add(b, loc)
      ELSE
        Add(b, host); IF (tls & (port # 443)) OR (~tls & (port # 80)) THEN Add(b, ":"); AddInt(b, port) END;
        IF loc[0] = "/" THEN Add(b, loc)
        ELSE   (* relative to the folder of the path *)
          k := Len(b); i := 0; slash := 0;
          WHILE (path[i] # 0X) & (path[i] # "?") DO IF path[i] = "/" THEN slash := i END; INC(i) END;
          FOR i := 0 TO slash DO b[k + i] := path[i] END; b[k + slash + 1] := 0X; Add(b, loc)
        END
      END;
      Copy(b, url)
    END
  END Resolve;

  (* ---------- the answer ---------- *)

  PROCEDURE Answer(s: ARRAY OF CHAR);   (* net-ok.txt *)
    VAR h, i: INTEGER;
  BEGIN
    IF sunk THEN IF (s[0] = "1") & (fCode >= 200) & (fCode < 300) THEN sSt := 3 ELSE sSt := 4 END; h := -1
    ELSIF web THEN h := File.Create("web-ok.txt") ELSE h := File.Create("net-ok.txt") END;
    IF h >= 0 THEN
      i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO File.Write(h, ORD(s[i]) MOD 256); INC(i) END;
      File.Write(h, 10); File.Close(h)
    END
  END Answer;

  PROCEDURE Fail(w: ARRAY OF CHAR);
    VAR s: ARRAY 300 OF CHAR;
  BEGIN IF sunk THEN Copy(w, why) END; s := "0 "; AddInt(s, id); Add(s, " "); Add(s, w); Answer(s); st := idle
  END Fail;

  PROCEDURE PhoneWay;   (* her own HTTPS could not: the window fetches it, the old way *)
    VAR h, i: INTEGER; s: ARRAY 2100 OF CHAR;
  BEGIN
    via := Phone;
    IF web THEN h := File.Create("web.txt") ELSE h := File.Create("net.txt") END;
    IF h >= 0 THEN
      s := ""; AddInt(s, id);
      IF web & post THEN Add(s, " POST ") ELSIF web THEN Add(s, " GET ") ELSE Add(s, " ") END;
      Add(s, url); IF web & post THEN Add(s, " "); Add(s, ctype) END;
      i := 0; WHILE s[i] # 0X DO File.Write(h, ORD(s[i]) MOD 256); INC(i) END; File.Write(h, 10); File.Close(h);
      IF web & post THEN h := File.Create("web-body.txt"); IF h >= 0 THEN FOR i := 0 TO bodyN - 1 DO File.Write(h, ORD(body[i]) MOD 256) END; File.Close(h) END END;
      IF web THEN h := File.Create("web-go") ELSE h := File.Create("net-go") END;
      IF h >= 0 THEN File.Write(h, 49); File.Close(h) END
    END;
    st := idle
  END PhoneWay;


  PROCEDURE HeadEnd(): INTEGER;   (* where the body starts (after CR LF CR LF), or -1 *)
    VAR i, r: INTEGER;
  BEGIN
    r := -1; i := 0;
    WHILE (r < 0) & (i + 3 < n) DO
      IF (ans[i] = 0DX) & (ans[i + 1] = 0AX) & (ans[i + 2] = 0DX) & (ans[i + 3] = 0AX) THEN r := i + 4 END;
      INC(i)
    END
    RETURN r
  END HeadEnd;

  PROCEDURE Header(name: ARRAY OF CHAR; hEnd: INTEGER; VAR v: ARRAY OF CHAR): BOOLEAN;   (* the value of a header *)
    VAR i, j, k: INTEGER; found: BOOLEAN;
  BEGIN
    found := FALSE; i := 0; v[0] := 0X;
    WHILE ~found & (i < hEnd) DO
      IF (i = 0) OR (ans[i - 1] = 0AX) THEN
        k := 0; WHILE (name[k] # 0X) & (Low(ans[i + k]) = Low(name[k])) DO INC(k) END;
        IF (name[k] = 0X) & (ans[i + k] = ":") THEN
          found := TRUE; j := i + k + 1; WHILE ans[j] = " " DO INC(j) END; k := 0;
          WHILE (ans[j] # 0DX) & (ans[j] # 0AX) & (k < LEN(v) - 1) DO v[k] := ans[j]; INC(k); INC(j) END; v[k] := 0X
        END
      END;
      INC(i)
    END
    RETURN found
  END Header;

  PROCEDURE Has(VAR s: ARRAY OF CHAR; p: ARRAY OF CHAR): BOOLEAN;   (* p inside s, small or capital alike *)
    VAR i, k: INTEGER; r: BOOLEAN;
  BEGIN
    r := FALSE; i := 0;
    WHILE ~r & (s[i] # 0X) DO
      k := 0; WHILE (p[k] # 0X) & (s[i + k] # 0X) & (Low(s[i + k]) = Low(p[k])) DO INC(k) END;
      IF p[k] = 0X THEN r := TRUE END; INC(i)
    END
    RETURN r
  END Has;

  PROCEDURE Explain;   (* why, said plainly, for Solo *)
    VAR w: ARRAY 160 OF CHAR;
  BEGIN
    IF Has(why, "alert 070") OR Has(why, "neither TLS") THEN
      Copy("the site speaks only an old TLS (1.0 or 1.1), Ozana speaks 1.3 and 1.2", w)
    ELSIF Has(why, "alert 040") OR Has(why, "another cipher") THEN
      Copy("the site and Ozana found no cipher both know", w)
    ELSIF Has(why, "HelloRetryRequest") OR Has(why, "another key") THEN
      IF Has(why, "HelloRetryRequest") THEN Copy("the site wants another key (not x25519), not known yet", w) ELSE Copy(why, w) END
    ELSIF Has(why, "alert 042") OR Has(why, "alert 043") OR Has(why, "alert 045") OR Has(why, "alert 046") OR Has(why, "alert 048") THEN
      Copy("the site did not like her certificate talk", w)
    ELSE Copy(why, w)
    END;
    Copy(w, why)
  END Explain;

  PROCEDURE SoloFail;
  BEGIN Explain; Fail(why)
  END SoloFail;

  PROCEDURE ToPhone;   (* Solo: no phone's way, the page fails and says why *)
  BEGIN IF solo THEN SoloFail ELSE PhoneWay END
  END ToPhone;

  PROCEDURE Unchunk(from: INTEGER): INTEGER;   (* the chunked body made whole, in place from ans[from]; its length *)
    VAR r, w, size, d: INTEGER; c: CHAR; more: BOOLEAN;
  BEGIN
    r := from; w := from; more := TRUE;
    WHILE more & (r < n) DO
      size := 0; c := ans[r]; d := 0;
      WHILE (r < n) & (d >= 0) DO
        c := ans[r];
        IF (c >= "0") & (c <= "9") THEN d := ORD(c) - ORD("0")
        ELSIF (Low(c) >= "a") & (Low(c) <= "f") THEN d := ORD(Low(c)) - ORD("a") + 10
        ELSE d := -1
        END;
        IF d >= 0 THEN size := size * 16 + d; INC(r) END
      END;
      WHILE (r < n) & (ans[r] # 0AX) DO INC(r) END; INC(r);   (* the end of the size line *)
      IF size = 0 THEN more := FALSE
      ELSE
        WHILE (size > 0) & (r < n) DO ans[w] := ans[r]; INC(w); INC(r); DEC(size) END;
        r := r + 2   (* CR LF *)
      END
    END
    RETURN w - from
  END Unchunk;

  (* ---------- cookies ---------- *)

  PROCEDURE KeepCookies(hEnd: INTEGER);   (* every Set-Cookie of the head: name=value, for its Domain or this host *)
    VAR i, k, j, c: INTEGER; nv: ARRAY 400 OF CHAR; dom: ARRAY 100 OF CHAR; line: ARRAY 1200 OF CHAR;
  BEGIN
    i := 0;
    WHILE i < hEnd DO
      IF ((i = 0) OR (ans[i - 1] = 0AX)) & (Low(ans[i]) = "s") & (Low(ans[i + 3]) = "-") & (Low(ans[i + 4]) = "c") & (Low(ans[i + 10]) = ":") THEN
        k := i + 11; WHILE ans[k] = " " DO INC(k) END;
        j := 0; WHILE (ans[k] # 0DX) & (ans[k] # 0AX) & (j < LEN(line) - 1) DO line[j] := ans[k]; INC(j); INC(k) END; line[j] := 0X;
        j := 0; WHILE (line[j] # 0X) & (line[j] # ";") & (j < LEN(nv) - 1) DO nv[j] := line[j]; INC(j) END; nv[j] := 0X;
        dom[0] := "!"; c := 0; WHILE (host[c] # 0X) & (c < LEN(dom) - 2) DO dom[c + 1] := host[c]; INC(c) END; dom[c + 1] := 0X;   (* "!": this host only *)
        j := 0; WHILE line[j] # 0X DO
          IF (Low(line[j]) = "d") & (Low(line[j + 1]) = "o") & (Low(line[j + 2]) = "m") & (Low(line[j + 3]) = "a") & (Low(line[j + 4]) = "i")
             & (Low(line[j + 5]) = "n") & (line[j + 6] = "=") & ((j = 0) OR (line[j - 1] = " ") OR (line[j - 1] = ";")) THEN
            k := j + 7; IF line[k] = "." THEN INC(k) END; c := 0;
            WHILE (line[k] # 0X) & (line[k] # ";") & (c < LEN(dom) - 1) DO dom[c] := Low(line[k]); INC(c); INC(k) END; dom[c] := 0X
          END;
          INC(j)
        END;
        c := 0; WHILE (nv[c] # 0X) & (nv[c] # "=") DO INC(c) END;   (* the same name for the same domain: replaced *)
        k := 0;
        WHILE (k < nck) & ~(Same(ckDom[k], dom) & (Strn(ckNV[k], nv, c + 1))) DO INC(k) END;
        IF (k = nck) & (nck < NCK) THEN INC(nck) END;
        IF k < NCK THEN Copy(dom, ckDom[k]); Copy(nv, ckNV[k]) END
      END;
      INC(i)
    END
  END KeepCookies;

  PROCEDURE CookieLine(crlf: ARRAY OF CHAR);   (* "Cookie: a=1; b=2" for this host *)
    VAR k, hl, dl, j: INTEGER; first, fits: BOOLEAN;
  BEGIN
    first := TRUE; hl := Len(host);
    FOR k := 0 TO nck - 1 DO
      dl := Len(ckDom[k]);
      IF ckDom[k][0] = "!" THEN   (* a cookie of this host only *)
        fits := (dl = hl + 1); j := 0; WHILE fits & (j < hl) DO IF ckDom[k][j + 1] # host[j] THEN fits := FALSE END; INC(j) END
      ELSE fits := Same(ckDom[k], host) OR (hl > dl) & (host[hl - dl - 1] = ".") & EndsWith(host, ckDom[k])
      END;
      IF fits & (Len(req) + Len(ckNV[k]) < LEN(req) - 400) THEN
        IF first THEN Add(req, "Cookie: "); first := FALSE ELSE Add(req, "; ") END;
        Add(req, ckNV[k])
      END
    END;
    IF ~first THEN Add(req, crlf) END
  END CookieLine;

  PROCEDURE Plain(b, len: INTEGER): INTEGER;   (* the body ans[b .. b + len), unpacked if it came packed: its length; -1 *)
    VAR v: ARRAY 64 OF CHAR; out, i: INTEGER;
  BEGIN
    tAll := Clock.Ms() - tStart; nWire := n; nBody := len;
    IF (len > 0) & Header("Content-Encoding", b, v) & (Has(v, "gzip") OR Has(v, "deflate")) THEN
      IF Gz2.Unpack(ans, b, len, zb, out) THEN
        IF out > MAX - b THEN out := MAX - b END;
        FOR i := 0 TO out - 1 DO ans[b + i] := zb[i] END; len := out; nBody := out
      ELSE why := "the packed page: "; Add(why, Gz2.why); len := -1
      END
    END
    RETURN len
  END Plain;

  PROCEDURE Took*(VAR first, all, wire, body: INTEGER);   (* the last answer: ms to the first byte, ms to the whole; bytes *)
  BEGIN first := tFirst; all := tAll; wire := nWire; body := nBody
  END Took;

  PROCEDURE Done;   (* the whole answer is in ans[0 .. n - 1] *)
    VAR b, code, i, len, h, c: INTEGER; v: ARRAY 2048 OF CHAR; ct: ARRAY 200 OF CHAR; s: ARRAY 2200 OF CHAR;
      plain, latin, html: BOOLEAN;
  BEGIN
    b := HeadEnd();
    IF b < 0 THEN Fail("the answer has no head")
    ELSE
      code := 0; i := 0; WHILE (i < b) & (ans[i] # " ") DO INC(i) END; INC(i);
      WHILE (ans[i] >= "0") & (ans[i] <= "9") DO code := code * 10 + ORD(ans[i]) - ORD("0"); INC(i) END;
      KeepCookies(b);
      IF (code >= 300) & (code < 400) & Header("Location", b, v) THEN
        INC(redirs);
        IF redirs > 9 THEN Fail("too many redirects")
        ELSE
          IF post & (code # 307) & (code # 308) THEN post := FALSE END;   (* after a form: GET the next page *)
          Resolve(v); st := waiting + 10   (* go again, from Poll *)
        END
      ELSIF web THEN   (* the bytes as they came, as the window did *)
        IF Header("Transfer-Encoding", b, v) & Has(v, "chunked") THEN len := Unchunk(b) ELSE len := n - b END;
        len := Plain(b, len);
        h := File.Create("web.dat");
        IF len < 0 THEN Fail(why)
        ELSIF h < 0 THEN Fail("Ozana could not write web.dat")
        ELSE
          FOR i := b TO b + len - 1 DO File.Write(h, ORD(ans[i]) MOD 256) END; File.Close(h);
          s := "1 "; AddInt(s, id); Add(s, " "); AddInt(s, code); Add(s, " "); AddInt(s, len); Answer(s); st := idle
        END
      ELSE
        IF ~Header("Content-Type", b, ct) THEN ct := "" END;
        html := (ct[0] = 0X) OR Has(ct, "html") OR Has(ct, "xml"); plain := ~html & (Starts(ct, "text/") OR Has(ct, "json") OR Has(ct, "javascript"));   (* Toor7-98: any text is read as it is *)
        IF ~html & ~plain THEN s := "this is not a page but "; Add(s, ct); Fail(s)
        ELSE
          IF Header("Transfer-Encoding", b, v) & Has(v, "chunked") THEN len := Unchunk(b) ELSE len := n - b END;
          len := Plain(b, len); IF len < 0 THEN h := -2 ELSE h := 0 END;
          latin := Has(ct, "8859-1") OR Has(ct, "1252") OR Has(ct, "latin");
          IF ~Has(ct, "charset") THEN   (* the page may say it itself *)
            i := b; WHILE (i < b + len - 20) & (i < b + 4096) DO
              IF (Low(ans[i]) = "c") & (Low(ans[i + 1]) = "h") & (Low(ans[i + 2]) = "a") & (Low(ans[i + 3]) = "r") & (Low(ans[i + 4]) = "s")
                 & (Low(ans[i + 5]) = "e") & (Low(ans[i + 6]) = "t") & (ans[i + 7] = "=") THEN
                v[0] := 0X; c := 0; WHILE (c < 30) & (ans[i + 8 + c] # ">") DO v[c] := ans[i + 8 + c]; INC(c) END; v[c] := 0X;
                IF Has(v, "8859-1") OR Has(v, "1252") OR Has(v, "latin") THEN latin := TRUE END;
                i := b + len
              END;
              INC(i)
            END
          END;
          IF h = -2 THEN Fail(why); h := -3 ELSE h := File.Create("net.html") END;
          IF h = -3 THEN (* failed: said *)
          ELSIF h < 0 THEN Fail("Ozana could not write net.html")
          ELSE
            IF plain THEN File.Write(h, ORD("<")); File.Write(h, ORD("p")); File.Write(h, ORD("r")); File.Write(h, ORD("e")); File.Write(h, ORD(">")) END;
            FOR i := b TO b + len - 1 DO
              c := ORD(ans[i]) MOD 256;
              IF plain & (c = ORD("<")) THEN File.Write(h, ORD("&")); File.Write(h, ORD("l")); File.Write(h, ORD("t")); File.Write(h, ORD(";"))
              ELSIF plain & (c = ORD("&")) THEN File.Write(h, ORD("&")); File.Write(h, ORD("a")); File.Write(h, ORD("m")); File.Write(h, ORD("p")); File.Write(h, ORD(";"))
              ELSIF latin & (c >= 128) THEN File.Write(h, 192 + c DIV 64); File.Write(h, 128 + c MOD 64)
              ELSE File.Write(h, c)
              END
            END;
            IF plain THEN File.Write(h, ORD("<")); File.Write(h, ORD("/")); File.Write(h, ORD("p")); File.Write(h, ORD("r")); File.Write(h, ORD("e")); File.Write(h, ORD(">")) END;
            File.Close(h);
            s := "1 "; AddInt(s, id); Add(s, " "); AddInt(s, code); Add(s, " ");
            i := Len(s); c := 0; WHILE (url[c] # 0X) & (i < LEN(s) - 1) DO IF url[c] = " " THEN s[i] := "+" ELSE s[i] := url[c] END; INC(i); INC(c) END; s[i] := 0X;
            Answer(s); st := idle
          END
        END
      END
    END
  END Done;

  PROCEDURE Shut;   (* the connection *)
  BEGIN IF conn >= 0 THEN IF tls THEN Tls8.Close(conn) ELSE Tcp3.Close(conn) END END; kept := FALSE
  END Shut;

  PROCEDURE LeaveFile;   (* a file that did not come to its end is not kept *)
  BEGIN IF fh = SINK THEN fh := -1 ELSIF fh >= 0 THEN File.Close(fh); fh := -1; File.Delete(toFile) END
  END LeaveFile;

  PROCEDURE Out(b: INTEGER);
  BEGIN IF fh = SINK THEN sink(b); DEC(allow) ELSE File.Write(fh, b) END
  END Out;

  PROCEDURE Body(b: INTEGER);   (* a byte of the body, into the file. cst: 0 as it is, 1 the length of a chunk, 2 its bytes, 3 the end of its line, 4 the lines after the last *)
    VAR d: INTEGER; c: CHAR;
  BEGIN
    IF cst = 0 THEN
      Out(b); INC(got); IF left > 0 THEN DEC(left); IF left = 0 THEN fin := TRUE END END
    ELSIF cst = 1 THEN
      c := Low(CHR(b)); d := -1; IF (c >= "0") & (c <= "9") THEN d := ORD(c) - ORD("0") ELSIF (c >= "a") & (c <= "f") THEN d := ORD(c) - ORD("a") + 10 END;
      IF b = 10 THEN rest := FALSE; line := 0; IF left = 0 THEN cst := 4 ELSE cst := 2 END
      ELSIF rest OR (d < 0) OR (left >= 134217728) THEN rest := TRUE   (* ";...": the end of the line does not count *)
      ELSE left := left * 16 + d
      END
    ELSIF cst = 2 THEN Out(b); INC(got); DEC(left); IF left = 0 THEN cst := 3 END
    ELSIF cst = 3 THEN IF b = 10 THEN cst := 1; left := 0 END
    ELSIF b = 10 THEN IF line = 0 THEN fin := TRUE END; line := 0
    ELSIF b # 13 THEN INC(line)
    END
  END Body;

  PROCEDURE HeadCame;   (* the head of an answer that goes into a file: if it is the file itself, open it *)
    VAR v: ARRAY 64 OF CHAR; i: INTEGER; big: BOOLEAN;
  BEGIN
    seen := TRUE; headB := n; fCode := 0; i := 0; WHILE (i < n) & (ans[i] # " ") DO INC(i) END; INC(i);
    WHILE (i < n) & (ans[i] >= "0") & (ans[i] <= "9") DO fCode := fCode * 10 + ORD(ans[i]) - ORD("0"); INC(i) END;
    IF (fCode >= 200) & (fCode < 300) & (fCode # 204) THEN
      KeepCookies(n); got := 0; left := 0; size := -1; cst := 0; line := 0; rest := FALSE; fin := FALSE; big := FALSE;
      IF Header("Transfer-Encoding", n, v) & Has(v, "chunked") THEN cst := 1; bodyLen := -2
      ELSIF Header("Content-Length", n, v) THEN
        i := 0; WHILE (v[i] >= "0") & (v[i] <= "9") DO IF left > 200000000 THEN big := TRUE ELSE left := left * 10 + ORD(v[i]) - ORD("0") END; INC(i) END;
        size := left; bodyLen := 0; fin := left = 0
      ELSE bodyLen := -1
      END;
      IF sunk THEN   (* "Content-Range: bytes FROM-TO/ALL" *)
        rFrom := -1; rAll := size; sSt := 2;
        IF Header("Content-Range", n, v) THEN
          i := 0; WHILE (v[i] # 0X) & ((v[i] < "0") OR (v[i] > "9")) DO INC(i) END; rFrom := 0;
          WHILE (v[i] >= "0") & (v[i] <= "9") DO IF rFrom < 200000000 THEN rFrom := rFrom * 10 + ORD(v[i]) - ORD("0") END; INC(i) END;
          WHILE (v[i] # 0X) & (v[i] # "/") DO INC(i) END; IF v[i] = "/" THEN INC(i) END; rAll := 0;
          WHILE (v[i] >= "0") & (v[i] <= "9") DO IF rAll > 200000000 THEN big := TRUE ELSE rAll := rAll * 10 + ORD(v[i]) - ORD("0") END; INC(i) END; IF rAll = 0 THEN rAll := -1 END
        END
      END;
      IF big THEN Shut; Fail("the file is bigger than 2 GB")
      ELSIF sunk THEN fh := SINK
      ELSE fh := File.Create(toFile); IF fh < 0 THEN Shut; Fail("the file could not be written on the disk") END
      END
    ELSE headB := -1   (* another answer (a redirect, "not found"): the old way, through ans *)
    END
  END HeadCame;

  PROCEDURE Take(b: INTEGER);   (* a byte of the answer *)
  BEGIN
    IF fh >= 0 THEN IF ~fin THEN Body(b) END
    ELSE
      ans[n] := CHR(b); INC(n);
      IF (toFile[0] # 0X) & ~seen & (b = 10) & (n >= 4) & (ans[n - 2] = 0DX) & (ans[n - 3] = 0AX) & (ans[n - 4] = 0DX) THEN HeadCame END
    END
  END Take;

  PROCEDURE FileEnd(gone: BOOLEAN);   (* in every frame while the file comes; gone: the connection is closed and nothing waits in it *)
    VAR s: ARRAY 80 OF CHAR;
  BEGIN
    IF (fh = SINK) & (allow <= 0) THEN tLast := Clock.Ms() END;
    IF fin OR gone & (cst = 0) & (size < 0) THEN
      checked := tls & Tls8.Checked(conn); Shut; IF fh # SINK THEN File.Close(fh) END; fh := -1;
      s := "1 "; AddInt(s, id); Add(s, " "); AddInt(s, fCode); Add(s, " "); AddInt(s, got); Answer(s); st := idle
    ELSIF gone THEN Shut; LeaveFile; Fail("the connection broke before the end of the file")
    ELSIF Clock.Ms() - tLast > 30000 THEN Shut; LeaveFile; Fail("nothing came for 30 s")
    END
  END FileEnd;

  PROCEDURE Start;   (* the request for url *)
    VAR crlf: ARRAY 3 OF CHAR; i, k: INTEGER;
  BEGIN
    crlf[0] := 0DX; crlf[1] := 0AX; crlf[2] := 0X;
    IF ~Split(url) THEN Fail("Ozana knows only http:// and https:// addresses")
    ELSE
      IF post THEN req := "POST " ELSE req := "GET " END; Add(req, path); Add(req, " HTTP/1.1"); Add(req, crlf);
      Add(req, "Host: "); Add(req, host); IF (tls & (port # 443)) OR (~tls & (port # 80)) THEN Add(req, ":"); AddInt(req, port) END; Add(req, crlf);
      IF ~Has(reqExtra, "User-Agent:") THEN Add(req, "User-Agent: Mozilla/5.0 (Linux; Android 14; Mobile) Ozana/Solo3 (own HTTPS, Oberon)"); Add(req, crlf) END;
      IF reqExtra[0] # 0X THEN
        i := 0; k := Len(req);
        WHILE (reqExtra[i] # 0X) & (k < LEN(req) - 3) DO
          IF reqExtra[i] = "|" THEN req[k] := 0DX; req[k + 1] := 0AX; k := k + 2 ELSE req[k] := reqExtra[i]; INC(k) END; INC(i)
        END;
        req[k] := 0X; Add(req, crlf)
      END;
      IF web THEN Add(req, "Accept: */*") ELSE Add(req, "Accept: text/html,application/xhtml+xml,text/plain;q=0.9,*/*;q=0.5") END; Add(req, crlf);
      CookieLine(crlf);
      IF post THEN
        Add(req, "Content-Type: "); Add(req, ctype); Add(req, crlf); Add(req, "Content-Length: "); AddInt(req, bodyN); Add(req, crlf)
      END;
      Add(req, "Accept-Language: ro,en;q=0.8"); Add(req, crlf);
      IF toFile[0] = 0X THEN Add(req, "Accept-Encoding: gzip, deflate") ELSE Add(req, "Accept-Encoding: identity") END; Add(req, crlf);
      Add(req, "Connection: keep-alive"); Add(req, crlf); Add(req, crlf);
      n := 0; seen := FALSE; tLast := Clock.Ms(); tStart := Clock.Ms(); tFirst := -1; reqSent := FALSE; headB := -1; bodyLen := -1;
      IF tls & (selfTest # 0) THEN
        why := "self-test "; AddInt(why, selfTest); Add(why, " went wrong on this machine"); ToPhone
      ELSE
        reused := FALSE;
        IF kept THEN
          IF (kTls = tls) & (kPort = port) & Same(kHost, host)
             & (tls & (Tls8.State(conn) = Tls8.Ready) & (Tls8.Avail(conn) = 0) OR ~tls & (Tcp3.State(conn) = Tcp3.Opened) & (Tcp3.Avail(conn) = 0)) THEN
            reused := TRUE
          ELSIF kTls THEN Tls8.Close(conn)
          ELSE Tcp3.Close(conn)
          END;
          kept := FALSE
        END;
        IF reused THEN   (* the same site: on the connection kept *)
          IF tls THEN Tls8.Send(conn, req, Len(req)); IF post THEN Tls8.Send(conn, body, bodyN) END END
        ELSIF tls THEN conn := Tls8.Open(host, port); IF conn >= 0 THEN Tls8.Send(conn, req, Len(req)); IF post THEN Tls8.Send(conn, body, bodyN) END END
        ELSE conn := Tcp3.Open(host, port)
        END;
        IF conn < 0 THEN
          i := 0; FOR port := 0 TO Tcp3.NC - 1 DO IF Tcp3.State(port) # Tcp3.Free THEN INC(i) END END;
          IF i = 0 THEN why := "there is no way to the net: no network card that is known here"
          ELSE
            why := "no free connection (tls "; AddInt(why, Tls8.State(0)); Add(why, ", tcp");
            FOR port := 0 TO Tcp3.NC - 1 DO Add(why, " "); AddInt(why, Tcp3.State(port)) END; Add(why, ")")
          END;
          Fail(why)
        ELSE st := waiting; via := Own
        END
      END
    END
  END Start;

  PROCEDURE Ask*(reqId: INTEGER; u: ARRAY OF CHAR);   (* a page, as net.txt "ID URL" was *)
  BEGIN
    IF st = waiting THEN Shut END; LeaveFile; toFile[0] := 0X; nextFile[0] := 0X;
    Copy(extra, reqExtra); extra[0] := 0X;
    sunk := FALSE; sSt := 0; File.Delete("net-ok.txt"); web := FALSE; post := FALSE;
    id := reqId; Copy(u, url); redirs := 0; why := ""; checked := FALSE;
    IF selfTest < 0 THEN
      selfTest := Cipher3.SelfTest(); IF selfTest = 0 THEN selfTest := Cert4.SelfTest() END; IF selfTest = 0 THEN selfTest := Aes1.SelfTest() END
    END;
    Start
  END Ask;

  PROCEDURE Fit*(): BOOLEAN;   (* Toor7-101: the ciphers were tried on their known answers, and they are right *)
  BEGIN
    IF selfTest < 0 THEN
      selfTest := Cipher3.SelfTest(); IF selfTest = 0 THEN selfTest := Cert4.SelfTest() END; IF selfTest = 0 THEN selfTest := Aes1.SelfTest() END
    END
    RETURN selfTest = 0
  END Fit;

  PROCEDURE Extra*(lines: ARRAY OF CHAR);   (* header lines for the next Ask or AskWeb only, "A: 1|B: 2" *)
  BEGIN Copy(lines, extra)
  END Extra;

  PROCEDURE ToFile*(name: ARRAY OF CHAR);   (* the body of the next AskWeb goes into this file, whatever its size; "1 ID CODE SIZE" comes when it is all there *)
  BEGIN Copy(name, nextFile)
  END ToFile;

  PROCEDURE ToSink*(p: Sink);   (* Toor7-100: the body of the next AskWeb goes to p *)
  BEGIN sinkNext := p; sunkNext := TRUE
  END ToSink;

  PROCEDURE Allow*(n: INTEGER); BEGIN allow := n END Allow;   (* so many bytes of it may come now *)

  PROCEDURE Sunk*(VAR state, code, from, all: INTEGER);   (* 0 no, 1 asked, 2 it comes, 3 all came, 4 it failed (Why); the code of the answer; where it begins and how long the whole is (-1: not said) *)
  BEGIN state := sSt; code := fCode; from := rFrom; all := rAll
  END Sunk;

  PROCEDURE Got*(VAR now, all: INTEGER);   (* the file that comes: how many bytes are here, of how many (-1: the site did not say) *)
  BEGIN now := got; IF cst = 0 THEN all := size ELSE all := -1 END
  END Got;

  PROCEDURE Stop*;   (* what was coming is no longer wanted *)
  BEGIN IF (st = waiting) OR (st = waiting + 10) THEN IF st = waiting THEN Shut END; LeaveFile; st := idle END; IF sunk THEN sSt := 0; sunk := FALSE END
  END Stop;

  PROCEDURE SetSolo*(on: BOOLEAN);   (* TRUE: only her own way *)
  BEGIN solo := on
  END SetSolo;

  PROCEDURE SetNow*(y, mo, d, hh, mi: INTEGER);   (* the date, for the certificates; y = 0: not known *)
  BEGIN Cert4.SetNow(y, mo, d, hh, mi)
  END SetNow;

  PROCEDURE Checked*(): BOOLEAN;   (* the last page's server proved who it is *)
  BEGIN RETURN checked
  END Checked;

  PROCEDURE AskWeb*(reqId: INTEGER; method, u, contentType: ARRAY OF CHAR);   (* as web.txt "ID GET URL" / "ID POST URL TYPE" was *)
    VAR h, c: INTEGER;
  BEGIN
    IF st = waiting THEN Shut END; LeaveFile; Copy(nextFile, toFile); nextFile[0] := 0X; got := 0; size := -1;
    Copy(extra, reqExtra); extra[0] := 0X;
    sunk := sunkNext; sunkNext := FALSE; sSt := 0; IF sunk THEN sink := sinkNext; sSt := 1; fCode := 0; rFrom := -1; rAll := -1; allow := 65536; toFile[0] := "*"; toFile[1] := 0X ELSE File.Delete("web-ok.txt") END; web := TRUE; post := (method[0] = "P") OR (method[0] = "p");
    id := reqId; Copy(u, url); redirs := 0; why := ""; checked := FALSE; bodyN := 0;
    IF contentType[0] = 0X THEN ctype := "application/x-www-form-urlencoded" ELSE Copy(contentType, ctype) END;
    IF post THEN
      h := File.Open("web-body.txt");
      IF h >= 0 THEN c := File.Read(h); WHILE (c >= 0) & (bodyN < LEN(body)) DO body[bodyN] := CHR(c); INC(bodyN); c := File.Read(h) END; File.Close(h) END
    END;
    IF selfTest < 0 THEN
      selfTest := Cipher3.SelfTest(); IF selfTest = 0 THEN selfTest := Cert4.SelfTest() END; IF selfTest = 0 THEN selfTest := Aes1.SelfTest() END
    END;
    IF post & (bodyN >= LEN(body)) THEN why := "a form too big for her own way"; ToPhone ELSE Start END
  END AskWeb;

  PROCEDURE Via*(): INTEGER;   (* how the last page came: Own (her HTTPS), Phone (the window's) *)
  BEGIN RETURN via
  END Via;

  PROCEDURE Why*(VAR s: ARRAY OF CHAR);   (* why the last page went the phone's way *)
  BEGIN Copy(why, s)
  END Why;

  PROCEDURE ChunkEnd(from: INTEGER): INTEGER;   (* where a chunked body ends (after its last chunk), or -1: not all here *)
    VAR r, size, d, e: INTEGER; c: CHAR; more: BOOLEAN;
  BEGIN
    r := from; more := TRUE; e := -1;
    WHILE more & (r < n) DO
      size := 0; d := 0;
      WHILE (r < n) & (d >= 0) DO
        c := ans[r];
        IF (c >= "0") & (c <= "9") THEN d := ORD(c) - ORD("0")
        ELSIF (Low(c) >= "a") & (Low(c) <= "f") THEN d := ORD(Low(c)) - ORD("a") + 10
        ELSE d := -1
        END;
        IF d >= 0 THEN size := size * 16 + d; INC(r) END;
        IF size > MAX THEN d := -1; more := FALSE END
      END;
      WHILE (r < n) & (ans[r] # 0AX) DO INC(r) END; INC(r);
      IF r > n THEN more := FALSE
      ELSIF size = 0 THEN   (* the last chunk: then trailers, up to an empty line *)
        more := FALSE;
        WHILE (e < 0) & (r + 1 < n + 1) & (r < n) DO
          IF (ans[r] = 0DX) & (r + 1 < n) & (ans[r + 1] = 0AX) THEN e := r + 2
          ELSE WHILE (r < n) & (ans[r] # 0AX) DO INC(r) END; INC(r)
          END
        END
      ELSE r := r + size + 2
      END
    END
    RETURN e
  END ChunkEnd;

  PROCEDURE Whole(): BOOLEAN;   (* the whole answer is here, by its length (the connection can stay) *)
    VAR v: ARRAY 64 OF CHAR; code, i, e: INTEGER; w: BOOLEAN;
  BEGIN
    w := FALSE;
    IF headB < 0 THEN
      headB := HeadEnd();
      IF headB >= 0 THEN
        code := 0; i := 0; WHILE (i < headB) & (ans[i] # " ") DO INC(i) END; INC(i);
        WHILE (ans[i] >= "0") & (ans[i] <= "9") DO code := code * 10 + ORD(ans[i]) - ORD("0"); INC(i) END;
        IF (code = 204) OR (code = 304) THEN bodyLen := 0
        ELSIF Header("Transfer-Encoding", headB, v) & Has(v, "chunked") THEN bodyLen := -2
        ELSIF Header("Content-Length", headB, v) THEN
          bodyLen := 0; i := 0; WHILE (v[i] >= "0") & (v[i] <= "9") & (bodyLen < MAX) DO bodyLen := bodyLen * 10 + ORD(v[i]) - ORD("0"); INC(i) END
        ELSE bodyLen := -1
        END
      END
    END;
    IF headB >= 0 THEN
      IF bodyLen >= 0 THEN w := n >= headB + bodyLen; IF w THEN n := headB + bodyLen END
      ELSIF bodyLen = -2 THEN e := ChunkEnd(headB); w := e >= 0; IF w THEN n := e END
      END
    END
    RETURN w
  END Whole;

  PROCEDURE Keep;   (* the answer is whole: the connection stays for the next request, unless the server said close *)
    VAR v: ARRAY 64 OF CHAR;
  BEGIN
    IF Header("Connection", headB, v) & Has(v, "close") OR (ans[5] = "1") & (ans[7] = "0") & ~(Header("Connection", headB, v) & Has(v, "keep-alive")) THEN
      IF tls THEN Tls8.Close(conn) ELSE Tcp3.Close(conn) END
    ELSE kept := TRUE; kTls := tls; kPort := port; Copy(host, kHost); tKept := Clock.Ms()
    END
  END Keep;

  PROCEDURE Again(): BOOLEAN;   (* a kept connection the server had closed: once more, on a new one *)
    VAR r: BOOLEAN;
  BEGIN
    r := reused & (n = 0);
    IF r THEN IF tls THEN Tls8.Close(conn) ELSE Tcp3.Close(conn) END; kept := FALSE; Start END
    RETURN r
  END Again;

  PROCEDURE Poll*;   (* in every frame *)
    VAR b, ts: INTEGER;
  BEGIN
    IF st = waiting + 10 THEN   (* a redirect: Start keeps the connection if it is the same site *)
      Start
    ELSIF st = waiting THEN
      IF tls THEN
        Tls8.Poll; ts := Tls8.State(conn);
        b := -1; IF (fh # SINK) OR (allow > 0) THEN b := Tls8.Get(conn) END; IF b >= 0 THEN tLast := Clock.Ms() END;
        WHILE (b >= 0) & (n < MAX) & (st = waiting) DO Take(b); IF (fh # SINK) OR (allow > 0) THEN b := Tls8.Get(conn) ELSE b := -1 END END;
        IF (n > 0) & (tFirst < 0) THEN tFirst := Clock.Ms() - tStart END;
        IF st # waiting THEN   (* the file could not be opened: said *)
        ELSIF fh >= 0 THEN FileEnd(((ts = Tls8.Failed) OR (ts = Tls8.Closed)) & (Tls8.Avail(conn) = 0))
        ELSIF (n > 0) & Whole() THEN checked := Tls8.Checked(conn); Keep; Done
        ELSIF (n = 0) & (Clock.Ms() - tStart > 25000) THEN why := "no answer in 25 s"; Tls8.Close(conn); ToPhone
        ELSIF ts = Tls8.Failed THEN
          IF Again() THEN
          ELSIF n = 0 THEN Tls8.Error(conn, why); Tls8.Close(conn); ToPhone   (* the handshake did not go *)
          ELSE Tls8.Close(conn); Done
          END
        ELSIF (ts = Tls8.Closed) & (Tls8.Avail(conn) = 0) OR (n >= MAX) THEN
          IF Again() THEN ELSE checked := Tls8.Checked(conn); Tls8.Close(conn); Done END
        END
      ELSE
        Tcp3.Poll; ts := Tcp3.State(conn);
        IF (ts = Tcp3.Opened) & ~reqSent THEN Tcp3.Send(conn, req, Len(req)); IF post THEN Tcp3.Send(conn, body, bodyN) END; reqSent := TRUE END;
        b := -1; IF (fh # SINK) OR (allow > 0) THEN b := Tcp3.Get(conn) END; IF b >= 0 THEN tLast := Clock.Ms() END;
        WHILE (b >= 0) & (n < MAX) & (st = waiting) DO Take(b); IF (fh # SINK) OR (allow > 0) THEN b := Tcp3.Get(conn) ELSE b := -1 END END;
        IF (n > 0) & (tFirst < 0) THEN tFirst := Clock.Ms() - tStart END;
        IF st # waiting THEN   (* said *)
        ELSIF fh >= 0 THEN FileEnd(((ts = Tcp3.Failed) OR (ts = Tcp3.Closed)) & (Tcp3.Avail(conn) = 0))
        ELSIF (n > 0) & Whole() THEN Keep; Done
        ELSIF (n = 0) & (Clock.Ms() - tStart > 25000) THEN Tcp3.Close(conn); Fail("the site did not answer in time")
        ELSIF ts = Tcp3.Failed THEN IF Again() THEN ELSE Tcp3.Error(conn, why); Tcp3.Close(conn); Fail(why) END
        ELSIF (ts = Tcp3.Closed) & (Tcp3.Avail(conn) = 0) OR (n >= MAX) THEN IF Again() THEN ELSE Tcp3.Close(conn); Done END
        END
      END
    ELSE
      IF kept & (Clock.Ms() - tKept > 20000) THEN IF kTls THEN Tls8.Close(conn) ELSE Tcp3.Close(conn) END; kept := FALSE END;
      IF kept & kTls THEN Tls8.Poll ELSE Tcp3.Poll END   (* the closing orders still go to the host *)
    END
  END Poll;

BEGIN
  sunk := FALSE; sunkNext := FALSE; sSt := 0; allow := 0; rFrom := -1; rAll := -1; fCode := 0; toFile[0] := 0X; nextFile[0] := 0X; fh := -1; got := 0; size := -1; cst := 0; conn := -1;
  st := idle; via := 0; n := 0; tFirst := -1; tAll := 0; nWire := 0; nBody := 0; selfTest := -1; nck := 0; web := FALSE; post := FALSE; bodyN := 0; solo := FALSE; kept := FALSE; reused := FALSE; headB := -1; bodyLen := -1; extra[0] := 0X; reqExtra[0] := 0X
END Http11.
