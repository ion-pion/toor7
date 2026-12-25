MODULE Song1;  (* SONG 1 (23 Dec 2026, Toor7-90): the voice of PHILOMEL with nobody under it. It opens a song of the stick and gives its samples
     to the synth's ring (Synth9.Extra):
       .mp3   Mp31, our own layer 3 decoder
       .wav   PCM, 8, 16 or 24 bits
       .cri   a song of the old cube, as text (Cri Cri: CriS1 reads it, CriV1 plays the band)
     The file is read a piece at a time while it plays (Work, every frame), so the music starts at once.
     Glow(n) says how much node n of the 7 x 7 x 7 cube shines now: for a .cri song its notes; for the others the cube hears
     the music: each of the 49 rows (7 nodes) listens to the frequency of its middle node, 20 Hz .. 20 kHz by the old formula
     20 * 1000 ^ ((x + 7 y + 49 z) / 342) * (1 + 0.05 (x + y + z)), and as many of its nodes shine as it is loud.
     Pion & Claude, 23.12.2026 *)

  IMPORT Math, Clock, Mesh8, Synth9, Mp31, CriV1, CriS1;

  CONST
    BIG = 41943040;   (* the largest file, 40 MB *)
    HN = 2048;        (* the last samples, for the light *)
    Mp3* = 1; Wav* = 2; Cri* = 3;
    Stopped* = 0; Plays* = 1; Paused* = 2; Ended* = 3;

  VAR
    b: ARRAY BIG OF CHAR; h, size, loaded: INTEGER; whole: BOOLEAN;   (* the file; whole = all of it is here *)
    kind*, state*, volume*: INTEGER; why*: ARRAY 40 OF CHAR;
    SR, srcRate, start, at, dur: INTEGER;       (* dur in ms, 0 = not known yet *)
    n, k: INTEGER;                               (* the decoded frame: n samples, the next one k *)
    ph, step: REAL; y0, y1, y2, y3: REAL;       (* between the samples of the file: 4 of them and where we are *)
    bits, chans, dataEnd: INTEGER;               (* .wav *)
    played: INTEGER;                             (* samples given since the start of the song *)
    next: INTEGER; waiting: BOOLEAN;             (* .cri: the next note; the others: waits for the file *)
    fade: REAL;                                  (* so that pause and jumps do not click *)
    hist, bell: ARRAY HN OF REAL; hw: INTEGER;
    glow: ARRAY 343 OF REAL; gOff: ARRAY 343 OF INTEGER; row: ARRAY 49 OF REAL; co: ARRAY 49 OF REAL; ready: BOOLEAN;

  PROCEDURE Ends(VAR s: ARRAY OF CHAR; e: ARRAY OF CHAR): BOOLEAN;   (* large and small letters are the same *)
    VAR i, m, j: INTEGER; c: CHAR; ok: BOOLEAN;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO INC(i) END; m := 0; WHILE (m < LEN(e)) & (e[m] # 0X) DO INC(m) END;
    ok := i > m;
    FOR j := 0 TO m - 1 DO IF ok THEN c := s[i - m + j]; IF (c >= "A") & (c <= "Z") THEN c := CHR(ORD(c) + 32) END; IF c # e[j] THEN ok := FALSE END END END
    RETURN ok
  END Ends;

  PROCEDURE Knows*(VAR s: ARRAY OF CHAR): INTEGER;   (* the kind of file s, 0 = not a song for me *)
    VAR r: INTEGER;
  BEGIN IF Ends(s, ".mp3") THEN r := Mp3 ELSIF Ends(s, ".wav") THEN r := Wav ELSIF Ends(s, ".cri") THEN r := Cri ELSE r := 0 END
    RETURN r
  END Knows;

  PROCEDURE Say(s: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) & (i < LEN(why) - 1) DO why[i] := s[i]; INC(i) END; why[i] := 0X
  END Say;

  PROCEDURE Load(ms: INTEGER);   (* reads on, for about so many ms *)
    VAR t, r: INTEGER;
  BEGIN t := Clock.Ms();
    WHILE ~whole & (h >= 0) & (Clock.Ms() - t < ms) DO
      r := Mesh8.Fetch(h, b, loaded, 65536);
      IF r > 0 THEN loaded := loaded + r END;
      IF (r <= 0) OR (loaded >= BIG) THEN whole := TRUE; size := loaded; Mesh8.CloseFile(h); h := -1 END
    END
  END Load;

  PROCEDURE L4(i: INTEGER): INTEGER; BEGIN RETURN ORD(b[i]) + ORD(b[i + 1]) * 256 + ORD(b[i + 2]) * 65536 + ORD(b[i + 3]) MOD 128 * 16777216 END L4;

  PROCEDURE OpenWav(): BOOLEAN;
    VAR i, len: INTEGER; ok, fmt, data: BOOLEAN;
  BEGIN
    ok := (loaded > 44) & (b[0] = "R") & (b[1] = "I") & (b[2] = "F") & (b[3] = "F") & (b[8] = "W"); fmt := FALSE; data := FALSE; i := 12;
    WHILE ok & ~data & (i + 8 < loaded) DO
      len := L4(i + 4);
      IF (b[i] = "f") & (b[i + 1] = "m") & (i + 24 < loaded) THEN
        chans := ORD(b[i + 10]); srcRate := L4(i + 12); bits := ORD(b[i + 22]); fmt := (ORD(b[i + 8]) = 1) OR (ORD(b[i + 8]) = 254)
      ELSIF (b[i] = "d") & (b[i + 1] = "a") & (b[i + 2] = "t") THEN data := TRUE; start := i + 8; IF len < BIG - start THEN dataEnd := start + len ELSE dataEnd := BIG END
      END;
      IF ~data THEN IF len < BIG THEN i := i + 8 + len + len MOD 2 ELSE ok := FALSE END END
    END;
    ok := ok & fmt & data & (chans >= 1) & (chans <= 8) & ((bits = 8) OR (bits = 16) OR (bits = 24)) & (srcRate >= 4000) & (srcRate <= 200000);
    IF ok THEN dur := FLOOR(FLT(dataEnd - start) / FLT(chans * bits DIV 8) / FLT(srcRate) * 1000.0) ELSE Say("A WAV I CANNOT READ") END
    RETURN ok
  END OpenWav;

  PROCEDURE OpenMp3(): BOOLEAN;
    VAR i, e, fr, a: INTEGER; ok: BOOLEAN;
  BEGIN
    start := Mp31.Skip(b, loaded); WHILE ~whole & (loaded < start + 20000) DO Load(20) END;
    Mp31.Reset; at := start; n := Mp31.Frame(b, loaded, at); ok := n >= 0;
    IF ok THEN
      srcRate := Mp31.rate; k := 0; dur := 0; e := at; i := at - 600; IF i < start THEN i := start END;
      a := -1; WHILE i + 16 < e DO   (* the first frame of a file with a variable rate tells how many there are *)
        IF ((b[i] = "X") & (b[i + 1] = "i") & (b[i + 2] = "n") & (b[i + 3] = "g") OR (b[i] = "I") & (b[i + 1] = "n") & (b[i + 2] = "f") & (b[i + 3] = "o")) & ODD(ORD(b[i + 7])) THEN a := i END;
        INC(i)
      END;
      IF a >= 0 THEN fr := (ORD(b[a + 9]) * 256 + ORD(b[a + 10])) * 256 + ORD(b[a + 11]); IF Mp31.rate < 32000 THEN i := 576 ELSE i := 1152 END;
        dur := FLOOR(FLT(fr) * FLT(i) * 1000.0 / FLT(srcRate)) END
    ELSE Say("NOT AN MP3 I KNOW")
    END
    RETURN ok
  END OpenMp3;

  PROCEDURE OpenCri(): BOOLEAN;
    VAR i: INTEGER; ok: BOOLEAN; s: ARRAY 2 OF CHAR;
  BEGIN
    WHILE ~whole DO Load(20) END;
    CriS1.Begin; s[1] := 0X; FOR i := 0 TO loaded - 1 DO s[0] := b[i]; IF b[i] # 0DX THEN CriS1.A(s) END END; CriS1.L("");
    IF ~ready THEN CriV1.Start(SR); ready := TRUE ELSE CriV1.Quiet END;
    ok := CriS1.Ready(SR); IF ok THEN CriV1.Echo(CriS1.echoMs, CriS1.echoPc); next := 0; dur := FLOOR(FLT(CriS1.length) / FLT(SR) * 1000.0) ELSE Say("A LINE OF THIS SONG IS NOT UNDERSTOOD") END
    RETURN ok
  END OpenCri;

  PROCEDURE Open*(name: ARRAY OF CHAR): BOOLEAN;   (* and stays before its first sample; Play starts it *)
    VAR ok: BOOLEAN; i: INTEGER; nm: ARRAY 200 OF CHAR;
  BEGIN
    IF h >= 0 THEN Mesh8.CloseFile(h) END;
    state := Stopped; SR := Synth9.Rate(); IF SR < 8000 THEN SR := 44100 END; why[0] := 0X; loaded := 0; whole := FALSE; size := 0; n := 0; k := 0; played := 0; dur := 0; next := 0;
    y0 := 0.0; y1 := 0.0; y2 := 0.0; y3 := 0.0; ph := 0.0; fade := 0.0; waiting := FALSE;
    FOR i := 0 TO 342 DO glow[i] := 0.0; gOff[i] := 0 END;
    i := 0; WHILE (i < LEN(name)) & (i < 199) & (name[i] # 0X) DO nm[i] := name[i]; INC(i) END; nm[i] := 0X;
    kind := Knows(nm); h := Mesh8.OpenFile(nm); ok := FALSE;
    IF h < 0 THEN Say("CANNOT OPEN IT")
    ELSE
      Load(30);
      IF kind = Mp3 THEN ok := OpenMp3() ELSIF kind = Wav THEN ok := OpenWav(); at := start ELSIF kind = Cri THEN ok := OpenCri() ELSE Say("NOT A SONG I KNOW") END;
      IF ok & (kind # Cri) THEN step := FLT(srcRate) / FLT(SR) END;
      IF ~ok THEN IF h >= 0 THEN Mesh8.CloseFile(h) END; h := -1; whole := TRUE; kind := 0 END
    END
    RETURN ok
  END Open;

  PROCEDURE Play*; BEGIN IF kind # 0 THEN IF state = Ended THEN state := Stopped END; state := Plays; fade := 0.0 END END Play;
  PROCEDURE Pause*; BEGIN IF state = Plays THEN state := Paused END END Pause;
  PROCEDURE Stop*; BEGIN state := Stopped; IF kind = Cri THEN CriV1.Quiet END END Stop;
  PROCEDURE SetVolume*(v: INTEGER); BEGIN IF v < 0 THEN v := 0 ELSIF v > 100 THEN v := 100 END; volume := v END SetVolume;
  PROCEDURE Pos*(): INTEGER; BEGIN RETURN FLOOR(FLT(played) / FLT(SR) * 1000.0) END Pos;

  PROCEDURE Bytes(): INTEGER;   (* the length of the file; while it is still read: what we have *)
    VAR r: INTEGER;
  BEGIN IF whole THEN r := size ELSE r := loaded END
    RETURN r
  END Bytes;

  PROCEDURE Dur*(): INTEGER;
    VAR d: INTEGER;
  BEGIN d := dur;
    IF (d = 0) & (kind = Mp3) & whole & (Mp31.kbps > 0) THEN d := (size - start) DIV Mp31.kbps * 8; dur := d END
    RETURN d
  END Dur;

  PROCEDURE Whole*(): BOOLEAN; BEGIN RETURN whole END Whole;   (* is all of the file here? *)

  PROCEDURE Seek*(ms: INTEGER);
    VAR d, i: INTEGER;
  BEGIN d := Dur(); IF ms < 0 THEN ms := 0 END; IF (d > 0) & (ms > d) THEN ms := d END;
    IF (kind # 0) & ((d > 0) OR (ms = 0)) THEN
      fade := 0.0;
      IF kind = Cri THEN
        CriV1.Quiet; played := FLOOR(FLT(ms) / 1000.0 * FLT(SR)); next := 0; WHILE (next < CriS1.nEv) & (CriS1.eT[next] < played) DO INC(next) END;
        FOR i := 0 TO 342 DO gOff[i] := 0 END
      ELSE
        IF d < 1 THEN d := 1 END;
        IF kind = Wav THEN i := bits DIV 8 * chans; at := start + FLOOR(FLT(ms) / FLT(d) * FLT(dataEnd - start)) DIV i * i ELSE at := start + FLOOR(FLT(ms) / FLT(d) * FLT(Bytes() - start)); Mp31.Reset; n := 0; k := 0 END;
        IF at > loaded THEN at := loaded END;
        played := FLOOR(FLT(ms) / 1000.0 * FLT(SR))
      END;
      IF state = Ended THEN state := Paused END
    END
  END Seek;

  (* ---------- the samples ---------- *)

  PROCEDURE Src(): REAL;   (* the next sample of the file; none left: state = Ended; not read yet: waiting *)
    VAR r: REAL; c, i, v, w: INTEGER;
  BEGIN r := 0.0;
    IF kind = Mp3 THEN
      IF k >= n THEN k := 0; n := Mp31.Frame(b, loaded, at); IF n < 0 THEN n := 0; IF whole THEN state := Ended ELSE waiting := TRUE END END END;
      IF k < n THEN r := FLT(Mp31.left[k] + Mp31.right[k]) * 0.5; INC(k) END
    ELSE
      w := bits DIV 8;
      IF (at + w * chans > dataEnd) OR whole & (at + w * chans > loaded) THEN state := Ended
      ELSIF at + w * chans > loaded THEN waiting := TRUE
      ELSE
        v := 0; c := 0;
        WHILE (c < chans) & (c < 2) DO
          i := at + c * w;
          IF bits = 8 THEN v := v + (ORD(b[i]) - 128) * 256 ELSIF bits = 16 THEN v := v + ORD(b[i]) + (ORD(b[i + 1]) + 128) MOD 256 * 256 - 32768 ELSE v := v + ORD(b[i + 1]) + (ORD(b[i + 2]) + 128) MOD 256 * 256 - 32768 END;
          INC(c)
        END;
        r := FLT(v) / FLT(c); at := at + w * chans
      END
    END
    RETURN r
  END Src;

  PROCEDURE Notes;   (* .cri: what begins now *)
    VAR i, nd: INTEGER;
  BEGIN
    WHILE (next < CriS1.nEv) & (CriS1.eT[next] <= played) DO
      IF CriS1.eF[next] < FLT(SR) * 0.4 THEN CriV1.On(CriS1.eK[next], CriS1.eF[next], CriS1.eD[next], CriS1.eV[next], CriS1.eK[next]) END;
      nd := CriS1.eN[next]; IF (nd >= 0) & (nd < 343) THEN glow[nd] := 1.0; gOff[nd] := played + CriS1.eD[next] END;
      INC(next)
    END;
    IF played >= CriS1.length THEN state := Ended; FOR i := 0 TO 342 DO gOff[i] := 0 END END
  END Notes;

  PROCEDURE Sample*(): INTEGER;   (* for Synth9.Extra: called for every sample of the sound card *)
    VAR r, a, c1, c2, c3: REAL;
  BEGIN r := 0.0;
    IF (state = Plays) OR (state = Paused) & (fade > 0.0) THEN
      IF state = Plays THEN fade := fade + 0.002; IF fade > 1.0 THEN fade := 1.0 END ELSE fade := fade - 0.002; IF fade < 0.0 THEN fade := 0.0 END END;
      waiting := FALSE;
      IF kind = Cri THEN Notes; r := FLT(CriV1.Sample()); INC(played)
      ELSE
        ph := ph + step;
        WHILE (ph >= 1.0) & ~waiting & (state # Ended) DO a := Src(); IF ~waiting THEN ph := ph - 1.0; y0 := y1; y1 := y2; y2 := y3; y3 := a END END;
        IF waiting THEN ph := 0.999 END;
        a := ph; c1 := (y2 - y0) * 0.5; c2 := y0 - 2.5 * y1 + 2.0 * y2 - 0.5 * y3; c3 := (y3 - y0) * 0.5 + (y1 - y2) * 1.5;   (* a smooth curve through the 4 samples *)
        r := ((c3 * a + c2) * a + c1) * a + y1; IF ~waiting THEN INC(played) END
      END;
      r := r * fade * FLT(volume) * 0.01
    ELSIF (state = Ended) & (kind = Cri) THEN r := FLT(CriV1.Sample()) * FLT(volume) * 0.01   (* the room goes on ringing *)
    END;
    hist[hw] := r; hw := (hw + 1) MOD HN
    RETURN FLOOR(r)
  END Sample;

  (* ---------- the light of the cube ---------- *)

  PROCEDURE Listen;   (* 49 rows, each hears one frequency (Goertzel) *)
    VAR j, i, x, m, st: INTEGER; s0, s1, s2, c, p, w: REAL;
  BEGIN
    FOR j := 0 TO 48 DO
      s1 := 0.0; s2 := 0.0; c := co[j]; m := HN; st := 1; IF j > 20 THEN m := HN DIV 4; st := 4 END;   (* the high ones need less time *)
      i := (hw + HN - m) MOD HN;
      FOR x := 0 TO m - 1 DO s0 := hist[i] * bell[x * st] + c * s1 - s2; s2 := s1; s1 := s0; INC(i); IF i = HN THEN i := 0 END END;
      p := Math.sqrt(ABS(s1 * s1 + s2 * s2 - c * s1 * s2)) / FLT(m) * 2.0;
      p := p * (1.0 + 0.05 * FLT(j));   (* music has less in the high ones *)
      IF p > 25.0 THEN w := Math.ln(p / 25.0) * 1.25 ELSE w := 0.0 END; IF w > 7.0 THEN w := 7.0 END;
      IF w > row[j] THEN row[j] := row[j] + (w - row[j]) * 0.6 ELSE row[j] := row[j] + (w - row[j]) * 0.18 END
    END
  END Listen;

  PROCEDURE Work*;   (* every frame: the file, the light *)
    VAR i: INTEGER; f: REAL;
  BEGIN
    IF h >= 0 THEN Load(5) END;
    IF kind = Cri THEN FOR i := 0 TO 342 DO IF (gOff[i] < played) OR (state # Plays) THEN glow[i] := glow[i] * 0.86 END END
    ELSE
      IF co[0] = 0.0 THEN FOR i := 0 TO HN - 1 DO bell[i] := 1.0 - Math.cos(6.283185307 * FLT(i) / FLT(HN)) END; FOR i := 0 TO 48 DO f := 20.0 * Math.exp(FLT(3 + 7 * i) / 342.0 * 6.907755279) * (1.0 + 0.05 * FLT(3 + i MOD 7 + i DIV 7)); co[i] := 2.0 * Math.cos(6.283185307 * f / FLT(SR)) END END;
      IF state = Plays THEN Listen ELSE FOR i := 0 TO 48 DO row[i] := row[i] * 0.86 END END;
      FOR i := 0 TO 342 DO f := row[i DIV 7] - FLT(i MOD 7); IF f > 1.0 THEN f := 1.0 ELSIF f < 0.0 THEN f := 0.0 END; glow[i] := f END
    END
  END Work;

  PROCEDURE Glow*(i: INTEGER): REAL; BEGIN RETURN glow[i] END Glow;

  PROCEDURE Words*(VAR s: ARRAY OF CHAR);   (* .cri: what the part that plays says *)
    VAR q, i, p: INTEGER;
  BEGIN s[0] := 0X;
    IF kind = Cri THEN
      q := -1; FOR i := 0 TO CriS1.nQ - 1 DO IF CriS1.qT[i] <= played THEN q := i END END;
      IF q >= 0 THEN p := CriS1.qP[q]; i := 0; WHILE (i < LEN(s) - 1) & (i < 119) & (CriS1.pSay[p, i] # 0X) DO s[i] := CriS1.pSay[p, i]; INC(i) END; s[i] := 0X END
    END
  END Words;

BEGIN h := -1; kind := 0; state := Stopped; volume := 80; ready := FALSE; loaded := 0; whole := TRUE; size := 0; SR := 44100; hw := 0; why[0] := 0X; played := 0; dur := 0; co[0] := 0.0; step := 1.0
END Song1.
