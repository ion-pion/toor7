MODULE Viewers;  (* VIEWERS (23 Dec 2026, Toor7-93): the screen, after Project Oberon: two tracks of viewers that never cover each other - on the left what
     the user works on, on the right the system: the log and the tools. A viewer is a title bar (its name and a few commands) over a body, a Frame.
     The module that makes a frame gives it a handler; the handler gets messages (draw yourself, a key, the mouse ...). Msg can be extended,
     so a new module brings new kinds of frames and of messages without changing this one.
     Pion & Claude, 23.12.2026 *)

  IMPORT Kern, Fonts;

  CONST
    LEFT* = 1; RIGHT* = 2; MIDDLE* = 4;           (* the buttons of the mouse *)
    SHIFT* = 1; CTRL* = 2; ALT* = 4;
    USER* = 0; SYSTEM* = 1;                       (* the tracks *)

  TYPE
    Frame* = POINTER TO FrameDesc; Viewer* = POINTER TO ViewerDesc; Msg* = POINTER TO MsgDesc;
    Handler* = PROCEDURE (F: Frame; M: Msg);
    FrameDesc* = RECORD X*, Y*, W*, H*: INTEGER; handle*: Handler; V*: Viewer END;
    ViewerDesc* = RECORD next: Viewer; track*, y, h: INTEGER; name*: ARRAY 64 OF CHAR; menu*: ARRAY 160 OF CHAR; body*: Frame; mark*, dirty: BOOLEAN; hot: INTEGER END;   (* mark: "!", changed; hot: the word of the title bar under the pointer, -1 *)
    MsgDesc* = RECORD END;
    Draw* = POINTER TO DrawDesc; DrawDesc* = RECORD (MsgDesc) END;
    Mouse* = POINTER TO MouseDesc; MouseDesc* = RECORD (MsgDesc) x*, y*, keys*, mods*, clicks*: INTEGER; first*, last*: BOOLEAN END;   (* from the press (first) to the release (last) *)
    Key* = POINTER TO KeyDesc; KeyDesc* = RECORD (MsgDesc) code*, mods*: INTEGER END;
    Focus* = POINTER TO FocusDesc; FocusDesc* = RECORD (MsgDesc) on*: BOOLEAN END;
    Copy* = POINTER TO CopyDesc; CopyDesc* = RECORD (MsgDesc) F*: Frame END;   (* a second frame of the same thing: into F *)
    Close* = POINTER TO CloseDesc; CloseDesc* = RECORD (MsgDesc) END;
    Hover* = POINTER TO HoverDesc; HoverDesc* = RECORD (MsgDesc) V*: Viewer; x*, y*: INTEGER END;   (* the pointer goes by, with no button: over the body of V, or NIL *)

  VAR
    W*, H*, TH*: INTEGER;                         (* the screen; the height of a title bar *)
    f*, fb*: Fonts.Font;
    ink*, paper*, grey*, line*, bar*, barInk*, focusBar*, select*, accent*, soft*, plate*, hot*: INTEGER; dark*: BOOLEAN;   (* the colours; plate: under a word of a title bar; hot: under what is pointed at *)
    top: ARRAY 2 OF Viewer; tx, tw: ARRAY 2 OF INTEGER;
    full: Viewer; focus*: Frame; drawing*: Viewer; all: BOOLEAN; any*: BOOLEAN;   (* any: something is to be drawn; drawing: the one being drawn now *)
    drawM: Draw; focusM: Focus; closeM: Close;

  PROCEDURE Colors*(k: INTEGER);   (* 0 gold on dark violet, as Byz7 (Toor7-97: how it starts); 1 dark; 2 light *)
  BEGIN dark := k # 2;
    IF k = 0 THEN ink := 0C9A75DH; paper := 16042AH; grey := 8C78A8H; line := 5A3C86H; bar := 341656H; barInk := 0E0BC74H; focusBar := 5C2C94H; select := 54308AH; accent := 0FFD968H; soft := 220A3CH; plate := 22083EH; hot := 0D4A017H
    ELSIF k = 1 THEN ink := 0D8DEE9H; paper := 12161CH; grey := 7A8494H; line := 2C3440H; bar := 222A35H; barInk := 0C4CDDAH; focusBar := 2F4A6BH; select := 34557AH; accent := 7FC8FFH; soft := 1A2029H; plate := paper; hot := accent
    ELSE ink := 101418H; paper := 0FBFBF8H; grey := 7C828AH; line := 9AA2ACH; bar := 0DDE2E8H; barInk := 20262CH; focusBar := 0A9C8EAH; select := 0BFD9F5H; accent := 0A5CA8H; soft := 0EFF1F3H; plate := paper; hot := accent
    END; all := TRUE; any := TRUE
  END Colors;

  PROCEDURE Touch*(V: Viewer); BEGIN IF V # NIL THEN V.dirty := TRUE; any := TRUE END END Touch;   (* it will be drawn again *)
  PROCEDURE TouchAll*; BEGIN all := TRUE; any := TRUE END TouchAll;

  (* ---------- signs on the screen ---------- *)

  PROCEDURE Text*(x, y, w: INTEGER; s: ARRAY OF CHAR; bold: BOOLEAN; fg, bg: INTEGER): INTEGER;   (* one line, UTF-8; at most w points; where it ends *)
    VAR i, u, n, e: INTEGER;
  BEGIN i := 0; e := x + w;
    WHILE (i < LEN(s)) & (s[i] # 0X) & (x + f.w <= e) DO
      u := ORD(s[i]); INC(i);
      IF u >= 192 THEN
        IF u >= 224 THEN u := u MOD 16; n := 2 ELSE u := u MOD 32; n := 1 END;
        WHILE (n > 0) & (i < LEN(s)) & (ORD(s[i]) DIV 64 = 2) DO u := u * 64 + ORD(s[i]) MOD 64; INC(i); DEC(n) END
      END;
      IF bold THEN Fonts.Put(fb, x, y, u, fg, bg) ELSE Fonts.Put(f, x, y, u, fg, bg) END; x := x + f.w
    END
    RETURN x
  END Text;

  PROCEDURE Sign*(x, y, u: INTEGER; bold: BOOLEAN; fg, bg: INTEGER);
  BEGIN IF bold THEN Fonts.Put(fb, x, y, u, fg, bg) ELSE Fonts.Put(f, x, y, u, fg, bg) END
  END Sign;

  PROCEDURE Length(s: ARRAY OF CHAR): INTEGER;   (* in signs *)
    VAR i, n: INTEGER;
  BEGIN i := 0; n := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO IF ORD(s[i]) DIV 64 # 2 THEN INC(n) END; INC(i) END; RETURN n
  END Length;

  PROCEDURE DrawLine*(x0, y0, x1, y1, c: INTEGER);   (* a straight line of points *)
    VAR dx, dy, sx, sy, e, e2: INTEGER; go: BOOLEAN;
  BEGIN dx := ABS(x1 - x0); dy := -ABS(y1 - y0); IF x0 < x1 THEN sx := 1 ELSE sx := -1 END; IF y0 < y1 THEN sy := 1 ELSE sy := -1 END; e := dx + dy; go := TRUE;
    WHILE go DO Kern.Dot(x0, y0, c);
      IF (x0 = x1) & (y0 = y1) THEN go := FALSE ELSE e2 := 2 * e; IF e2 >= dy THEN e := e + dy; x0 := x0 + sx END; IF e2 <= dx THEN e := e + dx; y0 := y0 + sy END END
    END
  END DrawLine;

  (* ---------- where the viewers are ---------- *)

  PROCEDURE Set(V: Viewer; y, h: INTEGER);
    VAR x, w: INTEGER; F: Frame;
  BEGIN
    IF V = full THEN x := 0; w := W; y := 0; h := H ELSE V.y := y; V.h := h; x := tx[V.track]; w := tw[V.track] END;
    F := V.body; F.V := V; F.X := x; F.Y := y + TH; F.W := w; F.H := h - TH; IF F.H < 0 THEN F.H := 0 END; Touch(V)
  END Set;

  PROCEDURE Prev(V: Viewer): Viewer;
    VAR U: Viewer;
  BEGIN U := top[V.track]; IF U = V THEN U := NIL ELSE WHILE (U # NIL) & (U.next # V) DO U := U.next END END; RETURN U
  END Prev;

  PROCEDURE This*(x, y: INTEGER): Viewer;   (* the viewer at this point *)
    VAR V: Viewer; t: INTEGER;
  BEGIN V := full;
    IF V = NIL THEN t := ORD(x >= tx[1]); V := top[t]; WHILE (V # NIL) & (y >= V.y + V.h) DO V := V.next END END
    RETURN V
  END This;

  PROCEDURE PutAt(V: Viewer; track, y: INTEGER);   (* V takes the lower part, from y, of the viewer that is there *)
    VAR U: Viewer; b: INTEGER;
  BEGIN V.track := track; U := top[track];
    IF U = NIL THEN top[track] := V; V.next := NIL; Set(V, 0, H)
    ELSE
      WHILE (U.next # NIL) & (y >= U.y + U.h) DO U := U.next END;
      IF y < U.y + TH THEN y := U.y + TH END; b := U.y + U.h; IF y > b - TH THEN y := b - TH END;
      V.next := U.next; U.next := V; Set(U, U.y, y - U.y); Set(V, y, b - y)
    END
  END PutAt;

  PROCEDURE TakeAway(V: Viewer);   (* its place goes to the one above it, or to the one below *)
    VAR U: Viewer;
  BEGIN IF full = V THEN full := NIL; TouchAll END; U := Prev(V);
    IF U # NIL THEN U.next := V.next; Set(U, U.y, U.h + V.h)
    ELSE top[V.track] := V.next; IF V.next # NIL THEN Set(V.next, 0, V.h + V.next.h) END
    END; any := TRUE; IF top[V.track] = NIL THEN all := TRUE END
  END TakeAway;

  PROCEDURE Full*(V: Viewer);   (* over the whole screen, and back *)
    VAR U: Viewer; t: INTEGER;
  BEGIN U := full; full := NIL; IF U # NIL THEN Set(U, U.y, U.h) END;
    IF (V # NIL) & (V # U) THEN full := V; Set(V, 0, H) END;
    FOR t := 0 TO 1 DO U := top[t]; WHILE U # NIL DO IF U # full THEN Set(U, U.y, U.h) END; U := U.next END END; TouchAll
  END Full;

  PROCEDURE Open*(track, y: INTEGER; name, menu: ARRAY OF CHAR; body: Frame): Viewer;   (* y < 0: half of the largest *)
    VAR V, U, L: Viewer; i: INTEGER;
  BEGIN IF full # NIL THEN Full(NIL) END;
    NEW(V); V.hot := -1; V.body := body; body.V := V; i := 0; WHILE (i < LEN(name)) & (name[i] # 0X) & (i < 63) DO V.name[i] := name[i]; INC(i) END; V.name[i] := 0X;
    i := 0; WHILE (i < LEN(menu)) & (menu[i] # 0X) & (i < 159) DO V.menu[i] := menu[i]; INC(i) END; V.menu[i] := 0X;
    IF y < 0 THEN L := top[track]; U := L; WHILE U # NIL DO IF U.h >= L.h THEN L := U END; U := U.next END; IF L # NIL THEN y := L.y + L.h DIV 2 END END;
    PutAt(V, track, y); all := TRUE
    RETURN V
  END Open;

  PROCEDURE Rename*(V: Viewer; name: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(name)) & (name[i] # 0X) & (i < 63) DO V.name[i] := name[i]; INC(i) END; V.name[i] := 0X; Touch(V)
  END Rename;

  PROCEDURE First*(track: INTEGER): Viewer; BEGIN RETURN top[track] END First;
  PROCEDURE Next*(V: Viewer): Viewer; BEGIN RETURN V.next END Next;

  PROCEDURE SetFocus*(F: Frame);   (* who gets the keys *)
    VAR G: Frame;
  BEGIN
    IF F # focus THEN G := focus; focus := F;
      IF G # NIL THEN focusM.on := FALSE; G.handle(G, focusM); Touch(G.V) END;
      IF F # NIL THEN focusM.on := TRUE; F.handle(F, focusM); Touch(F.V) END
    END
  END SetFocus;

  PROCEDURE Shut*(V: Viewer);   (* closes it *)
  BEGIN IF focus = V.body THEN SetFocus(NIL) END; V.body.handle(V.body, closeM); TakeAway(V)
  END Shut;

  PROCEDURE Drop*;   (* the viewer whose drawing was stopped: away, without asking it *)
    VAR V: Viewer;
  BEGIN V := drawing; drawing := NIL; IF V # NIL THEN IF focus = V.body THEN focus := NIL END; TakeAway(V); TouchAll END
  END Drop;

  PROCEDURE Send*(M: Msg);   (* to every frame *)
    VAR t: INTEGER; V, N: Viewer;
  BEGIN FOR t := 0 TO 1 DO V := top[t]; WHILE V # NIL DO N := V.next; V.body.handle(V.body, M); V := N END END
  END Send;

  PROCEDURE Moved*(V: Viewer; x, y: INTEGER);   (* the title bar of V was dragged to this point *)
    VAR U, P: Viewer; t: INTEGER;
  BEGIN
    IF V # full THEN
      U := This(x, y); P := Prev(V); t := ORD(x >= tx[1]);
      IF (t = V.track) & ((U = V) OR (U = P) & (P # NIL)) THEN
        IF P # NIL THEN
          IF y < P.y + TH THEN y := P.y + TH END; IF y > V.y + V.h - TH THEN y := V.y + V.h - TH END;
          t := V.y + V.h; Set(P, P.y, y - P.y); Set(V, y, t - y)
        END
      ELSE TakeAway(V); PutAt(V, t, y); all := TRUE
      END
    END
  END Moved;

  PROCEDURE Border*(x: INTEGER);   (* where the left track ends *)
    VAR V: Viewer; t: INTEGER;
  BEGIN IF x < 20 * f.w THEN x := 20 * f.w END; IF x > W - 20 * f.w THEN x := W - 20 * f.w END;
    tx[0] := 0; tw[0] := x - 1; tx[1] := x; tw[1] := W - x;
    FOR t := 0 TO 1 DO V := top[t]; WHILE V # NIL DO Set(V, V.y, V.h); V := V.next END END; TouchAll
  END Border;

  PROCEDURE Wide*(track: INTEGER): INTEGER; BEGIN RETURN tw[track] DIV f.w END Wide;   (* how many signs stand in a line of this track *)

  PROCEDURE BorderAt*(x: INTEGER): BOOLEAN; BEGIN RETURN (full = NIL) & (ABS(x - tx[1]) <= 2) END BorderAt;

  PROCEDURE Size*(w: INTEGER);   (* other letters, w points wide *)
    VAR V: Viewer; t, old: INTEGER;
  BEGIN old := TH; Fonts.Open(f, w, FALSE); Fonts.Open(fb, w, TRUE); TH := f.h + 4;
    IF old # TH THEN
      FOR t := 0 TO 1 DO V := top[t]; WHILE V # NIL DO Set(V, V.y, V.h); V := V.next END END
    END; TouchAll
  END Size;

  (* ---------- the title bar ---------- *)

  PROCEDURE InTitle*(V: Viewer; y: INTEGER): BOOLEAN; BEGIN RETURN y < V.body.Y END InTitle;

  PROCEDURE Next1(V: Viewer; VAR i, a, e: INTEGER): BOOLEAN;   (* the command of the title bar that begins at i or after; it is shown from a on, without its module; e = its end *)
  BEGIN WHILE V.menu[i] = " " DO INC(i) END; a := i; e := i; WHILE V.menu[e] > " " DO IF V.menu[e] = "." THEN a := e + 1 END; INC(e) END
    RETURN e > i
  END Next1;

  PROCEDURE NameLen(V: Viewer): INTEGER;   (* how much of the name is shown: the commands need their place too *)
    VAR i, a, e, n, m: INTEGER;
  BEGIN i := 0; m := 3; WHILE Next1(V, i, a, e) DO m := m + e - a + 2; i := e END; m := (V.body.W - 6) DIV f.w - m; IF m < 6 THEN m := 6 END; n := Length(V.name); IF n > m THEN n := m END; RETURN n
  END NameLen;

  PROCEDURE At(V: Viewer; x: INTEGER): INTEGER;   (* where in V.menu the command at x begins, -1 = none is there *)
    VAR i, a, e, c, k, r: INTEGER;
  BEGIN r := -1; k := (x - V.body.X - 6 + f.w DIV 2) DIV f.w; c := NameLen(V) + 3; i := 0;
    WHILE Next1(V, i, a, e) DO IF (k >= c) & (k <= c + e - a) THEN r := i END; c := c + e - a + 2; i := e END
    RETURN r
  END At;

  PROCEDURE Word*(V: Viewer; x: INTEGER; VAR s: ARRAY OF CHAR);   (* the command of the title bar at x, or "" *)
    VAR i, k: INTEGER;
  BEGIN k := At(V, x); i := 0; IF k >= 0 THEN WHILE (V.menu[k] > " ") & (i < LEN(s) - 1) DO s[i] := V.menu[k]; INC(i); INC(k) END END; s[i] := 0X
  END Word;

  PROCEDURE Point*(x, y: INTEGER): Viewer;   (* the pointer is here: the word of a title bar under it lights up; -> the viewer whose body is here *)
    VAR t, k: INTEGER; V, U: Viewer;
  BEGIN U := This(x, y);
    FOR t := 0 TO 1 DO V := top[t]; WHILE V # NIL DO k := -1; IF V = U THEN IF InTitle(V, y) THEN k := At(V, x) END END; IF k # V.hot THEN V.hot := k; Touch(V) END; V := V.next END END;
    IF U # NIL THEN IF InTitle(U, y) THEN U := NIL END END
    RETURN U
  END Point;

  PROCEDURE Menu*(V: Viewer; menu: ARRAY OF CHAR);   (* other commands in the title bar *)
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(menu)) & (menu[i] # 0X) & (i < 159) DO V.menu[i] := menu[i]; INC(i) END; V.menu[i] := 0X; V.hot := -1; Touch(V)
  END Menu;

  PROCEDURE Title(V: Viewer);
    VAR x, y, c, i, a, e, n, fg, bg: INTEGER; F: Frame;
  BEGIN F := V.body; y := F.Y - TH; c := bar; IF F = focus THEN c := focusBar END; n := NameLen(V);
    Kern.Fill(F.X, y, F.W, TH - 1, c); Kern.Fill(F.X, y + TH - 1, F.W, 1, line);
    x := Text(F.X + 6, y + 1, n * f.w, V.name, TRUE, barInk, c); x := F.X + 6 + n * f.w; IF V.mark THEN Fonts.Put(fb, x, y + 1, 33, accent, c) END;
    x := x + 3 * f.w; i := 0;
    WHILE Next1(V, i, a, e) & (x + (e - a) * f.w + f.w DIV 2 <= F.X + F.W) DO   (* each one on a small plate, to be seen that it can be pressed *)
      fg := barInk; bg := plate; IF V.hot = i THEN fg := paper; bg := hot END; Kern.Fill(x - f.w DIV 2, y + 2, (e - a + 1) * f.w, TH - 5, bg);
      WHILE a < e DO Fonts.Put(f, x, y + 1, ORD(V.menu[a]), fg, bg); x := x + f.w; INC(a) END; x := x + 2 * f.w; i := e
    END
  END Title;

  PROCEDURE Room*(rows: INTEGER);   (* the lowest rows are left for something else (the samples of Sound); 0 = they come back *)
    VAR V: Viewer; t, old: INTEGER;
  BEGIN old := H; H := Kern.Height() - rows;
    IF H # old THEN
      FOR t := 0 TO 1 DO V := top[t]; IF V # NIL THEN WHILE V.next # NIL DO V := V.next END;
          IF H - V.y >= TH THEN Set(V, V.y, H - V.y)
          ELSE V := top[t]; V.y := 0; WHILE V.next # NIL DO V.next.y := V.next.y * H DIV old; Set(V, V.y, V.next.y - V.y); V := V.next END; Set(V, V.y, H - V.y)
          END
        END
      END;
      IF full # NIL THEN Set(full, 0, H) END; TouchAll
    END
  END Room;

  PROCEDURE Show*;   (* what changed is drawn, and the picture goes to the screen *)
    VAR t: INTEGER; V: Viewer; e: BOOLEAN;

    PROCEDURE Draw1(V: Viewer);
    BEGIN V.dirty := FALSE; drawing := V; IF V.body.H > 0 THEN V.body.handle(V.body, drawM) END; Title(V); drawing := NIL
    END Draw1;

  BEGIN
    IF any THEN
      any := FALSE; e := all; all := FALSE;
      IF full # NIL THEN IF e OR full.dirty THEN Draw1(full) END
      ELSE
        FOR t := 0 TO 1 DO
          V := top[t]; IF e & (V = NIL) THEN Kern.Fill(tx[t], 0, tw[t], H, soft) END;
          WHILE V # NIL DO IF e OR V.dirty THEN Draw1(V) END; V := V.next END
        END;
        Kern.Fill(tx[1] - 1, 0, 1, H, line)
      END;
      Kern.Show
    END
  END Show;

  PROCEDURE Start*(): BOOLEAN;
    VAR ok: BOOLEAN; w: INTEGER;
  BEGIN ok := Kern.Open();
    IF ok THEN W := Kern.Width(); H := Kern.Height(); w := 9; IF W < 1000 THEN w := 7 ELSIF W >= 2400 THEN w := 14 ELSIF W >= 1800 THEN w := 10 END;
      Colors(0); Size(w); Border(W * 5 DIV 8)
    END
    RETURN ok
  END Start;

BEGIN NEW(drawM); NEW(focusM); NEW(closeM); top[0] := NIL; top[1] := NIL; full := NIL; focus := NIL
END Viewers.
