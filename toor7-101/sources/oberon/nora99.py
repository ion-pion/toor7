# nora99.py DIR: Nora on a wide screen: smooth letters, one row of tools at the top, a column to read, the row of fairies at the bottom; writing an address stays on the page
import sys,re
D=sys.argv[1]+'/'; N='Nora50.Mod'
s=open(D+N).read()
def r(a,b,n=1):
    global s; assert s.count(a)==n,(a[:100],s.count(a)); s=s.replace(a,b)
def proc(name,f):   # f changes the text of one procedure
    global s
    a=s.index('  PROCEDURE '+name); b=s.index('  END '+name.rstrip('*(;')+';',a); s=s[:a]+f(s[a:b])+s[b:]
def sub(t,a,b,n=1): assert t.count(a)==n,(a[:100],t.count(a)); return t.replace(a,b)
i=s.index('*)'); 
r('MODULE Nora50;  (*','''MODULE Nora50;  (* Toor7-99 (24 Dec 2026), Nora 51: smooth letters (Letters1). When the screen is 1000 points wide or more: one row of tools at the top
     (back, start, tabs, the address, the star, A- A+), the page in a column that is good to read, the row of fairies at the bottom,
     and an address or a field is written on the page itself, not on a screen of its own.
  ''')
# ---------------------------------------------------------------- the measures
r('    TOP = 168;     (* where the page starts on the screen *)\n','')
s=re.sub(r'\bTOP\b(?!:)','TP',s) if False else re.sub(r'(?<![A-Za-z"])TOP(?![A-Za-z:"])','TP',s)
r('    W, H: INTEGER;\n','''    W, H: INTEGER;
    wide: BOOLEAN; TP, BT, TL, UP, ML, PW, CX, CW, RX: INTEGER;   (* the page: its top, what is under it, its margin and width; lists: top, how much higher the titles, left, width, right *)
''')
r('  BEGIN W := w; H := h; LoadSize;','''  BEGIN
    W := w; H := h; wide := (w >= 1000) & ~Host5.Hosted();
    IF wide THEN
      TP := 76; BT := Desk6.TASK + 6; TL := 128; UP := 40; PW := w - 80; IF PW > 960 THEN PW := 960 END; ML := (w - PW) DIV 2; CX := ML; CW := PW; RX := ML + PW + 16
    ELSE TP := 168; BT := 84; TL := 168; UP := 0; ML := MX; PW := w - 2 * MX; CX := 16; CW := w - 32; RX := w
    END;
    LoadSize;''')
s=s.replace('H - 84','H - BT').replace('(BT','(BT')
r('mw := W - 2 * MX;','mw := PW;'); r('x := MX; m := ts;','x := ML; m := ts;'); r('wX[i] := MX;','wX[i] := ML;'); r('x + wpx > W - MX','x + wpx > ML + PW'); r('m := mm; x := MX;','m := mm; x := ML;'); r('IF (x > MX) &','IF (x > ML) &'); r('(W - 2 * MX) DIV (6 * ts)','PW DIV (6 * ts)')
# ---------------------------------------------------------------- the letters
a=s.index('  PROCEDURE F(k, a, b: INTEGER);'); b=s.index('  PROCEDURE Say2('); s=s[:a]+'''  PROCEDURE Slot7(k: INTEGER; VAR x, w: INTEGER);   (* the tools: 1 back 2 start 3 tabs 4 the address 5 the star 6 A- 7 A+ *)
  BEGIN
    w := 54; IF k <= 3 THEN x := 20 + (k - 1) * 62 ELSIF k = 4 THEN x := 214; w := W - 214 - 326 ELSE x := W - 310 + (k - 5) * 62 END
  END Slot7;

  PROCEDURE ToolAt(px: INTEGER): INTEGER;
    VAR k, r, x, w: INTEGER;
  BEGIN r := 0; FOR k := 1 TO 7 DO Slot7(k, x, w); IF (px >= x - 4) & (px < x + w + 4) THEN r := k END END
    RETURN r
  END ToolAt;

  PROCEDURE At(k, n: INTEGER): INTEGER;   (* the middle of button k of the n at the bottom *)
    VAR x: INTEGER;
  BEGIN IF wide THEN x := W DIV 2 + (2 * k + 1 - n) * 90 ELSE x := (2 * k + 1) * W DIV (2 * n) END
    RETURN x
  END At;

  PROCEDURE Which(x, n: INTEGER): INTEGER;   (* and which one is at x; -1 = none *)
    VAR k: INTEGER;
  BEGIN IF wide THEN k := x - W DIV 2 + n * 90; IF (k < 0) OR (k >= n * 180) THEN k := -1 ELSE k := k DIV 180 END ELSE k := x * n DIV W END
    RETURN k
  END Which;

  PROCEDURE Uni(k: INTEGER): INTEGER;   (* her letter k (Map) -> Unicode *)
  BEGIN
    IF k >= 128 THEN
      IF k = 128 THEN k := 103H ELSIF k = 129 THEN k := 0E2H ELSIF k = 130 THEN k := 0EEH ELSIF k = 131 THEN k := 219H ELSIF k = 132 THEN k := 21BH
      ELSIF k = 133 THEN k := 102H ELSIF k = 134 THEN k := 0C2H ELSIF k = 135 THEN k := 0CEH ELSIF k = 136 THEN k := 218H ELSIF k = 137 THEN k := 21AH END
    END
    RETURN k
  END Uni;

'''+s[b:]
r('DO Letter(x + i * 6 * m, y, ORD(s[i]) MOD 256, m, c, FALSE); INC(i) END\n  END Say2;','DO OllGL7.Sign2D(x + i * 6 * m, y, Uni(ORD(s[i]) MOD 256), 6 * m, c); INC(i) END\n  END Say2;')
r('DO Letter(x + i * 6 * m, y, ORD(s[i]) MOD 256, m, c, TRUE); INC(i) END\n  END SayPx;','DO Graphics1.Sign(x + i * 6 * m, y, Uni(ORD(s[i]) MOD 256), 6 * m, c); INC(i) END\n  END SayPx;')
s,n=re.subn(r'\n?[^\n;]*\bfA, fB[^;]*;',lambda m:(print('font:',m[0].strip()[:90]),'')[1],s); assert n<=1
r('Http11.SetSolo(TRUE); Font;','Http11.SetSolo(TRUE);')
# ---------------------------------------------------------------- the tools of a wide screen
i=s.index('  PROCEDURE DrawField(')
s=s[:i]+'''  (* ---------- Nora 51: a wide screen ---------- *)

  PROCEDURE Pill(y: INTEGER);   (* the message *)
    VAR w: INTEGER;
  BEGIN w := W - 80; IF wide THEN w := Len(msg) * 12 + 60 END; OllGL6.Round2D((W - w) DIV 2, y, w, 44, 22, panel); Desk6.Centre(W DIV 2, y + 16, msg, 2, Desk6.Accent())
  END Pill;

  PROCEDURE Panel(VAR x, y, w, h: INTEGER);   (* what helps while you write *)
  BEGIN IF ef < 0 THEN Slot7(4, x, w); y := TP - 6; h := 128 ELSE w := 720; x := (W - w) DIV 2; y := H DIV 3 - 70; h := 226 END
  END Panel;

  PROCEDURE Writing(x, y, w: INTEGER);   (* the box with what you write and the place in it *)
    VAR s, v: ARRAY LL OF CHAR; i, st, cols: INTEGER;
  BEGIN
    OllGL6.Round2D(x, y, w, 48, 24, gold); OllGL6.Round2D(x + 2, y + 2, w - 4, 44, 22, barc);
    cols := (w - 60) DIV 12; st := 0; IF ecur > cols - 1 THEN st := ecur - cols + 1 END;
    IF (ef >= 0) & (fKind[ef] = fkPass) THEN Stars(edit, v) ELSE Copy(edit, v) END;
    i := 0; WHILE (v[st + i] # 0X) & (i < cols) DO s[i] := v[st + i]; INC(i) END; s[i] := 0X;
    IF fresh & (i > 0) THEN OllGL6.Round2D(x + 24, y + 9, i * 12 + 4, 30, 6, press) END;
    Say2(x + 26, y + 17, s, 2, ink);
    IF (Clock.Ms() DIV 500) MOD 2 = 0 THEN OllGL6.Rect2D(x + 25 + (ecur - st) * 12, y + 11, 2, 26, gold) END
  END Writing;

  PROCEDURE EditPanel;
    VAR x, y, w, h, k, step: INTEGER; s: ARRAY LL OF CHAR;
  BEGIN
    Panel(x, y, w, h); step := (w - 40) DIV 4; IF step > 150 THEN step := 150 END;
    OllGL6.Round2D(x - 1, y - 1, w + 2, h + 2, 19, Desk6.edge); OllGL6.Round2D(x, y, w, h, 18, Desk6.surface);
    IF ef < 0 THEN
      Short(s, 2); Say2(x + 24, y + 16, "an address, or a few words: a search", 2, muted); Say2(x + 24, y + 42, "w and words: Wikipedia", 2, muted)
    ELSE
      Copy(fLabel[ef], s); Short(s, (w - 48) DIV 12); Say2(x + 24, y + 20, s, 2, ink); Writing(x + 20, y + 50, w - 40);
      IF Writable(fForm[ef]) = 1 THEN Say2(x + 24, y + 118, "Enter sends the form", 2, muted) ELSE Say2(x + 24, y + 118, "Enter keeps it; then the button", 2, muted) END
    END;
    FOR k := 0 TO 3 DO
      IF (k < 3) OR (ef < 0) THEN
        OllGL6.Round2D(x + 20 + k * step, y + h - 54, step - 10, 40, 14, panel);
        IF k = 0 THEN IF pasteT # 0 THEN s := "..." ELSE s := "Paste" END ELSIF k = 1 THEN s := "Copy" ELSIF k = 2 THEN s := "Clear" ELSE s := "Find" END;
        Say2(x + 20 + k * step + (step - 10 - Len(s) * 12) DIV 2, y + h - 41, s, 2, ink)
      END
    END
  END EditPanel;

  PROCEDURE Tools;   (* the row at the top *)
    VAR k, x, w, i, mx, my: INTEGER; s: ARRAY 160 OF CHAR;
  BEGIN
    OllGL6.Rect2D(0, 0, W, TP - 4, Desk6.dark); OllGL6.Rect2D(0, TP - 4, W, 1, Desk6.surface2); Desk6.Status;
    mx := Screen.Read(1); my := Screen.Read(2);
    FOR k := 1 TO 7 DO
      Slot7(k, x, w);
      IF k # 4 THEN
        IF (my < TP - 4) & (mx >= x) & (mx < x + w) THEN OllGL6.Round2D(x, 12, w, 48, 14, Desk6.edge) ELSE OllGL6.Round2D(x, 12, w, 48, 14, panel) END
      END;
      IF k = 1 THEN OllGL6.Line2D(x + 32, 25, x + 21, 36, 4, ink); OllGL6.Line2D(x + 21, 36, x + 32, 47, 4, ink)
      ELSIF k = 2 THEN   (* a house *)
        OllGL6.Triangle2D(x + 27, 21, x + 13, 36, x + 41, 36, ink); OllGL6.Rect2D(x + 17, 36, 20, 13, ink); OllGL6.Rect2D(x + 24, 40, 6, 9, panel)
      ELSIF k = 3 THEN   (* how many tabs; gold: private *)
        IF priv THEN i := gold ELSE i := ink END; OllGL6.Round2D(x + 12, 21, 30, 30, 8, i); OllGL6.Round2D(x + 14, 23, 26, 26, 6, panel);
        s := ""; PutNum(s, ntab); Say2(x + 22, 29, s, 2, ink)
      ELSIF k = 4 THEN
        IF editing & (ef < 0) THEN Writing(x, 12, w)
        ELSE
          OllGL6.Round2D(x, 12, w, 48, 24, barc); OllGL6.Circle2D(x + 28, 36, 8, wayc); OllGL6.Circle2D(x + 28, 36, 4, barc);
          Shown(s); Short(s, (w - 80) DIV 12);
          IF state # idle THEN Say2(x + 48, 29, s, 2, Desk6.muted); i := Clock.Ms() DIV 4 MOD (w - 90); OllGL6.Round2D(x + 24 + i, 54, 40, 4, 2, Desk6.Accent()) ELSE Say2(x + 48, 29, s, 2, ink) END
        END
      ELSIF k = 5 THEN IF (curSlot >= 0) & (MarkOf(url) >= 0) THEN Star(x + 27, 37, gold) ELSE Star(x + 27, 37, Desk6.muted) END
      ELSIF k = 6 THEN Say2(x + 11, 28, "A-", 16 DIV 6 + 0, ink) ELSE Say2(x + 9, 26, "A+", 3, ink) END
    END;
    Desk6.Bottom
  END Tools;

'''+s[i:]
s=s.replace('16 DIV 6 + 0, ink','2, ink').replace('Say2(x + 11, 28, "A-"','Say2(x + 15, 29, "A-"').replace("Short(s, 2); Say2(x + 24, y + 16",'Say2(x + 24, y + 16')
def draw(t):
    t=sub(t,'    OllGL6.Rect2D(0, 0, W, TP - 4, paper);\n    Desk6.Header("", "");','    IF wide THEN Tools ELSE\n    OllGL6.Rect2D(0, 0, W, TP - 4, paper);\n    Desk6.Header("", "");')
    t=sub(t,'"START", 2, ink);\n    IF finding THEN','"START", 2, ink)\n    END;\n    IF finding THEN')
    t=sub(t,'OllGL6.Round2D(16, H - 140, W - 32, 48, 24, panel);','OllGL6.Round2D(CX, H - 140, CW, 48, 24, panel);'); t=sub(t,'(W - 260) DIV 12);\n      Say2(36,','(CW - 260) DIV 12);\n      Say2(CX + 20,')
    t=sub(t,'Say2(W - 196, H - 128, "<", 3, gold); Say2(W - 126, H - 128, ">", 3, gold); Say2(W - 56,','Say2(RX - 196, H - 128, "<", 3, gold); Say2(RX - 126, H - 128, ">", 3, gold); Say2(RX - 56,')
    t=sub(t,'OllGL6.Round2D(40, i, W - 80, 44, 22, panel); Desk6.Centre(W DIV 2, i + 16, msg, 2, Desk6.Accent())','Pill(i)')
    a=t.index('      OllGL6.Round2D(12, H - 250,'); u=t[a:]
    u=u.replace('OllGL6.Round2D(12, H - 250, W - 24, 160, 24, Desk6.dark); OllGL6.Round2D(14, H - 248, W - 28, 156, 22, Desk6.surface);','c := At(0, 4) - 90; i := W - 2 * c; IF ~wide THEN c := 12; i := W - 24 END;\n      OllGL6.Round2D(c, H - 250, i, 160, 24, Desk6.edge); OllGL6.Round2D(c + 2, H - 248, i - 4, 156, 22, Desk6.surface);')
    u=u.replace('Short(s, (W - 64) DIV 12);\n      Say2(32,','Short(s, 40); Say2(c + 20,') if False else u.replace('Short(s, (W - 64) DIV 12);\n      Say2(32,','Short(s, (W - 2 * c - 40) DIV 12);\n      Say2(c + 20,')
    u=u.replace('OllGL6.Round2D((2 * i + 1) * W DIV 8 - 60,','OllGL6.Round2D(At(i, 4) - 60,')
    for k,x in ((0,'W DIV 8'),(1,'3 * W DIV 8'),(2,'5 * W DIV 8'),(3,'7 * W DIV 8')): u=u.replace('Desk6.Centre('+x+',','Desk6.Centre(At(%d, 4),'%k)
    assert 'W DIV 8' not in u; t=t[:a]+u
    return sub(t,'    OllGL6.Show\n','    IF editing THEN EditPanel END;\n    OllGL6.Show\n')
proc('Draw;',draw)
# ---------------------------------------------------------------- writing on the page
a=s.index('    IF fresh THEN\n      IF (k = 8) OR',s.index('  PROCEDURE EditFrame(')); b=s.index('  END EditFrame;',a); t=s[a:b]
head=t[:t.index('    IF hit & (ef < 0)')]; tail=t[t.index('    ELSIF k = 13 THEN'):t.index('    Screen.Show\n')]
i=s.index('  PROCEDURE EditFrame(')
s=s[:i]+'''  PROCEDURE EditWide(isDown: BOOLEAN; x, y: INTEGER);   (* the address or a field, written on the page *)
    VAR k, i, f, px, py, pw, ph, step: INTEGER; hit, in: BOOLEAN;
  BEGIN
    hit := ~isDown & kdown; kdown := isDown; PollPaste;
    k := Keys1.Draw(H - 12, FALSE, FALSE, 0, 0);   (* only the keys of the machine *)
    IF hit THEN
      Panel(px, py, pw, ph); step := (pw - 40) DIV 4; IF step > 150 THEN step := 150 END; in := (x >= px) & (x < px + pw) & (y >= py) & (y < py + ph);
      IF in & (y >= py + ph - 58) THEN
        i := (x - px - 20) DIV step; IF x < px + 20 THEN i := -1 END;
        IF i = 0 THEN AskPaste ELSIF i = 1 THEN CopyOut(edit); Say("COPIED") ELSIF i = 2 THEN edit[0] := 0X; ecur := 0; fresh := FALSE
        ELSIF (i = 3) & (ef < 0) THEN Copy(edit, fq); editing := FALSE; down := TRUE; moved := TRUE; DoFind END
      ELSIF (ef < 0) & (y < TP - 4) & (ToolAt(x) = 4) OR (ef >= 0) & in & (y >= py + 46) & (y < py + 102) THEN   (* a place in what is written *)
        fresh := FALSE; Slot7(4, i, f); IF ef >= 0 THEN i := px + 20; f := pw - 40 END; f := (f - 60) DIV 12;
        i := (x - i - 26 + 6) DIV 12; IF i < 0 THEN i := 0 END; IF ecur > f - 1 THEN i := i + ecur - f + 1 END; IF i > Len(edit) THEN i := Len(edit) END; ecur := i
      ELSIF ~in THEN Leave
      END
    END;
'''+head+'    IF ~editing THEN (* over *)\n'+tail+'''    Draw
  END EditWide;

'''+s[i:]
i=s.index('  PROCEDURE EditWide(')
s=s[:i]+'''  PROCEDURE Leave;   (* writing is over: a field keeps what you wrote; the address bar forgets it *)
  BEGIN IF ef >= 0 THEN Copy(edit, fVal[ef]); ef := -1 END; editing := FALSE; down := TRUE; moved := TRUE
  END Leave;

  PROCEDURE Editing*(): BOOLEAN; BEGIN RETURN editing & wide END Editing;
  PROCEDURE Escape*; BEGIN Leave END Escape;

'''+s[i:]
r('    IF editing THEN EditFrame(isDown, x, y)\n','    IF editing & wide THEN EditWide(isDown, x, y) ELSIF editing THEN EditFrame(isDown, x, y)\n')
# ---------------------------------------------------------------- the touches
r('    IF (y >= 100) & (y < 162) THEN\n      IF (url[0]','    IF wide & (y < TP - 4) & (ToolAt(x) = 4) OR ~wide & (y >= 100) & (y < 162) THEN\n      IF (url[0]')
def frame(t):
    for x in ('ELSIF (y0 >= 44) & (y0 < 96) & (x0 >= W - 224) THEN','ELSIF (y0 >= 44) & (y0 < 96) & (x0 >= W - 330) THEN','ELSIF (y0 >= 40) & (y0 < 100) & (x0 >= 16) & (x0 < 90) THEN','ELSIF (y0 >= 100) & (y0 < 162) THEN'): t=sub(t,x,x.replace('ELSIF ','ELSIF ~wide & '))   # the places of the narrow screen
    t=sub(t,'x0 >= W - 80 THEN ClearHits','x0 >= RX - 80 THEN ClearHits'); t=sub(t,'x0 >= W - 150 THEN curHit','x0 >= RX - 150 THEN curHit'); t=sub(t,'x0 >= W - 220 THEN curHit','x0 >= RX - 220 THEN curHit')
    e='''            editing := TRUE; kdown := FALSE; Keys1.Reset; ef := -1; fresh := TRUE;
            IF state = asking THEN Copy(want, edit) ELSE Copy(url, edit) END;
            IF Same(edit, "nora:start") THEN edit[0] := 0X END;
            ecur := Len(edit)
'''
    assert t.count(e)==1
    return sub(t,'          ELSIF y0 >= H - BT THEN\n','''          ELSIF wide & (y0 >= H - BT) THEN r := -1   (* the row of fairies: CubN58.Go *)
          ELSIF wide & (y0 < TP - 4) THEN
            i := ToolAt(x0);
            IF i = 1 THEN Back ELSIF i = 2 THEN Go("nora:start", TRUE) ELSIF i = 3 THEN SaveTab; tabsOn := TRUE
            ELSIF i = 4 THEN
'''+e+'''            ELSIF i = 5 THEN ToggleMark
            ELSIF i >= 6 THEN IF i = 7 THEN IF ts < 4 THEN INC(ts) END ELSIF ts > 2 THEN DEC(ts) END; SaveSize; Layout
            END
          ELSIF y0 >= H - BT THEN
''')
proc('Frame*(',frame)
# ---------------------------------------------------------------- a picture, the tabs, the menu
def view(t):
    t=sub(t,'IF ~moved & (y0 >= H - BT) THEN\n        IF x0 < W DIV 3 THEN','IF ~moved & (y0 >= H - BT) THEN\n        aw := Which(x0, 3);\n        IF aw = 0 THEN'); t=sub(t,'ELSIF x0 < 2 * W DIV 3 THEN','ELSIF aw = 1 THEN'); t=sub(t,'        ELSE CopyOut(iUrl[s]);','        ELSIF aw = 2 THEN CopyOut(iUrl[s]);')
    t=t.replace('TP - 4','TL - 4').replace('- TP','- TL').replace('py := TP','py := TL').replace('Say2(24, 54,','Say2(24, 54 - UP,').replace('Say2(24, 112,','Say2(24, 112 - UP,').replace('Say2(24, 140,','Say2(24, 140 - UP,')
    t=t.replace('OllGL6.Round2D(W DIV 6 -','OllGL6.Round2D(At(0, 3) -').replace('OllGL6.Round2D(5 * W DIV 6 -','OllGL6.Round2D(At(2, 3) -').replace('Desk6.Centre(W DIV 6,','Desk6.Centre(At(0, 3),').replace('Desk6.Centre(5 * W DIV 6,','Desk6.Centre(At(2, 3),')
    return sub(t,'OllGL6.Round2D(40, H - 140, W - 80, 44, 22, panel); Desk6.Centre(W DIV 2, H - 124, msg, 2, Desk6.Accent())','Pill(H - 140)')
proc('ViewFrame(',view)
def tabs(t):
    t=sub(t,'IF x0 < W DIV 3 THEN NewTab("", FALSE) ELSIF x0 < 2 * W DIV 3 THEN NewTab("", TRUE) END','i := Which(x0, 3); IF i = 0 THEN NewTab("", FALSE) ELSIF i = 1 THEN NewTab("", TRUE) END')
    t=t.replace('(y0 >= TP) & ((y0 - TP)','(y0 >= TL) & ((y0 - TL)').replace('i := (y0 - TP)','i := (y0 - TL)').replace('yy := TP +','yy := TL +').replace('x0 >= W - 100','x0 >= RX - 100')
    t=t.replace('Say2(24, 54,','Say2(CX + 8, 54 - UP,').replace('Say2(W - 150, 66,','Say2(RX - 150, 66 - UP,').replace('Round2D(16, yy, W - 32,','Round2D(CX, yy, CW,').replace('Round2D(19, yy + 3, W - 38,','Round2D(CX + 3, yy + 3, CW - 6,').replace('(W - 140) DIV 12','(CW - 108) DIV 12').replace('Say2(36, yy','Say2(CX + 20, yy').replace('Say2(W - 190,','Say2(RX - 190,').replace('Say2(W - 66,','Say2(RX - 66,')
    t=t.replace('OllGL6.Round2D((2 * i + 1) * W DIV 6 - 76,','OllGL6.Round2D(At(i, 3) - 76,').replace('Desk6.Centre(W DIV 6,','Desk6.Centre(At(0, 3),').replace('Desk6.Centre(5 * W DIV 6,','Desk6.Centre(At(2, 3),')
    assert 'W DIV 6' not in t and 'TP' not in t; return t
proc('TabsFrame(',tabs)
proc('MenuFrame(',lambda t: sub(sub(t,'i := x0 * 4 DIV W;','i := Which(x0, 4);'),'          ELSIF menuKind = 1 THEN NewTab(menuUrl, TRUE)\n          ELSE\n','          ELSIF (i = 3) & (menuKind = 1) THEN NewTab(menuUrl, TRUE)\n          ELSIF i = 3 THEN\n'))
# ---------------------------------------------------------------- what the start page says
r('IF Same(s, "nora:start") THEN Copy("START PAGE . TAP TO WRITE", s) END;','IF Same(s, "nora:start") THEN IF wide THEN Copy("Write an address, or a few words", s) ELSE Copy("START PAGE . TAP TO WRITE", s) END END;')
r('EmitS("Tap the address bar to write. An','IF wide THEN EmitS("Just write: the letters go in the address bar. An") ELSE EmitS("Tap the address bar to write. An") END; EmitS("')
r('EmitS("Drag the page to read on, tap a link to go there. BACK takes','IF wide THEN EmitS("The arrows and Page Down read on, a click on a link goes there. The arrow at the left takes") ELSE EmitS("Drag the page to read on, tap a link to go there. BACK takes") END; EmitS("')
r('              Say2(wX[i], yy, s, m, c);','              OllGL6.Bold(m > ts); Say2(wX[i], yy, s, m, c); OllGL6.Bold(FALSE);')
open(D+N,'w').write(s)
C='CubN58.Mod'; t=open(D+C).read(); a='OR (s = NOTES) & Quince1.Editing() THEN Keys1.Escape   (* the editor saves and closes *)\n'; assert t.count(a)==1
t=t.replace(a,a+'          ELSIF (s = BROWSER) & Nora50.Editing() THEN Nora50.Escape\n'); open(D+C,'w').write(t)
