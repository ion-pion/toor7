# nora100.py (called by patch100.py): Nora 52: her own player of films on Toor7
f=P+'Nora50.Mod'
r(f,'Mesh8, Fairies6;','Mesh8, Film1, Fairies6;')
r(f,'''    NOFILM = "TOOR7 HAS NO PLAYER FOR FILMS YET";''','''    NOTUBE = "YOUTUBE KEEPS ITS FILMS FOR ITS OWN PLAYER: NOT YET";''')
r(f,'IF ~Host5.Hosted() THEN Say(NOFILM); tMsg := 300\n    ELSE\n      i := 10;','BEGIN\n      i := 10;'.replace('BEGIN\n','IF TRUE THEN\n'))
r(f,'IF ~Host5.Hosted() THEN Say(NOFILM); tMsg := 300\n    ELSE Copy(id, ytId)','IF ~Host5.Hosted() THEN Say(NOTUBE); tMsg := 300\n    ELSE Copy(id, ytId)')
r(f,'''    IF ~Host5.Hosted() & aud THEN Copy(u, t); StartDl(t)   (* a sound: into MUSIC, and PHILOMEL sings it *)
    ELSIF ~Host5.Hosted() THEN Say(NOFILM); tMsg := 300; down := TRUE; moved := TRUE''','''    IF ~Host5.Hosted() & aud & ~Ends(u, ".m4a") THEN Copy(u, t); StartDl(t)   (* a sound: into MUSIC, and PHILOMEL sings it *)
    ELSIF ~Host5.Hosted() THEN   (* Toor7-100: her own player, Film1 *)
      IF (state = asking) OR imgBusy THEN Http11.Stop; IF state = asking THEN state := idle END;
        IF imgBusy THEN imgBusy := FALSE; IF imgSlot >= 0 THEN iSt[imgSlot] := 1 ELSIF imgSlot = -2 THEN dlSt := 1 ELSE vSt := 1 END END END;
      FileName(u, t); IF t[0] = 0X THEN Copy(u, t) END; IF (title[0] # 0X) & ~Starts(url, "nora:") THEN Add(t, "  -  "); Add(t, title) END; UpperS(t); playing := TRUE; Copy(u, plUrl); fallWeb[0] := 0X; fSeen := Screen.Read(16); Film1.Open(u, t); down := TRUE; moved := TRUE''')
r(f,'''  BEGIN
    PollFilm; Poll;''','''  BEGIN
    IF ~Host5.Hosted() THEN FilmFrame(isDown, x, y)
    ELSE
    PollFilm; Poll;''')
r(f,'''      OllGL6.Show
    ELSE Draw
    END
  END PlayerFrame;''','''      OllGL6.Show
    ELSE Draw
    END
    END
  END PlayerFrame;''')
r(f,'''  PROCEDURE PlayerFrame(isDown''','''  PROCEDURE FilmFrame(isDown: BOOLEAN; x, y: INTEGER);   (* Toor7-100: the film on the whole screen *)
    VAR c: INTEGER;
  BEGIN
    c := Keys1.Take(fSeen); WHILE c >= 0 DO IF Film1.Key(c) THEN END; c := Keys1.Take(fSeen) END;
    IF ~Film1.On() THEN playing := FALSE; Draw ELSIF Film1.Frame(isDown, x, y, W, H) THEN playing := FALSE; down := TRUE; moved := TRUE; Draw END
  END FilmFrame;

  PROCEDURE PlayerFrame(isDown''')
r(f,'BEGIN RETURN editing & wide END Editing;','BEGIN RETURN editing & wide OR playing & Film1.On() END Editing;')
r(f,'  PROCEDURE Escape*; BEGIN Leave END Escape;','  PROCEDURE Escape*; BEGIN IF playing & Film1.On() THEN Film1.Close; playing := FALSE ELSE Leave END END Escape;')
# which of the sources of a film
r(f,'''      IF ok & ((medUrl[0] = 0X)''','''      IF ~Host5.Hosted() & ~medAud THEN   (* Toor7-100: what her own player knows first: MP4 with H.264, 720 lines before the others *)
        ok := FALSE; i := 0;
        IF Ends(res, ".mp4") OR Ends(res, ".m4v") OR Ends(res, ".mov") OR (Find(typ, "mp4", 0) >= 0) OR (Find(typ, "quicktime", 0) >= 0) THEN i := 20 ELSIF (Find(typ, "webm", 0) >= 0) OR Ends(res, ".webm") THEN i := 5 ELSIF typ[0] = 0X THEN i := 2 END;
        IF (Find(typ, "hvc1", 0) >= 0) OR (Find(typ, "hev1", 0) >= 0) OR (Find(typ, "av01", 0) >= 0) OR (Find(typ, "vp09", 0) >= 0) THEN i := 4 END;
        IF Find(res, "720", 0) >= 0 THEN i := i + 4 ELSIF Find(res, "480", 0) >= 0 THEN i := i + 3 ELSIF Find(res, "1080", 0) >= 0 THEN i := i + 2 ELSIF Find(res, "360", 0) >= 0 THEN i := i + 1 END;
        IF (i > 0) & ((medUrl[0] = 0X) OR (i > medRank)) THEN medRank := i; Copy(res, medUrl) END
      END;
      IF ok & ((medUrl[0] = 0X)''')
r(f,'''  PROCEDURE MediaCandidate(VAR src, typ: ARRAY OF CHAR);   (* a source of the film being read: keep the best one *)
    VAR res: ARRAY LL OF CHAR; ok: BOOLEAN;''','''  PROCEDURE MediaCandidate(VAR src, typ: ARRAY OF CHAR);   (* a source of the film being read: keep the best one *)
    VAR res: ARRAY LL OF CHAR; ok: BOOLEAN; i: INTEGER;''')
r(f,'    playing: BOOLEAN; plUrl,','    medRank, fSeen, namedW: INTEGER; realVid: BOOLEAN;   (* Toor7-100: how good the source kept is; the keys of the player; the word of a film that is only named (-1); a real one is on the page *)\n    playing: BOOLEAN; plUrl,')
r(f,'inMedia := TRUE; medAud := Same(tname, "audio");','inMedia := TRUE; medRank := 0; medAud := Same(tname, "audio");')
# the films a page only names: <meta property="og:video">, JSON-LD "contentUrl"
r(f,'''  (* ---------- what each tag means ---------- *)''','''  PROCEDURE NamedFilm(VAR u: ARRAY OF CHAR);   (* Toor7-100: a film the page only names (og:video, JSON-LD): a word of its own, once *)
    VAR k: INTEGER; res: ARRAY LL OF CHAR;
  BEGIN
    Resolve(u, res);
    IF ~Host5.Hosted() & ~inMedia & (Ends(res, ".mp4") OR Ends(res, ".m4v") OR Ends(res, ".mov")) & (nmd < 8) THEN
      IF (namedW < 0) & ~realVid & (nmd < NV) & (nw < NW) THEN
        k := nmd; INC(nmd); Copy(res, mdUrl[k]); mdAud[k] := FALSE; mdPost[k] := -1; EndWord; Break(kPara);
        namedW := nw; wS[nw] := k; wL[nw] := 0; wK[nw] := kVid; wA[nw] := -1; wF[nw] := -1; INC(nw); Break(kPara)
      END
    END
  END NamedFilm;

  PROCEDURE JsonLd;   (* the inside of <script type="application/ld+json">: "contentUrl": "...mp4" *)
    VAR c, k, j: INTEGER; key: ARRAY 14 OF CHAR; u: ARRAY LL OF CHAR; done: BOOLEAN;
  BEGIN
    key := '"contentUrl"'; done := FALSE; k := 0; c := Next();
    WHILE ~done & (c >= 0) DO
      IF c = ORD("<") THEN c := Next(); IF c = ORD("/") THEN WHILE (c >= 0) & (c # ORD(">")) DO c := Next() END; done := TRUE END
      ELSIF c = ORD(key[k]) THEN
        INC(k); c := Next();
        IF k = 12 THEN
          k := 0; WHILE (c = 32) OR (c = 10) OR (c = 13) OR (c = ORD(":")) DO c := Next() END;
          IF c = 22H THEN
            j := 0; c := Next(); WHILE (c >= 0) & (c # 22H) DO IF (c # 5CH) & (j < LL - 1) THEN u[j] := CHR(c); INC(j) END; c := Next() END; u[j] := 0X; NamedFilm(u); c := Next()
          END
        END
      ELSIF k > 0 THEN k := 0 ELSE c := Next()
      END
    END
  END JsonLd;

  (* ---------- what each tag means ---------- *)'''.replace("'\"contentUrl\"'",'"?contentUrl?"').replace("done := FALSE; k := 0; c := Next();\n    WHILE ~done","key[0] := 22X; key[11] := 22X; done := FALSE; k := 0; c := Next();\n    WHILE ~done"))
r(f,'''      IF ~selfc THEN SkipRaw(tname) END''','''      IF ~selfc THEN Attr("type", v); IF Same(tname, "script") & (Find(v, "ld+json", 0) >= 0) THEN JsonLd ELSE SkipRaw(tname) END END''')
r(f,'''    ELSIF Same(tname, "meta") & ~closing THEN MetaTag''','''    ELSIF Same(tname, "meta") & ~closing THEN MetaTag; Attr("property", v); IF Starts(v, "og:video") THEN Attr("content", v); IF Starts(v, "http") THEN NamedFilm(v) END END''')
# the page of films
r(f,'''    EmitS("YouTube too, read directly (as NewPipe):  yt lofi"); Break(kPara);
    Link("Lofi music, on YouTube", "nora:ytsearch?lofi music");
    Link("Romanian folk music, on YouTube", "nora:ytsearch?folk music");''','''    IF Host5.Hosted() THEN
    EmitS("YouTube too, read directly (as NewPipe):  yt lofi"); Break(kPara);
    Link("Lofi music, on YouTube", "nora:ytsearch?lofi music");
    Link("Romanian folk music, on YouTube", "nora:ytsearch?folk music")
    ELSE EmitS("Her player knows MP4 films (H.264 pictures, AAC or MP3 sound). The WebM films of Wikimedia Commons and the films of YouTube: not yet."); Break(kPara)
    END;''')
r(f,'''    Films2.Search(3, "volcano", u); Link("Volcanoes, on Wikimedia Commons", u);
    Films2.Search(3, "cat", u); Link("Cats, on Wikimedia Commons", u);''','''    IF Host5.Hosted() THEN
    Films2.Search(3, "volcano", u); Link("Volcanoes, on Wikimedia Commons", u);
    Films2.Search(3, "cat", u); Link("Cats, on Wikimedia Commons", u)
    END;''')
r(f,'''    ELSE d := "/SHARED"''','''    ELSIF Ends(nm, ".mp4") OR Ends(nm, ".m4v") OR Ends(nm, ".mov") THEN d := "/FILMS"
    ELSE d := "/SHARED"''')
r(f,'''    RETURN Ends(u, ".mp4") OR Ends(u, ".webm")''','''    RETURN Ends(u, ".mp4") OR Ends(u, ".mov") OR Ends(u, ".webm")''')
r(f,"""      File.Close(fh); EndSelect; EndButton; EndMedia; EndWord;""","""      File.Close(fh); EndSelect; EndButton; EndMedia; EndWord; IF realVid & (namedW >= 0) THEN wK[namedW] := kLine; wS[namedW] := 0 END;""")
r(f,"""  BEGIN
    Reset;
    fh := File.Open(from); teeH := -1;""","""  BEGIN
    Reset; namedW := -1; realVid := FALSE;
    fh := File.Open(from); teeH := -1;""")
r(f,"""        k := nmd; INC(nmd); Copy(medUrl, mdUrl[k]); mdAud[k] := medAud;""","""        realVid := realVid OR ~medAud; k := nmd; INC(nmd); Copy(medUrl, mdUrl[k]); mdAud[k] := medAud;""")
r(f,"""  kSeen := -1; url[0]""","""  fSeen := 0; namedW := -1; realVid := FALSE; medRank := 0; kSeen := -1; url[0]""")
# the free films: how long, their names, and files that have their sound
f=P+'Films2.Mod'
r(f,'''fRes: ARRAY MF OF INTEGER; nf: INTEGER;''','''fRes: ARRAY MF OF INTEGER; nf: INTEGER;
    mute: ARRAY MF OF BOOLEAN; long*: INTEGER; name*: ARRAY 120 OF CHAR;   (* Toor7-100: a file without its sound; the film picked: seconds (0: not said), its name *)''')
s=open(D+f).read(); a='fRes[nf] := 0; INC(nf) END;'; assert s.count(a)==3; s=s.replace(a,'fRes[nf] := 0; mute[nf] := FALSE; INC(nf) END;'); open(D+f,'w').write(s)
r(f,'''          IF (dep = 3) & K(2, "fileUrl") THEN Copy(val, fName[i])
''','''          IF (dep = 3) & K(2, "fileUrl") THEN Copy(val, fName[i]) ELSIF (dep = 3) & K(2, "hasAudio") THEN mute[i] := Same(val, "false")
''')
r(f,'''          IF (dep = 5) & K(4, "fileUrl") THEN Copy(val, fName[i])
''','''          IF (dep = 5) & K(4, "fileUrl") THEN Copy(val, fName[i]) ELSIF (dep = 5) & K(4, "hasAudio") THEN mute[i] := Same(val, "false")
''')
r(f,'''      IF K(0, "files") & (dep >= 3) THEN
        i := N(1);
        IF (i >= 0) & (i < MF) THEN
          WHILE''','''      IF (dep = 1) & K(0, "duration") THEN long := Num(val) ELSIF (dep = 1) & K(0, "name") THEN Copy(val, name) END;
      IF K(0, "files") & (dep >= 3) THEN
        i := N(1);
        IF (i >= 0) & (i < MF) THEN
          WHILE''')
r(f,'''    ELSIF kind = 5 THEN   (* the Archive, one item: files[i].name, .format *)
''','''    ELSIF kind = 5 THEN   (* the Archive, one item: files[i].name, .format *)
      IF (dep = 2) & K(0, "metadata") & K(1, "title") THEN Copy(val, name) END;
''')
r(f,'''nf := 0; playlist[0] := 0X;
    IF Load''','''nf := 0; playlist[0] := 0X; long := 0; name[0] := 0X;
    IF Load''')
r(f,'''ELSE sc := 5 END;
            IF sc > bs''','''ELSE sc := 5 END; IF ~mute[i] THEN sc := sc + 2000 END;
            IF sc > bs''')
f=P+'Nora50.Mod'
r(f,'''Pick("web.dat", resWant, w) THEN Copy(w, pendPlay); Copy(resWatch, fallWeb)''','''Pick("web.dat", resWant, w) THEN Copy(w, pendPlay); Copy(resWatch, fallWeb); Copy(Films2.name, picked); Film1.Told(Films2.long)''')
r(f,'''THEN Copy(u, t) END; IF (title[0] # 0X)''','''THEN Copy(u, t) END; IF picked[0] # 0X THEN Fairies6.Fold(picked); Copy(picked, t); picked[0] := 0X ELSIF (title[0] # 0X)''')
r(f,'''Add(t, title) END; UpperS(t); playing := TRUE;''','''Add(t, title); FOR i := 0 TO LEN(t) - 1 DO IF t[i] >= 80X THEN t[i] := Fold(t[i]) END END END; UpperS(t); playing := TRUE;''')
r(f,'''    VAR s: ARRAY PL + 80 OF CHAR; t: ARRAY LL OF CHAR;
  BEGIN
    IF ~Host5.Hosted() & aud''','''    VAR s: ARRAY PL + 80 OF CHAR; t: ARRAY LL OF CHAR; i: INTEGER;
  BEGIN
    IF ~Host5.Hosted() & aud''')
f=P+'Fairies6.Mod'
r(f,'  PROCEDURE Fold(VAR s','  PROCEDURE Fold*(VAR s')
f=P+'Nora50.Mod'
r(f,'''    Link("Films given freely: PeerTube, the Internet Archive, Commons", "nora:films");''','''    IF Host5.Hosted() THEN Link("Films given freely: PeerTube, the Internet Archive, Commons", "nora:films") ELSE Link("Films given freely: PeerTube, the Internet Archive", "nora:films") END;''')
r(f,'''medRank, fSeen, namedW: INTEGER; realVid''','''picked: ARRAY 120 OF CHAR; medRank, fSeen, namedW: INTEGER; realVid''')
r(f,'''  fSeen := 0; namedW''','''  picked[0] := 0X; fSeen := 0; namedW''')
