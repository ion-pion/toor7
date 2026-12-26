MODULE Panel1;  (* PANEL 1 (15 dec 2026): English edition of Panou2 - the fairies' panels, in Oberon.
     Panel 0 belongs to the kernel (Toor7) or to Pixipogo; fairies live on panels 1..7, each in a cell:
     the whole panel, a half (column) or a quarter. Move from one to the other with F1..F8 or with a swipe
     (right button held + dragged left/right). Everything that gets decided is here: where a new fairy goes, which panel
     is seen, which fairy drew a new frame, who gets the mouse and the keys, the dots at the bottom.
     Kind (how much of a panel a fairy has) lets an updated fairy come back into the same cell.
     The pixels (copying cells to the screen, the pointer, the dots) are put by Nucleu37 (assembly): the screen may be above 4 GB.
     Pion & Claude, 10.12.2026 / 15.12.2026 *)

  IMPORT SYSTEM, Sched1, KPixels;

  CONST P = 8; Z = 64;

  VAR
    panel, request, dotsT, asked: INTEGER;
    cells: ARRAY P * 4 OF INTEGER;                 (* the id of the fairy in each quarter (0 = free) *)
    gx, gy, gw, gh, last: ARRAY Z OF INTEGER;      (* each fairy's cell; the last frame drawn *)
    rkPos, rkE0, rmPos, pn, right, sum: INTEGER;
    packet: ARRAY 3 OF INTEGER;

  PROCEDURE Shown*(): INTEGER; BEGIN RETURN panel END Shown;

  PROCEDURE Kind*(id: INTEGER): INTEGER;   (* 0 the whole panel, 1 a half, 2 a quarter, -1 unknown *)
    VAR r: INTEGER;
  BEGIN r := -1;
    IF (id >= 0) & (id < Z) & (gw[id] > 0) THEN
      IF gw[id] >= KPixels.Width() THEN r := 0
      ELSIF gh[id] >= KPixels.Height() - 8 THEN r := 1
      ELSE r := 2
      END
    END
    RETURN r
  END Kind;

  PROCEDURE Cell*(p, q: INTEGER): INTEGER;
    VAR r: INTEGER;
  BEGIN IF (p >= 0) & (p < P) & (q >= 0) & (q < 4) THEN r := cells[p * 4 + q] ELSE r := 0 END; RETURN r
  END Cell;

  PROCEDURE Living(id: INTEGER): BOOLEAN;
  BEGIN RETURN (id >= 2) & (id < Z) & Sched1.Alive(id)
  END Living;

  PROCEDURE Busy(p: INTEGER): BOOLEAN;
    VAR q: INTEGER; r: BOOLEAN;
  BEGIN r := FALSE; FOR q := 0 TO 3 DO IF cells[p * 4 + q] # 0 THEN r := TRUE END END; RETURN r
  END Busy;

  PROCEDURE Last*(): INTEGER;   (* the last panel in use (0 = only the kernel's) *)
    VAR p, u: INTEGER;
  BEGIN u := 0; FOR p := 1 TO P - 1 DO IF Busy(p) THEN u := p END END; RETURN u
  END Last;

  PROCEDURE Request*(p: INTEGER);   (* panel p will be shown at the next step *)
  BEGIN request := p
  END Request;

  PROCEDURE Asked*(): INTEGER;   (* Toor7-90: F2.. was pressed while no program is on any panel (0 = no); told once *)
    VAR r: INTEGER;
  BEGIN r := asked; asked := 0; RETURN r
  END Asked;

  PROCEDURE Dots;
    VAR n: INTEGER;
  BEGIN n := Last() + 1; IF n < 2 THEN n := 2 END; KPixels.Dots(n, panel)
  END Dots;

  PROCEDURE All;
  BEGIN KPixels.Zone(0, 0, KPixels.Width(), KPixels.Height())
  END All;

  (* ---------- switching to another panel ---------- *)
  PROCEDURE Switch*(p: INTEGER);
  BEGIN
    IF p < 0 THEN p := 0 END;
    IF p >= P THEN p := P - 1 END;
    IF (p > Last()) & (p # 0) THEN p := Last() END;
    IF p = panel THEN
      IF (Last() > 0) & KPixels.Screen() THEN dotsT := Sched1.Ticks() + 800; Dots END
    ELSE
      Sched1.Lock;
      IF panel = 0 THEN KPixels.Freeze END;   (* panel 0 no longer sees the input, it stays as it was *)
      panel := p; KPixels.SetPanel(p);
      Sched1.Unlock;
      IF KPixels.Screen() THEN
        IF p = 0 THEN KPixels.ShowPanel0 ELSE All END;
        dotsT := Sched1.Ticks() + 800; Dots
      END
    END
  END Switch;

  (* ---------- room for a new fairy ---------- kind 0 = whole (4 quarters), 1 = half (column), 2 = quarter. Writes [panel, x, y, width, height] at adr. Returns the panel, or -1 if there is no room left. *)
  PROCEDURE Place*(id, kind, adr: INTEGER): INTEGER;
    VAR p, q, k, r, W, H, g, x, y, w, h: INTEGER;
  BEGIN
    Sched1.Lock;
    FOR k := 4 TO P * 4 - 1 DO IF (cells[k] # 0) & ~Living(cells[k]) THEN cells[k] := 0 END END;   (* finished fairies *)
    r := -1; q := 0; p := 1;
    WHILE (r < 0) & (p < P) DO
      k := p * 4;
      IF kind = 0 THEN IF ~Busy(p) THEN r := p; q := 0 END
      ELSIF kind = 1 THEN
        IF (cells[k] = 0) & (cells[k + 2] = 0) THEN r := p; q := 0
        ELSIF (cells[k + 1] = 0) & (cells[k + 3] = 0) THEN r := p; q := 1
        END
      ELSE q := 0; WHILE (r < 0) & (q < 4) DO IF cells[k + q] = 0 THEN r := p ELSE INC(q) END END
      END;
      INC(p)
    END;
    IF (r >= 0) & (id >= 0) & (id < Z) THEN
      p := r; k := p * 4;
      W := KPixels.Width() DIV 2; H := KPixels.Height() DIV 2; g := 3;   (* g: the gap between cells *)
      x := q MOD 2 * W; y := q DIV 2 * H; w := W; h := H;
      IF kind = 0 THEN x := 0; y := 0; w := 2 * W; h := 2 * H;
        w := KPixels.Width(); h := KPixels.Height();
        cells[k] := id; cells[k + 1] := id; cells[k + 2] := id; cells[k + 3] := id
      ELSIF kind = 1 THEN y := 0; h := KPixels.Height(); cells[k + q] := id; cells[k + q + 2] := id
      ELSE cells[k + q] := id
      END;
      IF kind # 0 THEN x := x + g; y := y + g; w := w - 2 * g; h := h - 2 * g END;
      gx[id] := x; gy[id] := y; gw[id] := w; gh[id] := h; last[id] := -1;
      SYSTEM.PUT32(adr, p); SYSTEM.PUT32(adr + 4, x); SYSTEM.PUT32(adr + 8, y);
      SYSTEM.PUT32(adr + 12, w); SYSTEM.PUT32(adr + 16, h);
      request := p   (* a new fairy shows itself: go to its panel *)
    ELSE r := -1
    END;
    Sched1.Unlock
    RETURN r
  END Place;

  (* the fairy under the mouse, on the panel being shown (0 = none) *)
  PROCEDURE Target*(x, y: INTEGER): INTEGER;
    VAR q, id, r: INTEGER;
  BEGIN r := 0;
    IF panel # 0 THEN
      q := 0;
      WHILE (r = 0) & (q < 4) DO
        id := cells[panel * 4 + q];
        IF Living(id) & KPixels.HasInput(id) & (x >= gx[id]) & (x < gx[id] + gw[id]) & (y >= gy[id]) & (y < gy[id] + gh[id]) THEN r := id END;
        INC(q)
      END
    END
    RETURN r
  END Target;

  (* ---------- the F1..F8 keys and the swipe, from the keyboard and mouse queues ---------- *)
  PROCEDURE Queues;
    VAR c, w, dx: INTEGER;
  BEGIN
    w := SYSTEM.GET8(KPixels.AdrRkw());
    WHILE rkPos # w DO
      c := SYSTEM.GET8(KPixels.AdrRk() + rkPos); rkPos := (rkPos + 1) MOD 256;
      IF c = 0E0H THEN rkE0 := 1
      ELSE
        IF (rkE0 = 0) & (c >= 3BH) & (c <= 42H) THEN request := c - 3BH END;   (* F1..F8: panel 0..7 *)
        rkE0 := 0
      END
    END;
    w := SYSTEM.GET8(KPixels.AdrRmw());
    WHILE rmPos # w DO
      c := SYSTEM.GET8(KPixels.AdrRm() + rmPos); rmPos := (rmPos + 1) MOD 256;
      IF (pn # 0) OR ODD(c DIV 8) THEN   (* the first byte of the packet has bit 3 *)
        packet[pn] := c; INC(pn);
        IF pn = 3 THEN
          pn := 0;
          dx := packet[1]; IF ODD(packet[0] DIV 16) THEN dx := dx - 256 END;
          IF ODD(packet[0] DIV 2) THEN IF right = 0 THEN right := 1; sum := 0 END; sum := sum + dx
          ELSIF right # 0 THEN
            right := 0;
            IF sum < -150 THEN request := panel + 1      (* dragged left: the next panel *)
            ELSIF sum > 150 THEN request := panel - 1    (* dragged right: the previous one *)
            END
          END
        END
      END
    END
  END Queues;

  (* ---------- one step of the "panels" task (~60 times a second) ---------- *)
  PROCEDURE Step*;
    VAR c, q, id, frame: INTEGER; dead, done: BOOLEAN;
  BEGIN
    Queues; done := FALSE;
    IF request >= 0 THEN c := request; request := -1; IF (c > 0) & (Last() = 0) THEN asked := c END; Switch(c); done := TRUE END;
    IF ~done & ((panel = 0) OR ~KPixels.Screen()) THEN done := TRUE END;
    IF ~done & ~Busy(panel) THEN Switch(Last()); done := TRUE END;
    IF ~done THEN
      dead := FALSE;
      FOR q := 0 TO 3 DO
        id := cells[panel * 4 + q];
        IF (id # 0) & ~Living(id) THEN cells[panel * 4 + q] := 0; dead := TRUE END
      END;
      IF dead THEN All; done := TRUE END
    END;
    IF ~done THEN
      FOR q := 0 TO 3 DO
        id := cells[panel * 4 + q];
        IF (id # 0) & ~((q > 0) & (cells[panel * 4 + q - 1] = id)) & ~((q >= 2) & (cells[panel * 4 + q - 2] = id)) THEN
          Sched1.Lock;
          IF Living(id) THEN
            frame := KPixels.Frame(id);   (* the fairy counts its frames in its screen header *)
            IF (frame # -1) & (frame # last[id]) THEN
              last[id] := frame;
              KPixels.Zone(gx[id], gy[id], gx[id] + gw[id], gy[id] + gh[id])
            END
          END;
          Sched1.Unlock
        END
      END;
      KPixels.Pointer;   (* the mouse pointer, if it moved *)
      IF dotsT # 0 THEN
        IF Sched1.Ticks() - dotsT < 0 THEN Dots
        ELSE dotsT := 0; KPixels.Zone(0, KPixels.Height() - 24, KPixels.Width(), KPixels.Height())
        END
      END
    END
  END Step;

  PROCEDURE Now*(id, x0, y0, x1, y1: INTEGER; hide: BOOLEAN): INTEGER;   (* Toor7-103: a program says that this part of its picture is new: on the glass at once (Step looks only every 15 ms); hide: the arrow of the mouse stays away until it moves *)
    VAR q, r: INTEGER;
  BEGIN r := 0; q := 0;
    IF (id >= 2) & (id < Z) & (panel # 0) & KPixels.Screen() THEN
      WHILE (r = 0) & (q < 4) DO IF cells[panel * 4 + q] = id THEN r := 1 END; INC(q) END;
      IF r = 1 THEN
        Sched1.Lock; last[id] := KPixels.Frame(id); KPixels.Hide(hide);
        IF x1 > gw[id] THEN x1 := gw[id] END; IF y1 > gh[id] THEN y1 := gh[id] END;
        KPixels.Zone(gx[id] + x0, gy[id] + y0, gx[id] + x1, gy[id] + y1); Sched1.Unlock
      END
    END
    RETURN r
  END Now;

BEGIN
  panel := 0; request := -1; dotsT := 0; asked := 0
END Panel1.
