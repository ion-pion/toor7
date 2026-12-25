# desk99.py DIR: Pixipogo on a wide screen (1000 points or more): a desk made for it, a bar with the fairies on every screen; on a narrow one all is as before
import sys
D=sys.argv[1]+'/'
def r(f,a,b,n=1):
    s=open(D+f).read(); assert s.count(a)==n,(f,a[:90],s.count(a)); open(D+f,'w').write(s.replace(a,b))
# ---------------------------------------------------------------- the origin: a fairy as wide as a sheet of paper, in the middle of the screen
G='OllGL7.Mod'
r(G,'    vx, vy, vw, vh: INTEGER; nice, bold: BOOLEAN;\n','    vx, vy, vw, vh: INTEGER; nice, bold: BOOLEAN; shift: INTEGER;   (* everything on top goes so much to the right *)\n')
r(G,'IF n4 < M4 THEN b := n4 * 12; t4[b] := 0; t4[b + 1] := k;','IF n4 < M4 THEN b := n4 * 12; t4[b] := 0; t4[b + 1] := k; p0 := p0 + shift; IF k = LINE THEN p2 := p2 + shift ELSIF k = WEDGE THEN p2 := p2 + shift; p4 := p4 + shift END;')
r(G,'t4[b] := n2; t4[b + 1] := k; t4[b + 2] := x16;','t4[b] := n2; t4[b + 1] := k; t4[b + 2] := x16 + 16 * shift;')
r(G,'  PROCEDURE Triangle2D*(','''  PROCEDURE Shift*(dx: INTEGER); BEGIN shift := dx END Shift;   (* until it is changed again, over more frames too *)
  PROCEDURE Shifted*(): INTEGER; BEGIN RETURN shift END Shifted;

  PROCEDURE Triangle2D*(''')
r(G,'  nice := TRUE; bold := FALSE;','  nice := TRUE; bold := FALSE; shift := 0;')
r('OllGL6.Mod','  PROCEDURE Bold*(on: BOOLEAN);','''  PROCEDURE Shift*(dx: INTEGER);
  BEGIN OllGL7.Shift(dx)
  END Shift;

  PROCEDURE Shifted*(): INTEGER;
  BEGIN RETURN OllGL7.Shifted()
  END Shifted;

  PROCEDURE Bold*(on: BOOLEAN);''')
# ---------------------------------------------------------------- Desk6
K='Desk6.Mod'
r(K,'MODULE Desk6;  (*','''MODULE Desk6;  (* Toor7-99 (24 Dec 2026): Pion: "the design; the screen of the phone, stretched, does not look good". When the screen is 1000 points
     wide or more: the clock and what goes on at the left, the cube large at the right, the fairies in a row under them; in every other
     screen the same row, small, at the bottom (Bottom, TaskAt), with the name of what the pointer is on; the header without the bar of a phone.
     The settings have a switch for the sound of the start.
   ''')
r(K,'  IMPORT OllGL6, Host5, Fs2, File;','  IMPORT OllGL6, Host5, Fs2, File, Screen;')
r(K,'    BAR* = 40;   (* height of the status bar *)','    BAR* = 40;   (* height of the status bar *)\n    TASK* = 72;  (* height of the row of fairies at the bottom of a wide screen *)\n    NTASK = 12;')
r(K,'    rL, rR: INTEGER;','    here, over: INTEGER; bell: BOOLEAN;   (* the action of the screen we are in; the icon under the pointer; the sound of the start *)\n    rL, rR: INTEGER;')
r(K,'File.Write(h, ORD(boot)); File.Write(h, ORD(fps));','File.Write(h, ORD(boot)); File.Write(h, ORD(fps)); File.Write(h, ORD(bell));')
r(K,'boot := File.Read(h) = 1; fps := File.Read(h) = 1;','boot := File.Read(h) = 1; fps := File.Read(h) = 1; bell := File.Read(h) # 0;')
r(K,'  PROCEDURE Accent*(): INTEGER; BEGIN RETURN gold END Accent;','''  PROCEDURE Accent*(): INTEGER; BEGIN RETURN gold END Accent;
  PROCEDURE Bell*(): BOOLEAN; BEGIN RETURN bell END Bell;
  PROCEDURE Wide*(): BOOLEAN; BEGIN RETURN W >= 1000 END Wide;
  PROCEDURE Here*(a: INTEGER); BEGIN here := a END Here;   (* the screen that is open, as the action that opens it *)''')
r(K,'  (* ---------- the status bar ---------- *)\n','''  PROCEDURE Mid(cx, y: INTEGER; s: ARRAY OF CHAR; w, c: INTEGER);   (* letters of any width *)
  BEGIN OllGL6.Write2D(cx - Len(s) * w DIV 2, y, s, w, c)
  END Mid;

  PROCEDURE End(rx, y: INTEGER; s: ARRAY OF CHAR; w, c: INTEGER);
  BEGIN OllGL6.Write2D(rx - Len(s) * w, y, s, w, c)
  END End;

  (* ---------- the status bar ---------- *)
''')
r(K,'''  BEGIN
    OllGL6.Rect2D(0, 0, W, BAR, dark);
    s[0] := 0X; k := 0;
    IF Host5.HasClock()''','''  BEGIN
    IF Wide() THEN   (* no bar: only the hour, at the right *)
      s[0] := 0X; k := 0; IF Host5.HasClock() THEN Two(Host5.DateTime(3), s, k); s[k] := ":"; INC(k); Two(Host5.DateTime(4), s, k); End(W - 28, 24, s, 16, text) END
    ELSE
    OllGL6.Rect2D(0, 0, W, BAR, dark);
    s[0] := 0X; k := 0;
    IF Host5.HasClock()''')
r(K,'''      s[0] := 0X; AddN(s, b); Add(s, "%"); Right(W - 54, 13, s, 2, c)
    END
  END Status;''','''      s[0] := 0X; AddN(s, b); Add(s, "%"); Right(W - 54, 13, s, 2, c)
    END
    END
  END Status;''')
# the row of fairies
r(K,'  (* ---------- home ---------- *)' if '  (* ---------- home ---------- *)' in open(D+K).read() else '  PROCEDURE DayName(','''  (* ---------- the row of fairies of a wide screen ---------- *)

  PROCEDURE TaskAct(k: INTEGER): INTEGER;   (* the actions of the desk, see DESK 2 *)
    VAR a: INTEGER;
  BEGIN
    IF k = 0 THEN a := -1 ELSIF k = 1 THEN a := 1 ELSIF k = 2 THEN a := 21 ELSIF k = 3 THEN a := 3 ELSIF k = 4 THEN a := 6 ELSIF k = 5 THEN a := 16
    ELSIF k = 6 THEN a := 14 ELSIF k = 7 THEN a := 17 ELSIF k = 8 THEN a := 19 ELSIF k = 9 THEN a := 22 ELSIF k = 10 THEN a := 7 ELSE a := 4 END
    RETURN a
  END TaskAct;

  PROCEDURE TaskIcon(k: INTEGER): INTEGER;
    VAR g: INTEGER;
  BEGIN
    IF k = 0 THEN g := 11 ELSIF k = 1 THEN g := 0 ELSIF k = 2 THEN g := 23 ELSIF k = 3 THEN g := 2 ELSIF k = 4 THEN g := 9 ELSIF k = 5 THEN g := 18
    ELSIF k = 6 THEN g := 16 ELSIF k = 7 THEN g := 19 ELSIF k = 8 THEN g := 21 ELSIF k = 9 THEN g := 24 ELSIF k = 10 THEN g := 10 ELSE g := 3 END
    RETURN g
  END TaskIcon;

  PROCEDURE TaskName(k: INTEGER; VAR s, t: ARRAY OF CHAR);   (* the fairy, and what she does *)
  BEGIN
    IF k = 0 THEN Copy("HOME", s); Copy("THE CUBE", t) ELSIF k = 1 THEN Copy("ARIEL", s); Copy("SYNTH", t) ELSIF k = 2 THEN Copy("NORA", s); Copy("WEB", t)
    ELSIF k = 3 THEN Copy("OBERON", s); Copy("SHELL", t) ELSIF k = 4 THEN Copy("COBWEB", s); Copy("FILES", t) ELSIF k = 5 THEN Copy("PHILOMEL", s); Copy("MUSIC", t)
    ELSIF k = 6 THEN Copy("IRIS", s); Copy("IMAGES", t) ELSIF k = 7 THEN Copy("BLOSSOM", s); Copy("BOOKS", t) ELSIF k = 8 THEN Copy("QUINCE", s); Copy("NOTES", t)
    ELSIF k = 9 THEN Copy("HERNE", s); Copy("HUNT", t) ELSIF k = 10 THEN Copy("TITANIA", s); Copy("SETTINGS", t) ELSE Copy("COURT", s); Copy("ALL OF THEM", t) END
  END TaskName;

  PROCEDURE TaskX(k: INTEGER): INTEGER; BEGIN RETURN W DIV 2 - NTASK * 30 + k * 60 + 8 END TaskX;

  PROCEDURE TaskAt*(x, y: INTEGER): INTEGER;   (* the action of the icon at (x, y) in the row at the bottom; 0 = none *)
    VAR k, a: INTEGER;
  BEGIN a := 0; k := (x - TaskX(0) + 8) DIV 60; IF (y >= H - TASK) & (x >= TaskX(0) - 8) & (k >= 0) & (k < NTASK) THEN a := TaskAct(k) END
    RETURN a
  END TaskAt;

  PROCEDURE Tasks;
    VAR k, x, y, was: INTEGER; s, t: ARRAY 24 OF CHAR;
  BEGIN
    was := OllGL6.Shifted(); OllGL6.Shift(0);
    OllGL6.Rect2D(0, H - TASK, W, TASK, dark); OllGL6.Rect2D(0, H - TASK, W, 1, surface2);
    x := Screen.Read(1); y := Screen.Read(2); over := -1; IF (y >= H - TASK) & (x >= TaskX(0) - 8) & (x < TaskX(NTASK - 1) + 52) THEN over := (x - TaskX(0) + 8) DIV 60 END;
    FOR k := 0 TO NTASK - 1 DO
      IF k = over THEN OllGL6.Round2D(TaskX(k) - 5, H - 65, 54, 54, 14, surface2) END;
      Glyph(TaskIcon(k), TaskX(k), H - 60, 44);
      IF TaskAct(k) = here THEN OllGL6.Round2D(TaskX(k) + 10, H - 9, 24, 4, 2, gold) END
    END;
    IF over >= 0 THEN
      TaskName(over, s, t); Add(s, " . "); Add(s, t); k := Len(s) * 11 + 28; x := TaskX(over) + 22;
      OllGL6.Round2D(x - k DIV 2 - 1, H - TASK - 39, k + 2, 34, 11, edge); OllGL6.Round2D(x - k DIV 2, H - TASK - 38, k, 32, 10, surface2); Mid(x, H - TASK - 28, s, 11, text)
    END;
    OllGL6.Shift(was)
  END Tasks;

'''+('  (* ---------- home ---------- *)' if '  (* ---------- home ---------- *)' in open(D+K).read() else '  PROCEDURE DayName('))
# home
r(K,'  PROCEDURE DockX(k: INTEGER): INTEGER;   (* left edge of dock icon k (0..4) *)\n  BEGIN RETURN 20 + k * ((W - 40) DIV 5) + ((W - 40) DIV 5 - 72) DIV 2\n  END DockX;','''  PROCEDURE NDock(): INTEGER;
    VAR n: INTEGER;
  BEGIN IF Wide() THEN n := NTASK - 1 ELSE n := 5 END
    RETURN n
  END NDock;

  PROCEDURE DockX(k: INTEGER): INTEGER;   (* left edge of dock icon k *)
    VAR x, cw: INTEGER;
  BEGIN
    IF Wide() THEN cw := (W - 80) DIV (NTASK - 1); IF cw > 112 THEN cw := 112 END; x := W DIV 2 - cw * (NTASK - 1) DIV 2 + k * cw + (cw - 72) DIV 2
    ELSE x := 20 + k * ((W - 40) DIV 5) + ((W - 40) DIV 5 - 72) DIV 2 END
    RETURN x
  END DockX;''')
r(K,'  BEGIN IF k = 3 THEN r := 6 ELSIF k = 4 THEN r := 4 ELSIF k = 1 THEN r := 21 ELSE r := k + 1 END\n    RETURN r\n  END DockAct;','  BEGIN IF Wide() THEN r := TaskAct(k + 1) ELSIF k = 3 THEN r := 6 ELSIF k = 4 THEN r := 4 ELSIF k = 1 THEN r := 21 ELSE r := k + 1 END\n    RETURN r\n  END DockAct;')
r(K,'  BEGIN RETURN H - 150\n  END DockY;','    VAR y: INTEGER;\n  BEGIN IF Wide() THEN y := H - 136 ELSE y := H - 150 END\n    RETURN y\n  END DockY;')
r(K,'ELSIF k = 1022 THEN IF fDock < 4 THEN INC(fDock) END\n    ELSIF (k = 1019) OR (k = 1020) THEN IF fDock < 0 THEN fDock := 4 END\n    ELSIF (k = 1066) OR (k = 32) THEN IF fDock >= 0 THEN r := DockAct(fDock) ELSE fDock := 4 END','ELSIF k = 1022 THEN IF fDock < NDock() - 1 THEN INC(fDock) END\n    ELSIF (k = 1019) OR (k = 1020) THEN IF fDock < 0 THEN fDock := NDock() - 1 END\n    ELSIF (k = 1066) OR (k = 32) THEN IF fDock >= 0 THEN r := DockAct(fDock) ELSE fDock := NDock() - 1 END')
r(K,'FOR k := 0 TO 4 DO IF (x0 >= DockX(k) - 12) & (x0 < DockX(k) + 84) THEN r := DockAct(k) END END\n      ELSIF ~moved & (y0 < BAR + 10) THEN r := 7','FOR k := 0 TO NDock() - 1 DO IF (x0 >= DockX(k) - 12) & (x0 < DockX(k) + 84) THEN r := DockAct(k) END END\n      ELSIF ~moved & (y0 < BAR + 10) & ~Wide() THEN r := 7')
r(K,'''    Status;
    s[0] := 0X; k := 0;   (* the clock *)''','''    IF Wide() THEN HomeWide(x, y)
    ELSE
    Status;
    s[0] := 0X; k := 0;   (* the clock *)''')
r(K,'''OllGL6.Ring2D(DockX(k) + 36, dy + 36, 46, 3, gold) END END
    END;
''','''OllGL6.Ring2D(DockX(k) + 36, dy + 36, 46, 3, gold) END END
    END
    END;
''')
r(K,'  PROCEDURE Home*(isDown: BOOLEAN; x, y: INTEGER): INTEGER;','''  PROCEDURE HomeWide(x, y: INTEGER);   (* the clock at the left, the row of fairies; the cube and what goes on are drawn by CubN *)
    VAR s, t: ARRAY 40 OF CHAR; k, dy, u, x1: INTEGER;
  BEGIN
    u := W DIV 16; IF u > H DIV 8 THEN u := H DIV 8 END;   (* the width of a digit *)
    s[0] := 0X; k := 0; x1 := W DIV 18;
    IF Host5.HasClock() THEN Two(Host5.DateTime(3), s, k); s[k] := ":"; INC(k); Two(Host5.DateTime(4), s, k) ELSE s := "TOOR7" END;
    FOR k := 0 TO 4 DO t[0] := s[k]; t[1] := 0X;   (* the two points take less room than a digit *)
      IF k < 2 THEN OllGL6.Raw2D(x1 + k * u, H DIV 6, t, u, text) ELSIF k = 2 THEN OllGL6.Raw2D(x1 + 2 * u - u DIV 4, H DIV 6, t, u, gold) ELSE OllGL6.Raw2D(x1 + k * u - u DIV 2, H DIV 6, t, u, text) END
    END;
    IF Host5.HasClock() THEN DayName(Host5.DateTime(6), s); Add(s, " "); AddN(s, Host5.DateTime(2)); Add(s, " "); MonthName(Host5.DateTime(1), t); Add(s, t) ELSE s := "NO CLOCK" END;
    OllGL6.Write2D(x1 + u DIV 8, H DIV 6 + u * 9 DIV 8 + 34, s, 18, muted);
    dy := DockY(); OllGL6.Round2D(DockX(0) - 32, dy - 18, DockX(NTASK - 2) - DockX(0) + 136, 140, 30, surface);
    x := Screen.Read(1); y := Screen.Read(2);
    FOR k := 0 TO NTASK - 2 DO
      IF (k = fDock) OR (x >= DockX(k) - 14) & (x < DockX(k) + 86) & (y >= dy - 14) & (y < dy + 118) THEN OllGL6.Round2D(DockX(k) - 16, dy - 12, 104, 128, 20, surface2) END;
      Glyph(TaskIcon(k + 1), DockX(k) + 4, dy, 64); TaskName(k + 1, s, t); Mid(DockX(k) + 36, dy + 78, s, 11, text); Mid(DockX(k) + 36, dy + 98, t, 8, muted)
    END
  END HomeWide;

  PROCEDURE Home*(isDown: BOOLEAN; x, y: INTEGER): INTEGER;''')
# the Court
r(K,'  PROCEDURE Build;   (* the items of the tab *)','''  PROCEDURE Tabs(): BOOLEAN; BEGIN RETURN Host5.Hosted() OR ~Wide() END Tabs;   (* with nobody under us there are no apps of a phone to show *)

  PROCEDURE Top(): INTEGER;   (* where the Court begins *)
    VAR t: INTEGER;
  BEGIN IF Tabs() THEN t := 178 ELSE t := 108 END
    RETURN t
  END Top;

  PROCEDURE Cols(): INTEGER;
    VAR n: INTEGER;
  BEGIN IF Wide() THEN n := (W - 48) DIV 145 ELSE n := 4 END
    RETURN n
  END Cols;

  PROCEDURE CellH(): INTEGER;
    VAR n: INTEGER;
  BEGIN IF Wide() THEN n := 120 ELSE n := 128 END
    RETURN n
  END CellH;

  PROCEDURE Foot(): INTEGER;   (* the height of what is at the bottom *)
    VAR n: INTEGER;
  BEGIN IF Wide() THEN n := TASK ELSE n := 80 END
    RETURN n
  END Foot;

  PROCEDURE Build;   (* the items of the tab *)''')
r(K,'      Item(kHead, 1); Item(kTool, 0); Item(kTool, 1);\n','      IF Tabs() THEN Item(kHead, 1); Item(kTool, 0); Item(kTool, 1) END;\n')
s=open(D+K).read(); a=s.index('  PROCEDURE Layout(top: INTEGER);'); b=s.index('  END Layout;'); t=s[a:b]
t=t.replace('cw := (W - 32) DIV 4;','cw := (W - 32) DIV Cols();').replace('y := y + 128; col := 0','y := y + CellH(); col := 0').replace('IF col = 4 THEN col := 0; y := y + 128 END','IF col = Cols() THEN col := 0; y := y + CellH() END').replace('IF col > 0 THEN y := y + 128 END','IF col > 0 THEN y := y + CellH() END')
assert t.count('CellH()')==3; s=s[:a]+t+s[b:]; open(D+K,'w').write(s)
r(K,'    r := 0; cw := (W - 32) DIV 4;\n    IF (ty >= 110) & (ty < 162) THEN   (* the tabs *)','    r := 0; cw := (W - 32) DIV Cols();\n    IF (ty >= 110) & (ty < 162) & Tabs() THEN   (* the tabs *)')
r(K,'    ELSIF ty >= H - 76 THEN   (* the bottom bar *)','    ELSIF ty >= H - Foot() + 4 THEN   (* the bottom bar *)')
r(K,'    ELSIF ty >= 170 THEN\n      i := 0;','    ELSIF ty >= Top() - 8 THEN\n      i := 0;')
r(K,'(ty < itY[i] + scroll[tab] + 124) THEN','(ty < itY[i] + scroll[tab] + CellH() - 4) THEN')
r(K,'ELSIF k = 9 THEN tab := (tab + 1) MOD 3; fItem := -1; Build','ELSIF (k = 9) & Tabs() THEN tab := (tab + 1) MOD 3; fItem := -1; Build')
r(K,'IF itY[fItem] + scroll[tab] < 178 THEN scroll[tab] := 178 - itY[fItem] ELSIF itY[fItem] + 124 + scroll[tab] > H - 84 THEN scroll[tab] := H - 84 - 124 - itY[fItem] END;','IF itY[fItem] + scroll[tab] < Top() THEN scroll[tab] := Top() - itY[fItem] ELSIF itY[fItem] + CellH() + scroll[tab] > H - Foot() THEN scroll[tab] := H - Foot() - CellH() - itY[fItem] END;')
r(K,'    r := 0; cw := (W - 32) DIV 4;\n    Layout(178);\n    lim := H - 90 - 178 - sMax;','    r := 0; cw := (W - 32) DIV Cols();\n    Layout(Top());\n    lim := H - Foot() - 6 - Top() - sMax;')
r(K,'IF moved & (y0 >= 170) & (y0 < H - 76) THEN scroll[tab] := scroll0 + y - y0 END\n    ELSIF down THEN down := FALSE; IF ~moved THEN r := Tap(x0, y0) END','IF moved & (y0 >= Top() - 8) & (y0 < H - Foot()) THEN scroll[tab] := scroll0 + y - y0 END\n    ELSIF down THEN down := FALSE; IF ~moved THEN r := Tap(x0, y0) END')
r(K,'      IF (yy > 120) & (yy < H - 80) THEN\n        IF itK[i] = kHead THEN','      IF (yy > Top() - 60) & (yy < H - Foot()) THEN\n        IF itK[i] = kHead THEN')
r(K,'          IF down & ~moved & (x0 >= itX[i])','          IF Wide() & (Screen.Read(1) >= itX[i]) & (Screen.Read(1) < itX[i] + cw) & (Screen.Read(2) >= yy) & (Screen.Read(2) < yy + CellH() - 4) & (Screen.Read(2) < H - Foot()) THEN OllGL6.Round2D(itX[i] + (cw - 132) DIV 2, yy, 132, CellH() - 4, 18, surface) END;\n          IF down & ~moved & (x0 >= itX[i])')
r(K,'          IF i = fItem THEN OllGL6.Round2D(itX[i] + (cw - 200) DIV 2, yy, 200, 122, 18, surface2) END;','          IF i = fItem THEN IF Wide() THEN OllGL6.Round2D(itX[i] + (cw - 132) DIV 2, yy, 132, CellH() - 4, 18, surface2) ELSE OllGL6.Round2D(itX[i] + (cw - 200) DIV 2, yy, 200, 122, 18, surface2) END END;')
r(K,'Name(i, s); Centre(itX[i] + cw DIV 2, yy + 84, s, 2, text);\n          IF itK[i] = kOwn THEN Job(itV[i], s); Centre(itX[i] + cw DIV 2, yy + 106, s, 1, muted) END','''Name(i, s);
          IF Wide() THEN Mid(itX[i] + cw DIV 2, yy + 82, s, 11, text); IF itK[i] = kOwn THEN Job(itV[i], s); Mid(itX[i] + cw DIV 2, yy + 100, s, 8, muted) END
          ELSE Centre(itX[i] + cw DIV 2, yy + 84, s, 2, text); IF itK[i] = kOwn THEN Job(itV[i], s); Centre(itX[i] + cw DIV 2, yy + 106, s, 1, muted) END
          END''')
r(K,'    OllGL6.Rect2D(0, 0, W, 170, bg);\n    Status;\n    OllGL6.Text2D(24, BAR + 26, "THE COURT", 4, text);','    IF ~Tabs() THEN   (* no phone: the header as in the other screens, the row of fairies *)\n      s[0] := 0X; AddN(s, 18); Add(s, " FAIRIES"); Header("THE COURT", s); Bottom\n    ELSE\n    OllGL6.Rect2D(0, 0, W, 170, bg);\n    Status;\n    OllGL6.Text2D(24, BAR + 26, "THE COURT", 4, text);')
r(K,'    IF Host5.Waiting() THEN Centre(5 * W DIV 6, H - 46, "...", 2, gold) END;\n','    IF Host5.Waiting() THEN Centre(5 * W DIV 6, H - 46, "...", 2, gold) END\n    END;\n')
# the settings
r(K,'ELSIF k = 1020 THEN IF fRow < 3 THEN INC(fRow) END','ELSIF k = 1020 THEN IF fRow < 4 THEN INC(fRow) END')
r(K,'ELSIF fRow = 2 THEN fps := ~fps; Save ELSIF fRow = 3 THEN r := 8 END','ELSIF fRow = 2 THEN fps := ~fps; Save ELSIF fRow = 3 THEN bell := ~bell; Save ELSIF fRow = 4 THEN r := 8 END')
r(K,'        ELSIF (y0 >= yy + 310) & (y0 < yy + 370) THEN r := 8','        ELSIF (y0 >= yy + 300) & (y0 < yy + 350) THEN bell := ~bell; Save\n        ELSIF (y0 >= yy + 360) & (y0 < yy + 420) THEN r := 8')
r(K,'    Status;\n    OllGL6.Text2D(24, BAR + 26, "TITANIA", 4, text); Right(W - 24, BAR + 36, "SETTINGS", 2, muted);','    IF Wide() THEN Header("TITANIA", "SETTINGS") ELSE Status; OllGL6.Text2D(24, BAR + 26, "TITANIA", 4, text); Right(W - 24, BAR + 36, "SETTINGS", 2, muted) END;')
r(K,'Switch(yy + 250, "SHOW FPS", fps);\n    OllGL6.Round2D(24, yy + 314, SetW() - 48, 50, 25, surface2); Centre(SetW() DIV 2, yy + 332, "SEE THE BOOT AGAIN", 2, text);','Switch(yy + 250, "SHOW FPS", fps); Switch(yy + 300, "SOUND AT THE START", bell);\n    OllGL6.Round2D(24, yy + 364, SetW() - 48, 50, 25, surface2); Centre(SetW() DIV 2, yy + 382, "SEE THE BOOT AGAIN", 2, text);')
r(K,'rR := W - 24; yy := yy - 388 END;','rR := W - 24; yy := yy - 388 ELSE yy := yy + 50 END;')
r(K,'"PIXIPOGO 51"','"PIXIPOGO 52"'); r(K,'"DESK 6V . NORA 50 . SONG 1 . MP3 1"','"DESK 6W . NORA 51 . LETTERS 1"')
r(K,'''    Centre((rL + rR) DIV 2, yy + 690, "PION AND CLAUDE . JAHBALON . 2026", 2, muted);
    OllGL6.Rect2D(0, H - 80, W, 160, dark);
    OllGL6.Round2D(W DIV 2 - 70, H - 62, 140, 44, 22, surface2); Centre(W DIV 2, H - 46, "HOME", 2, text);''','''    Centre((rL + rR) DIV 2, yy + 690, "PION AND CLAUDE . JAHBALON . 2026", 2, muted);
    Bottom;''')
# header, bottom, toast
r(K,'''  PROCEDURE Header*(t, r: ARRAY OF CHAR);   (* status bar, a big title, a note on the right *)
  BEGIN
''','''  PROCEDURE Header*(t, r: ARRAY OF CHAR);   (* status bar, a big title, a note on the right *)
    VAR was: INTEGER;
  BEGIN
    was := OllGL6.Shifted(); OllGL6.Shift(0);
    IF Wide() THEN
      OllGL6.Rect2D(0, 0, W, BAR + 60, bg); Status; OllGL6.Write2D(28, 34, t, 26, text); End(W - 28, 58, r, 12, muted)
    ELSE
''')
r(K,'OllGL6.Text2D(24, BAR + 14, t, 4, text); Right(W - 24, BAR + 24, r, 2, muted)\n  END Header;','OllGL6.Text2D(24, BAR + 14, t, 4, text); Right(W - 24, BAR + 24, r, 2, muted)\n    END;\n    OllGL6.Shift(was)\n  END Header;')
r(K,'''  BEGIN
    OllGL6.Rect2D(0, H - 80, W, 160, dark);
    OllGL6.Round2D(W DIV 2 - 70, H - 62, 140, 44, 22, surface2); Centre(W DIV 2, H - 46, "HOME", 2, text)
  END Bottom;''','''  BEGIN
    IF Wide() THEN Tasks
    ELSE
      OllGL6.Rect2D(0, H - 80, W, 160, dark);
      OllGL6.Round2D(W DIV 2 - 70, H - 62, 140, 44, 22, surface2); Centre(W DIV 2, H - 46, "HOME", 2, text)
    END
  END Bottom;''')
r(K,'''  BEGIN
    IF tMsg > 0 THEN DEC(tMsg); OllGL6.Round2D(40, y, W - 80, 44, 22, surface2); Centre(W DIV 2, y + 16, msg, 2, gold) END
  END Toast;''','''    VAR was, w: INTEGER;
  BEGIN
    IF tMsg > 0 THEN
      was := OllGL6.Shifted(); OllGL6.Shift(0); DEC(tMsg); w := W - 80; IF Wide() THEN w := Len(msg) * 12 + 60 END;
      OllGL6.Round2D((W - w) DIV 2, y, w, 44, 22, surface2); Centre(W DIV 2, y + 16, msg, 2, gold); OllGL6.Shift(was)
    END
  END Toast;''')
# Tasks and Header are used before they are declared: the ones who use them come after
s=open(D+K).read()
a=s.index('  (* ---------- for the tools: the same top and bottom on every screen ---------- *)'); b=s.index('  PROCEDURE Width*(): INTEGER;'); t=s[a:b]; s=s[:a]+s[b:]
i=s.index('  (* ---------- the drawer ---------- *)'); s=s[:i]+t+s[i:]; open(D+K,'w').write(s)
r(K,'  fDock := -1; fItem := -1;','  here := -1; over := -1; bell := TRUE;\n  fDock := -1; fItem := -1;')
