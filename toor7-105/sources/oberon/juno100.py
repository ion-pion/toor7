# juno100.py (called by patch100.py): Juno on Toor7: the films of the stick (/FILMS), in Fairies6 with the other three
f=P+'Fairies6.Mod'
r(f,'(* THE FAIRIES 6 (23 Dec 2026, Toor7-90): three fairies','(* Toor7-100 (25 Dec 2026): a fourth one: JUNO, the films of the stick (/FILMS: .mp4 .m4v .mov), on the screen of Film1.\n   THE FAIRIES 6 (23 Dec 2026, Toor7-90): three fairies')
r(f,'Song1, Synth9, CriS1;','Song1, Synth9, CriS1, Film1;')
r(f,'Music* = 0; Pictures* = 1; Books* = 2;','Music* = 0; Pictures* = 1; Books* = 2; Films* = 3;')
r(f,'path: ARRAY 3, MI, 128 OF CHAR; size: ARRAY 3, MI OF INTEGER; cnt, sel, scroll: ARRAY 3 OF INTEGER; scanned: ARRAY 3 OF BOOLEAN;','path: ARRAY 4, MI, 128 OF CHAR; size: ARRAY 4, MI OF INTEGER; cnt, sel, scroll: ARRAY 4 OF INTEGER; scanned: ARRAY 4 OF BOOLEAN;')
r(f,'    ELSIF Ends(s, ".txt") THEN r := Books\n','    ELSIF Ends(s, ".txt") THEN r := Books\n    ELSIF Ends(s, ".mp4") OR Ends(s, ".m4v") OR Ends(s, ".mov") OR Ends(s, ".m4a") THEN r := Films\n')
r(f,'''    ELSE Folder(f, "/BOOKS", TRUE); Folder(f, "/PIXIPOGO", FALSE)''','''    ELSIF f = Films THEN Folder(f, "/FILMS", TRUE); Folder(f, "/MOVIES", TRUE); Folder(f, "/MUSIC", TRUE); Folder(f, "/SHARED", FALSE); Folder(f, "/DCIM", TRUE); Folder(f, "/PIXIPOGO", FALSE)
    ELSE Folder(f, "/BOOKS", TRUE); Folder(f, "/PIXIPOGO", FALSE)''')
r(f,'ELSIF f = Pictures THEN k := 16 ELSE k := 19 END;','ELSIF f = Pictures THEN k := 16 ELSIF f = Films THEN k := 20 ELSE k := 19 END;')
r(f,'''  (* ---------- for the desk ---------- *)''','''  (* ---------- JUNO ---------- *)

  PROCEDURE PlayFilm*(VAR p: ARRAY OF CHAR);
    VAR s: ARRAY 130 OF CHAR;
  BEGIN Title(p, s, 100); Film1.Open(p, s)
  END PlayFilm;

  PROCEDURE WantFilm*(VAR p: ARRAY OF CHAR); BEGIN Copy(p, wantF) END WantFilm;   (* COBWEB: it begins when Juno is on the screen *)

  PROCEDURE JuFrame(isDown: BOOLEAN; x, y: INTEGER): INTEGER;
    VAR r, row, cx: INTEGER; s: ARRAY 130 OF CHAR;
  BEGIN
    r := 0; IF wantF[0] # 0X THEN PlayFilm(wantF); wantF[0] := 0X END;
    IF Film1.On() THEN IF Film1.Frame(isDown, x, y, W, H) THEN down := TRUE; moved := TRUE END END;
    IF ~Film1.On() THEN
      IF Finger(Films, isDown, x, y, row) THEN
        IF Desk6.IsHome(y0) THEN r := -1 ELSIF row >= 0 THEN sel[Films] := row; PlayFilm(path[Films, row]) ELSIF (x0 > LW) & (cnt[Films] > 0) & (y0 < H - 92) THEN PlayFilm(path[Films, sel[Films]]) END
      END;
      OllGL6.Begin(Desk6.bg); s[0] := 0X; List(Films, s);
      IF cnt[Films] = 0 THEN Nothing("NO FILMS HERE YET", "FROM THE PHONE: TOOR7.LOCAL/FILES")
      ELSE
        cx := LW + 16 + (W - LW - 40) DIV 2; OllGL6.Round2D(LW + 16, TOP, W - LW - 40, H - 92 - TOP, 16, Desk6.surface);
        OllGL6.Circle2D(cx, H DIV 2 - 40, 56, Desk6.Accent()); OllGL6.Triangle2D(cx - 18, H DIV 2 - 70, cx - 18, H DIV 2 - 10, cx + 32, H DIV 2 - 40, Desk6.dark);
        Title(path[Films, sel[Films]], s, (W - LW - 80) DIV 12); Desk6.Centre(cx, H DIV 2 + 44, s, 2, Desk6.text); Desk6.Centre(cx, H DIV 2 + 76, "MP4: H.264 PICTURES, AAC OR MP3 SOUND", 2, Desk6.muted)
      END;
      s[0] := 0X; AddN(s, cnt[Films]); IF cnt[Films] = 1 THEN Add(s, " FILM") ELSE Add(s, " FILMS") END; Desk6.Header("JUNO", s); Foot("UP DOWN CHOOSE   ENTER PLAYS", "SPACE PAUSES   LEFT RIGHT 10 S   ESC CLOSES"); OllGL6.Show
    END
    RETURN r
  END JuFrame;

  (* ---------- for the desk ---------- *)''')
r(f,'ELSIF f = Pictures THEN r := IrFrame(isDown, x, y) ELSE','ELSIF f = Pictures THEN r := IrFrame(isDown, x, y) ELSIF f = Films THEN r := JuFrame(isDown, x, y) ELSE')
r(f,'''    ELSIF reading THEN
      IF k = 1111''','''    ELSIF f = Films THEN
      IF Film1.On() THEN IF k = 1111 THEN Film1.Close ELSIF Film1.Key(k) THEN END
      ELSIF (k = ENTER) OR (k = 32) THEN IF cnt[Films] > 0 THEN PlayFilm(path[Films, sel[Films]]) END ELSE r := MoveKey(Films, k) END
    ELSIF reading THEN
      IF k = 1111''')
r(f,'PROCEDURE Leave*; BEGIN IF reading THEN Keep END END Leave;','PROCEDURE Leave*; BEGIN IF reading THEN Keep END; Film1.Close END Leave;')
r(f,'cnt[2] := 0; sel[0]','cnt[2] := 0; cnt[3] := 0; sel[3] := 0; scroll[3] := 0; scanned[3] := FALSE; sel[0]')
r(P+'CubN58.Mod','ELSIF s = BOOKS THEN r := Fairies6.Books END END','ELSIF s = BOOKS THEN r := Fairies6.Books ELSIF s = VIDEO THEN r := Fairies6.Films END END')
r(P+'Files14.Mod','IF Fairies6.KindOf(nm) = Fairies6.Music THEN Fairies6.PlaySong(cmd); r := 16 ELSE','IF Fairies6.KindOf(nm) = Fairies6.Music THEN Fairies6.PlaySong(cmd); r := 16 ELSIF Fairies6.KindOf(nm) = Fairies6.Films THEN Fairies6.WantFilm(cmd); r := 18 ELSE')
r(f,'    down, moved: BOOLEAN; x0, y0, s0: INTEGER;','    down, moved: BOOLEAN; x0, y0, s0: INTEGER; wantF: ARRAY 128 OF CHAR;   (* Toor7-100: a film to begin *)')
r(f,'BEGIN\n  W := 1; H := 1; LW := 1;','BEGIN\n  wantF[0] := 0X; W := 1; H := 1; LW := 1;')
