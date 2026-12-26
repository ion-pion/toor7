MODULE Synth9;  (* SYNTH Z7 9g (26 Dec 2026, Toor7-105): for the synth written as text (SynthT1): every number of the sound can be given as it is, in ms and Hz (Get, Set,
     GetO, SetO), an oscillator can sound at a multiple of the note, a wave of noise, the fade of a held note, the vibrato over all of them; notes of any
     frequency that last as long as their key (Press, Let); a song given note by note (EvClear, EvAdd, EvDone, PlayEv). The screens below stay as they were.
   SYNTH Z7 9f (24 Dec 2026, Toor7-97): the colours of Byz7.
   SYNTH Z7 9e (24 Dec 2026, Toor7-96): on a screen of 800 x 600 (seen on the laptop) SILENCE and VOLUME stood over the note and its Hz.
   SYNTH Z7 9d (21 Dec 2026, Toor7-85): on Toor7 the kernel plays the ring (bare metal), and when a
     frame comes late (a slow laptop: a few frames a second) the card would run dry; so when the underruns (in[24]) grow,
     the synth writes further ahead (50 ms up to 450 ms), and it may fill the whole ring in one frame.
   SYNTH Z7 9c (21 Dec 2026, Toor7-83): fits short screens (a laptop, a window on Fedora).
     Pion: "sintu nu e pozitionat corect si lipseste sunetul". The piano went down to y = 796, past H: on a 1280 x 720
     window it was cut and it drew over the rows under H, which carry the sound - so the sound became a buzz. Now the
     grid and the piano shrink to fit H, VOLUME and SILENCE go up beside the note, the SEQ steps shrink too, and
     nothing is ever drawn below H (Rect and Write clip there). On a tall phone screen nothing changes.
   SYNTH Z7 9b (27 Nov 2026, Pixipogo 53, file Synth9b.Mod): voices for the games. English names and comments since 15.12.2026.
     Pion: "did you use the synth for the sounds? it does not quite seem so". It was the synth, but NoteHz had one voice
     for all of Tor7: the bass of the second track silenced the melody in the same moment and took its pitch.
     NoteHzV(f, ms, voice) gives the games 4 voices of their own (each one with its own end), so a melody and a bass
     sound together, with the sound set at SOUND. LoadSound(n) takes only the sound (S and O) of the saved place n
     (SynthZ7-n.txt), without its notes, so a game can play with a sound you made.
   SYNTH Z7 9 (11 Nov 2026): NoteHz(f, ms) plays any frequency (for the Tor7 processor: NOTE and PLAYC).
   SYNTH Z7 8 (11 Nov 2026): Pion: "I want everything in English". All screen text is now English.
     New for the Cubicum N shell:
       Rescan; Slot(n) notes in slot n (-1 = empty); SlotMs(n); PlaySlot(n); Stop; SetLoop(b); Looping();
       SetInOrder(b); InOrder(); Note(x, y, z, ms) plays one node of the cube; Freq(x, y, z); Rate(); Latency()
   SYNTH Z7 7 (11 nov 2026): the synth plus the PLAYER for Cubicum N (piece 2).
       Synth9.EnterPlayer                 when you enter the player (reads the 7 places)
       Synth9.Player(pressed, x, y)       a frame of the player; TRUE = X (back into the cube)
       Synth9.Place()                     which place the player plays now (0 = none)
     You touch a place: it loads it (and its sound) and plays it. LOOP repeats it; IN ORDER goes to the next full place.
     The music goes on in the cube too.
   SYNTH Z7 6 (10 nov 2026), Pion: "when I open this window (SOUND) it makes a continuous noise".
     The cause: on the phone the screen is shorter than we thought, and the last rows of SOUND (GAPS and the text below it)
     were drawn over the rows where the sound lives. The crackle of the controls in Synth 2, 3 and 4 came from there too.
     Now the SOUND tab fits its rows to the height of the screen and nothing is drawn below H.
   SYNTH Z7 5 (10 nov 2026): the same synth, but as a MODULE for Cubicum N (Pion: "we make a new cubicum
     as a separate app ... in pieces"). It no longer has its own loop: Cubicum calls
       Synth9.Start                         once, after the window exists
       Synth9.Sound                         every frame, wherever you are (the sequence and the playback play in the cube too)
       Synth9.Frame(pressed, x, y)          when the synth has the screen; TRUE = X was pressed (back into the cube)
       Synth9.Playing()                     TRUE while the sequence or the playback runs
   SYNTH Z7 4 (10 nov 2026), Pion: "I want to move the html into oberon ... stand alone ... to compile it
     with byz7 ... let's make it with an organ sound". It is cubicum_keyboard_recorder.html (Cubicum Synth) written in Oberon (OLL):
     the program computes all the sound, sample by sample, and the window only plays it. A note lasts as long as your finger.
     It needs the window with flowing sound, ecran-sunet2.dex (with another one the program works, but is silent and tells you).
     Synth 2 against 1 (Pion: "it crackles badly and the sound has about half a second of delay"): it runs at the rate of the
     sound card (usually 48000) and by its clock, with a small lead you choose at SOUND (AHEAD, in ms): lower it until
     the gaps start (the number next to it grows = it crackles), then raise it a little.
       KEYS:  the Z7 grid (X = 0..6, Y = 2..0) for the chosen Z layer, the piano C3..C5, the wave on the screen.
       SOUND: 7 oscillators (on, wave form, detune in cents, volume), the filter (LP / HP / BP, cutoff, resonance),
              attack and release (FIB7: 8 13 21 34 55 89 144 ms), LFO (vibrato on OSC1), the echo (Pisano 7), the volume.
       SEQ:   64 steps, PLAY / ROW / FIB / RST, BPM, the chosen step: X Y Z and MUTE.
       REC:   you record what you play (and the sequence), listen, LOOP, delete.
     The frequency of a node, as in the HTML: 20 Hz * 1000^((x + 7y + 49z) / 342) * (1 + 0.05 (x + y + z)).
     Against the HTML: every oscillator enters the filter with its own volume; the presets and saving to a file are not there yet.
     Synth 3 against 2 (Pion: "it still crackles only when I go to the sound window"): what you change at SOUND no longer jumps
     at once, it glides in a few thousandths of a second (the volumes, the filter, the echo, the oscillators turned on and off).
     Synth 4 against 3 (Pion: "the recording is only decoration ... I would like it to save too"): at REC, SAVE and LOAD,
     7 places. The file is text, in Download (SynthZ7-1.txt .. SynthZ7-7.txt): the sound (the S and O rows) and the notes
     (N start x y z duration, in thousandths of a second). A player or a game can play it later, with the same synth.
     If the app may not write in Download, it puts it in its own folder and tells you.
       ollapk Synth4.Mod "Synth Z7 4"     (with the window ecran-gl3-sunet2.dex or ecran-sunet2.dex in the tools)
     Pion & Claude, 10.11.2026 *)

  IMPORT Screen, Clock, Math, File, Graphics1;

  CONST
    ROWS = 20; SIGN = 1398099506;                 (* "SUN2": the sign of the window with sound *)
    NV = 8; NO = 7; LE = 32768;                      (* voices, oscillators, the length of the echo *)
    MaxEv = 4000;
    idFinger = 1; idSeq = 3; idShell = 5; idTor = 6; idPlay = 1000; idKeys = 7000; idGame = 9000;   (* idJoc .. idJoc + 3: the voices of the games *)
    tKeys = 0; tSound = 1; tSeq = 2; tRec = 3;

  TYPE Source* = PROCEDURE (): INTEGER;

  VAR beats*: INTEGER;   (* Toor7-105: the tempo of the song in a place (SynthT1); 0 = it has none *)
    aside: INTEGER;   (* Toor7-99: the player stands in the middle of a wide screen *)
    level: REAL; vLev: ARRAY NV OF REAL;   (* Toor7-99: how loud a voice is, 1.0 = as before *)
    extra: Source; hasExtra: BOOLEAN;
    W, H, fw, y0, ring, written: INTEGER; withSound: BOOLEAN;
    rowH, pianoH, blackH: INTEGER;                   (* 9c: the grid row and the piano, fitted to H *)
    seenUnder: INTEGER;                              (* 9d: the underruns already seen *)
    SR, aheadMs: INTEGER; srR: REAL;                 (* the rate of the sound card; how many ms I run ahead of it *)
    (* the kind of sound *)
    oOn: ARRAY NO OF BOOLEAN; oWave, oDetune, oVol: ARRAY NO OF INTEGER;
    fType, cutI, res, atkI, relI, lfo, dlyStep, fbk, mix, vol: INTEGER;
    fib7, pisano, cutHz: ARRAY 16 OF INTEGER;
    (* the voices *)
    vState, vId, vX, vY, vZ: ARRAY NV OF INTEGER;    (* 0 = free, 1 = sounding, 2 = fading *)
    vF, vEnv, vStep, vZ1, vZ2: ARRAY NV OF REAL;
    vPhase: ARRAY NV, NO OF REAL;
    oStep: ARRAY NO OF REAL;                          (* 2^(detune / 1200) *)
    b0, b1, b2, a1, a2, gain, atkStep, lfoPhase: REAL;          (* the targets: where the sound wants to get *)
    nb0, nb1, nb2, na1, na2, nGain, nVol, nFb, nWet, nDry, nLen, tLen: REAL;   (* where it is now: it glides towards the targets *)
    oG: ARRAY NO OF REAL;                            (* the current volume of every oscillator (0 = off) *)
    k5, k20, k50: REAL;                              (* how fast it glides: in 5, 20, 50 ms *)
    echo: ARRAY LE OF REAL; echoW: INTEGER; echoFb, echoWet, echoDry: REAL;
    wave: ARRAY 512 OF INTEGER; waveW: INTEGER;
    gameOff: ARRAY 4 OF INTEGER; onlySound: BOOLEAN;   (* when the voices of the games stop; LoadSound reads only the sound *)
    (* the note shown *)
    nx, ny, nz: INTEGER; nf: REAL; nSounds: BOOLEAN;
    (* the piano *)
    pX, pY, pZ: ARRAY 25 OF INTEGER;
    (* the sequence *)
    sX, sY, sZ: ARRAY 64 OF INTEGER; sMute: ARRAY 64 OF BOOLEAN;
    seqRuns: BOOLEAN; seqPos, seqNow, seqChosen, bpm, seqNext: INTEGER;
    (* the recording: the time in samples *)
    evT, evX, evY, evZ, evId: ARRAY MaxEv OF INTEGER; evOn: ARRAY MaxEv OF BOOLEAN; evF: ARRAY MaxEv OF REAL;   (* evF: any frequency; 0 = the node evX evY evZ *)
    xAtk, xRel, xCut, xDly, xDeep, xFade: INTEGER; xStay, kFade: REAL; oMul: ARRAY NO OF REAL; vTop: ARRAY NV OF BOOLEAN; exact: BOOLEAN; rnd: INTEGER;   (* Toor7-105: ms, ms, Hz, ms, cents, ms (-1 = the old steps); what stays of a held note; the loop has no gap *)
    nEv, recState, recStart, recDur, pbStart, pbI: INTEGER; loop: BOOLEAN;   (* recState: 0 nothing, 1 recording, 2 playing back *)
    (* the screen and the finger *)
    tab, zLayer, keyDown, held, seed: INTEGER;
    ap, apBefore, hit, dirty: BOOLEAN; mx, my: INTEGER;
    bgc, panel, gold, white, grey, violet, cyan, red, green, black, ivory: INTEGER;   (* white: the letters, gold as in Byz7 since 9f; ivory: the keys of the piano *)
    t: ARRAY 64 OF CHAR; tn: INTEGER;
    leave, started: BOOLEAN; rh: INTEGER;            (* the height of a row with a slider *)
                                    (* X: back into the cube *)
    nextAsked: BOOLEAN; shOff, torOff: INTEGER;                   (* when the shell's note ends (in samples; 0 = none) *)
                                      (* Sound asked for the next place (NextPlace starts it) *)
    place, message: INTEGER;                             (* the chosen save place (1..7); what happened at the last save / load *)
    nr: ARRAY 12 OF INTEGER;                         (* the numbers on a row read *)
    (* the player *)
    plPlace: INTEGER; plInOrder, plNext: BOOLEAN;           (* the place that plays; in order; the next one must be started *)
    plNote, plMs: ARRAY 8 OF INTEGER;                 (* for every place: how many notes (-1 = empty), how many ms *)

  (* ---------- text ---------- *)

  PROCEDURE Clr;
  BEGIN tn := 0; t[0] := 0X
  END Clr;

  PROCEDURE Ad(s: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN
    i := 0;
    WHILE (i < LEN(s)) & (s[i] # 0X) & (tn < 62) DO t[tn] := s[i]; INC(tn); INC(i) END;
    t[tn] := 0X
  END Ad;

  PROCEDURE AdN(n: INTEGER);
    VAR d: ARRAY 12 OF CHAR; k: INTEGER;
  BEGIN
    IF n < 0 THEN Ad("-"); n := -n END;
    k := 0;
    REPEAT d[k] := CHR(ORD("0") + n MOD 10); n := n DIV 10; INC(k) UNTIL n = 0;
    WHILE (k > 0) & (tn < 62) DO DEC(k); t[tn] := d[k]; INC(tn) END;
    t[tn] := 0X
  END AdN;

  PROCEDURE AdHz(f: REAL);   (* 440.0 HZ or 4.40 KHZ *)
    VAR n: INTEGER;
  BEGIN
    IF f < 1000.0 THEN n := FLOOR(f * 10.0 + 0.5); AdN(n DIV 10); Ad("."); AdN(n MOD 10); Ad(" HZ")
    ELSE n := FLOOR(f / 10.0 + 0.5); AdN(n DIV 100); Ad("."); AdN(n MOD 100 DIV 10); AdN(n MOD 10); Ad(" KHZ")
    END
  END AdHz;

  PROCEDURE AdNote(f: REAL);   (* the name of the nearest note: A4, C+3 (+ = sharp) *)
    VAR m, s: INTEGER;
  BEGIN
    m := FLOOR(69.0 + 12.0 * Math.ln(f / 440.0) / Math.ln(2.0) + 0.5);
    IF m < 0 THEN m := 0 END;
    s := m MOD 12;
    IF s = 0 THEN Ad("C") ELSIF s = 1 THEN Ad("C+") ELSIF s = 2 THEN Ad("D") ELSIF s = 3 THEN Ad("D+")
    ELSIF s = 4 THEN Ad("E") ELSIF s = 5 THEN Ad("F") ELSIF s = 6 THEN Ad("F+") ELSIF s = 7 THEN Ad("G")
    ELSIF s = 8 THEN Ad("G+") ELSIF s = 9 THEN Ad("A") ELSIF s = 10 THEN Ad("A+") ELSE Ad("B")
    END;
    AdN(m DIV 12 - 1)
  END AdNote;

  PROCEDURE Rect(x, y, l, h, c: INTEGER);   (* 9c: never below H - the rows under H carry the sound *)
  BEGIN x := x + aside; IF y + h > H THEN h := H - y END; IF h > 0 THEN Graphics1.Rect(x, y, l, h, c) END
  END Rect;

  PROCEDURE Write(x, y, m, c: INTEGER);   (* the text gathered in t, from x *)
  BEGIN IF y + 7 * m <= H THEN Graphics1.Text(x + aside, y, t, m, c) END
  END Write;

  PROCEDURE WriteC(cx, y, m, c: INTEGER);   (* centred on cx *)
  BEGIN IF y + 7 * m <= H THEN Graphics1.Text(cx + aside - tn * 3 * m, y, t, m, c) END
  END WriteC;

  (* ---------- the sound ---------- *)

  PROCEDURE Hz(x, y, z: INTEGER): REAL;
  BEGIN RETURN 20.0 * Math.exp(FLT(x + 7 * y + 49 * z) / 342.0 * Math.ln(1000.0)) * (1.0 + 0.05 * FLT(x + y + z))
  END Hz;

  PROCEDURE HzBase(x, y, z: INTEGER): REAL;
  BEGIN RETURN 20.0 * Math.exp(FLT(x + 7 * y + 49 * z) / 342.0 * Math.ln(1000.0))
  END HzBase;

  PROCEDURE Adjust;   (* after any change at SOUND: the filter, the gain, the attack, the echo, the detunes *)
    VAR i, n, pv: INTEGER; w0, al, c, s, a0, q, dt: REAL;
  BEGIN
    n := 0;
    FOR i := 0 TO NO - 1 DO
      IF oOn[i] THEN INC(n) END;
      oStep[i] := Math.exp(FLT(oDetune[i]) / 1200.0 * Math.ln(2.0)) * oMul[i]
    END;
    IF n = 0 THEN n := 1 END;
    gain := 0.7 / Math.sqrt(FLT(n));
    q := FLT(cutHz[cutI]); IF xCut > 0 THEN q := FLT(xCut) END; IF q > 0.45 * srR THEN q := 0.45 * srR END;
    w0 := 6.283185307179586 * q / srR; c := Math.cos(w0); s := Math.sin(w0);
    IF fType = 2 THEN al := s / (2.0 * FLT(res))                                   (* BP: Q as it is *)
    ELSE al := s / (2.0 * Math.exp(FLT(res) / 20.0 * Math.ln(10.0)))             (* LP, HP: Q in dB, as in the browser *)
    END;
    a0 := 1.0 + al;
    IF fType = 0 THEN b0 := (1.0 - c) / 2.0 / a0; b1 := (1.0 - c) / a0; b2 := b0
    ELSIF fType = 1 THEN b0 := (1.0 + c) / 2.0 / a0; b1 := -(1.0 + c) / a0; b2 := b0
    ELSE b0 := al / a0; b1 := 0.0; b2 := -al / a0
    END;
    a1 := -2.0 * c / a0; a2 := (1.0 - al) / a0;
    dt := FLT(fib7[atkI]) / 1000.0; IF dt > 0.02 THEN dt := 0.02 END; IF xAtk > 0 THEN dt := FLT(xAtk) / 1000.0 END;
    IF xFade > 0 THEN kFade := 1.0 - Math.exp(-3.0 / (FLT(xFade) / 1000.0 * srR)) ELSE kFade := 0.0 END;
    atkStep := 1.0 / (dt * srR);
    pv := pisano[dlyStep];
    IF pv = 0 THEN dt := 0.25 ELSE dt := FLT(pv) * 0.5 / 6.0 END;
    IF xDly > 0 THEN dt := FLT(xDly) / 1000.0 END;
    tLen := dt * srR; IF tLen > FLT(LE - 4) THEN tLen := FLT(LE - 4) END;
    IF tLen < 2.0 THEN tLen := 2.0 END;
    echoFb := FLT(fbk) / 100.0; echoWet := FLT(mix) / 100.0 * 0.8; echoDry := 1.0 - FLT(mix) / 100.0 * 0.6
  END Adjust;

  PROCEDURE Hold(on: BOOLEAN; x, y, z, id: INTEGER);   (* into the recording, if I record *)
  BEGIN
    IF (recState = 1) & (nEv < MaxEv) THEN
      evT[nEv] := written - recStart; evOn[nEv] := on; evX[nEv] := x; evY[nEv] := y; evZ[nEv] := z; evId[nEv] := id; evF[nEv] := 0.0; INC(nEv)
    END
  END Hold;

  PROCEDURE Fade(id: INTEGER; fast: BOOLEAN);   (* the voice named id fades; it has no name any more *)
    VAR v: INTEGER; dt: REAL;
  BEGIN
    FOR v := 0 TO NV - 1 DO
      IF (vState[v] # 0) & (vId[v] = id) THEN
        IF fast THEN dt := 0.004
        ELSE dt := FLT(fib7[relI]) / 1000.0; IF dt > 0.3 THEN dt := 0.3 END; IF xRel > 0 THEN dt := FLT(xRel) / 1000.0 END
        END;
        vState[v] := 2; vId[v] := 0; vStep[v] := vEnv[v] / (dt * srR);
        IF vStep[v] < 0.000001 THEN vStep[v] := 0.000001 END
      END
    END
  END Fade;

  PROCEDURE NoteOn(x, y, z, id: INTEGER);
    VAR v, k, i: INTEGER;
  BEGIN
    Fade(id, TRUE);
    k := -1;
    FOR v := 0 TO NV - 1 DO IF (k < 0) & (vState[v] = 0) THEN k := v END END;
    IF k < 0 THEN   (* all taken: I take the most faded of those fading, otherwise the first *)
      FOR v := 0 TO NV - 1 DO
        IF (vState[v] = 2) & ((k < 0) OR (vEnv[v] < vEnv[k])) THEN k := v END
      END;
      IF k < 0 THEN k := 0 END
    END;
    vState[k] := 1; vId[k] := id; vX[k] := x; vY[k] := y; vZ[k] := z; vF[k] := Hz(x, y, z);
    vEnv[k] := 0.0; vZ1[k] := 0.0; vZ2[k] := 0.0; vLev[k] := level; vTop[k] := FALSE;
    FOR i := 0 TO NO - 1 DO vPhase[k, i] := 0.0 END;
    nx := x; ny := y; nz := z; nf := vF[k]; nSounds := TRUE; dirty := TRUE
  END NoteOn;

  PROCEDURE NoteOff(id: INTEGER);
  BEGIN Fade(id, FALSE); dirty := TRUE
  END NoteOff;

  PROCEDURE Silence;   (* all the voices fade quickly *)
    VAR v: INTEGER;
  BEGIN
    FOR v := 0 TO NV - 1 DO
      IF vState[v] # 0 THEN vState[v] := 2; vId[v] := 0; vStep[v] := vEnv[v] / (0.004 * srR) + 0.000001 END
    END
  END Silence;

  PROCEDURE Blep(p, dp: REAL): REAL;   (* smooths the jump of the wave (polyBLEP), so it does not buzz up high *)
    VAR r, u: REAL;
  BEGIN
    r := 0.0;
    IF p < dp THEN u := p / dp; r := u + u - u * u - 1.0
    ELSIF p > 1.0 - dp THEN u := (p - 1.0) / dp; r := u * u + u + u + 1.0
    END;
    RETURN r
  END Blep;

  PROCEDURE SeqStep;   (* the next step of the sequence (the muted ones are skipped) *)
    VAR tryDir: INTEGER;
  BEGIN
    tryDir := 0;
    WHILE sMute[seqPos] & (tryDir < 64) DO seqPos := (seqPos + 1) MOD 64; INC(tryDir) END;
    Hold(FALSE, 0, 0, 0, idSeq);
    IF tryDir < 64 THEN
      NoteOn(sX[seqPos], sY[seqPos], sZ[seqPos], idSeq);
      Hold(TRUE, sX[seqPos], sY[seqPos], sZ[seqPos], idSeq)
    END;
    seqNow := seqPos; seqPos := (seqPos + 1) MOD 64; dirty := TRUE
  END SeqStep;

  PROCEDURE NoteF(f: REAL; id: INTEGER);   (* any frequency, until NoteOff(id) *)
    VAR v: INTEGER;
  BEGIN
    IF (f > 10.0) & (f < 20000.0) THEN NoteOn(0, 0, 0, id); FOR v := 0 TO NV - 1 DO IF (vState[v] = 1) & (vId[v] = id) THEN vF[v] := f; vLev[v] := 0.62 END END; nf := f END   (* many at once: a little softer each *)
  END NoteF;

  PROCEDURE PlayOff;   (* the notes of the song that still sound end *)
    VAR v: INTEGER;
  BEGIN FOR v := 0 TO NV - 1 DO IF (vState[v] = 1) & (vId[v] >= idPlay) & (vId[v] < idKeys) THEN Fade(vId[v], FALSE) END END
  END PlayOff;

  PROCEDURE PlayStep;   (* the events of the recording whose time has come *)
  BEGIN
    WHILE (pbI < nEv) & (evT[pbI] <= written - pbStart) DO
      IF evOn[pbI] & (evF[pbI] > 0.0) THEN NoteF(evF[pbI], evId[pbI] + idPlay) ELSIF evOn[pbI] THEN NoteOn(evX[pbI], evY[pbI], evZ[pbI], evId[pbI] + idPlay)
      ELSE NoteOff(evId[pbI] + idPlay)
      END;
      INC(pbI)
    END;
    IF exact & loop & (recDur > 0) & (written - pbStart >= recDur) THEN PlayOff; pbStart := pbStart + recDur; pbI := 0
    ELSIF written - pbStart > recDur + SR DIV 10 THEN
      IF loop THEN pbStart := written; pbI := 0
      ELSE recState := 0; Silence; plNext := plInOrder & (plPlace > 0)
      END;
      dirty := TRUE
    END
  END PlayStep;

  PROCEDURE Sample(): INTEGER;   (* one sample of the whole synth, -32000 .. 32000 *)
    VAR v, i, e: INTEGER; s, sv, p, dp, f, y, x, d, lf: REAL;
  BEGIN
    IF seqRuns & (written >= seqNext) THEN SeqStep; seqNext := seqNext + SR * 60 DIV bpm END;
    IF recState = 2 THEN PlayStep END;
    IF (shOff > 0) & (written >= shOff) THEN shOff := 0; NoteOff(idShell) END;
    IF (torOff > 0) & (written >= torOff) THEN torOff := 0; NoteOff(idTor) END;
    FOR i := 0 TO 3 DO IF (gameOff[i] > 0) & (written >= gameOff[i]) THEN gameOff[i] := 0; NoteOff(idGame + i) END END;
    lf := 0.0;
    IF lfo > 0 THEN
      lfoPhase := lfoPhase + FLT(lfo) / srR; IF lfoPhase >= 1.0 THEN lfoPhase := lfoPhase - 1.0 END;
      lf := 0.02 * Math.sin(6.283185307179586 * lfoPhase); IF xDeep >= 0 THEN lf := lf * FLT(xDeep) * 0.0289 END
    END;
    nb0 := nb0 + (b0 - nb0) * k5; nb1 := nb1 + (b1 - nb1) * k5; nb2 := nb2 + (b2 - nb2) * k5;
    na1 := na1 + (a1 - na1) * k5; na2 := na2 + (a2 - na2) * k5;
    nGain := nGain + (gain - nGain) * k20; nVol := nVol + (FLT(vol) / 100.0 - nVol) * k20;
    nFb := nFb + (echoFb - nFb) * k20; nWet := nWet + (echoWet - nWet) * k20; nDry := nDry + (echoDry - nDry) * k20;
    nLen := nLen + (tLen - nLen) * k50;
    FOR i := 0 TO NO - 1 DO
      IF oOn[i] THEN x := FLT(oVol[i]) / 100.0 ELSE x := 0.0 END;
      oG[i] := oG[i] + (x - oG[i]) * k20
    END;
    s := 0.0;
    FOR v := 0 TO NV - 1 DO
      IF vState[v] # 0 THEN
        sv := 0.0;
        FOR i := 0 TO NO - 1 DO
          f := vF[v] * oStep[i]; IF (i = 0) OR (xDeep >= 0) THEN f := f * (1.0 + lf) END;
          dp := f / srR;
          IF (oOn[i] OR (oG[i] > 0.0005)) & (dp < 0.5) THEN   (* above half of 44100 it cannot be played: silent, as in the browser *)
            p := vPhase[v, i];
            IF oWave[i] = 0 THEN x := Math.sin(6.283185307179586 * p)
            ELSIF oWave[i] = 1 THEN x := 2.0 * p - 1.0 - Blep(p, dp)
            ELSIF oWave[i] = 2 THEN
              IF p < 0.5 THEN x := 1.0 ELSE x := -1.0 END;
              x := x + Blep(p, dp);
              d := p + 0.5; IF d >= 1.0 THEN d := d - 1.0 END;
              x := x - Blep(d, dp)
            ELSIF oWave[i] = 4 THEN rnd := (rnd * 5 + 12347) MOD 32749; x := FLT(rnd) / 16374.0 - 1.0   (* noise *)
            ELSE x := 4.0 * ABS(p - 0.5) - 1.0
            END;
            sv := sv + x * oG[i];
            p := p + dp; IF p >= 1.0 THEN p := p - 1.0 END;
            vPhase[v, i] := p
          END
        END;
        y := nb0 * sv + vZ1[v];
        vZ1[v] := nb1 * sv - na1 * y + vZ2[v];
        vZ2[v] := nb2 * sv - na2 * y;
        IF vState[v] = 1 THEN
          IF vEnv[v] < 1.0 THEN vEnv[v] := vEnv[v] + atkStep; IF vEnv[v] > 1.0 THEN vEnv[v] := 1.0 END; IF vTop[v] THEN vEnv[v] := vEnv[v] - atkStep END END;
          IF vEnv[v] >= 1.0 THEN vTop[v] := TRUE END; IF vTop[v] & (kFade > 0.0) THEN vEnv[v] := vEnv[v] + (xStay - vEnv[v]) * kFade END
        ELSE
          vEnv[v] := vEnv[v] - vStep[v];
          IF vEnv[v] <= 0.0 THEN vEnv[v] := 0.0; vState[v] := 0 END
        END;
        s := s + y * vEnv[v] * nGain * vLev[v]
      END
    END;
    s := s * nVol;
    p := FLT(echoW) - nLen; IF p < 0.0 THEN p := p + FLT(LE) END;   (* the echo: I read between two samples, so that the length can glide *)
    i := FLOOR(p); f := p - FLT(i); IF i >= LE THEN i := i - LE END;
    e := i + 1; IF e >= LE THEN e := 0 END;
    d := echo[i] * (1.0 - f) + echo[e] * f;
    echo[echoW] := s + d * nFb; echoW := echoW + 1; IF echoW >= LE THEN echoW := 0 END;
    s := s * nDry + d * nWet;
    IF s > 0.7 THEN s := (s - 0.7) / 0.3; s := 0.7 + 0.3 * s / (1.0 + s) ELSIF s < -0.7 THEN s := (-0.7 - s) / 0.3; s := -0.7 - 0.3 * s / (1.0 + s) END;   (* a chord bends softly instead of being cut *)
    e := FLOOR(s * 32000.0);
    wave[waveW] := e; waveW := (waveW + 1) MOD 512
    RETURN e
  END Sample;

  PROCEDURE NewRate;   (* Toor7-90: the kernel tells the speed of the card a moment after we start; until now 44100 stayed for a card of 48000,
      and everything sounded 9 % too high on bare metal *)
    VAR n: INTEGER;
  BEGIN n := Screen.Read(23);
    IF (n >= 8000) & (n <= 96000) & (n # SR) THEN
      SR := n; srR := FLT(SR);
      k5 := 1.0 - Math.exp(-1.0 / (0.005 * srR)); k20 := 1.0 - Math.exp(-1.0 / (0.02 * srR)); k50 := 1.0 - Math.exp(-1.0 / (0.05 * srR)); Adjust
    END
  END NewRate;

  PROCEDURE Extra*(p: Source);   (* Toor7-90: another voice that is mixed in, sample by sample (PHILOMEL) *)
  BEGIN extra := p; hasExtra := TRUE
  END Extra;

  PROCEDURE At*(): INTEGER; BEGIN RETURN written END At;   (* Toor7-100: the number of the sample that is made now *)
  PROCEDURE Played*(): INTEGER; BEGIN RETURN Screen.Read(22) END Played;   (* how many the card has played *)
  PROCEDURE Live*(): BOOLEAN; BEGIN RETURN started & withSound END Live;

  PROCEDURE Both(): INTEGER;
    VAR v: INTEGER;
  BEGIN v := Sample();
    IF hasExtra THEN v := v + extra(); IF v > 32000 THEN v := 32000 ELSIF v < -32000 THEN v := -32000 END END
    RETURN v
  END Both;

  PROCEDURE Sound*;   (* I fill the ring up to aheadMs before what the sound card has played *)
    VAR played, taken, n, k, p: INTEGER;
  BEGIN
    IF started & ~withSound THEN withSound := Screen.Read(20) = SIGN; IF withSound THEN NewRate END END;
    IF started & withSound THEN
      played := Screen.Read(22); taken := Screen.Read(21);
      k := Screen.Read(24);   (* 9d: the card ran dry: write further ahead *)
      IF k - seenUnder > 0 THEN seenUnder := k; IF aheadMs < 450 THEN aheadMs := aheadMs + 50 END END;
      n := played + aheadMs * SR DIV 1000 - written;
      IF n > ring - (written - taken) - 8 THEN n := ring - (written - taken) - 8 END;
      FOR k := 1 TO n DO
        p := written MOD ring;
        Screen.Put(p MOD fw, y0 + p DIV fw, Both());
        INC(written)
      END;
      Screen.Put(ring MOD fw, y0 + ring DIV fw, SIGN);
      Screen.Put((ring + 1) MOD fw, y0 + (ring + 1) DIV fw, written)
    END;
    IF plNext THEN plNext := FALSE; nextAsked := TRUE END
  END Sound;

  (* ---------- buttons and sliders ---------- *)

  PROCEDURE In(x, y, w, h: INTEGER): BOOLEAN;
  BEGIN RETURN (mx >= x) & (mx < x + w) & (my >= y) & (my < y + h)
  END In;

  PROCEDURE ButtonT(x, y, w, h: INTEGER; lit: BOOLEAN; c: INTEGER): BOOLEAN;   (* with the text gathered in t *)
  BEGIN
    IF lit THEN Rect(x + 2, y + 2, w - 4, h - 4, c) ELSE Rect(x + 2, y + 2, w - 4, h - 4, panel) END;
    IF lit THEN WriteC(x + w DIV 2, y + h DIV 2 - 7, 2, black) ELSE WriteC(x + w DIV 2, y + h DIV 2 - 7, 2, c) END
    RETURN hit & In(x, y, w, h)
  END ButtonT;

  PROCEDURE Button(x, y, w, h: INTEGER; s: ARRAY OF CHAR; lit: BOOLEAN; c: INTEGER): BOOLEAN;
  BEGIN Clr; Ad(s)
    RETURN ButtonT(x, y, w, h, lit, c)
  END Button;

  PROCEDURE Slider(id, x, y, w, h: INTEGER; VAR v: INTEGER; min, max, step, c: INTEGER);   (* you drag with the finger *)
    VAR n, px: INTEGER;
  BEGIN
    IF hit & In(x, y, w, h) THEN held := id END;
    IF ap & (held = id) THEN
      n := min + ((mx - x - 8) * (max - min) + (w - 16) DIV 2) DIV (w - 16);
      n := (n + step DIV 2) DIV step * step;
      IF n < min THEN n := min ELSIF n > max THEN n := max END;
      IF n # v THEN v := n; Adjust END
    END;
    Rect(x, y + h DIV 2 - 3, w, 6, panel);
    px := x + 8 + (v - min) * (w - 16) DIV (max - min);
    Rect(x, y + h DIV 2 - 3, px - x, 6, c);
    Rect(px - 7, y + 4, 14, h - 8, c)
  END Slider;

  PROCEDURE Row(id, y: INTEGER; name: ARRAY OF CHAR; VAR v: INTEGER; min, max, step, c: INTEGER);   (* name, slider, value *)
  BEGIN
    Clr; Ad(name); Write(10, y + rh DIV 2 - 7, 2, c);
    Slider(id, 100, y, 320, rh, v, min, max, step, c)
  END Row;

  PROCEDURE RowAt(x0, id, y: INTEGER; name: ARRAY OF CHAR; VAR v: INTEGER; min, max, step, c: INTEGER);   (* 9c: Row from x0 *)
  BEGIN
    Clr; Ad(name); Write(x0, y + rh DIV 2 - 7, 2, c);
    Slider(id, x0 + 90, y, 320, rh, v, min, max, step, c)
  END RowAt;

  PROCEDURE Value(y, c: INTEGER);   (* the value in t, at the right of the row *)
  BEGIN Write(432, y + rh DIV 2 - 7, 2, c)
  END Value;

  (* ---------- KEYS ---------- *)

  PROCEDURE Black(s: INTEGER): BOOLEAN;
  BEGIN RETURN (s = 1) OR (s = 3) OR (s = 6) OR (s = 8) OR (s = 10)
  END Black;

  PROCEDURE KeyAt(yg, yp: INTEGER): INTEGER;   (* which key is under the finger: 0..20 the grid (x + 7 * (2 - row)), 100 + midi the piano, -1 nothing *)
    VAR r, k, m, a, x, lw: INTEGER;
  BEGIN
    r := -1; lw := W DIV 15;
    IF (my >= yg) & (my < yg + 3 * rowH) THEN
      k := mx * 7 DIV W; IF k > 6 THEN k := 6 END;
      r := k + 7 * ((my - yg) DIV rowH)
    ELSIF (my >= yp) & (my < yp + pianoH) THEN
      IF my < yp + blackH THEN   (* the black keys first *)
        a := 0;
        FOR m := 48 TO 72 DO
          IF Black(m MOD 12) THEN
            x := a * lw - lw * 3 DIV 10;
            IF (mx >= x) & (mx < x + lw * 6 DIV 10) THEN r := 100 + m END
          ELSE INC(a)
          END
        END
      END;
      IF r < 0 THEN
        k := mx DIV lw; IF k > 14 THEN k := 14 END;
        a := 0;
        FOR m := 48 TO 72 DO
          IF ~Black(m MOD 12) THEN
            IF a = k THEN r := 100 + m END;
            INC(a)
          END
        END
      END
    END
    RETURN r
  END KeyAt;

  PROCEDURE Keys;
    VAR i, x, y, z, k, a, m, lw, yg, yp, c, v, ya, yb: INTEGER; f: REAL; b: BOOLEAN;
  BEGIN
    (* the note that sounds *)
    IF nSounds THEN
      Clr; AdNote(nf); Write(12, 126, 4, gold);
      Clr; Ad("("); AdN(nx); Ad(","); AdN(ny); Ad(","); AdN(nz); Ad(")  "); AdHz(nf); Write(130, 134, 2, white)
    ELSE Clr; Ad("TOUCH A KEY"); Write(12, 134, 2, grey)
    END;
    (* the wave *)
    Rect(8, 166, W - 16, 90, panel);
    ya := 211;
    FOR i := 0 TO 255 DO
      v := wave[(waveW + 256 + i) MOD 512];
      yb := 211 - v * 42 DIV 32000;
      Graphics1.Line(10 + i * (W - 20) DIV 256, ya, 10 + (i + 1) * (W - 20) DIV 256, yb, cyan);
      ya := yb
    END;
    (* the Z layers *)
    FOR z := 0 TO 6 DO
      Clr; Ad("Z"); AdN(z);
      IF ButtonT(z * W DIV 7, 264, W DIV 7, 46, z = zLayer, gold) THEN zLayer := z END
    END;
    (* the grid *)
    yg := 318; lw := W DIV 15; rowH := 78; pianoH := 230;
    IF H < 318 + 3 * 78 + 8 + 230 + 130 THEN   (* 9c: a short screen - the grid and the piano shrink, VOLUME goes up *)
      pianoH := (H - 318 - 12) * 42 DIV 100; IF pianoH > 230 THEN pianoH := 230 ELSIF pianoH < 100 THEN pianoH := 100 END;
      rowH := (H - 318 - 12 - pianoH) DIV 3; IF rowH > 78 THEN rowH := 78 ELSIF rowH < 40 THEN rowH := 40 END
    END;
    blackH := pianoH * 61 DIV 100; yp := yg + 3 * rowH + 8;
    FOR y := 2 TO 0 BY -1 DO
      FOR x := 0 TO 6 DO
        f := Hz(x, y, zLayer); k := x + 7 * (2 - y);
        IF keyDown = k THEN c := ivory ELSE c := Graphics1.RGB(50 + x * 28, 40 + y * 30, 70 + zLayer * 28) END;
        Rect(x * W DIV 7 + 2, yg + (2 - y) * rowH + 2, W DIV 7 - 4, rowH - 4, c);
        Clr; AdNote(f); WriteC(x * W DIV 7 + W DIV 14, yg + (2 - y) * rowH + rowH * 16 DIV 78, 2, black);
        Clr; AdN(FLOOR(f + 0.5)); WriteC(x * W DIV 7 + W DIV 14, yg + (2 - y) * rowH + rowH * 46 DIV 78, 2, black)
      END
    END;
    (* the piano: the white keys first, then the black ones *)
    a := 0;
    FOR m := 48 TO 72 DO
      IF ~Black(m MOD 12) THEN
        IF keyDown = 100 + m THEN c := gold ELSE c := ivory END;
        Rect(a * lw + 1, yp, lw - 2, pianoH, c);
        IF m MOD 12 = 0 THEN Clr; Ad("C"); AdN(m DIV 12 - 1); WriteC(a * lw + lw DIV 2, yp + pianoH - 24, 2, black) END;
        INC(a)
      END
    END;
    a := 0;
    FOR m := 48 TO 72 DO
      IF Black(m MOD 12) THEN
        IF keyDown = 100 + m THEN c := gold ELSE c := black END;
        Rect(a * lw - lw * 3 DIV 10, yp, lw * 6 DIV 10, blackH, c)
      ELSE INC(a)
      END
    END;
    (* the finger: hold = it sounds, slide = it goes to the key under the finger, lift = it fades *)
    k := -1; IF ap THEN k := KeyAt(yg, yp) END;
    IF ap & (hit OR (keyDown >= 0)) & (k >= 0) THEN
      IF k # keyDown THEN
        IF k < 100 THEN x := k MOD 7; y := 2 - k DIV 7; z := zLayer
        ELSE x := pX[k - 148]; y := pY[k - 148]; z := pZ[k - 148]
        END;
        NoteOn(x, y, z, idFinger); Hold(FALSE, 0, 0, 0, idFinger); Hold(TRUE, x, y, z, idFinger);
        keyDown := k
      END
    ELSIF keyDown >= 0 THEN
      b := ap & (k < 0);   (* it slid outside the keys *)
      IF ~ap OR b THEN NoteOff(idFinger); Hold(FALSE, 0, 0, 0, idFinger); keyDown := -1 END
    END;
    IF H < 318 + 3 * 78 + 8 + 230 + 130 THEN   (* 9c: a short screen: VOLUME and SILENCE beside the note *)
      IF W >= 1160 THEN
        RowAt(W - 560, 90, 116, "VOLUME", vol, 0, 100, 1, green); Clr; AdN(vol); Write(W - 128, 116 + rh DIV 2 - 7, 2, green);
        b := Button(W - 780, 114, 200, 46, "SILENCE", FALSE, red)
      ELSE   (* 9e: a narrow one too: after the note and its Hz *)
        b := Button(388, 114, 112, 46, "SILENCE", FALSE, red);
        IF W >= 740 THEN
          Clr; Ad("VOLUME"); Write(512, 116 + rh DIV 2 - 7, 2, green); Slider(90, 594, 116, W - 594 - 50, rh, vol, 0, 100, 1, green);
          Clr; AdN(vol); Write(W - 42, 116 + rh DIV 2 - 7, 2, green)
        END
      END
    ELSE
      Row(90, 820, "VOLUME", vol, 0, 100, 1, green); Clr; AdN(vol); Value(820, green);
      b := Button(8, 880, 200, 50, "SILENCE", FALSE, red)
    END;
    IF b THEN Silence; seqRuns := FALSE; IF recState = 2 THEN recState := 0 END END
  END Keys;

  (* ---------- SOUND ---------- *)

  PROCEDURE WaveName(k: INTEGER);
  BEGIN
    IF k = 0 THEN Ad("SIN") ELSIF k = 1 THEN Ad("SAW") ELSIF k = 2 THEN Ad("SQ") ELSIF k = 3 THEN Ad("TRI") ELSE Ad("NOISE") END
  END WaveName;

  PROCEDURE Sounds;   (* 19 rows, fitted to the height of the screen: nothing goes past H (the sound is below) *)
    VAR i, y, pv, p: INTEGER;
  BEGIN
    p := (H - 146) DIV 19; IF p > 50 THEN p := 50 END; IF p < 24 THEN p := 24 END;
    rh := p - 4;
    Clr; Ad("OSC   WAVE   DETUNE         VOLUME"); Write(10, 122, 2, grey);
    FOR i := 0 TO NO - 1 DO
      y := 142 + i * p;
      Clr; AdN(i + 1);
      IF ButtonT(4, y, 56, rh, oOn[i], gold) & (i > 0) THEN oOn[i] := ~oOn[i]; Adjust END;
      Clr; WaveName(oWave[i]);
      IF ButtonT(62, y, 76, rh, FALSE, cyan) THEN oWave[i] := (oWave[i] + 1) MOD 5 END;
      Slider(10 + i, 144, y, 170, rh, oDetune[i], -50, 50, 1, violet);
      Clr; AdN(oDetune[i]); Write(318, y + rh DIV 2 - 7, 2, violet);
      Slider(20 + i, 368, y, 120, rh, oVol[i], 0, 100, 1, green);
      Clr; AdN(oVol[i]); Write(492, y + rh DIV 2 - 7, 2, green)
    END;
    y := 142 + 7 * p;
    Clr; Ad("FILTER"); Write(10, y + rh DIV 2 - 7, 2, cyan);
    IF Button(110, y, 100, rh, "LP", fType = 0, cyan) THEN fType := 0; Adjust END;
    IF Button(214, y, 100, rh, "HP", fType = 1, cyan) THEN fType := 1; Adjust END;
    IF Button(318, y, 100, rh, "BP", fType = 2, cyan) THEN fType := 2; Adjust END;
    IF held = 30 THEN xCut := -1 ELSIF held = 32 THEN xAtk := -1 ELSIF held = 33 THEN xRel := -1 ELSIF held = 35 THEN xDly := -1 END;   (* the old sliders give the old steps again *)
    Row(30, y + p, "CUTOFF", cutI, 0, 6, 1, cyan); Clr; IF xCut > 0 THEN AdN(xCut) ELSE AdN(cutHz[cutI]) END; Value(y + p, cyan);
    Row(31, y + 2 * p, "RES", res, 1, 20, 1, cyan); Clr; AdN(res); Value(y + 2 * p, cyan);
    Row(32, y + 3 * p, "ATTACK", atkI, 0, 6, 1, gold); Clr; IF xAtk > 0 THEN AdN(xAtk) ELSE AdN(fib7[atkI]) END; Ad(" MS"); Value(y + 3 * p, gold);
    Row(33, y + 4 * p, "RELEASE", relI, 0, 6, 1, gold); Clr; IF xRel > 0 THEN AdN(xRel) ELSE AdN(fib7[relI]) END; Ad(" MS"); Value(y + 4 * p, gold);
    Row(34, y + 5 * p, "LFO", lfo, 0, 60, 1, violet); Clr; AdN(lfo); Ad(" HZ"); Value(y + 5 * p, violet);
    pv := pisano[dlyStep];
    Row(35, y + 6 * p, "DELAY", dlyStep, 0, 15, 1, green);
    Clr; IF xDly > 0 THEN AdN(xDly) ELSIF pv = 0 THEN AdN(250) ELSE AdN(pv * 500 DIV 6) END; Ad(" MS"); Value(y + 6 * p, green);
    Row(36, y + 7 * p, "FEEDBK", fbk, 0, 90, 5, green); Clr; AdN(fbk); Ad("%"); Value(y + 7 * p, green);
    Row(37, y + 8 * p, "MIX", mix, 0, 100, 5, green); Clr; AdN(mix); Ad("%"); Value(y + 8 * p, green);
    Row(38, y + 9 * p, "VOLUME", vol, 0, 100, 1, green); Clr; AdN(vol); Value(y + 9 * p, green);
    Row(39, y + 10 * p, "LATENCY", aheadMs, 20, 200, 5, red); Clr; AdN(aheadMs); Ad(" MS"); Value(y + 10 * p, red);
    Clr; Ad("UNDERRUNS: "); AdN(Screen.Read(24)); Ad("   RATE: "); AdN(SR); Write(10, y + 11 * p + rh DIV 2 - 7, 2, grey);
    rh := 42
  END Sounds;

  (* ---------- SEQ ---------- *)

  PROCEDURE Zar(n: INTEGER): INTEGER;
  BEGIN seed := (seed * 75 + 74) MOD 65537
    RETURN seed MOD n
  END Zar;

  PROCEDURE Plus(x, y: INTEGER; name: ARRAY OF CHAR; VAR v: INTEGER; max: INTEGER);   (* name - value + *)
  BEGIN
    Clr; Ad(name); Write(x, y + 16, 2, white);
    IF Button(x + 30, y, 50, 46, "-", FALSE, gold) THEN v := (v + max) MOD (max + 1) END;
    Clr; AdN(v); WriteC(x + 100, y + 16, 2, gold);
    IF Button(x + 120, y, 50, 46, "+", FALSE, gold) THEN v := (v + 1) MOD (max + 1) END
  END Plus;

  PROCEDURE Sequence;
    VAR i, x, y, c, wd, v, sh: INTEGER;
  BEGIN
    sh := 62; IF H < 740 + 140 THEN sh := (H - 230 - 146) DIV 8; IF sh < 30 THEN sh := 30 END END;   (* 9c *)
    IF seqRuns THEN
      IF Button(4, 122, 130, 50, "STOP", TRUE, green) THEN seqRuns := FALSE; NoteOff(idSeq); Hold(FALSE, 0, 0, 0, idSeq) END
    ELSIF Button(4, 122, 130, 50, "PLAY", FALSE, green) THEN seqRuns := TRUE; seqPos := 0; seqNext := written
    END;
    IF Button(138, 122, 130, 50, "RND", FALSE, violet) THEN
      FOR i := 0 TO 63 DO sX[i] := Zar(7); sY[i] := Zar(3); sZ[i] := Zar(4); sMute[i] := FALSE END
    END;
    IF Button(272, 122, 130, 50, "FIB", FALSE, gold) THEN
      FOR i := 0 TO 63 DO sX[i] := pisano[i MOD 16]; sY[i] := i DIV 16 MOD 3; sZ[i] := i * 2 MOD 7; sMute[i] := FALSE END
    END;
    IF Button(406, 122, 130, 50, "RST", FALSE, red) THEN
      seqRuns := FALSE; NoteOff(idSeq); Hold(FALSE, 0, 0, 0, idSeq); seqPos := 0; seqNow := -1
    END;
    v := bpm; Row(40, 178, "BPM", bpm, 40, 240, 1, gold); Clr; AdN(bpm); Value(178, gold);
    IF v # bpm THEN dirty := TRUE END;
    wd := W DIV 8;
    FOR i := 0 TO 63 DO
      x := i MOD 8 * wd; y := 230 + i DIV 8 * sh;
      IF sMute[i] THEN c := panel ELSE c := Graphics1.RGB(50 + sX[i] * 28, 40 + sY[i] * 60, 70 + sZ[i] * 28) END;
      IF seqRuns & (i = seqNow) THEN c := ivory END;
      Rect(x + 2, y + 2, wd - 4, sh - 4, c);
      IF i = seqChosen THEN
        Rect(x, y, wd, 3, gold); Rect(x, y + sh - 3, wd, 3, gold);
        Rect(x, y, 3, sh, gold); Rect(x + wd - 3, y, 3, sh, gold)
      END;
      Clr; AdN(sX[i]); AdN(sY[i]); AdN(sZ[i]); WriteC(x + wd DIV 2, y + sh DIV 2 - 7, 2, black);
      IF hit & In(x, y, wd, sh) THEN seqChosen := i END
    END;
    IF sh < 62 THEN y := 230 + 8 * sh + 6 ELSE y := 740 END;
    Clr; Ad("STEP "); AdN(seqChosen + 1); Ad(":  "); AdNote(Hz(sX[seqChosen], sY[seqChosen], sZ[seqChosen])); Ad("  ");
    AdHz(Hz(sX[seqChosen], sY[seqChosen], sZ[seqChosen])); Write(10, y, 2, white);
    Plus(4, y + 30, "X", sX[seqChosen], 6); Plus(184, y + 30, "Y", sY[seqChosen], 6); Plus(364, y + 30, "Z", sZ[seqChosen], 6);
    IF Button(4, y + 86, 170, 50, "MUTE", sMute[seqChosen], red) THEN sMute[seqChosen] := ~sMute[seqChosen] END;
    IF Button(184, y + 86, 170, 50, "LISTEN", FALSE, cyan) THEN NoteOn(sX[seqChosen], sY[seqChosen], sZ[seqChosen], idFinger) END;
    IF ~ap & apBefore & (keyDown < 0) THEN NoteOff(idFinger) END
  END Sequence;

  (* ---------- REC ---------- *)

  PROCEDURE StopRec;
    VAR i: INTEGER;
  BEGIN
    recDur := written - recStart; recState := 0;
    FOR i := 0 TO NV - 1 DO   (* what still sounds gets an end *)
      IF (vState[i] = 1) & (vId[i] # 0) & (nEv < MaxEv) THEN
        evT[nEv] := recDur; evOn[nEv] := FALSE; evX[nEv] := 0; evY[nEv] := 0; evZ[nEv] := 0; evId[nEv] := vId[i]; evF[nEv] := 0.0; INC(nEv)
      END
    END
  END StopRec;

  (* ---------- the file: the sound and the notes, as text ---------- *)

  PROCEDURE Ms(e: INTEGER): INTEGER;   (* samples -> thousandths of a second *)
  BEGIN RETURN e DIV SR * 1000 + e MOD SR * 1000 DIV SR
  END Ms;

  PROCEDURE Es(ms: INTEGER): INTEGER;   (* thousandths of a second -> samples *)
  BEGIN RETURN ms DIV 1000 * SR + ms MOD 1000 * SR DIV 1000
  END Es;

  PROCEDURE Path(n: INTEGER; download: BOOLEAN; VAR c: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN
    Clr; IF download THEN Ad("/sdcard/Download/") END;
    Ad("SynthZ7-"); AdN(n); Ad(".txt");
    i := 0;
    WHILE (i < tn) & (i < LEN(c) - 1) DO c[i] := t[i]; INC(i) END;
    c[i] := 0X
  END Path;

  PROCEDURE FStr(h: INTEGER; s: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0;
    WHILE (i < LEN(s)) & (s[i] # 0X) DO File.Write(h, ORD(s[i])); INC(i) END
  END FStr;

  PROCEDURE FNr(h, n: INTEGER);   (* a space and the number *)
  BEGIN Clr; Ad(" "); AdN(n); FStr(h, t)
  END FNr;

  PROCEDURE Save(n: INTEGER);
    VAR h, i, j, k, d: INTEGER; c: ARRAY 64 OF CHAR;
  BEGIN
    Path(n, TRUE, c); h := File.Create(c); message := 1;
    IF h < 0 THEN Path(n, FALSE, c); h := File.Create(c); message := 2 END;
    IF h < 0 THEN message := 3
    ELSE
      FStr(h, "Z7SYNTH 1"); File.Write(h, 10);
      FStr(h, "S"); FNr(h, fType); FNr(h, cutI); FNr(h, res); FNr(h, atkI); FNr(h, relI); FNr(h, lfo); FNr(h, dlyStep);
      FNr(h, fbk); FNr(h, mix); FNr(h, vol); File.Write(h, 10);
      FOR i := 0 TO NO - 1 DO
        FStr(h, "O"); FNr(h, i); IF oOn[i] THEN FNr(h, 1) ELSE FNr(h, 0) END;
        FNr(h, oWave[i]); FNr(h, oDetune[i]); FNr(h, oVol[i]); File.Write(h, 10)
      END;
      IF (xAtk > 0) OR (xRel > 0) OR (xCut > 0) OR (xDly > 0) OR (xDeep >= 0) OR (xFade > 0) THEN   (* Toor7-105: the numbers as they are; the older ones do not read these rows *)
        FStr(h, "T"); FNr(h, xAtk); FNr(h, xRel); FNr(h, xCut); FNr(h, xDly); FNr(h, xDeep); FNr(h, xFade); FNr(h, FLOOR(xStay * 100.0 + 0.5)); File.Write(h, 10)
      END;
      IF beats > 0 THEN FStr(h, "B"); FNr(h, beats); File.Write(h, 10) END;
      FStr(h, "M"); FOR i := 0 TO NO - 1 DO FNr(h, FLOOR(oMul[i] * 100.0 + 0.5)) END; File.Write(h, 10);
      FOR i := 0 TO nEv - 1 DO
        IF evOn[i] THEN   (* the duration: until the first end with the same name *)
          k := -1; j := i + 1;
          WHILE (j < nEv) & (k < 0) DO
            IF evId[j] = evId[i] THEN k := j END;
            INC(j)
          END;
          IF k >= 0 THEN d := evT[k] - evT[i] ELSE d := recDur - evT[i] END;
          IF d < 1 THEN d := 1 END;
          IF evF[i] > 0.0 THEN FStr(h, "F"); FNr(h, Ms(evT[i])); FNr(h, FLOOR(evF[i] * 100.0 + 0.5)); FNr(h, Ms(d)); File.Write(h, 10) ELSE
          FStr(h, "N"); FNr(h, Ms(evT[i])); FNr(h, evX[i]); FNr(h, evY[i]); FNr(h, evZ[i]); FNr(h, Ms(d)); File.Write(h, 10) END
        END
      END;
      FStr(h, "D"); FNr(h, Ms(recDur)); File.Write(h, 10);
      File.Close(h)
    END
  END Save;

  PROCEDURE Plain;   (* the old steps, every oscillator at the note itself *)
    VAR i: INTEGER;
  BEGIN xAtk := -1; xRel := -1; xCut := -1; xDly := -1; xDeep := -1; xFade := -1; xStay := 0.0; FOR i := 0 TO NO - 1 DO oMul[i] := 1.0 END
  END Plain;

  PROCEDURE Edges(VAR v: INTEGER; min, max: INTEGER);
  BEGIN IF v < min THEN v := min ELSIF v > max THEN v := max END
  END Edges;

  PROCEDURE PutEv(tt: INTEGER; on: BOOLEAN; x, y, z, id: INTEGER; f: REAL);   (* in its place by time (the ends before the starts) *)
    VAR i: INTEGER;
  BEGIN
    IF nEv < MaxEv THEN
      i := nEv;
      WHILE (i > 0) & ((evT[i - 1] > tt) OR ((evT[i - 1] = tt) & evOn[i - 1] & ~on)) DO
        evT[i] := evT[i - 1]; evOn[i] := evOn[i - 1]; evX[i] := evX[i - 1]; evY[i] := evY[i - 1]; evZ[i] := evZ[i - 1];
        evId[i] := evId[i - 1]; evF[i] := evF[i - 1]; DEC(i)
      END;
      evT[i] := tt; evOn[i] := on; evX[i] := x; evY[i] := y; evZ[i] := z; evId[i] := id; evF[i] := f; INC(nEv)
    END
  END PutEv;

  PROCEDURE Load(n: INTEGER);
    VAR h, b, k, v, i, note: INTEGER; tag: CHAR; minus, digits: BOOLEAN; c: ARRAY 64 OF CHAR;
  BEGIN
    Path(n, TRUE, c); h := File.Open(c);
    IF h < 0 THEN Path(n, FALSE, c); h := File.Open(c) END;
    IF h < 0 THEN message := 4
    ELSE
      IF ~onlySound THEN Silence; recState := 0; nEv := 0; recDur := 0; exact := FALSE; beats := 0 END; note := 0; Plain;
      b := File.Read(h);
      WHILE b >= 0 DO
        WHILE (b = 10) OR (b = 13) OR (b = 32) DO b := File.Read(h) END;
        IF b >= 0 THEN
          tag := CHR(b); k := 0; b := File.Read(h);
          WHILE (b >= 0) & (b # 10) DO   (* the numbers on the row *)
            IF (b = 45) OR ((b >= 48) & (b <= 57)) THEN
              minus := b = 45; v := 0; digits := FALSE;
              IF minus THEN b := File.Read(h) END;
              WHILE (b >= 48) & (b <= 57) DO v := v * 10 + b - 48; digits := TRUE; b := File.Read(h) END;
              IF minus THEN v := -v END;
              IF digits & (k < 12) THEN nr[k] := v; INC(k) END
            ELSE b := File.Read(h)
            END
          END;
          IF (tag = "S") & (k >= 10) THEN
            fType := nr[0]; cutI := nr[1]; res := nr[2]; atkI := nr[3]; relI := nr[4]; lfo := nr[5]; dlyStep := nr[6];
            fbk := nr[7]; mix := nr[8]; vol := nr[9];
            Edges(fType, 0, 2); Edges(cutI, 0, 6); Edges(res, 1, 20); Edges(atkI, 0, 6); Edges(relI, 0, 6);
            Edges(lfo, 0, 60); Edges(dlyStep, 0, 15); Edges(fbk, 0, 90); Edges(mix, 0, 100); Edges(vol, 0, 100)
          ELSIF (tag = "O") & (k >= 5) & (nr[0] >= 0) & (nr[0] < NO) THEN
            i := nr[0]; oOn[i] := (nr[1] # 0) OR (i = 0); oWave[i] := nr[2]; oDetune[i] := nr[3]; oVol[i] := nr[4];
            Edges(oWave[i], 0, 4); Edges(oDetune[i], -50, 50); Edges(oVol[i], 0, 100)
          ELSIF (tag = "B") & (k >= 1) THEN IF ~onlySound THEN beats := nr[0] END
          ELSIF (tag = "T") & (k >= 7) THEN xAtk := nr[0]; xRel := nr[1]; xCut := nr[2]; xDly := nr[3]; xDeep := nr[4]; xFade := nr[5]; xStay := FLT(nr[6]) / 100.0
          ELSIF (tag = "M") & (k >= NO) THEN FOR i := 0 TO NO - 1 DO IF (nr[i] > 0) & (nr[i] < 6400) THEN oMul[i] := FLT(nr[i]) / 100.0 END END
          ELSIF ~onlySound & (tag = "F") & (k >= 3) & (nr[0] >= 0) & (nr[2] > 0) THEN
            PutEv(Es(nr[0]), TRUE, 0, 0, 0, 10 + note, FLT(nr[1]) / 100.0); PutEv(Es(nr[0] + nr[2]), FALSE, 0, 0, 0, 10 + note, 0.0);
            IF Es(nr[0] + nr[2]) > recDur THEN recDur := Es(nr[0] + nr[2]) END; INC(note)
          ELSIF onlySound THEN   (* LoadSound: the notes stay where they are *)
          ELSIF (tag = "N") & (k >= 5) & (nr[0] >= 0) & (nr[4] > 0) THEN
            Edges(nr[1], 0, 6); Edges(nr[2], 0, 6); Edges(nr[3], 0, 6);
            PutEv(Es(nr[0]), TRUE, nr[1], nr[2], nr[3], 10 + note, 0.0);
            PutEv(Es(nr[0] + nr[4]), FALSE, 0, 0, 0, 10 + note, 0.0);
            IF Es(nr[0] + nr[4]) > recDur THEN recDur := Es(nr[0] + nr[4]) END;
            INC(note)
          ELSIF (tag = "D") & (k >= 1) & (Es(nr[0]) > recDur) THEN recDur := Es(nr[0])
          END
        END
      END;
      File.Close(h); Adjust; message := 5
    END
  END Load;

  PROCEDURE Record;
    VAR i, x, y, n, d, k: INTEGER;
  BEGIN
    IF recState = 1 THEN
      IF Button(4, 122, 176, 56, "STOP", TRUE, red) THEN StopRec END
    ELSIF Button(4, 122, 176, 56, "REC", FALSE, red) THEN
      IF recState = 2 THEN Silence END;
      nEv := 0; recStart := written; recDur := 0; recState := 1; plPlace := 0
    END;
    IF recState = 2 THEN
      IF Button(182, 122, 176, 56, "STOP", TRUE, green) THEN recState := 0; Silence END
    ELSIF Button(182, 122, 176, 56, "PLAY", FALSE, green) & (recState = 0) & (nEv > 0) THEN
      recState := 2; pbStart := written; pbI := 0; plPlace := 0
    END;
    IF Button(360, 122, 176, 56, "LOOP", loop, gold) THEN loop := ~loop END;
    IF Button(4, 184, 176, 50, "CLEAR", FALSE, grey) & (recState # 1) THEN
      IF recState = 2 THEN Silence END;
      recState := 0; nEv := 0; recDur := 0
    END;
    IF recState = 1 THEN d := written - recStart ELSE d := recDur END;
    Clr; AdN(d DIV SR); Ad("."); AdN(d MOD SR * 10 DIV SR); Ad(" S   "); AdN(nEv); Ad(" EVENTS"); Write(196, 202, 2, white);
    (* the tape: every note a dot, at its time and its pitch *)
    Rect(8, 250, W - 16, 300, panel);
    IF d > 0 THEN
      FOR i := 0 TO nEv - 1 DO
        IF evOn[i] THEN
          x := 10 + evT[i] DIV 64 * (W - 24) DIV (d DIV 64 + 1);
          n := evX[i] + 7 * evY[i] + 49 * evZ[i];
          y := 540 - n * 280 DIV 343;
          Rect(x, y - 4, 10, 12, Graphics1.RGB(120 + evX[i] * 22, 120 + evY[i] * 22, 130 + evZ[i] * 20))
        END
      END;
      IF recState = 2 THEN
        k := written - pbStart; IF k > d THEN k := d END;
        Rect(10 + k DIV 64 * (W - 24) DIV (d DIV 64 + 1), 250, 2, 300, white)
      END
    END;
    Clr; Ad("SLOT"); Write(10, 576, 2, white);
    FOR i := 1 TO 7 DO
      Clr; AdN(i);
      IF ButtonT(84 + (i - 1) * 64, 560, 64, 46, i = place, gold) THEN place := i; message := 0 END
    END;
    IF Button(4, 612, 264, 54, "SAVE", FALSE, cyan) & (recState # 1) THEN
      IF nEv > 0 THEN Save(place) ELSE message := 6 END
    END;
    IF Button(272, 612, 264, 54, "LOAD", FALSE, violet) & (recState # 1) THEN Load(place); plPlace := 0 END;
    Clr;
    IF message = 1 THEN Ad("SAVED TO DOWNLOAD: SYNTHZ7-"); AdN(place); Ad(".TXT")
    ELSIF message = 2 THEN Ad("SAVED IN THE APP (NO ACCESS TO DOWNLOAD)")
    ELSIF message = 3 THEN Ad("COULD NOT SAVE")
    ELSIF message = 4 THEN Ad("SLOT "); AdN(place); Ad(" IS EMPTY")
    ELSIF message = 5 THEN Ad("LOADED: SLOT "); AdN(place); Ad(". PRESS PLAY.")
    ELSIF message = 6 THEN Ad("NOTHING TO SAVE: REC FIRST")
    END;
    Write(10, 680, 2, green);
    Clr; Ad("REC, THEN PLAY THE KEYS OR START SEQ."); Write(10, 716, 2, grey);
    Clr; Ad("PLAY PLAYS IT BACK. LOOP REPEATS IT."); Write(10, 740, 2, grey);
    Clr; Ad("SAVE WRITES NOTES AND SOUND TO A FILE."); Write(10, 764, 2, grey)
  END Record;

  (* ---------- the frame ---------- *)

  PROCEDURE Draw;
    VAR i: INTEGER; s: ARRAY 8 OF CHAR;
  BEGIN
    rh := 42;
    Rect(0, 0, W, H, bgc);
    Clr; Ad("SYNTH Z7"); Write(12, 14, 4, gold);
    IF recState = 1 THEN Graphics1.Circle(W - 96, 28, 12, red) ELSIF recState = 2 THEN Graphics1.Circle(W - 96, 28, 12, green) END;
    IF seqRuns THEN Clr; Ad("SEQ"); Write(W - 190, 20, 2, green) END;
    IF Button(W - 70, 6, 66, 46, "X", FALSE, red) THEN
      leave := TRUE;
      IF keyDown >= 0 THEN NoteOff(idFinger); Hold(FALSE, 0, 0, 0, idFinger); keyDown := -1 END
    END;
    FOR i := 0 TO 3 DO
      IF i = 0 THEN s := "KEYS" ELSIF i = 1 THEN s := "SOUND" ELSIF i = 2 THEN s := "SEQ" ELSE s := "REC" END;
      IF Button(i * W DIV 4, 60, W DIV 4, 50, s, i = tab, gold) & (i # tab) THEN
        tab := i; held := -1;
        IF keyDown >= 0 THEN NoteOff(idFinger); Hold(FALSE, 0, 0, 0, idFinger); keyDown := -1 END
      END
    END;
    IF tab = tKeys THEN Keys ELSIF tab = tSound THEN Sounds ELSIF tab = tSeq THEN Sequence ELSE Record END;
    IF ~withSound THEN
      Rect(0, H - 70, W, 70, red);
      IF Screen.Read(31) = 1364804939 THEN Clr; Ad("NO SOUND CARD THAT I KNOW ON THIS MACHINE"); Write(10, H - 60, 2, black); Clr; Ad("F1 SHOWS WHAT THE KERNEL FOUND (SOUND1)"); Write(10, H - 34, 2, black)
      ELSE Clr; Ad("THIS WINDOW HAS NO STREAMING SOUND"); Write(10, H - 60, 2, black);
      Clr; Ad("PUT ECRAN-GL3-SUNET2.DEX IN THE TOOLS, REBUILD"); Write(10, H - 34, 2, black) END
    END
  END Draw;

  PROCEDURE Starting;
    VAR i, m, x, y, z: INTEGER; f, d, cell: REAL;
  BEGIN
    Plain; exact := FALSE; beats := 0; kFade := 0.0; rnd := 7;
    fib7[0] := 8; fib7[1] := 13; fib7[2] := 21; fib7[3] := 34; fib7[4] := 55; fib7[5] := 89; fib7[6] := 144;
    pisano[0] := 0; pisano[1] := 1; pisano[2] := 1; pisano[3] := 2; pisano[4] := 3; pisano[5] := 5; pisano[6] := 1; pisano[7] := 6;
    pisano[8] := 0; pisano[9] := 6; pisano[10] := 6; pisano[11] := 5; pisano[12] := 4; pisano[13] := 2; pisano[14] := 6; pisano[15] := 1;
    cutHz[0] := 200; cutHz[1] := 500; cutHz[2] := 1000; cutHz[3] := 2000; cutHz[4] := 4000; cutHz[5] := 8000; cutHz[6] := 16000;
    FOR i := 0 TO NO - 1 DO oOn[i] := i = 0 END;
    oWave[0] := 0; oDetune[0] := 0; oVol[0] := 100;
    oWave[1] := 1; oDetune[1] := 7; oVol[1] := 50;
    oWave[2] := 2; oDetune[2] := -5; oVol[2] := 40;
    oWave[3] := 3; oDetune[3] := 12; oVol[3] := 45;
    oWave[4] := 0; oDetune[4] := -12; oVol[4] := 35;
    oWave[5] := 1; oDetune[5] := 19; oVol[5] := 30;
    oWave[6] := 3; oDetune[6] := -7; oVol[6] := 40;
    fType := 0; cutI := 3; res := 2; atkI := 0; relI := 4; lfo := 0; dlyStep := 4; fbk := 50; mix := 30; vol := 70;
    FOR i := 0 TO NV - 1 DO vState[i] := 0; vId[i] := 0; vEnv[i] := 0.0 END;
    FOR i := 0 TO LE - 1 DO echo[i] := 0.0 END;
    FOR i := 0 TO 511 DO wave[i] := 0 END;
    echoW := 0; waveW := 0; lfoPhase := 0.0; written := 0;
    FOR i := 0 TO 63 DO sX[i] := i MOD 7; sY[i] := 0; sZ[i] := 0; sMute[i] := FALSE END;
    seqRuns := FALSE; seqPos := 0; seqNow := -1; seqChosen := 0; bpm := 120; seqNext := 0;
    nEv := 0; recState := 0; recStart := 0; recDur := 0; pbStart := 0; pbI := 0; loop := FALSE;
    shOff := 0; torOff := 0; place := 1; message := 0; plPlace := 0; plInOrder := FALSE; plNext := FALSE; nextAsked := FALSE;
    tab := tKeys; zLayer := 0; keyDown := -1; held := -1; nSounds := FALSE; nx := 0; ny := 0; nz := 0; nf := 0.0;
    ap := FALSE; apBefore := FALSE; hit := FALSE; dirty := TRUE; mx := 0; my := 0;
    (* the piano: every key plays the node with the nearest base frequency, as in the HTML *)
    FOR m := 48 TO 72 DO
      f := 440.0 * Math.exp(FLT(m - 69) / 12.0 * Math.ln(2.0)); cell := 1000.0;
      FOR x := 0 TO 6 DO FOR y := 0 TO 6 DO FOR z := 0 TO 6 DO
        d := ABS(Math.ln(HzBase(x, y, z) / f));
        IF d < cell THEN cell := d; pX[m - 48] := x; pY[m - 48] := y; pZ[m - 48] := z END
      END END END
    END;
    k5 := 1.0 - Math.exp(-1.0 / (0.005 * srR)); k20 := 1.0 - Math.exp(-1.0 / (0.02 * srR)); k50 := 1.0 - Math.exp(-1.0 / (0.05 * srR));
    Adjust;
    nb0 := b0; nb1 := b1; nb2 := b2; na1 := a1; na2 := a2; nGain := gain; nVol := FLT(vol) / 100.0;
    nFb := echoFb; nWet := echoWet; nDry := echoDry; nLen := tLen;
    FOR i := 0 TO NO - 1 DO IF oOn[i] THEN oG[i] := FLT(oVol[i]) / 100.0 ELSE oG[i] := 0.0 END END
  END Starting;

  PROCEDURE Start*;   (* after the window exists *)
  BEGIN
    W := Screen.Width(); fw := W; H := Screen.Height() - ROWS; y0 := H; ring := ROWS * fw - 2;
    bgc := Graphics1.RGB(22, 4, 42); panel := Graphics1.RGB(52, 22, 86); gold := Graphics1.RGB(212, 160, 23); white := Graphics1.RGB(201, 167, 93);
    grey := Graphics1.RGB(140, 130, 160); violet := Graphics1.RGB(191, 128, 255); cyan := Graphics1.RGB(208, 168, 255); red := Graphics1.RGB(239, 68, 68);
    green := Graphics1.RGB(232, 190, 90); black := Graphics1.RGB(10, 4, 20); ivory := Graphics1.RGB(240, 230, 205);
    SR := Screen.Read(23); IF (SR < 8000) OR (SR > 96000) THEN SR := 44100 END;
    srR := FLT(SR); aheadMs := 50; seenUnder := Screen.Read(24);
    Starting;
    seed := Clock.Ms() MOD 65536 + 1;
    withSound := Screen.Read(20) = SIGN; leave := FALSE; started := TRUE
  END Start;

  (* ---------- the player ---------- *)

  PROCEDURE ReadFile(n: INTEGER);   (* how many notes and how long place n lasts; -1 notes = empty *)
    VAR h, b, v, note, d: INTEGER; start0, eD: BOOLEAN; c: ARRAY 64 OF CHAR;
  BEGIN
    Path(n, TRUE, c); h := File.Open(c);
    IF h < 0 THEN Path(n, FALSE, c); h := File.Open(c) END;
    IF h < 0 THEN plNote[n] := -1; plMs[n] := 0
    ELSE
      note := 0; d := 0; start0 := TRUE; eD := FALSE; v := 0;
      b := File.Read(h);
      WHILE b >= 0 DO
        IF start0 THEN
          IF (b = ORD("N")) OR (b = ORD("F")) THEN INC(note) END;
          eD := b = ORD("D"); v := 0
        ELSIF eD & (b >= 48) & (b <= 57) THEN v := v * 10 + b - 48
        END;
        start0 := b = 10;
        IF start0 & eD THEN IF v > d THEN d := v END; eD := FALSE END;
        b := File.Read(h)
      END;
      IF eD & (v > d) THEN d := v END;
      File.Close(h);
      IF note = 0 THEN plNote[n] := -1 ELSE plNote[n] := note END;
      plMs[n] := d
    END
  END ReadFile;

  PROCEDURE EnterPlayer*;
    VAR n: INTEGER;
  BEGIN
    FOR n := 1 TO 7 DO ReadFile(n) END;
    hit := FALSE; ap := TRUE   (* the finger that opened the player does not press a place too *)
  END EnterPlayer;

  PROCEDURE PlayPlace(n: INTEGER);
  BEGIN
    IF recState = 1 THEN StopRec END;
    Load(n);
    IF (message = 5) & (nEv > 0) THEN
      recState := 2; pbStart := written; pbI := 0; plPlace := n; place := n
    ELSE plNote[n] := -1; plPlace := 0
    END
  END PlayPlace;

  PROCEDURE NextPlace;   (* IN ORDER: the first full place after the one that ended *)
    VAR n, k: INTEGER;
  BEGIN
    IF nextAsked THEN
      nextAsked := FALSE; n := plPlace; k := 0; plPlace := 0;
      REPEAT n := n MOD 7 + 1; INC(k) UNTIL (plNote[n] > 0) OR (k = 7);
      IF plNote[n] > 0 THEN PlayPlace(n) END
    END
  END NextPlace;

  PROCEDURE Place*(): INTEGER;
  BEGIN NextPlace;
    IF recState # 2 THEN plPlace := 0 END
    RETURN plPlace
  END Place;

  PROCEDURE Player*(pressed: BOOLEAN; x, y: INTEGER): BOOLEAN;   (* TRUE = back into the cube *)
    VAR n, ry, rh2, d, k, top, W1: INTEGER;
  BEGIN
    apBefore := ap; ap := pressed; W1 := W; IF W >= 1000 THEN W1 := 720 END; mx := x - (W - W1) DIV 2; my := y; hit := ap & ~apBefore; leave := FALSE;
    NextPlace;
    IF recState # 2 THEN plPlace := 0 END;
    Rect(0, 0, W, H, bgc); aside := (W - W1) DIV 2;
    Clr; Ad("PLAYER Z7"); Write(12, 14, 4, gold);
    IF Button(W1 - 70, 6, 66, 46, "X", FALSE, red) THEN leave := TRUE END;
    top := 70; rh2 := (H - top - 260) DIV 7; IF rh2 > 96 THEN rh2 := 96 END;
    FOR n := 1 TO 7 DO
      ry := top + (n - 1) * rh2;
      IF n = plPlace THEN Rect(6, ry + 2, W1 - 12, rh2 - 6, gold) END;
      Rect(10, ry + 6, W1 - 20, rh2 - 14, panel);
      Clr; AdN(n); Write(28, ry + rh2 DIV 2 - 17, 4, gold);
      Clr;
      IF plNote[n] < 0 THEN Ad("EMPTY"); Write(90, ry + rh2 DIV 2 - 7, 2, grey)
      ELSE
        d := plMs[n]; AdN(d DIV 1000); Ad("."); AdN(d MOD 1000 DIV 100); Ad(" S   "); AdN(plNote[n]); Ad(" NOTES");
        IF n = plPlace THEN Write(90, ry + rh2 DIV 2 - 7, 2, white) ELSE Write(90, ry + rh2 DIV 2 - 7, 2, cyan) END;
        IF (n = plPlace) & (recDur > 0) THEN   (* how long it has played *)
          k := written - pbStart; IF k > recDur THEN k := recDur END; IF k < 0 THEN k := 0 END;
          Rect(20, ry + rh2 - 18, (W1 - 40) * (k DIV 64) DIV (recDur DIV 64 + 1), 4, green)
        END
      END;
      IF hit & In(10, ry + 6, W1 - 20, rh2 - 14) THEN
        IF n = plPlace THEN recState := 0; Silence; plPlace := 0
        ELSIF plNote[n] > 0 THEN PlayPlace(n)
        END
      END
    END;
    ry := top + 7 * rh2 + 10;
    IF Button(4, ry, 176, 56, "LOOP", loop, gold) THEN loop := ~loop; IF loop THEN plInOrder := FALSE END END;
    IF Button(182, ry, 176, 56, "IN ORDER", plInOrder, green) THEN plInOrder := ~plInOrder; IF plInOrder THEN loop := FALSE END END;
    IF Button(360, ry, 176, 56, "STOP", FALSE, red) THEN
      IF recState = 2 THEN recState := 0; Silence END; plPlace := 0
    END;
    Clr;
    IF loop THEN Ad("AT THE END: STARTS OVER") ELSIF plInOrder THEN Ad("AT THE END: NEXT FULL SLOT")
    ELSE Ad("AT THE END: STOPS") END;
    Write(10, ry + 72, 2, green);
    Clr; Ad("TOUCH A SLOT: PLAYS IT WITH ITS SOUND."); Write(10, ry + 104, 2, grey);
    Clr; Ad("TOUCH THE PLAYING SLOT: STOPS."); Write(10, ry + 128, 2, grey);
    Clr; Ad("FILL THE SLOTS IN THE SYNTH: REC, SAVE."); Write(10, ry + 152, 2, grey);
    Clr; Ad("MUSIC KEEPS PLAYING BACK IN THE CUBE."); Write(10, ry + 176, 2, grey); aside := 0
    RETURN leave
  END Player;

  PROCEDURE Frame*(pressed: BOOLEAN; x, y: INTEGER): BOOLEAN;   (* one frame of the synth; TRUE = back into the cube *)
  BEGIN
    apBefore := ap; ap := pressed; mx := x; my := y;
    hit := ap & ~apBefore;
    IF ~ap THEN held := -1 END;
    NextPlace;
    leave := FALSE;
    Draw
    RETURN leave
  END Frame;

  (* ---------- for the shell ---------- *)

  PROCEDURE Rescan*;
    VAR n: INTEGER;
  BEGIN FOR n := 1 TO 7 DO ReadFile(n) END
  END Rescan;

  PROCEDURE Slot*(n: INTEGER): INTEGER;
  BEGIN IF (n < 1) OR (n > 7) THEN n := -1 ELSE n := plNote[n] END
    RETURN n
  END Slot;

  PROCEDURE SlotMs*(n: INTEGER): INTEGER;
  BEGIN IF (n < 1) OR (n > 7) THEN n := 0 ELSE n := plMs[n] END
    RETURN n
  END SlotMs;

  PROCEDURE PlaySlot*(n: INTEGER): BOOLEAN;
  BEGIN
    IF (n >= 1) & (n <= 7) THEN ReadFile(n); IF plNote[n] > 0 THEN PlayPlace(n) END END
    RETURN (n >= 1) & (n <= 7) & (plPlace = n)
  END PlaySlot;

  PROCEDURE Stop*;
  BEGIN
    IF recState = 1 THEN StopRec END;
    recState := 0; seqRuns := FALSE; plPlace := 0; shOff := 0; gameOff[0] := 0; gameOff[1] := 0; gameOff[2] := 0; gameOff[3] := 0; Silence
  END Stop;

  PROCEDURE SetLoop*(b: BOOLEAN); BEGIN loop := b; IF b THEN plInOrder := FALSE END END SetLoop;
  PROCEDURE Looping*(): BOOLEAN; BEGIN RETURN loop END Looping;
  PROCEDURE SetInOrder*(b: BOOLEAN); BEGIN plInOrder := b; IF b THEN loop := FALSE END END SetInOrder;
  PROCEDURE InOrder*(): BOOLEAN; BEGIN RETURN plInOrder END InOrder;

  PROCEDURE Note*(x, y, z, ms: INTEGER);
  BEGIN
    NoteOn(x MOD 7, y MOD 7, z MOD 7, idShell);
    IF ms < 20 THEN ms := 20 ELSIF ms > 10000 THEN ms := 10000 END;
    shOff := written + Es(ms)
  END Note;

  PROCEDURE NoteSoft*(x, y, z, ms, part: INTEGER);   (* Toor7-99: Note at part hundredths of its loudness *)
  BEGIN level := FLT(part) / 100.0; Note(x, y, z, ms); level := 1.0
  END NoteSoft;

  PROCEDURE NoteHz*(f: REAL; ms: INTEGER);   (* any frequency, for ms milliseconds *)
    VAR v: INTEGER;
  BEGIN
    IF (f > 10.0) & (f < 20000.0) THEN
      NoteOn(0, 0, 0, idTor);
      FOR v := 0 TO NV - 1 DO IF (vState[v] = 1) & (vId[v] = idTor) THEN vF[v] := f END END;
      nf := f;
      IF ms < 20 THEN ms := 20 ELSIF ms > 10000 THEN ms := 10000 END;
      torOff := written + Es(ms)
    END
  END NoteHz;

  PROCEDURE NoteHzV*(f: REAL; ms, voice: INTEGER);   (* any frequency on voice 0..3 of the games, for ms milliseconds *)
    VAR v, id: INTEGER;
  BEGIN
    IF (f > 10.0) & (f < 20000.0) THEN
      voice := voice MOD 4; id := idGame + voice;
      NoteOn(0, 0, 0, id);
      FOR v := 0 TO NV - 1 DO IF (vState[v] = 1) & (vId[v] = id) THEN vF[v] := f END END;
      nf := f;
      IF ms < 20 THEN ms := 20 ELSIF ms > 10000 THEN ms := 10000 END;
      gameOff[voice] := written + Es(ms)
    END
  END NoteHzV;

  PROCEDURE LoadSound*(n: INTEGER);   (* the sound of the saved place n (1..7), without its notes *)
  BEGIN
    IF (n >= 1) & (n <= 7) THEN onlySound := TRUE; Load(n); onlySound := FALSE END
  END LoadSound;

  PROCEDURE Freq*(x, y, z: INTEGER): REAL;
  BEGIN RETURN Hz(x MOD 7, y MOD 7, z MOD 7)
  END Freq;

  PROCEDURE NoteName*(f: REAL; VAR s: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN Clr; AdNote(f); i := 0;
    WHILE (i < tn) & (i < LEN(s) - 1) DO s[i] := t[i]; INC(i) END; s[i] := 0X
  END NoteName;

  (* ---------- for the synth written as text (SynthT1), Toor7-105 ---------- *)

  PROCEDURE Close2(VAR tb: ARRAY OF INTEGER; n, v: INTEGER): INTEGER;   (* the old step nearest to v *)
    VAR i, r: INTEGER;
  BEGIN r := 0; FOR i := 1 TO n DO IF ABS(tb[i] - v) < ABS(tb[r] - v) THEN r := i END END
    RETURN r
  END Close2;

  PROCEDURE Get*(k: INTEGER): INTEGER;   (* 0 the filter (0 low 1 high 2 band) 1 its Hz 2 how sharp 3 attack ms 4 release ms 5 vibrato Hz 6 how deep, cents 7 echo ms 8 again % 9 its part % 10 volume 11 fade ms (0 = none) 12 what stays % *)
    VAR v: INTEGER;
  BEGIN v := 0;
    IF k = 0 THEN v := fType ELSIF k = 1 THEN IF xCut > 0 THEN v := xCut ELSE v := cutHz[cutI] END ELSIF k = 2 THEN v := res
    ELSIF k = 3 THEN IF xAtk > 0 THEN v := xAtk ELSE v := fib7[atkI]; IF v > 20 THEN v := 20 END END ELSIF k = 4 THEN IF xRel > 0 THEN v := xRel ELSE v := fib7[relI] END
    ELSIF k = 5 THEN v := lfo ELSIF k = 6 THEN IF xDeep >= 0 THEN v := xDeep ELSE v := 34 END
    ELSIF k = 7 THEN IF xDly > 0 THEN v := xDly ELSIF pisano[dlyStep] = 0 THEN v := 250 ELSE v := pisano[dlyStep] * 500 DIV 6 END
    ELSIF k = 8 THEN v := fbk ELSIF k = 9 THEN v := mix ELSIF k = 10 THEN v := vol ELSIF k = 11 THEN IF xFade > 0 THEN v := xFade END ELSIF k = 12 THEN v := FLOOR(xStay * 100.0 + 0.5) END
    RETURN v
  END Get;

  PROCEDURE Set*(k, v: INTEGER);   (* then Done *)
  BEGIN
    IF k = 0 THEN Edges(v, 0, 2); fType := v ELSIF k = 1 THEN Edges(v, 40, 16000); xCut := v; cutI := Close2(cutHz, 6, v) ELSIF k = 2 THEN Edges(v, 1, 20); res := v
    ELSIF k = 3 THEN Edges(v, 1, 5000); xAtk := v; atkI := Close2(fib7, 6, v) ELSIF k = 4 THEN Edges(v, 1, 8000); xRel := v; relI := Close2(fib7, 6, v)
    ELSIF k = 5 THEN Edges(v, 0, 60); lfo := v ELSIF k = 6 THEN Edges(v, 0, 1200); xDeep := v ELSIF k = 7 THEN Edges(v, 1, 650); xDly := v
    ELSIF k = 8 THEN Edges(v, 0, 95); fbk := v ELSIF k = 9 THEN Edges(v, 0, 100); mix := v ELSIF k = 10 THEN Edges(v, 0, 100); vol := v
    ELSIF k = 11 THEN Edges(v, 0, 20000); xFade := v ELSIF k = 12 THEN Edges(v, 0, 100); xStay := FLT(v) / 100.0 END
  END Set;

  PROCEDURE GetO*(i, k: INTEGER): INTEGER;   (* oscillator i (0 .. 6): 0 on 1 its wave (sine saw square triangle noise) 2 how many times the note, in hundredths 3 cents 4 how loud *)
    VAR v: INTEGER;
  BEGIN v := 0; IF k = 0 THEN IF oOn[i] THEN v := 1 END ELSIF k = 1 THEN v := oWave[i] ELSIF k = 2 THEN v := FLOOR(oMul[i] * 100.0 + 0.5) ELSIF k = 3 THEN v := oDetune[i] ELSE v := oVol[i] END
    RETURN v
  END GetO;

  PROCEDURE SetO*(i, k, v: INTEGER);
  BEGIN IF (i >= 0) & (i < NO) THEN
      IF k = 0 THEN oOn[i] := v # 0 ELSIF k = 1 THEN Edges(v, 0, 4); oWave[i] := v ELSIF k = 2 THEN Edges(v, 5, 3200); oMul[i] := FLT(v) / 100.0 ELSIF k = 3 THEN Edges(v, -100, 100); oDetune[i] := v ELSE Edges(v, 0, 100); oVol[i] := v END
    END
  END SetO;

  PROCEDURE Done*; BEGIN Adjust END Done;

  PROCEDURE Press*(f: REAL; id: INTEGER); BEGIN NoteF(f, idKeys + id) END Press;   (* id 0 .. 999, until Let(id) *)
  PROCEDURE Let*(id: INTEGER); BEGIN NoteOff(idKeys + id) END Let;
  PROCEDURE Hush*; BEGIN Silence END Hush;

  PROCEDURE Voice*(v: INTEGER): REAL;   (* the frequency that voice v holds now; 0 = none *)
    VAR f: REAL;
  BEGIN f := 0.0; IF (v < NV) & (vState[v] = 1) THEN f := vF[v] END
    RETURN f
  END Voice;

  PROCEDURE Wave*(i: INTEGER): INTEGER; BEGIN RETURN wave[(waveW + i) MOD 512] END Wave;   (* the last 512 samples *)

  PROCEDURE EvClear*; BEGIN nEv := 0; recDur := 0 END EvClear;

  PROCEDURE EvAdd*(a, b: INTEGER; f: REAL; id: INTEGER);   (* a note from a to b (samples); id 0 .. 3999, the same for the same note *)
  BEGIN IF (nEv < MaxEv - 1) & (b > a) THEN PutEv(a, TRUE, 0, 0, 0, id, f); PutEv(b, FALSE, 0, 0, 0, id, 0.0) END
  END EvAdd;

  PROCEDURE EvDone*(dur: INTEGER);   (* all are in; the song may be playing: what is no longer in it fades *)
    VAR i, v: INTEGER; there: BOOLEAN;
  BEGIN recDur := dur; exact := TRUE;
    IF recState = 2 THEN pbI := 0; WHILE (pbI < nEv) & (evT[pbI] <= written - pbStart) DO INC(pbI) END;
      FOR v := 0 TO NV - 1 DO IF (vState[v] = 1) & (vId[v] >= idPlay) & (vId[v] < idKeys) THEN there := FALSE; FOR i := pbI TO nEv - 1 DO IF ~evOn[i] & (evId[i] + idPlay = vId[v]) THEN there := TRUE END END; IF ~there THEN Fade(vId[v], FALSE) END END END
    END
  END EvDone;

  PROCEDURE PlayEv*(on: BOOLEAN);
  BEGIN IF on THEN PlayOff; recState := 2; pbStart := written; pbI := 0; plPlace := 0; seqRuns := FALSE ELSE IF recState = 2 THEN recState := 0; Silence END END
  END PlayEv;

  PROCEDURE Pos*(): INTEGER;   (* where the song is, as it is heard, in samples; -1 = it does not play *)
    VAR p: INTEGER;
  BEGIN p := -1; IF recState = 2 THEN p := Screen.Read(22) - pbStart; IF p < 0 THEN IF exact & loop & (recDur > 0) THEN p := p + recDur ELSE p := 0 END END END
    RETURN p
  END Pos;

  PROCEDURE EvN*(): INTEGER; BEGIN RETURN nEv END EvN;
  PROCEDURE EvMs*(i: INTEGER): INTEGER; BEGIN RETURN Ms(evT[i]) END EvMs;
  PROCEDURE EvEnd*(i: INTEGER): INTEGER;   (* when note i ends, in ms; -1 = event i is not the beginning of one *)
    VAR j, r: INTEGER;
  BEGIN r := -1; IF evOn[i] THEN j := i + 1; r := recDur; WHILE j < nEv DO IF ~evOn[j] & (evId[j] = evId[i]) THEN r := evT[j]; j := nEv ELSE INC(j) END END; r := Ms(r) END
    RETURN r
  END EvEnd;
  PROCEDURE EvHz*(i: INTEGER): REAL; BEGIN RETURN evF[i] END EvHz;   (* 0 = a node of the cube: *)
  PROCEDURE EvNode*(i: INTEGER): INTEGER; BEGIN RETURN evX[i] + 7 * evY[i] + 49 * evZ[i] END EvNode;

  PROCEDURE Beats*(t: INTEGER); BEGIN beats := t END Beats;

  PROCEDURE SavePlace*(n: INTEGER): BOOLEAN; BEGIN Save(n); RETURN message < 3 END SavePlace;
  PROCEDURE LoadPlace*(n: INTEGER): BOOLEAN; BEGIN Load(n); plPlace := 0; RETURN message = 5 END LoadPlace;

  PROCEDURE Rate*(): INTEGER; BEGIN RETURN SR END Rate;
  PROCEDURE Ahead*(ms: INTEGER); BEGIN IF (ms = 50) OR (ms > aheadMs) THEN aheadMs := ms END END Ahead;   (* Toor7-103: a film keeps the processor busy: more sound in store *)
  PROCEDURE Latency*(): INTEGER; BEGIN RETURN aheadMs END Latency;

  PROCEDURE Playing*(): BOOLEAN;
  BEGIN RETURN seqRuns OR (recState = 2)
  END Playing;

BEGIN
  level := 1.0; aside := 0;
  started := FALSE; withSound := FALSE; written := 0; plPlace := 0; plInOrder := FALSE; plNext := FALSE; nextAsked := FALSE;
  hasExtra := FALSE; onlySound := FALSE; gameOff[0] := 0; gameOff[1] := 0; gameOff[2] := 0; gameOff[3] := 0
END Synth9.
