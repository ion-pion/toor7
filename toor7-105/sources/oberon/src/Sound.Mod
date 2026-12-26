MODULE Sound;  (* SOUND (23 Dec 2026, Toor7-95): the sound card, for the modules of the Oberon. The kernel plays samples (48000 in a second) that lie in
     memory under the picture; here they are made, half a second ahead, so the music does not stop when a command takes long.
     Whoever has something to be heard gives a Source: a procedure that adds its next samples to a block. Any number of them play together.
     Hold stops the sound where it is, softly, and goes on from the same sample; Drop forgets what was not heard yet.
     Pion & Claude, 23.12.2026 *)

  IMPORT Kern, Modules, Viewers, Oberon;

  CONST
    ROWS = 20; BLOCK* = 256; NS = 8; HN = 65536; MOST = 30000; FADE = 960; NEAR = 1600;   (* NEAR: what the kernel may already be reading *)

  TYPE Block* = ARRAY BLOCK OF INTEGER; Source* = PROCEDURE (VAR b: Block);

  VAR
    rate*: INTEGER; held*: BOOLEAN; near: BOOLEAN;   (* near: only a little ahead, for what is played by hand *)
    src: ARRAY NS OF Source; n: INTEGER;
    len, written, idle: INTEGER;                      (* the ring: how many samples; how many were put since ever; since when nothing sounds *)
    hist: ARRAY HN OF INTEGER;                        (* the last samples *)
    stash: ARRAY MOST OF INTEGER; ns, at, up: INTEGER;    (* what was cut by Hold and waits; up: samples of the way up *)
    b: Block; task: Oberon.Task;

  PROCEDURE Ahead(): INTEGER; VAR a: INTEGER; BEGIN a := written - Kern.In(21); IF (a < 0) OR (a > MOST + BLOCK) THEN a := 0 END; RETURN a END Ahead;

  PROCEDURE Queued*(): INTEGER; VAR a: INTEGER; BEGIN a := ns - at; IF len > 0 THEN a := a + Ahead() END; RETURN a END Queued;   (* samples that were made and not heard yet *)

  PROCEDURE Heard*(k: INTEGER): INTEGER;   (* the sample that was heard k samples ago (the card itself keeps about 100 ms) *)
    VAR v: INTEGER;
  BEGIN v := 0; IF len > 0 THEN v := hist[(Kern.In(21) - 4800 - k) MOD HN] END; RETURN v END Heard;

  PROCEDURE Shut; VAR i: INTEGER; BEGIN IF len > 0 THEN i := Kern.Ring(0); len := 0; Viewers.Room(0) END END Shut;

  PROCEDURE Open(): BOOLEAN;
    VAR i: INTEGER;
  BEGIN
    IF len = 0 THEN len := Kern.Ring(ROWS);
      IF len > 0 THEN rate := Kern.In(23); IF rate < 8000 THEN rate := 48000 END; written := Kern.In(21); FOR i := 0 TO HN - 1 DO hist[i] := 0 END; Viewers.Room(ROWS); Viewers.Show END
    END; idle := 0
    RETURN len > 0
  END Open;

  PROCEDURE Make;   (* one more block *)
    VAR i, v, k: INTEGER;
  BEGIN
    IF at < ns THEN i := 0; WHILE i < BLOCK DO IF at < ns THEN b[i] := stash[at]; INC(at) ELSE b[i] := 0 END; INC(i) END
    ELSE FOR i := 0 TO BLOCK - 1 DO b[i] := 0 END; k := 0; WHILE k < n DO src[k](b); INC(k) END
    END;
    FOR i := 0 TO BLOCK - 1 DO v := b[i]; IF v > 32000 THEN v := 32000 ELSIF v < -32000 THEN v := -32000 END;
      IF up < FADE THEN v := v * up DIV FADE; INC(up) END;
      hist[written MOD HN] := v; Kern.Put(written MOD len, v); INC(written)
    END; Kern.Put(len + 1, written)
  END Make;

  PROCEDURE Work;   (* the task *)
    VAR t, most: INTEGER;
  BEGIN
    IF len > 0 THEN
      IF Kern.In(21) - written > 0 THEN written := Kern.In(21) END;
      IF held OR (n = 0) & (at >= ns) THEN
        IF Ahead() = 0 THEN IF idle = 0 THEN idle := Kern.Time() ELSIF Kern.Time() - idle > 700 THEN Shut END END
      ELSE idle := 0; most := len - 8; IF most > MOST THEN most := MOST END; IF near THEN most := 4000 END; t := Kern.Time();
        WHILE (Ahead() + BLOCK <= most) & (Kern.Time() - t < 25) DO Make END
      END
    END
  END Work;

  PROCEDURE Cut;   (* what is made and not heard: into the stash; the sound goes down softly now *)
    VAR a, i, v: INTEGER;
  BEGIN
    IF len > 0 THEN a := Kern.In(21) + NEAR;
      IF (at >= ns) & (written - a > FADE) THEN ns := written - a; at := 0;
        FOR i := 0 TO ns - 1 DO stash[i] := hist[(a + i) MOD HN] END;
        FOR i := 0 TO FADE - 1 DO v := stash[i] * (FADE - i) DIV FADE; hist[(a + i) MOD HN] := v; Kern.Put((a + i) MOD len, v) END;
        written := a + FADE; Kern.Put(len + 1, written); up := 0
      END
    END
  END Cut;

  PROCEDURE Hold*(on: BOOLEAN);
  BEGIN IF on & ~held THEN Cut; held := TRUE ELSIF ~on & held THEN held := ~Open() END
  END Hold;

  PROCEDURE Drop*; BEGIN Cut; ns := 0; at := 0; held := FALSE END Drop;

  PROCEDURE Near*(on: BOOLEAN); BEGIN near := on END Near;

  PROCEDURE Has*(s: Source): BOOLEAN; VAR i: INTEGER; BEGIN i := 0; WHILE (i < n) & (src[i] # s) DO INC(i) END; RETURN i < n END Has;

  PROCEDURE Add*(s: Source): BOOLEAN;   (* FALSE = there is no sound card, or too many play *)
    VAR ok: BOOLEAN;
  BEGIN ok := Open(); IF ok & ~Has(s) THEN IF n < NS THEN src[n] := s; INC(n) ELSE ok := FALSE END END
    RETURN ok
  END Add;

  PROCEDURE Remove*(s: Source);
    VAR i, k: INTEGER;
  BEGIN k := 0; FOR i := 0 TO n - 1 DO IF src[i] # s THEN src[k] := src[i]; INC(k) END END; n := k
  END Remove;

  PROCEDURE Init;
  BEGIN n := 0; len := 0; written := 0; ns := 0; at := 0; up := FADE; idle := 0; held := FALSE; near := FALSE; rate := 48000; task := Oberon.NewTask(Work, 8); Oberon.Install(task); Modules.AtEnd(Shut)
  END Init;

BEGIN Init
END Sound.
