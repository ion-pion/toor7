MODULE Kern7A;  (* KERN 7A (16 dec 2026, Toor7 A1): the Toor7 core, hosted on Android, in Oberon.
     On the laptop the kernel (Kernel1, Sched1, Cube1, Log1 ...) owns the machine. On the phone Android owns it,
     so this module keeps what Toor7 is above the hardware, with the same rules as the kernel:
       - the JOURNAL: the last 64 lines, each with the moment it came (Log1 keeps 48 on the laptop);
       - the FAIRIES: Pixipogo and its programs are Toor7's fairies; the one on screen runs, the others sleep;
         every fairy counts how many times it was woken and how many frames it was shown;
       - the CUBE (Cube1's rules, the same cube as on the laptop): a single 7x7x7 cube, closed like a torus.
           files: x = the type (extension), y = the name (djb2 hash MOD 7, as Cube1.Place), z = the size class
             that Pixipogo's file system (Fs2) already keeps;
           the fairies are files on layer z = 3: fairy-NAME, at x = h MOD 7, y = (h DIV 7) MOD 7 (Cube1.Fairy);
           the machines live in the corners: corner k = (6*bit0, 6*bit1, 6*bit2); corner 0 is "me", this phone.
           The other corners come from corners.txt (lines "k NAME", k = 1..7), so the laptop can sit in one.
       - the STEPS through the cube are Cube1's: x+ y- x+y+z- x+3 3,5,1 corner5 ..
     Pion & Claude, 16.12.2026 *)
  IMPORT Out, Clock, File, Fs2, Desk6, Plat7;

  CONST
    NR = 64; LR = 80;            (* the journal *)
    NF* = 24;                    (* fairies *)
    OB = 600; NAMELEN = 48;      (* things in the cube *)
    File0* = 0; Fairy0* = 1; Machine0* = 2;   (* kinds of things *)

  TYPE Name* = ARRAY NAMELEN OF CHAR;


  VAR
    (* the journal *)
    line: ARRAY NR, LR OF CHAR; when: ARRAY NR OF INTEGER; nl: INTEGER;
    (* the fairies *)
    fname, fjob: ARRAY NF, 16 OF CHAR; fscene, fwakes, fshown, fx, fy: ARRAY NF OF INTEGER; nf, cur: INTEGER;
    (* the cube *)
    tname: ARRAY OB OF Name; tx, ty, tz, tkind: ARRAY OB OF INTEGER; nt: INTEGER;
    machine, addr: ARRAY 8 OF Name;   (* addr: "HOST:PORT" of the machine in the corner (corners.txt), "" = none *)
    kmap, cmap: ARRAY 343 OF INTEGER;   (* per cell: the strongest kind (-1 empty) and how many things *)
    frames, tRefresh, lastFiles: INTEGER;
    (* A5/F2: the origin of the torus. Pion: the first start stays the reference, every copy keeps that clock; the origin is
       the moment Toor7 first runs from the laptop's own disk, bare metal, without the stick. A hosted Toor7 never makes one:
       it waits, and takes it from the machine of a corner (/api/origin), with its clock's difference put right. *)
    oUtc, oLocal, oId: INTEGER; oHas: BOOLEAN; oFrom: Name;   (* the origin (unix seconds, UTC), the same moment on this clock *)
    nowSec, nowMs: INTEGER;   (* this clock: the local seconds read from clock.txt, and Clock.Ms at that read *)

  (* ---------- strings ---------- *)
  PROCEDURE Len(s: ARRAY OF CHAR): INTEGER;
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO INC(i) END
    RETURN i
  END Len;

  PROCEDURE Copy(s: ARRAY OF CHAR; VAR d: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) & (i < LEN(d) - 1) DO d[i] := s[i]; INC(i) END; d[i] := 0X
  END Copy;

  PROCEDURE Add(VAR d: ARRAY OF CHAR; s: ARRAY OF CHAR);
    VAR i, j: INTEGER;
  BEGIN i := Len(d); j := 0;
    WHILE (j < LEN(s)) & (s[j] # 0X) & (i < LEN(d) - 1) DO d[i] := s[j]; INC(i); INC(j) END; d[i] := 0X
  END Add;

  PROCEDURE AddN*(VAR d: ARRAY OF CHAR; v: INTEGER);
    VAR t: ARRAY 12 OF CHAR; k, i: INTEGER;
  BEGIN
    IF v < 0 THEN Add(d, "-"); v := -v END;
    k := 0; REPEAT t[k] := CHR(ORD("0") + v MOD 10); v := v DIV 10; INC(k) UNTIL v = 0;
    i := Len(d); WHILE (k > 0) & (i < LEN(d) - 1) DO DEC(k); d[i] := t[k]; INC(i) END; d[i] := 0X
  END AddN;

  PROCEDURE Upper(VAR s: ARRAY OF CHAR);   (* the screen font is in capitals *)
    VAR i: INTEGER;
  BEGIN i := 0;
    WHILE (i < LEN(s)) & (s[i] # 0X) DO IF (s[i] >= "a") & (s[i] <= "z") THEN s[i] := CHR(ORD(s[i]) - 32) END; INC(i) END
  END Upper;

  (* ---------- the journal ---------- *)
  PROCEDURE Say*(s: ARRAY OF CHAR);   (* a line in the journal (and on the terminal of Byz7) *)
    VAR k: INTEGER;
  BEGIN
    k := nl MOD NR; Copy(s, line[k]); when[k] := Plat7.Uptime(); INC(nl);
    Out.String("toor7: "); Out.String(s); Out.Ln
  END Say;

  PROCEDURE Lines*(): INTEGER;   (* how many lines since the start *)
  BEGIN RETURN nl
  END Lines;

  PROCEDURE Line*(k: INTEGER; VAR s: ARRAY OF CHAR; VAR ms: INTEGER): BOOLEAN;   (* FALSE: it left the journal *)
    VAR ok: BOOLEAN;
  BEGIN ok := (k >= 0) & (k < nl) & (k >= nl - NR);
    IF ok THEN Copy(line[k MOD NR], s); ms := when[k MOD NR] END
    RETURN ok
  END Line;

  (* ---------- the cube: Cube1's rules ---------- *)
  PROCEDURE Rest7(h: INTEGER): INTEGER;   (* h MOD 7 with h seen as unsigned (as in C): 2^32 MOD 7 = 4 *)
    VAR r: INTEGER;
  BEGIN r := h MOD 7; IF h < 0 THEN r := (r + 4) MOD 7 END
    RETURN r
  END Rest7;

  PROCEDURE Hash(s: ARRAY OF CHAR; from, upto: INTEGER): INTEGER;   (* djb2, from "from" to "upto"-1 *)
    VAR h, i: INTEGER;
  BEGIN h := 5381; i := from; WHILE (i < upto) & (i < LEN(s)) & (s[i] # 0X) DO h := h * 33 + ORD(s[i]); INC(i) END
    RETURN h
  END Hash;

  PROCEDURE Place(s: ARRAY OF CHAR; VAR x, y: INTEGER);   (* x = the type, y = the name *)
    VAR k, p: INTEGER;
  BEGIN k := Len(s); p := k; WHILE (p > 0) & (s[p - 1] # ".") DO DEC(p) END;
    IF p > 0 THEN x := Rest7(Hash(s, p, k)); y := Rest7(Hash(s, 0, p - 1)) ELSE x := 0; y := Rest7(Hash(s, 0, k)) END
  END Place;

  PROCEDURE IsCorner*(x, y, z: INTEGER): BOOLEAN;
  BEGIN RETURN ((x = 0) OR (x = 6)) & ((y = 0) OR (y = 6)) & ((z = 0) OR (z = 6))
  END IsCorner;

  PROCEDURE CornerOf*(x, y, z: INTEGER): INTEGER;   (* the corner's number, -1 = not a corner *)
    VAR k: INTEGER;
  BEGIN IF IsCorner(x, y, z) THEN k := x DIV 6 + 2 * (y DIV 6) + 4 * (z DIV 6) ELSE k := -1 END
    RETURN k
  END CornerOf;

  PROCEDURE Thing(s: ARRAY OF CHAR; x, y, z, kind: INTEGER);
    VAR c: INTEGER;
  BEGIN
    IF nt < OB THEN Copy(s, tname[nt]); tx[nt] := x; ty[nt] := y; tz[nt] := z; tkind[nt] := kind; INC(nt);
      c := x * 49 + y * 7 + z; INC(cmap[c]); IF kind > kmap[c] THEN kmap[c] := kind END
    END
  END Thing;

  PROCEDURE Machines;   (* corner 0 = me; the others from corners.txt *)
    VAR h, c, k, i: INTEGER; s: Name;
  BEGIN
    FOR k := 0 TO 7 DO machine[k][0] := 0X; addr[k][0] := 0X END;
    machine[0] := "ME: TOOR7 "; Plat7.Version(s); Add(machine[0], s); Add(machine[0], " ON "); Plat7.Model(s); Upper(s); Add(machine[0], s);
    h := File.Open("corners.txt");
    IF h >= 0 THEN
      c := File.Read(h);
      WHILE c >= 0 DO
        WHILE (c = 10) OR (c = 13) OR (c = 32) DO c := File.Read(h) END;
        IF (c >= ORD("1")) & (c <= ORD("7")) THEN
          k := c - ORD("0"); c := File.Read(h); WHILE c = 32 DO c := File.Read(h) END;
          i := 0; WHILE (c > 32) & (i < NAMELEN - 1) DO s[i] := CHR(c); INC(i); c := File.Read(h) END; s[i] := 0X;
          Upper(s); IF i > 0 THEN machine[k] := s END;
          WHILE c = 32 DO c := File.Read(h) END;   (* A4: then the address, HOST:PORT *)
          i := 0; WHILE (c > 32) & (i < NAMELEN - 1) DO s[i] := CHR(c); INC(i); c := File.Read(h) END; s[i] := 0X;
          addr[k] := s;
          WHILE (c >= 0) & (c # 10) DO c := File.Read(h) END
        ELSE WHILE (c >= 0) & (c # 10) DO c := File.Read(h) END
        END
      END;
      File.Close(h)
    END
  END Machines;

  PROCEDURE Refresh*;   (* the cube again: files, fairies, machines *)
    VAR i, x, y, k: INTEGER; s: Name; t: Name;
  BEGIN
    nt := 0; FOR i := 0 TO 342 DO kmap[i] := -1; cmap[i] := 0 END;
    Machines;
    FOR k := 0 TO 7 DO
      IF machine[k][0] # 0X THEN Thing(machine[k], (k MOD 2) * 6, (k DIV 2 MOD 2) * 6, (k DIV 4) * 6, Machine0) END
    END;
    FOR i := 0 TO nf - 1 DO
      t := "fairy-"; Add(t, fname[i]); Thing(t, fx[i], fy[i], 3, Fairy0)
    END;
    FOR i := 0 TO Fs2.Count() - 1 DO
      Fs2.Name(i, s); Place(s, x, y); Thing(s, x, y, Fs2.Z(i), File0)
    END;
    lastFiles := Fs2.Count(); tRefresh := Clock.Ms()
  END Refresh;

  PROCEDURE Things*(): INTEGER;
  BEGIN RETURN nt
  END Things;

  PROCEDURE Files*(): INTEGER;
  BEGIN RETURN Fs2.Count()
  END Files;

  PROCEDURE Count*(x, y, z: INTEGER): INTEGER;   (* how many things in the cell *)
  BEGIN RETURN cmap[x * 49 + y * 7 + z]
  END Count;

  PROCEDURE KindAt*(x, y, z: INTEGER): INTEGER;   (* -1 empty, else the strongest kind there: machine 2, fairy 1, file 0 *)
  BEGIN RETURN kmap[x * 49 + y * 7 + z]
  END KindAt;

  PROCEDURE ThingIn*(x, y, z, j: INTEGER; VAR s: ARRAY OF CHAR; VAR kind: INTEGER): BOOLEAN;   (* thing j of the cell *)
    VAR i, c: INTEGER; ok: BOOLEAN;
  BEGIN ok := FALSE; c := 0; i := 0;
    WHILE ~ok & (i < nt) DO
      IF (tx[i] = x) & (ty[i] = y) & (tz[i] = z) THEN
        IF c = j THEN Copy(tname[i], s); kind := tkind[i]; ok := TRUE END; INC(c)
      END;
      INC(i)
    END
    RETURN ok
  END ThingIn;

  PROCEDURE Address*(k: INTEGER; VAR s: ARRAY OF CHAR);   (* A4: "HOST:PORT", "" = none *)
  BEGIN IF (k >= 0) & (k < 8) THEN Copy(addr[k], s) ELSE s[0] := 0X END
  END Address;

  PROCEDURE ThingAt*(i: INTEGER; VAR s: ARRAY OF CHAR; VAR x, y, z, kind: INTEGER): BOOLEAN;   (* A4: thing i, for /api/cub *)
    VAR ok: BOOLEAN;
  BEGIN ok := (i >= 0) & (i < nt);
    IF ok THEN Copy(tname[i], s); x := tx[i]; y := ty[i]; z := tz[i]; kind := tkind[i] END
    RETURN ok
  END ThingAt;

  PROCEDURE Machine*(k: INTEGER; VAR s: ARRAY OF CHAR);   (* "" = a free corner *)
  BEGIN IF (k >= 0) & (k < 8) THEN Copy(machine[k], s) ELSE s[0] := 0X END
  END Machine;

  PROCEDURE Step*(w: ARRAY OF CHAR; VAR x, y, z: INTEGER): BOOLEAN;   (* Cube1.Step: FALSE = not a step *)
    VAR a, b, c, i, s, k: INTEGER; ax: CHAR; ok: BOOLEAN;
  BEGIN ok := TRUE;
    IF (w[0] = ".") & (w[1] = ".") & (w[2] = 0X) THEN x := 3; y := 3; z := 3
    ELSIF (w[0] = "c") & (w[1] = "o") & (w[2] = "r") & (w[3] = "n") & (w[4] = "e") & (w[5] = "r") & (w[6] >= "0") & (w[6] <= "7") & (w[7] = 0X) THEN
      k := ORD(w[6]) - ORD("0"); x := (k MOD 2) * 6; y := (k DIV 2 MOD 2) * 6; z := (k DIV 4) * 6
    ELSIF (w[0] >= "0") & (w[0] <= "6") & (w[1] = ",") & (w[2] >= "0") & (w[2] <= "6") & (w[3] = ",") & (w[4] >= "0") & (w[4] <= "6") & (w[5] = 0X) THEN
      x := ORD(w[0]) - ORD("0"); y := ORD(w[2]) - ORD("0"); z := ORD(w[4]) - ORD("0")
    ELSE
      a := x; b := y; c := z; i := 0; ok := w[0] # 0X;
      WHILE ok & (w[i] # 0X) DO
        IF (w[i] = "+") OR (w[i] = "-") THEN ax := w[i + 1]; IF w[i] = "+" THEN s := 1 ELSE s := -1 END
        ELSE ax := w[i]; IF w[i + 1] = "+" THEN s := 1 ELSIF w[i + 1] = "-" THEN s := -1 ELSE s := 0 END
        END;
        IF (s = 0) OR (w[i + 1] = 0X) THEN ok := FALSE
        ELSE
          i := i + 2; k := 0;
          WHILE (w[i] >= "0") & (w[i] <= "9") DO k := k * 10 + ORD(w[i]) - ORD("0"); INC(i) END;
          IF k = 0 THEN k := 1 END;
          IF ax = "x" THEN a := a + s * k ELSIF ax = "y" THEN b := b + s * k ELSIF ax = "z" THEN c := c + s * k ELSE ok := FALSE END
        END
      END;
      IF ok THEN x := a MOD 7; y := b MOD 7; z := c MOD 7 END
    END
    RETURN ok
  END Step;

  (* ---------- the origin ---------- *)
  PROCEDURE Days(y, m, d: INTEGER): INTEGER;   (* days from 1970-01-01 (Howard Hinnant's days_from_civil) *)
    VAR era, yoe, doy, doe: INTEGER;
  BEGIN
    IF m <= 2 THEN DEC(y) END;
    era := y DIV 400; yoe := y - era * 400;
    IF m > 2 THEN doy := (153 * (m - 3) + 2) DIV 5 + d - 1 ELSE doy := (153 * (m + 9) + 2) DIV 5 + d - 1 END;
    doe := yoe * 365 + yoe DIV 4 - yoe DIV 100 + doy
    RETURN era * 146097 + doe - 719468
  END Days;

  PROCEDURE LocalNow*(): INTEGER;   (* seconds of this clock (local time counted as if UTC); -1 = no clock *)
    VAR r: INTEGER;
  BEGIN
    IF (nowSec < 0) OR (Clock.Ms() - nowMs > 10000) THEN
      IF Fs2.ReadClock() & (Fs2.Now(0) > 2000) THEN
        nowSec := Days(Fs2.Now(0), Fs2.Now(1), Fs2.Now(2)) * 86400 + Fs2.Now(3) * 3600 + Fs2.Now(4) * 60 + Fs2.Now(5); nowMs := Clock.Ms()
      END
    END;
    IF nowSec < 0 THEN r := -1 ELSE r := nowSec + (Clock.Ms() - nowMs) DIV 1000 END
    RETURN r
  END LocalNow;

  PROCEDURE SaveOrigin;
    VAR h, i: INTEGER; s: ARRAY 120 OF CHAR;
  BEGIN
    h := File.Create("origin.txt");
    IF h >= 0 THEN
      s := "ORIGIN "; AddN(s, oUtc); Add(s, " "); AddN(s, oId); Add(s, " "); Add(s, oFrom);
      i := 0; WHILE s[i] # 0X DO File.Write(h, ORD(s[i])); INC(i) END; File.Write(h, 10);
      s := "LOCAL "; AddN(s, oLocal); i := 0; WHILE s[i] # 0X DO File.Write(h, ORD(s[i])); INC(i) END; File.Write(h, 10);
      File.Close(h)
    END
  END SaveOrigin;

  PROCEDURE Num(h: INTEGER; VAR c: INTEGER): INTEGER;   (* the next number of the file *)
    VAR v: INTEGER; neg: BOOLEAN;
  BEGIN
    WHILE (c >= 0) & ~((c >= ORD("0")) & (c <= ORD("9")) OR (c = ORD("-"))) DO c := File.Read(h) END;
    neg := c = ORD("-"); IF neg THEN c := File.Read(h) END; v := 0;
    WHILE (c >= ORD("0")) & (c <= ORD("9")) DO v := v * 10 + c - ORD("0"); c := File.Read(h) END;
    IF neg THEN v := -v END
    RETURN v
  END Num;

  PROCEDURE LoadOrigin;   (* origin.txt: ORIGIN utc id FROM / LOCAL seconds *)
    VAR h, c, i: INTEGER;
  BEGIN
    oHas := FALSE; h := File.Open("origin.txt");
    IF h >= 0 THEN
      c := File.Read(h); oUtc := Num(h, c); oId := Num(h, c);
      WHILE c = 32 DO c := File.Read(h) END;
      i := 0; WHILE (c >= 32) & (i < NAMELEN - 1) DO oFrom[i] := CHR(c); INC(i); c := File.Read(h) END; oFrom[i] := 0X;
      oLocal := Num(h, c); File.Close(h);
      oHas := oUtc > 0
    END
  END LoadOrigin;

  PROCEDURE HasOrigin*(): BOOLEAN;
  BEGIN RETURN oHas
  END HasOrigin;

  PROCEDURE Origin*(VAR utc, id: INTEGER; VAR from: ARRAY OF CHAR);
  BEGIN utc := oUtc; id := oId; Copy(oFrom, from)
  END Origin;

  PROCEDURE Age*(): INTEGER;   (* seconds since the origin; -1 = no origin (or no clock) *)
    VAR n, r: INTEGER;
  BEGIN r := -1;
    IF oHas THEN n := LocalNow(); IF n >= 0 THEN r := n - oLocal END END
    RETURN r
  END Age;

  PROCEDURE Adopt*(utc, theirNow, id: INTEGER; from: ARRAY OF CHAR);   (* the origin of another machine; once, never again *)
    VAR n: INTEGER; s: ARRAY LR OF CHAR;
  BEGIN
    n := LocalNow();
    IF ~oHas & (utc > 0) & (theirNow >= utc) & (n >= 0) THEN
      oUtc := utc; oId := id; Copy(from, oFrom); oLocal := n - (theirNow - utc); oHas := TRUE; SaveOrigin;
      s := "origin taken from "; Add(s, from); Add(s, ": the torus is "); AddN(s, (theirNow - utc) DIV 86400); Add(s, " days old"); Say(s)
    END
  END Adopt;

  (* ---------- the fairies ---------- *)
  PROCEDURE Fairy(nm, job: ARRAY OF CHAR; scene: INTEGER);
    VAR h: INTEGER;
  BEGIN
    IF nf < NF THEN
      Copy(nm, fname[nf]); Copy(job, fjob[nf]); fscene[nf] := scene; fwakes[nf] := 0; fshown[nf] := 0;
      h := Hash(fname[nf], 0, 16); fx[nf] := Rest7(h); fy[nf] := Rest7(h DIV 7);
      INC(nf)
    END
  END Fairy;

  PROCEDURE Fairies*(): INTEGER;
  BEGIN RETURN nf
  END Fairies;

  PROCEDURE FairyName*(i: INTEGER; VAR s: ARRAY OF CHAR);
  BEGIN IF (i >= 0) & (i < nf) THEN Copy(fname[i], s) ELSE s[0] := 0X END
  END FairyName;

  PROCEDURE FairyJob*(i: INTEGER; VAR s: ARRAY OF CHAR);
  BEGIN IF (i >= 0) & (i < nf) THEN Copy(fjob[i], s) ELSE s[0] := 0X END
  END FairyJob;

  PROCEDURE FairyScene*(i: INTEGER): INTEGER;
  BEGIN RETURN fscene[i]
  END FairyScene;

  PROCEDURE FairyWakes*(i: INTEGER): INTEGER;
  BEGIN RETURN fwakes[i]
  END FairyWakes;

  PROCEDURE FairyShown*(i: INTEGER): INTEGER;   (* frames on screen *)
  BEGIN RETURN fshown[i]
  END FairyShown;

  PROCEDURE FairyCell*(i: INTEGER; VAR x, y: INTEGER);   (* z is always 3 *)
  BEGIN x := fx[i]; y := fy[i]
  END FairyCell;

  PROCEDURE Current*(): INTEGER;   (* the fairy on screen, -1 = none *)
  BEGIN RETURN cur
  END Current;

  PROCEDURE Running*(): INTEGER;   (* how many fairies have been woken at least once *)
    VAR i, c: INTEGER;
  BEGIN c := 0; FOR i := 0 TO nf - 1 DO IF fwakes[i] > 0 THEN INC(c) END END
    RETURN c
  END Running;

  (* every frame, with the scene Pixipogo shows: who runs now *)
  PROCEDURE Tick*(scene: INTEGER);
    VAR i, k: INTEGER; s: ARRAY LR OF CHAR;
  BEGIN
    INC(frames);
    k := -1; FOR i := 0 TO nf - 1 DO IF (k < 0) & (fscene[i] = scene) THEN k := i END END;
    IF k # cur THEN
      IF k >= 0 THEN
        INC(fwakes[k]);
        IF fwakes[k] = 1 THEN s := "woke fairy-"; Add(s, fname[k]); Add(s, " in cell "); AddN(s, fx[k]); Add(s, ","); AddN(s, fy[k]); Add(s, ",3"); Say(s) END
      END;
      cur := k
    END;
    IF cur >= 0 THEN INC(fshown[cur]) END;
    IF (Fs2.Count() # lastFiles) OR (Clock.Ms() - tRefresh > 20000) THEN
      IF Fs2.Count() # lastFiles THEN s := "cube: "; AddN(s, Fs2.Count()); Add(s, " files now"); Say(s) END;
      Refresh
    END
  END Tick;

  PROCEDURE Frames*(): INTEGER;
  BEGIN RETURN frames
  END Frames;

  (* the start, before the window: the fairies of Pixipogo with their scenes (CubN57: HOME 0, SYNTH 1 ... HUNT 20) *)
  PROCEDURE Start*(toorScene: INTEGER);
    VAR s: ARRAY LR OF CHAR; v, sc: INTEGER; nm, job: ARRAY 16 OF CHAR;
  BEGIN
    s := "Toor7 "; Plat7.Version(nm); Add(s, nm); Add(s, " - root - hosted on "); Plat7.Host(nm); Add(s, nm); Add(s, ", server and interface"); Say(s);
    s := "from Toor7-82, compiler OLLX 14, cpu "; Plat7.Cpu(nm); Add(s, nm); Say(s);
    s := "platform module: Plat7 ("; Plat7.Module(nm); Add(s, nm); Add(s, ") - one module per platform"); Say(s);
    Say("cube: 7x7x7 = 343 cells, a torus, corner 0 = this computer");
    Fairy("KERNEL", "TOOR7", toorScene);
    Fairy("PIXIPOGO", "HOME", 0);
    FOR v := 0 TO 17 DO
      IF v <= 2 THEN sc := v + 1 ELSIF v = 3 THEN sc := 4 ELSIF v = 4 THEN sc := 6 ELSIF v = 5 THEN sc := 7
      ELSIF v <= 9 THEN sc := v + 3 ELSIF v = 10 THEN sc := 13 ELSE sc := v + 3
      END;
      Desk6.FairyName(v, nm); Desk6.Job(v, job); Fairy(nm, job, sc)
    END;
    s := "fairies: "; AddN(s, nf); Add(s, " - Pixipogo and its programs - on layer z = 3"); Say(s)
  END Start;

  PROCEDURE Boot*;   (* when the window is there: the files are known *)
    VAR s: ARRAY LR OF CHAR;
  BEGIN
    Refresh;
    s := "cube: "; AddN(s, Fs2.Count()); Add(s, " files, "); AddN(s, nt); Add(s, " things placed"); Say(s);
    Plat7.Name(s); Upper(s); Add(s, " under Toor7"); Say(s);
    LoadOrigin;
    IF oHas THEN s := "origin of the torus: from "; Add(s, oFrom) ELSE s := "origin: waiting for Toor7 on bare metal" END; Say(s);
    Say("starting fairy PIXIPOGO")
  END Boot;

BEGIN
  oHas := FALSE; oUtc := 0; oLocal := 0; oId := 0; oFrom := ""; nowSec := -1; nowMs := 0;
  nl := 0; nf := 0; cur := -1; nt := 0; FOR nl := 0 TO 342 DO kmap[nl] := -1; cmap[nl] := 0 END; nl := 0; frames := 0; tRefresh := 0; lastFiles := -1
END Kern7A.
