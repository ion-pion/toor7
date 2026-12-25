# nora98.py DIR: Nora on Toor7 goes on the net by herself (no phone, no Fedora under her is needed)
import sys
D=sys.argv[1]+'/'
def r(f,a,b,n=1):
    s=open(D+f).read(); assert s.count(a)==n,(f,a[:90],s.count(a)); open(D+f,'w').write(s.replace(a,b))
N='Nora50.Mod'
r('Host5.Mod','  PROCEDURE Bare*(): BOOLEAN;','''  PROCEDURE Net*(): BOOLEAN;   (* Toor7-98: is there a way to the net? With no host it is the kernel's own (Tcp3, Mesh8): nobody has to be under Pixipogo *)
  BEGIN RETURN TRUE
  END Net;

  PROCEDURE Bare*(): BOOLEAN;''')
r(N,'     With no host (bare metal) NORA says so;','     With no host (bare metal) NORA went nowhere; since Toor7-98 she goes by herself there too (Host5.Net);')
r(N,'IF ~Host5.Hosted() THEN Copy(t, url); ErrorPage("There is no host under Pixipogo, so no net (bare metal)."); state := idle','IF ~Host5.Net() THEN Copy(t, url); ErrorPage("There is no way to the net from here."); state := idle',4)
r(N,'ELSIF (state = idle) & ~posting & Host5.Hosted() THEN','ELSIF (state = idle) & ~posting & Host5.Net() THEN')
# a page asked for while a picture was coming: the picture goes back in the row (it used to hold the pictures of the next page for up to 25 s)
r(N,'''      INC(reqId); File.Delete("net-ok.txt");
''','''      IF imgBusy THEN imgBusy := FALSE; IF imgSlot >= 0 THEN iSt[imgSlot] := 1 ELSIF imgSlot = -2 THEN dlSt := 1 ELSE vSt := 1 END END;
      INC(reqId); File.Delete("net-ok.txt");
''')
# ---- films and sounds
r(N,'IF ~Host5.Hosted() THEN Say("NO HOST, NO FILM")\n    ELSE\n      i := 10;','IF ~Host5.Hosted() THEN Say(NOFILM); tMsg := 300\n    ELSE\n      i := 10;')
r(N,'IF ~Host5.Hosted() THEN Say("NO HOST, NO FILM")\n    ELSE Copy(id, ytId);','IF ~Host5.Hosted() THEN Say(NOFILM); tMsg := 300\n    ELSE Copy(id, ytId);')
r(N,'IF ~Host5.Hosted() THEN Say("NO HOST, NO FILM")\n    ELSE\n      playing := TRUE;','''IF ~Host5.Hosted() & aud THEN Copy(u, t); StartDl(t)   (* a sound: into MUSIC, and PHILOMEL sings it *)
    ELSIF ~Host5.Hosted() THEN Say(NOFILM); tMsg := 300; down := TRUE; moved := TRUE
    ELSE
      playing := TRUE;''')
r(N,'''  PROCEDURE PlayMedia(VAR u: ARRAY OF CHAR; aud: BOOLEAN);
    VAR s: ARRAY PL + 80 OF CHAR;''','''  PROCEDURE PlayMedia(VAR u: ARRAY OF CHAR; aud: BOOLEAN);
    VAR s: ARRAY PL + 80 OF CHAR; t: ARRAY LL OF CHAR;''')
r(N,'  CONST\n    PM = 400000;','  CONST\n    NOFILM = "TOOR7 HAS NO PLAYER FOR FILMS YET";\n    PM = 400000;')
r(N,'IF ~Host5.Hosted() THEN Say("NO HOST, NO WEB")','IF ~Host5.Hosted() THEN Say("THIS SITE IS ONLY JAVASCRIPT: NOT YET"); tMsg := 300')
r(N,'(* a sound: the player is a dot *)','(* a sound: the player is a dot *)')
# ---- files: straight into the folder of their kind, of any size
r(N,'    dlUrl: ARRAY LL OF CHAR; dlName: ARRAY 64 OF CHAR;','    dlUrl: ARRAY LL OF CHAR; dlPath: ARRAY 90 OF CHAR;   (* with no host: where it goes, "/MUSIC/name" *)\n    dlName: ARRAY 64 OF CHAR;')
r(N,'  PROCEDURE StartDl(VAR u: ARRAY OF CHAR);\n    VAR s: ARRAY 100 OF CHAR; t: ARRAY LL + 120 OF CHAR;\n  BEGIN\n    IF ~Host5.Hosted() THEN Say("NO HOST, NO DOWNLOADS")\n','''  PROCEDURE Place(VAR nm, p: ARRAY OF CHAR);   (* Toor7: the folder of its kind, the same ones as in the page toor7.local/files *)
    VAR d: ARRAY 12 OF CHAR;
  BEGIN
    IF IsAudio(nm) OR Ends(nm, ".flac") OR Ends(nm, ".cri") THEN d := "/MUSIC"
    ELSIF Ends(nm, ".jpg") OR Ends(nm, ".jpeg") OR Ends(nm, ".png") OR Ends(nm, ".gif") OR Ends(nm, ".webp") THEN d := "/PICTURES"
    ELSIF Ends(nm, ".pdf") OR Ends(nm, ".epub") OR Ends(nm, ".mobi") OR Ends(nm, ".djvu") OR Ends(nm, ".txt") THEN d := "/BOOKS"
    ELSE d := "/SHARED"
    END;
    Mesh8.MakeDir(d); Copy(d, p); AddC(p, "/"); Add(p, nm)
  END Place;

  PROCEDURE StartDl(VAR u: ARRAY OF CHAR);
    VAR s: ARRAY 100 OF CHAR; t: ARRAY LL + 120 OF CHAR;
  BEGIN
    IF (dlSt = 1) OR (dlSt = 2) THEN Say("ONE FILE AT A TIME: THE OTHER ONE IS STILL COMING")
    ELSIF ~Host5.Hosted() THEN
      FileName(u, dlName); IF dlName[0] = 0X THEN dlName := "file" END; Place(dlName, dlPath);
      Copy(u, dlUrl); dlSt := 1; Copy("DOWNLOADING ", s); Add(s, dlName); UpperS(s); Say(s); tMsg := 200
''')
r(N,'''      Word(line, 3, w); dlSize := Num(w);
''','''      Word(line, 3, w); dlSize := Num(w);
      IF ~Host5.Hosted() THEN   (* it is in its place already *)
        dlSt := 0; Copy("SAVED: ", s); Add(s, dlPath); UpperS(s); Say(s); tMsg := 400;
        IF Fairies6.KindOf(dlPath) = Fairies6.Music THEN Fairies6.PlaySong(dlPath); Copy("PLAYING ", s); Add(s, dlPath); UpperS(s); Say(s); tMsg := 400 END
      ELSE
''')
r(N,'''        dlSt := 0; Say("COULD NOT KEEP THE FILE")
      END
    ELSE dlSt := 0; Say("THE FILE DID NOT COME")
    END''','''        dlSt := 0; Say("COULD NOT KEEP THE FILE")
      END
      END
    ELSE dlSt := 0;
      IF Host5.Hosted() OR (line[0] = "1") THEN Say("THE FILE DID NOT COME") ELSE Word(line, -2, s); UpperS(s); s[60] := 0X; Say(s) END; tMsg := 300
    END''')
r(N,'    VAR hi, ho, b: INTEGER; w: ARRAY 24 OF CHAR;\n  BEGIN\n    IF (line[0] = "1") & (code >= 200)','    VAR hi, ho, b: INTEGER; w: ARRAY 24 OF CHAR; s: ARRAY 200 OF CHAR;\n  BEGIN\n    IF (line[0] = "1") & (code >= 200)')
r(N,'IF s = -2 THEN Http11.AskWeb(imgId, "GET", dlUrl, ""); dlSt := 2','IF s = -2 THEN IF ~Host5.Hosted() THEN Http11.ToFile(dlPath) END; Http11.AskWeb(imgId, "GET", dlUrl, ""); dlSt := 2')
r(N,'(now - tImg > 25000) & ((imgSlot # -2) OR (now - tImg > 120000)) THEN','(now - tImg > 25000) & ((imgSlot # -2) OR Host5.Hosted() & (now - tImg > 120000)) THEN   (* with no host Http11 watches over the file *)')
r(N,'    IF tMsg > 0 THEN\n      DEC(tMsg); i := H - 140;','''    IF (dlSt = 2) & ~Host5.Hosted() & (tMsg <= 0) THEN   (* how far the file is *)
      Http11.Got(m, c); Copy(dlName, msg); Short(msg, (W - 300) DIV 12); AddC(msg, " ");
      IF c > 0 THEN IF c < 20000000 THEN PutNum(msg, m * 100 DIV c) ELSE PutNum(msg, m DIV (c DIV 100)) END; Add(msg, " PER CENT OF "); PutNum(msg, c DIV 1024) ELSE PutNum(msg, m DIV 1024) END;
      Add(msg, " KB"); UpperS(msg); tMsg := 1
    END;
    IF tMsg > 0 THEN
      DEC(tMsg); i := H - 140;''')
r(N,'Tub1, ZyN7v7, ZyN7Dom12;','Tub1, ZyN7v7, ZyN7Dom12, Mesh8, Fairies6;')
# ---- what she says of herself
r(N,'''      EmitS("the browser of the court. The host brings the page, "); EmitS(name);
      EmitS(" keeps only its words and links, here in Oberon, and the cube draws them."); Break(kPara)''','''      EmitS("the browser of the court. "); EmitS(name); EmitS(" goes on the net by herself, over her own HTTPS, keeps the words, the links and the pictures of the page, here in Oberon, and the cube draws them."); Break(kPara)''')
r(N,'    EmitS("A link to a file (pdf, zip, apk ...) puts it in Download/CubicumN."); Break(kPara);','''    IF Host5.Hosted() THEN EmitS("A link to a file (pdf, zip, apk ...) puts it in Download/CubicumN.")
    ELSE EmitS("A link to a file keeps it on the disk: songs in MUSIC (they are played too), pictures in PICTURES, books in BOOKS, the rest in SHARED.")
    END; Break(kPara);''')
r(N,'then SAVE: it stays on the phone, to read without the net.','then SAVE: it stays here, to read without the net.')
r(N,'        ErrorPage("No answer in 30 s. The site did not answer, or the window ecran-cubn51.dex (her TCP pipe) is not in place.");','''        IF Host5.Hosted() THEN ErrorPage("No answer in 30 s. The site did not answer, or the window ecran-cubn51.dex (her TCP pipe) is not in place.")
        ELSE Http11.Stop; ErrorPage("No answer in 30 s.")
        END;''')
r(N,'      Add(s, w); WebCmd(s); Say("GIVEN TO THE PHONE"); state := idle','      IF Host5.Hosted() THEN Add(s, w); WebCmd(s); Say("GIVEN TO THE PHONE") ELSE Say("THERE IS NO PHONE UNDER HER") END; state := idle')
r(N,'ELSIF i = 2 THEN Copy("share ", t); Add(t, menuUrl); WebCmd(t)','ELSIF i = 2 THEN IF Host5.Hosted() THEN Copy("share ", t); Add(t, menuUrl); WebCmd(t) ELSE CopyOut(menuUrl); Say("COPIED: THERE IS NO PHONE TO SHARE IT WITH") END')
# ---- copy and paste inside her, with no phone to hold the text
r(N,'''  PROCEDURE AskPaste;
  BEGIN File.Delete("clip-in.txt"); Signal("clip-req");''','''  PROCEDURE AskPaste;
    VAR a, b, c: INTEGER;
  BEGIN File.Delete("clip-in.txt");
    IF Host5.Hosted() THEN Signal("clip-req")
    ELSE   (* what was copied here *)
      a := File.Open("clip-out.txt");
      IF a >= 0 THEN
        b := File.Create("clip-in.txt"); IF b >= 0 THEN c := File.Read(a); WHILE c >= 0 DO File.Write(b, c); c := File.Read(a) END; File.Close(b) END; File.Close(a)
      END
    END;''')
# ---- the page where an address is written: it is drawn in pixels, whose colours have red and blue the other way round (it was red with blue letters)
r(N,'''  PROCEDURE SayPx(x, y: INTEGER; s: ARRAY OF CHAR; m, c: INTEGER);   (* the same in pixels (the keyboard screen) *)
    VAR i: INTEGER;
  BEGIN i := 0;''','''  PROCEDURE Px(c: INTEGER): INTEGER;   (* a colour of OllGL6 -> of Graphics1 *)
  BEGIN RETURN Graphics1.RGB(c MOD 256, c DIV 256 MOD 256, c DIV 65536 MOD 256)
  END Px;

  PROCEDURE SayPx(x, y: INTEGER; s: ARRAY OF CHAR; m, c: INTEGER);   (* the same in pixels (the keyboard screen) *)
    VAR i: INTEGER;
  BEGIN i := 0; c := Px(c);''')
s=open(D+N).read(); a=s.index('  PROCEDURE EditFrame('); b=s.index('  END EditFrame;',a); t=s[a:b]
for x,y in (('Graphics1.Rect(0, 0, W, H, bgk)','Graphics1.Rect(0, 0, W, H, Px(bgk))'),('54, 50, panel)','54, 50, Px(panel))'),('"X", 3, red)','"X", 3, Px(gold))'),('W - 32, 60, panel)','W - 32, 60, Px(barc))'),('3, 36, gold)','3, 36, Px(gold))'),('482, 50, panel)','482, 50, Px(panel))')):
    assert t.count(x)==1,(x,t.count(x)); t=t.replace(x,y)
assert t.count('150, 50, panel)')==3; t=t.replace('150, 50, panel)','150, 50, Px(panel))')
open(D+N,'w').write(s[:a]+t+s[b:])
# ---- the address bar: what is there is chosen when it opens, so the first letter takes its place (as in every browser); a letter typed on a page opens it
r(N,'    dlUrl: ARRAY LL OF CHAR; dlPath:','    fresh: BOOLEAN;   (* the address bar has just been opened: the first letter takes the place of all that is there *)\n    dlUrl: ARRAY LL OF CHAR; dlPath:')
r(N,'editing := TRUE; kdown := FALSE; Keys1.Reset; ef := -1;','editing := TRUE; kdown := FALSE; Keys1.Reset; ef := -1; fresh := TRUE;')
r(N,'editing := TRUE; kdown := FALSE; Keys1.Reset; ef := f; Copy(fVal[f], edit);','editing := TRUE; kdown := FALSE; Keys1.Reset; ef := f; fresh := FALSE; Copy(fVal[f], edit);')
r(N,'    SayPx(32, 130, s, 2, white);\n','    IF fresh & (s[0] # 0X) THEN Graphics1.Rect(30, 122, Len(s) * 12 + 2, 36, Px(press)) END;\n    SayPx(32, 130, s, 2, white);\n')
r(N,'    k := Keys1.Draw(top, isDown, hit, x, y);\n','''    k := Keys1.Draw(top, isDown, hit, x, y);
    IF fresh THEN
      IF (k = 8) OR (k >= 32) & (k < 127) THEN edit[0] := 0X; ecur := 0; fresh := FALSE; IF k = 8 THEN k := 0 END
      ELSIF (k = Keys1.LEFT) OR (k = Keys1.RIGHT) THEN fresh := FALSE; ecur := Len(edit)
      END
    END;
''')
r(N,'''        c := File.Read(h);
        WHILE (c >= 0) & (Len(edit) < LL - 2) DO''','''        c := File.Read(h); IF fresh THEN edit[0] := 0X; ecur := 0; fresh := FALSE END;
        WHILE (c >= 0) & (Len(edit) < LL - 2) DO''')
r(N,'      ELSE edit[0] := 0X; ecur := 0\n      END\n    ELSIF hit & (y < 100)','      ELSE edit[0] := 0X; ecur := 0; fresh := FALSE\n      END\n    ELSIF hit & (y < 100)')
r(N,'''        ELSIF (c = 1067) OR (c = 8) THEN INC(n)   (* Toor7-90: Esc is the desk's *)
''','''        ELSIF (c = 1067) OR (c = 8) THEN INC(n)   (* Toor7-90: Esc is the desk's *)
        ELSIF (c > 32) & (c < 127) & (state = idle) THEN
          IF ~editing THEN editing := TRUE; kdown := FALSE; Keys1.Reset; ef := -1; fresh := FALSE; edit[0] := 0X; ecur := 0 END;
          IF ecur < 60 THEN edit[ecur] := CHR(c); INC(ecur); edit[ecur] := 0X END
''')
r(N,'''        u := "https://"; Add(u, s);
''','''        i := 0; WHILE (s[i] >= "0") & (s[i] <= "9") OR (s[i] = ".") OR (s[i] = ":") DO INC(i) END;
        IF (s[i] = 0X) OR (s[i] = "/") THEN u := "http://" ELSE u := "https://" END; Add(u, s);   (* 192.168.1.5: a machine of the house, it has no certificate *)
''')
# ---- a click shorter than a frame (while a picture is unpacked, a page is read) was seen by nobody who asks Motor2.Down
r('Motor2.Mod','    xa := x; ya := y;\n    IF down OR isNew THEN','    IF isNew THEN down := TRUE END;   (* Toor7-98: pressed and let go between two frames: it is down for this one *)\n    xa := x; ya := y;\n    IF down OR isNew THEN')
# ---- an error that a person can do something about
r(N,'    EmitS(u); Break(kPara); EmitS(why); Break(kPara);\n','''    EmitS(u); Break(kPara); EmitS(why); Break(kPara);
    Copy(why, w);
    IF ~Host5.Hosted() & ((Find(w, "DHCP", 0) >= 0) OR (Find(w, "ARP", 0) >= 0) OR (Find(w, "no network card", 0) >= 0) OR (Find(w, "name server", 0) >= 0)) THEN
      EmitS("Is the network cable in? Toor7 goes on the net through the cable; Wi-Fi it does not know yet. After you put it in, wait a little and try again."); Break(kPara)
    ELSIF Find(w, "date", 0) >= 0 THEN EmitS("The certificates of the sites have a date: is the clock of this machine right?"); Break(kPara)
    END;
''')
r(N,'  PROCEDURE ErrorPage(why: ARRAY OF CHAR);\n    VAR u: ARRAY LL OF CHAR;','  PROCEDURE ErrorPage(why: ARRAY OF CHAR);\n    VAR u, w: ARRAY LL OF CHAR;')
