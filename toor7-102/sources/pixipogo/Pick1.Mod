MODULE Pick1;  (* PICK 1 (25 Dec 2026, Toor7-101): what the new screens have in common: the hand (a tap, a drag, what is under the pointer), a button that
     answers when it is pressed, a line to write in, a bar that fills, and the list of the files of a folder. Used by Down1, Renew1, Viola1, Portia1.
     In every frame: Hand first; then each screen draws, and Button, In, Field say at once whether the tap was theirs.
     Pion & Claude, 25.12.2026 *)

  IMPORT Clock, Screen, Mesh8, Letters1, OllGL7, OllGL6, Desk6;

  CONST
    UP* = 1019; DOWN* = 1020; LEFT* = 1021; RIGHT* = 1022; ENTER* = 1066; BACK* = 1067; PGUP* = 1092; PGDN* = 1093; ESC* = 1111; DEL* = 1112; HOME* = 1122; ENDK* = 1123;
    NE = 600; RH* = 40;

  VAR
    tap*, down, moved: BOOLEAN; hx*, hy*, mx*, my*, x0, y0, lastY: INTEGER; drag*: INTEGER;
    (* the folder *)
    dir*: ARRAY 160 OF CHAR; n*, sel*, scroll, marks*: INTEGER;
    name*: ARRAY NE, 110 OF CHAR; size*: ARRAY NE OF INTEGER; mark*: ARRAY NE OF BOOLEAN;   (* size: -1 = a folder, -2 = the way up *)
    lx, ly, lw, lh: INTEGER;   (* where the list is, for the keys *)

  (* ---------- words ---------- *)

  PROCEDURE Len*(s: ARRAY OF CHAR): INTEGER;
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO INC(i) END
    RETURN i
  END Len;

  PROCEDURE Copy*(s: ARRAY OF CHAR; VAR d: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (i < LEN(d) - 1) & (s[i] # 0X) DO d[i] := s[i]; INC(i) END; d[i] := 0X
  END Copy;

  PROCEDURE Add*(VAR d: ARRAY OF CHAR; s: ARRAY OF CHAR);
    VAR i, j: INTEGER;
  BEGIN j := Len(d); i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) & (j < LEN(d) - 1) DO d[j] := s[i]; INC(j); INC(i) END; d[j] := 0X
  END Add;

  PROCEDURE AddN*(VAR d: ARRAY OF CHAR; v: INTEGER);
    VAR t: ARRAY 12 OF CHAR; k, j: INTEGER;
  BEGIN k := 0; IF v < 0 THEN v := 0 END; REPEAT t[k] := CHR(48 + v MOD 10); v := v DIV 10; INC(k) UNTIL v = 0;
    j := Len(d); WHILE (k > 0) & (j < LEN(d) - 1) DO DEC(k); d[j] := t[k]; INC(j) END; d[j] := 0X
  END AddN;

  PROCEDURE AddSize*(VAR s: ARRAY OF CHAR; b: INTEGER);   (* bytes: 812 B, 14 KB, 3.4 MB, 1.21 GB *)
  BEGIN
    IF b < 0 THEN Add(s, "?")
    ELSIF b < 1000 THEN AddN(s, b); Add(s, " B")
    ELSIF b < 1024000 THEN AddN(s, (b + 512) DIV 1024); Add(s, " KB")
    ELSIF b < 1072693248 THEN AddN(s, b DIV 1048576); Add(s, "."); AddN(s, b MOD 1048576 DIV 104858); Add(s, " MB")
    ELSE AddN(s, b DIV 1073741824); Add(s, "."); b := b MOD 1073741824 DIV 10737419; AddN(s, b DIV 10); AddN(s, b MOD 10); Add(s, " GB") END
  END AddSize;

  PROCEDURE Same*(a, b: ARRAY OF CHAR): BOOLEAN;
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(a) - 1) & (i < LEN(b) - 1) & (a[i] = b[i]) & (a[i] # 0X) DO INC(i) END
    RETURN a[i] = b[i]
  END Same;

  PROCEDURE Ends*(s, w: ARRAY OF CHAR): BOOLEAN;   (* small or capital alike; w in small letters *)
    VAR a, b, i: INTEGER; c: CHAR; ok: BOOLEAN;
  BEGIN a := Len(s); b := Len(w); ok := a > b; i := 0;
    WHILE ok & (i < b) DO c := s[a - b + i]; IF (c >= "A") & (c <= "Z") THEN c := CHR(ORD(c) + 32) END; ok := c = w[i]; INC(i) END
    RETURN ok
  END Ends;

  PROCEDURE Base*(p: ARRAY OF CHAR; VAR s: ARRAY OF CHAR);   (* a path without its folders *)
    VAR i, k: INTEGER;
  BEGIN i := 0; k := 0; WHILE (i < LEN(p)) & (p[i] # 0X) DO IF p[i] = "/" THEN k := i + 1 END; INC(i) END;
    i := 0; WHILE (k < LEN(p)) & (p[k] # 0X) & (i < LEN(s) - 1) DO s[i] := p[k]; INC(i); INC(k) END; s[i] := 0X
  END Base;

  PROCEDURE Folder*(p: ARRAY OF CHAR; VAR s: ARRAY OF CHAR);   (* the folder of a path: "/MUSIC", "" for the root *)
    VAR i, k: INTEGER;
  BEGIN i := 0; k := 0; WHILE (i < LEN(p)) & (p[i] # 0X) DO IF p[i] = "/" THEN k := i END; INC(i) END; Copy(p, s); IF k < LEN(s) THEN s[k] := 0X END
  END Folder;

  (* ---------- the letters of names, as they are written on the stick (UTF-8) ---------- *)

  PROCEDURE Signs(s: ARRAY OF CHAR; VAR u: ARRAY OF INTEGER): INTEGER;
    VAR i, k, c, m: INTEGER;
  BEGIN i := 0; k := 0;
    WHILE (i < LEN(s)) & (s[i] # 0X) & (k < LEN(u)) DO
      c := ORD(s[i]) MOD 256; INC(i); m := 0;
      IF c >= 240 THEN c := c MOD 8; m := 3 ELSIF c >= 224 THEN c := c MOD 16; m := 2 ELSIF c >= 192 THEN c := c MOD 32; m := 1 END;
      WHILE (m > 0) & (i < LEN(s)) & (ORD(s[i]) MOD 256 DIV 64 = 2) DO c := c * 64 + ORD(s[i]) MOD 64; INC(i); DEC(m) END;
      u[k] := c; INC(k)
    END
    RETURN k
  END Signs;

  PROCEDURE Name2D*(x, y: INTEGER; s: ARRAY OF CHAR; wd, most, c: INTEGER);   (* at most so many signs: a long name loses its middle *)
    VAR u: ARRAY 200 OF INTEGER; k, i, t: INTEGER;
  BEGIN k := Signs(s, u); IF most < 6 THEN most := 6 END;
    IF k <= most THEN FOR i := 0 TO k - 1 DO OllGL7.Sign2D(x + i * wd, y, u[i], wd, c) END
    ELSE t := most DIV 3; IF t > 9 THEN t := 9 END;
      FOR i := 0 TO most - t - 3 DO OllGL7.Sign2D(x + i * wd, y, u[i], wd, c) END;
      FOR i := most - t - 2 TO most - t - 1 DO OllGL7.Sign2D(x + i * wd, y, 46, wd, Desk6.muted) END;
      FOR i := 0 TO t - 1 DO OllGL7.Sign2D(x + (most - t + i) * wd, y, u[k - t + i], wd, c) END
    END
  END Name2D;

  PROCEDURE NameLen*(s: ARRAY OF CHAR): INTEGER;
    VAR u: ARRAY 200 OF INTEGER;
  BEGIN RETURN Signs(s, u)
  END NameLen;

  PROCEDURE Para*(x, y, w: INTEGER; s: ARRAY OF CHAR; wd, c: INTEGER): INTEGER;   (* a text in lines of whole words; the y after it *)
    VAR d: ARRAY 400 OF CHAR; t: ARRAY 160 OF CHAR; a, b, i, m: INTEGER;
  BEGIN
    Letters1.Nice(s, d); m := w DIV wd; IF m > 158 THEN m := 158 END; a := 0;
    WHILE d[a] # 0X DO
      b := a; i := a; WHILE (d[i] # 0X) & (i - a < m) DO INC(i); IF (d[i] = " ") OR (d[i] = 0X) THEN b := i END END; IF b = a THEN b := i END;
      FOR i := a TO b - 1 DO t[i - a] := d[i] END; t[b - a] := 0X; OllGL6.Raw2D(x, y, t, wd, c); y := y + wd * 2 + 4; a := b; WHILE d[a] = " " DO INC(a) END
    END
    RETURN y
  END Para;

  (* ---------- the hand ---------- *)

  PROCEDURE Hand*(isDown: BOOLEAN; x, y: INTEGER);
  BEGIN
    tap := FALSE; drag := 0; mx := Screen.Read(1); my := Screen.Read(2);
    IF isDown & ~down THEN down := TRUE; moved := FALSE; x0 := x; y0 := y; lastY := y
    ELSIF isDown THEN IF (ABS(x - x0) > 14) OR (ABS(y - y0) > 14) THEN moved := TRUE END; IF moved THEN drag := y - lastY; lastY := y END
    ELSIF down THEN down := FALSE; tap := ~moved; hx := x0; hy := y0
    END
  END Hand;

  PROCEDURE Enter*; BEGIN down := TRUE; moved := TRUE; tap := FALSE END Enter;   (* the finger that opened the screen presses nothing in it *)

  PROCEDURE In*(x, y, w, h: INTEGER): BOOLEAN;   (* was the tap here? then it is used up *)
    VAR r: BOOLEAN;
  BEGIN r := tap & (hx >= x) & (hx < x + w) & (hy >= y) & (hy < y + h); IF r THEN tap := FALSE END
    RETURN r
  END In;

  PROCEDURE Home*(): BOOLEAN;   (* a tap on the bar at the bottom *)
    VAR r: BOOLEAN;
  BEGIN r := tap & Desk6.IsHome(hy); IF r THEN tap := FALSE END
    RETURN r
  END Home;

  PROCEDURE Over*(x, y, w, h: INTEGER): BOOLEAN; BEGIN RETURN (mx >= x) & (mx < x + w) & (my >= y) & (my < y + h) END Over;

  PROCEDURE Button*(x, y, w: INTEGER; s: ARRAY OF CHAR; look: INTEGER): BOOLEAN;   (* look: 0 plain, 1 gold, 2 grey (not now) *)
    VAR r: BOOLEAN; c, l: INTEGER;
  BEGIN
    r := FALSE; IF look # 2 THEN r := In(x, y, w, 46) END;
    IF look = 1 THEN OllGL6.Round2D(x, y, w, 46, 23, Desk6.Accent()); c := Desk6.dark
    ELSE c := Desk6.text; IF look = 2 THEN c := Desk6.edge ELSIF Over(x, y, w, 46) THEN OllGL6.Round2D(x - 1, y - 1, w + 2, 48, 24, Desk6.edge) END; OllGL6.Round2D(x, y, w, 46, 23, Desk6.surface2) END;
    l := 12; WHILE (l > 7) & (Len(s) * l > w - 20) DO DEC(l) END;
    OllGL6.Write2D(x + (w - Len(s) * l) DIV 2, y + 23 - l * 7 DIV 12, s, l, c)
    RETURN r
  END Button;

  PROCEDURE Bar*(x, y, w, p: INTEGER);   (* p of 100; -1: nobody knows how much, something moves *)
    VAR k: INTEGER;
  BEGIN
    OllGL6.Round2D(x, y, w, 12, 6, Desk6.surface2);
    IF p < 0 THEN k := Clock.Ms() DIV 8 MOD (2 * (w - 60)); IF k > w - 60 THEN k := 2 * (w - 60) - k END; OllGL6.Round2D(x + k, y, 60, 12, 6, Desk6.Accent())
    ELSIF p > 0 THEN IF p > 100 THEN p := 100 END; k := w * p DIV 100; IF k < 12 THEN k := 12 END; OllGL6.Round2D(x, y, k, 12, 6, Desk6.Accent()) END
  END Bar;

  (* ---------- a line to write in ---------- *)

  PROCEDURE Type*(VAR s: ARRAY OF CHAR; k: INTEGER): BOOLEAN;   (* a key for the line s *)
    VAR r: BOOLEAN; i: INTEGER;
  BEGIN r := TRUE; i := Len(s);
    IF (k >= 32) & (k < 127) THEN IF i < LEN(s) - 1 THEN s[i] := CHR(k); s[i + 1] := 0X END
    ELSIF (k = BACK) OR (k = 8) THEN IF i > 0 THEN s[i - 1] := 0X END
    ELSIF k = DEL THEN s[0] := 0X
    ELSE r := FALSE END
    RETURN r
  END Type;

  PROCEDURE Field*(x, y, w: INTEGER; label, s: ARRAY OF CHAR; on, hide: BOOLEAN): BOOLEAN;   (* TRUE: tapped *)
    VAR k, i, m: INTEGER; r: BOOLEAN;
  BEGIN
    r := In(x, y, w, 46); OllGL6.Write2D(x + 4, y - 22, label, 9, Desk6.muted);
    IF on THEN OllGL6.Round2D(x - 2, y - 2, w + 4, 50, 14, Desk6.Accent()) ELSE OllGL6.Round2D(x - 1, y - 1, w + 2, 48, 13, Desk6.edge) END; OllGL6.Round2D(x, y, w, 46, 12, Desk6.dark);
    k := Len(s); m := (w - 36) DIV 12; i := 0; IF k > m THEN i := k - m END; m := 0;   (* the end of a long line stays in sight *)
    WHILE i < k DO IF hide THEN OllGL6.Circle2D(x + 20 + m * 12, y + 23, 4, Desk6.text) ELSE OllGL7.Sign2D(x + 14 + m * 12, y + 16, ORD(s[i]) MOD 256, 12, Desk6.text) END; INC(i); INC(m) END;
    IF on & (Clock.Ms() DIV 500 MOD 2 = 0) THEN OllGL6.Rect2D(x + 16 + m * 12, y + 10, 2, 26, Desk6.Accent()) END
    RETURN r
  END Field;

  (* ---------- the files of a folder ---------- *)

  PROCEDURE Less(i, j: INTEGER): BOOLEAN;   (* the way up, the folders, the files; in the order of the letters *)
    VAR a, b, k: INTEGER; r: BOOLEAN;
  BEGIN a := 0; b := 0; IF size[i] < 0 THEN a := size[i] END; IF size[j] < 0 THEN b := size[j] END;
    IF a # b THEN r := a < b
    ELSE k := -1; REPEAT INC(k); a := ORD(name[i, k]) MOD 256; b := ORD(name[j, k]) MOD 256; IF (a >= 97) & (a <= 122) THEN a := a - 32 END; IF (b >= 97) & (b <= 122) THEN b := b - 32 END UNTIL (a # b) OR (a = 0) OR (k = 108); r := a < b END
    RETURN r
  END Less;

  PROCEDURE Swap(i, j: INTEGER);
    VAR t: ARRAY 110 OF CHAR; z: INTEGER;
  BEGIN Copy(name[i], t); Copy(name[j], name[i]); Copy(t, name[j]); z := size[i]; size[i] := size[j]; size[j] := z
  END Swap;

  PROCEDURE Sort(a, b: INTEGER);
    VAR i, m: INTEGER;
  BEGIN
    IF a < b THEN Swap(a, (a + b) DIV 2); m := a; FOR i := a + 1 TO b DO IF Less(i, a) THEN INC(m); Swap(m, i) END END; Swap(a, m); Sort(a, m - 1); Sort(m + 1, b) END
  END Sort;

  PROCEDURE Show*(d: ARRAY OF CHAR);   (* reads folder d ("" or "/" = the root) *)
    VAR k, r: INTEGER; s: ARRAY 110 OF CHAR; at: ARRAY 160 OF CHAR;
  BEGIN
    Copy(d, dir); IF (dir[0] = "/") & (dir[1] = 0X) THEN dir[0] := 0X END; n := 0; marks := 0; scroll := 0; sel := 0;
    IF dir[0] # 0X THEN name[0] := ".."; size[0] := -2; n := 1; Copy(dir, at) ELSE at := "/" END;
    k := 0; r := Mesh8.Entry(at, 0, s);
    WHILE (r # -1) & (k < 3000) & (n < NE) DO
      IF (r # -2) & (s[0] # ".") & ~Ends(s, ".part") THEN Copy(s, name[n]); IF ODD(r) THEN size[n] := -1 ELSIF r >= 0 THEN size[n] := r DIV 2 ELSE size[n] := 2147483647 END; INC(n) END;
      INC(k); r := Mesh8.Entry(at, k, s)
    END;
    Sort(0, n - 1); FOR k := 0 TO n - 1 DO mark[k] := FALSE END; IF (n > 1) & (size[0] = -2) THEN sel := 1 END
  END Show;

  PROCEDURE Path*(i: INTEGER; VAR p: ARRAY OF CHAR);   (* the whole path of file i *)
  BEGIN p[0] := 0X; IF (i >= 0) & (i < n) THEN Copy(dir, p); Add(p, "/"); Add(p, name[i]) END
  END Path;

  PROCEDURE See;
  BEGIN IF sel * RH + scroll < 0 THEN scroll := -sel * RH ELSIF (sel + 1) * RH + scroll > lh THEN scroll := lh - (sel + 1) * RH END
  END See;

  PROCEDURE Stand*(nm: ARRAY OF CHAR);   (* on the file of this name *)
    VAR i: INTEGER;
  BEGIN FOR i := 0 TO n - 1 DO IF Same(name[i], nm) THEN sel := i END END; See
  END Stand;

  PROCEDURE Again*;   (* the folder may have changed *)
    VAR s: ARRAY 110 OF CHAR; d: ARRAY 160 OF CHAR; z: INTEGER;
  BEGIN s[0] := 0X; IF (sel >= 0) & (sel < n) THEN Copy(name[sel], s) END; z := scroll; Copy(dir, d); Show(d); scroll := z; Stand(s)
  END Again;

  PROCEDURE Into(i: INTEGER);   (* the folder i, or up *)
    VAR p: ARRAY 160 OF CHAR; s: ARRAY 110 OF CHAR;
  BEGIN
    IF size[i] = -2 THEN Base(dir, s); Folder(dir, p); Show(p); Stand(s) ELSE Path(i, p); IF Len(p) < 140 THEN Show(p) END END
  END Into;

  PROCEDURE Mark(i: INTEGER); BEGIN IF size[i] >= 0 THEN mark[i] := ~mark[i]; IF mark[i] THEN INC(marks) ELSE DEC(marks) END END END Mark;

  PROCEDURE All*;   (* mark every file, or none *)
    VAR i: INTEGER; on: BOOLEAN;
  BEGIN on := marks = 0; marks := 0; FOR i := 0 TO n - 1 DO mark[i] := on & (size[i] >= 0) & ~Ends(name[i], ".z7c"); IF mark[i] THEN INC(marks) END END
  END All;

  PROCEDURE Files*(x, y, w, h: INTEGER; many: BOOLEAN): INTEGER;   (* draws the folder; 1: another file is chosen now, 2: the chosen one was tapped again *)
    VAR r, i, yy, lim, c, was: INTEGER; s: ARRAY 24 OF CHAR;
  BEGIN
    r := 0; lx := x; ly := y; lw := w; lh := h; lim := h - n * RH; IF lim > 0 THEN lim := 0 END;
    IF (drag # 0) & (x0 >= x) & (x0 < x + w) & (y0 >= y) & (y0 < y + h) THEN scroll := scroll + drag END;
    IF scroll > 0 THEN scroll := 0 ELSIF scroll < lim THEN scroll := lim END;
    IF In(x, y, w, h) THEN i := (hy - y - scroll) DIV RH;
      IF (i >= 0) & (i < n) THEN was := sel; sel := i; IF size[i] < 0 THEN Into(i) ELSIF many & ~Ends(name[i], ".z7c") THEN Mark(i); r := 1 ELSIF i = was THEN r := 2 ELSE r := 1 END END
    END;
    FOR i := 0 TO n - 1 DO
      yy := y + scroll + i * RH;
      IF (yy > y - RH) & (yy < y + h) THEN
        IF i = sel THEN OllGL6.Round2D(x, yy, w, RH - 4, 12, Desk6.surface2) ELSIF Over(x, yy, w, RH - 4) & (my >= y) & (my < y + h) THEN OllGL6.Round2D(x, yy, w, RH - 4, 12, Desk6.surface) END;
        c := Desk6.text; IF mark[i] THEN c := Desk6.Accent(); OllGL6.Round2D(x + 2, yy + 8, 5, RH - 20, 2, c) END;
        IF size[i] = -2 THEN Desk6.Glyph(9, x + 12, yy + 2, 32); OllGL6.Write2D(x + 56, yy + 12, "UP", 11, Desk6.muted)
        ELSE
          IF size[i] = -1 THEN Desk6.Glyph(9, x + 12, yy + 2, 32) ELSIF Ends(name[i], ".ily") THEN Desk6.Glyph(25, x + 12, yy + 2, 32) ELSE Desk6.Glyph(Desk6.KindOf(name[i]), x + 12, yy + 2, 32) END;
          Name2D(x + 56, yy + 12, name[i], 11, (w - 170) DIV 11, c);
          IF size[i] >= 0 THEN s[0] := 0X; IF size[i] = 2147483647 THEN s := "OVER 1 GB" ELSE AddSize(s, size[i]) END; OllGL6.Write2D(x + w - 12 - Len(s) * 10, yy + 13, s, 10, Desk6.muted) END
        END
      END
    END
    RETURN r
  END Files;

  PROCEDURE Key*(k: INTEGER; many: BOOLEAN): INTEGER;   (* a key for the list; 0: not for it, 1: another file is chosen now, 2: Enter on the chosen one, 3: done *)
    VAR r, was, c, i: INTEGER;
  BEGIN r := 3; was := sel;
    IF k = UP THEN DEC(sel) ELSIF k = DOWN THEN INC(sel) ELSIF k = PGUP THEN sel := sel - 10 ELSIF k = PGDN THEN sel := sel + 10 ELSIF k = HOME THEN sel := 0 ELSIF k = ENDK THEN sel := n - 1
    ELSIF k = ENTER THEN IF n > 0 THEN IF size[sel] < 0 THEN Into(sel) ELSE r := 2 END END
    ELSIF (k = BACK) & (n > 0) & (size[0] = -2) THEN Into(0)
    ELSIF (k = 32) & many THEN IF (n > 0) & ~Ends(name[sel], ".z7c") THEN Mark(sel); INC(sel) END
    ELSIF (k > 32) & (k < 127) THEN   (* the next one that begins so *)
      IF (k >= 97) & (k <= 122) THEN k := k - 32 END; i := 1; c := -1;
      WHILE (i <= n) & (c < 0) DO c := (sel + i) MOD n; was := ORD(name[c, 0]); IF (was >= 97) & (was <= 122) THEN was := was - 32 END; IF was # k THEN c := -1 END; INC(i) END; was := sel; IF c >= 0 THEN sel := c END
    ELSE r := 0 END;
    IF sel >= n THEN sel := n - 1 END; IF sel < 0 THEN sel := 0 END; IF (r = 3) & (sel # was) THEN r := 1; See END
    RETURN r
  END Key;

BEGIN n := 0; sel := 0; scroll := 0; marks := 0; dir[0] := 0X; tap := FALSE; down := FALSE; moved := FALSE; hx := 0; hy := 0; mx := 0; my := 0; drag := 0; lh := 400; lx := 0; ly := 0; lw := 0
END Pick1.
