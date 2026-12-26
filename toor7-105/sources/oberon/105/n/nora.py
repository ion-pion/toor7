import re
s=open('/home/claude/k104/pixipogo/Nora50.Mod').read(); R=lambda n: open('/home/claude/w5/n/%s.txt'%n).read()
def rep(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:120]); s=s.replace(a,b)
def cut(a,b,new):   # from a up to (not with) b
    global s
    i=s.index(a); j=s.index(b,i); assert s.count(a)==1,a; s=s[:i]+new+s[j:]
rep('MODULE Nora50;  (* ','''MODULE Nora50;  (* Toor7-105 (26 Dec 2026), Nora 54, in the colour of lavender. Pion: "I want Nora to have the colour of lavender and to look like a modern browser with
   tabs". On a wide screen: the tabs in a row at the top, the back, forward, again and start buttons, the address with its lock and star, what it offers
   while you write (your pages, the history, the places she knows), a menu at the three dots and another under the right button, a first page with your pages,
   letters as wide as they are (Letters1.Flow), bold, lists, code and quotes as the page has them, no space where the page has none, a bar at the right that
   can be pulled. Keys: Ctrl+T W Tab L R F D, Ctrl + - 0, Ctrl+1 .. 9, Alt and the arrows. The colours: nora-colors.txt; the old ones are kept.
   ''')
rep('Keys1, Host5, Desk6,','Keys1, Host5, Desk6, Math, Letters1,')
rep('    kSeen: INTEGER;   (* Nora 50','    kMods: INTEGER;   (* 1 Shift, 2 Ctrl, 4 Alt, with the key at hand *)\n    kSeen: INTEGER;   (* Nora 50')
rep('    MT = 8;        (* tabs *)','''    MT = 12;       (* tabs *)
    SH = 42;       (* the height of the strip with the tabs *)
    SY = 118;      (* where the first page begins *)
    NSG = 8; NMN = 17;   (* what the address bar offers; the rows of a menu *)
    DOTS = 138; BULLET = 139;   (* her letters for the three dots and for the round sign of a list *)
    sBold = 1; sMono = 2; sGlue = 4; sHang = 8; sRule = 16; sGap = 32; sH2 = 64; sPre = 128; sQuote = 1048576;   (* how a word is written: wT; + 256 * how far in, + 4096 * the spaces before it in <pre> *)''')
rep('''    links: ARRAY NL, LL OF CHAR; nl: INTEGER;
''','''    links: ARRAY NL, LL OF CHAR; nl: INTEGER;
    wT, wW: ARRAY NW OF INTEGER; curT, nsp, bold, mono, depth, quote, ddIn: INTEGER; spaced, h2, hang: BOOLEAN; listN: ARRAY 16 OF INTEGER;   (* Nora 54: the style of each word and its width; what is open while the page is read *)
    uc: ARRAY 256 OF INTEGER; ub: ARRAY 256 OF CHAR; nuc: INTEGER;   (* her letters above 127 -> Unicode, and the plain letter *)
    strip, bar, hov, edg, surf, acc, dk, tabink: INTEGER;   (* more of her colours *)
    px, py, hw2, grab, glide, eSt, sgSel, nsg, menuW, mnTab: INTEGER; mWas, pasteGo: BOOLEAN; noU: ARRAY 2 OF CHAR;   (* the pointer, the word under it, the bar held, what is left of a scroll, where the written text begins *)
    sgT, sgU: ARRAY NSG, LL OF CHAR; sgK: ARRAY NSG OF INTEGER;
    mnL: ARRAY NMN, 40 OF CHAR; mnK: ARRAY NMN, 16 OF CHAR; mnA: ARRAY NMN OF INTEGER; nmn, mnX, mnY, mnW, mnH, mnSel, mnFrom: INTEGER;
    fwd: ARRAY NH, LL OF CHAR; nfw: INTEGER; tFwd: ARRAY MT * NH, LL OF CHAR; tNfw: ARRAY MT OF INTEGER;   (* the pages you came back from *)
''')
# reading the page
rep('''curForm := -1; inSelect := -1; inOption := -1; inButton := -1;
    INC(pageGen)''','''curForm := -1; inSelect := -1; inOption := -1; inButton := -1;
    curT := 0; nsp := 0; bold := 0; mono := 0; depth := 0; quote := 0; ddIn := 0; spaced := TRUE; h2 := FALSE; hang := FALSE; glide := 0;
    INC(pageGen)''')
rep('''wA[nw] := curA; wF[nw] := -1; INC(nw) END;
    curLen := 0
  END EndWord;''','''wA[nw] := curA; wF[nw] := -1; wT[nw] := curT; INC(nw); spaced := FALSE; nsp := 0 END;
    curLen := 0
  END EndWord;

  PROCEDURE Deep(): INTEGER;   (* how far in, * 256 *)
    VAR n: INTEGER;
  BEGIN n := depth + quote + ddIn; IF n > 8 THEN n := 8 END
    RETURN n * 256
  END Deep;

  PROCEDURE Style(): INTEGER;   (* how the word that begins is written *)
    VAR t: INTEGER;
  BEGIN t := Deep(); IF quote > 0 THEN t := t + sQuote END; IF bold > 0 THEN t := t + sBold END; IF (mono > 0) OR inPre THEN t := t + sMono END; IF h2 THEN t := t + sH2 END; IF hang THEN t := t + sHang END;
    IF inPre THEN t := t + sPre; IF nsp > 80 THEN nsp := 80 END; t := t + 4096 * nsp ELSIF ~spaced & (nw > 0) THEN IF wK[nw - 1] < kField THEN t := t + sGlue END ELSIF nsp >= 1000 THEN t := t + sGap END
    RETURN t
  END Style;''')
rep('''wK[nw] := kField; wA[nw] := -1; wF[nw] := f; fW[f] := nw; INC(nw) END''','''wK[nw] := kField; wA[nw] := -1; wF[nw] := f; wT[nw] := Deep(); fW[f] := nw; INC(nw); spaced := TRUE END''')
rep('''wK[nw] := k; wA[nw] := -1; wF[nw] := -1; INC(nw)
      END
    END
  END Break;''','''wK[nw] := k; wA[nw] := -1; wF[nw] := -1; wT[nw] := 0; INC(nw)
      END
    END;
    spaced := TRUE; nsp := 0
  END Break;''')
rep('''    ELSIF c = " " THEN EndWord
''','''    ELSIF c = " " THEN EndWord; spaced := TRUE; IF inPre THEN INC(nsp) END
''')
rep('''      IF curLen >= 150 THEN EndWord END;''','''      IF (curLen >= 150) OR wide & (curLen >= 60) THEN EndWord END;''')
rep('''curKind := kSub ELSE curKind := kText END
      END;''','''curKind := kSub ELSE curKind := kText END; curT := Style()
      END;''')
rep('''    ELSIF (cp = 9) OR (cp = 10)''','''    ELSIF Known(cp) >= 0 THEN c := CHR(Known(cp))
    ELSIF (cp = 9) OR (cp = 10)''')
rep('''  PROCEDURE Map(cp: INTEGER): CHAR;''','''  PROCEDURE Known(cp: INTEGER): INTEGER;   (* Nora 54: a letter she draws as it is; -1 *)
    VAR k: INTEGER;
  BEGIN k := -1; IF wide & (cp >= 0A1H) THEN k := 138; WHILE (k < nuc) & (uc[k] # cp) DO INC(k) END; IF k = nuc THEN k := -1 END END
    RETURN k
  END Known;

  PROCEDURE Map(cp: INTEGER): CHAR;''')
rep('''        ELSIF cp = 137 THEN cp := 21AH ELSE cp := 3FH
        END;''','''        ELSIF cp = 137 THEN cp := 21AH ELSIF cp < nuc THEN cp := uc[cp] ELSE cp := 3FH
        END;
        IF (cp >= 800H) & (j < LEN(d) - 4) THEN d[j] := CHR(0E0H + cp DIV 4096); d[j + 1] := CHR(80H + cp DIV 64 MOD 64); d[j + 2] := CHR(80H + cp MOD 64); j := j + 3; cp := 0 END;''')
rep('''        IF cp < 80H THEN d[j] := CHR(cp); INC(j)
        ELSE d[j] := CHR(0C0H + cp DIV 64)''','''        IF cp = 0 THEN ELSIF cp < 80H THEN d[j] := CHR(cp); INC(j)
        ELSE d[j] := CHR(0C0H + cp DIV 64)''')
rep('''ELSIF k = 136 THEN k := 218H ELSIF k = 137 THEN k := 21AH END
''','''ELSIF k = 136 THEN k := 218H ELSIF k = 137 THEN k := 21AH ELSIF k < nuc THEN k := uc[k] END
''')
rep('''    ELSIF (k = 132) OR (k = 137) THEN c := "t"
''','''    ELSIF (k = 132) OR (k = 137) THEN c := "t" ELSIF (k >= 138) & (k < nuc) THEN c := ub[k]
''')
rep('''      IF nw < NW THEN wS[nw] := s; wL[nw] := 0; wK[nw] := kImg; wA[nw] := inA; wF[nw] := -1; INC(nw) END''','''      IF nw < NW THEN wS[nw] := s; wL[nw] := 0; wK[nw] := kImg; wA[nw] := inA; wF[nw] := -1; wT[nw] := 0; INC(nw); spaced := TRUE END''')
# the tags
rep('''Break(kPara); IF closing THEN head := 0 ELSE head := 1 END''','''Break(kPara); h2 := Same(tname, "h2") & ~closing; IF closing THEN head := 0 ELSE head := 1 END''')
rep('''    ELSIF Same(tname, "li") THEN IF ~closing THEN Break(kLine); Emit("-"); Emit(" ") END
    ELSIF Same(tname, "p") OR Same(tname, "ul") OR Same(tname, "ol") OR Same(tname, "dl")''','''    ELSIF Same(tname, "li") THEN
      IF ~closing THEN
        Break(kLine); f := depth; IF depth = 0 THEN depth := 1 END; hang := TRUE;
        IF (f > 0) & (listN[f MOD 16] > 0) THEN v := ""; PutNum(v, listN[f MOD 16]); INC(listN[f MOD 16]); EmitS(v); Emit(".") ELSIF wide THEN Emit(CHR(BULLET)) ELSE Emit("-") END;
        EndWord; hang := FALSE; depth := f; IF f = 0 THEN ddIn := 1 END; Emit(" ")
      ELSIF depth = 0 THEN ddIn := 0 END
    ELSIF Same(tname, "ul") OR Same(tname, "ol") THEN
      IF depth = 0 THEN Break(kPara) ELSE Break(kLine) END; IF closing THEN IF depth > 0 THEN DEC(depth) END ELSIF depth < 15 THEN INC(depth); listN[depth] := 0; IF tname[0] = "o" THEN listN[depth] := 1 END END; IF depth = 0 THEN ddIn := 0 END
    ELSIF Same(tname, "blockquote") THEN Break(kPara); IF closing THEN IF quote > 0 THEN DEC(quote) END ELSE INC(quote) END
    ELSIF Same(tname, "b") OR Same(tname, "strong") OR Same(tname, "th") THEN
      EndWord; IF closing THEN IF bold > 0 THEN DEC(bold) END ELSE INC(bold) END; IF tname[1] = "h" THEN IF closing THEN bold := 0 ELSE bold := 1; spaced := TRUE; nsp := 1000 END END
    ELSIF Same(tname, "code") OR Same(tname, "kbd") OR Same(tname, "tt") OR Same(tname, "samp") THEN EndWord; IF closing THEN IF mono > 0 THEN DEC(mono) END ELSE INC(mono) END
    ELSIF Same(tname, "hr") & wide THEN Break(kPara); Emit("-"); curT := sRule; EndWord; Break(kPara)
    ELSIF Same(tname, "p") OR Same(tname, "dl")''')
rep('''        OR Same(tname, "blockquote") OR Same(tname, "hr") OR Same(tname, "section")''','''        OR Same(tname, "hr") OR Same(tname, "section")''')
rep('''      Break(kPara)
    ELSIF Same(tname, "pre")''','''      Break(kPara); IF tname[0] = "d" THEN ddIn := 0 END
    ELSIF Same(tname, "pre")''')
rep('''    ELSIF Same(tname, "div") OR Same(tname, "tr")''','''    ELSIF Same(tname, "dd") OR Same(tname, "dt") THEN Break(kLine); ddIn := 0; IF ~closing & (tname[1] = "d") THEN ddIn := 1 END
    ELSIF Same(tname, "div") OR Same(tname, "tr")''')
rep(''' OR Same(tname, "dt") OR Same(tname, "dd") OR Same(tname, "header")''',''' OR Same(tname, "header")''')
rep('''    ELSIF Same(tname, "td") OR Same(tname, "th") THEN Emit(" ")''','''    ELSIF Same(tname, "td") THEN Emit(" "); nsp := 1000''')
# PutNum is needed before Tag
pn=s[s.index('  PROCEDURE PutNum(VAR s: ARRAY OF CHAR; n: INTEGER);'):s.index('  END PutNum;\n')+len('  END PutNum;\n')]; rep(pn+'\n',''); rep('  PROCEDURE Tag;\n',pn+'\n  PROCEDURE Tag;\n')
rep('''WHILE n > 0 DO AddC(s, "*"); DEC(n) END''','''WHILE n > 0 DO IF wide THEN AddC(s, CHR(BULLET)) ELSE AddC(s, "*") END; DEC(n) END''')
# rows
rep('  PROCEDURE Layout;\n    VAR i, x, y, m, mm, wpx, dw, dh: INTEGER; open: BOOLEAN;\n  BEGIN\n',R('letters')+'  PROCEDURE Layout;\n    VAR i, x, y, m, mm, wpx, dw, dh: INTEGER; open: BOOLEAN;\n  BEGIN\n    IF wide THEN LayoutW ELSE\n')
rep('''    totalH := y + 20
  END Layout;''','''    totalH := y + 20
    END
  END Layout;''')
rep('''    VAR w0, h0, mw: INTEGER;
  BEGIN
    mw := PW;''','''    VAR w0, h0, mw: INTEGER;
  BEGIN
    mw := PW; IF wide & (iSt[s] # 3) & ((iAw[s] <= 0) OR (iAh[s] <= 0)) THEN mw := 300 END;''')
rep('''    IF iSt[s] = 4 THEN dw := mw; dh := RowH(ts)''','''    IF iSt[s] = 4 THEN dw := mw; dh := RowH(ts); IF wide THEN dh := 24 END''')
rep('''      IF dh > H - TP - 120 THEN dh := H - TP - 120;''','''      IF dh > H - TP - BT - 60 THEN dh := H - TP - BT - 60;''')
# size kept
rep('''    IF (ts < 2) OR (ts > 4) THEN ts := 2 END''','''    IF (ts < 1) OR (ts > 6) OR ~wide & ((ts < 2) OR (ts > 4)) THEN ts := 2 END''')
# colours
for a,b in (('Desk6.surface2','edg'),('Desk6.surface','surf'),('Desk6.muted','muted'),('Desk6.edge','edg'),('Desk6.dark','dk'),('Desk6.Accent()','acc')): s=s.replace(a,b)
rep('''ELSE Copy("Yours (from ozana-colors.txt)", s)
''','''ELSIF k = 6 THEN Copy("Lavender: the flower in the sun", s) ELSIF k = 7 THEN Copy("Lavender at night", s) ELSE Copy("Yours (from nora-colors.txt)", s)
''')
cut('  PROCEDURE SetTheme(k: INTEGER);','  PROCEDURE LoadColors;','''  PROCEDURE SetTheme(k: INTEGER);   (* ink, paper, the links, the grey, and what is around the page *)
    VAR d: INTEGER;

  BEGIN
    IF (k = 5) & ~myOk THEN k := 6 END;
    IF (k < 0) OR (k > 7) THEN k := 6 END;
    theme := k; d := OllGL6.RGB(22, 4, 42);
    strip := OllGL6.RGB(22, 4, 42); bar := OllGL6.RGB(38, 14, 66); hov := OllGL6.RGB(74, 36, 118); edg := OllGL6.RGB(74, 48, 112); surf := OllGL6.RGB(52, 22, 86); acc := OllGL6.RGB(212, 160, 23); dk := OllGL6.RGB(15, 2, 30);
    press := OllGL6.RGB(92, 44, 148); panel := OllGL6.RGB(66, 30, 108); barc := OllGL6.RGB(52, 22, 86); gold := OllGL6.RGB(212, 160, 23); red := OllGL6.RGB(239, 68, 68); hitNow := OllGL6.RGB(170, 110, 0); hitOld := OllGL6.RGB(80, 60, 20);
    IF k = 0 THEN ink := OllGL6.RGB(201, 167, 93); paper := d; linkc := OllGL6.RGB(255, 217, 104); muted := OllGL6.RGB(150, 140, 175)
    ELSIF k = 1 THEN ink := OllGL6.RGB(240, 235, 250); paper := OllGL6.RGB(14, 4, 28); linkc := OllGL6.RGB(125, 211, 252); muted := OllGL6.RGB(150, 140, 175)
    ELSIF k = 2 THEN ink := OllGL6.RGB(74, 222, 128); paper := OllGL6.RGB(0, 0, 0); linkc := OllGL6.RGB(250, 204, 21); muted := OllGL6.RGB(34, 140, 80); strip := OllGL6.RGB(0, 0, 0); bar := OllGL6.RGB(8, 26, 14); surf := OllGL6.RGB(4, 14, 8); edg := OllGL6.RGB(20, 70, 38); hov := OllGL6.RGB(14, 50, 28); acc := ink
    ELSIF k = 3 THEN ink := OllGL6.RGB(60, 40, 20); paper := OllGL6.RGB(245, 235, 210); linkc := OllGL6.RGB(30, 80, 180); muted := OllGL6.RGB(120, 100, 80); strip := OllGL6.RGB(214, 196, 158); bar := OllGL6.RGB(236, 222, 190); surf := OllGL6.RGB(252, 246, 230); edg := OllGL6.RGB(204, 184, 144); hov := OllGL6.RGB(222, 204, 166);
      acc := OllGL6.RGB(170, 90, 30); panel := bar; barc := surf; press := hov; hitNow := OllGL6.RGB(255, 200, 80); hitOld := OllGL6.RGB(250, 226, 150)
    ELSIF k = 4 THEN ink := OllGL6.RGB(255, 176, 0); paper := OllGL6.RGB(10, 6, 0); linkc := OllGL6.RGB(255, 220, 150); muted := OllGL6.RGB(170, 110, 0); strip := OllGL6.RGB(16, 10, 0); bar := OllGL6.RGB(34, 22, 2); surf := OllGL6.RGB(24, 15, 0); edg := OllGL6.RGB(80, 52, 6); hov := OllGL6.RGB(62, 40, 4); acc := ink
    ELSIF k = 5 THEN
      ink := OllGL6.RGB(myCol[0], myCol[1], myCol[2]); paper := OllGL6.RGB(myCol[3], myCol[4], myCol[5]);
      IF myLink THEN linkc := OllGL6.RGB(myCol[6], myCol[7], myCol[8]) ELSE linkc := OllGL6.RGB(125, 211, 252) END;
      muted := OllGL6.RGB((myCol[0] + myCol[3]) DIV 2, (myCol[1] + myCol[4]) DIV 2, (myCol[2] + myCol[5]) DIV 2);
      strip := Between(18); bar := Between(9); surf := Between(4); edg := Between(26); hov := Between(18); panel := bar; barc := surf; press := edg; acc := linkc
    ELSIF k = 7 THEN
      ink := OllGL6.RGB(234, 226, 250); paper := OllGL6.RGB(26, 18, 46); linkc := OllGL6.RGB(196, 168, 255); muted := OllGL6.RGB(162, 148, 198);
      strip := OllGL6.RGB(34, 24, 60); bar := OllGL6.RGB(52, 39, 88); hov := OllGL6.RGB(78, 60, 126); edg := OllGL6.RGB(80, 64, 122); surf := OllGL6.RGB(38, 28, 66); acc := OllGL6.RGB(172, 134, 242); panel := bar; barc := surf; press := hov; gold := OllGL6.RGB(240, 190, 70)
    ELSE
      ink := OllGL6.RGB(44, 27, 71); paper := OllGL6.RGB(252, 250, 255); linkc := OllGL6.RGB(91, 46, 166); muted := OllGL6.RGB(120, 102, 150);
      strip := OllGL6.RGB(203, 186, 234); bar := OllGL6.RGB(241, 235, 251); hov := OllGL6.RGB(224, 211, 245); edg := OllGL6.RGB(214, 200, 238); surf := OllGL6.RGB(255, 255, 255); acc := OllGL6.RGB(134, 84, 204);
      panel := OllGL6.RGB(230, 220, 247); barc := surf; press := OllGL6.RGB(217, 201, 243); gold := OllGL6.RGB(222, 154, 0); red := OllGL6.RGB(200, 50, 70); hitNow := OllGL6.RGB(255, 206, 92); hitOld := OllGL6.RGB(255, 236, 178)
    END;
    bgk := paper; tabink := ink; white := ink
  END SetTheme;

''')
rep('''    VAR d: INTEGER;

  BEGIN
    IF (k = 5)''','''    VAR d: INTEGER;
  BEGIN
    IF (k = 5)''')
rep('  PROCEDURE SetTheme(k: INTEGER);','''  PROCEDURE Between(n: INTEGER): INTEGER;   (* your two colours mixed: n in 100 of the letters, the rest of the ground *)
  BEGIN RETURN OllGL6.RGB((myCol[0] * n + myCol[3] * (100 - n)) DIV 100, (myCol[1] * n + myCol[4] * (100 - n)) DIV 100, (myCol[2] * n + myCol[5] * (100 - n)) DIV 100)
  END Between;

  PROCEDURE SetTheme(k: INTEGER);''')
rep('myLink := FALSE; theme := 0; line := 0;','myLink := FALSE; line := 0; IF wide THEN theme := 6 ELSE theme := 0 END;'); rep('''EmitS("Now: ");''','''EmitS("Now she wears"); EndWord; Emit(" ");'''); s=s.replace('ozana-colors.txt");\n    IF h','nora-colors.txt");\n    IF h')
rep('(* ozana-colors.txt: the theme; yours: 6 (or 9) numbers *)','(* nora-colors.txt: the theme; yours: 6 (or 9) numbers *)')
rep('''    Reset; title := "Colors"; base := "nora:colors"; curSlot := -1;''','''    Reset; title := "Colors"; base := "nora:colors"; curSlot := -1;''')
rep('''    FOR k := 0 TO 5 DO
      IF (k < 5) OR myOk THEN ThemeName(k, s); u := "nora:colors?"; PutNum(u, k); Link(s, u) END
    END;''','''    FOR k := 0 TO 7 DO
      IF (k # 7) OR myOk THEN ThemeName((k + 6) MOD 8, s); u := "nora:colors?"; PutNum(u, (k + 6) MOD 8); Link(s, u) END
    END;''')
rep('''Then open this page again."); Break(kPara)
''','''Then open this page again."); Break(kPara); Layout; scroll := 0
''')
rep('''Copy(name, title); Copy(u, base); curSlot := -1;''','''title := "It did not come"; Copy(u, base); curSlot := -1;''')
rep('write in ozana-colors.txt (in her folder)','write in nora-colors.txt (in her folder)')
rep('''(t[12] >= "0") & (t[12] <= "5")''','''(t[12] >= "0") & (t[12] <= "7")''')
# the first page
rep('''    Reset; Copy(name, title); base := "nora:start"; curSlot := -1;
    head := 1;''','''    Reset; Copy(name, title); base := "nora:start"; curSlot := -1;
    IF ~wide THEN   (* on a wide screen it is drawn: StartW *)
    head := 1;''')
rep('''    EmitS("Pages made only of JavaScript (mail, banks) stay empty here."); EndWord;
    Layout; scroll := 0
  END StartPage;''','''    EmitS("Pages made only of JavaScript (mail, banks) stay empty here."); EndWord
    END;
    Layout; scroll := 0
  END StartPage;

  PROCEDURE Key2(k, s: ARRAY OF CHAR); BEGIN bold := 1; EmitS(k); EndWord; bold := 0; Emit(" "); EmitS(s); Break(kLine) END Key2;

  PROCEDURE HelpPage;   (* nora:help *)
  BEGIN
    Reset; title := "How she works"; base := "nora:help"; curSlot := -1;
    head := 1; EmitS("How "); EmitS(name); EmitS(" works"); Break(kPara); head := 0;
    EmitS("She goes on the net by herself, over her own HTTPS, reads the page here, in Oberon, and draws its words, links, pictures, forms and films. Pages made only of JavaScript (mail, banks) stay empty."); Break(kPara);
    head := 2; EmitS("The address"); Break(kPara); head := 0;
    EmitS("Just write: the letters go in the address bar, and she offers what you have seen before. An address with a dot opens it; a few words are a search with Marginalia. "); Break(kLine);
    Key2("w", "and words: Wikipedia"); Key2("yt", "and words: films on YouTube"); Key2("pt, ia", "and words: free films, PeerTube and the Internet Archive"); Key2("js", "and code: JavaScript in Oberon"); Break(kPara);
    EmitS("The lock says how the page came: green, the site proved who it is; orange and open, nothing was hidden on the way."); Break(kPara);
    head := 2; EmitS("The keys"); Break(kPara); head := 0;
    Key2("Ctrl T, Ctrl W", "a new tab, close it"); Key2("Ctrl Tab, Ctrl 1 .. 9", "the next tab, tab 1 .. 9"); Key2("Ctrl L", "the address"); Key2("Ctrl R", "the page once more, from the net"); Key2("Ctrl F", "find in the page; Enter goes to the next place");
    Key2("Ctrl D", "keep the page in your pages, or take it out"); Key2("Ctrl + and Ctrl -", "bigger and smaller letters, Ctrl 0 as they were"); Key2("Alt and the arrows", "back and forward"); Key2("Esc", "closes what is open, stops a page that comes, goes back to the desk"); Break(kPara);
    head := 2; EmitS("The mouse"); Break(kPara); head := 0;
    EmitS("The right button on a link, a picture, a tab or the page opens a menu. The wheel pressed on a link (or Ctrl and a click) opens it in a tab behind this one; pressed on a tab, it closes it. The bar at the right can be pulled."); Break(kPara);
    head := 2; EmitS("Files"); Break(kPara); head := 0;
    EmitS("A link to a file keeps it on the disk: songs in MUSIC, pictures in PICTURES, films in FILMS, books in BOOKS, the rest in SHARED. The arrow at the right of the address shows what comes and what came."); Break(kPara);
    Link("Her colors", "nora:colors"); Link("Free films", "nora:films"); Link("JavaScript in Oberon", "nora:js"); Link("Saved pages", "nora:saved");
    Layout; scroll := 0
  END HelpPage;''')
rep('''    ELSIF Same(t, "nora:films") THEN FilmsPage; Copy(t, url); state := idle
''','''    ELSIF Same(t, "nora:films") THEN FilmsPage; Copy(t, url); state := idle
    ELSIF Same(t, "nora:help") THEN HelpPage; Copy(t, url); state := idle
''')
# going
rep('''Say("GREEN: OWN HTTPS, THE SITE PROVED WHO IT IS")''','''IF wide THEN Say("GREEN LOCK: THE SITE PROVED WHO IT IS") ELSE Say("GREEN: OWN HTTPS, THE SITE PROVED WHO IT IS") END''')
rep('''Say("WHITE: PLAIN HTTP, NOT ENCRYPTED")''','''IF wide THEN Say("OPEN LOCK: PLAIN HTTP, NOT ENCRYPTED") ELSE Say("WHITE: PLAIN HTTP, NOT ENCRYPTED") END''')
rep('''IF title[0] # 0X THEN Copy(title, w); w[40] := 0X; Say(w) END''','''IF (title[0] # 0X) & ~wide THEN Copy(title, w); w[40] := 0X; Say(w) END''')
rep('''  PROCEDURE PushHist;   (* the page you leave, where it is kept and where you were on it *)
    VAR i: INTEGER;
  BEGIN
''','''  PROCEDURE PushHist;   (* the page you leave, where it is kept and where you were on it *)
    VAR i: INTEGER;
  BEGIN nfw := 0;
''')
rep('''    IF Same(s, "nora:start") THEN IF wide THEN Copy("Write an address, or a few words", s) ELSE Copy("START PAGE . TAP TO WRITE", s) END END;''','''    IF Same(s, "nora:start") THEN Copy("START PAGE . TAP TO WRITE", s) END;''')
# drawing: the narrow Draw keeps its place, the wide one is new
cut('  (* ---------- Nora 51: a wide screen ---------- *)','  PROCEDURE DrawField(','''  PROCEDURE Pill(y: INTEGER);   (* the message *)
  BEGIN OllGL6.Round2D(40, y, W - 80, 44, 22, panel); Desk6.Centre(W DIV 2, y + 16, msg, 2, acc)
  END Pill;

  PROCEDURE Say3(x, y: INTEGER; s: ARRAY OF CHAR; w, c: INTEGER);   (* letters of one width, w *)
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO OllGL7.Sign2D(x + i * w, y, Uni(ORD(s[i]) MOD 256), w, c); INC(i) END
  END Say3;

''')
look=R('look'); 
rep('  PROCEDURE Draw;\n','  PROCEDURE Leave;   (* writing is over: a field keeps what you wrote; the address bar forgets it *)\n  BEGIN IF ef >= 0 THEN Copy(edit, fVal[ef]) END; ef := -1; editing := FALSE; down := TRUE; moved := TRUE\n  END Leave;\n\n'+R('small')+look+R('sugg')+R('start')+R('page')+'  PROCEDURE Draw;\n')
rep('''  BEGIN
    OllGL6.Begin(paper);
    r := 0;
    WHILE (r < nr)''','''  BEGIN
    IF wide THEN DrawW ELSE
    OllGL6.Begin(paper);
    r := 0;
    WHILE (r < nr)''')
rep('    IF wide THEN Tools ELSE\n    OllGL6.Rect2D(0, 0, W, TP - 4, paper);','    OllGL6.Rect2D(0, 0, W, TP - 4, paper);')
rep('''Desk6.Centre(5 * W DIV 6, H - 46, "START", 2, ink)
    END;
''','''Desk6.Centre(5 * W DIV 6, H - 46, "START", 2, ink);
''')
rep('''    IF editing THEN EditPanel END;
    OllGL6.Show
  END Draw;''','''    OllGL6.Show
    END
  END Draw;''')
cut('  PROCEDURE Leave;   (* writing is over: a field keeps what you wrote; the address bar forgets it *)\n  BEGIN IF ef >= 0 THEN Copy(edit, fVal[ef]); ef','  PROCEDURE EditFrame(','''  PROCEDURE Editing*(): BOOLEAN; BEGIN RETURN wide & (editing OR finding OR (state # idle)) OR playing & Film2.On() OR viewing OR menuOn OR tabsOn END Editing;
  PROCEDURE Escape*;   (* Esc: what is open closes *)
  BEGIN IF playing & Film2.On() THEN Film2.Close; playing := FALSE ELSIF viewing THEN viewing := FALSE; down := TRUE; moved := TRUE ELSIF menuOn THEN menuOn := FALSE ELSIF tabsOn THEN tabsOn := FALSE
    ELSIF wide & finding & (~editing OR (ef = -2)) THEN editing := FALSE; ef := -1; ClearHits ELSIF editing THEN Leave; moved := FALSE; down := FALSE ELSIF wide & (state # idle) THEN INC(reqId); state := idle; posting := FALSE; resolving := FALSE; Http11.Stop; Say("STOPPED") ELSE Leave END
  END Escape;

''')
# tabs
rep('''    IF state = asking THEN INC(reqId); state := idle; posting := FALSE; resolving := FALSE END;   (* what was coming is left *)
    Copy(url, tUrl[k]);''','''    IF state = asking THEN
      IF wide & ~posting & ~resolving & (want[0] # 0X) THEN Copy(want, url); title[0] := 0X; curSlot := -1 END;   (* what was coming comes when you are back here *)
      INC(reqId); state := idle; posting := FALSE; resolving := FALSE
    END;
    tNfw[k] := nfw; FOR i := 0 TO nfw - 1 DO Copy(fwd[i], tFwd[k * NH + i]) END;
    Copy(url, tUrl[k]);''')
rep('''    ctab := k; nh := tNh[k]; priv := tPriv[k];
''','''    ctab := k; nh := tNh[k]; priv := tPriv[k]; nfw := tNfw[k]; FOR i := 0 TO nfw - 1 DO Copy(tFwd[k * NH + i], fwd[i]) END;
''')
rep('''    IF ntab >= MT THEN Say("8 TABS AT MOST: CLOSE ONE")''','''    IF ntab >= MT THEN Say("12 TABS AT MOST: CLOSE ONE") ELSIF ~wide & (ntab >= 8) THEN Say("8 TABS AT MOST: CLOSE ONE")''')
rep('''nh := 0; curSlot := -1; scroll := 0; finding := FALSE; priv := p;''','''nh := 0; nfw := 0; curSlot := -1; scroll := 0; finding := FALSE; priv := p;''')
rep('''tNh[ctab] := 0;
      IF u[0] = 0X THEN Copy("nora:start", url); Copy(url, want); StartPage ELSE Go(u, FALSE) END;
      IF p THEN Say("A PRIVATE TAB: NO HISTORY") ELSE Say("A NEW TAB") END''','''tNh[ctab] := 0; tNfw[ctab] := 0;
      IF u[0] = 0X THEN Copy("nora:start", url); Copy(url, want); StartPage ELSE Copy("nora:start", url); Reset; Go(u, FALSE) END;
      IF p THEN Say("A PRIVATE TAB: NO HISTORY") ELSIF ~wide THEN Say("A NEW TAB") END''')
rep('''tHistY[b * NH + i] := tHistY[a * NH + i] END
  END MoveTab;''','''tHistY[b * NH + i] := tHistY[a * NH + i] END;
    tNfw[b] := tNfw[a]; FOR i := 0 TO tNfw[a] - 1 DO Copy(tFwd[a * NH + i], tFwd[b * NH + i]) END
  END MoveTab;''')
rep('''    IF ntab <= 1 THEN nh := 0; priv := FALSE;''','''    IF ntab <= 1 THEN nh := 0; nfw := 0; priv := FALSE;''')
rep('''  PROCEDURE PageKeys;''',R('act')+'''  PROCEDURE PageKeys;''')
rep('''    r := 0; onPage := FALSE;
    IF editing & wide THEN EditWide(isDown, x, y) ELSIF editing THEN EditFrame''','''    r := 0; onPage := FALSE;
    IF wide THEN r := FrameW(isDown, x, y); onPage := TRUE ELSIF editing THEN EditFrame''')
rep('''      IF wide & ~Host5.Hosted() THEN   (* the right button of the mouse: the menu of a link *)
        IF (Screen.Read(4) DIV 2 MOD 2 = 1) & ~rWas THEN LongPress(Screen.Read(1), Screen.Read(2)); IF menuOn THEN down := TRUE; moved := TRUE END END; rWas := Screen.Read(4) DIV 2 MOD 2 = 1
      END;
''','')
cut('''          ELSIF wide & (y0 >= H - BT) THEN r := -1''','''          ELSIF y0 >= H - BT THEN
            IF x0 < W DIV 3 THEN Back''','')
s=s.replace('ELSIF ~wide & (y0 >= 44)','ELSIF (y0 >= 44)').replace('ELSIF ~wide & (y0 >= 40)','ELSIF (y0 >= 40)').replace('ELSIF ~wide & (y0 >= 100)','ELSIF (y0 >= 100)')
rep('''    IF wide & (y < TP - 4) & (ToolAt(x) = 4) OR ~wide & (y >= 100) & (y < 162) THEN''','''    IF (y >= 100) & (y < 162) THEN''')
cut('  PROCEDURE Slot7(','  PROCEDURE At(k, n','')
rep('''      TP := 76; BT := Desk6.TASK + 6; TL := 128; UP := 40; PW := w - 80; IF PW > 960 THEN PW := 960 END; ML''','''      TP := 96; BT := Desk6.TASK; TL := 128; UP := 40; PW := w - 80; IF PW > 860 THEN PW := 860 END; ML''')
rep('''kSeen := -1 END   (* the keys of the address bar''','''kSeen := -1 END   (* the keys of the address bar''')
rep('''  BEGIN down := TRUE; moved := TRUE; IF url[0] = 0X''','''  BEGIN down := TRUE; moved := TRUE; kSeen := -1; glide := 0; IF url[0] = 0X''')
# the beginning
rep('''  linkc := OllGL6.RGB(255, 217, 104); press''','''  nfw := 0; tNfw[0] := 0; noU[0] := 0X; grab := 0; glide := 0; eSt := 0; hw2 := -1; mWas := FALSE; pasteGo := FALSE; nsg := 0; sgSel := -1; nmn := 0; mnSel := -1; menuW := -1; mnTab := 0; mnFrom := 0; myOk := FALSE; myLink := FALSE; InitLetters;
  linkc := OllGL6.RGB(255, 217, 104); press''')
rep('''bgk := paper; ts := 2; theme := 0; myOk := FALSE; myLink := FALSE;''','''bgk := paper; ts := 2; SetTheme(6);''')
rep('''  hitNow := OllGL6.RGB(170, 110, 0); hitOld := OllGL6.RGB(80, 60, 20);
  green''','''  green''')
pairs=[('…','.'),('•','-'),('é','e'),('è','e'),('ê','e'),('ë','e'),('á','a'),('à','a'),('ä','a'),('å','a'),('ã','a'),('É','e'),('ó','o'),('ò','o'),('ô','o'),('ö','o'),('Ö','o'),('õ','o'),('ú','u'),('ù','u'),('ü','u'),('Ü','u'),('Ä','a'),('í','i'),('ï','i'),('ñ','n'),('ç','c'),('ø','o'),('š','s'),('č','c'),('ž','z'),('ř','r'),('ě','e'),('ć','c'),('ń','n'),('ś','s'),('ż','z'),('ł','l'),('ß','s'),('“','"'),('”','"'),('„','"'),('‘',"'"),('’',"'"),('‚',"'"),('–','-'),('—','-'),('«','"'),('»','"'),('·','.'),('°','.'),('€','e'),('£','l'),('©','c'),('×','x'),('→','>'),('←','<')]
def ch(c): return '22X' if c=='"' else '27X' if c=="'" else '"%s"'%c
L=['U(%d, %s)'%(ord(a),ch(b)) for a,b in pairs]; body=';\n    '.join('; '.join(L[i:i+10]) for i in range(0,len(L),10))
rep('  PROCEDURE InitHits;','''  PROCEDURE U(cp: INTEGER; plain: CHAR); BEGIN uc[nuc] := cp; ub[nuc] := plain; INC(nuc) END U;

  PROCEDURE InitLetters;   (* the letters above 137; the first two are DOTS and BULLET *)
  BEGIN nuc := 138;
    %s
  END InitLetters;

  PROCEDURE InitHits;'''%body)
open('/home/claude/w5/pix/Nora50.Mod','w').write(s)
