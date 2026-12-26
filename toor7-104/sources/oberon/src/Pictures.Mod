MODULE Pictures;  (* PICTURES (23 Dec 2026, Toor7-95): .jpg .png .gif .webp in a viewer. The one who reads them is Pic6, the eye of IRIS, unchanged. A click on
     the right half shows the next picture of the folder, on the left half the one before; so do the arrows.
     Pion & Claude, 23.12.2026 *)

  IMPORT Kern, Texts, Viewers, Oberon, TextFrames, System, Shelf, Pic6;

  CONST KINDS* = ".jpg .jpeg .png .gif .webp"; NIGHT = 16042AH;

  TYPE Frame = POINTER TO FrameDesc; FrameDesc = RECORD (Viewers.FrameDesc) name: Shelf.Name END;

  VAR W: Texts.Writer; handler: Viewers.Handler; L: Shelf.List; have: Shelf.Name; side: INTEGER; good: BOOLEAN;   (* what Pic6 holds, read for at most side points *)

  PROCEDURE Str(s: ARRAY OF CHAR); BEGIN Texts.WriteString(W, s) END Str;
  PROCEDURE End; BEGIN Texts.WriteLn(W); Texts.Append(Oberon.Log, W) END End;
  PROCEDURE Same(a, b: ARRAY OF CHAR): BOOLEAN; VAR i: INTEGER; BEGIN i := 0; WHILE (a[i] # 0X) & (a[i] = b[i]) DO INC(i) END; RETURN a[i] = b[i] END Same;

  PROCEDURE Need(name: Shelf.Name; most: INTEGER);   (* the picture is in Pic6, fine enough for so many points *)
  BEGIN
    IF ~Same(name, have) OR good & (side < most) & ((Pic6.W > side) OR (Pic6.H > side)) THEN
      have := name; side := most; good := Pic6.Load(name, most); IF ~good THEN Str(name); Str(": "); Str(Pic6.why); End END
    END
  END Need;

  PROCEDURE Draw(F: Frame);   (* as large as fits, never larger than it is; between the points of the picture the colours are mixed *)
    VAR w, h, x, y, x0, y0, most, i, j, fx, fy, a, b, c, d, u, v, sx, sy, r, g, l: INTEGER;
  BEGIN Kern.Fill(F.X, F.Y, F.W, F.H, NIGHT); most := F.W; IF F.H > most THEN most := F.H END;
    IF (F.W > 20) & (F.H > 20) THEN Need(F.name, most);
      IF good & (Pic6.cw > 0) & (Pic6.ch > 0) THEN w := Pic6.cw; h := Pic6.ch;
        IF w > F.W THEN h := h * F.W DIV w; w := F.W END; IF h > F.H THEN w := w * F.H DIV h; h := F.H END; IF w < 1 THEN w := 1 END; IF h < 1 THEN h := 1 END;
        x0 := F.X + (F.W - w) DIV 2; y0 := F.Y + (F.H - h) DIV 2;
        IF (w = Pic6.cw) & (h = Pic6.ch) THEN
          FOR y := 0 TO h - 1 DO j := y * w; FOR x := 0 TO w - 1 DO a := Pic6.pix[j + x]; Kern.Dot(x0 + x, y0 + y, a MOD 256 * 65536 + a DIV 256 MOD 256 * 256 + a DIV 65536 MOD 256) END END
        ELSE sx := (Pic6.cw - 1) * 256 DIV w; sy := (Pic6.ch - 1) * 256 DIV h;
          FOR y := 0 TO h - 1 DO v := y * sy + sy DIV 2; j := v DIV 256; fy := v MOD 256; IF j > Pic6.ch - 2 THEN j := Pic6.ch - 2; fy := 255 END; IF j < 0 THEN j := 0; fy := 0 END; u := sx DIV 2;
            FOR x := 0 TO w - 1 DO i := u DIV 256; fx := u MOD 256; i := j * Pic6.cw + i; a := Pic6.pix[i]; b := a; IF Pic6.cw > 1 THEN b := Pic6.pix[i + 1] END; c := a; d := b; IF Pic6.ch > 1 THEN c := Pic6.pix[i + Pic6.cw]; d := c; IF Pic6.cw > 1 THEN d := Pic6.pix[i + Pic6.cw + 1] END END;
              r := ((a MOD 256 * (256 - fx) + b MOD 256 * fx) * (256 - fy) + (c MOD 256 * (256 - fx) + d MOD 256 * fx) * fy) DIV 65536;
              g := ((a DIV 256 MOD 256 * (256 - fx) + b DIV 256 MOD 256 * fx) * (256 - fy) + (c DIV 256 MOD 256 * (256 - fx) + d DIV 256 MOD 256 * fx) * fy) DIV 65536;
              l := ((a DIV 65536 MOD 256 * (256 - fx) + b DIV 65536 MOD 256 * fx) * (256 - fy) + (c DIV 65536 MOD 256 * (256 - fx) + d DIV 65536 MOD 256 * fx) * fy) DIV 65536;
              Kern.Dot(x0 + x, y0 + y, r * 65536 + g * 256 + l); u := u + sx
            END
          END
        END
      ELSE x := Viewers.Text(F.X + 12, F.Y + 12, F.W - 24, Pic6.why, FALSE, 0C9A75DH, NIGHT)
      END
    END
  END Draw;

  PROCEDURE Folder(name: ARRAY OF CHAR; VAR f: ARRAY OF CHAR);   (* where a file is *)
    VAR i, k: INTEGER;
  BEGIN k := -1; i := 0; WHILE name[i] # 0X DO IF name[i] = "/" THEN k := i END; INC(i) END;
    IF k <= 0 THEN Shelf.Copy("/PIXIPOGO", f) ELSE FOR i := 0 TO k - 1 DO f[i] := name[i] END; f[k] := 0X END
  END Folder;

  PROCEDURE Set(F: Frame; name: ARRAY OF CHAR);
    VAR s: Shelf.Name;
  BEGIN Shelf.Copy(name, F.name); Shelf.Last(name, s); Viewers.Rename(F.V, s); Viewers.Touch(F.V)
  END Set;

  PROCEDURE Step(F: Frame; d: INTEGER);
    VAR f, s: Shelf.Name; i: INTEGER;
  BEGIN Folder(F.name, f); L.n := 0; Shelf.Fill(L, f, KINDS, FALSE); Shelf.Sort(L); Shelf.Last(F.name, s); i := Shelf.Find(L, s);
    IF L.n > 0 THEN i := (i + d + L.n) MOD L.n; Set(F, L.name[i]) END
  END Step;

  PROCEDURE New(): Frame; VAR F: Frame; BEGIN NEW(F); F.handle := handler; F.name[0] := 0X; RETURN F END New;

  PROCEDURE Handle(B: Viewers.Frame; M: Viewers.Msg);
    VAR F, G: Frame; C: Viewers.Copy; K: Viewers.Key; Q: Viewers.Mouse;
  BEGIN F := B(Frame);
    IF M IS Viewers.Draw THEN Draw(F)
    ELSIF M IS Viewers.Mouse THEN Q := M(Viewers.Mouse); IF Q.first THEN Viewers.SetFocus(F) END; IF Q.last THEN IF Q.x > F.X + F.W DIV 2 THEN Step(F, 1) ELSE Step(F, -1) END END
    ELSIF M IS Viewers.Key THEN K := M(Viewers.Key); IF (K.code = 1022) OR (K.code = 1020) OR (K.code = 32) OR (K.code = 1093) THEN Step(F, 1) ELSIF (K.code = 1021) OR (K.code = 1019) OR (K.code = 1092) THEN Step(F, -1) END
    ELSIF M IS Viewers.Copy THEN C := M(Viewers.Copy); G := New(); G.name := F.name; C.F := G
    END
  END Handle;

  PROCEDURE Open(name: ARRAY OF CHAR);   (* in the viewer that has a picture already, or in a new one *)
    VAR V, U: Viewers.Viewer; F: Frame; t: INTEGER;
  BEGIN U := NIL; FOR t := 0 TO 1 DO V := Viewers.First(t); WHILE V # NIL DO IF V.body IS Frame THEN U := V END; V := Viewers.Next(V) END END;
    IF U = NIL THEN F := New(); U := Viewers.Open(Viewers.USER, -1, "Picture", "System.Close System.Copy System.Grow Pictures.Previous Pictures.Next", F) ELSE F := U.body(Frame) END;
    Set(F, name); Viewers.SetFocus(F)
  END Open;

  PROCEDURE All; BEGIN L.n := 0; Shelf.Fill(L, "/PICTURES", KINDS, TRUE); Shelf.Fill(L, "/SHARED", KINDS, TRUE); Shelf.Fill(L, "/DOWNLOAD", KINDS, TRUE); Shelf.Fill(L, "/PIXIPOGO", KINDS, FALSE); Shelf.Sort(L) END All;

  PROCEDURE Show*;   (* Pictures.Show "Name.jpg"    alone: all of them, as lines to click *)
    VAR S: Texts.Scanner; i: INTEGER; T: Texts.Text; G: TextFrames.Frame;
  BEGIN Oberon.OpenPar(S);
    IF (S.class = Texts.Name) OR (S.class = Texts.String) THEN
      IF Kern.Info(S.s) >= 0 THEN Open(S.s) ELSE All; i := Shelf.Find(L, S.s); IF i >= 0 THEN Open(L.name[i]) ELSE Str(S.s); Str(": there is no such file"); End END END
    ELSE All;
      FOR i := 0 TO L.n - 1 DO Str("Pictures.Show "); Texts.Write(W, 22X); Str(L.name[i]); Texts.Write(W, 22X); Texts.WriteLn(W) END; IF L.n = 0 THEN Str("no pictures in /PICTURES"); Texts.WriteLn(W) END;
      IF Oberon.FromPhone() THEN Texts.Append(Oberon.Log, W) ELSE T := Texts.New(); Texts.Append(T, W); System.ShowList(T, "Pictures.Tool") END
    END
  END Show;

  PROCEDURE Here(d: INTEGER); BEGIN IF Oberon.Par.vwr # NIL THEN IF Oberon.Par.vwr.body IS Frame THEN Step(Oberon.Par.vwr.body(Frame), d) END END END Here;
  PROCEDURE Next*; BEGIN Here(1) END Next;
  PROCEDURE Previous*; BEGIN Here(-1) END Previous;

BEGIN Texts.OpenWriter(W); handler := Handle; have[0] := 0X; side := 0; good := FALSE
END Pictures.
