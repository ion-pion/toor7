# desk101.py (called by patch101.py): VIOLA, PORTIA, the downloads, the update: scenes, actions, the rows of fairies, Nora, Film1, Robin
f=P+'Desk6.Mod'
r(f,'MODULE Desk6;  (* Toor7-99','MODULE Desk6;  (* Toor7-101 (25 Dec 2026): VIOLA (ILYRIUM), PORTIA (Z7 ARCH) and AUTOLYCUS (the downloads) in the Court, the first two in the rows of\n     fairies too when there is room (1200 points); the settings ask for a new version.\n   Toor7-99')
s=open(D+f).read()
s=s.replace('    NTASK = 13;\n','')
i=s.index('  (* ---------- the row of fairies of a wide screen'); 
s=s[:i]+s[i:].replace('NTASK','NT()')
s=s.replace('  (* ---------- the row of fairies of a wide screen ---------- *)\n','''  (* ---------- the row of fairies of a wide screen ---------- *)

  PROCEDURE NT(): INTEGER;   (* how many fairies there is room for *)
    VAR n: INTEGER;
  BEGIN IF W >= 1200 THEN n := 15 ELSE n := 13 END
    RETURN n
  END NT;

  PROCEDURE SP(): INTEGER;   (* from one to the next *)
    VAR n: INTEGER;
  BEGIN IF W >= 1200 THEN n := 54 ELSE n := 60 END
    RETURN n
  END SP;
''')
open(D+f,'w').write(s)
def pos(proc,var):   # the two new ones stand after QUINCE when there are 15
    global s
    s=open(D+f).read(); i=s.index('  PROCEDURE '+proc); j=s.index('  BEGIN\n',i)+8; s=s[:j]+var+s[j:]; open(D+f,'w').write(s)
pos('TaskAct(','    IF (NT() = 15) & (k >= 10) THEN IF k >= 12 THEN k := k - 2 ELSE k := k + 90 END END;\n')
pos('TaskIcon(','    IF (NT() = 15) & (k >= 10) THEN IF k >= 12 THEN k := k - 2 ELSE k := k + 90 END END;\n')
pos('TaskName(','    IF (NT() = 15) & (k >= 10) THEN IF k >= 12 THEN k := k - 2 ELSE k := k + 90 END END;\n')
r(f,'ELSIF k = 10 THEN a := 22 ELSIF k = 11 THEN a := 7 ELSE a := 4 END','ELSIF k = 10 THEN a := 22 ELSIF k = 11 THEN a := 7 ELSIF k >= 100 THEN a := k - 77 ELSE a := 4 END')
r(f,'ELSIF k = 10 THEN g := 24 ELSIF k = 11 THEN g := 10 ELSE g := 3 END','ELSIF k = 10 THEN g := 24 ELSIF k = 11 THEN g := 10 ELSIF k >= 100 THEN g := k - 75 ELSE g := 3 END')
r(f,'ELSIF k = 11 THEN Copy("TITANIA", s); Copy("SETTINGS", t) ELSE','ELSIF k = 11 THEN Copy("TITANIA", s); Copy("SETTINGS", t) ELSIF k = 100 THEN Copy("VIOLA", s); Copy("ILYRIUM", t) ELSIF k = 101 THEN Copy("PORTIA", s); Copy("Z7 ARCH", t) ELSE')
r(f,'BEGIN RETURN W DIV 2 - NT() * 30 + k * 60 + 8 END TaskX;','BEGIN RETURN W DIV 2 - NT() * SP() DIV 2 + k * SP() + (SP() - 44) DIV 2 END TaskX;')
r(f,'k := (x - TaskX(0) + 8) DIV 60;','k := (x - TaskX(0) + 5) DIV SP();')
r(f,'over := (x - TaskX(0) + 8) DIV 60 END;','over := (x - TaskX(0) + 5) DIV SP(); IF over >= NT() THEN over := -1 END END;')
r(f,'cw := (W - 80) DIV (NT() - 1);','cw := (W - 64) DIV (NT() - 1);')
r(f,'FOR i := 0 TO 17 DO Item(kOwn, i) END;','FOR i := 0 TO 17 DO Item(kOwn, i) END; IF ~Host5.Hosted() THEN Item(kOwn, 18); Item(kOwn, 19); Item(kOwn, 20) END;')
r(f,'ELSIF v = 17 THEN Copy("HERNE", s) ELSE','ELSIF v = 17 THEN Copy("HERNE", s) ELSIF v = 18 THEN Copy("VIOLA", s) ELSIF v = 19 THEN Copy("PORTIA", s) ELSIF v = 20 THEN Copy("AUTOLYCUS", s) ELSE')
r(f,'ELSIF v = 17 THEN Copy("HUNT", s) ELSE','ELSIF v = 17 THEN Copy("HUNT", s) ELSIF v = 18 THEN Copy("ILYRIUM", s) ELSIF v = 19 THEN Copy("Z7 ARCH", s) ELSIF v = 20 THEN Copy("DOWNLOADS", s) ELSE')
r(f,'AddN(s, 18); Add(s, " FAIRIES")','AddN(s, 21); Add(s, " FAIRIES")')
r(f,'ELSIF Ends(nm, ".z7c") THEN k := 11\n','ELSIF Ends(nm, ".z7c") THEN k := 26 ELSIF Ends(nm, ".ily") THEN k := 25 ELSIF Ends(nm, ".pxp") THEN k := 10\n')
s=open(D+f).read(); i=s.index('    ELSIF kind = 20 THEN   (* films'); s=s[:i]+'''    ELSIF kind = 25 THEN   (* Viola: a lock with the little cube of Ilyrium in it *)
      OllGL6.Ring2D(x + 4 * u, y + 3 * u, 3 * u DIV 2 + 1, u DIV 2 + 1, text); OllGL6.Round2D(x + 3 * u DIV 2, y + 3 * u, 5 * u, 4 * u, u DIV 2, text);
      OllGL6.Triangle2D(x + 4 * u, y + 7 * u DIV 2, x + 11 * u DIV 2, y + 17 * u DIV 4, x + 4 * u, y + 5 * u, c); OllGL6.Triangle2D(x + 4 * u, y + 7 * u DIV 2, x + 5 * u DIV 2, y + 17 * u DIV 4, x + 4 * u, y + 5 * u, c);
      OllGL6.Rect2D(x + 4 * u - 1, y + 5 * u, 3, 3 * u DIV 2, c)
    ELSIF kind = 26 THEN   (* Portia: a casket *)
      OllGL6.Round2D(x + u, y + 2 * u, 6 * u, 2 * u, u DIV 2, text); OllGL6.Rect2D(x + u, y + 7 * u DIV 2, 6 * u, 3 * u, text); OllGL6.Rect2D(x + u, y + 7 * u DIV 2, 6 * u, u DIV 4 + 1, c);
      OllGL6.Rect2D(x + 2 * u, y + 2 * u, u DIV 3 + 1, 9 * u DIV 2, c); OllGL6.Rect2D(x + 6 * u - u DIV 3, y + 2 * u, u DIV 3 + 1, 9 * u DIV 2, c); OllGL6.Round2D(x + 7 * u DIV 2, y + 3 * u, u, 3 * u DIV 2, u DIV 4, gold)
    ELSIF kind = 27 THEN   (* the downloads: an arrow into a tray *)
      OllGL6.Rect2D(x + 4 * u - u DIV 3, y + 3 * u DIV 2, u DIV 3 * 2 + 1, 3 * u, text); OllGL6.Triangle2D(x + 5 * u DIV 2, y + 7 * u DIV 2, x + 11 * u DIV 2, y + 7 * u DIV 2, x + 4 * u, y + 21 * u DIV 4, text);
      OllGL6.Rect2D(x + 3 * u DIV 2, y + 6 * u, 5 * u, u DIV 2 + 1, gold); OllGL6.Rect2D(x + 3 * u DIV 2, y + 5 * u, u DIV 2 + 1, u, gold); OllGL6.Rect2D(x + 6 * u, y + 5 * u, u DIV 2 + 1, u, gold)
'''+s[i:]; open(D+f,'w').write(s)
# the settings: LOOK FOR A NEW VERSION (action 26)
r(f,'IF fRow < 4 THEN INC(fRow) END','IF fRow < 5 THEN INC(fRow) END')
r(f,'ELSIF fRow = 4 THEN r := 8 END','ELSIF fRow = 4 THEN r := 8 ELSIF (fRow = 5) & ~Host5.Hosted() THEN r := 26 END')
r(f,'THEN r := 8   (* see the boot again *)\n','THEN r := 8   (* see the boot again *)\n        ELSIF (y0 >= yy + 424) & (y0 < yy + 480) & ~Host5.Hosted() THEN r := 26   (* a new version? Renew1 *)\n')
r(f,'IF fRow >= 0 THEN OllGL6.Round2D(rL, yy + 150 + fRow * 50, rR - rL, 46, 12, surface) END;','IF (fRow >= 0) & (fRow < 4) THEN OllGL6.Round2D(rL, yy + 150 + fRow * 50, rR - rL, 46, 12, surface) ELSIF fRow >= 4 THEN OllGL6.Round2D(rL - 2, yy + 362 + (fRow - 4) * 62, rR - rL + 4, 54, 27, gold) END;')
r(f,'Centre(SetW() DIV 2, yy + 382, "SEE THE BOOT AGAIN", 2, text);','Centre(SetW() DIV 2, yy + 382, "SEE THE BOOT AGAIN", 2, text);\n    IF ~Host5.Hosted() THEN OllGL6.Round2D(24, yy + 426, SetW() - 48, 50, 25, surface2); Centre(SetW() DIV 2, yy + 444, "LOOK FOR A NEW VERSION OF TOOR7", 2, gold) END;')
r(f,'IF SetW() < W THEN rL := SetW() + 24; rR := W - 24; yy := yy - 388 ELSE yy := yy + 50 END;','IF SetW() < W THEN rL := SetW() + 24; rR := W - 24; yy := yy - 388 ELSE yy := yy + 112 END;')
r(f,'"PIXIPOGO 52"','"PIXIPOGO 53"'); r(f,'"DESK 6W . NORA 51 . LETTERS 1"','"DESK 6X . NORA 53 . LETTERS 1"')
r(f,'    s[0] := 0X; AddN(s, Host5.Count()); Row(yy + 554, "HOST APPS", s);','    IF Host5.Hosted() THEN s[0] := 0X; AddN(s, Host5.Count()); Row(yy + 554, "HOST APPS", s) ELSE Row(yy + 554, "KERNEL", "TOOR7-101") END;')
# ---- the scenes
f=P+'CubN58.Mod'
r(f,'Fairies6, Screen, Keys1;','Fairies6, Screen, Keys1, Down1, Renew1, Viola1, Portia1;')
r(f,'BROWSER = 19; HUNT = 20;','BROWSER = 19; HUNT = 20; VIOLA = 21; PORTIA = 22; LOADS = 23; UPDATE = 24;')
r(f,'IF Host5.Hosted() THEN Fairies5.PhTick ELSE Fairies6.Tick END','IF Host5.Hosted() THEN Fairies5.PhTick ELSE Fairies6.Tick END; Down1.Tick')
r(f,'ELSIF s = HUNT THEN a := 22 ELSIF s >= TASKS','ELSIF s = HUNT THEN a := 22 ELSIF (s >= VIOLA) OR (s >= TASKS)')
r(f,'    Fairies6.Leave;\n    IF Fairy(scene) >= 0 THEN Fairies6.Enter(Fairy(scene))\n','    Fairies6.Leave; Down1.Leave; Viola1.Leave;\n    IF Fairy(scene) >= 0 THEN Fairies6.Enter(Fairy(scene)); IF scene = IMAGES THEN Down1.Opened END\n')
r(f,'ELSIF scene = HUNT THEN Herne1.Enter\n','ELSIF scene = HUNT THEN Herne1.Enter\n    ELSIF scene = VIOLA THEN Viola1.Enter ELSIF scene = PORTIA THEN Portia1.Enter ELSIF scene = LOADS THEN Down1.Enter ELSIF scene = UPDATE THEN Renew1.Enter\n')
r(f,'ELSIF r = 22 THEN Open(HUNT)\n','ELSIF r = 22 THEN Open(HUNT) ELSIF (r >= 23) & (r <= 26) THEN Open(r - 2)   (* 23 VIOLA 24 PORTIA 25 LOADS 26 UPDATE *)\n')
r(f,'Herne1.Start(W, H)\n','Herne1.Start(W, H);\n        Down1.Start(W, H); Viola1.Start(W, H); Portia1.Start(W, H); Renew1.Start(W, H)\n')
r(f,'''      r := Desk6.Settings(Motor2.Down(), Motor2.X(), Motor2.Y()); Motor2.Shown;
''','''      r := Desk6.Settings(Motor2.Down(), Motor2.X(), Motor2.Y()); Motor2.Shown; IF r = 26 THEN Renew1.Ask END;
''')
r(f,'''    ELSIF cur = HUNT THEN r := Herne1.Frame(Motor2.Down(), x, Motor2.Y())
''','''    ELSIF cur = HUNT THEN r := Herne1.Frame(Motor2.Down(), x, Motor2.Y())
    ELSIF cur = VIOLA THEN r := Viola1.Frame(Motor2.Down(), x, Motor2.Y())
    ELSIF cur = PORTIA THEN r := Portia1.Frame(Motor2.Down(), x, Motor2.Y())
    ELSIF cur = LOADS THEN r := Down1.Frame(Motor2.Down(), x, Motor2.Y())
    ELSIF cur = UPDATE THEN r := Renew1.Frame(Motor2.Down(), x, Motor2.Y())
''')
r(f,'IF (now >= BOOKS) & (now <= HUNT) THEN Tool(now)','IF (now >= BOOKS) & (now <= UPDATE) THEN Tool(now)')
r(f,'{MUSIC, BOOKS, VIDEO, NOTES, RECORDER, BROWSER, HUNT}','{MUSIC, BOOKS, VIDEO, NOTES, RECORDER, BROWSER, HUNT, VIOLA, PORTIA, LOADS, UPDATE}')
r(f,'''THEN r := -1 END
        ELSIF k = 1111 THEN''','''THEN r := -1 END
        ELSIF s = VIOLA THEN IF ~Viola1.Key(k) & (k = 1111) THEN r := -1 END
        ELSIF s = PORTIA THEN IF ~Portia1.Key(k) & (k = 1111) THEN r := -1 END
        ELSIF (s = LOADS) OR (s = UPDATE) THEN IF s = LOADS THEN r := Down1.Key(k) ELSE r := Renew1.Key(k) END; IF r = -9 THEN IF k = 1111 THEN r := -1 ELSE r := 0 END END
        ELSIF k = 1111 THEN''')
r(f,'VAR r: INTEGER; nm: ARRAY 40 OF CHAR; cmd: ARRAY 48 OF CHAR; i, j: INTEGER;','VAR r: INTEGER; nm: ARRAY 40 OF CHAR; cmd: ARRAY 48 OF CHAR; i, j: INTEGER;')
r(f,'MODULE CubN58;  (*','MODULE CubN58;  (* Toor7-101 (25 Dec 2026): the scenes 21 VIOLA, 22 PORTIA, 23 the downloads, 24 the update; Down1.Tick in every frame.\n  ')
# ---- Nora 53
f=P+'Nora50.Mod'
r(f,'MODULE Nora50;  (* Toor7-99','MODULE Nora50;  (* Toor7-101 (25 Dec 2026), Nora 53: on Toor7 a file comes through Load1, beside the pages, of any size, and the arrow at the right of her\n   tools opens the list; a link held (or the right button of the mouse) has SAVE; a picture seen big has SAVE.\n   Toor7-99')
s=open(D+f).read(); i=s.index('IMPORT'); j=s.index('Http11',i); s=s[:j]+'Load1, '+s[j:]; open(D+f,'w').write(s)
r(f,'''    w := 54; IF k <= 3 THEN x := 20 + (k - 1) * 62 ELSIF k = 4 THEN x := 214; w := W - 214 - 326 ELSE x := W - 310 + (k - 5) * 62 END''','''    w := 54; IF k <= 3 THEN x := 20 + (k - 1) * 62 ELSIF k = 4 THEN x := 214; w := W - 214 - 388 ELSE x := W - 372 + (k - 5) * 62 END''')
r(f,'4 the address 5 the star 6 A- 7 A+ *)','4 the address 5 the star 6 A- 7 A+ 8 the downloads *)')
r(f,'FOR k := 1 TO 7 DO Slot7(k, x, w); IF (px >= x - 4)','FOR k := 1 TO 8 DO Slot7(k, x, w); IF (px >= x - 4)')
r(f,'''    FOR k := 1 TO 7 DO
      Slot7(k, x, w);
      IF k # 4 THEN''','''    FOR k := 1 TO 8 DO
      Slot7(k, x, w);
      IF k # 4 THEN''')
r(f,'''      ELSIF k = 6 THEN Say2(x + 15, 29, "A-", 2, ink) ELSE Say2(x + 9, 26, "A+", 3, ink) END
''','''      ELSIF k = 6 THEN Say2(x + 15, 29, "A-", 2, ink) ELSIF k = 7 THEN Say2(x + 9, 26, "A+", 3, ink)
      ELSE   (* an arrow into a tray; gold while something comes, and how far it is *)
        i := ink; IF Load1.cur >= 0 THEN i := Desk6.Accent() END; OllGL6.Rect2D(x + 25, 20, 5, 13, i); OllGL6.Triangle2D(x + 18, 31, x + 37, 31, x + 27, 41, i); OllGL6.Rect2D(x + 15, 45, 25, 3, i);
        IF Load1.cur >= 0 THEN i := Load1.Percent(Load1.cur); OllGL6.Round2D(x + 9, 52, 36, 4, 2, Desk6.dark); IF i < 0 THEN i := Clock.Ms() DIV 20 MOD 100 END; IF i > 5 THEN OllGL6.Round2D(x + 9, 52, 36 * i DIV 100, 4, 2, Desk6.Accent()) END END
      END
''')
r(f,'''            ELSIF i = 5 THEN ToggleMark
''','''            ELSIF i = 5 THEN ToggleMark
            ELSIF i = 8 THEN r := 25   (* the downloads: Down1 *)
''')
r(f,'''    ELSIF ~Host5.Hosted() THEN
      FileName(u, dlName); IF dlName[0] = 0X THEN dlName := "file" END; Place(dlName, dlPath);
      Copy(u, dlUrl); dlSt := 1; Copy("DOWNLOADING ", s); Add(s, dlName); UpperS(s); Say(s); tMsg := 200
''','''    ELSIF ~Host5.Hosted() THEN   (* Toor7-101: Load1, beside the pages *)
      IF ~Starts(u, "http://") & ~Starts(u, "https://") THEN Say("THIS IS NOT A FILE OF THE NET")
      ELSIF Load1.Fetch(u, dlPath) < 0 THEN Say("THE LIST OF DOWNLOADS IS FULL: THE ARROW ABOVE OPENS IT")
      ELSE Copy("COMES TO ", s); Add(s, dlPath); Short(s, 44); UpperS(s); Add(s, ". THE ARROW ABOVE SHOWS IT"); Say(s); tMsg := 200 END
''')
r(f,'''Desk6.Centre(At(2, 4), H - 156, "SHARE", 2, ink);''','''IF (menuKind = 1) & ~Host5.Hosted() THEN Desk6.Centre(At(2, 4), H - 156, "SAVE", 2, Desk6.Accent()) ELSE Desk6.Centre(At(2, 4), H - 156, "SHARE", 2, ink) END;''')
r(f,'''          ELSIF i = 2 THEN IF Host5.Hosted() THEN Copy("share ", t)''','''          ELSIF (i = 2) & (menuKind = 1) & ~Host5.Hosted() THEN StartDl(menuUrl)   (* whatever it is, into its folder *)
          ELSIF i = 2 THEN IF Host5.Hosted() THEN Copy("share ", t)''')
r(f,'''      ELSIF wK[i] = kImg THEN CopyOut(iUrl[wS[i]]);''','''      ELSIF (wK[i] = kImg) & ~Host5.Hosted() THEN Copy(iUrl[wS[i]], menuUrl); menuKind := 1; menuOn := TRUE
      ELSIF (wK[i] = kVid) & ~Host5.Hosted() THEN Copy(mdUrl[wS[i]], menuUrl); menuKind := 1; menuOn := TRUE
      ELSIF wK[i] = kImg THEN CopyOut(iUrl[wS[i]]);''')
r(f,'''        ELSIF aw = 2 THEN CopyOut(iUrl[s]); Say("PICTURE ADDRESS COPIED")''','''        ELSIF (aw = 2) & ~Host5.Hosted() THEN StartDl(iUrl[s])
        ELSIF aw = 2 THEN CopyOut(iUrl[s]); Say("PICTURE ADDRESS COPIED")''')
r(f,'''Desk6.Centre(At(2, 3), H - 46, "COPY", 2, ink);
      IF tMsg''','''IF Host5.Hosted() THEN Desk6.Centre(At(2, 3), H - 46, "COPY", 2, ink) ELSE Desk6.Centre(At(2, 3), H - 46, "SAVE", 2, Desk6.Accent()) END;
      IF tMsg''')
r(f,'''      Poll; onPage := TRUE; PageKeys;
''','''      Poll; onPage := TRUE; PageKeys;
      IF wide & ~Host5.Hosted() THEN   (* the right button of the mouse: the menu of a link *)
        IF (Screen.Read(4) DIV 2 MOD 2 = 1) & ~rWas THEN LongPress(Screen.Read(1), Screen.Read(2)); IF menuOn THEN down := TRUE; moved := TRUE END END; rWas := Screen.Read(4) DIV 2 MOD 2 = 1
      END;
''')
r(f,'''    dlName: ARRAY 64 OF CHAR; dlSt, dlSize: INTEGER;''','''    rWas: BOOLEAN; dlName: ARRAY 64 OF CHAR; dlSt, dlSize: INTEGER;''')
r(f,'finding := FALSE; dlSt := 0; dlSize := 0;','finding := FALSE; dlSt := 0; dlSize := 0; rWas := FALSE; dlPath[0] := 0X;')
r(f,'pictures in PICTURES, books in BOOKS, the rest in SHARED.")\n','pictures in PICTURES, films in FILMS, books in BOOKS, the rest in SHARED."); Break(kLine);\n      EmitS("The right button of the mouse on a link or a picture (or a finger held on it): SAVE keeps what is behind it. The arrow at the right, at the top, shows what comes and what came.")\n')
# ---- Film1: a film of the net can be kept
f=P+'Film1.Mod'
s=open(D+f).read(); i=s.index('IMPORT'); j=s.index('Movie1',i); s=s[:j]+'Load1, '+s[j:]; open(D+f,'w').write(s)
r(f,'  PROCEDURE On*(): BOOLEAN; BEGIN RETURN on END On;\n','''  PROCEDURE On*(): BOOLEAN; BEGIN RETURN on END On;

  PROCEDURE Net*(): BOOLEAN; BEGIN RETURN on & (Reel1.kind = Reel1.Net) & (Movie1.state # Movie1.Failed) & (Movie1.state # Movie1.Ended) END Net;   (* it needs the line (Down1) *)

  PROCEDURE Keep;   (* Toor7-101: the film of the net, whole, into FILMS; its name: what is written over it *)
    VAR nm: ARRAY 120 OF CHAR; p: ARRAY 160 OF CHAR; i, k: INTEGER; c: CHAR;
  BEGIN
    IF addr[0] = "h" THEN
      i := 0; k := 0; WHILE (title[i] # 0X) & (k < 80) DO c := title[i]; IF (c >= "a") & (c <= "z") OR (c >= "A") & (c <= "Z") OR (c >= "0") & (c <= "9") OR (c = " ") OR (c = "-") OR (c = "(") OR (c = ")") OR (c = ",") THEN IF (c # " ") OR (k > 0) & (nm[k - 1] # " ") THEN nm[k] := c; INC(k) END END; INC(i) END;
      WHILE (k > 0) & (nm[k - 1] = " ") DO DEC(k) END; nm[k] := 0X;
      i := 0; WHILE (title[i] # 0X) & ~((title[i] = ".") & ((title[i + 1] = "M") OR (title[i + 1] = "m")) & (title[i + 2] # " ")) DO INC(i) END;   (* "V480.MP4 - ...": the page had no name for it *)
      IF (k < 3) OR (title[i] # 0X) THEN Load1.NameOf(addr, nm) ELSE FOR i := 1 TO k - 1 DO IF (nm[i] >= "A") & (nm[i] <= "Z") THEN nm[i] := CHR(ORD(nm[i]) + 32) END END; Add(nm, ".mp4") END;
      Load1.Place(nm, p); IF Load1.Find(p) < 0 THEN Load1.Free(p) END; IF Load1.Add(addr, p) >= 0 THEN kept := TRUE END
    END
  END Keep;
''')
r(f,'title[i] := 0X;\n    Movie1.Open(name);','title[i] := 0X; kept := FALSE; i := 0; WHILE (i < LEN(name)) & (i < LEN(addr) - 1) & (name[i] # 0X) DO addr[i] := name[i]; INC(i) END; addr[i] := 0X;\n    Movie1.Open(name);')
r(f,'          ELSIF At(x0, y0, W - 150, 126) THEN closed := TRUE\n','          ELSIF At(x0, y0, W - 150, 126) THEN closed := TRUE\n          ELSIF (W >= 1000) & (addr[0] = "h") & ~kept & At(x0, y0, W - 516, 126) THEN Keep\n')
r(f,'        IF Movie1.state = Movie1.Failed THEN Button(W - 150, 126, H - 56, "CLOSE", FALSE)\n','        IF (W >= 1000) & (addr[0] = "h") THEN IF kept THEN Button(W - 516, 126, H - 56, "KEPT", TRUE) ELSE Button(W - 516, 126, H - 56, "SAVE IT", FALSE) END END;\n        IF Movie1.state = Movie1.Failed THEN Button(W - 150, 126, H - 56, "CLOSE", FALSE)\n')
r(f,'BEGIN on := FALSE;','BEGIN kept := FALSE; addr[0] := 0X; on := FALSE;')
s=open(D+f).read(); i=s.index('  VAR'); s=s[:i]+'  VAR addr: ARRAY 1400 OF CHAR; kept: BOOLEAN;'+s[i+5:]; open(D+f,'w').write(s)
# ---- Robin
f=P+'Fairies5.Mod'
r(f,'''    RbC("FILMS     .MP4 .M4V .MOV   JUNO");''','''    RbC("FILMS     .MP4 .M4V .MOV   JUNO");
    RbC("LOCKED    .ILY             VIOLA");
    RbC("CUBES     .Z7C             PORTIA");
    RbC("A TOOR7   .PXP             TITANIA");''')
r(f,'''    RbT("HERNE: THE ARROWS RUN, ENTER = AGAIN.");''','''    RbT("NORA: A LINK TO A FILE BRINGS IT, BESIDE");
    RbT("THE PAGES. RIGHT BUTTON ON A LINK: SAVE.");
    RbT("THE ARROW ABOVE OPENS AUTOLYCUS, THE");
    RbT("DOWNLOADS: STOP, GO ON, OPEN.");
    RbT("VIOLA: CHOOSE A FILE, WRITE A PASSWORD,");
    RbT("TAB, WRITE IT AGAIN, ENTER LOCKS IT.");
    RbT("PORTIA: SPACE MARKS FILES, ENTER PACKS");
    RbT("THEM; ENTER ON A CUBE TAKES ALL OUT.");
    RbT("TITANIA: LOOK FOR A NEW VERSION BRINGS");
    RbT("THE NEXT TOOR7 AND KEEPS THIS ONE TOO.");
    RbT("HERNE: THE ARROWS RUN, ENTER = AGAIN.");''')
r(f,'RbNL = 260;','RbNL = 340;')
# ---- the letters: the new names
r(P+'Letters1.Mod','names, dates: ARRAY 240 OF CHAR; keep, sevens: ARRAY 100','names, dates: ARRAY 320 OF CHAR; keep, sevens: ARRAY 100')
r(P+'Letters1.Mod','ANDROID FEDORA YOUTUBE WIKIPEDIA I ";','ANDROID FEDORA YOUTUBE WIKIPEDIA I VIOLA PORTIA ILYRIUM AUTOLYCUS GITHUB ARCH CHACHA20 POLY1305 ";')
r(P+'Letters1.Mod','AAC AVI HLS OGG WEBM "','AAC AVI HLS OGG WEBM SHA IV ELF USB "')
s=open(D+P+'Shell13.Mod').read(); s=s.replace('Arch1.','Arch2.').replace('Clip2, Arch1,','Clip2, Arch2,').replace('(module Arch1,','(module Arch2,').replace('(Arch1)','(Arch2)'); open(D+P+'Shell13.Mod','w').write(s)
# ---- Tcp3: with less than 16 KB of room in the ring, what the cell gave beyond it was thrown away: a big file over http came with holes (since Toor7-98)
f=P+'Tcp3.Mod'
r(f,'    slot := NIN - (wr[c] - rd[c]); IF slot > LEN(tmp) THEN slot := LEN(tmp) END;\n    IF slot > 0 THEN\n','    slot := NIN - (wr[c] - rd[c]);\n    IF slot >= LEN(tmp) THEN   (* Toor7-101: only if all that Receive may give has room: until now, what did not fit was lost (a big file came with holes) *)\n')
r(f,"      IF k > slot THEN k := slot END;   (* does not happen: Receive gives at most LEN(tmp) *)\n",'')
# ---- Nora: an answer that is a file, not a page, is kept, and the page stays
r(P+'Nora50.Mod','          ELSE Word(line, -2, w); Copy(want, url); posting := FALSE; ErrorPage(w); state := idle','          ELSIF NotPage(line, w) & ~posting & ~Host5.Hosted() THEN state := idle; IF Find(w, " video/", 0) >= 0 THEN Copy(want, pendPlay) ELSE Copy(want, dlUrl); dlSt := -1 END   (* Toor7-101: a file: it is kept, or played *)\n          ELSE Word(line, -2, w); Copy(want, url); posting := FALSE; ErrorPage(w); state := idle')
r(P+'Nora50.Mod','  PROCEDURE Poll;','  PROCEDURE NotPage(VAR line, w: ARRAY OF CHAR): BOOLEAN;   (* "0 ID this is not a page but TYPE" *)\n  BEGIN Word(line, -2, w) RETURN Starts(w, "this is not a page but ")\n  END NotPage;\n\n  PROCEDURE Poll;')
# ---- Nora: Esc closes the picture, the menu of a link, the tabs
r(P+'Nora50.Mod','BEGIN RETURN editing & wide OR playing & Film1.On() END Editing;','BEGIN RETURN editing & wide OR playing & Film1.On() OR viewing OR menuOn OR tabsOn END Editing;')
r(P+'Nora50.Mod','Film1.Close; playing := FALSE ELSE Leave END END Escape;','Film1.Close; playing := FALSE\n    ELSIF viewing THEN viewing := FALSE; down := TRUE; moved := TRUE ELSIF menuOn THEN menuOn := FALSE ELSIF tabsOn THEN tabsOn := FALSE ELSE Leave END\n  END Escape;')
r(P+'Boot5.Mod','PIXIPOGO 52','PIXIPOGO 53',2)
# ---- the card of the desk: what comes from the net
f=P+'CubN58.Mod'
r(f,'Keys1, Down1,','Keys1, Load1, Down1,')
s=open(D+f).read(); a='    ELSE OllGL6.Number2D(x + 24, y + 58, Fs2.Count(), 2, white); OllGL6.Text2D(x + 24 + 4 * 12, y + 58, "FILES IN THE CUBE", 2, grey)\n'; assert s.count(a)==1
s=s.replace(a,'    ELSIF Load1.cur >= 0 THEN Down1.Line(s); IF (l - 48) DIV 12 < LEN(s) THEN s[(l - 48) DIV 12] := 0X END; OllGL6.Text2D(x + 24, y + 58, s, 2, green)\n'+a); open(D+f,'w').write(s)
r(P+'Fairies5.Mod','    RbL(2, "ROBIN        HELP");\n','    RbL(2, "ROBIN        HELP");\n'+''.join('    RbL(2, "%-13s%s");\n'%x for x in [('PHILOMEL','MUSIC'),('PEASEBLOSSOM','BOOKS'),('JUNO','FILMS'),('QUINCE','NOTES'),('CERES','RECORDER'),('NORA','WEB'),('HERNE','HUNT'),('VIOLA','ILYRIUM: FILES UNDER A KEY'),('PORTIA','Z7 ARCH: FILES IN A CUBE'),('AUTOLYCUS','DOWNLOADS')]))
