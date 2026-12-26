MODULE Movie2;  (* MOVIE 2 (26 Dec 2026, Toor7-103; MOVIE 1: 25 Dec, Toor7-100): the player of films of Nora and Juno, on Toor7 itself: MP4, M4V, MOV and M4A with H.264 pictures (Avc2) and
     AAC or MP3 sound (Aac1, Mp31), from the net or from the stick (Reel1, Box1). Pion: "We have to do a videoplayer for nora".
       Open(address or file); Work in every frame; Show(x, y, w, h): the picture of this moment, in this frame of OllGL6; Play, Pause, Seek; Close.
     The sound is the clock: what the card has played says which picture is seen; a film without sound goes by the clock of the machine.
     Pion, 26 Dec: "la playerul video sacadeaza tare si imaginea nu e incadrata corect". So now:
       a picture is drawn once, when its time comes (Due), and not again in every frame; with nothing over it, it goes straight into what the kernel shows
       (Direct), without two copies on the way. It comes on time also while a long picture is being read: the reader asks after every row of squares (Breath);
       the second processor of the computer makes the points (Avc2.Worker) and half of the drawing (Lines), the first one reads the film;
       many pictures wait ready, as many as fit in the store of Avc2; when the machine still cannot keep up, first the pictures no other needs are left out,
       then the softening of the edges, then it goes on from the next picture that stands alone;
       a film made with the phone upright stands upright (Turned); fill: the film covers the whole screen, and what is outside is cut.
     Pion & Claude, 25.12.2026 / 26.12.2026 *)

  IMPORT Clock, Mesh8, Synth9, Mp31, OllGL6, Gl1, Avc2, Aac1, Reel1, Box1;

  CONST
    AQ = 262144;          (* sound waiting, in samples of the card *)
    LG = 65536;
    MAXW = 2048;
    RYN = 3200000;        (* a turned picture *)
    (* job *) ROW = 0; ROWS = 16; READY = 32; WHAT = 48;
    Nothing* = 0; Opening* = 1; Plays* = 2; Paused* = 3; Ended* = 4; Failed* = 5;

  VAR
    state*: INTEGER; why*: ARRAY 160 OF CHAR; note*: ARRAY 100 OF CHAR;   (* note: what of the film cannot be played (its picture, its sound) *)
    lacks*: BOOLEAN;                                  (* it waits for the net *)
    waiting*: BOOLEAN;                                (* for the net, or for the pictures after a jump *)
    volume*: INTEGER;
    vi, ai: INTEGER;                                  (* the next picture and piece of sound *)
    hasV, hasA, based: BOOLEAN;
    qs, qt: ARRAY 24 OF INTEGER; nq: INTEGER;         (* pictures decoded and not yet shown: place, time *)
    shown: INTEGER; tShown: INTEGER;                  (* the one on the screen, -1 *)
    from: INTEGER;                                    (* after a jump: nothing before this time is shown or heard *)
    (* the sound *)
    aq: ARRAY AQ OF INTEGER; ar, aw: INTEGER;         (* read and written (they only grow) *)
    log: ARRAY LG OF INTEGER;                         (* for each sample given to the card: how many of the film's had gone *)
    gone, base: INTEGER; loud, live: BOOLEAN;         (* the film's samples given; the time of its first one *)
    ph, step, y0, y1, y2, y3: REAL; SR: INTEGER;
    mb: ARRAY 65536 OF CHAR; mn, ma: INTEGER; buf: ARRAY 4194304 OF CHAR;   (* the bytes of an MP3; one sample of the film *)
    tMs, tHeld: INTEGER;                              (* the clock of the machine: the film's time tHeld was at tMs *)
    told, late, dropped*, made*: INTEGER; cMs, cN: INTEGER;   (* cMs milliseconds were needed for the last cN pictures *)
    seen, tSeen, rate*, want*: INTEGER;               (* pictures shown since tSeen; in the last second; how many the film has in a second *)
    fresh*: BOOLEAN;                                  (* there is a new picture, not drawn yet *)
    tFed: INTEGER; inside: BOOLEAN; again: PROCEDURE; hasAgain: BOOLEAN;   (* Breath *)
    fell*, two*, alone: BOOLEAN;                          (* the second processor works for us; there is none *)
    fill*: BOOLEAN;                                   (* cover the whole screen *)
    (* the picture on the screen: what both processors have to know *)
    job*: ARRAY 64 OF INTEGER;                        (* ROW: the next line to do, ROWS: how many, READY: how many are done; WHAT: 0 lines of the screen, 1 turning *)
    pend: BOOLEAN; pN, pa, pb, pc, pd: INTEGER; finish: PROCEDURE;   (* the worker draws a picture alone: its lines, its place on the glass; Finish *)
    T0, T1: ARRAY 8320 OF INTEGER;                    (* what Mesh8.Tint needs, for a width on the screen, a part of the film, its kind of colours; each processor has its own *)
    tw, tsw, tm: INTEGER; tBack: BOOLEAN;
    dW, dx, dy, dw, dh: INTEGER;                      (* the canvas has lines of dW points; the place of the film there *)
    sx, sy, sw, sh: INTEGER;                          (* the part of the picture that is shown *)
    sBase, sSt, sH: INTEGER; sTurned, sBack: BOOLEAN;   (* where the picture begins, its line, its height; it is in RY; upside down *)
    RY*: ARRAY RYN + 64 OF CHAR; ryPic: INTEGER;      (* the picture turned, for films made with the phone upright; which one it is *)

  PROCEDURE Copy(s: ARRAY OF CHAR; VAR t: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (i < LEN(t) - 1) & (s[i] # 0X) DO t[i] := s[i]; INC(i) END; t[i] := 0X
  END Copy;

  PROCEDURE Fail(s: ARRAY OF CHAR); BEGIN state := Failed; Copy(s, why); loud := FALSE END Fail;

  PROCEDURE Pair(a, b: INTEGER): INTEGER; BEGIN RETURN LSL(b, 16) + a MOD 65536 END Pair;   (* two words *)

  PROCEDURE Min(a, b: INTEGER): INTEGER; BEGIN IF b < a THEN a := b END RETURN a END Min;

  (* ---------- the sound ---------- *)

  PROCEDURE Sample*(): INTEGER;   (* for Synth9.Extra: the next sample *)
    VAR v: INTEGER;
  BEGIN
    v := 0; IF loud & (ar < aw) THEN v := aq[ar MOD AQ] * volume DIV 100; INC(ar); INC(gone) END;
    log[Synth9.At() MOD LG] := gone
    RETURN v
  END Sample;

  PROCEDURE PutS(v: REAL);   (* a sample at the film's rate, into the queue at the card's rate (a smooth curve through four) *)
    VAR a, c1, c2, c3, r: REAL;
  BEGIN
    y0 := y1; y1 := y2; y2 := y3; y3 := v;
    WHILE ph < 1.0 DO
      a := ph; c1 := (y2 - y0) * 0.5; c2 := y0 - 2.5 * y1 + 2.0 * y2 - 0.5 * y3; c3 := (y3 - y0) * 0.5 + (y1 - y2) * 1.5; r := ((c3 * a + c2) * a + c1) * a + y1;
      IF r > 32000.0 THEN r := 32000.0 ELSIF r < -32000.0 THEN r := -32000.0 END;
      IF aw - ar < AQ THEN aq[aw MOD AQ] := FLOOR(r); INC(aw) END; ph := ph + step
    END;
    ph := ph - 1.0
  END PutS;

  PROCEDURE Hear(): BOOLEAN;   (* the next piece of sound into the queue; FALSE: it is not here yet, or there is no more *)
    VAR k, s, i, c, n: INTEGER; ok: BOOLEAN; v: REAL;
  BEGIN
    IF (ai >= Box1.n[1]) & ~Box1.all THEN Box1.More END;
    ok := ai < Box1.n[1];
    IF ok THEN
      k := Box1.NS + ai; s := Box1.siz[k]; ok := Reel1.Need(Box1.off[k], s);
      IF ok THEN
        IF s > LEN(buf) THEN s := LEN(buf) END; Reel1.Copy(Box1.off[k], s, buf, 0); INC(ai);
        IF Box1.codec[1] = Box1.Aac THEN
          IF Aac1.Frame(buf, 0, s) THEN
            step := FLT(Aac1.rate) / FLT(SR); c := Aac1.chans;
            FOR i := 0 TO 1023 DO
              v := Aac1.out[i];
              IF c = 2 THEN v := (v + Aac1.out[1024 + i]) * 0.5
              ELSIF c > 2 THEN v := (v + Aac1.out[1024 + i] + Aac1.out[2048 + i]) * 0.4; IF c > 4 THEN v := v + (Aac1.out[3072 + i] + Aac1.out[4096 + i]) * 0.2 END END;
              PutS(v)
            END
          ELSE FOR i := 0 TO 1023 DO PutS(0.0) END
          END
        ELSE
          IF ma > 32768 THEN FOR i := ma TO mn - 1 DO mb[i - ma] := mb[i] END; mn := mn - ma; ma := 0 END;
          IF (mn + s > LEN(mb)) OR (s > 8000) THEN mn := 0; ma := 0 END; IF s <= 8000 THEN FOR i := 0 TO s - 1 DO mb[mn + i] := buf[i] END; mn := mn + s END;
          n := Mp31.Frame(mb, mn, ma);
          WHILE n >= 0 DO step := FLT(Mp31.rate) / FLT(SR); FOR i := 0 TO n - 1 DO PutS(FLT(Mp31.left[i] + Mp31.right[i]) * 0.5) END; n := Mp31.Frame(mb, mn, ma) END
        END
      END
    END
    RETURN ok
  END Hear;

  (* ---------- the time ---------- *)

  PROCEDURE ByEar(): BOOLEAN;   (* is there still sound to go by? *)
  BEGIN RETURN hasA & live & ((ai < Box1.n[1]) OR ~Box1.all OR (ar < aw))
  END ByEar;

  PROCEDURE Heard(): INTEGER;   (* how many of the film's samples the card has really played *)
    VAR p, a: INTEGER;
  BEGIN p := Synth9.Played(); a := Synth9.At(); IF (a - p > LG - 2) OR (a - p < 1) THEN p := gone ELSE p := log[p MOD LG] END; IF p > gone THEN p := gone END
    RETURN p
  END Heard;

  PROCEDURE Now(): INTEGER;   (* where we are in the film, in tenths of a millisecond *)
    VAR t: INTEGER;
  BEGIN
    IF ByEar() THEN t := base + FLOOR(FLT(Heard()) / FLT(SR) * 10000.0); IF loud THEN tHeld := t; tMs := Clock.Ms() END
    ELSIF loud THEN t := tHeld + (Clock.Ms() - tMs) * 10
    ELSE t := tHeld
    END
    RETURN t
  END Now;

  PROCEDURE Run(on: BOOLEAN);   (* the time goes, or stands *)
    VAR t: INTEGER;
  BEGIN IF on # loud THEN t := Now(); tHeld := t; tMs := Clock.Ms(); loud := on END
  END Run;

  (* ---------- the pictures ---------- *)

  PROCEDURE Clear;   (* nothing waits any more *)
    VAR i: INTEGER;
  BEGIN FOR i := 0 TO nq - 1 DO IF qs[i] # shown THEN Avc2.Drop(qs[i]) END END; nq := 0
  END Clear;

  PROCEDURE Time(i: INTEGER): INTEGER; BEGIN RETURN Box1.dts[i] + Box1.cto[i] END Time;   (* when picture i is seen *)

  PROCEDURE See(): INTEGER;   (* reads the next picture: 0 done, 1 it is not here yet, 2 there is no more, 3 no room *)
    VAR s, f, r, t: INTEGER;
  BEGIN
    IF (vi >= Box1.n[0]) & ~Box1.all THEN Box1.More END;
    IF vi >= Box1.n[0] THEN IF Box1.all THEN r := 2 ELSE r := 1 END
    ELSIF (nq >= 20) OR ~Avc2.Room() THEN r := 3
    ELSIF ~Reel1.Need(Box1.off[vi], Box1.siz[vi]) THEN r := 1
    ELSE
      r := 0; s := Min(Box1.siz[vi], LEN(buf)); Reel1.Copy(Box1.off[vi], s, buf, 0);
      t := Clock.Ms(); f := Avc2.Decode(buf, 0, s); INC(made); cMs := cMs + Clock.Ms() - t; INC(cN); IF cN >= 200 THEN cMs := cMs DIV 2; cN := cN DIV 2 END;
      IF f >= 0 THEN
        IF Time(vi) + 200 >= from THEN Avc2.Hold(f); IF f = shown THEN shown := -1 END; qs[nq] := f; qt[nq] := Time(vi); INC(nq) END
      ELSIF f = -1 THEN
        IF Avc2.why = 1 THEN hasV := FALSE; Copy("THE PICTURE OF THIS FILM IS INTERLACED: NOT YET", note) ELSIF Avc2.why = 3 THEN hasV := FALSE; Copy("THE PICTURE OF THIS FILM IS TOO BIG", note)
        ELSIF Avc2.why # 0 THEN hasV := FALSE; Copy("THIS KIND OF H.264 PICTURE IS NOT KNOWN YET", note) END
      ELSE INC(dropped)
      END;
      INC(vi)
    END
    RETURN r
  END See;

  PROCEDURE Next(t: INTEGER): INTEGER;   (* which of those that wait is the picture for the time t: the last one that is due and done; -1: the one on the screen stays *)
    VAR i, k: INTEGER;
  BEGIN
    k := -1; FOR i := 0 TO nq - 1 DO IF (qt[i] <= t) & ((k < 0) OR (qt[i] > qt[k])) & Avc2.Ready(qs[i]) THEN k := i END END;
    IF (k < 0) & (shown < 0) & (nq > 0) THEN k := 0; FOR i := 1 TO nq - 1 DO IF qt[i] < qt[k] THEN k := i END END; IF ~Avc2.Ready(qs[k]) THEN k := -1 END END   (* the first one of all *)
    RETURN k
  END Next;

  PROCEDURE Choose(t: INTEGER): BOOLEAN;   (* the picture for the time t goes on the screen; the older ones go; FALSE: nothing new *)
    VAR i, k, j: INTEGER;
  BEGIN
    k := Next(t);
    IF k >= 0 THEN
      IF (shown >= 0) & (shown # qs[k]) THEN Avc2.Drop(shown) END;
      shown := qs[k]; tShown := qt[k]; j := 0; INC(seen); ryPic := -1;
      FOR i := 0 TO nq - 1 DO IF qt[i] > tShown THEN qs[j] := qs[i]; qt[j] := qt[i]; INC(j) ELSIF qs[i] # shown THEN Avc2.Drop(qs[i]) END END; nq := j
    END
    RETURN k >= 0
  END Choose;

  PROCEDURE ReadyOnes(): INTEGER;
    VAR i, n: INTEGER;
  BEGIN n := 0; FOR i := 0 TO nq - 1 DO IF Avc2.Ready(qs[i]) THEN INC(n) END END
    RETURN n
  END ReadyOnes;

  PROCEDURE Glance;   (* what the worker draws alone: is it done? then on the glass with it *)
  BEGIN IF pend THEN IF Mesh8.Look(job, READY) >= pN THEN pend := FALSE; Mesh8.Tell(job, ROW, 1000000); Mesh8.Now(pa, pb, pc, pd, 1) END END END Glance;

  PROCEDURE Breath;   (* the reader calls it after every row of squares: the sound goes on, and a picture whose time has come goes on the screen *)
    VAR ms: INTEGER;
  BEGIN
    IF ~inside & (state = Plays) THEN
      ms := Clock.Ms(); IF ms - tFed >= 10 THEN tFed := ms; Synth9.Sound; Mesh8.Ring END;
      Glance;
      IF ~waiting & hasAgain THEN IF Next(Now()) >= 0 THEN IF pend THEN finish END; inside := TRUE; IF Choose(Now()) THEN fresh := TRUE; again END; inside := FALSE END END
    END
  END Breath;

  PROCEDURE SetAgain*(p: PROCEDURE); BEGIN again := p; hasAgain := TRUE END SetAgain;   (* Film2: draws the film, called from inside Work *)

  (* ---------- the second processor ---------- *)

  PROCEDURE Hands(on: BOOLEAN);   (* it comes to work, or goes home *)
    VAR t, s: INTEGER;
  BEGIN
    IF pend THEN finish END;
    IF on THEN
      IF ~two & ~alone THEN Avc2.SetTwo(TRUE); IF Mesh8.TwinGo(Avc2.Worker) = 1 THEN two := TRUE ELSE Avc2.SetTwo(FALSE); alone := TRUE END END
    ELSIF two THEN
      Avc2.Quit; t := Clock.Ms(); s := Mesh8.TwinState(); WHILE (s = 2) & (Clock.Ms() - t < 200) DO s := Mesh8.TwinState() END;
      IF s = 2 THEN s := Mesh8.TwinStop() END; two := FALSE; Avc2.SetTwo(FALSE)
    END
  END Hands;

  PROCEDURE Watch;   (* did it fall? then the first one goes on alone *)
  BEGIN
    IF two THEN IF Mesh8.TwinState() # 2 THEN fell := TRUE; two := FALSE; alone := TRUE; Avc2.SetTwo(FALSE) END END;
    IF two & (state # Plays) & (Avc2.Behind() = 0) THEN Hands(FALSE) ELSIF ~two & hasV & (state = Plays) THEN Hands(TRUE) END
  END Watch;

  (* ---------- the orders ---------- *)

  PROCEDURE Close*;
  BEGIN
    IF pend THEN finish END; loud := FALSE; IF state # Nothing THEN Reel1.Close; Synth9.Ahead(50) END; state := Nothing; Hands(FALSE); alone := FALSE; Clear; shown := -1; ryPic := -1; rate := 0; want := 0; seen := 0; Avc2.SetFast(FALSE); Avc2.SetSoft(TRUE); hasV := FALSE; hasA := FALSE; based := FALSE; waiting := FALSE; why[0] := 0X; note[0] := 0X;
    vi := 0; ai := 0; ar := 0; aw := 0; gone := 0; base := 0; tHeld := 0; from := 0; dropped := 0; made := 0; cMs := 0; cN := 0; late := 0; mn := 0; ma := 0; Avc2.Forget
  END Close;

  PROCEDURE Told*(sec: INTEGER); BEGIN IF (sec > 0) & (sec < 200000) THEN told := sec * 10000 END END Told;   (* before Open: how long the film is, if it is known (PeerTube says it) *)

  PROCEDURE Open*(name: ARRAY OF CHAR);
  BEGIN
    Close; Box1.Begin; Box1.Tell(told); told := 0; Reel1.Open(name); state := Opening; waiting := TRUE; SR := Synth9.Rate(); IF SR < 8000 THEN SR := 44100 END; Synth9.Extra(Sample); Synth9.Ahead(250); tSeen := Clock.Ms(); Avc2.SetTick(Breath)
  END Open;

  PROCEDURE Pos*(): INTEGER;   (* thousandths of a second *)
    VAR t: INTEGER;
  BEGIN t := Now(); IF t < 0 THEN t := 0 END; IF waiting & (t < from) THEN t := from END; IF (Box1.dur > 0) & (t > Box1.dur) THEN t := Box1.dur END
    RETURN t DIV 10
  END Pos;

  PROCEDURE Dur*(): INTEGER; BEGIN RETURN Box1.dur DIV 10 END Dur;

  PROCEDURE Seek*(ms: INTEGER);
    VAR t, i, k, k2, now: INTEGER; fresh: BOOLEAN;
  BEGIN
    IF (state = Plays) OR (state = Paused) OR (state = Ended) THEN
      IF ms > Box1.dur DIV 10 - 500 THEN ms := Box1.dur DIV 10 - 500 END; IF ms < 0 THEN ms := 0 END; t := ms * 10; now := Now(); IF waiting THEN now := from END;
      IF state = Ended THEN state := Plays END;
      IF pend THEN finish END; Run(FALSE); Clear; Avc2.Forget; IF shown >= 0 THEN Avc2.Hold(shown) END; Avc2.SetSoft(TRUE); fresh := FALSE;
      IF Box1.frag & ((Box1.n[0] = 0) OR (t < Box1.dts[0]) OR (t > Box1.dts[Box1.n[0] - 1])) THEN fresh := Box1.Jump(t) END;
      vi := 0; ai := 0;
      IF ~fresh THEN
        k := 0; FOR i := 0 TO Box1.n[0] - 1 DO IF Box1.key[i] & (Time(i) <= t + 200) THEN k := i END END; vi := k;
        i := k; WHILE (i < Box1.n[0]) & (Box1.dts[i] < t) DO INC(i) END;
        IF hasV & (cN > 20) & ((i - k) * (cMs DIV 2) DIV cN > 2500) THEN   (* too long to get there from the picture before that stands alone: to the nearest of these, on the right side *)
          k2 := k + 1; WHILE (k2 < Box1.n[0]) & ~Box1.key[k2] DO INC(k2) END;
          IF (t < now) OR (Time(k) > now + 5000) THEN i := k ELSE i := -1 END;
          IF (k2 < Box1.n[0]) & ((t >= now) OR (Time(k2) < now - 5000)) & (Time(k2) - t < 150000) & ((i < 0) OR (Time(k2) - t < t - Time(k))) THEN i := k2 END;
          IF i >= 0 THEN vi := i; t := Time(i); IF t < 0 THEN t := 0 END END
        END;
        k := 0; WHILE (k + 1 < Box1.n[1]) & (Box1.dts[Box1.NS + k + 1] <= t) DO INC(k) END; ai := k
      END;
      from := t; tHeld := t; based := FALSE; base := t; ar := 0; aw := 0; gone := 0; FOR i := 0 TO LG - 1 DO log[i] := 0 END; Aac1.Forget; Mp31.Reset; mn := 0; ma := 0; ph := 0.0; waiting := TRUE; late := 0;
      IF hasV & (vi < Box1.n[0]) THEN Reel1.Hint(Box1.off[vi]) END; Reel1.Fresh
    END
  END Seek;

  PROCEDURE Play*; BEGIN IF state = Paused THEN state := Plays; waiting := TRUE ELSIF state = Ended THEN Seek(0) END END Play;
  PROCEDURE Pause*; BEGIN IF state = Plays THEN Run(FALSE); state := Paused END END Pause;

  PROCEDURE AddNote(s: ARRAY OF CHAR);
    VAR i, j: INTEGER;
  BEGIN i := 0; WHILE note[i] # 0X DO INC(i) END; j := 0; WHILE (j < LEN(s)) & (s[j] # 0X) & (i < LEN(note) - 1) DO note[i] := s[j]; INC(i); INC(j) END; note[i] := 0X
  END AddNote;

  PROCEDURE Known;   (* the list of the film is here: what can be played? *)
    VAR ok: BOOLEAN;
  BEGIN
    IF Box1.codec[0] = Box1.Avc THEN
      ok := Avc2.Config(Box1.cfg, Box1.cfgAt[0], Box1.cfgN[0]); hasV := ok;
      IF ~ok THEN
        IF Avc2.why = 1 THEN Copy("THE PICTURE OF THIS FILM IS INTERLACED: NOT YET", note) ELSIF Avc2.why = 3 THEN Copy("THE PICTURE OF THIS FILM IS TOO BIG", note) ELSE Copy("THIS KIND OF H.264 PICTURE IS NOT KNOWN YET", note) END
      END
    ELSIF Box1.codec[0] # Box1.None THEN note := "THE PICTURE IS OF A KIND NOT KNOWN YET: "; AddNote(Box1.name[0])
    END;
    IF Box1.codec[1] = Box1.Aac THEN
      hasA := Aac1.Config(Box1.cfg, Box1.cfgAt[1], Box1.cfgN[1])
    ELSIF Box1.codec[1] = Box1.Mp3 THEN hasA := TRUE; Mp31.Reset
    END;
    IF ~hasA & (Box1.codec[1] # Box1.None) & (note[0] = 0X) THEN note := "THE SOUND IS OF A KIND NOT KNOWN YET: "; AddNote(Box1.name[1]) END;
    IF ~hasV & ~hasA THEN IF note[0] = 0X THEN Copy("THERE IS NOTHING TO PLAY IN IT", note) END; Fail(note)
    ELSE state := Plays; from := 0; based := FALSE; base := 0; tHeld := 0; ph := 0.0; y1 := 0.0; y2 := 0.0; y3 := 0.0; waiting := TRUE
    END
  END Known;

  PROCEDURE Skip(t: INTEGER);   (* too late: on to the last picture before t that stands alone *)
    VAR i, k: INTEGER;
  BEGIN k := -1; i := vi; WHILE (i < Box1.n[0]) & (Box1.dts[i] <= t) DO IF Box1.key[i] & (Time(i) <= t) THEN k := i END; INC(i) END;
    IF k > vi THEN dropped := dropped + k - vi; vi := k END
  END Skip;

  PROCEDURE Hurry(t: INTEGER);   (* before a picture is read: is there time for all of it? *)
    VAR i, k, w: INTEGER;
  BEGIN
    late := t - Time(vi); w := late;   (* the reader; then the worker: the oldest picture that waits for it *)
    k := -1; FOR i := 0 TO nq - 1 DO IF ((k < 0) OR (qt[i] < qt[k])) & ~Avc2.Ready(qs[i]) THEN k := i END END; IF (k >= 0) & (t - qt[k] > w) THEN w := t - qt[k] END;
    IF w > 600 THEN Avc2.SetFast(TRUE) ELSIF w < 100 THEN Avc2.SetFast(FALSE) END;
    IF (w > 1500) & (~two OR (w > late)) THEN Avc2.SetSoft(FALSE) ELSIF w < -1500 THEN Avc2.SetSoft(TRUE) END;
    IF late > 3000 THEN   (* a third of a second: to the next picture that stands alone, if it comes soon; else only when it is really too late *)
      k := vi + 1; WHILE (k < Box1.n[0]) & ~Box1.key[k] & (Box1.dts[k] < t + 12000) DO INC(k) END;
      IF (k < Box1.n[0]) & Box1.key[k] & (Time(k) < t + 12000) THEN dropped := dropped + k - vi; vi := k ELSIF late > 15000 THEN Skip(t) END;
      IF t - Time(vi) > 30000 THEN Run(FALSE); from := t; waiting := TRUE END   (* the time waits for the pictures *)
    END
  END Hurry;

  PROCEDURE Work*;   (* in every frame *)
    VAR t, r, t0, k, need, most, deep: INTEGER; go: BOOLEAN;
  BEGIN lacks := state = Opening; most := 40; IF waiting THEN most := 45 END;
    IF Clock.Ms() - tSeen >= 1000 THEN
      rate := (seen * 1000 + 500) DIV (Clock.Ms() - tSeen); seen := 0; tSeen := Clock.Ms();
      IF (want = 0) & hasV & (Box1.n[0] > 30) THEN t := Box1.dts[30] - Box1.dts[0]; IF t > 0 THEN want := (300000 + t DIV 2) DIV t END END
    END;
    live := Synth9.Live(); Watch; Reel1.Lazy(~waiting & (state = Plays) & hasV & (ReadyOnes() < 4)); Reel1.Work;
    IF state = Opening THEN
      Box1.Step; IF Box1.state = Box1.Failed THEN Fail(Box1.why) ELSIF Box1.state = Box1.Ready THEN Known END
    END;
    IF (Reel1.state # 0) & ((state = Opening) OR waiting) & (state # Failed) THEN Fail(Reel1.why) END;
    IF (state = Plays) OR (state = Paused) THEN
      t0 := Clock.Ms(); t := Now();
      (* the sound: most of a second ahead *)
      IF hasA THEN
        IF ~based THEN   (* where the sound begins: one piece before the moment wanted *)
          IF (ai + 2 >= Box1.n[1]) & ~Box1.all THEN Box1.More END;
          WHILE (ai + 2 < Box1.n[1]) & (Box1.dts[Box1.NS + ai + 2] <= from) DO INC(ai) END
        END;
        IF ~based & (ai < Box1.n[1]) & ((ai + 2 < Box1.n[1]) OR Box1.all) THEN
          based := TRUE; base := Box1.dts[Box1.NS + ai];
          IF base > from + 100 THEN   (* the sound begins later than the pictures: silence until then *)
            k := FLOOR(FLT(base - from) / 10000.0 * FLT(SR)); IF k > AQ DIV 2 THEN k := AQ DIV 2 END; WHILE k > 0 DO aq[aw MOD AQ] := 0; INC(aw); DEC(k) END; base := from
          END
        END;
        IF ~based & ~Box1.all THEN lacks := TRUE END;
        k := 0; WHILE based & (aw - ar < SR * 9 DIV 10) & (k < 24) DO IF Hear() THEN INC(k) ELSE k := 99; IF ai < Box1.n[1] THEN lacks := TRUE END END END
      END;
      (* the pictures: many ahead *)
      IF hasV THEN
        go := TRUE; r := 0; IF waiting & (nq = 0) & (from > 0) & (vi = 0) THEN Skip(from) END;
        IF waiting THEN deep := 6 ELSIF state = Paused THEN deep := 4 ELSE deep := 16 END;
        WHILE go DO
          go := nq < deep;
          IF go & ~waiting & (state = Plays) & (vi < Box1.n[0]) THEN Hurry(t)
          ELSIF go THEN Avc2.SetFast(waiting & (vi < Box1.n[0]) & (Time(vi) + 400 < from))   (* on the way to where the hand jumped: only what is needed *)
          END;
          IF go THEN r := See(); IF r # 0 THEN go := FALSE END; IF r = 1 THEN lacks := TRUE END; IF Clock.Ms() - t0 > most THEN go := FALSE END; Reel1.Work; Breath; IF ~waiting THEN t := Now() END END
        END
      END;
      (* can the time go? *)
      IF state = Plays THEN
        IF waiting THEN
          go := TRUE;
          IF hasV & (ReadyOnes() < 4) & (r # 3) & ~((vi >= Box1.n[0]) & Box1.all) THEN go := FALSE END;
          IF hasV & (nq > 0) & (ReadyOnes() = 0) THEN go := FALSE END;
          IF hasA & live & (aw - ar < SR DIV 5) & ~((ai >= Box1.n[1]) & Box1.all) THEN go := FALSE END;
          IF go & (Reel1.kind = Reel1.Net) & hasV & (vi < Box1.n[0]) THEN   (* from the net: three seconds here before it begins *)
            k := vi; WHILE (k + 1 < Box1.n[0]) & (Box1.dts[k] < tHeld + 30000) DO INC(k) END;
            need := Box1.off[k] + Box1.siz[k] - Box1.off[vi]; IF need > 12000000 THEN need := 12000000 END;
            IF (need > 0) & (Reel1.Here(Box1.off[vi]) < need) & ((Reel1.size < 0) OR (Box1.off[vi] + Reel1.Here(Box1.off[vi]) < Reel1.size)) THEN go := FALSE; lacks := TRUE END
          END;
          IF go THEN
            waiting := FALSE;
            IF hasA & based & (base < from) THEN   (* the sound begins a little before the jump: leave that out *)
              k := FLOOR(FLT(from - base) / 10000.0 * FLT(SR)); IF k > aw - ar THEN k := aw - ar END; ar := ar + k; base := base + FLOOR(FLT(k) / FLT(SR) * 10000.0)
            END;
            Run(TRUE)
          END
        ELSE
          IF hasA & live & (aw - ar < 64) & ~((ai >= Box1.n[1]) & Box1.all) THEN Run(FALSE); waiting := TRUE   (* the sound did not come in time *)
          ELSIF hasV & (nq = 0) & (vi < Box1.n[0]) & (r = 1) & (Box1.dts[vi] < t) THEN Run(FALSE); waiting := TRUE END;
          IF (~hasV OR (vi >= Box1.n[0]) & Box1.all & (nq = 0)) & (~hasA OR (ai >= Box1.n[1]) & Box1.all & (ar >= aw)) & (t >= Box1.dur - 2000) THEN Run(FALSE); tHeld := Box1.dur; state := Ended END
        END
      END;
      IF pend THEN finish END;
      IF hasV THEN IF waiting THEN go := Choose(from) ELSE go := Choose(Now()) END; fresh := fresh OR go END;
      (* what the net brings next *)
      k := -1; IF hasV & (vi < Box1.n[0]) THEN k := Box1.off[vi] END; IF hasA & (ai < Box1.n[1]) & ((k < 0) OR (Box1.off[Box1.NS + ai] < k)) THEN k := Box1.off[Box1.NS + ai] END; Reel1.Hint(k)
    END
  END Work;

  PROCEDURE Ahead*(): INTEGER;   (* how many ms of the film are here beyond this moment, about *)
    VAR k, e, h: INTEGER;
  BEGIN
    h := 0;
    IF hasV & (vi < Box1.n[0]) THEN
      e := Box1.off[vi] + Reel1.Here(Box1.off[vi]); k := vi; WHILE (k + 1 < Box1.n[0]) & (Box1.off[k + 1] + Box1.siz[k + 1] <= e) & (k - vi < 20000) DO INC(k) END; h := (Box1.dts[k] - Box1.dts[vi]) DIV 10
    END
    RETURN h
  END Ahead;

  (* ---------- on the screen ---------- *)

  PROCEDURE Columns(w: INTEGER);   (* T0, T1: how light and colours become red, green, blue (their heads), and where every column of the screen comes from (see Mesh8.Tint) *)
    VAR m, i, k, o, a, b, c, d, f, n, hw: INTEGER; x: REAL;
  BEGIN
    m := Avc2.matrix; IF (m # 1) & (m # 5) & (m # 6) & (m # 9) THEN IF Avc2.ch >= 720 THEN m := 1 ELSE m := 6 END END;
    IF m = 1 THEN a := 14686; b := 1747; c := 4366; d := 17305 ELSIF m = 9 THEN a := 13753; b := 1535; c := 5329; d := 17548 ELSE a := 13074; b := 3209; c := 6660; d := 16526 END;   (* in 8192ths *)
    k := 19077; o := 16; IF Avc2.full = 1 THEN k := 16384; o := 0; a := a * 224 DIV 255; b := b * 224 DIV 255; c := c * 224 DIV 255; d := d * 224 DIV 255 END;
    FOR i := 0 TO 3 DO
      T0[i] := o * 65537; T0[4 + i] := k * 65537; T0[8 + i] := a * 65537; T0[12 + i] := Pair(-b, -b); T0[16 + i] := Pair(-c, -c); T0[20 + i] := d * 65537
    END;
    hw := (sw + 1) DIV 2; n := (w + 7) DIV 8 * 8;
    FOR i := 0 TO n - 1 DO
      x := FLT(i) + 0.5; IF sBack THEN x := FLT(w) - x END;
      a := FLOOR(x * FLT(sw) / FLT(w) * 128.0) - 64; IF a < 0 THEN a := 0 END; IF a > (sw - 1) * 128 THEN a := (sw - 1) * 128 END;
      k := a DIV 128; f := a MOD 128; IF k > sw - 2 THEN k := sw - 2; f := 128 END; T0[2168 + i] := k * 2; T0[4216 + i] := Pair(128 - f, f);
      IF ~ODD(i) THEN   (* the colours: for two points at once; they sit on the even points of the light *)
        x := FLT(i + 1); IF sBack THEN x := FLT(w) - x END;
        a := FLOOR(x * FLT(sw) / FLT(w) * 64.0) - 32; IF a < 0 THEN a := 0 END; IF a > (hw - 1) * 128 THEN a := (hw - 1) * 128 END;
        k := a DIV 128; f := a MOD 128; IF k > hw - 2 THEN k := hw - 2; f := 128 END; IF k < 0 THEN k := 0; f := 0 END; T0[6264 + i DIV 2] := k * 2; T0[7288 + i DIV 2] := Pair(128 - f, f)
      END
    END;
    FOR i := 0 TO LEN(T0) - 1 DO T1[i] := T0[i] END
  END Columns;

  (* from here to Share: also on the second processor, so no calls outside of Mesh8 *)

  PROCEDURE Line(VAR T: ARRAY OF INTEGER; Y: ARRAY OF CHAR; j: INTEGER);   (* line j of the film on the screen, smooth *)
    VAR a, b, f, k, l, o, st, i: INTEGER;
  BEGIN
    i := (dy + j) * dW + dx; IF sBack THEN j := dh - 1 - j END;
    f := FLOOR((FLT(j) + 0.5) * FLT(sh) / FLT(dh) * 128.0) - 64; IF f < 0 THEN f := 0 END; IF f > (sh - 1) * 128 THEN f := (sh - 1) * 128 END;
    a := f DIV 128; b := a + 1; IF b >= sh THEN b := a END; k := sBase + sy * sSt + sx; Mesh8.Rows(T, 32, Y, k + a * sSt, k + b * sSt, f MOD 128, sw);
    l := (sh + 1) DIV 2; st := sSt DIV 2; o := sBase + sSt * sH + sy DIV 2 * st + sx DIV 2;
    f := f DIV 2 - 32; IF f < 0 THEN f := 0 END; IF f > (l - 1) * 128 THEN f := (l - 1) * 128 END; a := f DIV 128; b := a + 1; IF b >= l THEN b := a END;
    Mesh8.Rows(T, 1080, Y, o + a * st, o + b * st, f MOD 128, (sw + 1) DIV 2); o := o + st * (sH DIV 2); Mesh8.Rows(T, 1624, Y, o + a * st, o + b * st, f MOD 128, (sw + 1) DIV 2);
    Mesh8.Tint(i, T, dw)
  END Line;

  PROCEDURE Turn(j: INTEGER);   (* eight lines of the light of the picture that begins at sBase (sSt x sH), and what of the colours belongs to them (for two at a time), into RY *)
    VAR st, h, p, from, to, k: INTEGER;
  BEGIN
    st := sSt; h := sH; from := sBase; to := 0;
    FOR p := 0 TO 2 DO
      IF p = 1 THEN st := st DIV 2; h := h DIV 2; from := sBase + sSt * sH; to := sSt * sH ELSIF p = 2 THEN from := from + st * h; to := to + st * h END;
      IF (p = 0) OR ~ODD(j) THEN
        k := j; IF p > 0 THEN k := j DIV 2 END;
        IF Box1.turn = 90 THEN Mesh8.Turn8(RY, to + h - 8 - 8 * k, h, Avc2.Y, from + (8 * k + 7) * st, -st, st DIV 8, 8 * h)
        ELSE Mesh8.Turn8(RY, to + 8 * k + (st - 1) * h, -h, Avc2.Y, from + 8 * k * st, st, st DIV 8, -8 * h)
        END
      END
    END
  END Turn;

  PROCEDURE Share(first: BOOLEAN);   (* takes lines of the work and does them, until none is left; first: the first processor *)
    VAR j, k, e, n: INTEGER;
  BEGIN
    j := 0;
    WHILE Mesh8.Look(job, ROW) < Mesh8.Look(job, ROWS) DO
      j := Mesh8.Next(job, ROW, 8); n := Mesh8.Look(job, ROWS);
      IF j < n THEN
        e := j + 8; IF e > n THEN e := n END;
        FOR k := j TO e - 1 DO
          IF job[WHAT] = 1 THEN Turn(k) ELSIF sTurned THEN IF first THEN Line(T0, RY, k) ELSE Line(T1, RY, k) END ELSIF first THEN Line(T0, Avc2.Y, k) ELSE Line(T1, Avc2.Y, k) END
        END;
        j := Mesh8.Next(job, READY, e - j)
      END
    END
  END Share;

  PROCEDURE Help; BEGIN Share(FALSE) END Help;   (* the worker looks here between two squares *)

  PROCEDURE Post(what, n: INTEGER); BEGIN job[WHAT] := what; Mesh8.Tell(job, READY, 0); Mesh8.Tell(job, ROWS, n); Mesh8.Tell(job, ROW, 0) END Post;

  PROCEDURE Rest(n: INTEGER);   (* helps with the n lines, until all are done *)
    VAR k: INTEGER;
  BEGIN
    Share(TRUE); k := 0;
    WHILE Mesh8.Look(job, READY) < n DO
      Mesh8.Wink; INC(k);
      IF k MOD 262144 = 0 THEN IF Mesh8.TwinState() # 2 THEN Mesh8.Tell(job, READY, 0); Mesh8.Tell(job, ROW, 0); Share(TRUE) END END   (* it fell with some lines in its hands: all of them once more *)
    END;
    Mesh8.Tell(job, ROW, 1000000)
  END Rest;

  PROCEDURE Finish; BEGIN IF pend THEN pend := FALSE; Rest(pN); Mesh8.Now(pa, pb, pc, pd, 1) END END Finish;   (* what the worker draws alone has to be done now *)

  PROCEDURE Fit*(x, y, w, h: INTEGER; VAR fx, fy, fw, fh: INTEGER);   (* the place of the picture in a rectangle, with its own shape; and which part of it is shown *)
    VAR a, b, t: REAL; W, H, cx, cy, cw, ch, k: INTEGER; side: BOOLEAN;
  BEGIN
    fx := x; fy := y; fw := w; fh := h;
    IF hasV & (Avc2.cw > 0) THEN
      side := ((Box1.turn = 90) OR (Box1.turn = 270)) & (Avc2.W * Avc2.H * 3 DIV 2 <= RYN); sBack := Box1.turn = 180; W := Avc2.W; H := Avc2.H; cx := Avc2.cx; cy := Avc2.cy; cw := Avc2.cw; ch := Avc2.ch;
      a := FLT(cw); b := FLT(ch); IF (Avc2.sarW # Avc2.sarH) THEN a := a * FLT(Avc2.sarW) / FLT(Avc2.sarH) ELSIF (Box1.parW > 0) & (Box1.parH > 0) THEN a := a * FLT(Box1.parW) / FLT(Box1.parH) END;
      IF side THEN   (* what will be left and up after turning *)
        t := a; a := b; b := t; IF Box1.turn = 90 THEN k := cx; cx := H - cy - ch; cy := k ELSE k := cy; cy := W - cx - cw; cx := k END; k := cw; cw := ch; ch := k; sSt := H; sH := W
      ELSE sSt := W; sH := H
      END;
      sTurned := side;
      IF fill THEN   (* only the middle of it *)
        IF a * FLT(h) > b * FLT(w) THEN k := FLOOR(FLT(cw) * (b * FLT(w)) / (a * FLT(h))) DIV 2 * 2; IF k < 16 THEN k := 16 END; IF k < cw THEN cx := (cx + (cw - k) DIV 2) DIV 2 * 2; cw := k END
        ELSE k := FLOOR(FLT(ch) * (a * FLT(h)) / (b * FLT(w))) DIV 2 * 2; IF k < 16 THEN k := 16 END; IF k < ch THEN cy := (cy + (ch - k) DIV 2) DIV 2 * 2; ch := k END
        END
      ELSE
        IF a * FLT(h) > b * FLT(w) THEN fh := FLOOR(FLT(w) * b / a + 0.5) ELSE fw := FLOOR(FLT(h) * a / b + 0.5) END;
        IF fw < 16 THEN fw := 16 END; IF fh < 2 THEN fh := 2 END; IF fw > w THEN fw := w END; IF fh > h THEN fh := h END; fx := x + (w - fw) DIV 2; fy := y + (h - fh) DIV 2
      END;
      sx := cx; sy := cy; sw := cw; sh := ch
    END
  END Fit;

  PROCEDURE Whole(his: BOOLEAN);   (* the picture "shown", on the canvas, in the rectangle dx, dy, dw, dh; his: the worker does it alone, and the reader goes on reading (Finish) *)
    VAR m, w, h: INTEGER;
  BEGIN
    m := Avc2.matrix * 2 + Avc2.full; IF (dw # tw) OR (sw # tsw) OR (m # tm) OR (sBack # tBack) THEN tw := dw; tsw := sw; tm := m; tBack := sBack; Columns(dw) END;
    IF sTurned THEN
      IF ryPic # shown THEN w := sSt; h := sH; sSt := Avc2.W; sH := Avc2.H; sBase := Avc2.Place(shown); Post(1, sH DIV 8); Rest(sH DIV 8); sSt := w; sH := h; ryPic := shown END; sBase := 0
    ELSE sBase := Avc2.Place(shown)
    END;
    Post(0, dh); IF ~his THEN Rest(dh) END
  END Whole;

  PROCEDURE Paint(VAR p: ARRAY OF INTEGER; W, H, x, y, w, h: INTEGER);   (* the picture "shown" in the rectangle of the frame p (Gl1) *)
  BEGIN IF pend THEN Finish END;
    IF (shown >= 0) & (w > 8) & (h > 0) & (w <= MAXW - 8) & (x >= 0) & (x + w <= W) & (y >= 0) & (y + h <= H) THEN Mesh8.Canvas(p); dW := W; dx := x; dy := y; dw := w; dh := h; Whole(FALSE) END
  END Paint;

  PROCEDURE Show*(x, y, w, h: INTEGER);   (* the picture of this moment, as big as it fits in the rectangle *)
    VAR a, b, c, d: INTEGER;
  BEGIN IF pend THEN Finish END; IF shown >= 0 THEN Fit(x, y, w, h, a, b, c, d); OllGL6.Film2D(a, b, c, d); fresh := FALSE END
  END Show;

  PROCEDURE Direct*(W, H: INTEGER; clean: BOOLEAN): BOOLEAN;   (* the same over the whole screen of W x H, with nothing over it: straight to the kernel. clean: the rest of the screen has to become black. FALSE: this cannot be done here *)
    VAR a, b, c, d, j: INTEGER; ok: BOOLEAN;
  BEGIN IF pend THEN Finish END;
    ok := (shown >= 0) & (W <= MAXW - 8) & Mesh8.Stage(W);
    IF ok THEN
      Fit(0, 0, W, H, a, b, c, d); dW := W; dx := a; dy := b; dw := c; dh := d;
      IF clean THEN
        Mesh8.Dark(0, b * W); Mesh8.Dark((b + d) * W, (H - b - d) * W); IF c < W THEN FOR j := b TO b + d - 1 DO Mesh8.Dark(j * W, a); Mesh8.Dark(j * W + a + c, W - a - c) END END
      END;
      IF inside & two & ~clean & (Avc2.Behind() < 2) THEN Whole(TRUE); pN := d; pa := a; pb := b; pc := a + c; pd := b + d; pend := TRUE
      ELSE Whole(FALSE); IF clean THEN Mesh8.Now(0, 0, W, H, 1) ELSE Mesh8.Now(a, b, a + c, b + d, 1) END
      END;
      fresh := FALSE
    END
    RETURN ok
  END Direct;

  PROCEDURE Spare*(): INTEGER; BEGIN RETURN ReadyOnes() END Spare;   (* pictures that wait, done *)
  PROCEDURE Reading*(): INTEGER; VAR r: INTEGER; BEGIN r := 0; IF cN > 0 THEN r := cMs DIV cN END RETURN r END Reading;   (* ms for a picture *)
  PROCEDURE SetFill*(on: BOOLEAN); BEGIN fill := on; fresh := TRUE END SetFill;
  PROCEDURE Seen*(): BOOLEAN; BEGIN RETURN shown >= 0 END Seen;
  PROCEDURE Pictures*(): BOOLEAN; BEGIN RETURN hasV END Pictures;
  PROCEDURE Active*(): BOOLEAN; BEGIN RETURN state # Nothing END Active;
  PROCEDURE SetVolume*(v: INTEGER); BEGIN IF v < 0 THEN v := 0 ELSIF v > 100 THEN v := 100 END; volume := v END SetVolume;

  PROCEDURE Url*(VAR s: ARRAY OF CHAR): INTEGER;   (* can this address or name be a film for this player? 0 no, 1 a film, 2 only sound *)
    VAR e, i, r: INTEGER;

    PROCEDURE Ends(VAR s: ARRAY OF CHAR; e: INTEGER; t: ARRAY OF CHAR): BOOLEAN;
      VAR n, i: INTEGER; c: CHAR; ok: BOOLEAN;
    BEGIN n := 0; WHILE t[n] # 0X DO INC(n) END; ok := e >= n; i := 0;
      WHILE ok & (i < n) DO c := s[e - n + i]; IF (c >= "A") & (c <= "Z") THEN c := CHR(ORD(c) + 32) END; ok := c = t[i]; INC(i) END
      RETURN ok
    END Ends;

  BEGIN
    e := 0; WHILE (e < LEN(s)) & (s[e] # 0X) & (s[e] # "?") & (s[e] # "#") DO INC(e) END; r := 0; i := 0;
    IF Ends(s, e, ".mp4") OR Ends(s, e, ".m4v") OR Ends(s, e, ".mov") THEN r := 1 ELSIF Ends(s, e, ".m4a") OR Ends(s, e, ".aac") THEN r := 2 END
    RETURN r
  END Url;

BEGIN
  state := Nothing; told := 0; lacks := FALSE; cMs := 0; cN := 0; volume := 100; nq := 0; shown := -1; loud := FALSE; live := FALSE; tw := 0; tsw := 0; tm := -1; tBack := FALSE; SR := 44100; gone := 0; ar := 0; aw := 0; base := 0; hasA := FALSE; hasV := FALSE; tHeld := 0; tMs := 0;
  seen := 0; tSeen := 0; rate := 0; want := 0; tFed := 0; inside := FALSE; hasAgain := FALSE; fell := FALSE; two := FALSE; alone := FALSE; fill := FALSE; fresh := FALSE; ryPic := -1; pend := FALSE; finish := Finish; sBack := FALSE; sTurned := FALSE;
  FOR late := 0 TO 63 DO job[late] := 0 END; job[ROW] := 1000000; late := 0; Gl1.SetFilm(Paint); Avc2.SetHelp(Help)
END Movie2.
