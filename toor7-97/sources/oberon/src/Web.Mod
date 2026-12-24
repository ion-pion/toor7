MODULE Web;  (* WEB (23 Dec 2026, Toor7-94): files and pages from the net, straight into the Oberon: Web.Get http://... or https://...
     Nothing new is under it: Tcp3 (the connections are cells of the cube, z = 5), Tls8 and Cert4 (own TLS 1.3 / 1.2, the certificates are
     checked) are the modules of NORA, from Pixipogo, unchanged; here they live in the cube beside the others.
     A file of any size goes straight to the disk, as Name.New, and gets its name only when all of it is here. It comes in the background,
     as a task; up to 32 wait in a row. Another module (House) can ask for files too: Start, with a procedure that is told the end.
     Pion & Claude, 23.12.2026 *)

  IMPORT File, Kern, Modules, Texts, Viewers, Oberon, System, Tcp3, Tls8, Cert4, Cipher3, Aes1;

  CONST
    NQ = 32; UL = 700; MEM* = 1048576;
    idle = 0; opening = 1; head = 2; body = 3;

  TYPE
    Url* = ARRAY UL OF CHAR; Name* = ARRAY 160 OF CHAR;
    Done* = PROCEDURE (ok: BOOLEAN; tag: INTEGER);   (* tag: what Start was given *)

  VAR
    W: Texts.Writer; task: Oberon.Task;
    qUrl: ARRAY NQ OF Url; qFile: ARRAY NQ OF Name; qDone: ARRAY NQ OF Done; qTag: ARRAY NQ OF INTEGER; nq: INTEGER;   (* those that wait *)
    st, conn, port, redirs, code, left, chunk, size, fh, tAsk, tStart, tSay, tag: INTEGER;   (* left: bytes to come, -1 = until the end; chunk: see Chunked *)
    tls, chunked, sent: BOOLEAN; done: Done; url: Url; file: Name; host: ARRAY 256 OF CHAR; path: Url;
    hd: ARRAY 16384 OF CHAR; hn: INTEGER;                    (* the head of the answer *)
    mem*: ARRAY MEM OF CHAR; n*: INTEGER;                    (* an answer without a file: here, n bytes *)
    why*: ARRAY 200 OF CHAR; tested: INTEGER;
    w: Texts.Writer; space: BOOLEAN; lines: INTEGER;         (* of Plain *)

  PROCEDURE Str(s: ARRAY OF CHAR); BEGIN Texts.WriteString(W, s) END Str;
  PROCEDURE End; BEGIN Texts.WriteLn(W); Texts.Append(Oberon.Log, W) END End;

  PROCEDURE Copy(a: ARRAY OF CHAR; VAR b: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(a)) & (a[i] # 0X) & (i < LEN(b) - 1) DO b[i] := a[i]; INC(i) END; b[i] := 0X
  END Copy;

  PROCEDURE Add*(VAR a: ARRAY OF CHAR; b: ARRAY OF CHAR);
    VAR i, k: INTEGER;
  BEGIN i := 0; WHILE a[i] # 0X DO INC(i) END; k := 0; WHILE (k < LEN(b)) & (b[k] # 0X) & (i < LEN(a) - 1) DO a[i] := b[k]; INC(i); INC(k) END; a[i] := 0X
  END Add;

  PROCEDURE Len(a: ARRAY OF CHAR): INTEGER; VAR i: INTEGER; BEGIN i := 0; WHILE (i < LEN(a)) & (a[i] # 0X) DO INC(i) END; RETURN i END Len;
  PROCEDURE Low(c: CHAR): CHAR; BEGIN IF (c >= "A") & (c <= "Z") THEN c := CHR(ORD(c) + 32) END; RETURN c END Low;

  PROCEDURE Starts(a, p: ARRAY OF CHAR; at: INTEGER): BOOLEAN;   (* does a have p at this place? small or capital alike *)
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(p)) & (p[i] # 0X) & (at + i < LEN(a)) & (Low(a[at + i]) = p[i]) DO INC(i) END; RETURN (i = LEN(p)) OR (p[i] = 0X)
  END Starts;

  (* ---------- addresses ---------- *)

  PROCEDURE Split(): BOOLEAN;   (* url -> tls, host, port, path *)
    VAR i, k: INTEGER; ok: BOOLEAN;
  BEGIN ok := TRUE; i := 0;
    IF Starts(url, "https://", 0) THEN tls := TRUE; port := 443; i := 8 ELSIF Starts(url, "http://", 0) THEN tls := FALSE; port := 80; i := 7 ELSE ok := FALSE END;
    k := 0; WHILE (url[i] > " ") & (url[i] # "/") & (url[i] # ":") & (url[i] # "?") & (url[i] # "#") & (k < 250) DO host[k] := url[i]; INC(i); INC(k) END; host[k] := 0X;
    IF url[i] = ":" THEN INC(i); port := 0; WHILE (url[i] >= "0") & (url[i] <= "9") & (port < 100000) DO port := port * 10 + ORD(url[i]) - 48; INC(i) END END;
    ok := ok & (k > 0) & (port > 0) & (port < 65536);
    k := 0; IF url[i] # "/" THEN path[0] := "/"; k := 1 END;
    WHILE (url[i] # 0X) & (url[i] # "#") & (k < UL - 1) DO IF url[i] = " " THEN path[k] := "+" ELSE path[k] := url[i] END; INC(i); INC(k) END; path[k] := 0X
    RETURN ok
  END Split;

  PROCEDURE NameOf*(u: ARRAY OF CHAR; VAR s: ARRAY OF CHAR);   (* the last part of an address, as a name every disk can write *)
    VAR i, a, k: INTEGER; c: CHAR;
  BEGIN i := 0; a := 0; WHILE (i < LEN(u)) & (u[i] # 0X) & (u[i] # "/") DO INC(i) END; WHILE (i < LEN(u)) & (u[i] = "/") DO INC(i) END;   (* after http:// *)
    WHILE (i < LEN(u)) & (u[i] # 0X) & (u[i] # "?") & (u[i] # "#") DO IF u[i] = "/" THEN a := i + 1 END; INC(i) END;
    k := 0;
    IF a > 0 THEN
      WHILE (a < i) & (k < 60) DO c := u[a]; INC(a);
        IF (c = "%") & (a + 1 < i) THEN c := "_"; a := a + 2 END;
        IF ~((Low(c) >= "a") & (Low(c) <= "z") OR (c >= "0") & (c <= "9") OR (c = ".") OR (c = "-") OR (c = "_") OR (c >= 80X)) THEN c := "_" END;
        IF (k > 0) OR (c # ".") THEN s[k] := c; INC(k) END
      END
    END; s[k] := 0X; IF k = 0 THEN Copy("page.html", s) END
  END NameOf;

  PROCEDURE Ends(s, e: ARRAY OF CHAR): BOOLEAN; VAR a, b: INTEGER; BEGIN a := Len(s); b := Len(e); RETURN (a > b) & Starts(s, e, a - b) END Ends;

  PROCEDURE Place*(name: ARRAY OF CHAR; VAR s: ARRAY OF CHAR);   (* where a file goes by its kind: music, pictures and books where the fairies of Pixipogo read them; the rest here *)
    VAR d: ARRAY 12 OF CHAR;
  BEGIN d[0] := 0X;
    IF Ends(name, ".mp3") OR Ends(name, ".wav") OR Ends(name, ".cri") OR Ends(name, ".ogg") OR Ends(name, ".m4a") OR Ends(name, ".flac") THEN d := "/MUSIC"
    ELSIF Ends(name, ".jpg") OR Ends(name, ".jpeg") OR Ends(name, ".png") OR Ends(name, ".gif") OR Ends(name, ".webp") THEN d := "/PICTURES"
    ELSIF Ends(name, ".pdf") OR Ends(name, ".epub") THEN d := "/BOOKS"
    END;
    IF d[0] # 0X THEN IF Kern.Info(d) < 0 THEN IF ~Kern.MakeDir(d) THEN d[0] := 0X END END END;
    IF d[0] # 0X THEN Copy(d, s); Add(s, "/"); Add(s, name) ELSE Copy(name, s) END
  END Place;

  (* ---------- the end of a job ---------- *)

  PROCEDURE Shut; BEGIN IF conn >= 0 THEN IF tls THEN Tls8.Close(conn) ELSE Tcp3.Close(conn) END; conn := -1 END END Shut;
  PROCEDURE Dot(a, e: ARRAY OF CHAR; VAR b: ARRAY OF CHAR); BEGIN Copy(a, b); Add(b, e) END Dot;

  PROCEDURE Finish(good: BOOLEAN);
    VAR f, g: Name; d: Done; t: INTEGER;
  BEGIN Shut; st := idle;
    IF fh >= 0 THEN
      File.Close(fh); fh := -1; Dot(file, ".New", f);
      IF good & (Kern.Info(f) # 2 * size) THEN good := FALSE; Copy("the disk did not take all of it: is it full?", why) END;
      IF good THEN
        IF (Kern.Info(file) = 2 * size) & (file[0] = "/") THEN good := Kern.Delete(file)   (* the same song once more *)
        ELSIF Kern.Info(file) >= 0 THEN Dot(file, ".Bak", g); IF Kern.Info(g) >= 0 THEN good := Kern.Delete(g) END; good := Kern.Rename(file, g)
        END;
        good := Kern.Rename(f, file); IF ~good THEN Copy("the name could not be given", why) END
      END;
      IF ~good & (Kern.Info(f) >= 0) THEN IF Kern.Delete(f) THEN END END
    END;
    IF good & (file[0] # 0X) THEN
      Str("brought "); Texts.Write(W, 22X); Str(file); Texts.Write(W, 22X); Str("  "); Texts.WriteInt(W, size, 0); Str(" bytes, "); t := Kern.Time() - tStart; Texts.WriteInt(W, t DIV 1000, 0); Str("."); Texts.WriteInt(W, t DIV 100 MOD 10, 0); Str(" s"); End
    ELSIF ~good THEN Str(url); Str(": "); Str(why); End
    END;
    d := done; t := tag; done := NIL; IF d # NIL THEN d(good, t) END
  END Finish;

  PROCEDURE Fail(s: ARRAY OF CHAR); BEGIN Copy(s, why); Finish(FALSE) END Fail;

  (* ---------- asking ---------- *)

  PROCEDURE Today;   (* the date, for the certificates: from the clock of the kernel, "year month day hour minute ..." *)
    VAR h, c, i: INTEGER; v: ARRAY 7 OF INTEGER;
  BEGIN FOR i := 0 TO 6 DO v[i] := 0 END; h := File.Open("clock.txt"); i := 0;
    IF h >= 0 THEN c := File.Read(h); WHILE (c >= 0) & (i < 7) DO IF (c >= 48) & (c <= 57) THEN v[i] := v[i] * 10 + c - 48 ELSE INC(i) END; c := File.Read(h) END; File.Close(h) END;
    Cert4.SetNow(v[0], v[1], v[2], v[3], v[4])
  END Today;

  PROCEDURE Go;   (* to the address in url *)
  BEGIN
    IF ~Split() THEN Fail("an address begins with http:// or https://")
    ELSE
      IF tls & (tested < 0) THEN tested := Cipher3.SelfTest(); IF tested = 0 THEN tested := Cert4.SelfTest() END; IF tested = 0 THEN tested := Aes1.SelfTest() END END;
      IF tls & (tested # 0) THEN Fail("the ciphers do not count right on this processor; https is off")
      ELSE
        IF tls THEN Today; conn := Tls8.Open(host, port) ELSE conn := Tcp3.Open(host, port) END;
        IF conn < 0 THEN Fail("no free connection") ELSE st := opening; sent := FALSE; hn := 0; tAsk := Kern.Time() END
      END
    END
  END Go;

  PROCEDURE Request;
    VAR r: ARRAY 1600 OF CHAR; p: ARRAY 8 OF CHAR; crlf: ARRAY 3 OF CHAR; i, k: INTEGER; d: ARRAY 8 OF CHAR;
  BEGIN crlf[0] := 0DX; crlf[1] := 0AX; crlf[2] := 0X;
    r := "GET "; Add(r, path); Add(r, " HTTP/1.1"); Add(r, crlf); Add(r, "Host: "); Add(r, host);
    IF tls & (port # 443) OR ~tls & (port # 80) THEN i := port; k := 0; REPEAT d[k] := CHR(48 + i MOD 10); i := i DIV 10; INC(k) UNTIL i = 0; p[0] := ":"; i := 1; WHILE k > 0 DO DEC(k); p[i] := d[k]; INC(i) END; p[i] := 0X; Add(r, p) END;
    Add(r, crlf); Add(r, "User-Agent: Toor7 (Oberon)"); Add(r, crlf); Add(r, "Accept: */*"); Add(r, crlf); Add(r, "Accept-Encoding: identity"); Add(r, crlf); Add(r, "Connection: close"); Add(r, crlf); Add(r, crlf);
    IF tls THEN Tls8.Send(conn, r, Len(r)) ELSE Tcp3.Send(conn, r, Len(r)) END; sent := TRUE
  END Request;

  PROCEDURE Header(name: ARRAY OF CHAR; VAR v: ARRAY OF CHAR): BOOLEAN;   (* name in small letters, with its colon *)
    VAR i, k: INTEGER; ok: BOOLEAN;
  BEGIN ok := FALSE; i := 0; v[0] := 0X;
    WHILE ~ok & (i < hn) DO
      WHILE (i < hn) & (hd[i] # 0AX) DO INC(i) END; INC(i);
      IF (i < hn) & Starts(hd, name, i) THEN ok := TRUE; i := i + Len(name); WHILE (i < hn) & (hd[i] = " ") DO INC(i) END;
        k := 0; WHILE (i < hn) & (hd[i] >= " ") & (k < LEN(v) - 1) DO v[k] := hd[i]; INC(k); INC(i) END; v[k] := 0X
      END
    END
    RETURN ok
  END Header;

  PROCEDURE Follow(to: ARRAY OF CHAR);   (* a redirect *)
    VAR u: Url; i: INTEGER; was: BOOLEAN;
  BEGIN was := tls; Shut; INC(redirs);
    IF Starts(to, "http://", 0) OR Starts(to, "https://", 0) THEN Copy(to, u)
    ELSE
      IF tls THEN u := "https:" ELSE u := "http:" END;
      IF (to[0] = "/") & (to[1] = "/") THEN Add(u, to)
      ELSE i := 0; WHILE (url[i] # 0X) & (url[i] # "/") DO INC(i) END; i := i + 2; WHILE (url[i] # 0X) & (url[i] # "/") & (url[i] # "?") & (url[i] # "#") DO INC(i) END;
        Copy(url, u); u[i] := 0X;
        IF to[0] = "/" THEN Add(u, to) ELSE i := Len(path); WHILE (i > 0) & (path[i - 1] # "/") DO DEC(i) END; path[i] := 0X; Add(u, path); Add(u, to) END
      END
    END;
    url := u;
    IF redirs > 9 THEN Fail("sent on from one address to another too many times")
    ELSIF was & ~Starts(url, "https://", 0) THEN Fail("it sends on from https to plain http; ask for that address yourself if you want it")
    ELSE Go
    END
  END Follow;

  PROCEDURE Head;   (* the whole head is in hd *)
    VAR v: Url; i: INTEGER; ok: BOOLEAN; f: Name;
  BEGIN code := 0; i := 0; WHILE (i < hn) & (hd[i] # " ") DO INC(i) END; INC(i); WHILE (i < hn) & (hd[i] >= "0") & (hd[i] <= "9") & (code < 1000) DO code := code * 10 + ORD(hd[i]) - 48; INC(i) END;
    IF (code >= 300) & (code < 400) & Header("location:", v) THEN Follow(v)
    ELSIF (code < 200) OR (code >= 300) THEN
      v := "the other side says "; f[0] := CHR(48 + code DIV 100 MOD 10); f[1] := CHR(48 + code DIV 10 MOD 10); f[2] := CHR(48 + code MOD 10); f[3] := 0X; Add(v, f); IF code = 404 THEN Add(v, ", there is no such file") END; Fail(v)
    ELSE
      chunked := Header("transfer-encoding:", v) & Starts(v, "chunked", 0); left := -1; chunk := 0; size := 0; n := 0; ok := TRUE;
      IF ~chunked & Header("content-length:", v) THEN left := 0; i := 0; WHILE (v[i] >= "0") & (v[i] <= "9") & ok DO IF left > 100000000 THEN ok := FALSE ELSE left := left * 10 + ORD(v[i]) - 48 END; INC(i) END END;
      IF ~ok THEN Fail("a file larger than 1 GB")
      ELSE
        IF file[0] # 0X THEN Dot(file, ".New", f); fh := File.Create(f); IF fh < 0 THEN Fail("the file cannot be made here"); ok := FALSE END END;
        IF ok THEN st := body; tSay := Kern.Time() END
      END
    END
  END Head;

  PROCEDURE Put(b: INTEGER);
  BEGIN IF fh >= 0 THEN File.Write(fh, b); INC(size) ELSIF n < MEM - 1 THEN mem[n] := CHR(b); INC(n); INC(size) END
  END Put;

  PROCEDURE Chunked(b: INTEGER): BOOLEAN;   (* one byte of a chunked body; TRUE = that was all. chunk: 0 the length, -1 its rest of line, -2 the data, -3 the line after them, -4 / -5 the last lines *)
    VAR all: BOOLEAN; d: INTEGER;
  BEGIN all := FALSE;
    IF chunk = 0 THEN
      IF left < 0 THEN left := 0 END;
      d := -1; IF (b >= 48) & (b <= 57) THEN d := b - 48 ELSIF (b >= 97) & (b <= 102) THEN d := b - 87 ELSIF (b >= 65) & (b <= 70) THEN d := b - 55 END;
      IF d >= 0 THEN IF left < 100000000 THEN left := left * 16 + d END ELSIF b = 10 THEN IF left = 0 THEN chunk := -4 ELSE chunk := -2 END ELSE chunk := -1 END
    ELSIF chunk = -1 THEN IF b = 10 THEN IF left = 0 THEN chunk := -4 ELSE chunk := -2 END END
    ELSIF chunk = -2 THEN Put(b); DEC(left); IF left = 0 THEN chunk := -3 END
    ELSIF chunk = -3 THEN IF b = 10 THEN chunk := 0; left := 0 END
    ELSIF chunk = -4 THEN IF b = 10 THEN all := TRUE ELSIF b # 13 THEN chunk := -5 END
    ELSIF b = 10 THEN chunk := -4
    END
    RETURN all
  END Chunked;

  PROCEDURE Next(): INTEGER; VAR b: INTEGER; BEGIN IF tls THEN b := Tls8.Get(conn) ELSE b := Tcp3.Get(conn) END; RETURN b END Next;

  PROCEDURE Take(): INTEGER;   (* what came; how many bytes *)
    VAR b, k: INTEGER;
  BEGIN k := 0; b := Next();
    WHILE b >= 0 DO INC(k);
      IF st = opening THEN st := head END;
      IF st = head THEN
        IF hn < LEN(hd) THEN hd[hn] := CHR(b); INC(hn) END;
        IF (b = 10) & (hn > 3) & ((hd[hn - 2] = 0AX) OR (hd[hn - 2] = 0DX) & (hd[hn - 3] = 0AX)) THEN Head; IF (st = body) & (left = 0) & ~chunked THEN Finish(TRUE) END
        ELSIF hn = LEN(hd) THEN Fail("this is not an answer of the web")
        END
      ELSIF st = body THEN
        IF chunked THEN IF Chunked(b) THEN Finish(TRUE) END
        ELSE Put(b); IF left > 0 THEN DEC(left); IF left = 0 THEN Finish(TRUE) END END
        END
      END;
      b := -1; IF ((st = head) OR (st = body)) & (conn >= 0) THEN b := Next() END
    END
    RETURN k
  END Take;

  PROCEDURE Work;   (* the task: some 30 ms at a time, then the Oberon looks at the mouse and the keys again *)
    VAR t0, k, s, i: INTEGER; e: ARRAY 160 OF CHAR;
  BEGIN
    IF (st = idle) & (nq > 0) THEN
      url := qUrl[0]; file := qFile[0]; done := qDone[0]; tag := qTag[0]; DEC(nq);
      FOR i := 0 TO nq - 1 DO qUrl[i] := qUrl[i + 1]; qFile[i] := qFile[i + 1]; qDone[i] := qDone[i + 1]; qTag[i] := qTag[i + 1] END;
      redirs := 0; tStart := Kern.Time(); why[0] := 0X; n := 0; size := 0; Go
    END;
    t0 := Kern.Time();
    WHILE (st # idle) & (Kern.Time() - t0 < 30) DO
      IF tls THEN Tls8.Poll; s := Tls8.State(conn) ELSE Tcp3.Poll; s := Tcp3.State(conn) END;
      IF ~sent & (tls & (s # Tls8.Failed) OR ~tls & (s = Tcp3.Opened)) THEN Request END;
      k := Take(); IF k > 0 THEN tAsk := Kern.Time() END;
      IF (st # idle) & (k = 0) THEN
        IF tls & (s = Tls8.Failed) THEN Tls8.Error(conn, e); Fail(e)
        ELSIF ~tls & (s = Tcp3.Failed) THEN Tcp3.Error(conn, e); IF e[0] = 0X THEN e := "no connection" END; Fail(e)
        ELSIF tls & (s = Tls8.Closed) OR ~tls & ((s = Tcp3.Closed) OR (s = Tcp3.Free)) THEN
          IF (st = body) & (left < 0) & ~chunked THEN Finish(TRUE) ELSE Fail("the other side closed before the end") END
        ELSIF Kern.Time() - tAsk > 25000 THEN Fail("no answer in 25 s")
        ELSE Kern.Sleep(1)
        END
      END
    END;
    IF (st = body) & (fh >= 0) & (Kern.Time() - tSay > 5000) THEN tSay := Kern.Time(); Str("  "); Str(file); Str("  "); Texts.WriteInt(W, size DIV 1024, 0); Str(" KB"); IF ~chunked & (left > 0) THEN Str(" of "); Texts.WriteInt(W, (size + left) DIV 1024, 0) END; End END
  END Work;

  PROCEDURE Start*(u, f: ARRAY OF CHAR; d: Done; t: INTEGER): BOOLEAN;   (* address u into file f ("" = into mem); d(good, t) is called at the end *)
  BEGIN
    IF nq < NQ THEN Copy(u, qUrl[nq]); Copy(f, qFile[nq]); qDone[nq] := d; qTag[nq] := t; INC(nq) END
    RETURN nq < NQ
  END Start;

  PROCEDURE Forget*(t0, t1: INTEGER);   (* the jobs with these tags: their module goes out *)
    VAR i, k: INTEGER;
  BEGIN k := 0; FOR i := 0 TO nq - 1 DO IF (qTag[i] < t0) OR (qTag[i] > t1) THEN qUrl[k] := qUrl[i]; qFile[k] := qFile[i]; qDone[k] := qDone[i]; qTag[k] := qTag[i]; INC(k) END END; nq := k;
    IF (st # idle) & (tag >= t0) & (tag <= t1) THEN done := NIL; Fail("stopped") END
  END Forget;

  (* ---------- the commands ---------- *)

  PROCEDURE Parameters(VAR u: Url; VAR f: Name);   (* an address, then maybe => Name *)
    VAR s: ARRAY 900 OF CHAR; i, k: INTEGER;
  BEGIN Oberon.Rest(s); i := 0; k := 0; WHILE (s[i] > " ") & (k < UL - 1) DO u[k] := s[i]; INC(i); INC(k) END; u[k] := 0X;
    WHILE s[i] = " " DO INC(i) END; f[0] := 0X;
    IF (s[i] = "=") & (s[i + 1] = ">") THEN i := i + 2; WHILE s[i] = " " DO INC(i) END; k := 0; WHILE (s[i] # 0X) & (k < 150) DO IF s[i] # 22X THEN f[k] := s[i]; INC(k) END; INC(i) END; WHILE (k > 0) & (f[k - 1] = " ") DO DEC(k) END; f[k] := 0X END
  END Parameters;

  PROCEDURE Get*;   (* Web.Get https://host/dir/file.txt     Web.Get http://192.168.0.5:7007/x => Name.txt *)
    VAR u: Url; f, m: Name;
  BEGIN Parameters(u, f);
    IF u[0] = 0X THEN Str("Web.Get address, or address => Name"); End
    ELSE IF f[0] = 0X THEN NameOf(u, m); Place(m, f) END; IF ~Start(u, f, NIL, 0) THEN Str("32 wait already"); End ELSE Str("bringing "); Str(f); End END
    END
  END Get;

  PROCEDURE Line; BEGIN IF lines < 2 THEN Texts.WriteLn(w); INC(lines) END; space := TRUE END Line;
  PROCEDURE Letter(u: INTEGER); BEGIN Texts.WriteSign(w, u); space := FALSE; lines := 0 END Letter;

  PROCEDURE Plain;   (* mem as a text, in w; of a page only its words *)
    VAR i, k: INTEGER; c: CHAR; html: BOOLEAN; v: ARRAY 100 OF CHAR;
  BEGIN Texts.OpenWriter(w); html := Header("content-type:", v) & Starts(v, "text/html", 0); i := 0;
    IF ~html THEN WHILE i < n DO IF mem[i] # 0DX THEN Texts.Write(w, mem[i]) END; INC(i) END
    ELSE space := TRUE; lines := 2; mem[n] := 0X;
      WHILE i < n DO c := mem[i];
        IF c = "<" THEN
          IF Starts(mem, "<script", i) THEN WHILE (i < n) & ~Starts(mem, "</script", i) DO INC(i) END ELSIF Starts(mem, "<style", i) THEN WHILE (i < n) & ~Starts(mem, "</style", i) DO INC(i) END
          ELSIF Starts(mem, "<!--", i) THEN WHILE (i < n) & ~Starts(mem, "-->", i) DO INC(i) END
          ELSIF Starts(mem, "<p", i) OR Starts(mem, "<h", i) OR Starts(mem, "</h", i) OR Starts(mem, "</p", i) THEN IF Starts(mem, "<head", i) OR Starts(mem, "<html", i) THEN ELSE Line; Line END
          ELSIF Starts(mem, "<br", i) OR Starts(mem, "<div", i) OR Starts(mem, "</div", i) OR Starts(mem, "<tr", i) OR Starts(mem, "</title", i) OR Starts(mem, "</ul", i) THEN IF lines = 0 THEN Line END
          ELSIF Starts(mem, "<li", i) THEN IF lines = 0 THEN Line END; Letter(8226); Texts.Write(w, " "); space := TRUE
          END;
          WHILE (i < n) & (mem[i] # ">") DO INC(i) END; INC(i)
        ELSIF c = "&" THEN k := 0;
          IF Starts(mem, "&amp;", i) THEN Letter(38); k := 5 ELSIF Starts(mem, "&lt;", i) THEN Letter(60); k := 4 ELSIF Starts(mem, "&gt;", i) THEN Letter(62); k := 4 ELSIF Starts(mem, "&quot;", i) THEN Letter(34); k := 6
          ELSIF Starts(mem, "&nbsp;", i) THEN Texts.Write(w, " "); k := 6
          ELSIF (mem[i + 1] = "#") & (mem[i + 2] >= "0") & (mem[i + 2] <= "9") THEN k := 0; i := i + 2; WHILE (mem[i] >= "0") & (mem[i] <= "9") & (k < 100000) DO k := k * 10 + ORD(mem[i]) - 48; INC(i) END; Letter(k); k := ORD(mem[i] = ";"); IF k = 0 THEN DEC(i); k := 1 END
          ELSE Letter(38); k := 1
          END; i := i + k
        ELSIF c <= " " THEN IF ~space THEN Texts.Write(w, " "); space := TRUE END; INC(i)
        ELSE Texts.Write(w, c); space := FALSE; lines := 0; INC(i)
        END
      END
    END
  END Plain;

  PROCEDURE Opened(ok: BOOLEAN; t: INTEGER);
    VAR m: Name; F: Viewers.Frame; T: Texts.Text;
  BEGIN
    IF ok THEN Plain;
      IF t = 1 THEN Texts.WriteLn(w); Texts.Append(Oberon.Log, w)   (* asked from the phone: a viewer would not be seen there *)
      ELSE NameOf(url, m); IF Ends(m, ".html") THEN m := "Page.Text" END; T := Texts.New(); Texts.Append(T, w); Texts.Clean(T); F := System.NewViewer(T, m, "", Viewers.USER)
      END
    END
  END Opened;

  PROCEDURE Open*;   (* Web.Open https://... : a text or the words of a page, in a viewer (up to 1 MB); nothing is stored. NORA is for real pages *)
    VAR u: Url; f: Name;
  BEGIN Parameters(u, f); IF u[0] = 0X THEN Str("Web.Open address"); End ELSIF ~Start(u, "", Opened, ORD(Oberon.FromPhone())) THEN Str("32 wait already"); End END
  END Open;

  PROCEDURE Stop*;   (* the one that comes now, and all that wait *)
  BEGIN IF st # idle THEN nq := 0; Fail("stopped") ELSE Str("nothing comes"); End END
  END Stop;

  PROCEDURE Show*;
    VAR i: INTEGER;
  BEGIN IF st = idle THEN Str("nothing comes") ELSE Str(url); Str("  "); Texts.WriteInt(W, size DIV 1024, 0); Str(" KB so far") END; End; FOR i := 0 TO nq - 1 DO Str("  waits: "); Str(qUrl[i]); End END
  END Show;

  PROCEDURE AtEnd; BEGIN Shut; IF fh >= 0 THEN File.Close(fh); fh := -1 END END AtEnd;

  PROCEDURE Init;
  BEGIN Texts.OpenWriter(W); st := idle; nq := 0; conn := -1; fh := -1; n := 0; done := NIL; tested := -1; task := Oberon.NewTask(Work, 1); Oberon.Install(task); Modules.AtEnd(AtEnd)
  END Init;

BEGIN Init
END Web.
