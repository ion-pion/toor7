MODULE Fairies6;  (* Toor7-100 (25 Dec 2026): a fourth one: JUNO, the films of the stick (/FILMS: .mp4 .m4v .mov), on the screen of Film1.
   THE FAIRIES 6 (23 Dec 2026, Toor7-90): three fairies that were only sketched on bare metal, because the phone did their work,
     now built for Toor7 alone. What they show is what is on the stick, no import:
       PHILOMEL      music:    /MUSIC      .mp3 .wav .cri      the voice is Song1; the cube shines with the music
       IRIS          pictures: /PICTURES   .jpg .png .gif .webp         the eye is Pic6
       PEASEBLOSSOM  books:    /BOOKS      .txt                an open book, two pages; it opens where it was left
     (and /DOWNLOAD, /PIXIPOGO, one folder deeper too.) On a phone the old ones (Fairies5) stay.
     Everything works from the keyboard: arrows, Enter, Space, Page Up, Page Down, Esc (see Key).
     Pion & Claude, 23.12.2026 *)

  IMPORT Math, Clock, Screen, File, Mesh8, Graphics1, Text1, OllGL6, OllGL7, Desk6, Pic6, Song1, Synth9, CriS1, Film1;

  CONST
    Music* = 0; Pictures* = 1; Books* = 2; Films* = 3;
    MI = 300; RH = 44; TOP = 112; SLOT = 50;
    BT = 3000000; MP = 30000; NM = 40;
    ENTER = 1066; UP = 1019; DOWN = 1020; LEFT = 1021; RIGHT = 1022; HOME = 1122; END0 = 1123; PGUP = 1092; PGDN = 1093;

  VAR
    W, H, LW: INTEGER;
    path: ARRAY 4, MI, 128 OF CHAR; size: ARRAY 4, MI OF INTEGER; cnt, sel, scroll: ARRAY 4 OF INTEGER; scanned: ARRAY 4 OF BOOLEAN;
    down, moved: BOOLEAN; x0, y0, s0: INTEGER; wantF: ARRAY 128 OF CHAR;   (* Toor7-100: a film to begin *)
    (* PHILOMEL *)
    song: ARRAY 128 OF CHAR; msg: ARRAY 60 OF CHAR; tEnd: INTEGER; ended: BOOLEAN; yaw: REAL; tFrame: INTEGER;
    (* IRIS *)
    shown, wanted: INTEGER; tWant: INTEGER; pw, ph: INTEGER; full: BOOLEAN; say: ARRAY 60 OF CHAR; told: BOOLEAN;
    (* PEASEBLOSSOM *)
    text: ARRAY BT OF CHAR; tn: INTEGER; pageAt: ARRAY MP OF INTEGER; np, page, big, cols, rows: INTEGER; reading, dirty: BOOLEAN; book: ARRAY 128 OF CHAR;
    markName: ARRAY NM, 128 OF CHAR; markAt: ARRAY NM OF INTEGER; nm: INTEGER;

  (* ---------- words ---------- *)

  PROCEDURE Len(VAR s: ARRAY OF CHAR): INTEGER;
    VAR n: INTEGER;
  BEGIN n := 0; WHILE (n < LEN(s)) & (s[n] # 0X) DO INC(n) END
    RETURN n
  END Len;

  PROCEDURE Copy(VAR s, d: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) & (i < LEN(d) - 1) DO d[i] := s[i]; INC(i) END; d[i] := 0X
  END Copy;

  PROCEDURE Add(VAR s: ARRAY OF CHAR; t: ARRAY OF CHAR);
    VAR i, k: INTEGER;
  BEGIN k := Len(s); i := 0; WHILE (i < LEN(t)) & (t[i] # 0X) & (k < LEN(s) - 1) DO s[k] := t[i]; INC(k); INC(i) END; s[k] := 0X
  END Add;

  PROCEDURE AddN(VAR s: ARRAY OF CHAR; n: INTEGER);
    VAR d: ARRAY 12 OF CHAR; k, j: INTEGER;
  BEGIN k := 0; IF n < 0 THEN n := 0 END; REPEAT d[k] := CHR(48 + n MOD 10); n := n DIV 10; INC(k) UNTIL n = 0;
    j := Len(s); WHILE (k > 0) & (j < LEN(s) - 1) DO DEC(k); s[j] := d[k]; INC(j) END; s[j] := 0X
  END AddN;

  PROCEDURE AddTime(VAR s: ARRAY OF CHAR; ms: INTEGER);
  BEGIN ms := ms DIV 1000; AddN(s, ms DIV 60); Add(s, ":"); IF ms MOD 60 < 10 THEN Add(s, "0") END; AddN(s, ms MOD 60)
  END AddTime;

  PROCEDURE Same(VAR a, b: ARRAY OF CHAR): BOOLEAN;
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(a) - 1) & (i < LEN(b) - 1) & (a[i] # 0X) & (a[i] = b[i]) DO INC(i) END
    RETURN a[i] = b[i]
  END Same;

  PROCEDURE Ends(VAR s: ARRAY OF CHAR; e: ARRAY OF CHAR): BOOLEAN;
    VAR n, m, j: INTEGER; c: CHAR; ok: BOOLEAN;
  BEGIN n := Len(s); m := 0; WHILE (m < LEN(e)) & (e[m] # 0X) DO INC(m) END; ok := n > m;
    FOR j := 0 TO m - 1 DO IF ok THEN c := s[n - m + j]; IF (c >= "A") & (c <= "Z") THEN c := CHR(ORD(c) + 32) END; IF c # e[j] THEN ok := FALSE END END END
    RETURN ok
  END Ends;

  PROCEDURE KindOf*(VAR s: ARRAY OF CHAR): INTEGER;   (* which of the three opens file s; -1 = none *)
    VAR r: INTEGER;
  BEGIN r := -1;
    IF Song1.Knows(s) # 0 THEN r := Music
    ELSIF Ends(s, ".jpg") OR Ends(s, ".jpeg") OR Ends(s, ".png") OR Ends(s, ".gif") OR Ends(s, ".webp") THEN r := Pictures
    ELSIF Ends(s, ".txt") THEN r := Books
    ELSIF Ends(s, ".mp4") OR Ends(s, ".m4v") OR Ends(s, ".mov") OR Ends(s, ".m4a") THEN r := Films
    END
    RETURN r
  END KindOf;

  PROCEDURE Fold*(VAR s: ARRAY OF CHAR);   (* the letters of the screen are A..Z: a with a hat or a tail is shown as a (names come in UTF-8) *)
    VAR i, k, u: INTEGER; c: CHAR; lat: ARRAY 65 OF CHAR;
  BEGIN lat := "AAAAAAACEEEEIIIIDNOOOOOxOUUUUYTsaaaaaaaceeeeiiiidnooooo-ouuuuyty"; i := 0; k := 0;   (* U+00C0 .. U+00FF *)
    WHILE (i < LEN(s) - 1) & (s[i] # 0X) DO
      u := ORD(s[i]); INC(i);
      IF u >= 0C0H THEN
        IF u < 0E0H THEN u := u MOD 20H ELSIF u < 0F0H THEN u := u MOD 10H ELSE u := u MOD 8 END;
        WHILE (i < LEN(s) - 1) & (ORD(s[i]) >= 80H) & (ORD(s[i]) < 0C0H) DO u := u * 40H + ORD(s[i]) MOD 40H; INC(i) END;
        IF (u >= 0C0H) & (u < 100H) THEN c := lat[u - 0C0H]
        ELSIF (u >= 100H) & (u <= 105H) THEN c := "a" ELSIF (u = 218H) OR (u = 219H) OR (u = 15EH) OR (u = 15FH) OR (u = 160H) OR (u = 161H) THEN c := "s"
        ELSIF (u = 21AH) OR (u = 21BH) OR (u = 162H) OR (u = 163H) THEN c := "t" ELSIF (u = 2018H) OR (u = 2019H) THEN c := "'" ELSIF (u = 2013H) OR (u = 2014H) THEN c := "-"
        ELSE c := "?" END
      ELSE c := CHR(u) END;
      s[k] := c; INC(k)
    END;
    s[k] := 0X
  END Fold;

  PROCEDURE Title(VAR p, s: ARRAY OF CHAR; most: INTEGER);   (* the name of a file, without folders and ending *)
    VAR i, a, z: INTEGER;
  BEGIN a := 0; z := Len(p); FOR i := 0 TO z - 1 DO IF p[i] = "/" THEN a := i + 1 END END;
    i := z; WHILE (i > a) & (p[i] # ".") DO DEC(i) END; IF i > a THEN z := i END;
    IF z - a > most THEN z := a + most END; i := 0; WHILE (a + i < z) & (i < LEN(s) - 1) DO s[i] := p[a + i]; INC(i) END; s[i] := 0X;
    FOR a := 0 TO i - 1 DO IF s[a] = "_" THEN s[a] := " " END END; Fold(s)
  END Title;

  (* ---------- what is on the stick ---------- *)

  PROCEDURE Folder(f: INTEGER; dir: ARRAY OF CHAR; deeper: BOOLEAN);
    VAR k, r, i: INTEGER; nm0: ARRAY 100 OF CHAR; p, sub: ARRAY 128 OF CHAR;
  BEGIN k := 0; r := Mesh8.Entry(dir, 0, nm0);
    WHILE (r # -1) & (k < 2000) DO
      IF (r # -2) & (nm0[0] # ".") THEN
        p[0] := 0X; Add(p, dir); Add(p, "/"); Add(p, nm0);
        IF ODD(r) THEN IF deeper THEN Copy(p, sub); Folder(f, sub, FALSE) END
        ELSIF (KindOf(p) = f) & (cnt[f] < MI) & (Len(p) < 126) & ((f # Books) OR (p[1] # "P") OR (r > 40000)) THEN   (* the short .txt of PIXIPOGO are not books *)
          i := 0; WHILE (i < cnt[f]) & ~Same(path[f, i], p) DO INC(i) END;
          IF i = cnt[f] THEN Copy(p, path[f, i]); size[f, i] := r DIV 2; INC(cnt[f]) END
        END
      END;
      INC(k); r := Mesh8.Entry(dir, k, nm0)
    END
  END Folder;

  PROCEDURE Less(VAR a, b: ARRAY OF CHAR): BOOLEAN;   (* in the order of the letters, large and small the same *)
    VAR i, x, y: INTEGER;
  BEGIN i := -1; REPEAT INC(i); x := ORD(a[i]); y := ORD(b[i]); IF (x >= 97) & (x <= 122) THEN x := x - 32 END; IF (y >= 97) & (y <= 122) THEN y := y - 32 END UNTIL (x # y) OR (x = 0)
    RETURN x < y
  END Less;

  PROCEDURE Sort(f: INTEGER);
    VAR i, j, z: INTEGER; p: ARRAY 128 OF CHAR;
  BEGIN
    FOR i := 1 TO cnt[f] - 1 DO
      Copy(path[f, i], p); z := size[f, i]; j := i;
      WHILE (j > 0) & Less(p, path[f, j - 1]) DO Copy(path[f, j - 1], path[f, j]); size[f, j] := size[f, j - 1]; DEC(j) END;
      Copy(p, path[f, j]); size[f, j] := z
    END
  END Sort;

  PROCEDURE Scan(f: INTEGER);
  BEGIN cnt[f] := 0;
    IF f = Music THEN Folder(f, "/MUSIC", TRUE); Folder(f, "/PIXIPOGO", FALSE)
    ELSIF f = Pictures THEN Folder(f, "/PICTURES", TRUE); Folder(f, "/DCIM", TRUE); Folder(f, "/PIXIPOGO", FALSE)
    ELSIF f = Films THEN Folder(f, "/FILMS", TRUE); Folder(f, "/MOVIES", TRUE); Folder(f, "/MUSIC", TRUE); Folder(f, "/SHARED", FALSE); Folder(f, "/DCIM", TRUE); Folder(f, "/PIXIPOGO", FALSE)
    ELSE Folder(f, "/BOOKS", TRUE); Folder(f, "/PIXIPOGO", FALSE)
    END;
    Folder(f, "/DOWNLOAD", TRUE); Sort(f);
    IF sel[f] >= cnt[f] THEN sel[f] := cnt[f] - 1 END; IF sel[f] < 0 THEN sel[f] := 0 END; scanned[f] := TRUE
  END Scan;

  (* ---------- the list, the same for all three ---------- *)

  PROCEDURE See(f: INTEGER);   (* the chosen row stays in sight *)
    VAR hh: INTEGER;
  BEGIN hh := H - 92 - TOP;
    IF sel[f] * RH + scroll[f] < 0 THEN scroll[f] := -sel[f] * RH ELSIF (sel[f] + 1) * RH + scroll[f] > hh THEN scroll[f] := hh - (sel[f] + 1) * RH END
  END See;

  PROCEDURE Move(f, d: INTEGER);
  BEGIN sel[f] := sel[f] + d; IF sel[f] >= cnt[f] THEN sel[f] := cnt[f] - 1 END; IF sel[f] < 0 THEN sel[f] := 0 END; See(f)
  END Move;

  PROCEDURE MoveKey(f, k: INTEGER): BOOLEAN;
    VAR r: BOOLEAN;
  BEGIN r := TRUE;
    IF k = UP THEN Move(f, -1) ELSIF k = DOWN THEN Move(f, 1) ELSIF k = PGUP THEN Move(f, -10) ELSIF k = PGDN THEN Move(f, 10)
    ELSIF k = HOME THEN Move(f, -MI) ELSIF k = END0 THEN Move(f, MI) ELSE r := FALSE END
    RETURN r
  END MoveKey;

  PROCEDURE Finger(f: INTEGER; isDown: BOOLEAN; x, y: INTEGER; VAR row: INTEGER): BOOLEAN;   (* TRUE = a tap (at x0, y0); row = the row under it or -1 *)
    VAR r: BOOLEAN; lim: INTEGER;
  BEGIN r := FALSE; row := -1; lim := H - 92 - TOP - cnt[f] * RH; IF lim > 0 THEN lim := 0 END;
    IF isDown & ~down THEN down := TRUE; moved := FALSE; x0 := x; y0 := y; s0 := scroll[f]
    ELSIF isDown THEN IF ABS(y - y0) > 14 THEN moved := TRUE END; IF moved & (x0 < LW) & (y0 >= TOP) THEN scroll[f] := s0 + y - y0 END
    ELSIF down THEN down := FALSE; r := ~moved;
      IF r & (x0 < LW) & (y0 >= TOP) & (y0 < H - 92) THEN row := (y0 - TOP - scroll[f]) DIV RH; IF row >= cnt[f] THEN row := -1 END END
    END;
    IF scroll[f] > 0 THEN scroll[f] := 0 ELSIF scroll[f] < lim THEN scroll[f] := lim END
    RETURN r
  END Finger;

  PROCEDURE List(f: INTEGER; VAR now: ARRAY OF CHAR);   (* now = the one that is open *)
    VAR i, yy, k, c, w0: INTEGER; s: ARRAY 64 OF CHAR;
  BEGIN
    w0 := (LW - 210) DIV 12;
    FOR i := 0 TO cnt[f] - 1 DO
      yy := TOP + scroll[f] + i * RH;
      IF (yy > TOP - RH) & (yy < H - 80) THEN
        IF i = sel[f] THEN OllGL6.Round2D(16, yy, LW - 16, RH - 4, 12, Desk6.surface2) END;
        c := Desk6.text; IF Same(path[f, i], now) THEN c := Desk6.Accent() END;
        IF f = Music THEN k := 18 ELSIF f = Pictures THEN k := 16 ELSIF f = Films THEN k := 20 ELSE k := 19 END;
        Desk6.Glyph(k, 26, yy + 4, 32); Title(path[f, i], s, w0); OllGL6.Text2D(72, yy + 13, s, 2, c);
        s[0] := 0X; IF size[f, i] >= 1048576 THEN AddN(s, size[f, i] DIV 1048576); Add(s, "."); AddN(s, size[f, i] MOD 1048576 * 10 DIV 1048576); Add(s, " MB") ELSE AddN(s, (size[f, i] + 1023) DIV 1024); Add(s, " KB") END;
        Desk6.Right(LW - 16, yy + 13, s, 2, Desk6.muted)
      END
    END;
    OllGL6.Rect2D(0, 0, W, TOP - 6, Desk6.bg)
  END List;

  PROCEDURE Nothing(a, b: ARRAY OF CHAR);
  BEGIN Desk6.Centre(LW DIV 2, TOP + 80, a, 2, Desk6.text); Desk6.Centre(LW DIV 2, TOP + 116, b, 2, Desk6.muted); Desk6.Centre(LW DIV 2, TOP + 146, "OR PUT THEM THERE YOURSELF, THEN COME BACK", 2, Desk6.muted)
  END Nothing;

  PROCEDURE Foot(a, b: ARRAY OF CHAR);   (* the bar at the bottom, with what the keys do *)
  BEGIN Desk6.Bottom; Desk6.Hints(a, b)
  END Foot;

  PROCEDURE Button(x, y, w: INTEGER; s: ARRAY OF CHAR; on: BOOLEAN);
  BEGIN IF on THEN OllGL6.Round2D(x, y, w, 46, 23, Desk6.Accent()); Desk6.Centre(x + w DIV 2, y + 16, s, 2, Desk6.dark)
    ELSE OllGL6.Round2D(x, y, w, 46, 23, Desk6.surface2); Desk6.Centre(x + w DIV 2, y + 16, s, 2, Desk6.text) END
  END Button;

  (* ---------- PHILOMEL ---------- *)

  PROCEDURE PlaySong*(VAR p: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN
    Copy(p, song); msg[0] := 0X; ended := FALSE;
    FOR i := 0 TO cnt[Music] - 1 DO IF Same(path[Music, i], song) THEN sel[Music] := i; See(Music) END END;
    IF Song1.Open(song) THEN Song1.Play ELSE Add(msg, Song1.why) END
  END PlaySong;

  PROCEDURE StepSong(d: INTEGER);
    VAR i, k: INTEGER;
  BEGIN IF ~scanned[Music] THEN Scan(Music) END;
    IF cnt[Music] > 0 THEN k := -1; FOR i := 0 TO cnt[Music] - 1 DO IF Same(path[Music, i], song) THEN k := i END END;
      IF k < 0 THEN k := sel[Music] ELSE k := (k + d + cnt[Music]) MOD cnt[Music] END; PlaySong(path[Music, k]) END
  END StepSong;

  PROCEDURE Toggle;
  BEGIN IF Song1.state = Song1.Plays THEN Song1.Pause ELSIF (Song1.state = Song1.Paused) OR (Song1.kind # 0) & (Song1.state = Song1.Stopped) THEN Song1.Play
    ELSIF Song1.state = Song1.Ended THEN Song1.Seek(0); Song1.Play ELSE StepSong(0) END
  END Toggle;

  PROCEDURE Tick*;   (* every frame, on every screen: the file is read on; after a song, the next one *)
  BEGIN Song1.Work;
    IF Song1.state = Song1.Ended THEN
      IF ~ended THEN ended := TRUE; tEnd := Clock.Ms() ELSIF Clock.Ms() - tEnd > 1800 THEN ended := FALSE; StepSong(1) END
    END
  END Tick;

  PROCEDURE Playing*(VAR s: ARRAY OF CHAR): BOOLEAN;   (* for the card of HOME *)
  BEGIN IF Song1.state = Song1.Plays THEN Title(song, s, 24) ELSE s[0] := 0X END
    RETURN s[0] # 0X
  END Playing;

  PROCEDURE Cube;   (* on the right: the 343 nodes, lit by the music *)
    VAR x, y, z, t, cr, cg, cb: INTEGER; g, r, cx, cy, ex, ey, ez, rx, rz: REAL;
  BEGIN
    t := Clock.Ms(); IF t - tFrame < 200 THEN yaw := yaw + FLT(t - tFrame) * 0.00025 END; tFrame := t;
    r := 21.0; ex := r * 0.93 * Math.cos(yaw); ez := r * 0.93 * Math.sin(yaw); ey := r * 0.37; rx := Math.sin(yaw); rz := -Math.cos(yaw);   (* rx, rz: to the right of the eye *)
    cx := -(FLT(W * 3 DIV 4 - W DIV 2)) * 19.6 / FLT(H); cy := -(FLT(H DIV 2 - (TOP + (H - 300 - TOP) DIV 2))) * 19.6 / FLT(H);
    IF Desk6.Wide() THEN OllGL6.Camera(ex, ey, ez, 0.0, 0.0, 0.0, 34.0); OllGL6.View(LW + 10, TOP - 14, W - LW - 20, H - 270 - TOP) ELSE OllGL6.Camera(ex + rx * cx, ey + cy, ez + rz * cx, rx * cx, cy, rz * cx, 50.0) END; OllGL6.Light(0.55);
    FOR z := 0 TO 6 DO
      IF z = 0 THEN cr := 235; cg := 50; cb := 60 ELSIF z = 1 THEN cr := 255; cg := 110; cb := 10 ELSIF z = 2 THEN cr := 235; cg := 175; cb := 25   (* low = red, high = violet *)
      ELSIF z = 3 THEN cr := 170; cg := 215; cb := 70 ELSIF z = 4 THEN cr := 70; cg := 220; cb := 160 ELSIF z = 5 THEN cr := 75; cg := 180; cb := 245 ELSE cr := 160; cg := 120; cb := 255 END;
      FOR y := 0 TO 6 DO FOR x := 0 TO 6 DO
      g := Song1.Glow(x + 7 * y + 49 * z);
      IF g > 0.04 THEN OllGL6.Cube(FLT(x - 3), FLT(y - 3), FLT(z - 3), 0.30 + 0.5 * g, OllGL6.RGB(50 + FLOOR(g * FLT(cr - 50)), 40 + FLOOR(g * FLT(cg - 40)), 70 + FLOOR(g * FLT(cb - 70))))
      ELSE OllGL6.Cube(FLT(x - 3), FLT(y - 3), FLT(z - 3), 0.28, OllGL6.RGB(50 + x * 10, 40 + y * 8, 80 + z * 14))
      END
    END END END
  END Cube;

  PROCEDURE PhFrame(isDown: BOOLEAN; x, y: INTEGER): INTEGER;
    VAR r, row, bx, bw, px, d, p: INTEGER; s: ARRAY 130 OF CHAR; t: ARRAY 60 OF CHAR;
  BEGIN
    r := 0; bx := LW + 24; bw := W - bx - 24;
    IF Finger(Music, isDown, x, y, row) THEN
      IF Desk6.IsHome(y0) THEN r := -1
      ELSIF row >= 0 THEN sel[Music] := row; IF Same(path[Music, row], song) & (Song1.kind # 0) THEN Toggle ELSE PlaySong(path[Music, row]) END
      ELSIF x0 >= bx THEN
        IF (y0 >= H - 150) & (y0 < H - 92) THEN
          px := (x0 - bx) * 10 DIV bw;
          IF px < 2 THEN StepSong(-1) ELSIF px < 5 THEN Toggle ELSIF px < 7 THEN StepSong(1) ELSE Song1.SetVolume(((x0 - bx) * 100 DIV bw - 72) * 100 DIV 26) END
        ELSIF (y0 >= H - 190) & (y0 < H - 156) THEN Song1.Seek(FLOOR(FLT(x0 - bx) / FLT(bw) * FLT(Song1.Dur())))
        END
      END
    END;
    OllGL6.Begin(Desk6.bg); Cube;
    List(Music, song); IF cnt[Music] = 0 THEN Nothing("NO MUSIC HERE YET", "SEND SONGS FROM THE PHONE: TOOR7.LOCAL/FILES (FOLDER MUSIC)") END;
    IF song[0] # 0X THEN
      IF (Song1.kind = Song1.Cri) & (CriS1.title[0] # 0X) THEN s[0] := 0X; Add(s, CriS1.title); IF CriS1.by[0] # 0X THEN Add(s, " . "); Add(s, CriS1.by) END ELSE Title(song, s, bw DIV 12) END
    ELSE s := "CHOOSE A SONG" END;
    s[bw DIV 12] := 0X;
    IF Len(s) * 18 <= bw THEN Desk6.Centre(bx + bw DIV 2, H - 262, s, 3, Desk6.text) ELSE Desk6.Centre(bx + bw DIV 2, H - 258, s, 2, Desk6.text) END;
    IF msg[0] # 0X THEN Desk6.Centre(bx + bw DIV 2, H - 230, msg, 2, Desk6.red)
    ELSE Song1.Words(s); s[bw DIV 6] := 0X; IF Len(s) * 12 <= bw THEN Desk6.Centre(bx + bw DIV 2, H - 230, s, 2, Desk6.Accent()) ELSE Desk6.Centre(bx + bw DIV 2, H - 226, s, 1, Desk6.Accent()) END END;
    p := Song1.Pos(); d := Song1.Dur(); t[0] := 0X; AddTime(t, p); OllGL6.Text2D(bx, H - 206, t, 2, Desk6.muted);
    t[0] := 0X; IF d > 0 THEN AddTime(t, d) END; Desk6.Right(bx + bw, H - 206, t, 2, Desk6.muted);
    OllGL6.Round2D(bx, H - 180, bw, 12, 6, Desk6.surface2);
    IF d > 0 THEN px := FLOOR(FLT(p) / FLT(d) * FLT(bw)); IF px > bw THEN px := bw END; OllGL6.Round2D(bx, H - 180, px + 12, 12, 6, Desk6.Accent()); OllGL6.Circle2D(bx + px + 4, H - 174, 11, Desk6.text) END;
    Button(bx, H - 146, bw * 2 DIV 10 - 10, "PREV", FALSE);
    IF Song1.state = Song1.Plays THEN Button(bx + bw * 2 DIV 10, H - 146, bw * 3 DIV 10 - 10, "PAUSE", TRUE) ELSE Button(bx + bw * 2 DIV 10, H - 146, bw * 3 DIV 10 - 10, "PLAY", TRUE) END;
    Button(bx + bw * 5 DIV 10, H - 146, bw * 2 DIV 10 - 10, "NEXT", FALSE);
    px := bw * 26 DIV 100; OllGL6.Write2D(bx + bw * 72 DIV 100, H - 147, "VOLUME", 10, Desk6.muted); OllGL6.Round2D(bx + bw * 72 DIV 100, H - 126, px, 10, 5, Desk6.surface2);
    OllGL6.Round2D(bx + bw * 72 DIV 100, H - 126, px * Song1.volume DIV 100 + 10, 10, 5, Desk6.green);
    t[0] := 0X; AddN(t, cnt[Music]); Add(t, " SONGS . MUSIC"); Desk6.Header("PHILOMEL", t);
    Foot("ENTER PLAYS   SPACE PAUSES   N P NEXT PREV", "LEFT RIGHT 10 S   + - VOLUME   ESC DESK");
    OllGL6.Show
    RETURN r
  END PhFrame;

  (* ---------- IRIS ---------- *)

  PROCEDURE LoadPicture(i: INTEGER);
    VAR k: INTEGER;
  BEGIN shown := i; pw := 0; say[0] := 0X;
    IF (i >= 0) & (i < cnt[Pictures]) THEN
      IF Pic6.Load(path[Pictures, i], W) THEN
        OllGL7.Pixelated(FALSE); OllGL7.BeginTexture(SLOT, Pic6.cw, Pic6.ch); FOR k := 0 TO Pic6.cw * Pic6.ch - 1 DO OllGL7.TexturePixel(Pic6.pix[k]) END; OllGL7.EndTexture;
        pw := Pic6.cw; ph := Pic6.ch
      ELSE Add(say, Pic6.why); IF say[0] = 0X THEN Add(say, "I CANNOT READ IT") END
      END
    END
  END LoadPicture;

  PROCEDURE Put(x, y, w, h: INTEGER);   (* the picture, as big as it fits, in the middle *)
    VAR l, t: INTEGER;
  BEGIN
    IF pw > 0 THEN
      l := w; t := FLOOR(FLT(w) * FLT(ph) / FLT(pw)); IF t > h THEN t := h; l := FLOOR(FLT(h) * FLT(pw) / FLT(ph)) END;
      IF (l > 3 * pw) & (pw > 0) THEN l := 3 * pw; t := 3 * ph END; IF l < 1 THEN l := 1 END; IF t < 1 THEN t := 1 END;
      OllGL7.Picture2D(x + (w - l) DIV 2, y + (h - t) DIV 2, l, t, SLOT)
    ELSIF say[0] # 0X THEN Desk6.Centre(x + w DIV 2, y + h DIV 2, say, 2, Desk6.red)
    ELSE Desk6.Centre(x + w DIV 2, y + h DIV 2, "OPENING ...", 2, Desk6.muted)
    END
  END Put;

  PROCEDURE IrFrame(isDown: BOOLEAN; x, y: INTEGER): INTEGER;
    VAR r, row: INTEGER; s: ARRAY 130 OF CHAR;
  BEGIN
    r := 0;
    IF full THEN
      IF Finger(Pictures, isDown, x, y, row) THEN IF x0 < W DIV 4 THEN Move(Pictures, -1) ELSIF x0 > W * 3 DIV 4 THEN Move(Pictures, 1) ELSE full := FALSE END END
    ELSIF Finger(Pictures, isDown, x, y, row) THEN
      IF Desk6.IsHome(y0) THEN r := -1 ELSIF row >= 0 THEN IF row = sel[Pictures] THEN full := TRUE ELSE sel[Pictures] := row END ELSIF (x0 > LW) & (cnt[Pictures] > 0) THEN full := TRUE END
    END;
    IF cnt[Pictures] > 0 THEN
      IF sel[Pictures] # wanted THEN wanted := sel[Pictures]; tWant := Clock.Ms(); told := FALSE END;
      IF (wanted # shown) & told & (full OR (Clock.Ms() - tWant > 250)) THEN LoadPicture(wanted) END;
      IF wanted # shown THEN told := TRUE; pw := 0; say[0] := 0X END   (* one frame says OPENING, the next one opens *)
    END;
    OllGL6.Begin(Desk6.bg);
    IF full THEN OllGL6.Rect2D(0, 0, W, H, Desk6.dark); Put(0, 0, W, H - 34); Title(path[Pictures, sel[Pictures]], s, 60); Desk6.Centre(W DIV 2, H - 24, s, 2, Desk6.muted)
    ELSE
      List(Pictures, path[Pictures, 0]); IF cnt[Pictures] = 0 THEN Nothing("NO PICTURES HERE YET", "SEND THEM FROM THE PHONE: TOOR7.LOCAL/FILES (FOLDER PICTURES)")
      ELSE OllGL6.Round2D(LW + 16, TOP, W - LW - 40, H - 92 - TOP, 16, Desk6.surface); Put(LW + 28, TOP + 12, W - LW - 64, H - 150 - TOP);
        IF pw > 0 THEN s[0] := 0X; AddN(s, Pic6.W); Add(s, " X "); AddN(s, Pic6.H); Desk6.Centre(LW + (W - LW) DIV 2, H - 118, s, 2, Desk6.muted) END
      END;
      s[0] := 0X; AddN(s, cnt[Pictures]); Add(s, " PICTURES . IMAGES"); Desk6.Header("IRIS", s); Foot("UP DOWN CHOOSE   ENTER FILLS THE SCREEN", "LEFT RIGHT THE NEXT ONE   ESC DESK")
    END;
    OllGL6.Show
    RETURN r
  END IrFrame;

  (* ---------- PEASEBLOSSOM ---------- *)

  PROCEDURE Shape;   (* how many letters fit on a page *)
  BEGIN cols := (W DIV 2 - 84) DIV (6 * big); rows := (H - 116) DIV (10 * big + 2)
  END Shape;

  PROCEDURE Row(at: INTEGER; VAR n, nxt: INTEGER);   (* the row that begins at "at": n letters, the next row begins at nxt *)
    VAR i, sp: INTEGER;
  BEGIN i := at; sp := -1;
    WHILE (i < tn) & (text[i] # 0AX) & (i - at < cols) DO IF text[i] = " " THEN sp := i END; INC(i) END;
    IF (i >= tn) OR (text[i] = 0AX) THEN n := i - at; nxt := i + 1
    ELSIF text[i] = " " THEN n := i - at; nxt := i + 1
    ELSIF sp > at THEN n := sp - at; nxt := sp + 1
    ELSE n := i - at; nxt := i
    END
  END Row;

  PROCEDURE Pages(keep: INTEGER);   (* where every page begins; the open one is that with letter "keep" *)
    VAR at, k, n: INTEGER;
  BEGIN Shape; np := 0; at := 0; page := 0;
    WHILE (at < tn) & (np < MP) DO
      WHILE (at < tn) & (text[at] = 0AX) DO INC(at) END;   (* a page does not begin with empty rows *)
      IF at < tn THEN pageAt[np] := at; IF at <= keep THEN page := np END; INC(np); k := 0; WHILE (k < rows) & (at < tn) DO Row(at, n, at); INC(k) END END
    END;
    page := page DIV 2 * 2; dirty := TRUE
  END Pages;

  PROCEDURE Keep;   (* the page of the open book, in books.cfg *)
    VAR i, k, h: INTEGER;

  BEGIN
    IF (book[0] # 0X) & (np > 0) THEN
      k := -1; FOR i := 0 TO nm - 1 DO IF Same(markName[i], book) THEN k := i END END;
      IF k < 0 THEN IF nm < NM THEN k := nm; INC(nm) ELSE k := NM - 1 END; Copy(book, markName[k]); markAt[k] := -1 END;
      IF markAt[k] # pageAt[page] THEN
        markAt[k] := pageAt[page]; h := File.Create("books.cfg");
        IF h >= 0 THEN
          FOR i := 0 TO nm - 1 DO
            k := 100000000; WHILE k > 0 DO File.Write(h, 48 + markAt[i] DIV k MOD 10); k := k DIV 10 END; File.Write(h, 32);
            k := 0; WHILE markName[i, k] # 0X DO File.Write(h, ORD(markName[i, k])); INC(k) END; File.Write(h, 10)
          END;
          File.Close(h)
        END
      END
    END
  END Keep;

  PROCEDURE Marks;
    VAR h, c, k: INTEGER;
  BEGIN nm := 0; h := File.Open("books.cfg");
    IF h >= 0 THEN c := File.Read(h);
      WHILE (c >= 48) & (nm < NM) DO
        markAt[nm] := 0; WHILE (c >= 48) & (c <= 57) DO markAt[nm] := markAt[nm] * 10 + c - 48; c := File.Read(h) END;
        c := File.Read(h); k := 0; WHILE (c >= 32) & (k < 127) DO markName[nm, k] := CHR(c); INC(k); c := File.Read(h) END; markName[nm, k] := 0X; INC(nm); c := File.Read(h)
      END;
      File.Close(h)
    END
  END Marks;

  PROCEDURE Plain(len: INTEGER);   (* UTF-8 becomes the letters we have; the rows of 60 or more letters that somebody cut are joined again *)
    VAR i, o, c, d, row: INTEGER;
  BEGIN i := 0; o := 0; row := 0;
    WHILE i < len DO
      c := ORD(text[i]); INC(i);
      IF c >= 192 THEN
        d := 0; IF i < len THEN d := ORD(text[i]) END; INC(i); IF c >= 224 THEN IF i < len THEN d := d * 256 + ORD(text[i]) END; INC(i) END; IF c >= 240 THEN INC(i) END;
        IF c = 195 THEN   (* Latin 1 *)
          IF d < 134 THEN c := 65 ELSIF d = 135 THEN c := 67 ELSIF d < 140 THEN c := 69 ELSIF d < 144 THEN c := 73 ELSIF d = 145 THEN c := 78 ELSIF d < 153 THEN c := 79 ELSIF d < 157 THEN c := 85 ELSIF d < 160 THEN c := 89
          ELSIF d < 167 THEN c := 97 ELSIF d = 167 THEN c := 99 ELSIF d < 172 THEN c := 101 ELSIF d < 176 THEN c := 105 ELSIF d = 177 THEN c := 110 ELSIF d < 185 THEN c := 111 ELSIF d < 189 THEN c := 117 ELSE c := 121 END
        ELSIF c = 196 THEN IF d = 130 THEN c := 65 ELSIF d = 131 THEN c := 97 ELSE c := 63 END
        ELSIF c = 197 THEN IF d = 158 THEN c := 83 ELSIF d = 159 THEN c := 115 ELSIF d = 162 THEN c := 84 ELSIF d = 163 THEN c := 116 ELSE c := 63 END
        ELSIF c = 200 THEN IF d = 152 THEN c := 83 ELSIF d = 153 THEN c := 115 ELSIF d = 154 THEN c := 84 ELSIF d = 155 THEN c := 116 ELSE c := 63 END
        ELSIF (c = 226) & (d DIV 256 = 128) THEN d := d MOD 256; IF (d >= 144) & (d <= 149) THEN c := 45 ELSIF (d >= 152) & (d <= 155) THEN c := 39 ELSIF (d >= 156) & (d <= 159) THEN c := 34 ELSIF d = 166 THEN c := 46 ELSE c := 32 END
        ELSIF (c = 194) THEN c := 32
        ELSIF (c = 239) THEN c := 0
        ELSE c := 63
        END
      END;
      IF c = 9 THEN c := 32 END;
      IF c = 10 THEN
        IF (row >= 60) & (i < len) & (ORD(text[i]) > 32) THEN c := 32 ELSE row := -1 END
      END;
      IF (c >= 32) & (c < 127) OR (c = 10) THEN text[o] := CHR(c); INC(o); INC(row) END
    END;
    tn := o
  END Plain;

  PROCEDURE OpenBook*(VAR p: ARRAY OF CHAR);
    VAR h, r, len, i, at: INTEGER;
  BEGIN
    Copy(p, book); len := 0; h := Mesh8.OpenFile(p);
    IF h >= 0 THEN r := 1; WHILE (r > 0) & (len < BT) DO r := Mesh8.Fetch(h, text, len, 65536); IF r > 0 THEN len := len + r END END; Mesh8.CloseFile(h) END;
    Plain(len); at := 0; FOR i := 0 TO nm - 1 DO IF Same(markName[i], book) THEN at := markAt[i] END END;
    Pages(at); reading := np > 0; IF ~reading THEN book[0] := 0X; Desk6.Say("AN EMPTY BOOK") END
  END OpenBook;

  PROCEDURE Turn(d: INTEGER);
    VAR p: INTEGER;
  BEGIN p := page + d; IF p >= np THEN p := (np - 1) DIV 2 * 2 END; IF p < 0 THEN p := 0 END; IF p # page THEN page := p; dirty := TRUE END
  END Turn;

  PROCEDURE Sheet(p, x: INTEGER);   (* page p, its left edge at x *)
    VAR k, at, n, y, i, c, cream, gold: INTEGER; title: BOOLEAN; s: ARRAY 12 OF CHAR; ch: CHAR;
  BEGIN
    cream := Graphics1.RGB(235, 226, 205); gold := Graphics1.RGB(212, 160, 23);
    Graphics1.Rect(x, 44, W DIV 2 - 30, H - 88, Graphics1.RGB(26, 14, 40));
    IF p < np THEN
      at := pageAt[p]; k := 0; y := 60;
      WHILE (k < rows) & (at < tn) DO
        i := at; Row(at, n, at);
        title := n > 2; FOR c := i TO i + n - 1 DO ch := text[c]; IF (ch >= "a") & (ch <= "z") THEN title := FALSE END END;
        FOR c := 0 TO n - 1 DO IF text[i + c] # " " THEN IF title THEN Text1.Char(x + 26 + c * 6 * big, y, text[i + c], big, gold) ELSE Text1.Char(x + 26 + c * 6 * big, y, text[i + c], big, cream) END END END;
        INC(k); y := y + 10 * big + 2
      END;
      s[0] := 0X; AddN(s, p + 1); Text1.Centre(x + (W DIV 2 - 30) DIV 2, H - 60, s, 1, Graphics1.RGB(140, 130, 160))
    END
  END Sheet;

  PROCEDURE PbFrame(isDown: BOOLEAN; x, y: INTEGER): INTEGER;
    VAR r, row: INTEGER; s: ARRAY 130 OF CHAR; none: ARRAY 2 OF CHAR;
  BEGIN
    r := 0;
    IF reading THEN
      IF Finger(Books, isDown, x, y, row) THEN IF y0 < 44 THEN Keep; reading := FALSE ELSIF x0 < W DIV 2 THEN Turn(-2) ELSE Turn(2) END END;
      IF reading & dirty THEN   (* only when the page changes: the letters stay on the screen *)
        dirty := FALSE; Graphics1.Rect(0, 0, W, H, Graphics1.RGB(10, 4, 20)); Sheet(page, 20); Sheet(page + 1, W DIV 2 + 10);
        Title(book, s, 50); Text1.Centre(W DIV 2, 16, s, 2, Graphics1.RGB(212, 160, 23));
        s[0] := 0X; AddN(s, page + 1); Add(s, " / "); AddN(s, np); Text1.Draw(W - 24 - Len(s) * 12, 16, s, 2, Graphics1.RGB(140, 130, 160));
        Text1.Centre(W DIV 2, H - 26, "LEFT RIGHT TURN THE PAGE    + - LETTERS    ESC THE LIST", 2, Graphics1.RGB(140, 130, 160)); Screen.Show
      END
    ELSE
      IF Finger(Books, isDown, x, y, row) THEN IF Desk6.IsHome(y0) THEN r := -1 ELSIF row >= 0 THEN sel[Books] := row; OpenBook(path[Books, row]) END END;
      IF ~reading THEN
        none[0] := 0X; OllGL6.Begin(Desk6.bg); List(Books, book); IF cnt[Books] = 0 THEN Nothing("NO BOOKS HERE YET", "SEND .TXT FROM THE PHONE: TOOR7.LOCAL/FILES (FOLDER BOOKS)") END;
        OllGL6.Round2D(LW + 60, TOP + 60, W - LW - 130, H - 240 - TOP, 16, Desk6.surface); OllGL6.Rect2D(LW + 60 + (W - LW - 130) DIV 2 - 1, TOP + 60, 3, H - 240 - TOP, Desk6.bg);
        FOR row := 0 TO 9 DO OllGL6.Rect2D(LW + 90, TOP + 90 + row * 30, (W - LW - 130) DIV 2 - 60 - row * 37 MOD 50, 4, Desk6.edge); OllGL6.Rect2D(LW + 90 + (W - LW - 130) DIV 2, TOP + 90 + row * 30, (W - LW - 130) DIV 2 - 60 - row * 53 MOD 70, 4, Desk6.edge) END;
        s[0] := 0X; AddN(s, cnt[Books]); Add(s, " BOOKS . BOOKS"); Desk6.Header("PEASEBLOSSOM", s); Foot("UP DOWN CHOOSE   ENTER OPENS THE BOOK", "ESC DESK"); Desk6.Toast(H - 200);
        OllGL6.Show
      END
    END
    RETURN r
  END PbFrame;

  (* ---------- JUNO ---------- *)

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

  (* ---------- for the desk ---------- *)

  PROCEDURE Frame*(f: INTEGER; isDown: BOOLEAN; x, y: INTEGER): INTEGER;   (* -1 HOME *)
    VAR r: INTEGER;
  BEGIN IF f = Music THEN r := PhFrame(isDown, x, y) ELSIF f = Pictures THEN r := IrFrame(isDown, x, y) ELSIF f = Films THEN r := JuFrame(isDown, x, y) ELSE r := PbFrame(isDown, x, y) END;
    IF (r = -1) & (f = Books) THEN Keep END
    RETURN r
  END Frame;

  PROCEDURE Key*(f, k: INTEGER): BOOLEAN;   (* a key for fairy f; FALSE = she has nothing to do with it (Esc then goes to the desk) *)
    VAR r: BOOLEAN; c: INTEGER;
  BEGIN r := TRUE; c := k; IF (c >= ORD("a")) & (c <= ORD("z")) THEN c := c - 32 END;
    IF f = Music THEN
      IF k = ENTER THEN IF cnt[Music] > 0 THEN IF Same(path[Music, sel[Music]], song) & (Song1.kind # 0) THEN Toggle ELSE PlaySong(path[Music, sel[Music]]) END END
      ELSIF k = 32 THEN Toggle ELSIF c = ORD("N") THEN StepSong(1) ELSIF c = ORD("P") THEN StepSong(-1)
      ELSIF k = LEFT THEN Song1.Seek(Song1.Pos() - 10000) ELSIF k = RIGHT THEN Song1.Seek(Song1.Pos() + 10000)
      ELSIF (k = ORD("+")) OR (k = ORD("=")) THEN Song1.SetVolume(Song1.volume + 5) ELSIF k = ORD("-") THEN Song1.SetVolume(Song1.volume - 5)
      ELSE r := MoveKey(Music, k) END
    ELSIF f = Pictures THEN
      IF (k = ENTER) OR (k = 32) THEN IF cnt[Pictures] > 0 THEN full := ~full END ELSIF (k = 1111) & full THEN full := FALSE
      ELSIF k = LEFT THEN Move(Pictures, -1) ELSIF k = RIGHT THEN Move(Pictures, 1) ELSE r := MoveKey(Pictures, k) END
    ELSIF f = Films THEN
      IF Film1.On() THEN IF k = 1111 THEN Film1.Close ELSIF Film1.Key(k) THEN END
      ELSIF (k = ENTER) OR (k = 32) THEN IF cnt[Films] > 0 THEN PlayFilm(path[Films, sel[Films]]) END ELSE r := MoveKey(Films, k) END
    ELSIF reading THEN
      IF k = 1111 THEN Keep; reading := FALSE ELSIF (k = LEFT) OR (k = PGUP) OR (k = UP) THEN Turn(-2) ELSIF (k = RIGHT) OR (k = PGDN) OR (k = DOWN) OR (k = 32) OR (k = ENTER) THEN Turn(2)
      ELSIF k = HOME THEN Turn(-np) ELSIF k = END0 THEN Turn(np)
      ELSIF ((k = ORD("+")) OR (k = ORD("="))) & (big < 3) THEN INC(big); Pages(pageAt[page]) ELSIF (k = ORD("-")) & (big > 2) THEN DEC(big); Pages(pageAt[page])
      ELSE r := FALSE END
    ELSIF k = ENTER THEN IF cnt[Books] > 0 THEN OpenBook(path[Books, sel[Books]]) END
    ELSE r := MoveKey(Books, k)
    END
    RETURN r
  END Key;

  PROCEDURE Enter*(f: INTEGER);
  BEGIN down := TRUE; moved := TRUE; dirty := TRUE; Scan(f); IF f = Pictures THEN full := FALSE; shown := -1; wanted := -1 END
  END Enter;

  PROCEDURE Leave*; BEGIN IF reading THEN Keep END; Film1.Close END Leave;

  PROCEDURE ShowPicture*(VAR p: ARRAY OF CHAR);   (* for COBWEB: after Enter(Pictures) *)
    VAR i: INTEGER;
  BEGIN FOR i := 0 TO cnt[Pictures] - 1 DO IF Same(path[Pictures, i], p) THEN sel[Pictures] := i; full := TRUE END END
  END ShowPicture;

  PROCEDURE Start*(w, h: INTEGER);
  BEGIN W := w; H := h; LW := w DIV 2; Marks; OllGL7.Room(SLOT, w * w); Synth9.Extra(Song1.Sample)
  END Start;

BEGIN
  wantF[0] := 0X; W := 1; H := 1; LW := 1; cnt[0] := 0; cnt[1] := 0; cnt[2] := 0; cnt[3] := 0; sel[3] := 0; scroll[3] := 0; scanned[3] := FALSE; sel[0] := 0; sel[1] := 0; sel[2] := 0; scroll[0] := 0; scroll[1] := 0; scroll[2] := 0;
  scanned[0] := FALSE; scanned[1] := FALSE; scanned[2] := FALSE; down := FALSE; moved := FALSE; song[0] := 0X; msg[0] := 0X; ended := FALSE; yaw := 0.7; tFrame := 0;
  shown := -1; wanted := -1; pw := 0; ph := 0; full := FALSE; say[0] := 0X; told := FALSE; tn := 0; np := 0; page := 0; big := 2; reading := FALSE; dirty := TRUE; book[0] := 0X; nm := 0
END Fairies6.
