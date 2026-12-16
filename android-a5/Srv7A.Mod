MODULE Srv7A;  (* SRV 7A (16 dec 2026, Toor7 A4): the phone is a server and keeps its interface.
     Pion: "toate 3 dispozitivele ... sa poata comunica intre ele ca si cum ar fi servere, dar sa aiba interfata
     utilizabila ca Pixipogo".
     SERVER, on port 7007 of every network (OLLX 14: Net.ListenAll), asked in every frame with Net.Ready, so the
       screen never waits. It speaks like the laptop's Net1 (Toor7-82), so the same page and the same tools work:
         /           the Cube page (cube31.html, Page7A)
         /api/cub    the cube in JSON: {"machine":..,"objects":[[x,y,z,kind,"name",size,corner],..]}
                     kind 0 file, 1 machine, 2 fairy (as on the laptop)
         /f/X,Y,Z/NAME   a file of the cube
       One connection at a time (Net's input buffer is shared), each answered and closed; 3 s at most.
     CLIENT: VISIT a corner (CUBE screen): the address of corners.txt ("k NAME HOST:PORT") is asked for /api/cub
       over Tcp3 (the window carries the bytes); the other machine's cube is shown in the same 3D view.
     Pion & Claude, 16.12.2026 *)
  IMPORT Net, Clock, File, Tcp3, Fs2, Kern7A, Page7A, Plat7;

  CONST
    PORT* = 7007;
    RB = 4096;       (* a request *)
    AB = 131072;     (* an answer of /api/cub from another machine *)
    OB = 700; NL = 48;
    Home* = 0; Fetching* = 1; Showing* = 2; Failed* = 3;
    NoJob = 0; Cube = 1; Bring = 2; Origin = 3;

  VAR
    ls, con, rn, tCon, served: INTEGER; req: ARRAY RB OF CHAR;
    (* the client *)
    st, conn, an, tAsk, vk: INTEGER; ans: ARRAY AB OF CHAR; sent: BOOLEAN;
    job, jk, code, got, fh, bst, tSeek, seekK: INTEGER; hdr: BOOLEAN; jpath: ARRAY 200 OF CHAR; jhost: ARRAY NL OF CHAR;
    bname, bwhy: ARRAY NL OF CHAR;
    why: ARRAY 80 OF CHAR; vname: ARRAY NL OF CHAR;
    oname: ARRAY OB, NL OF CHAR; ox, oy, oz, okind: ARRAY OB OF INTEGER; no: INTEGER;
    kmap, cmap: ARRAY 343 OF INTEGER;
    crlf: ARRAY 3 OF CHAR;

  (* ---------- strings ---------- *)
  PROCEDURE Len(s: ARRAY OF CHAR): INTEGER;
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO INC(i) END
    RETURN i
  END Len;

  PROCEDURE Copy(s: ARRAY OF CHAR; VAR d: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) & (i < LEN(d) - 1) DO d[i] := s[i]; INC(i) END; d[i] := 0X
  END Copy;

  PROCEDURE Add(VAR d: ARRAY OF CHAR; s: ARRAY OF CHAR);
    VAR i, j: INTEGER;
  BEGIN i := Len(d); j := 0;
    WHILE (j < LEN(s)) & (s[j] # 0X) & (i < LEN(d) - 1) DO d[i] := s[j]; INC(i); INC(j) END; d[i] := 0X
  END Add;

  PROCEDURE Same(a, b: ARRAY OF CHAR): BOOLEAN;   (* both end with 0X *)
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (a[i] = b[i]) & (a[i] # 0X) DO INC(i) END
    RETURN a[i] = b[i]
  END Same;

  (* ---------- the server: writing ---------- *)
  PROCEDURE W(s: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO Net.Write(con, ORD(s[i]) MOD 256); INC(i) END
  END W;

  PROCEDURE N(v: INTEGER);
    VAR t: ARRAY 16 OF CHAR;
  BEGIN t := ""; Kern7A.AddN(t, v); W(t)
  END N;

  PROCEDURE CRLF; BEGIN Net.Write(con, 13); Net.Write(con, 10) END CRLF;

  PROCEDURE Head(code: INTEGER; type: ARRAY OF CHAR; size: INTEGER);
  BEGIN
    W("HTTP/1.0 "); N(code); IF code = 200 THEN W(" OK") ELSE W(" Not Found") END; CRLF;
    W("Content-Type: "); W(type); CRLF;
    IF size >= 0 THEN W("Content-Length: "); N(size); CRLF END;
    W("Access-Control-Allow-Origin: *"); CRLF; W("Connection: close"); CRLF; CRLF
  END Head;

  PROCEDURE Text(code: INTEGER; s: ARRAY OF CHAR);
  BEGIN Head(code, "text/plain; charset=utf-8", Len(s) + 1); W(s); Net.Write(con, 10)
  END Text;

  PROCEDURE J(s: ARRAY OF CHAR);   (* a JSON string *)
    VAR i: INTEGER; c: CHAR;
  BEGIN Net.Write(con, 34); i := 0;
    WHILE (i < LEN(s)) & (s[i] # 0X) DO c := s[i];
      IF (c = 22X) OR (c = "\") THEN Net.Write(con, 92); Net.Write(con, ORD(c))
      ELSIF c >= " " THEN Net.Write(con, ORD(c) MOD 256)
      END;
      INC(i)
    END;
    Net.Write(con, 34)
  END J;

  PROCEDURE ApiCube;   (* the same JSON as the laptop's Net1.ApiCube *)
    VAR i, x, y, z, k, n: INTEGER; s, mn: ARRAY NL OF CHAR; first: BOOLEAN;
  BEGIN
    Head(200, "application/json", -1);
    W("{"); J("machine"); W(":"); Plat7.Machine(mn); J(mn); W(","); J("cube"); W(":"); J("Oberon (Kern7A.Mod)"); W(",");
    J("net"); W(":"); J("Oberon (Srv7A.Mod, OLLX 14)"); W(","); J("objects"); W(":[");
    first := TRUE; i := 0;
    WHILE Kern7A.ThingAt(i, s, x, y, z, k) DO
      IF ~first THEN W(",") END; first := FALSE;
      IF k = Kern7A.Machine0 THEN n := 1 ELSIF k = Kern7A.Fairy0 THEN n := 2 ELSE n := 0 END;
      W("["); N(x); W(","); N(y); W(","); N(z); W(","); N(n); W(","); J(s); W(",0,");
      IF k = Kern7A.Machine0 THEN N(Kern7A.CornerOf(x, y, z)) ELSE W("0") END; W("]");
      INC(i)
    END;
    W("]}"); Net.Write(con, 10)
  END ApiCube;

  PROCEDURE ApiOrigin;   (* {"origin":unix seconds UTC,"now":the same clock now,"id":..,"machine":".."}; origin 0 = none yet *)
    VAR u, id, a: INTEGER; f: ARRAY NL OF CHAR;
  BEGIN
    Head(200, "application/json", -1); W("{"); J("origin"); W(":");
    a := Kern7A.Age();
    IF Kern7A.HasOrigin() & (a >= 0) THEN
      Kern7A.Origin(u, id, f); N(u); W(","); J("now"); W(":"); N(u + a); W(","); J("id"); W(":"); N(id); W(","); J("from"); W(":"); J(f)
    ELSE W("0")
    END;
    W("}"); Net.Write(con, 10)
  END ApiOrigin;

  PROCEDURE Hex(c: CHAR): INTEGER;
    VAR v: INTEGER;
  BEGIN
    IF (c >= "0") & (c <= "9") THEN v := ORD(c) - ORD("0")
    ELSIF (c >= "a") & (c <= "f") THEN v := ORD(c) - ORD("a") + 10
    ELSIF (c >= "A") & (c <= "F") THEN v := ORD(c) - ORD("A") + 10
    ELSE v := -1
    END
    RETURN v
  END Hex;

  PROCEDURE AFile(VAR path: ARRAY OF CHAR);   (* /f/X,Y,Z/NAME *)
    VAR x, y, z, i, j, kind, h, c, n: INTEGER; nm, s: ARRAY NL OF CHAR; found: BOOLEAN;
  BEGIN
    x := ORD(path[3]) - ORD("0"); y := ORD(path[5]) - ORD("0"); z := ORD(path[7]) - ORD("0");
    i := 9; j := 0;
    WHILE (path[i] # 0X) & (j < NL - 1) DO
      IF (path[i] = "%") & (Hex(path[i + 1]) >= 0) & (Hex(path[i + 2]) >= 0) THEN
        nm[j] := CHR(Hex(path[i + 1]) * 16 + Hex(path[i + 2])); i := i + 3
      ELSE nm[j] := path[i]; INC(i)
      END;
      INC(j)
    END;
    nm[j] := 0X;
    found := FALSE; j := 0;
    WHILE ~found & Kern7A.ThingIn(x, y, z, j, s, kind) DO
      IF (kind = Kern7A.File0) & Same(s, nm) THEN found := TRUE END; INC(j)
    END;
    h := -1; IF found THEN h := File.Open(nm) END;
    IF h < 0 THEN Text(404, "nothing with this name in the cell")
    ELSE
      n := 0; c := File.Read(h); WHILE c >= 0 DO INC(n); c := File.Read(h) END; File.Close(h);
      Head(200, "application/octet-stream", n);
      h := File.Open(nm); c := File.Read(h); WHILE c >= 0 DO Net.Write(con, c); c := File.Read(h) END; File.Close(h)
    END
  END AFile;

  PROCEDURE Answer;   (* the request is in req[0..rn-1] *)
    VAR path: ARRAY 200 OF CHAR; i, j: INTEGER; s: ARRAY 80 OF CHAR;
  BEGIN
    i := 0; WHILE (i < rn) & (req[i] # " ") DO INC(i) END; INC(i);
    j := 0; WHILE (i < rn) & (req[i] > " ") & (req[i] # "?") & (j < LEN(path) - 1) DO path[j] := req[i]; INC(i); INC(j) END; path[j] := 0X;
    IF ~((req[0] = "G") & (req[1] = "E") & (req[2] = "T")) THEN Text(404, "only GET")
    ELSIF Same(path, "/") OR Same(path, "/index.html") THEN Head(200, "text/html; charset=utf-8", Page7A.Len()); Page7A.Write(con)
    ELSIF Same(path, "/api/cub") THEN ApiCube
    ELSIF Same(path, "/api/origin") THEN ApiOrigin
    ELSIF (j > 9) & (path[1] = "f") & (path[2] = "/") & (path[3] >= "0") & (path[3] <= "6") & (path[4] = ",")
      & (path[5] >= "0") & (path[5] <= "6") & (path[6] = ",") & (path[7] >= "0") & (path[7] <= "6") & (path[8] = "/") THEN AFile(path)
    ELSE Text(404, "does not exist")
    END;
    INC(served);
    IF served <= 3 THEN s := "server: answered "; Add(s, path); Kern7A.Say(s) END
  END Answer;

  PROCEDURE Ended(VAR s: ARRAY OF CHAR; n: INTEGER): BOOLEAN;   (* CR LF CR LF (or LF LF) at the end *)
  BEGIN RETURN (n >= 4) & (s[n - 4] = 0DX) & (s[n - 3] = 0AX) & (s[n - 2] = 0DX) & (s[n - 1] = 0AX)
    OR (n >= 2) & (s[n - 2] = 0AX) & (s[n - 1] = 0AX)
  END Ended;

  PROCEDURE Serve;   (* in every frame: never waits *)
    VAR b: INTEGER; done: BOOLEAN;
  BEGIN
    IF ls >= 0 THEN
      IF (con < 0) & (Net.Ready(ls) = 1) THEN con := Net.Accept(ls); rn := 0; tCon := Clock.Ms() END;
      IF con >= 0 THEN
        done := FALSE;
        WHILE ~done & (Net.Ready(con) = 1) DO
          b := Net.Read(con);
          IF b < 0 THEN done := TRUE
          ELSE
            IF rn < RB THEN req[rn] := CHR(b); INC(rn) END;
            IF Ended(req, rn) THEN Answer; done := TRUE END
          END
        END;
        IF done OR (Clock.Ms() - tCon > 3000) THEN Net.Close(con); con := -1 END
      END
    END
  END Serve;

  (* ---------- the client: one job at a time, over Tcp3 (the window carries the bytes) ----------
     CUBE    GET /api/cub of a corner's machine: its cube, shown in the CUBE screen (VISIT)
     BRING   GET /f/X,Y,Z/NAME of the visited machine: the file comes into this cube (Pixipogo's FS), a song for
             PHILOMEL, a cartridge for the games (A5/F2, Pion: "aduce" - here BRING, the system is in English)
     ORIGIN  GET /api/origin of the corners, every 20 s, while this Toor7 has no origin yet *)
  PROCEDURE Addr(k: INTEGER; VAR host: ARRAY OF CHAR; VAR port: INTEGER): BOOLEAN;   (* corners.txt: HOST:PORT (80 if none) *)
    VAR a: ARRAY NL OF CHAR; i: INTEGER;
  BEGIN
    Kern7A.Address(k, a); i := 0; WHILE (a[i] # 0X) & (a[i] # ":") DO host[i] := a[i]; INC(i) END; host[i] := 0X;
    port := 0; IF a[i] = ":" THEN INC(i); WHILE (a[i] >= "0") & (a[i] <= "9") DO port := port * 10 + ORD(a[i]) - ORD("0"); INC(i) END END;
    IF port = 0 THEN port := 80 END
    RETURN host[0] # 0X
  END Addr;

  PROCEDURE Stop;
  BEGIN IF conn >= 0 THEN Tcp3.Close(conn); conn := -1 END; IF fh >= 0 THEN File.Close(fh); fh := -1 END; job := NoJob
  END Stop;

  PROCEDURE Begin(kind, k: INTEGER; p: ARRAY OF CHAR): BOOLEAN;   (* a new job for the machine of corner k *)
    VAR port: INTEGER; ok: BOOLEAN;
  BEGIN
    Stop; ok := Addr(k, jhost, port);
    IF ok THEN
      conn := Tcp3.Open(jhost, port); ok := conn >= 0;
      IF ok THEN job := kind; jk := k; Copy(p, jpath); sent := FALSE; hdr := FALSE; code := 0; an := 0; got := 0; tAsk := Clock.Ms() END
    END
    RETURN ok
  END Begin;

  PROCEDURE Fail(w: ARRAY OF CHAR);   (* the CUBE job failed *)
  BEGIN Copy(w, why); st := Failed; Stop; Kern7A.Say(w)
  END Fail;

  PROCEDURE Visit*(k: INTEGER);   (* the machine of corner k *)
    VAR a: ARRAY NL OF CHAR; s: ARRAY 100 OF CHAR;
  BEGIN
    Kern7A.Address(k, a); Kern7A.Machine(k, vname); vk := k; no := 0;
    IF a[0] = 0X THEN Fail("this corner has no address in corners.txt")
    ELSIF ~Begin(Cube, k, "/api/cub") THEN Fail("no free connection")
    ELSE st := Fetching; s := "visit corner "; Kern7A.AddN(s, k); Add(s, ": "); Add(s, a); Kern7A.Say(s)
    END
  END Visit;

  PROCEDURE Leave*;   (* back to this machine's cube *)
  BEGIN IF (job = Cube) OR (job = Bring) THEN Stop END; st := Home
  END Leave;

  PROCEDURE State*(): INTEGER;
  BEGIN RETURN st
  END State;

  PROCEDURE Viewing*(): BOOLEAN;
  BEGIN RETURN st = Showing
  END Viewing;

  PROCEDURE Why*(VAR s: ARRAY OF CHAR);
  BEGIN Copy(why, s)
  END Why;

  PROCEDURE ViewName*(VAR s: ARRAY OF CHAR);
  BEGIN Copy(vname, s)
  END ViewName;

  PROCEDURE Hexd(v: INTEGER): CHAR;
    VAR c: CHAR;
  BEGIN IF v < 10 THEN c := CHR(ORD("0") + v) ELSE c := CHR(ORD("A") + v - 10) END
    RETURN c
  END Hexd;

  PROCEDURE BringFile*(x, y, z: INTEGER; nm: ARRAY OF CHAR);   (* a file of the visited cube comes here *)
    VAR p: ARRAY 200 OF CHAR; i, j: INTEGER; c: CHAR; s: ARRAY 100 OF CHAR;
  BEGIN
    IF st = Showing THEN
      p := "/f/"; Kern7A.AddN(p, x); Add(p, ","); Kern7A.AddN(p, y); Add(p, ","); Kern7A.AddN(p, z); Add(p, "/");
      i := 0; j := Len(p);
      WHILE (nm[i] # 0X) & (j < LEN(p) - 4) DO c := nm[i];
        IF (c >= "a") & (c <= "z") OR (c >= "A") & (c <= "Z") OR (c >= "0") & (c <= "9") OR (c = ".") OR (c = "-") OR (c = "_") THEN p[j] := c; INC(j)
        ELSE p[j] := "%"; p[j + 1] := Hexd(ORD(c) DIV 16 MOD 16); p[j + 2] := Hexd(ORD(c) MOD 16); j := j + 3
        END;
        INC(i)
      END;
      p[j] := 0X;
      Copy(nm, bname);
      IF Fs2.Exists(bname) THEN Copy("2-", bname); Add(bname, nm) END;   (* a file of this name is here already: it stays *)
      IF Begin(Bring, vk, p) THEN
        fh := File.Create(bname); bst := 1;
        IF fh < 0 THEN Stop; bst := 3; Copy("this file cannot be written here", bwhy) END;
        s := "bring "; Add(s, nm); Add(s, " from "); Add(s, vname); Kern7A.Say(s)
      ELSE bst := 3; Copy("no free connection", bwhy)
      END
    END
  END BringFile;

  PROCEDURE BringState*(): INTEGER;   (* 0 nothing, 1 coming, 2 here, 3 failed *)
  BEGIN RETURN bst
  END BringState;

  PROCEDURE BringInfo*(VAR nm, w: ARRAY OF CHAR; VAR bytes: INTEGER);
  BEGIN Copy(bname, nm); Copy(bwhy, w); bytes := got
  END BringInfo;

  PROCEDURE Int(VAR p: INTEGER; VAR v: INTEGER): BOOLEAN;
    VAR neg, ok: BOOLEAN;
  BEGIN
    WHILE (p < an) & (ans[p] = " ") DO INC(p) END;
    neg := (p < an) & (ans[p] = "-"); IF neg THEN INC(p) END;
    ok := (p < an) & (ans[p] >= "0") & (ans[p] <= "9"); v := 0;
    WHILE (p < an) & (ans[p] >= "0") & (ans[p] <= "9") DO v := v * 10 + ORD(ans[p]) - ORD("0"); INC(p) END;
    IF neg THEN v := -v END;
    WHILE (p < an) & ((ans[p] = " ") OR (ans[p] = ",")) DO INC(p) END
    RETURN ok
  END Int;

  PROCEDURE Parse;   (* [x,y,z,kind,"name",size,corner], ... *)
    VAR p, x, y, z, k, i, c, j: INTEGER; nm: ARRAY NL OF CHAR; ok: BOOLEAN; s: ARRAY 80 OF CHAR;
  BEGIN
    FOR i := 0 TO 342 DO kmap[i] := -1; cmap[i] := 0 END;
    no := 0; p := 0;
    WHILE (p + 9 < an) & ~((ans[p] = "o") & (ans[p + 1] = "b") & (ans[p + 2] = "j") & (ans[p + 7] = 22X)) DO INC(p) END;
    WHILE (p < an) & (ans[p] # "[") DO INC(p) END; INC(p);
    WHILE p < an DO
      WHILE (p < an) & (ans[p] # "[") & (ans[p] # "]") DO INC(p) END;
      IF (p < an) & (ans[p] = "[") THEN
        INC(p);
        ok := Int(p, x) & Int(p, y) & Int(p, z) & Int(p, k);
        WHILE (p < an) & (ans[p] # 22X) DO INC(p) END; INC(p);
        j := 0; WHILE (p < an) & (ans[p] # 22X) DO IF ans[p] = "\" THEN INC(p) END; IF j < NL - 1 THEN nm[j] := ans[p]; INC(j) END; INC(p) END; nm[j] := 0X;
        WHILE (p < an) & (ans[p] # "]") DO INC(p) END; INC(p);
        IF ok & (x >= 0) & (x < 7) & (y >= 0) & (y < 7) & (z >= 0) & (z < 7) & (no < OB) THEN
          Copy(nm, oname[no]); ox[no] := x; oy[no] := y; oz[no] := z;
          IF k = 1 THEN okind[no] := Kern7A.Machine0 ELSIF k >= 2 THEN okind[no] := Kern7A.Fairy0 ELSE okind[no] := Kern7A.File0 END;
          c := x * 49 + y * 7 + z; INC(cmap[c]); IF okind[no] > kmap[c] THEN kmap[c] := okind[no] END;
          INC(no)
        END
      ELSE p := an
      END
    END;
    s := "cube of "; Add(s, vname); Add(s, ": "); Kern7A.AddN(s, no); Add(s, " things"); Kern7A.Say(s)
  END Parse;

  PROCEDURE Field(key: ARRAY OF CHAR): INTEGER;   (* "key":number in ans; -1 = none *)
    VAR p, i, v: INTEGER; ok: BOOLEAN;
  BEGIN v := -1; p := 0;
    WHILE p < an DO
      IF ans[p] = 22X THEN
        i := 0; WHILE (key[i] # 0X) & (p + 1 + i < an) & (ans[p + 1 + i] = key[i]) DO INC(i) END;
        IF (key[i] = 0X) & (p + 2 + i < an) & (ans[p + 1 + i] = 22X) & (ans[p + 2 + i] = ":") THEN
          p := p + 3 + i; ok := Int(p, v); IF ~ok THEN v := -1 END; p := an
        END
      END;
      INC(p)
    END
    RETURN v
  END Field;

  PROCEDURE Done;   (* the job's answer is whole *)
    VAR u, n, id: INTEGER; s: ARRAY 100 OF CHAR; m: ARRAY NL OF CHAR;
  BEGIN
    IF job = Cube THEN Stop; Parse; IF no > 0 THEN st := Showing ELSE Fail("the answer had no cube in it") END
    ELSIF job = Bring THEN
      File.Close(fh); fh := -1;
      IF code = 200 THEN
        bst := 2; IF Fs2.Add(bname) >= 0 THEN END; Kern7A.Refresh;
        s := "brought "; Add(s, bname); Add(s, ": "); Kern7A.AddN(s, got); Add(s, " bytes"); Kern7A.Say(s)
      ELSE File.Delete(bname); bst := 3; Copy("the other machine said no", bwhy); Kern7A.Say(bwhy)
      END;
      Stop
    ELSIF job = Origin THEN
      u := Field("origin"); n := Field("now"); id := Field("id"); Kern7A.Machine(jk, m); Stop;
      IF u > 0 THEN Kern7A.Adopt(u, n, id, m) END
    ELSE Stop
    END
  END Done;

  PROCEDURE Pump;   (* in every frame, while a job runs *)
    VAR r: ARRAY 300 OF CHAR; t, b, lim: INTEGER;
  BEGIN
    Tcp3.Poll; t := Tcp3.State(conn);
    IF (t = Tcp3.Opened) & ~sent THEN
      r := "GET "; Add(r, jpath); Add(r, " HTTP/1.0"); Add(r, crlf); Add(r, "Host: "); Add(r, jhost); Add(r, crlf);
      Add(r, "Connection: close"); Add(r, crlf); Add(r, crlf);
      Tcp3.Send(conn, r, Len(r)); sent := TRUE
    END;
    WHILE Tcp3.Avail(conn) > 0 DO
      b := Tcp3.Get(conn); tAsk := Clock.Ms();
      IF ~hdr THEN   (* the head: the code, then up to the empty line *)
        IF an < AB THEN ans[an] := CHR(b); INC(an) END;
        IF (an = 12) & (ans[0] = "H") THEN code := (ORD(ans[9]) - ORD("0")) * 100 + (ORD(ans[10]) - ORD("0")) * 10 + ORD(ans[11]) - ORD("0") END;
        IF Ended(ans, an) THEN hdr := TRUE; IF job # Bring THEN an := 0 END END
      ELSIF job = Bring THEN File.Write(fh, b); INC(got)
      ELSIF an < AB THEN ans[an] := CHR(b); INC(an)
      END
    END;
    IF job = Bring THEN lim := 15000 ELSIF job = Origin THEN lim := 5000 ELSE lim := 9000 END;
    IF t = Tcp3.Closed THEN Done
    ELSIF t = Tcp3.Failed THEN
      Tcp3.Error(conn, r);
      IF job = Cube THEN Fail(r) ELSIF job = Bring THEN Stop; File.Delete(bname); bst := 3; Copy(r, bwhy) ELSE Stop END
    ELSIF Clock.Ms() - tAsk > lim THEN
      IF job = Cube THEN Fail("no answer in 9 s") ELSIF job = Bring THEN Stop; File.Delete(bname); bst := 3; Copy("no answer", bwhy) ELSE Stop END
    END
  END Pump;

  PROCEDURE SeekOrigin;   (* no origin yet: ask the corners, one every 20 s *)
    VAR k, i: INTEGER; a: ARRAY NL OF CHAR;
  BEGIN
    IF ~Kern7A.HasOrigin() & (job = NoJob) & (Clock.Ms() - tSeek > 20000) THEN
      tSeek := Clock.Ms(); k := 0; i := 0;
      WHILE (k = 0) & (i < 7) DO
        seekK := seekK MOD 7 + 1; Kern7A.Address(seekK, a); IF a[0] # 0X THEN k := seekK END; INC(i)
      END;
      IF k > 0 THEN IF Begin(Origin, k, "/api/origin") THEN END END
    END
  END SeekOrigin;

  PROCEDURE KindAt*(x, y, z: INTEGER): INTEGER;
  BEGIN RETURN kmap[x * 49 + y * 7 + z]
  END KindAt;

  PROCEDURE Count*(x, y, z: INTEGER): INTEGER;
  BEGIN RETURN cmap[x * 49 + y * 7 + z]
  END Count;

  PROCEDURE ThingIn*(x, y, z, j: INTEGER; VAR s: ARRAY OF CHAR; VAR kind: INTEGER): BOOLEAN;
    VAR i, c: INTEGER; ok: BOOLEAN;
  BEGIN ok := FALSE; c := 0; i := 0;
    WHILE ~ok & (i < no) DO
      IF (ox[i] = x) & (oy[i] = y) & (oz[i] = z) THEN
        IF c = j THEN Copy(oname[i], s); kind := okind[i]; ok := TRUE END; INC(c)
      END;
      INC(i)
    END
    RETURN ok
  END ThingIn;

  (* ---------- every frame ---------- *)
  PROCEDURE Tick*;
  BEGIN Serve; IF job # NoJob THEN Pump END; SeekOrigin
  END Tick;

  PROCEDURE Start*;
    VAR s: ARRAY 80 OF CHAR;
  BEGIN
    ls := Net.ListenAll(PORT);
    IF ls >= 0 THEN s := "server: the cube on port "; Kern7A.AddN(s, PORT); Add(s, " of every network"); Kern7A.Say(s)
    ELSE Kern7A.Say("server: port 7007 could not be opened")
    END
  END Start;

  PROCEDURE Listening*(): BOOLEAN;
  BEGIN RETURN ls >= 0
  END Listening;

  PROCEDURE Served*(): INTEGER;
  BEGIN RETURN served
  END Served;

BEGIN crlf[0] := 0DX; crlf[1] := 0AX; crlf[2] := 0X; ls := -1; con := -1; job := NoJob; fh := -1; bst := 0; tSeek := -20000; seekK := 0; bname := ""; bwhy := ""; conn := -1; st := Home; served := 0; no := 0; why := ""; vname := "";
  FOR an := 0 TO 342 DO kmap[an] := -1; cmap[an] := 0 END; an := 0
END Srv7A.
