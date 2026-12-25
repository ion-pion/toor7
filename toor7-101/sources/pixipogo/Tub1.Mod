MODULE Tub1;  (* TUB 1 (1 Dec 2026, Ozana Solo 3): YouTube read directly, without JavaScript, as NewPipe does.
     Pion: "let's make it somehow able to read YouTube directly".
     YouTube's own apps talk to it in JSON ("InnerTube", youtubei/v1): Ozana asks the same way, over her own HTTPS.
       search   POST https://www.youtube.com/youtubei/v1/search   {"context":{"client":{WEB ...}},"query":"..."}
                -> ToHtml: a page of the films found (picture, title, length, channel), each a link "nora:yt?ID"
       player   POST https://www.youtube.com/youtubei/v1/player   {"context":{"client":{ANDROID_VR ...}},"videoId":"ID"}
                -> Pick: the address of a file with picture and sound together (mostly itag 18, 360p MP4),
                   played by her own player.
     YouTube changes these often. The clients asked (their names, versions, the program they say they are) can be
     changed without a new build: the file ozana-yt.txt in HOME, one client a line, tried in order:
       NAME|VERSION|NUMBER|USER-AGENT|MORE JSON OF THE CLIENT
     e.g. ANDROID_VR|1.62.27|28|com.google.android.apps.youtube.vr.oculus/1.62.27 (Linux; U; Android 12L; eureka-user Build/SQ3A.220605.009.A1) gzip|"deviceMake":"Oculus","deviceModel":"Quest 3","androidSdkVersion":32,"osName":"Android","osVersion":"12L"
     This is not YouTube"s own way (no ads, no YouTube player): it is against YouTube"s terms, as NewPipe and yt-dlp are.
   Pion & Claude, 1.12.2026 *)

  IMPORT File;

  CONST
    JB = 3000000;   (* the most bytes of an answer read *)
    MI = 30;        (* films on a page *)
    MC = 4;         (* clients *)
    SEARCH* = "https://www.youtube.com/youtubei/v1/search?prettyPrint=false";
    PLAYER* = "https://www.youtube.com/youtubei/v1/player?prettyPrint=false";
    WEBV = "2.20251120.01.00";

  VAR
    jb: ARRAY JB OF CHAR; jn, fEnd: INTEGER;
    cName, cVer, cNum: ARRAY MC, 40 OF CHAR; cUa: ARRAY MC, 200 OF CHAR; cMore: ARRAY MC, 300 OF CHAR; nc: INTEGER;
    why: ARRAY 200 OF CHAR;

  (* ---------- strings ---------- *)

  PROCEDURE Len(VAR s: ARRAY OF CHAR): INTEGER;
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
  BEGIN
    j := Len(d); i := 0;
    WHILE (i < LEN(s)) & (s[i] # 0X) & (j < LEN(d) - 1) DO d[j] := s[i]; INC(i); INC(j) END; d[j] := 0X
  END Add;

  PROCEDURE AddC(VAR d: ARRAY OF CHAR; c: CHAR);
    VAR j: INTEGER;
  BEGIN j := Len(d); IF j < LEN(d) - 1 THEN d[j] := c; d[j + 1] := 0X END
  END AddC;

  PROCEDURE Starts(VAR s: ARRAY OF CHAR; p: ARRAY OF CHAR): BOOLEAN;
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(p)) & (p[i] # 0X) & (i < LEN(s)) & (s[i] = p[i]) DO INC(i) END
    RETURN (i >= LEN(p)) OR (p[i] = 0X)
  END Starts;

  PROCEDURE FindIn(VAR s: ARRAY OF CHAR; p: ARRAY OF CHAR): INTEGER;   (* where p is in s, -1 *)
    VAR i, k, r: INTEGER;
  BEGIN
    r := -1; i := 0;
    WHILE (r < 0) & (i < LEN(s)) & (s[i] # 0X) DO
      k := 0; WHILE (k < LEN(p)) & (p[k] # 0X) & (i + k < LEN(s)) & (s[i + k] = p[k]) DO INC(k) END;
      IF (k >= LEN(p)) OR (p[k] = 0X) THEN r := i END;
      INC(i)
    END
    RETURN r
  END FindIn;

  (* ---------- the answer, in jb ---------- *)

  PROCEDURE Load(name: ARRAY OF CHAR): BOOLEAN;
    VAR h, c: INTEGER;
  BEGIN
    jn := 0; h := File.Open(name);
    IF h >= 0 THEN
      c := File.Read(h); WHILE (c >= 0) & (jn < JB - 1) DO jb[jn] := CHR(c); INC(jn); c := File.Read(h) END;
      File.Close(h)
    END;
    jb[jn] := 0X
    RETURN jn > 0
  END Load;

  PROCEDURE Eq(a, p: CHAR): BOOLEAN;   (* ` in a pattern stands for " *)
  BEGIN RETURN (a = p) OR (p = "`") & (a = 22X)
  END Eq;

  PROCEDURE Find(p: ARRAY OF CHAR; from, to: INTEGER): INTEGER;   (* where p starts in jb[from .. to), -1; its end in fEnd *)
    VAR i, j, k, r, pl: INTEGER;   (* spaces after : , { [ in the answer do not matter (pretty JSON) *)
  BEGIN
    pl := 0; WHILE (pl < LEN(p)) & (p[pl] # 0X) DO INC(pl) END;
    IF to > jn THEN to := jn END;
    r := -1; i := from; IF i < 0 THEN i := 0 END;
    WHILE (r < 0) & (i + pl <= to) DO
      IF Eq(jb[i], p[0]) THEN
        j := i + 1; k := 1;
        WHILE (k < pl) & (j < to) DO
          IF ((p[k - 1] = ":") OR (p[k - 1] = ",") OR (p[k - 1] = "{") OR (p[k - 1] = "[")) & (jb[j] = " ") THEN INC(j)
          ELSIF Eq(jb[j], p[k]) THEN INC(j); INC(k)
          ELSE j := to + 1
          END
        END;
        IF (k = pl) & (j <= to) THEN r := i; fEnd := j END
      END;
      INC(i)
    END
    RETURN r
  END Find;

  PROCEDURE Hex(c: CHAR): INTEGER;
    VAR d: INTEGER;
  BEGIN
    IF (c >= "0") & (c <= "9") THEN d := ORD(c) - ORD("0") ELSIF (c >= "a") & (c <= "f") THEN d := ORD(c) - ORD("a") + 10
    ELSIF (c >= "A") & (c <= "F") THEN d := ORD(c) - ORD("A") + 10 ELSE d := 0
    END
    RETURN d
  END Hex;

  PROCEDURE Put(VAR s: ARRAY OF CHAR; VAR k: INTEGER; b: INTEGER);
  BEGIN IF k < LEN(s) - 1 THEN s[k] := CHR(b); INC(k) END
  END Put;

  PROCEDURE Str(p: INTEGER; VAR s: ARRAY OF CHAR);   (* the JSON string starting at jb[p] (after its "), unescaped, UTF-8 *)
    VAR k, u: INTEGER; c: CHAR;
  BEGIN
    k := 0;
    WHILE (p < jn) & (jb[p] # 22X) DO
      c := jb[p];
      IF (c = "\") & (p + 1 < jn) THEN
        INC(p); c := jb[p];
        IF c = "n" THEN Put(s, k, 10) ELSIF c = "t" THEN Put(s, k, 9) ELSIF (c = "r") OR (c = "b") OR (c = "f") THEN
        ELSIF (c = "u") & (p + 4 < jn) THEN
          u := Hex(jb[p + 1]) * 4096 + Hex(jb[p + 2]) * 256 + Hex(jb[p + 3]) * 16 + Hex(jb[p + 4]); p := p + 4;
          IF u < 128 THEN Put(s, k, u)
          ELSIF u < 2048 THEN Put(s, k, 192 + u DIV 64); Put(s, k, 128 + u MOD 64)
          ELSIF (u < 0D800H) OR (u > 0DFFFH) THEN Put(s, k, 224 + u DIV 4096); Put(s, k, 128 + u DIV 64 MOD 64); Put(s, k, 128 + u MOD 64)
          ELSE Put(s, k, ORD("?"))   (* half of a pair (an emoji): left out *)
          END
        ELSE Put(s, k, ORD(c))
        END
      ELSE Put(s, k, ORD(c))
      END;
      INC(p)
    END;
    s[k] := 0X
  END Str;

  PROCEDURE After(key: ARRAY OF CHAR; from, to: INTEGER; VAR s: ARRAY OF CHAR): BOOLEAN;   (* the string after key *)
    VAR p: INTEGER;
  BEGIN
    p := Find(key, from, to); s[0] := 0X;
    IF p >= 0 THEN Str(fEnd, s) END
    RETURN p >= 0
  END After;

  PROCEDURE Num(from, to: INTEGER; key: ARRAY OF CHAR): INTEGER;   (* the number after key, -1 *)
    VAR p, v: INTEGER;
  BEGIN
    v := -1; p := Find(key, from, to);
    IF p >= 0 THEN
      p := fEnd; v := 0;
      WHILE (p < jn) & (jb[p] >= "0") & (jb[p] <= "9") & (v < 100000000) DO v := v * 10 + ORD(jb[p]) - ORD("0"); INC(p) END
    END
    RETURN v
  END Num;

  (* ---------- the clients ---------- *)

  PROCEDURE Client(n, v, num, ua, more: ARRAY OF CHAR);
  BEGIN
    IF nc < MC THEN Copy(n, cName[nc]); Copy(v, cVer[nc]); Copy(num, cNum[nc]); Copy(ua, cUa[nc]); Copy(more, cMore[nc]); INC(nc) END
  END Client;

  PROCEDURE Clients*(): INTEGER;   (* how many clients are tried for a film (ozana-yt.txt, or the ones known here) *)
    VAR h, c, part, k: INTEGER; f: ARRAY 5, 300 OF CHAR;
  BEGIN
    nc := 0; h := File.Open("ozana-yt.txt");
    IF h >= 0 THEN
      c := File.Read(h); part := 0; k := 0; f[0][0] := 0X;
      WHILE c >= 0 DO
        IF c = 10 THEN
          f[part][k] := 0X; IF (part >= 3) & (f[0][0] # 0X) THEN WHILE part < 4 DO INC(part); f[part][0] := 0X END; Client(f[0], f[1], f[2], f[3], f[4]) END;
          part := 0; k := 0
        ELSIF (c = ORD("|")) & (part < 4) THEN f[part][k] := 0X; INC(part); k := 0
        ELSIF (c # 13) & (k < 299) THEN f[part][k] := CHR(c); INC(k)
        END;
        c := File.Read(h)
      END;
      f[part][k] := 0X; IF (part >= 3) & (f[0][0] # 0X) THEN WHILE part < 4 DO INC(part); f[part][0] := 0X END; Client(f[0], f[1], f[2], f[3], f[4]) END;
      File.Close(h)
    END;
    IF nc = 0 THEN
      Client("ANDROID_VR", "1.62.27", "28",
        "com.google.android.apps.youtube.vr.oculus/1.62.27 (Linux; U; Android 12L; eureka-user Build/SQ3A.220605.009.A1) gzip",
        "`deviceMake`:`Oculus`,`deviceModel`:`Quest 3`,`androidSdkVersion`:32,`osName`:`Android`,`osVersion`:`12L`");
      Client("IOS", "20.10.4", "5",
        "com.google.ios.youtube/20.10.4 (iPhone16,2; U; CPU iOS 18_3_2 like Mac OS X;)",
        "`deviceMake`:`Apple`,`deviceModel`:`iPhone16,2`,`osName`:`iPhone`,`osVersion`:`18.3.2.22D82`");
      Client("TVHTML5", "7.20250120.19.00", "7", "Mozilla/5.0 (ChromiumStylePlatform) Cobalt/Version", "")
    END
    RETURN nc
  END Clients;

  PROCEDURE W(h: INTEGER; s: ARRAY OF CHAR);   (* ` is written as " (Oberon's strings cannot hold ") *)
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO IF s[i] = "`" THEN File.Write(h, 22H) ELSE File.Write(h, ORD(s[i]) MOD 256) END; INC(i) END
  END W;

  PROCEDURE WJ(h: INTEGER; s: ARRAY OF CHAR);   (* s as a JSON string's letters *)
    VAR i: INTEGER;
  BEGIN
    i := 0;
    WHILE (i < LEN(s)) & (s[i] # 0X) DO
      IF (s[i] = 22X) OR (s[i] = "\") THEN File.Write(h, ORD("\")) END;
      IF ORD(s[i]) >= 32 THEN File.Write(h, ORD(s[i]) MOD 256) END;
      INC(i)
    END
  END WJ;

  PROCEDURE SearchAsk*(term: ARRAY OF CHAR; VAR headers: ARRAY OF CHAR);   (* writes web-body.txt; the headers for Http8.Extra *)
    VAR h: INTEGER;
  BEGIN
    h := File.Create("web-body.txt");
    IF h >= 0 THEN
      W(h, "{`context`:{`client`:{`clientName`:`WEB`,`clientVersion`:`"); W(h, WEBV); W(h, "`,`hl`:`en`,`gl`:`US`}},`query`:`");
      WJ(h, term); W(h, "`,`params`:`EgIQAQ%3D%3D`}"); File.Close(h)
    END;
    Copy("X-YouTube-Client-Name: 1|X-YouTube-Client-Version: ", headers); Add(headers, WEBV);
    Add(headers, "|Origin: https://www.youtube.com")
  END SearchAsk;

  PROCEDURE PlayerAsk*(id: ARRAY OF CHAR; try: INTEGER; VAR headers: ARRAY OF CHAR);   (* client number try (0 ..) *)
    VAR h: INTEGER;
  BEGIN
    IF nc = 0 THEN h := Clients() END;
    IF try >= nc THEN try := nc - 1 END;
    h := File.Create("web-body.txt");
    IF h >= 0 THEN
      W(h, "{`context`:{`client`:{`clientName`:`"); W(h, cName[try]); W(h, "`,`clientVersion`:`"); W(h, cVer[try]); W(h, "`");
      IF cMore[try][0] # 0X THEN W(h, ","); W(h, cMore[try]) END;
      W(h, ",`hl`:`en`,`gl`:`US`}},`videoId`:`"); WJ(h, id); W(h, "`,`contentCheckOk`:true,`racyCheckOk`:true}");
      File.Close(h)
    END;
    Copy("User-Agent: ", headers); Add(headers, cUa[try]);
    Add(headers, "|X-YouTube-Client-Name: "); Add(headers, cNum[try]);
    Add(headers, "|X-YouTube-Client-Version: "); Add(headers, cVer[try]);
    Add(headers, "|Origin: https://www.youtube.com")
  END PlayerAsk;

  (* ---------- for Nora ---------- *)

  PROCEDURE IsSearch*(VAR u: ARRAY OF CHAR): BOOLEAN;   (* nora:ytsearch?WORDS *)
  BEGIN RETURN Starts(u, "nora:ytsearch?")
  END IsSearch;

  PROCEDURE IdOk(VAR s: ARRAY OF CHAR; p: INTEGER; VAR id: ARRAY OF CHAR): BOOLEAN;   (* 11 letters of an id at s[p] *)
    VAR k: INTEGER; c: CHAR; ok: BOOLEAN;
  BEGIN
    ok := TRUE; k := 0;
    WHILE ok & (k < 11) DO
      IF p + k >= LEN(s) THEN ok := FALSE
      ELSE c := s[p + k];
        ok := (c >= "a") & (c <= "z") OR (c >= "A") & (c <= "Z") OR (c >= "0") & (c <= "9") OR (c = "-") OR (c = "_");
        IF ok THEN id[k] := c END
      END;
      INC(k)
    END;
    IF ok THEN id[11] := 0X END
    RETURN ok
  END IdOk;

  PROCEDURE VideoId*(VAR u: ARRAY OF CHAR; VAR id: ARRAY OF CHAR): BOOLEAN;   (* a film of YouTube: its id *)
    VAR p: INTEGER; ok: BOOLEAN;
  BEGIN
    ok := FALSE;
    IF Starts(u, "nora:yt?") THEN ok := IdOk(u, 8, id)
    ELSIF (FindIn(u, "youtube.com/") > 0) OR (FindIn(u, "youtu.be/") > 0) THEN
      p := FindIn(u, "v=");
      IF (p > 0) & ((u[p - 1] = "?") OR (u[p - 1] = "&")) THEN ok := IdOk(u, p + 2, id)
      ELSE
        p := FindIn(u, "youtu.be/"); IF p > 0 THEN ok := IdOk(u, p + 9, id) END;
        p := FindIn(u, "/shorts/"); IF ~ok & (p > 0) THEN ok := IdOk(u, p + 8, id) END;
        p := FindIn(u, "/embed/"); IF ~ok & (p > 0) THEN ok := IdOk(u, p + 7, id) END;
        p := FindIn(u, "/live/"); IF ~ok & (p > 0) THEN ok := IdOk(u, p + 6, id) END
      END
    END
    RETURN ok
  END VideoId;

  PROCEDURE WT(h: INTEGER; VAR s: ARRAY OF CHAR);   (* text, with & < > " written as HTML *)
    VAR i: INTEGER;
  BEGIN
    i := 0;
    WHILE (i < LEN(s)) & (s[i] # 0X) DO
      IF s[i] = "&" THEN W(h, "&amp;") ELSIF s[i] = "<" THEN W(h, "&lt;") ELSIF s[i] = ">" THEN W(h, "&gt;")
      ELSIF s[i] = 22X THEN W(h, "&quot;") ELSE File.Write(h, ORD(s[i]) MOD 256)
      END;
      INC(i)
    END
  END WT;

  PROCEDURE ToHtml*(src, to: ARRAY OF CHAR; VAR term: ARRAY OF CHAR): BOOLEAN;   (* the answer of a search -> a page *)
    VAR h, p, q, e, n, i: INTEGER; id: ARRAY 16 OF CHAR; title: ARRAY 300 OF CHAR; len, who, views: ARRAY 120 OF CHAR;
      seen: ARRAY MI, 12 OF CHAR; dup: BOOLEAN;
  BEGIN
    IF Load(src) THEN END;
    h := File.Create(to);
    IF h >= 0 THEN
      W(h, "<html><head><title>YouTube . "); WT(h, term); W(h, "</title></head><body>");
      n := 0; p := Find("`videoRenderer`:{`videoId`:`", 0, jn);
      WHILE (p >= 0) & (n < MI) DO
        IF Find("`videoRenderer`:{`videoId`:`", p, jn) >= 0 THEN q := fEnd ELSE q := p END; Str(q, id);
        e := Find("`videoRenderer`:{`videoId`:`", q, jn); IF e < 0 THEN e := jn END;
        dup := FALSE; FOR i := 0 TO n - 1 DO IF FindIn(seen[i], id) = 0 THEN dup := TRUE END END;
        IF ~dup & (Len(id) = 11) & After("`title`:{`runs`:[{`text`:`", q, e, title) THEN
          Copy(id, seen[n]); INC(n);
          IF ~After("`simpleText`:`", Find("`lengthText`:", q, e) + 1, e, len) OR (Find("`lengthText`:", q, e) < 0) THEN len := "live" END;
          IF ~After("`ownerText`:{`runs`:[{`text`:`", q, e, who) THEN who[0] := 0X END;
          IF ~After("`shortViewCountText`:{`simpleText`:`", q, e, views) THEN views[0] := 0X END;
          W(h, "<p><a href="); File.Write(h, 22H); W(h, "nora:yt?"); W(h, id); File.Write(h, 22H);
          W(h, "><img src="); File.Write(h, 22H); W(h, "https://i.ytimg.com/vi/"); W(h, id); W(h, "/mqdefault.jpg"); File.Write(h, 22H);
          W(h, " width=320 height=180></a><br>");
          W(h, "<a href="); File.Write(h, 22H); W(h, "nora:yt?"); W(h, id); File.Write(h, 22H); W(h, ">"); WT(h, title); W(h, "</a><br>");
          WT(h, len); IF who[0] # 0X THEN W(h, " . "); WT(h, who) END; IF views[0] # 0X THEN W(h, " . "); WT(h, views) END;
          W(h, "</p>")
        END;
        IF e < jn THEN p := e ELSE p := -1 END
      END;
      IF n = 0 THEN
        IF jn = 0 THEN W(h, "<p>YouTube gave no answer.</p>")
        ELSE W(h, "<p>Nothing found on YouTube, or YouTube answered in a way Ozana does not read yet.</p>")
        END
      END;
      W(h, "<p>The films play in her own player, without the one of YouTube (as NewPipe).</p></body></html>"); File.Close(h)
    END
    RETURN h >= 0
  END ToHtml;

  PROCEDURE Pick*(src: ARRAY OF CHAR; VAR out: ARRAY OF CHAR; VAR w: ARRAY OF CHAR): BOOLEAN;   (* the answer of player -> a file *)
    VAR st: ARRAY 40 OF CHAR; p, f, e, nx, itag, ht, best, bh: INTEGER; u: ARRAY 4000 OF CHAR; cipher: BOOLEAN;
  BEGIN
    out[0] := 0X; why[0] := 0X; cipher := FALSE; best := -1;
    IF ~Load(src) THEN why := "YouTube gave no answer"
    ELSE
      IF ~After("`playabilityStatus`:{`status`:`", 0, jn, st) THEN st := "?" END;
      IF ~((st[0] = "O") & (st[1] = "K") & (st[2] = 0X)) THEN
        IF ~After("`reason`:`", Find("`playabilityStatus`", 0, jn), jn, why) THEN why[0] := 0X END;
        IF why[0] = 0X THEN Copy("YouTube said ", why); Add(why, st) ELSE Add(why, " ("); Add(why, st); Add(why, ")") END
      ELSE
        f := Find("`formats`:[", 0, jn);
        IF f < 0 THEN why := "no file with picture and sound together (only separate ones)"
        ELSE
          e := Find("`adaptiveFormats`:", f, jn); IF e < 0 THEN e := jn END;
          p := Find("{`itag`:", f, e); bh := 0;
          WHILE p >= 0 DO
            nx := Find("{`itag`:", p + 8, e); IF nx < 0 THEN nx := e END;
            itag := Num(p, nx, "`itag`:"); ht := Num(p, nx, "`height`:");
            IF After("`url`:`", p, nx, u) & (u[0] = "h") THEN
              IF (ht <= 720) & (ht > bh) OR (best < 0) THEN bh := ht; best := p; Copy(u, out) END
            ELSIF Find("`signatureCipher`", p, nx) >= 0 THEN cipher := TRUE
            END;
            IF nx < e THEN p := nx ELSE p := -1 END
          END;
          IF best < 0 THEN
            IF cipher THEN why := "YouTube locked the address (signature), this client cannot" ELSE why := "no file Ozana can play" END
          END
        END
      END
    END;
    Copy(why, w)
    RETURN out[0] # 0X
  END Pick;

BEGIN
  nc := 0; jn := 0; fEnd := 0
END Tub1.
