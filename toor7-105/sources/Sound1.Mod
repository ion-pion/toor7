MODULE Sound1;  (* SOUND 1 (15 dec 2026): English edition of Sunet1 - the sound of Toor7, in Oberon: an HD Audio driver (Intel HDA, as on
     the ASUS laptop and in QEMU: -device intel-hda -device hda-output) and a 16-voice synthesizer.
     Fairies play the way they played on the phone: Screen.Note(hz, ms, volume) (Ecran.Nota in older programs) puts the note in the queue in .in (in[64] write,
     in[65] read, 32 notes [hz, ms, vol] from in[66]); the kernel's "sound" task takes them from every living fairy.
     The kernel plays too: Sound1.Note(hz, ms, vol) (e.g. at boot).
     Output: 48 kHz, 16 bits, stereo; the buffer is a ring of 8 pieces of 768 frames (16 ms each).
     Toor7-85, streams: a fairy can also play samples, as in the windows of the phone and of Fedora ("SUN2"): the kernel
     puts in[20] = SUN2 (this screen has sound) and in[23] = 48000 in every fairy; the fairy writes 16-bit samples into
     the 20 rows under its picture, a ring that ends with SUN2 and how many it has written; the kernel takes them as the
     card plays (in[21] taken, in[22] played) and mixes them with the notes. ARIEL, the synth of Pixipogo, plays so.
     Hidden(id) tells the panels how many rows of a fairy not to show (the ring is not a picture).
     Pion & Claude, 14.12.2026 / 15.12.2026 *)

  IMPORT SYSTEM, Out, Sched1, KCube, KNet, KSound;

  CONST
    SUN2 = 1398099506;     (* "SUN2": a screen with sound / the end of a ring of samples *)
    ROWS = 20;             (* the rows under the picture that carry the samples *)
    NSTR = 4;              (* streams mixed at once *)
    NV = 16;               (* voices *)
    PIECE = 768;             (* frames in one piece *)
    NS = 8;                (* pieces in the ring: 8 x 16 ms = 128 ms *)
    RATE = 48000;
    TAB = 1024;            (* the sine *)

  VAR
    bar, sd, codec, afg, dac, pin: INTEGER;   (* registers, output descriptor, codec, nodes *)
    corb, rirb, bdl, buf, rp: INTEGER;
    works: BOOLEAN;
    sine: ARRAY TAB OF INTEGER;            (* -32767 .. 32767 *)
    vfreq, vphase, vstep, vleft, vtotal, vvol, vdelay: ARRAY NV OF INTEGER;   (* vint: frames until it starts *)   (* phase in 1/65536 of the table *)
    filledPiece: INTEGER;                    (* the last half written *)
    visited: ARRAY 256 OF BOOLEAN;
    notes: INTEGER;                          (* how many notes have been played *)
    sBase, sLen, sTaken, sWritten, sIn: ARRAY 4 OF INTEGER;   (* the streams of this piece: ring, its length, in *)
    nStreams, underruns: INTEGER;

  (* ---------- registers ---------- *)
  PROCEDURE R32(o: INTEGER): INTEGER; BEGIN RETURN SYSTEM.GET32(bar + o) END R32;
  PROCEDURE W32(o, v: INTEGER); BEGIN SYSTEM.PUT32(bar + o, v) END W32;
  PROCEDURE R16(o: INTEGER): INTEGER; BEGIN RETURN SYSTEM.GET16(bar + o) END R16;
  PROCEDURE W16(o, v: INTEGER); BEGIN SYSTEM.PUT16(bar + o, v) END W16;
  PROCEDURE R8(o: INTEGER): INTEGER; BEGIN RETURN SYSTEM.GET8(bar + o) END R8;
  PROCEDURE W8(o, v: INTEGER); BEGIN SYSTEM.PUT8(bar + o, v) END W8;

  PROCEDURE Works*(): BOOLEAN; BEGIN RETURN works END Works;
  PROCEDURE Notes*(): INTEGER; BEGIN RETURN notes END Notes;

  PROCEDURE Pci(b, s, f, reg: INTEGER): INTEGER;
  BEGIN SYSTEM.OUT32(0CF8H, LSL(1, 31) + b * 65536 + s * 2048 + f * 256 + reg)
    RETURN SYSTEM.IN32(0CFCH)
  END Pci;

  PROCEDURE PciWrite(b, s, f, reg, v: INTEGER);
  BEGIN SYSTEM.OUT32(0CF8H, LSL(1, 31) + b * 65536 + s * 2048 + f * 256 + reg); SYSTEM.OUT32(0CFCH, v)
  END PciWrite;

  PROCEDURE Asteapta(ms: INTEGER);
    VAR t: INTEGER;
  BEGIN t := KNet.Ms(); WHILE KNet.Ms() - t < ms DO KNet.Sleep(1) END
  END Asteapta;

  PROCEDURE Aligned(n: INTEGER): INTEGER;   (* zeroed memory, aligned to 128 bytes *)
    VAR a, i: INTEGER;
  BEGIN
    KNet.Lock; a := KCube.Alloc(n + 128); KNet.Unlock;
    IF a # 0 THEN a := (a + 127) DIV 128 * 128; FOR i := 0 TO n - 1 BY 4 DO SYSTEM.PUT32(a + i, 0) END END
    RETURN a
  END Aligned;

  (* ---------- commands to the codec: CORB / RIRB ---------- *)
  PROCEDURE Cmd(nid, verb: INTEGER): INTEGER;   (* 20-bit verb; the answer or -1 *)
    VAR wp, t, w, r: INTEGER;
  BEGIN
    wp := (R16(48H) + 1) MOD 256;
    SYSTEM.PUT32(corb + wp * 4, codec * 10000000H + nid * 100000H + verb);
    W16(48H, wp);
    t := KNet.Ms(); r := -1;
    REPEAT w := R16(58H) MOD 256 UNTIL (w # rp) OR (KNet.Ms() - t > 50);
    IF w # rp THEN rp := (rp + 1) MOD 256; r := SYSTEM.GET32(rirb + rp * 8) END;
    W8(5DH, 5)   (* RIRBSTS: clear "response received" (otherwise some cards, and QEMU, stop) *)
    RETURN r
  END Cmd;

  PROCEDURE Do(nid, verb: INTEGER);   (* a command whose answer we do not need *)
    VAR x: INTEGER;
  BEGIN x := Cmd(nid, verb)
  END Do;

  PROCEDURE Param(nid, p: INTEGER): INTEGER; BEGIN RETURN Cmd(nid, 0F0000H + p) END Param;
  PROCEDURE Kind(nid: INTEGER): INTEGER; BEGIN RETURN Param(nid, 9) DIV 100000H MOD 16 END Kind;

  PROCEDURE Link(nid, k: INTEGER): INTEGER;   (* the k-th node in the connection list *)
    VAR l, v: INTEGER;
  BEGIN
    l := Param(nid, 0EH);
    IF ODD(l DIV 128) THEN v := Cmd(nid, 0F0200H + k DIV 2 * 2) DIV LSL(1, 16 * (k MOD 2)) MOD 65536 MOD 32768
    ELSE v := Cmd(nid, 0F0200H + k DIV 4 * 4) DIV LSL(1, 8 * (k MOD 4)) MOD 256 MOD 128
    END
    RETURN v
  END Link;

  PROCEDURE Open(nid: INTEGER);   (* the amplifiers that exist: unmuted, 0 dB gain *)
    VAR c, g, w: INTEGER;
  BEGIN
    Do(nid, 70500H);   (* D0 *)
    w := Param(nid, 9);
    IF ODD(w DIV 4) THEN   (* has an output amplifier *)
      IF ODD(w DIV 8) THEN c := Param(nid, 12H) ELSE c := Param(afg, 12H) END;
      g := c MOD 128; IF g = 0 THEN g := c DIV 256 MOD 128 END;
      Do(nid, 3B000H + g)   (* output, left + right *)
    END;
    IF ODD(w DIV 2) THEN   (* has an input amplifier *)
      IF ODD(w DIV 8) THEN c := Param(nid, 0DH) ELSE c := Param(afg, 0DH) END;
      g := c MOD 128;
      Do(nid, 37000H + g)    (* input 0, left + right *)
    END
  END Open;

  PROCEDURE Path(nid, depth: INTEGER): BOOLEAN;   (* from nid down to an output converter (DAC) *)
    VAR n, k, c, t: INTEGER; ok: BOOLEAN;
  BEGIN ok := FALSE;
    IF (nid > 0) & (nid < 256) & ~visited[nid] & (depth < 6) THEN
      visited[nid] := TRUE; t := Kind(nid);
      IF t = 0 THEN dac := nid; Open(nid); ok := TRUE
      ELSIF (t = 2) OR (t = 3) OR (t = 4) THEN
        n := Param(nid, 0EH) MOD 128; k := 0;
        WHILE ~ok & (k < n) DO
          c := Link(nid, k);
          IF Path(c, depth + 1) THEN ok := TRUE; Do(nid, 70100H + k); Open(nid) END;
          INC(k)
        END
      END
    END
    RETURN ok
  END Path;

  PROCEDURE Hexa(x: INTEGER);
    VAR i, d: INTEGER;
  BEGIN FOR i := 7 TO 0 BY -1 DO d := x DIV LSL(1, i * 4) MOD 16; IF d < 10 THEN Out.Char(CHR(48 + d)) ELSE Out.Char(CHR(55 + d)) END END
  END Hexa;

  PROCEDURE Hexa4(x: INTEGER);   (* 4 digits, as the PCI lists write them *)
    VAR i, d: INTEGER;
  BEGIN FOR i := 3 TO 0 BY -1 DO d := x DIV LSL(1, i * 4) MOD 16; IF d < 10 THEN Out.Char(CHR(48 + d)) ELSE Out.Char(CHR(87 + d)) END END
  END Hexa4;

  PROCEDURE Codec(): BOOLEAN;   (* finds the AFG, an output pin and its path down to a DAC *)
    VAR s, n, i, nid, kind, cfg, dev, sp: INTEGER; ok: BOOLEAN;
  BEGIN
    afg := 0; s := Param(0, 4);
    n := s MOD 256; s := s DIV 65536 MOD 256;
    FOR i := s TO s + n - 1 DO IF Param(i, 5) MOD 256 = 1 THEN afg := i END END;
    ok := FALSE;
    IF afg # 0 THEN
      Do(afg, 70500H); Asteapta(10);
      s := Param(afg, 4); n := s MOD 256; s := s DIV 65536 MOD 256;
      (* first the speaker, then the headphones, then line out *)
      FOR kind := 0 TO 2 DO
        IF kind = 0 THEN sp := 1 ELSIF kind = 1 THEN sp := 2 ELSE sp := 0 END;
        FOR nid := s TO s + n - 1 DO
          IF ~ok & (Kind(nid) = 4) & ODD(Param(nid, 0CH) DIV 16) THEN
            cfg := Cmd(nid, 0F1C00H); dev := cfg DIV 100000H MOD 16;
            IF (cfg DIV 40000000H MOD 4 # 1) & (dev = sp) THEN
              FOR i := 0 TO 255 DO visited[i] := FALSE END;
              IF Path(nid, 0) THEN
                ok := TRUE; pin := nid;
                IF sp = 2 THEN Do(nid, 707C0H) ELSE Do(nid, 70740H) END;   (* output enabled (+ the headphone amplifier) *)
                Do(nid, 70C02H)                       (* EAPD *)
              END
            END
          END
        END
      END
    END
    RETURN ok
  END Codec;

  (* ---------- synthesis ---------- *)
  PROCEDURE Sine;
    VAR i, k: INTEGER; x, t, s, x2: REAL;
  BEGIN
    FOR i := 0 TO TAB - 1 DO
      x := FLT(i) * 6.28318530717958647 / FLT(TAB);
      IF x > 3.14159265358979 THEN x := x - 6.28318530717958647 END;
      x2 := x * x; t := x; s := x;
      FOR k := 1 TO 10 DO t := -t * x2 / FLT((2 * k) * (2 * k + 1)); s := s + t END;
      sine[i] := FLOOR(s * 32000.0)
    END
  END Sine;

  PROCEDURE NoteAfter*(hz, ms, vol, after: INTEGER);   (* starts after "after" ms *)
    VAR i, k: INTEGER;
  BEGIN
    IF (hz > 15) & (hz < 20000) & (ms > 0) THEN
      IF vol < 0 THEN vol := 0 ELSIF vol > 100 THEN vol := 100 END;
      k := 0; FOR i := 1 TO NV - 1 DO IF vleft[i] + vdelay[i] < vleft[k] + vdelay[k] THEN k := i END END;   (* the freest voice *)
      vfreq[k] := hz; vphase[k] := 0; vstep[k] := hz * 1398 + hz * 13 DIV 100;   (* hz * TAB * 65536 / RATE *)
      IF after < 0 THEN after := 0 END; vdelay[k] := after * (RATE DIV 1000);
      vtotal[k] := ms * (RATE DIV 1000); vleft[k] := vtotal[k]; vvol[k] := vol;
      INC(notes)
    END
  END NoteAfter;

  PROCEDURE Note*(hz, ms, vol: INTEGER);
  BEGIN NoteAfter(hz, ms, vol, 0)
  END Note;

  PROCEDURE Ring(id: INTEGER; VAR base, len: INTEGER): BOOLEAN;   (* the ring of samples of fairy id, if it has one *)
    VAR fb, w, h: INTEGER; ok: BOOLEAN;
  BEGIN ok := FALSE; fb := KSound.FairyFb(id);
    IF fb # 0 THEN
      w := SYSTEM.GET32(fb + 4); h := SYSTEM.GET32(fb + 8);
      IF (w > 8) & (w <= 8192) & (h > ROWS) & (h <= 8192) THEN
        base := fb + 32 + 4 * ((h - ROWS) * w); len := ROWS * w - 2;
        ok := SYSTEM.GET32(base + 4 * len) = SUN2
      END
    END
    RETURN ok
  END Ring;

  PROCEDURE Hidden*(id: INTEGER): INTEGER;   (* rows of fairy id the panels do not show: its ring of samples *)
    VAR b, l, r: INTEGER;
  BEGIN r := 0; IF works & (id >= 0) & (id < 64) & Ring(id, b, l) THEN r := ROWS END
    RETURN r
  END Hidden;

  PROCEDURE Streams;   (* which fairies have samples for this piece *)
    VAR id, a, b, l: INTEGER;
  BEGIN nStreams := 0;
    FOR id := 0 TO 63 DO
      IF (nStreams < NSTR) & Sched1.Alive(id) THEN
        a := KSound.FairyIn(id);
        IF (a # 0) & Ring(id, b, l) THEN
          sBase[nStreams] := b; sLen[nStreams] := l; sIn[nStreams] := a;
          sWritten[nStreams] := SYSTEM.GET32(b + 4 * (l + 1)); sTaken[nStreams] := SYSTEM.GET32(a + 84);
          IF (sWritten[nStreams] - sTaken[nStreams] > l) OR (sWritten[nStreams] - sTaken[nStreams] < 0) THEN
            sTaken[nStreams] := sWritten[nStreams]   (* a new ring, or one we fell behind: start from where it is *)
          END;
          INC(nStreams)
        END
      END
    END
  END Streams;

  PROCEDURE Fill(j: INTEGER);   (* part j of the buffer *)
    VAR f, v, s, a, e, adr, phase, k: INTEGER;
  BEGIN
    adr := buf + j * PIECE * 4;
    Streams;
    FOR f := 0 TO PIECE - 1 DO
      s := 0;
      FOR k := 0 TO nStreams - 1 DO   (* the samples of the fairies *)
        IF sTaken[k] - sWritten[k] < 0 THEN
          s := s + SYSTEM.GET32(sBase[k] + 4 * (sTaken[k] MOD sLen[k])); INC(sTaken[k])
        ELSIF f = 0 THEN INC(underruns)
        END
      END;
      FOR v := 0 TO NV - 1 DO
        IF vdelay[v] > 0 THEN DEC(vdelay[v])
        ELSIF vleft[v] > 0 THEN
          e := vtotal[v] - vleft[v];                  (* attack 5 ms, then a linear decay, the last 20 ms at zero *)
          IF e < 240 THEN a := e * 256 DIV 240 ELSE a := 256 END;
          IF vleft[v] < 960 THEN a := a * vleft[v] DIV 960 END;
          a := a * (vtotal[v] * 2 - e) DIV (vtotal[v] * 2);
          phase := vphase[v];
          s := s + sine[phase DIV 65536 MOD TAB] * a DIV 256 * vvol[v] DIV 400;
          vphase[v] := (phase + vstep[v]) MOD (TAB * 65536);
          DEC(vleft[v])
        END
      END;
      IF s > 32767 THEN s := 32767 ELSIF s < -32767 THEN s := -32767 END;
      IF s < 0 THEN s := s + 65536 END;
      SYSTEM.PUT32(adr + f * 4, s * 65537)   (* left = right *)
    END;
    FOR k := 0 TO nStreams - 1 DO   (* taken = played: the fairy writes ahead of it *)
      SYSTEM.PUT32(sIn[k] + 84, sTaken[k]); SYSTEM.PUT32(sIn[k] + 88, sTaken[k]); SYSTEM.PUT32(sIn[k] + 96, underruns)
    END
  END Fill;

  PROCEDURE FromFairies;   (* the notes put by the fairies with Screen.Note *)
    VAR id, a, w, r, q: INTEGER;
  BEGIN
    FOR id := 0 TO 63 DO
      IF Sched1.Alive(id) THEN
        a := KSound.FairyIn(id);
        IF a # 0 THEN
          SYSTEM.PUT32(a + 80, SUN2); SYSTEM.PUT32(a + 92, RATE);   (* in[20], in[23]: this screen has sound, 48 kHz *)
          w := SYSTEM.GET32(a + 256); r := SYSTEM.GET32(a + 260);
          IF (w - r > 32) OR (w - r < 0) THEN r := w END;
          WHILE r # w DO
            q := a + (66 + r MOD 32 * 3) * 4;
            Note(SYSTEM.GET32(q), SYSTEM.GET32(q + 4), SYSTEM.GET32(q + 8));
            INC(r)
          END;
          SYSTEM.PUT32(a + 260, r)
        END
      END
    END
  END FromFairies;

  (* ---------- start ---------- *)
  PROCEDURE Begin(): BOOLEAN;   (* the card at bar: reset, codecs, a path to a speaker, the ring of samples; TRUE if it plays *)
    VAR s, f, t, gcap, iss: INTEGER; ok: BOOLEAN;
  BEGIN
    ok := FALSE;
    W32(8, 0); t := KNet.Ms(); WHILE ODD(R32(8)) & (KNet.Ms() - t < 100) DO END;   (* reset *)
    W32(8, 1); t := KNet.Ms(); WHILE ~ODD(R32(8)) & (KNet.Ms() - t < 100) DO END;
    Asteapta(5);
    s := R16(0EH);
    IF (s = 0FFFFH) OR (s MOD 32768 = 0) THEN Out.String("Sound1: no codec"); Out.Ln
    ELSE
      (* CORB: 256 commands, RIRB: 256 answers *)
      IF corb = 0 THEN corb := Aligned(1024); rirb := Aligned(2048) END;
      W8(4CH, 0); W8(5CH, 0);
      W32(40H, corb); W32(44H, 0); W8(4EH, 2);
      W16(4AH, 8000H); Asteapta(1); W16(4AH, 0); W16(48H, 0);
      W32(50H, rirb); W32(54H, 0); W8(5EH, 2); W16(58H, 8000H); W16(5AH, 255); rp := 0;
      W8(4CH, 2); W8(5CH, 2);
      codec := 0;
      WHILE ~ok & (codec < 15) DO   (* Toor7-88: every codec of the card, not only the first *)
        IF ODD(s DIV LSL(1, codec)) & Codec() THEN ok := TRUE ELSE INC(codec) END
      END;
      IF ok THEN
        gcap := R16(0); iss := gcap DIV 256 MOD 16; sd := 80H + iss * 20H;   (* the first output descriptor *)
        bdl := Aligned(NS * 16); buf := Aligned(NS * PIECE * 4);
        FOR f := 0 TO NS - 1 DO
          SYSTEM.PUT32(bdl + f * 16, buf + f * PIECE * 4); SYSTEM.PUT32(bdl + f * 16 + 4, 0);
          SYSTEM.PUT32(bdl + f * 16 + 8, PIECE * 4); SYSTEM.PUT32(bdl + f * 16 + 12, 0)
        END;
        W8(sd, 1); Asteapta(1); W8(sd, 0); Asteapta(1);   (* reset the descriptor *)
        W32(sd + 18H, bdl); W32(sd + 1CH, 0);
        W32(sd + 8, NS * PIECE * 4); W16(sd + 0CH, NS - 1); W16(sd + 12H, 11H);   (* 48 kHz, 16 bits, 2 channels *)
        W8(sd + 2, 10H);   (* stream 1 *)
        Do(dac, 20000H + 11H); Do(dac, 70610H);   (* the same format; stream 1, channel 0 *)
        FOR f := 0 TO NS - 1 DO Fill(f) END; filledPiece := 0;   (* the next piece to write *)
        W8(sd, 2);   (* RUN *)
        Out.String("Sound1: codec "); Out.Int(codec, 0); Out.String(", pin "); Out.Int(pin, 0);
        Out.String(" <- DAC "); Out.Int(dac, 0); Out.String(", 48 kHz stereo"); Out.Ln
      ELSE
        W8(4CH, 0); W8(5CH, 0);   (* this card stays quiet: no more reading and writing in our memory *)
        Out.String("Sound1: no path to the speaker found"); Out.Ln
      END
    END
    RETURN ok
  END Begin;

  PROCEDURE Card(): BOOLEAN;   (* Toor7-88: all the HD Audio cards, until one has a speaker. The laptop has two: the first is
                                  the HDMI of the graphics chip (1002:9840), the speaker is on the second *)
    VAR b, s, f, id, cls, v, n: INTEGER; ok: BOOLEAN;
  BEGIN
    ok := FALSE; n := 0; corb := 0; rirb := 0;
    FOR b := 0 TO 7 DO FOR s := 0 TO 31 DO FOR f := 0 TO 7 DO
      IF ~ok THEN
        id := Pci(b, s, f, 0);
        IF (id # -1) & (id MOD 65536 # 0FFFFH) THEN
          cls := Pci(b, s, f, 8) DIV 256;   (* class, subclass, interface *)
          IF cls DIV 256 = 0403H THEN
            INC(n);
            Out.String("Sound1: HD Audio card "); Hexa4(id MOD 65536); Out.String(":"); Hexa4(id DIV 65536 MOD 65536); Out.Ln;
            v := Pci(b, s, f, 10H); bar := v - v MOD 16;
            IF (v MOD 8 = 4) & (Pci(b, s, f, 14H) # 0) THEN Out.String("Sound1: its registers are above 4 GB"); Out.Ln
            ELSIF bar # 0 THEN
              PciWrite(b, s, f, 4, Pci(b, s, f, 4) MOD 65536 DIV 8 * 8 + 6);   (* memory + bus master, no INTx *)
              IF id MOD 65536 = 1022H THEN   (* AMD: its reads see the processor's cache (register 42H, bits 0..2 = 2) *)
                v := Pci(b, s, f, 40H); PciWrite(b, s, f, 40H, v - v DIV 65536 MOD 8 * 65536 + 2 * 65536)
              END;
              ok := Begin()
            END
          END
        END
      END
    END END END;
    IF n = 0 THEN Out.String("Sound1: no HD Audio card"); Out.Ln END
    RETURN ok
  END Card;

  PROCEDURE Run*;   (* the kernel's "sound" task *)
    VAR pos, j, t0, k: INTEGER;
  BEGIN
    Sine;
    works := Card();
    IF works THEN   (* C E G C: Toor7 has started (after the boot-time loading, which stops the tasks, is over) *)
      t0 := KNet.Ms(); WHILE KNet.Ms() - t0 < 2500 DO FromFairies; pos := R32(sd + 4); j := pos DIV (PIECE * 4) MOD NS;
        WHILE filledPiece # j DO Fill(filledPiece); filledPiece := (filledPiece + 1) MOD NS END; KNet.Sleep(5) END;
      NoteAfter(523, 180, 8, 0); NoteAfter(659, 180, 8, 150); NoteAfter(784, 180, 8, 300); NoteAfter(1047, 500, 8, 450)   (* Toor7-99: softly, 8 instead of 60 *)
    END;
    WHILE works DO
      FromFairies;
      pos := R32(sd + 4);   (* where the card is playing *)
      j := pos DIV (PIECE * 4) MOD NS;   (* the piece being played now; I write the ones before it *)
      WHILE filledPiece # j DO Fill(filledPiece); filledPiece := (filledPiece + 1) MOD NS END;
      KNet.Sleep(5)
    END;
    Sched1.Exit
  END Run;

BEGIN works := FALSE; notes := 0; nStreams := 0; underruns := 0
END Sound1.
