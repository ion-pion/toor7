MODULE Music;  (* MUSIC (23 Dec 2026, Toor7-95): songs in the Oberon, while you write or compile. A song is a file - .mp3, .wav, .cri - or a text that is open:
     a .cri song is plain text (its rules are in CriS1.Mod), so Music.Play * plays what you just wrote, without storing it; a line that is
     not understood is a line of the log, a click on it goes there.
     Nothing new decodes or sings here: Mp31, CriS1 (the text becomes notes on the nodes of the cube) and CriV1 (the 15 instruments) are the
     modules of PHILOMEL and of Cri Cri, unchanged, now in cells of the cube beside the others. Sound takes the samples to the card.
     Pion & Claude, 23.12.2026 *)

  IMPORT File, Kern, Modules, Texts, Viewers, Oberon, TextFrames, System, Edit, Shelf, Sound, Mp31, CriV1, CriS1;

  CONST KINDS* = ".mp3 .wav .cri"; None = 0; Mp3 = 1; Wav = 2; Cri* = 3; BN = 65536;

  VAR
    W: Texts.Writer; L: Shelf.List; now: INTEGER;               (* the songs of this turn; now: the one that plays *)
    kind*: INTEGER; ended, paused*: BOOLEAN; name*: Shelf.Name; volume: INTEGER;
    b: ARRAY BN OF CHAR; nb, at, h, size, start: INTEGER; eof: BOOLEAN;   (* the file: b[at .. nb) is to be used *)
    bits, chans, srcRate, left, dur: INTEGER;                   (* left: bytes of a .wav to come; dur in ms, 0 = not known *)
    k, m: INTEGER;                                              (* the frame of an .mp3: m samples, the next is k *)
    ph, step, y0, y1, y2, y3: REAL;                             (* between the samples of the file: 4 of them, and where we are *)
    played, next, tail: INTEGER; band: BOOLEAN;                 (* samples since the start; .cri: the next note; for how long the room still rings *)
    task: Oberon.Task; x: Shelf.List; list: ARRAY 40 OF Shelf.Name;

  PROCEDURE Str(s: ARRAY OF CHAR); BEGIN Texts.WriteString(W, s) END Str;
  PROCEDURE End; BEGIN Texts.WriteLn(W); Texts.Append(Oberon.Log, W) END End;
  PROCEDURE Quoted(VAR w: Texts.Writer; s: ARRAY OF CHAR); BEGIN Texts.Write(w, 22X); Texts.WriteString(w, s); Texts.Write(w, 22X) END Quoted;
  PROCEDURE Clock(ms: INTEGER); BEGIN ms := ms DIV 1000; Texts.WriteInt(W, ms DIV 60, 0); Str(":"); Texts.WriteInt(W, ms MOD 60 DIV 10, 0); Texts.WriteInt(W, ms MOD 10, 0) END Clock;

  (* ---------- the file, a piece at a time ---------- *)

  PROCEDURE More;   (* 8 KB after at, if the file has them *)
    VAR i, c: INTEGER;
  BEGIN
    IF ~eof & (nb - at < 8192) THEN FOR i := at TO nb - 1 DO b[i - at] := b[i] END; nb := nb - at; at := 0; c := 0;
      WHILE (nb < BN) & (c >= 0) DO c := File.Read(h); IF c >= 0 THEN b[nb] := CHR(c); INC(nb) END END; eof := c < 0
    END
  END More;

  PROCEDURE SkipTo(n: INTEGER);   (* n bytes further *)
    VAR c: INTEGER;
  BEGIN IF n <= nb - at THEN at := at + n ELSE n := n - (nb - at); at := 0; nb := 0; c := 0; WHILE (n > 0) & (c >= 0) DO c := File.Read(h); DEC(n) END; IF c < 0 THEN eof := TRUE END END; More
  END SkipTo;

  PROCEDURE L4(i: INTEGER): INTEGER; BEGIN RETURN ORD(b[i]) + ORD(b[i + 1]) * 256 + ORD(b[i + 2]) * 65536 + ORD(b[i + 3]) MOD 128 * 16777216 END L4;

  PROCEDURE OpenWav(): BOOLEAN;
    VAR i, len: INTEGER; ok, fmt, data: BOOLEAN;
  BEGIN ok := (nb > 44) & (b[0] = "R") & (b[1] = "I") & (b[2] = "F") & (b[3] = "F") & (b[8] = "W"); fmt := FALSE; data := FALSE; i := 12;
    WHILE ok & ~data & (i + 24 < nb) DO len := L4(i + 4);
      IF (b[i] = "f") & (b[i + 1] = "m") THEN chans := ORD(b[i + 10]); srcRate := L4(i + 12); bits := ORD(b[i + 22]); fmt := (ORD(b[i + 8]) = 1) OR (ORD(b[i + 8]) = 254)
      ELSIF (b[i] = "d") & (b[i + 1] = "a") & (b[i + 2] = "t") THEN data := TRUE; start := i + 8; left := len; IF (len > size - start) OR (len = 0) THEN left := size - start END
      END;
      IF ~data THEN IF len < BN THEN i := i + 8 + len + len MOD 2 ELSE ok := FALSE END END
    END;
    ok := ok & fmt & data & (chans >= 1) & (chans <= 8) & ((bits = 8) OR (bits = 16) OR (bits = 24)) & (srcRate >= 4000) & (srcRate <= 200000);
    IF ok THEN at := start; dur := FLOOR(FLT(left) / FLT(chans * bits DIV 8) / FLT(srcRate) * 1000.0) END
    RETURN ok
  END OpenWav;

  PROCEDURE OpenMp3(): BOOLEAN;
    VAR i, a, fr: INTEGER;
  BEGIN start := Mp31.Skip(b, nb); IF start > 0 THEN SkipTo(start) END; Mp31.Reset; a := -1; dur := 0;
    FOR i := at TO at + 600 DO   (* the first frame of a song with a rate that changes says how many there are *)
      IF (i + 12 < nb) & ((b[i] = "X") & (b[i + 1] = "i") & (b[i + 2] = "n") & (b[i + 3] = "g") OR (b[i] = "I") & (b[i + 1] = "n") & (b[i + 2] = "f") & (b[i + 3] = "o")) THEN IF ODD(ORD(b[i + 7])) THEN a := i END END
    END;
    IF a >= 0 THEN fr := (ORD(b[a + 9]) * 256 + ORD(b[a + 10])) * 256 + ORD(b[a + 11]) ELSE fr := 0 END;
    m := Mp31.Frame(b, nb, at); k := 0; srcRate := Mp31.rate;
    IF m >= 0 THEN IF fr > 0 THEN i := 1152; IF srcRate < 32000 THEN i := 576 END; dur := FLOOR(FLT(fr) * FLT(i) * 1000.0 / FLT(srcRate)) ELSIF Mp31.kbps > 0 THEN dur := (size - start) DIV Mp31.kbps * 8 END END
    RETURN m >= 0
  END OpenMp3;

  (* ---------- the samples (called by Sound) ---------- *)

  PROCEDURE Sample(): REAL;   (* the next one of the file; none: ended *)
    VAR r: REAL; c, i, v, w: INTEGER;
  BEGIN r := 0.0;
    IF kind = Mp3 THEN
      WHILE (k >= m) & ~ended DO More; k := 0; m := Mp31.Frame(b, nb, at); IF m < 0 THEN m := 0; IF eof THEN ended := TRUE ELSE at := nb END END END;
      IF k < m THEN r := FLT(Mp31.left[k] + Mp31.right[k]) * 0.5; INC(k) END
    ELSE w := bits DIV 8; IF nb - at < w * chans THEN More END;
      IF (left < w * chans) OR (nb - at < w * chans) THEN ended := TRUE
      ELSE v := 0; c := 0;
        WHILE (c < chans) & (c < 2) DO i := at + c * w;
          IF bits = 8 THEN v := v + (ORD(b[i]) - 128) * 256 ELSIF bits = 16 THEN v := v + ORD(b[i]) + (ORD(b[i + 1]) + 128) MOD 256 * 256 - 32768 ELSE v := v + ORD(b[i + 1]) + (ORD(b[i + 2]) + 128) MOD 256 * 256 - 32768 END; INC(c)
        END;
        r := FLT(v) / FLT(c); at := at + w * chans; left := left - w * chans
      END
    END
    RETURN r
  END Sample;

  PROCEDURE Played(VAR out: Sound.Block);   (* .mp3 and .wav *)
    VAR i: INTEGER; a, c1, c2, c3, g: REAL;
  BEGIN g := FLT(volume) * 0.01;
    FOR i := 0 TO Sound.BLOCK - 1 DO
      IF ~ended THEN ph := ph + step; WHILE (ph >= 1.0) & ~ended DO ph := ph - 1.0; y0 := y1; y1 := y2; y2 := y3; y3 := Sample() END;
        a := ph; c1 := (y2 - y0) * 0.5; c2 := y0 - 2.5 * y1 + 2.0 * y2 - 0.5 * y3; c3 := (y3 - y0) * 0.5 + (y1 - y2) * 1.5;   (* a smooth curve through the 4 *)
        out[i] := out[i] + FLOOR((((c3 * a + c2) * a + c1) * a + y1) * g); INC(played)
      END
    END
  END Played;

  PROCEDURE Band(VAR out: Sound.Block);   (* the instruments of Cri Cri: the notes of a .cri song, and those played by hand *)
    VAR i: INTEGER;
  BEGIN
    FOR i := 0 TO Sound.BLOCK - 1 DO
      IF (kind = Cri) & ~ended THEN
        WHILE (next < CriS1.nEv) & (CriS1.eT[next] <= played) DO
          IF CriS1.eF[next] < FLT(Sound.rate) * 0.4 THEN CriV1.On(CriS1.eK[next], CriS1.eF[next], CriS1.eD[next], CriS1.eV[next], CriS1.eK[next]) END; INC(next)
        END;
        INC(played); tail := 4 * Sound.rate; IF played >= CriS1.length THEN ended := TRUE END
      ELSE DEC(tail)
      END;
      out[i] := out[i] + CriV1.Sample() * volume DIV 100
    END
  END Band;

  PROCEDURE WakeBand(): BOOLEAN; BEGIN IF ~band THEN CriV1.Start(Sound.rate); band := TRUE END; RETURN Sound.Add(Band) END WakeBand;

  (* ---------- starting and ending ---------- *)

  PROCEDURE Off;   (* the song that plays goes away softly *)
  BEGIN IF kind # None THEN Sound.Drop; Sound.Remove(Played); IF band THEN CriV1.Quiet END; IF h >= 0 THEN File.Close(h); h := -1 END END; kind := None; paused := FALSE; ended := FALSE; dur := 0
  END Off;

  PROCEDURE Begin(kd: INTEGER; nm: ARRAY OF CHAR): BOOLEAN;   (* the text of a .cri song is in CriS1 already *)
    VAR ok: BOOLEAN;
  BEGIN ok := TRUE; Shelf.Copy(nm, name); played := 0; next := 0; ended := FALSE; y0 := 0.0; y1 := 0.0; y2 := 0.0; y3 := 0.0; ph := 0.0; nb := 0; at := 0; eof := FALSE; m := 0; k := 0;
    IF kd = Cri THEN CriV1.Echo(CriS1.echoMs, CriS1.echoPc); dur := FLOOR(FLT(CriS1.length) / FLT(Sound.rate) * 1000.0)
    ELSE h := File.Open(name); size := Kern.Info(name) DIV 2;
      IF h < 0 THEN ok := FALSE; Str(name); Str(": there is no such file"); End
      ELSE More; IF kd = Mp3 THEN ok := OpenMp3() ELSE ok := OpenWav() END;
        IF ok THEN step := FLT(srcRate) / FLT(Sound.rate) ELSE File.Close(h); h := -1; Str(name); Str(" is not a song I can play"); End END
      END
    END;
    IF ok THEN kind := kd; Sound.Near(FALSE); Str("plays "); Str(name); IF dur > 0 THEN Str("   "); Clock(dur) END; End END
    RETURN ok
  END Begin;

  PROCEDURE Song(T: Texts.Text; F: TextFrames.Frame; nm: ARRAY OF CHAR): BOOLEAN;   (* a .cri text -> notes *)
    VAR R: Texts.Reader; ch: CHAR; s: ARRAY 2 OF CHAR; ok: BOOLEAN;
  BEGIN CriS1.Begin; s[1] := 0X; Texts.OpenReader(R, T, 0); Texts.Read(R, ch); WHILE ~R.eot DO s[0] := ch; IF ch # 0DX THEN CriS1.A(s) END; Texts.Read(R, ch) END; CriS1.L("");
    ok := CriS1.Ready(Sound.rate);
    IF ~ok THEN Str("Edit.Open "); Quoted(W, nm); Str(" "); Texts.WriteInt(W, CriS1.error, 0); Str("   this line of the song is not understood"); End; IF F # NIL THEN Edit.Go(F, CriS1.error, 1) END END
    RETURN ok
  END Song;

  PROCEDURE One(nm: ARRAY OF CHAR): BOOLEAN;
    VAR ok: BOOLEAN; T: Texts.Text;
  BEGIN Off; ok := FALSE;
    IF Shelf.Is(nm, ".cri") THEN
      IF WakeBand() THEN T := Texts.Open(nm); IF T = NIL THEN Str(nm); Str(": there is no such file"); End ELSE ok := Song(T, NIL, nm); IF ok THEN ok := Begin(Cri, nm) END END ELSE Str("no sound card was found"); End END
    ELSIF Sound.Add(Played) THEN IF Shelf.Is(nm, ".wav") THEN ok := Begin(Wav, nm) ELSE ok := Begin(Mp3, nm) END; IF ~ok THEN Sound.Remove(Played) END
    ELSE Str("no sound card was found"); End
    END
    RETURN ok
  END One;

  PROCEDURE Step(d: INTEGER);   (* the next song that can be played, or silence *)
    VAR ok: BOOLEAN;
  BEGIN ok := FALSE; now := now + d; WHILE ~ok & (now >= 0) & (now < L.n) DO ok := One(L.name[now]); IF ~ok THEN INC(now) END END; IF ~ok THEN Off; now := L.n END
  END Step;

  PROCEDURE Watch;   (* the task: after a song, the next one; when the band is silent, it goes *)
  BEGIN
    IF ended THEN
      IF now + 1 < L.n THEN Sound.Remove(Played); IF h >= 0 THEN File.Close(h); h := -1 END; kind := None; Step(1)   (* what is made is still heard to its end *)
      ELSE Sound.Remove(Played); IF h >= 0 THEN File.Close(h); h := -1 END; kind := None; ended := FALSE; now := L.n
      END
    END;
    IF (tail < 0) & (kind # Cri) & Sound.Has(Band) THEN Sound.Remove(Band) END
  END Watch;

  (* ---------- what others can ask ---------- *)

  PROCEDURE Heard*(): INTEGER; VAR p: INTEGER; BEGIN p := played - Sound.Queued() - 4800; IF p < 0 THEN p := 0 END; RETURN p END Heard;   (* the sample of the song that is heard now *)

  PROCEDURE Tone*(instrument, node, ms: INTEGER);   (* a node of the cube sounds, 0 .. 342 *)
  BEGIN IF (node >= 0) & (node < 343) THEN IF kind = None THEN Sound.Near(TRUE) END; IF WakeBand() THEN tail := 4 * Sound.rate; CriV1.On(instrument, CriS1.nodeHz[node], ms * Sound.rate DIV 1000, 0.8, 100 + node) END END
  END Tone;

  (* ---------- the commands ---------- *)

  PROCEDURE All;   (* the songs of the stick *)
  BEGIN L.n := 0; Shelf.Fill(L, "/MUSIC", KINDS, TRUE); Shelf.Fill(L, "/SHARED", KINDS, TRUE); Shelf.Fill(L, "/DOWNLOAD", KINDS, TRUE); Shelf.Fill(L, "/PIXIPOGO", KINDS, FALSE); Shelf.Sort(L)
  END All;

  PROCEDURE Text(F: TextFrames.Frame);
  BEGIN
    IF F = NIL THEN Str("Music.Play *: no text has the caret"); End
    ELSE Off; L.n := 0; now := 0; IF ~WakeBand() THEN Str("no sound card was found"); End ELSIF Song(F.text, F, F.file) THEN IF F.file[0] = 0X THEN IF Begin(Cri, "a new song") THEN END ELSIF Begin(Cri, F.file) THEN END END
    END
  END Text;

  PROCEDURE Play*;   (* Music.Play "Seven Crickets.cri" /MUSIC/a.mp3    Music.Play * : the text with the caret    alone: all songs, or goes on after a pause *)
    VAR S: Texts.Scanner; n, i: INTEGER; p: Shelf.Name;
  BEGIN
    IF Oberon.Par.text = NIL THEN Text(TextFrames.Of(Oberon.Par.vwr))
    ELSE Oberon.OpenPar(S);
      IF (S.class = Texts.Char) & (S.c = "*") THEN Text(TextFrames.marked)
      ELSIF (S.class = Texts.Name) OR (S.class = Texts.String) THEN All; n := 0;
        WHILE (S.class = Texts.Name) & (S.line = 0) & Shelf.Is(S.s, KINDS) OR (S.class = Texts.String) & (S.line = 0) DO
          i := Shelf.Find(L, S.s);   (* its whole name *)
          IF i >= 0 THEN p := L.name[i] ELSE Shelf.Copy(S.s, p) END; IF n < 40 THEN list[n] := p; INC(n) END; Texts.Scan(S)
        END;
        FOR i := 0 TO n - 1 DO L.name[i] := list[i] END; L.n := n; now := 0; Step(0)
      ELSIF paused THEN paused := FALSE; Sound.Hold(FALSE)
      ELSE All; now := 0; IF L.n = 0 THEN Str("no songs in /MUSIC. House.Look and Web.Get bring them"); End ELSE Step(0) END
      END
    END
  END Play;

  PROCEDURE Pause*; BEGIN IF kind # None THEN paused := ~paused; Sound.Hold(paused) END END Pause;
  PROCEDURE Stop*; BEGIN L.n := 0; now := 0; Off END Stop;

  PROCEDURE Wider;   (* one song alone: its neighbours are all the songs of the stick *)
  BEGIN IF L.n <= 1 THEN All; now := Shelf.Find(L, name) END
  END Wider;

  PROCEDURE Next*; BEGIN Wider; Off; Step(1) END Next;
  PROCEDURE Previous*; BEGIN Wider; Off; IF now > 0 THEN Step(-1) ELSE now := 0; Step(0) END END Previous;

  PROCEDURE Volume*;   (* Music.Volume 60 *)
    VAR S: Texts.Scanner;
  BEGIN Oberon.OpenPar(S); IF (S.class = Texts.Int) & (S.i >= 0) & (S.i <= 100) THEN volume := S.i ELSE Str("Music.Volume "); Texts.WriteInt(W, volume, 0); Str("   (0 .. 100)"); End END
  END Volume;

  PROCEDURE Go*;   (* Music.Go 1:30 : there in the song *)
    VAR S: Texts.Scanner; s, i, w: INTEGER; ok: BOOLEAN; nm: Shelf.Name;
  BEGIN Oberon.OpenPar(S);
    IF (S.class = Texts.Int) & (kind # None) THEN s := S.i; Texts.Scan(S); IF (S.class = Texts.Char) & (S.c = ":") THEN Texts.Scan(S); IF S.class = Texts.Int THEN s := s * 60 + S.i END END;
      IF (dur > 0) & (s > dur DIV 1000) THEN s := dur DIV 1000 END; IF s < 0 THEN s := 0 END;
      IF kind = Cri THEN Sound.Drop; CriV1.Quiet; played := s * Sound.rate; next := 0; WHILE (next < CriS1.nEv) & (CriS1.eT[next] < played) DO INC(next) END; ended := FALSE
      ELSIF dur > 0 THEN i := kind; nm := name; Off;
        IF Sound.Add(Played) & Begin(i, nm) THEN
          IF kind = Wav THEN w := bits DIV 8 * chans; i := FLOOR(FLT(s) * FLT(srcRate)) * w; left := left - i; SkipTo(i)
          ELSE SkipTo(FLOOR(FLT(s) * 1000.0 / FLT(dur) * FLT(size - start))); Mp31.Reset; m := 0; k := 0
          END; played := s * Sound.rate
        END
      END; paused := FALSE
    ELSE Str("Music.Go minutes:seconds"); End
    END
  END Go;

  PROCEDURE Show*;   (* what plays, and all the songs *)
    VAR T: Texts.Text; F: TextFrames.Frame; o: Texts.Writer; i: INTEGER;
  BEGIN
    IF kind # None THEN Str(name); Str("   "); Clock(FLOOR(FLT(Heard()) / FLT(Sound.rate) * 1000.0)); IF dur > 0 THEN Str(" of "); Clock(dur) END; IF paused THEN Str("   it waits: Music.Pause") END; End END;
    Texts.OpenWriter(o); Texts.WriteString(o, "Music.Play   Music.Pause   Music.Next   Music.Stop"); Texts.WriteLn(o); Texts.WriteString(o, "Music.Volume 80   Music.Go 1:00   Glow.Open"); Texts.WriteLn(o); Texts.WriteLn(o);
    x := L; All;
    FOR i := 0 TO L.n - 1 DO Texts.WriteString(o, "Music.Play "); Quoted(o, L.name[i]); Texts.WriteLn(o) END;
    L := x;
    IF Oberon.FromPhone() THEN Texts.Append(Oberon.Log, o) ELSE T := Texts.New(); Texts.Append(T, o); System.ShowList(T, "Music.Tool") END
  END Show;

  PROCEDURE AtEnd; BEGIN Off; Sound.Remove(Band); Sound.Remove(Played) END AtEnd;

  PROCEDURE Init;
  BEGIN Texts.OpenWriter(W); L.n := 0; now := 0; kind := None; h := -1; volume := 80; ended := FALSE; paused := FALSE; band := FALSE; tail := 0; name[0] := 0X; played := 0; task := Oberon.NewTask(Watch, 40); Oberon.Install(task); Modules.AtEnd(AtEnd)
  END Init;

BEGIN Init
END Music.
