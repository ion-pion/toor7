MODULE Pan7A;  (* PAN 7A (16 dec 2026, Toor7 A1): Toor7's screens inside the phone app, in Oberon, drawn on the graphics card.
     Pion: no windows like Microsoft or Linux, but screens you swipe between, Android style. Four of them:
       KERNEL   what Toor7 is here: version, platform, uptime, fairies, the cube, the 7 turns of Tor7;
       CUBE     the 7x7x7 cube in 3D, with Cube1's rules: files (gold), fairies on layer z = 3 (green),
                machines in the corners (corner 0 = this phone); a cursor you move with Cube1's steps;
       FAIRIES  Pixipogo and its programs as Toor7's fairies: who runs, how many times woken, their cell;
                a tap opens the fairy;
       JOURNAL  the kernel's journal, newest at the bottom.
     Swipe left / right anywhere (on CUBE: outside the cube, where a drag turns it). PIXIPOGO at the bottom goes back.
     Frame returns 0, -1 (back to Pixipogo) or 100 + the scene of the fairy to open.
     Pion & Claude, 16.12.2026 *)
  IMPORT Math, Clock, OllGL6, Desk6, Sal4, Kern7A, Droid1;

  CONST
    KERNEL = 0; CUBE = 1; FAIRIES = 2; JOURNAL = 3; NP = 4;
    TOP = 112;    (* where the content starts *)
    ROW = 84;     (* a fairy *)

  VAR
    W, H, panel: INTEGER;
    down, moved, tapped: BOOLEAN; x0, y0, lx, ly, area: INTEGER;   (* area: 0 other, 1 the cube, 2 a list *)
    scroll: ARRAY NP OF INTEGER;
    angle, tilt: REAL;
    cx, cy, cz: INTEGER;   (* the cursor in the cube *)
    cubeTop, cubeH: INTEGER;
    gold, text, muted, surface, surface2, edge, green, red, cyan, violet, white, bg, dark: INTEGER;

  (* ---------- small helpers ---------- *)
  PROCEDURE Len(s: ARRAY OF CHAR): INTEGER;
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO INC(i) END
    RETURN i
  END Len;

  PROCEDURE Add(VAR d: ARRAY OF CHAR; s: ARRAY OF CHAR);
    VAR i, j: INTEGER;
  BEGIN i := Len(d); j := 0;
    WHILE (j < LEN(s)) & (s[j] # 0X) & (i < LEN(d) - 1) DO d[i] := s[j]; INC(i); INC(j) END; d[i] := 0X
  END Add;

  PROCEDURE Two(VAR d: ARRAY OF CHAR; v: INTEGER);
  BEGIN IF v < 10 THEN Add(d, "0") END; Kern7A.AddN(d, v)
  END Two;

  PROCEDURE Time(VAR d: ARRAY OF CHAR; ms: INTEGER);   (* h:mm:ss *)
    VAR s: INTEGER;
  BEGIN s := ms DIV 1000;
    Kern7A.AddN(d, s DIV 3600); Add(d, ":"); Two(d, s DIV 60 MOD 60); Add(d, ":"); Two(d, s MOD 60)
  END Time;

  PROCEDURE Centre(x, y: INTEGER; s: ARRAY OF CHAR; m, c: INTEGER);
  BEGIN OllGL6.Text2D(x - Len(s) * 3 * m, y, s, m, c)
  END Centre;

  PROCEDURE Fit(VAR s: ARRAY OF CHAR; n: INTEGER);   (* at most n letters *)
  BEGIN IF (n >= 0) & (n < LEN(s)) THEN s[n] := 0X END
  END Fit;

  PROCEDURE Pill(x, y, w: INTEGER; s: ARRAY OF CHAR; on: BOOLEAN);
  BEGIN
    IF on THEN OllGL6.Round2D(x, y, w, 44, 22, gold); Centre(x + w DIV 2, y + 16, s, 2, bg)
    ELSE OllGL6.Round2D(x, y, w, 44, 22, surface2); Centre(x + w DIV 2, y + 16, s, 2, text)
    END
  END Pill;

  PROCEDURE In(x, y, rx, ry, rw, rh: INTEGER): BOOLEAN;
  BEGIN RETURN (x >= rx) & (x < rx + rw) & (y >= ry) & (y < ry + rh)
  END In;

  PROCEDURE TabName(k: INTEGER; VAR s: ARRAY OF CHAR);
  BEGIN
    s[0] := 0X;
    IF k = KERNEL THEN Add(s, "KERNEL") ELSIF k = CUBE THEN Add(s, "CUBE") ELSIF k = FAIRIES THEN Add(s, "FAIRIES") ELSE Add(s, "JOURNAL") END
  END TabName;

  (* ---------- the frame around every panel ---------- *)
  PROCEDURE Chrome;
    VAR k, tw: INTEGER; s: ARRAY 48 OF CHAR;
  BEGIN
    OllGL6.Rect2D(0, 0, W, 40, dark);
    OllGL6.Text2D(16, 12, "TOOR7", 2, gold); OllGL6.Text2D(16 + 6 * 12, 12, "A1", 2, text);
    s := ""; Time(s, Droid1.Uptime()); OllGL6.Text2D(W - 16 - Len(s) * 12, 12, s, 2, muted);
    tw := (W - 32) DIV NP;
    FOR k := 0 TO NP - 1 DO
      TabName(k, s);
      IF k = panel THEN Centre(16 + k * tw + tw DIV 2, 64, s, 2, gold); OllGL6.Rect2D(16 + k * tw + 12, 90, tw - 24, 4, gold)
      ELSE Centre(16 + k * tw + tw DIV 2, 64, s, 2, muted)
      END
    END;
    OllGL6.Rect2D(16, 98, W - 32, 1, edge);
    FOR k := 0 TO NP - 1 DO   (* the dots: which screen *)
      IF k = panel THEN OllGL6.Circle2D(W DIV 2 - 33 + k * 22, H - 84, 6, gold) ELSE OllGL6.Circle2D(W DIV 2 - 33 + k * 22, H - 84, 5, edge) END
    END;
    Pill(W DIV 2 - 90, H - 62, 180, "PIXIPOGO", FALSE)
  END Chrome;

  PROCEDURE Row(y: INTEGER; a, b: ARRAY OF CHAR; cb: INTEGER);
  BEGIN
    OllGL6.Text2D(40, y, a, 2, muted); OllGL6.Text2D(40 + 11 * 12, y, b, 2, cb)
  END Row;

  (* ---------- KERNEL ---------- *)
  PROCEDURE Kernel;
    VAR y, k, l: INTEGER; s: ARRAY 64 OF CHAR;
  BEGIN
    y := TOP + 8 - scroll[KERNEL];
    OllGL6.Round2D(24, y, W - 48, 150, 22, surface);
    OllGL6.Text2D(48, y + 22, "TOOR7", 6, gold);
    OllGL6.Text2D(48, y + 80, "ROOT, HOSTED ON ANDROID", 2, text);
    OllGL6.Text2D(48, y + 106, "FROM TOOR7-82 . OLLX 13", 2, muted);
    y := y + 176;
    OllGL6.Round2D(24, y, W - 48, 382, 22, surface);
    y := y + 24;
    Droid1.Name(s); Row(y, "PLATFORM", s, text); y := y + 30;
    Droid1.Cpu(s); Row(y, "CPU", s, text); y := y + 30;
    Droid1.Model(s); Fit(s, (W - 230) DIV 12); Row(y, "MODEL", s, text); y := y + 30;
    Row(y, "MODULE", "DROID1 . ONE PER PLATFORM", text); y := y + 30;
    s := ""; Time(s, Droid1.Uptime()); Row(y, "UPTIME", s, green); y := y + 30;
    s := ""; Kern7A.AddN(s, Kern7A.Frames()); Add(s, " FRAMES"); Row(y, "SCHEDULER", s, text); y := y + 30;
    s := ""; Kern7A.AddN(s, Kern7A.Fairies()); Add(s, " . "); Kern7A.AddN(s, Kern7A.Running()); Add(s, " WOKEN");
    Row(y, "FAIRIES", s, text); y := y + 30;
    k := Kern7A.Current(); s := ""; IF k >= 0 THEN Kern7A.FairyName(k, s) ELSE s := "-" END;
    Row(y, "ON SCREEN", s, gold); y := y + 30;
    s := "343 CELLS . "; Kern7A.AddN(s, Kern7A.Things()); Add(s, " THINGS"); Row(y, "CUBE", s, text); y := y + 30;
    s := ""; Kern7A.AddN(s, Kern7A.Files()); Add(s, " IN PIXIPOGO FS"); Row(y, "FILES", s, text); y := y + 30;
    k := Droid1.Battery(); s := "";
    IF k >= 0 THEN Kern7A.AddN(s, k); Add(s, "%"); IF Droid1.Charging() THEN Add(s, " CHARGING") END ELSE s := "-" END;
    Row(y, "BATTERY", s, text); y := y + 30;
    Row(y, "NET", "NOT YET ON ANDROID", muted); y := y + 30;
    y := y + 26;
    OllGL6.Round2D(24, y, W - 48, 96, 22, surface);
    OllGL6.Text2D(48, y + 20, "TOR7: THE 7 TURNS OF THE SPIRAL", 2, muted);
    FOR l := 0 TO 6 DO
      IF Sal4.StateOf(l) # Sal4.Free THEN OllGL6.Round2D(48 + l * 40, y + 50, 30, 30, 6, gold)
      ELSE OllGL6.Round2D(48 + l * 40, y + 50, 30, 30, 6, surface2)
      END
    END;
  END Kernel;

  (* ---------- CUBE ---------- *)
  PROCEDURE CellColor(x, y, z: INTEGER): INTEGER;
    VAR k, c, m: INTEGER;
  BEGIN
    k := Kern7A.KindAt(x, y, z);
    IF k = Kern7A.Machine0 THEN m := Kern7A.CornerOf(x, y, z); IF m = 0 THEN c := cyan ELSE c := violet END
    ELSIF k = Kern7A.Fairy0 THEN c := green
    ELSIF k = Kern7A.File0 THEN c := gold
    ELSE c := OllGL6.RGB(30 + x * 14, 24 + y * 10, 50 + z * 16)
    END
    RETURN c
  END CellColor;

  PROCEDURE Cube3D;
    VAR x, y, z, k: INTEGER; r, rr, ty, upp, sz: REAL;
  BEGIN
    r := 7.2 / (0.4663 * FLT(W) / FLT(H)); IF r < 20.0 THEN r := 20.0 END;   (* the whole cube fits across the screen *)
    upp := r * 0.4663 / (FLT(H) / 2.0);                                     (* units of the cube per pixel, at its centre *)
    ty := -FLT(H DIV 2 - (cubeTop + cubeH DIV 2)) * upp;                    (* look lower: the cube goes up *)
    rr := r * Math.cos(tilt);
    OllGL6.Camera(rr * Math.cos(angle), r * Math.sin(tilt) + ty, rr * Math.sin(angle), 0.0, ty, 0.0, 50.0);
    OllGL6.Light(0.55);
    FOR x := 0 TO 6 DO FOR y := 0 TO 6 DO FOR z := 0 TO 6 DO
      k := Kern7A.KindAt(x, y, z);
      IF (x = cx) & (y = cy) & (z = cz) THEN sz := 0.86
      ELSIF k = Kern7A.Machine0 THEN sz := 0.74
      ELSIF k >= 0 THEN sz := 0.6
      ELSIF Kern7A.IsCorner(x, y, z) THEN sz := 0.4
      ELSE sz := 0.26
      END;
      IF (x = cx) & (y = cy) & (z = cz) THEN OllGL6.Cube(FLT(x - 3), FLT(z - 3), FLT(y - 3), sz, white)
      ELSE OllGL6.Cube(FLT(x - 3), FLT(z - 3), FLT(y - 3), sz, CellColor(x, y, z))   (* z goes up on the screen *)
      END
    END END END
  END Cube3D;

  PROCEDURE StepTo(w: ARRAY OF CHAR);
    VAR ok: BOOLEAN;
  BEGIN ok := Kern7A.Step(w, cx, cy, cz)
  END StepTo;

  PROCEDURE CubeButtons(tap: BOOLEAN; tx, ty: INTEGER);   (* the steps: x- x+ y- y+ z- z+, and the corners *)
    VAR k, bw, by, x: INTEGER; s: ARRAY 12 OF CHAR;
  BEGIN
    bw := (W - 48 - 5 * 8) DIV 6; by := cubeTop + cubeH + 8;
    FOR k := 0 TO 5 DO
      IF k DIV 2 = 0 THEN s := "X" ELSIF k DIV 2 = 1 THEN s := "Y" ELSE s := "Z" END;
      IF ODD(k) THEN Add(s, "+") ELSE Add(s, "-") END;
      x := 24 + k * (bw + 8);
      IF tap & In(tx, ty, x, by, bw, 44) THEN
        IF k = 0 THEN StepTo("x-") ELSIF k = 1 THEN StepTo("x+") ELSIF k = 2 THEN StepTo("y-")
        ELSIF k = 3 THEN StepTo("y+") ELSIF k = 4 THEN StepTo("z-") ELSE StepTo("z+") END
      END;
      Pill(x, by, bw, s, FALSE)
    END;
    by := by + 52; bw := (W - 48 - 7 * 6) DIV 8;
    FOR k := 0 TO 7 DO   (* corner0 .. corner7 *)
      x := 24 + k * (bw + 6); s := "C"; Kern7A.AddN(s, k);
      IF tap & In(tx, ty, x, by, bw, 44) THEN s := "corner"; Kern7A.AddN(s, k); StepTo(s); s := "C"; Kern7A.AddN(s, k) END;
      Pill(x, by, bw, s, Kern7A.CornerOf(cx, cy, cz) = k)
    END
  END CubeButtons;

  PROCEDURE CubeInfo;
    VAR y, j, kind, n, m: INTEGER; s, t: ARRAY 64 OF CHAR;
  BEGIN
    y := cubeTop + cubeH + 8 + 104;
    OllGL6.Round2D(24, y, W - 48, H - 100 - y, 22, surface);
    s := "CELL "; Kern7A.AddN(s, cx); Add(s, ","); Kern7A.AddN(s, cy); Add(s, ","); Kern7A.AddN(s, cz);
    OllGL6.Text2D(44, y + 18, s, 3, gold);
    n := Kern7A.Count(cx, cy, cz); s := ""; Kern7A.AddN(s, n); IF n = 1 THEN Add(s, " THING") ELSE Add(s, " THINGS") END;
    OllGL6.Text2D(W - 44 - Len(s) * 12, y + 22, s, 2, muted);
    m := Kern7A.CornerOf(cx, cy, cz);
    IF (m >= 0) & (n = 0) THEN
      s := "CORNER "; Kern7A.AddN(s, m); Add(s, ": FREE (CORNERS.TXT)"); OllGL6.Text2D(44, y + 62, s, 2, muted)
    END;
    j := 0;
    WHILE (j < (H - 190 - y - 56) DIV 30) & Kern7A.ThingIn(cx, cy, cz, j, s, kind) DO
      IF kind = Kern7A.Machine0 THEN t := "MACHINE" ELSIF kind = Kern7A.Fairy0 THEN t := "FAIRY" ELSE t := "FILE" END;
      Fit(s, (W - 200) DIV 12);
      IF kind = Kern7A.Machine0 THEN OllGL6.Text2D(44, y + 62 + j * 30, s, 2, cyan)
      ELSIF kind = Kern7A.Fairy0 THEN OllGL6.Text2D(44, y + 62 + j * 30, s, 2, green)
      ELSE OllGL6.Text2D(44, y + 62 + j * 30, s, 2, text)
      END;
      OllGL6.Text2D(W - 44 - Len(t) * 12, y + 62 + j * 30, t, 2, muted);
      INC(j)
    END;
    y := H - 100 - 34;   (* the legend *)
    OllGL6.Rect2D(44, y, 14, 14, gold); OllGL6.Text2D(64, y + 2, "FILE", 1, muted);
    OllGL6.Rect2D(124, y, 14, 14, green); OllGL6.Text2D(144, y + 2, "FAIRY", 1, muted);
    OllGL6.Rect2D(210, y, 14, 14, cyan); OllGL6.Text2D(230, y + 2, "ME", 1, muted);
    OllGL6.Rect2D(270, y, 14, 14, violet); OllGL6.Text2D(290, y + 2, "MACHINE", 1, muted);
    OllGL6.Rect2D(370, y, 14, 14, white); OllGL6.Text2D(390, y + 2, "CURSOR", 1, muted)
  END CubeInfo;

  (* ---------- FAIRIES ---------- *)
  PROCEDURE FairyAt(ty: INTEGER): INTEGER;   (* the fairy under the point, -1 = none *)
    VAR i: INTEGER;
  BEGIN i := (ty - TOP - 8 + scroll[FAIRIES]) DIV ROW;
    IF (ty < TOP) OR (i < 0) OR (i >= Kern7A.Fairies()) THEN i := -1 END
    RETURN i
  END FairyAt;

  PROCEDURE FairyList;
    VAR i, y, fx, fy, c: INTEGER; s, t: ARRAY 48 OF CHAR;
  BEGIN
    FOR i := 0 TO Kern7A.Fairies() - 1 DO
      y := TOP + 8 + i * ROW - scroll[FAIRIES];
      IF (y >= TOP) & (y + ROW - 10 <= H - 100) THEN
        OllGL6.Round2D(24, y, W - 48, ROW - 10, 18, surface);
        IF i = Kern7A.Current() THEN c := green ELSIF Kern7A.FairyWakes(i) > 0 THEN c := gold ELSE c := edge END;
        OllGL6.Circle2D(52, y + 37, 9, c);
        Kern7A.FairyName(i, s); OllGL6.Text2D(76, y + 16, s, 2, gold);
        Kern7A.FairyJob(i, s); OllGL6.Text2D(76, y + 44, s, 2, muted);
        Kern7A.FairyCell(i, fx, fy); s := "CELL "; Kern7A.AddN(s, fx); Add(s, ","); Kern7A.AddN(s, fy); Add(s, ",3");
        OllGL6.Text2D(W - 48 - Len(s) * 12, y + 16, s, 2, text);
        IF i = Kern7A.Current() THEN t := "RUNS" ELSIF Kern7A.FairyWakes(i) > 0 THEN t := "SLEEPS" ELSE t := "NOT WOKEN" END;
        s := ""; Kern7A.AddN(s, Kern7A.FairyWakes(i)); Add(s, "X . "); Add(s, t);
        OllGL6.Text2D(W - 48 - Len(s) * 12, y + 44, s, 2, c)
      END
    END
  END FairyList;

  (* ---------- JOURNAL ---------- *)
  PROCEDURE Journal;
    VAR fit, k, first, y, ms: INTEGER; s, t: ARRAY 100 OF CHAR;
  BEGIN
    OllGL6.Round2D(16, TOP + 4, W - 32, H - 110 - TOP, 18, surface);
    fit := (H - 130 - TOP) DIV 28;
    first := Kern7A.Lines() - fit - scroll[JOURNAL] DIV 28; IF first < 0 THEN first := 0 END;
    y := TOP + 20;
    FOR k := first TO first + fit - 1 DO
      IF Kern7A.Line(k, s, ms) THEN
        t := ""; Kern7A.AddN(t, ms DIV 1000); Add(t, "."); Kern7A.AddN(t, ms DIV 100 MOD 10);
        WHILE Len(t) < 6 DO Add(t, " ") END;
        OllGL6.Text2D(32, y, t, 2, muted);
        Fit(s, (W - 64) DIV 12 - Len(t)); OllGL6.Text2D(32 + Len(t) * 12, y, s, 2, text);
        y := y + 28
      END
    END
  END Journal;

  (* ---------- the touches ---------- *)
  PROCEDURE Tap(tx, ty: INTEGER): INTEGER;
    VAR r, k, tw: INTEGER;
  BEGIN r := 0;
    IF In(tx, ty, W DIV 2 - 90, H - 62, 180, 44) THEN r := -1
    ELSIF (ty >= 40) & (ty < 100) THEN tw := (W - 32) DIV NP; k := (tx - 16) DIV tw; IF (k >= 0) & (k < NP) THEN panel := k END
    ELSIF panel = FAIRIES THEN
      k := FairyAt(ty); IF k >= 0 THEN r := 100 + Kern7A.FairyScene(k) END   (* open the fairy *)
    END
    RETURN r
  END Tap;

  PROCEDURE Enter*;
  BEGIN down := FALSE; Kern7A.Refresh
  END Enter;

  PROCEDURE Start*(w, h: INTEGER);
  BEGIN
    W := w; H := h; cubeTop := TOP + 6; cubeH := H * 42 DIV 100; IF cubeH > W THEN cubeH := W END;
    bg := Desk6.bg; dark := Desk6.dark; gold := Desk6.gold; text := Desk6.text; muted := Desk6.muted;
    surface := Desk6.surface; surface2 := Desk6.surface2; edge := Desk6.edge; green := Desk6.green; red := Desk6.red;
    cyan := OllGL6.RGB(125, 211, 252); violet := OllGL6.RGB(167, 139, 250); white := OllGL6.RGB(250, 248, 255)
  END Start;

  PROCEDURE Frame*(isDown: BOOLEAN; x, y: INTEGER): INTEGER;
    VAR r, d: INTEGER;
  BEGIN r := 0; tapped := FALSE;
    IF isDown & ~down THEN
      down := TRUE; moved := FALSE; x0 := x; y0 := y; lx := x; ly := y;
      IF (panel = CUBE) & (y >= cubeTop) & (y < cubeTop + cubeH) THEN area := 1
      ELSIF ((panel = FAIRIES) OR (panel = JOURNAL) OR (panel = KERNEL)) & (y >= TOP) & (y < H - 100) THEN area := 2
      ELSE area := 0
      END
    ELSIF isDown THEN
      IF (ABS(x - x0) > 14) OR (ABS(y - y0) > 14) THEN moved := TRUE END;
      IF area = 1 THEN
        angle := angle + FLT(x - lx) * 0.012; tilt := tilt + FLT(y - ly) * 0.008;
        IF tilt > 1.3 THEN tilt := 1.3 ELSIF tilt < -1.3 THEN tilt := -1.3 END
      ELSIF (area = 2) & moved & (ABS(y - y0) > ABS(x - x0)) THEN
        IF panel = JOURNAL THEN scroll[panel] := scroll[panel] + (y - ly) ELSE scroll[panel] := scroll[panel] - (y - ly) END;
        IF scroll[panel] < 0 THEN scroll[panel] := 0 END
      END;
      lx := x; ly := y
    ELSIF down THEN
      down := FALSE; d := lx - x0;
      IF moved & (area # 1) & (ABS(d) > W DIV 6) & (ABS(d) > ABS(ly - y0)) THEN   (* a swipe: the next screen *)
        IF d < 0 THEN panel := (panel + 1) MOD NP ELSE panel := (panel + NP - 1) MOD NP END
      ELSIF ~moved THEN r := Tap(x0, y0); tapped := TRUE
      END
    END;
    IF panel = CUBE THEN
      OllGL6.Begin(bg); Cube3D; CubeButtons(tapped, x0, y0)
    ELSE OllGL6.Begin(bg)
    END;
    IF panel = KERNEL THEN Kernel ELSIF panel = FAIRIES THEN FairyList ELSIF panel = JOURNAL THEN Journal END;
    IF panel = CUBE THEN CubeInfo END;
    Chrome;
    OllGL6.Show
    RETURN r
  END Frame;

BEGIN
  panel := KERNEL; down := FALSE; angle := 0.7; tilt := 0.42; cx := 0; cy := 0; cz := 0; tapped := FALSE;
  FOR panel := 0 TO NP - 1 DO scroll[panel] := 0 END; panel := KERNEL;
  W := 1; H := 1
END Pan7A.
