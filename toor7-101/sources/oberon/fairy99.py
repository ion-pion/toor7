# fairy99.py DIR: the main program, the start, and the fairies one by one, on a wide screen (after desk99.py)
import sys,re
D=sys.argv[1]+'/'
def r(f,a,b,n=1):
    s=open(D+f).read(); assert s.count(a)==n,(f,a[:90],s.count(a)); open(D+f,'w').write(s.replace(a,b))
# ---------------------------------------------------------------- Desk6: the name of the system; the hints of the keys
K='Desk6.Mod'
r(K,'  PROCEDURE Header*(t, r: ARRAY OF CHAR);','''  PROCEDURE Logo*(x, y, w: INTEGER);   (* Pixipogo, with pi in gold *)
  BEGIN OllGL6.Bold(TRUE); OllGL6.Raw2D(x, y, "Pi", w, gold); OllGL6.Raw2D(x + 2 * w, y, "xipogo", w, text); OllGL6.Bold(FALSE)
  END Logo;

  PROCEDURE Hints*(a, b: ARRAY OF CHAR);   (* what the keys do, small, at both ends of the row of fairies, if there is room *)
    VAR room: INTEGER;
  BEGIN
    room := TaskX(0) - 40;
    IF Wide() THEN IF Len(a) * 8 <= room THEN Mid(20 + room DIV 2, H - 44, a, 8, muted) END; IF Len(b) * 8 <= room THEN Mid(W - 20 - room DIV 2, H - 44, b, 8, muted) END
    ELSE IF Len(a) * 12 < W DIV 2 - 100 THEN OllGL6.Text2D(24, H - 46, a, 2, muted) END; IF Len(b) * 12 < W DIV 2 - 100 THEN Right(W - 24, H - 46, b, 2, muted) END
    END
  END Hints;

  PROCEDURE Header*(t, r: ARRAY OF CHAR);''')
# ---------------------------------------------------------------- Synth9: a softer note
S='Synth9.Mod'
s=open(D+S).read(); m=re.search(r'vF: ARRAY (\w+) OF REAL|vEnv[^:]*: ARRAY (\w+) OF REAL',s); assert m,'vEnv'
r(S,'  PROCEDURE Note*(x, y, z, ms: INTEGER);','''  PROCEDURE NoteSoft*(x, y, z, ms, part: INTEGER);   (* Toor7-99: Note at part hundredths of its loudness *)
  BEGIN level := FLT(part) / 100.0; Note(x, y, z, ms); level := 1.0
  END NoteSoft;
''' if False else '  PROCEDURE Note*(x, y, z, ms: INTEGER);')
r(S,'    shOff := written + Es(ms)\n  END Note;\n','''    shOff := written + Es(ms)
  END Note;

  PROCEDURE NoteSoft*(x, y, z, ms, part: INTEGER);   (* Toor7-99: Note at part hundredths of its loudness *)
  BEGIN level := FLT(part) / 100.0; Note(x, y, z, ms); level := 1.0
  END NoteSoft;
''')
r(S,'    vEnv[k] := 0.0; vZ1[k] := 0.0; vZ2[k] := 0.0;\n    FOR i','    vEnv[k] := 0.0; vZ1[k] := 0.0; vZ2[k] := 0.0; vLev[k] := level;\n    FOR i')
r(S,'s := s + y * vEnv[v] * nGain\n','s := s + y * vEnv[v] * nGain * vLev[v]\n')
s=open(D+S).read(); m=re.search(r'\n    (\w+, )*vEnv(, \w+)*: ARRAY (\w+) OF REAL;',s) or re.search(r'vEnv[^;]*;',s); print(m.group(0).strip()[:120])
i=s.index('  TYPE Source* ='); j=s.index('  VAR ',i); s=s[:j]+'  VAR level: REAL; vLev: ARRAY NV OF REAL;   (* Toor7-99: how loud a voice is, 1.0 = as before *)\n    '+s[j+6:]; open(D+S,'w').write(s)
r(S,'BEGIN\n  started := FALSE; withSound := FALSE;','BEGIN\n  level := 1.0;\n  started := FALSE; withSound := FALSE;')
# ---------------------------------------------------------------- Boot5
B='Boot5.Mod'
r(B,'MODULE Boot5;  (*','''MODULE Boot5;  (* Toor7-99 (24 Dec 2026): the notes of the start at an eighth of their loudness (Pion: "make the sound at the start smaller"), and none
     when the switch in TITANIA is off. On a wide screen the log and the name at the left, the cube at the right.
  ''')
r(B,'  BEGIN Synth9.Note(x, y, z, ms)\n','  BEGIN IF Desk6.Bell() THEN Synth9.NoteSoft(x, y, z, ms, 12) END\n')
r(B,'"PIXIPOGO 30 . BUILD Z7"','"PIXIPOGO 52 . BUILD Z7"'); r(B,'"PIXIPOGO 30 . CUBICUM N"','"PIXIPOGO 52 . CUBICUM N"')
r(B,'      OllGL6.Text2D(W DIV 2 - 144, 190, "PI", 6, Desk6.Accent()); OllGL6.Text2D(W DIV 2 - 144 + 72, 190, "XIPOGO", 6, Desk6.text);\n      Desk6.Centre','      IF Desk6.Wide() THEN Desk6.Logo(lx, H DIV 6, 62)\n      ELSE\n      Desk6.Logo(W DIV 2 - 144, 190, 36);\n      Desk6.Centre')
r(B,'"PIXIPOGO 52 . CUBICUM N", 2, Desk6.muted)\n    END;','"PIXIPOGO 52 . CUBICUM N", 2, Desk6.muted)\n      END\n    END;')
r(B,'cx := W DIV 2; cy := H DIV 2 - 40;','cx := W DIV 2; cy := H DIV 2 - 40; lx := 24; ly := H - 330; lw := W - 48; IF Desk6.Wide() THEN cx := W * 7 DIV 10; cy := H DIV 2 - 20; lx := W DIV 18; ly := H DIV 2 - 70; lw := W DIV 3 END;')
r(B,'cx, cy, nn: INTEGER;','cx, cy, nn, lx, ly, lw: INTEGER;')
r(B,'OllGL6.Text2D(24, H - 330 + k * 26, s, 2, Desk6.Accent()) ELSE OllGL6.Text2D(24, H - 330 + k * 26, s, 2, Desk6.muted)','OllGL6.Text2D(lx, ly + k * 26, s, 2, Desk6.Accent()) ELSE OllGL6.Text2D(lx, ly + k * 26, s, 2, Desk6.muted)')
r(B,'''    w := (W - 48) * t DIV END0; IF w > W - 48 THEN w := W - 48 END;
    OllGL6.Round2D(24, H - 98, W - 48, 10, 5, Desk6.surface); IF w > 10 THEN OllGL6.Round2D(24, H - 98, w, 10, 5, Desk6.Accent()) END;''','''    w := lw * t DIV END0; IF w > lw THEN w := lw END; r := H - 98; IF Desk6.Wide() THEN r := ly + 232 END;
    OllGL6.Round2D(lx, r, lw, 10, 5, Desk6.surface); IF w > 10 THEN OllGL6.Round2D(lx, r, w, 10, 5, Desk6.Accent()) END;''')
r(B,'    Desk6.Centre(W DIV 2, H - 60, "TAP TO SKIP", 1, Desk6.edge);','    IF Desk6.Wide() THEN OllGL6.Text2D(lx, ly + 262, "A CLICK SKIPS IT", 2, Desk6.edge) ELSE Desk6.Centre(W DIV 2, H - 60, "TAP TO SKIP", 1, Desk6.edge) END;')
r(B,'    OllGL6.Light(0.5);\n','    OllGL6.Light(0.5); IF Desk6.Wide() THEN d := H * 8 DIV 10; OllGL6.Camera(18.6 * Math.cos(ang), 7.0, 18.6 * Math.sin(ang), 0.0, 0.0, 0.0, 38.0); OllGL6.View(cx - d DIV 2, cy - d DIV 2, d, d) END;\n')
r(B,'x := W DIV 2 - 160 + k * 80;','x := W DIV 2 - 160 + k * 80; y := 110; IF Desk6.Wide() THEN x := lx + 20 + k * 80; y := ly - 66 END;')
r(B,'    VAR k, d, x, beat: INTEGER; s: ARRAY 4 OF CHAR;','    VAR k, d, x, y, beat: INTEGER; s: ARRAY 4 OF CHAR;')
r(B,'OllGL6.Circle2D(x, 110, 20, Desk6.Accent())','OllGL6.Circle2D(x, y, 20, Desk6.Accent())'); r(B,'OllGL6.Ring2D(x, 110, 20, 2, Desk6.edge)','OllGL6.Ring2D(x, y, 20, 2, Desk6.edge)')
r(B,'Desk6.Centre(x, 140, s, 1, Desk6.muted)','OllGL6.Write2D(x - 9, y - 6, s, 9, Desk6.text)')
r(B,'cx := 0; cy := 0; nn := 0\n','cx := 0; cy := 0; nn := 0; lx := 0; ly := 0; lw := 1\n')
# ---------------------------------------------------------------- the main program
C='CubN58.Mod'
r(C,'rr * Math.sin(angle), 0.0, -0.6, 0.0, 50.0);\n    OllGL6.Light(0.5);\n','''rr * Math.sin(angle), 0.0, -0.6, 0.0, 50.0);
    OllGL6.Light(0.5);
    IF Desk6.Wide() THEN rr := 20.0 * Math.cos(tilt); OllGL6.Camera(rr * Math.cos(angle), 20.0 * Math.sin(tilt), rr * Math.sin(angle), 0.0, 0.0, 0.0, 36.0); l := H - 176; IF l > W DIV 2 THEN l := W DIV 2 END; OllGL6.View(W - W DIV 24 - l, 10, l, l) END;
''')
s=open(D+C).read(); a=s.index('    cy := H - 268; Desk6.Card(cy, 88);'); b=s.index('    OllGL6.Show; Motor2.Shown;',a); old=s[a:b]
new='''    IF Desk6.Wide() THEN HomeCard ELSE
'''+old.replace('OllGL6.Text2D(44, cy + 16, "PI", 2, Desk6.Accent()); OllGL6.Text2D(44 + 24, cy + 16, "XIPOGO", 2, Desk6.text);','Desk6.Logo(44, cy + 16, 12);').rstrip()+'\n    END;\n'
s=s[:a]+new+s[b:]
i=s.index('  PROCEDURE Home;   (* the desktop:')
s=s[:i]+'''  PROCEDURE HomeCard;   (* a wide screen: what goes on, under the clock *)
    VAR x, y, k, l: INTEGER; s, tm: ARRAY 64 OF CHAR;
  BEGIN
    x := W DIV 18; k := W DIV 16; IF k > H DIV 8 THEN k := H DIV 8 END; y := H DIV 6 + k * 9 DIV 8 + 86; l := W * 36 DIV 100;
    OllGL6.Round2D(x, y, l, 132, 22, Desk6.surface); Desk6.Logo(x + 24, y + 20, 15);
    IF Desk6.ShowFps() THEN OllGL6.Number2D(x + l - 84, y + 22, Motor2.Fps(), 2, grey); OllGL6.Text2D(x + l - 54, y + 22, "FPS", 2, grey) END;
    k := Synth9.Place();
    IF k > 0 THEN OllGL6.Text2D(x + 24, y + 58, "PLAYING SLOT", 2, green); OllGL6.Number2D(x + 24 + 13 * 12, y + 58, k, 2, green)
    ELSIF Synth9.Playing() THEN OllGL6.Text2D(x + 24, y + 58, "THE SYNTH PLAYS", 2, green)
    ELSIF Fairies6.Playing(s) OR Fairies5.PhPlaying(s) THEN IF (l - 48) DIV 12 < LEN(s) THEN s[(l - 48) DIV 12] := 0X END; OllGL6.Text2D(x + 24, y + 58, s, 2, green)
    ELSIF Fairies5.MoRunning() THEN Fairies5.MoLeft(tm); OllGL6.Text2D(x + 24, y + 58, "TIMER", 2, green); OllGL6.Text2D(x + 24 + 6 * 12, y + 58, tm, 2, green)
    ELSE OllGL6.Number2D(x + 24, y + 58, Fs2.Count(), 2, white); OllGL6.Text2D(x + 24 + 4 * 12, y + 58, "FILES IN THE CUBE", 2, grey)
    END;
    OllGL6.Text2D(x + 24, y + 94, "TOR7", 2, grey);
    FOR k := 0 TO 6 DO   (* the 7 turns of the spiral: gold = a program runs there *)
      IF Sal4.StateOf(k) # Sal4.Free THEN OllGL6.Round2D(x + 88 + k * 28, y + 92, 20, 20, 5, Desk6.Accent()) ELSE OllGL6.Round2D(x + 88 + k * 28, y + 92, 20, 20, 5, Desk6.edge) END
    END
  END HomeCard;

'''+s[i:]
# which screen is open; the row of fairies at the bottom
i=s.index('  PROCEDURE Open(scene: INTEGER);')
s=s[:i]+'''  PROCEDURE Of(s: INTEGER): INTEGER;   (* the action that opens scene s, for the mark in the row of fairies *)
    VAR a: INTEGER;
  BEGIN
    IF s = HOME THEN a := -1 ELSIF s <= SHELL THEN a := s ELSIF s = APPS THEN a := 4 ELSIF s = FILES THEN a := 6 ELSIF s = SETTINGS THEN a := 7
    ELSIF s = BROWSER THEN a := 21 ELSIF s = HUNT THEN a := 22 ELSIF s >= TASKS THEN a := s + 2 ELSE a := 0 END
    RETURN a
  END Of;

'''+s[i:]
i=s.index('  PROCEDURE HomeCard;')
s=s[:i]+'''  PROCEDURE Go(r: INTEGER);   (* what a screen answered: -1 from its bottom is the row of fairies, on a wide screen *)
  BEGIN
    IF (r = -1) & Desk6.Wide() & (Motor2.Y() >= H - Desk6.TASK) THEN r := Desk6.TaskAt(Motor2.X(), Motor2.Y()) END;
    IF r # 0 THEN Act(r) END
  END Go;

  PROCEDURE Sheet(cur: INTEGER): INTEGER;   (* how wide a fairy is; on a wide screen she stands in the middle *)
    VAR w: INTEGER;
  BEGIN
    w := W; IF Desk6.Wide() THEN IF cur = CALC THEN w := 560 ELSIF cur = CLOCK THEN w := 640 ELSIF (cur = NOTES) OR (cur = RECORDER) OR (cur = VIDEO) THEN w := 900 END END
    RETURN w
  END Sheet;

'''+s[i:]
s=s.replace('    now := scene; IF scene # BOOKS','    now := scene; Desk6.Here(Of(scene)); IF scene # BOOKS',1)
open(D+C,'w').write(s)
r(C,'IF (r # 0) & (r # 10) THEN Act(r)\n','IF (r # 0) & (r # 10) THEN Go(r)\n')
r(C,'IF r = 3 THEN Open(SHELL) ELSIF r # 0 THEN Act(r) END','IF r = 3 THEN Open(SHELL) ELSIF r # 0 THEN Go(r) END')
r(C,'Desk6.Settings(Motor2.Down(), Motor2.X(), Motor2.Y()); Motor2.Shown;\n      IF r # 0 THEN Act(r) END','Desk6.Settings(Motor2.Down(), Motor2.X(), Motor2.Y()); Motor2.Shown;\n      Go(r)')
s=open(D+C).read(); a=s.index('  PROCEDURE Tool(cur: INTEGER);'); b=s.index('  END Tool;',a); t=s[a:b]
t=t.replace('    VAR r: INTEGER;\n  BEGIN\n    r := 0;','    VAR r, x: INTEGER;\n  BEGIN\n    r := 0; x := (W - Sheet(cur)) DIV 2; IF (cur = NOTES) & Quince1.Editing() THEN x := 0 END; OllGL6.Shift(x); x := Motor2.X() - x;')
t=t.replace('Motor2.X(), Motor2.Y())','x, Motor2.Y())').replace('    Motor2.Shown;\n    IF r # 0 THEN Act(r) END\n','    OllGL6.Shift(0); Motor2.Shown; Go(r)\n'); assert 'Go(r)' in t
s=s[:a]+t+s[b:]; open(D+C,'w').write(s)
for x,c in (('Fairies5.MsStart','CALC'),('Fairies5.MoStart','CLOCK'),('Juno1.Start','VIDEO'),('Quince1.Start','NOTES'),('Ceres1.Start','RECORDER')): r(C,x+'(W, H)',x+'(Sheet('+c+'), H)')
# ---------------------------------------------------------------- PUCK, MUSTARDSEED, ROBIN
F='Fairies5.Mod'
s=open(D+F).read()
s=s.replace('PkTOP = 112; PkLT = 446; PkRH = 62;','PkTOP = 112; PkRH = 62;').replace('PkLT','PkLt')
s=s.replace('PkW DIV 2 + FLOOR(','PkCx + FLOOR(').replace('PkTOP + 160 + FLOOR(','PkCy + FLOOR(').replace('PkW DIV 2, PkTOP + 160, 8','PkCx, PkCy, 8')
s=s.replace('r := 34.0 + FLT(k) * 21.0;','r := (34.0 + FLT(k) * 21.0) * PkBig;').replace('r := 34.0 + FLT(j) * 6.0 * 21.0 / 140.0;','r := (34.0 + FLT(j) * 6.0 * 21.0 / 140.0) * PkBig;')
a=s.index('  PROCEDURE PkFrame*'); b=s.index('  END PkFrame;'); t=s[a:b]
t=t.replace('Pkx0 := x; Pky0 := y','Pkx0 := x - PkX; Pky0 := y').replace('ABS(x - Pkx0)','ABS(x - PkX - Pkx0)').replace('    PkSpiral(now);\n','    PkSpiral(now); OllGL6.Shift(PkX);\n').replace('    s[0] := 0X; PkAddN(s, n); PkAdd(s, " OF 7 RUNNING");','    OllGL6.Shift(0); s[0] := 0X; PkAddN(s, n); PkAdd(s, " OF 7 RUNNING");')
t=t.replace('OllGL6.Text2D(PkW - 380, yy + 34, s, 1, Desk6.muted);','OllGL6.Write2D(PkW - 380, yy + 34, s, 9, Desk6.muted);')
assert t.count('Shift')==2 and t.count('PkX')==3; s=s[:a]+t+s[b:]
s=s.replace('  BEGIN PkW := w; PkH := h; PktSpeed','''  BEGIN
    PkW := w; PkH := h; PkX := 0; PkLt := 446; PkCx := w DIV 2; PkCy := PkTOP + 160; PkBig := 1.0;
    IF w >= 1000 THEN PkW := w * 48 DIV 100; PkX := w - PkW - 20; PkLt := 116; PkCx := PkX DIV 2; PkCy := h DIV 2 + 10; PkBig := FLT(PkX) / 440.0 END;
    PktSpeed''')
i=s.index('    PkW',s.index('  VAR')); m=re.search(r'\bPkW\b',s[s.index('  VAR'):]); j=s.index('  VAR')+m.start(); s=s[:j]+'PkX, PkLt, PkCx, PkCy, '+s[j:]
j=s.index('  VAR'); s=s[:j]+'  VAR PkBig: REAL; RbL2, RbX, RbRow, RbCol: INTEGER;   (* Toor7-99: a wide screen *)\n    '+s[j+6:]
s=s.replace('MskTop := 400; MskH','IF h > 900 THEN MskTop := 400 ELSE MskTop := 330 END; MskH',1)
s=s.replace('  BEGIN RbW := w; RbH := h\n','''  BEGIN
    RbW := w; RbH := h; RbL2 := 12; RbX := 24; RbCol := w; RbRow := 0;
    IF w >= 1000 THEN   (* two columns, as in a paper; RbRow = the rows of one *)
      IF w < 1180 THEN RbL2 := 10 END; RbCol := 43 * RbL2 + w DIV 16; RbX := (w - RbCol - 43 * RbL2) DIV 2; RbRow := (h - 84 - RbTOP) DIV RbLH
    END
''')
a=s.index('  PROCEDURE RbFrame*'); b=s.index('  END RbFrame;'); t=s[a:b]
t=t.replace('lim := RbH - 90 - RbTOP - Rbn * RbLH;','lim := RbH - 90 - RbTOP - Rbn * RbLH; IF RbRow > 0 THEN lim := (2 * RbRow - Rbn) * RbLH END;')
t=t.replace('i := (Rby0 - RbTOP - Rbscroll) DIV RbLH;','i := (Rby0 - RbTOP - Rbscroll) DIV RbLH; IF (RbRow > 0) & (Rbx0 >= RbX + RbCol) THEN i := i + RbRow END;')
t=t.replace('      yy := RbTOP + Rbscroll + i * RbLH;\n','      yy := RbTOP + Rbscroll + i * RbLH; xx := RbX; IF (RbRow > 0) & (yy >= RbTOP + RbRow * RbLH) THEN yy := yy - RbRow * RbLH; xx := RbX + RbCol END;\n')
t=t.replace('IF (yy > 60) & (yy < RbH - 80) THEN','IF (yy > 60) & (yy < RbH - 80) & ((RbRow = 0) OR (yy >= RbTOP - 4) & (yy < RbTOP + RbRow * RbLH)) THEN')
t=t.replace('IF k = 3 THEN Desk6.Centre(RbW DIV 2, yy, Rbtxt[i], 2, c) ELSE OllGL6.Text2D(24, yy, Rbtxt[i], 2, c) END','OllGL6.Bold(k = 1); IF (k = 3) & (RbRow = 0) THEN Desk6.Centre(RbW DIV 2, yy, Rbtxt[i], 2, c) ELSE OllGL6.Write2D(xx, yy, Rbtxt[i], RbL2, c) END; OllGL6.Bold(FALSE)')
t=t.replace('VAR r, i, yy, lim, c, k: INTEGER;','VAR r, i, xx, yy, lim, c, k: INTEGER;').replace('Rbscroll < lim THEN Rbscroll := lim END;','Rbscroll < lim THEN Rbscroll := lim END; IF (RbRow > 0) & ~Rbdown THEN Rbscroll := -((-Rbscroll + RbLH DIV 2) DIV RbLH * RbLH) END;   (* whole rows *)').replace('"HELP . DRAG TO READ"','"HELP . DRAG OR THE ARROWS"')
assert t.count('RbRow')>=7 and 'xx := RbX + RbCol' in t and 'RbL2' in t; s=s[:a]+t+s[b:]
s=s.replace('''    RbT("COURT (APPS). THE CARD SAYS WHAT RUNS.");
''','''    RbT("COURT (APPS). THE CARD SAYS WHAT RUNS.");
    RbT("ON A WIDE SCREEN A ROW OF FAIRIES STAYS");
    RbT("AT THE BOTTOM: ONE CLICK FROM ANYWHERE.");
    RbT("TITANIA HAS THE SWITCH FOR THE SOUND AT");
    RbT("THE START.");
''')
open(D+F,'w').write(s)
# ---------------------------------------------------------------- COBWEB
O='Files14.Mod'
r(O,'    OllGL6.Rect2D(0, BAR, W, 50, Desk6.bg);\n    Desk6.Status;\n    OllGL6.Text2D(24, BAR + 14, "COBWEB", 4, Desk6.text);','    IF Desk6.Wide() THEN Desk6.Header("COBWEB", "") ELSE OllGL6.Rect2D(0, BAR, W, 50, Desk6.bg); Desk6.Status; OllGL6.Text2D(24, BAR + 14, "COBWEB", 4, Desk6.text) END;')
r(O,'IF finding THEN Keyboard END;\n    OllGL6.Round2D(W DIV 2 - 70, H - 62, 140, 44, 22, Desk6.surface2); Desk6.Centre(W DIV 2, H - 46, "HOME", 2, Desk6.text);','IF finding & ~Desk6.Wide() THEN Keyboard END;\n    IF Desk6.Wide() THEN Desk6.Bottom ELSE OllGL6.Round2D(W DIV 2 - 70, H - 62, 140, 44, 22, Desk6.surface2); Desk6.Centre(W DIV 2, H - 46, "HOME", 2, Desk6.text) END;')
r(O,'IF finding THEN lBot := kTop - 10 ELSE lBot := aY - 12 END;','IF finding & ~Desk6.Wide() THEN lBot := kTop - 10 ELSE lBot := aY - 12 END;')
r(O,'ELSIF finding & (y0 >= kTop) THEN','ELSIF finding & (y0 >= kTop) & ~Desk6.Wide() THEN')
r(O,'ELSIF y0 >= H - 76 THEN r := -1','ELSIF Desk6.IsHome(y0) THEN r := -1')
# ---------------------------------------------------------------- the three fairies with files
r('Fairies6.Mod','BEGIN Desk6.Bottom; OllGL6.Text2D(24, H - 46, a, 2, Desk6.muted); Desk6.Right(W - 24, H - 46, b, 2, Desk6.muted)','BEGIN Desk6.Bottom; Desk6.Hints(a, b)')
# the cubes of COBWEB and PHILOMEL in a window of their own (soft edges)
O='Files14.Mod'; t=open(D+O).read(); i=t.index('      OllGL6.Camera(24.0 * Math.cos(angle) - '); j=t.index('    ELSE OllGL6.Camera(r * Math.cos(angle), 13.0',i)
open(D+O,'w').write(t[:i]+'      OllGL6.Camera(19.0 * Math.cos(angle), 7.0, 19.0 * Math.sin(angle), 0.0, 0.0, 0.0, 38.0); OllGL6.View(LW, lTop, W - LW, aY - 12 - lTop)\n'+t[j:])
O='Fairies6.Mod'
r(O,'OllGL6.Camera(ex + rx * cx, ey + cy, ez + rz * cx, rx * cx, cy, rz * cx, 50.0);','IF Desk6.Wide() THEN OllGL6.Camera(ex, ey, ez, 0.0, 0.0, 0.0, 42.0); OllGL6.View(LW + 10, TOP - 14, W - LW - 20, H - 270 - TOP) ELSE OllGL6.Camera(ex + rx * cx, ey + cy, ez + rz * cx, rx * cx, cy, rz * cx, 50.0) END;')
r(O,'ELSE OllGL6.Cube(FLT(x - 3), FLT(y - 3), FLT(z - 3), 0.16,','ELSE OllGL6.Cube(FLT(x - 3), FLT(y - 3), FLT(z - 3), 0.28,'); r(O,'0.18 + 0.5 * g','0.30 + 0.5 * g'); r(O,'0.0, 0.0, 0.0, 42.0)','0.0, 0.0, 0.0, 34.0)')
r(O,'"VOLUME", 1, Desk6.muted)','"VOLUME", 1 + ORD(Desk6.Wide()), Desk6.muted)') if False else None
O='Files14.Mod'
r(O,'Addr(found[i], s); OllGL6.Text2D(84, yy + 40, s, 1, Desk6.muted);','Addr(found[i], s); IF Desk6.Wide() THEN OllGL6.Write2D(84, yy + 38, s, 9, Desk6.muted) ELSE OllGL6.Text2D(84, yy + 40, s, 1, Desk6.muted) END;')
r(O,'" FILES . TAP ONE: ITS CELL LIGHTS UP"','" FILES . CHOOSE ONE: ITS CELL LIGHTS UP"')
# ---------------------------------------------------------------- HERNE: the forest at the left, all the rest beside it, the row of fairies
h='Herne1.Mod'; s=open(D+h).read()
def q(a,b,n=1):
    global s; assert s.count(a)==n,(h,a[:90],s.count(a)); s=s.replace(a,b)
q('    keyT, kx, ky: INTEGER;\n','    keyT, kx, ky: INTEGER; bX, bY, bW, tX, tY, aX, aY: INTEGER;   (* where the buttons, the time and the acorns are *)\n')
q('    ox := (W - N * c) DIV 2; oy := 100;\n','''    ox := (W - N * c) DIV 2; oy := 100; bX := 20; bY := oy + N * c + 16; bW := (W - 64) DIV 3; tX := 20; tY := 62; aX := W DIV 2 - 20; aY := 62;
    IF W >= 1000 THEN   (* Toor7-99 *)
      c := (H - Desk6.TASK - 36) DIV N; IF c > (W - 480) DIV N THEN c := (W - 480) DIV N END;
      ox := (W - N * c - 470) DIV 2; oy := (H - Desk6.TASK - N * c) DIV 2; bX := ox + N * c + 40; bW := 134; tX := bX; tY := oy + 110; aX := bX; aY := oy + 150; bY := oy + 200
    END;
''')
q('    OllGL6.Text2D(20, 18, "HERNE", 3, gold); OllGL6.Text2D(20 + 6 * 18 + 12, 26, "THE BOAR HUNT", 1, muted);\n    OllGL6.Round2D(W - 58, 6, 52, 40, 12, panel); OllGL6.Text2D(W - 38, 18, "X", 2, red);','''    IF W >= 1000 THEN OllGL6.Write2D(bX, oy + 12, "HERNE", 26, gold); OllGL6.Text2D(bX, oy + 62, "THE BOAR HUNT", 2, muted)
    ELSE
      OllGL6.Text2D(20, 18, "HERNE", 3, gold); OllGL6.Text2D(20 + 6 * 18 + 12, 26, "THE BOAR HUNT", 1, muted);
      OllGL6.Round2D(W - 58, 6, 52, 40, 12, panel); OllGL6.Text2D(W - 38, 18, "X", 2, red)
    END;''')
q('OllGL6.Text2D(20, 62, "TIME", 2, muted); OllGL6.Number2D(20 + 5 * 12, 62,','OllGL6.Text2D(tX, tY, "TIME", 2, muted); OllGL6.Number2D(tX + 5 * 12, tY,')
q('OllGL6.Text2D(W DIV 2 - 20, 62, "ACORNS"','OllGL6.Text2D(aX, aY, "ACORNS"'); q('OllGL6.Circle2D(W DIV 2 + 70 + i * 22, 69, 8, cx)','OllGL6.Circle2D(aX + 90 + i * 22, aY + 7, 8, cx)')
for a,b in (('- 40, 62','aX'),('+ 14, 62','aX + 54'),('+ 60, 62','aX + 100'),('+ 128, 62','aX + 168'),('+ 174, 62','aX + 214'),('+ 230, 62','aX + 270')): q('W DIV 2 '+a,b+', aY')
q('    y := oy + N * c + 16; bw := (W - 40 - 24) DIV 3;\n    Button(20, y, bw, "NEW", FALSE); Button(32 + bw, y, bw, "MAP", showMap); Button(44 + 2 * bw, y, bw, "WATCH", watch);\n    y := y + 68;\n    IF y + 90 < H THEN','''    y := bY; bw := bW;
    Button(bX, y, bw, "NEW", FALSE); Button(bX + 12 + bw, y, bw, "MAP", showMap); Button(bX + 24 + 2 * bw, y, bw, "WATCH", watch);
    y := y + 68;
    IF W >= 1000 THEN
      y := y + 14; OllGL6.Circle2D(bX + 8, y + 7, 7, orange); OllGL6.Write2D(bX + 26, y, "7 SHORT BELLS . THE DOG", 10, text); OllGL6.Write2D(bX + 26, y + 22, "follows the tracks", 10, text);
      OllGL6.Circle2D(bX + 8, y + 59, 7, blue); OllGL6.Write2D(bX + 26, y + 52, "7 LONG BELLS . THE MAMMOTH", 10, text); OllGL6.Write2D(bX + 26, y + 74, "hears from far", 10, text);
      OllGL6.Write2D(bX, y + 118, "THE ARROWS OR THE MOUSE RUN.", 10, muted); OllGL6.Write2D(bX, y + 142, "STILL IN A BUSH, NOBODY HEARS YOU.", 10, muted);
      OllGL6.Write2D(bX, y + 166, "THE WATER WASHES THE TRACKS.", 10, muted); OllGL6.Write2D(bX, y + 190, "EAT THE 7 ACORNS, THEN RUN TO THE DEN.", 10, muted);
      OllGL6.Write2D(bX, y + 226, "ENTER A NEW HUNT . M MAP . W WATCH", 10, muted); Desk6.Bottom
    ELSIF y + 90 < H THEN''')
q('yb := oy + N * c + 16; bw := (W - 40 - 24) DIV 3;\n    IF pressed & In(x, y, W - 64, 0, 64, 52) THEN r := -1','yb := bY; bw := bW;\n    IF pressed & (W < 1000) & In(x, y, W - 64, 0, 64, 52) OR pressed & (W >= 1000) & (y >= H - Desk6.TASK) THEN r := -1')
q('In(x, y, 20, yb, bw, 48)','In(x, y, bX, yb, bw, 48)'); q('In(x, y, 32 + bw, yb, bw, 48)','In(x, y, bX + 12 + bw, yb, bw, 48)'); q('In(x, y, 44 + 2 * bw, yb, bw, 48)','In(x, y, bX + 24 + 2 * bw, yb, bw, 48)')
i=s.index('  IMPORT'); j=s.index(';',i)
if 'Desk6' not in s[i:j]: s=s[:j]+', Desk6'+s[j:]
open(D+h,'w').write(s)
L=open(D+'link.txt').read().split(); assert L.index('Desk6')<L.index('Herne1'),'order'
# ---------------------------------------------------------------- ECHO: a sheet in the middle
s=open(D+S).read(); h=S
q('  PROCEDURE Rect(x, y, l, h, c: INTEGER);   (* 9c: never below H - the rows under H carry the sound *)\n  BEGIN','  PROCEDURE Rect(x, y, l, h, c: INTEGER);   (* 9c: never below H - the rows under H carry the sound *)\n  BEGIN x := x + aside;')
q('THEN Graphics1.Text(x, y, t, m, c) END','THEN Graphics1.Text(x + aside, y, t, m, c) END'); q('Graphics1.Text(cx - tn * 3 * m, y, t, m, c)','Graphics1.Text(cx + aside - tn * 3 * m, y, t, m, c)')
q('  VAR level: REAL;','  VAR aside: INTEGER;   (* Toor7-99: the player stands in the middle of a wide screen *)\n    level: REAL;'); q('  level := 1.0;\n  started','  level := 1.0; aside := 0;\n  started')
a=s.index('  PROCEDURE Player*('); b=s.index('  END Player;',a); t=s[a:b]
t=t.replace('VAR n, ry, rh2, d, k, top: INTEGER;','VAR n, ry, rh2, d, k, top, W1: INTEGER;').replace('mx := x; my := y;','W1 := W; IF W >= 1000 THEN W1 := 720 END; mx := x - (W - W1) DIV 2; my := y;')
i=t.index('Rect(0, 0, W, H, bgc);')+len('Rect(0, 0, W, H, bgc);'); u=re.sub(r'\bW\b','W1',t[i:]); t=t[:i]+' aside := (W - W1) DIV 2;'+u
k=t.rindex('    RETURN leave'); 
t=t.replace('Clr; Ad("TOUCH A SLOT: PLAYS IT WITH ITS SOUND.")','Clr; Ad("A SLOT CLICKED PLAYS WITH ITS SOUND. 1 .. 7 TOO.")') if False else t
k=t.rindex('grey)\n    RETURN leave'); t=t[:k]+'grey); aside := 0\n    RETURN leave'+t[k+len('grey)\n    RETURN leave'):]
s=s[:a]+t+s[b:]; open(D+S,'w').write(s)
# ---------------------------------------------------------------- the first letter pressed in the Court goes to its fairy at once
r(K,'    IF (fItem < 0) OR (fItem >= nIt) THEN fItem := 0;','    IF ((fItem < 0) OR (fItem >= nIt)) & ~((k >= ORD("a")) & (k <= ORD("z")) OR (k >= ORD("A")) & (k <= ORD("Z"))) THEN fItem := 0;')
r('Shell13.Mod','Text1.Draw(12, 14, "SHELL", 4, gold);','Text1.Draw(12, 14, "Oberon . shell", 4, gold);')
# ---------------------------------------------------------------- the manual
s=open(D+F).read(); a=s.index('    RbT("THE BAR AT THE TOP: THE TIME, THE HOST,");'); b=s.index('    RbT("");\n    RbT("ON TOOR7 THE KEYS WORK EVERYWHERE:");')
L=["THE CLOCK, WHAT GOES ON, AND THE CUBE:","GOLD CELLS HOLD FILES. DRAG IT TO TURN.","THE ROW OF FAIRIES: A CLICK OPENS ONE,","THE COURT SHOWS THEM ALL. THE ROW STAYS,","SMALL, AT THE BOTTOM OF THE OTHER","SCREENS: ONE CLICK FROM ANYWHERE.","TITANIA HAS THE COLOURS AND THE SWITCHES,","ALSO FOR THE SOUND AT THE START."]
assert all(len(x)<=43 for x in L); s=s[:a]+''.join('    RbT("%s");\n'%x for x in L)+s[b:]
for a,b in (('THE CUBE ABOVE, THE LIST BELOW. TAP A','THE LIST AND THE CUBE. CHOOSE A'),('DELETE   TAP TWICE (SURE?)','DELETE   CLICK TWICE (SURE?)'),('AND THE PROGRAMS IN THE CUBE: A TAP','AND THE PROGRAMS IN THE CUBE: A CLICK'),('PHONE. A TAP OPENS ONE. REFRESH ASKS','PHONE. A CLICK OPENS ONE. REFRESH ASKS')): assert s.count(a)==1,a; s=s.replace(a,b)
open(D+F,'w').write(s)
r('Fairies6.Mod','OllGL6.Text2D(bx + bw * 72 DIV 100, H - 146, "VOLUME", 1, Desk6.muted)','OllGL6.Write2D(bx + bw * 72 DIV 100, H - 147, "VOLUME", 10, Desk6.muted)')
# a small screen (800 x 600): the hints only where they do not run into HOME; the list of COBWEB beside the cube
r('Files14.Mod','IF w > 1000 THEN lTop := 172','IF (w >= 1000) OR (h < 800) THEN lTop := 172')
# ---------------------------------------------------------------- the manual: a line that goes on the sentence of the one before does not begin with a capital
s=open(D+F).read(); h=F
q('      Rbkind[Rbn] := k; IF (k = 1)','      Rbgoes[Rbn] := FALSE;\n      IF (Rbn > 0) & (Rbtxt[Rbn][0] = " ") THEN Rbgoes[Rbn] := TRUE\n      ELSIF (Rbn > 0) & (k = 0) & (Rbkind[Rbn - 1] = 0) THEN i := 0; WHILE Rbtxt[Rbn - 1][i] # 0X DO INC(i) END; Rbgoes[Rbn] := (i > 0) & (Rbtxt[Rbn - 1][i - 1] # ".") & (Rbtxt[Rbn - 1][i - 1] # ":") END;\n      Rbkind[Rbn] := k; IF (k = 1)')
q('RbL2, RbX, RbRow, RbCol: INTEGER;','RbL2, RbX, RbRow, RbCol: INTEGER; Rbgoes: ARRAY RbNL OF BOOLEAN;')
q('OllGL6.Bold(k = 1); IF (k = 3)','OllGL6.Bold(k = 1); Letters1.Carry(Rbgoes[i]); Letters1.Titles(k = 1); IF (k = 3)'); q('OllGL6.Write2D(xx, yy, Rbtxt[i], RbL2, c) END; OllGL6.Bold(FALSE)','OllGL6.Write2D(xx, yy, Rbtxt[i], RbL2, c) END; OllGL6.Bold(FALSE); Letters1.Carry(FALSE); Letters1.Titles(FALSE)')
i=s.index('  IMPORT'); j=s.index(';',i); s=s[:j]+', Letters1'+s[j:]; open(D+F,'w').write(s)
