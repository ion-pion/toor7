MODULE CriS1;  (* CRI SONGS 1 (22 Dec 2026): a song is a plain text; this module reads it and lays its notes on the old cube.
     Claude writes the text, the cube plays it; anybody can change it with an editor.

       CRICRI 1                      the first line of every song
       TITLE NAME / BY WHO / BPM 120 / BAR 4 (beats in a bar) / ECHO ms percent / GRID 4 (drum steps in a beat)
       PART VERSE 32                 a part and its length in beats; its lines follow, all start together
       SAY WORDS                     what the ribbon shows while the part plays
       LIKE CHORUS                   the lines of another part play here too
       LEAD 80 A4 1 C5 .5 - .5       instrument, loudness 0..100 (up to 150), then notes and their lengths in beats;
                                     no length = the same as before; - = silence; A3+C4+E4 = together; # and b work
         LEAD PAD BASS PLUCK BELL FLUTE CRICKET TOM
       PLUCK 40 [ A4/E4/C5/E4 1 ]4   A4/E4/C5/E4 1 = four notes, one after another, in one beat; [ ... ]4 = four times
       KICK 90 x...x...              drums: X loud, x normal, o soft, anything else = a step of silence, | and space = nothing
         KICK SNARE HAT OPEN SHAKER CLAP
       MORSE 50 .25 A5 SOS           loudness, the length of a dot in beats, the note, the words: the telegraph taps them
       PLAY VERSE CHORUS VERSE       the order of the parts (without it: as they are written)
     A line shorter than its part starts again until the part is over (MORSE waits for a new bar, and only if the whole message still fits).

     THE OLD CUBE: node (x, y, z) = 20 Hz * 1000^((x + 7y + 49z) / 342) * (1 + 0.05 (x + y + z)), as in Synth Z7.
     Every note goes to the node whose own frequency is the nearest; that is the cube that lights. The nodes are up to
     32 cents beside the notes, so the song can sound two ways: TUNED (the cube gives the note itself) or OLD (exactly
     the frequency of the node, as the synth had it).
     Pion & Claude, 22.12.2026 *)

  IMPORT Math, File, CriV1;

  CONST ME* = 14000; MP = 32; MQ* = 64; MS = 40000;

  VAR
    src: ARRAY MS OF CHAR; ns: INTEGER;
    title*, by*: ARRAY 40 OF CHAR;
    error*, bpm*, bar, grid, echoMs*, echoPc*: INTEGER;
    nEv*, length*: INTEGER;                                     (* the notes, in order; the whole length in samples *)
    eT*, eD*, eK*, eN*: ARRAY ME OF INTEGER; eF*, eV*: ARRAY ME OF REAL;   (* start, length, instrument, node, Hz, loudness *)
    nP, nQ*: INTEGER; pA, pZ, pLen: ARRAY MP OF INTEGER;       (* the parts: where their lines are in src; beats / 1000 *)
    pName*: ARRAY MP, 24 OF CHAR; pSay*: ARRAY MP, 120 OF CHAR;
    qT*, qP*: ARRAY MQ OF INTEGER;                              (* what plays when: sample, part *)
    uses*: ARRAY 12 OF BOOLEAN;                                 (* its scale: the 7 notes that sound the most *)
    heavy: ARRAY 12 OF INTEGER;
    nodeHz*: ARRAY 343 OF REAL; byHz: ARRAY 343 OF INTEGER;
    w: ARRAY 40 OF CHAR; i0, i1, rnd: INTEGER; spb: REAL;      (* the word read; the line: from i0 to i1; samples in a beat *)
    morse: ARRAY 36, 6 OF CHAR;

  (* ---------- the cube ---------- *)

  PROCEDURE Nodes;
    VAR n, i, j, k: INTEGER;
  BEGIN
    FOR n := 0 TO 342 DO
      nodeHz[n] := 20.0 * Math.exp(FLT(n) / 342.0 * Math.ln(1000.0)) * (1.0 + 0.05 * FLT(n MOD 7 + n DIV 7 MOD 7 + n DIV 49));
      byHz[n] := n
    END;
    FOR i := 1 TO 342 DO
      k := byHz[i]; j := i - 1;
      WHILE (j >= 0) & (nodeHz[byHz[j]] > nodeHz[k]) DO byHz[j + 1] := byHz[j]; DEC(j) END;
      byHz[j + 1] := k
    END
  END Nodes;

  PROCEDURE Nearest*(hz: REAL): INTEGER;   (* the node whose frequency is the nearest (as an interval) *)
    VAR a, b, m: INTEGER;
  BEGIN
    a := 0; b := 342;
    WHILE b - a > 1 DO m := (a + b) DIV 2; IF nodeHz[byHz[m]] <= hz THEN a := m ELSE b := m END END;
    IF hz * hz > nodeHz[byHz[a]] * nodeHz[byHz[b]] THEN a := b END
    RETURN byHz[a]
  END Nearest;

  PROCEDURE Hz*(m: INTEGER): REAL;   (* note m, 69 = A4 = 440 *)
  BEGIN RETURN 440.0 * Math.exp(FLT(m - 69) / 12.0 * 0.6931471805599453)
  END Hz;

  PROCEDURE Fit*(node: INTEGER): INTEGER;   (* the note of the song's scale nearest to a node: what a touched cube plays *)
    VAR m, d, r: INTEGER; any: BOOLEAN;
  BEGIN
    m := FLOOR(69.0 + 12.0 * Math.ln(nodeHz[node] / 440.0) / 0.6931471805599453 + 0.5); any := FALSE;
    FOR d := 0 TO 11 DO any := any OR uses[d] END; r := m;
    IF any THEN d := 0; WHILE ~uses[(m + d) MOD 12] & ~uses[(m - d + 12000) MOD 12] DO INC(d) END;
      IF uses[(m - d + 12000) MOD 12] THEN r := m - d ELSE r := m + d END
    END
    RETURN r
  END Fit;

  (* ---------- reading ---------- *)

  PROCEDURE CAP(c: CHAR): CHAR; BEGIN IF (c >= "a") & (c <= "z") THEN c := CHR(ORD(c) - 32) END RETURN c END CAP;

  PROCEDURE Blank(c: CHAR): BOOLEAN; BEGIN RETURN (c = " ") OR (c = "|") OR (c = 9X) OR (c = 0DX) END Blank;

  PROCEDURE Word(VAR i: INTEGER): BOOLEAN;   (* the next word of the line into w *)
    VAR k: INTEGER;
  BEGIN
    WHILE (i < i1) & Blank(src[i]) DO INC(i) END; k := 0;
    WHILE (i < i1) & ~Blank(src[i]) DO IF k < LEN(w) - 1 THEN w[k] := CAP(src[i]); INC(k) END; INC(i) END; w[k] := 0X
    RETURN k > 0
  END Word;

  PROCEDURE Is(s: ARRAY OF CHAR): BOOLEAN;
    VAR k: INTEGER;
  BEGIN k := 0; WHILE (s[k] # 0X) & (w[k] = s[k]) DO INC(k) END RETURN (s[k] = 0X) & (w[k] = 0X)
  END Is;

  PROCEDURE Same(VAR a: ARRAY OF CHAR): BOOLEAN;   (* w = a *)
    VAR k: INTEGER;
  BEGIN k := 0; WHILE (a[k] # 0X) & (w[k] = a[k]) DO INC(k) END RETURN (a[k] = 0X) & (w[k] = 0X)
  END Same;

  PROCEDURE Digit(c: CHAR): BOOLEAN; BEGIN RETURN (c >= "0") & (c <= "9") OR (c = ".") END Digit;

  PROCEDURE Num(): INTEGER;   (* w as a number, in thousandths: 1.5 = 1500, 1/3 = 333 *)
    VAR k, v, f: INTEGER;
  BEGIN
    k := 0; v := 0; WHILE (w[k] >= "0") & (w[k] <= "9") & (v < 100000) DO v := v * 10 + ORD(w[k]) - 48; INC(k) END; v := v * 1000;
    IF w[k] = "." THEN INC(k); f := 100; WHILE (w[k] >= "0") & (w[k] <= "9") DO v := v + (ORD(w[k]) - 48) * f; f := f DIV 10; INC(k) END
    ELSIF w[k] = "/" THEN INC(k); f := 0; WHILE (w[k] >= "0") & (w[k] <= "9") & (f < 1000) DO f := f * 10 + ORD(w[k]) - 48; INC(k) END; IF f > 0 THEN v := v DIV f END
    END
    RETURN v
  END Num;

  PROCEDURE Rest(i: INTEGER; VAR s: ARRAY OF CHAR);   (* the rest of the line *)
    VAR k: INTEGER;
  BEGIN
    WHILE (i < i1) & (src[i] = " ") DO INC(i) END; k := 0;
    WHILE (i < i1) & (src[i] # 0DX) & (k < LEN(s) - 1) DO s[k] := src[i]; INC(k); INC(i) END; s[k] := 0X
  END Rest;

  PROCEDURE Line(VAR at, no: INTEGER): BOOLEAN;   (* the next line: i0 .. i1 *)
  BEGIN
    i0 := at; i1 := at; WHILE (i1 < ns) & (src[i1] # 0AX) DO INC(i1) END; at := i1 + 1; INC(no)
    RETURN i0 < ns
  END Line;

  PROCEDURE Pitch(VAR k: INTEGER): INTEGER;   (* the note in w from k: C#4 = 61; -1 = not a note *)
    VAR m, o: INTEGER; c: CHAR;
  BEGIN
    m := -1; c := w[k];
    IF c = "C" THEN m := 0 ELSIF c = "D" THEN m := 2 ELSIF c = "E" THEN m := 4 ELSIF c = "F" THEN m := 5
    ELSIF c = "G" THEN m := 7 ELSIF c = "A" THEN m := 9 ELSIF c = "B" THEN m := 11 END;
    IF m >= 0 THEN
      INC(k); IF w[k] = "#" THEN INC(m); INC(k) ELSIF w[k] = "B" THEN DEC(m); INC(k) END;
      IF (w[k] >= "0") & (w[k] <= "9") THEN o := ORD(w[k]) - 48; INC(k); m := m + 12 * (o + 1) ELSE m := -1 END
    END
    RETURN m
  END Pitch;

  PROCEDURE Rnd(n: INTEGER): INTEGER;
  BEGIN rnd := (rnd * 75 + 74) MOD 65537 RETURN rnd MOD n
  END Rnd;

  PROCEDURE Put(t0, t, d, k, m: INTEGER; loud, late: REAL);   (* a note at beat t (thousandths) of a part that starts at sample t0 *)
    VAR s: INTEGER; h: REAL;
  BEGIN
    IF nEv < ME THEN
      s := t0 + FLOOR(FLT(t) * spb / 1000.0 + late * FLT(Rnd(201) - 100) / 100.0); IF s < 0 THEN s := 0 END;
      h := Hz(m); eT[nEv] := s; eD[nEv] := FLOOR(FLT(d) * spb / 1000.0); eK[nEv] := k; eF[nEv] := h; eN[nEv] := Nearest(h);
      IF late > 0.0 THEN loud := loud * (0.94 + FLT(Rnd(120)) / 1000.0) END;
      eV[nEv] := loud; INC(nEv);
      IF k < CriV1.Tele THEN heavy[m MOD 12] := heavy[m MOD 12] + d END
    END
  END Put;

  PROCEDURE Notes(k, i, t0, len: INTEGER; loud: REAL): BOOLEAN;   (* a line of notes, again and again until the part ends *)
    VAR t, d, j, c, n, x, y, start, before, loop, times: INTEGER; ok, row: BOOLEAN; m: ARRAY 16 OF INTEGER; late, g: REAL;
  BEGIN
    ok := TRUE; t := 0; d := 1000; start := i; before := -1; late := 0.004 * spb * FLT(bpm) / 60.0;   (* up to 4 ms early or late: hands, not a machine *)
    IF k = CriV1.Lead THEN g := 0.90 ELSIF k = CriV1.Bass THEN g := 0.88 ELSIF k = CriV1.Flute THEN g := 0.94 ELSE g := 1.0 END;
    WHILE ok & (t < len) & (t # before) DO
      before := t; i := start; loop := -1; times := 0;
      WHILE ok & (t < len) & Word(i) DO
        IF w[0] = "[" THEN loop := i; times := 0
        ELSIF w[0] = "]" THEN   (* ]4 : what is after the last [ four times in all *)
          INC(times); w[0] := "0"; IF (loop >= 0) & (times < Num() DIV 1000) THEN i := loop ELSE loop := -1 END
        ELSE
          n := 0; c := 0; row := FALSE;
          WHILE ok & (w[c] # 0X) DO
            IF w[c] = "-" THEN x := -1; INC(c) ELSE x := Pitch(c); ok := x >= 0 END;
            IF ok & (n < 16) THEN m[n] := x; INC(n) END;
            IF w[c] = "+" THEN INC(c) ELSIF w[c] = "/" THEN INC(c); row := TRUE ELSIF w[c] # 0X THEN ok := FALSE END
          END;
          j := i; IF ok & Word(j) & Digit(w[0]) THEN d := Num(); i := j; ok := d > 0 END;
          IF ok THEN
            FOR c := 0 TO n - 1 DO
              IF row THEN y := t + c * d DIV n; x := d DIV n ELSE y := t; x := d END;
              IF y + x > len THEN x := len - y END;
              IF (m[c] >= 0) & (x > 0) THEN Put(t0, y, FLOOR(FLT(x) * g), k, m[c], loud, late) END
            END;
            t := t + d
          END
        END
      END
    END
    RETURN ok
  END Notes;

  PROCEDURE Drums(k, i, t0, len: INTEGER; loud: REAL);
    VAR t, step, before, start, n: INTEGER; c: CHAR; v: REAL;
  BEGIN
    t := 0; n := 0; before := -1; start := i; step := 0;
    WHILE (t < len) & (t # before) DO
      before := t; i := start;
      WHILE (i < i1) & (t < len) DO
        c := src[i]; INC(i);
        IF ~Blank(c) THEN
          IF c = "X" THEN v := 1.25 ELSIF c = "x" THEN v := 1.0 ELSIF (c = "o") OR (c = "O") THEN v := 0.5 ELSE v := 0.0 END;
          IF v > 0.0 THEN Put(t0, t, 1000 DIV grid, k, 36, loud * v, 0.002 * spb * FLT(bpm) / 60.0) END;
          INC(n); t := n * 1000 DIV grid
        END
      END
    END
  END Drums;

  PROCEDURE Morse(i, t0, len: INTEGER; loud: REAL): BOOLEAN;
    VAR u, m, k, t, c, j, start, whole: INTEGER; ok: BOOLEAN; ch: CHAR;
  BEGIN
    ok := Word(i); u := Num(); ok := ok & (u > 0) & Word(i); k := 0; m := 0; IF ok THEN m := Pitch(k); ok := m >= 0 END;
    start := i; t := 0; whole := 0;
    WHILE ok & (t + whole <= len) & (t < len) DO
      i := start; k := 0;
      WHILE (i < i1) & (t < len) DO
        ch := CAP(src[i]); INC(i); c := -1;
        IF (ch >= "A") & (ch <= "Z") THEN c := ORD(ch) - 65 ELSIF (ch >= "0") & (ch <= "9") THEN c := ORD(ch) - 22 END;
        IF c >= 0 THEN
          j := 0; INC(k);
          WHILE morse[c, j] # 0X DO
            IF t < len THEN
              IF morse[c, j] = "." THEN Put(t0, t, u, CriV1.Tele, m, loud, 0.0); t := t + 2 * u
              ELSE Put(t0, t, 3 * u, CriV1.Tele, m, loud, 0.0); t := t + 4 * u
              END
            END;
            INC(j)
          END;
          t := t + 2 * u
        ELSIF (ch = " ") & (k > 0) THEN t := t + 4 * u
        END
      END;
      IF k = 0 THEN t := len ELSE t := (t + bar * 1000 - 1) DIV (bar * 1000) * (bar * 1000); IF whole = 0 THEN whole := t END END
    END
    RETURN ok
  END Morse;

  PROCEDURE Kind(): INTEGER;   (* w = an instrument? *)
    VAR k: INTEGER;
  BEGIN k := -1;
    IF Is("LEAD") THEN k := CriV1.Lead ELSIF Is("PAD") THEN k := CriV1.Pad ELSIF Is("BASS") THEN k := CriV1.Bass ELSIF Is("PLUCK") THEN k := CriV1.Pluck
    ELSIF Is("BELL") THEN k := CriV1.Bell ELSIF Is("FLUTE") THEN k := CriV1.Flute ELSIF Is("CRICKET") THEN k := CriV1.Cricket ELSIF Is("TOM") THEN k := CriV1.Tom
    ELSIF Is("KICK") THEN k := CriV1.Kick ELSIF Is("SNARE") THEN k := CriV1.Snare ELSIF Is("HAT") THEN k := CriV1.Hat ELSIF Is("OPEN") THEN k := CriV1.Open
    ELSIF Is("SHAKER") THEN k := CriV1.Shaker ELSIF Is("CLAP") THEN k := CriV1.Clap ELSIF Is("MORSE") THEN k := CriV1.Tele
    END
    RETURN k
  END Kind;

  PROCEDURE Lay(p, t0, len, deep: INTEGER; VAR no: INTEGER): BOOLEAN;   (* the lines of the part p, from sample t0 *)
    VAR at, i, k, z, x: INTEGER; ok: BOOLEAN; loud: REAL;
  BEGIN
    at := pA[p]; ok := TRUE; no := 0; z := ns; ns := pZ[p];
    WHILE ok & Line(at, no) DO
      i := i0;
      IF Word(i) & (src[i0] # ";") THEN
        k := Kind();
        IF k >= 0 THEN
          ok := Word(i) & Digit(w[0]); loud := FLT(Num()) / 100000.0;
          IF ~ok THEN
          ELSIF k = CriV1.Tele THEN ok := Morse(i, t0, len, loud)
          ELSIF (k < CriV1.Tele) OR (k = CriV1.Cricket) OR (k = CriV1.Tom) THEN ok := Notes(k, i, t0, len, loud)
          ELSE Drums(k, i, t0, len, loud)
          END
        ELSIF Is("GRID") THEN ok := Word(i); grid := Num() DIV 1000; IF grid < 1 THEN grid := 1 END
        ELSIF Is("SAY") THEN
        ELSIF Is("LIKE") THEN   (* the lines of another part, played here too *)
          ok := Word(i) & (deep < 4); k := 0; WHILE (k < nP) & ~Same(pName[k]) DO INC(k) END;
          ok := ok & (k < nP) & Lay(k, t0, len, deep + 1, x)
        ELSE ok := FALSE
        END
      END
    END;
    ns := z
    RETURN ok
  END Lay;

  PROCEDURE Swap(i, j: INTEGER);
    VAR a: INTEGER; r: REAL;
  BEGIN
    a := eT[i]; eT[i] := eT[j]; eT[j] := a; a := eD[i]; eD[i] := eD[j]; eD[j] := a; a := eK[i]; eK[i] := eK[j]; eK[j] := a;
    a := eN[i]; eN[i] := eN[j]; eN[j] := a; r := eF[i]; eF[i] := eF[j]; eF[j] := r; r := eV[i]; eV[i] := eV[j]; eV[j] := r
  END Swap;

  PROCEDURE Sift(i, n: INTEGER);
    VAR c: INTEGER; go: BOOLEAN;
  BEGIN go := TRUE;
    WHILE go & (2 * i + 1 < n) DO
      c := 2 * i + 1; IF (c + 1 < n) & (eT[c + 1] > eT[c]) THEN INC(c) END;
      IF eT[c] > eT[i] THEN Swap(i, c); i := c ELSE go := FALSE END
    END
  END Sift;

  PROCEDURE Sort;
    VAR i: INTEGER;
  BEGIN
    FOR i := nEv DIV 2 - 1 TO 0 BY -1 DO Sift(i, nEv) END;
    FOR i := nEv - 1 TO 1 BY -1 DO Swap(0, i); Sift(0, i) END
  END Sort;

  PROCEDURE Begin*; BEGIN ns := 0 END Begin;

  PROCEDURE A*(s: ARRAY OF CHAR);   (* more text *)
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) & (ns < MS - 2) DO src[ns] := s[i]; INC(ns); INC(i) END
  END A;

  PROCEDURE L*(s: ARRAY OF CHAR);   (* more text and the end of the line *)
  BEGIN A(s); src[ns] := 0AX; INC(ns)
  END L;

  PROCEDURE File1*(name: ARRAY OF CHAR): BOOLEAN;   (* the text from a file *)
    VAR h, c: INTEGER;
  BEGIN h := File.Open(name); ns := 0;
    IF h >= 0 THEN c := File.Read(h); WHILE (c >= 0) & (ns < MS - 2) DO src[ns] := CHR(c); INC(ns); c := File.Read(h) END; File.Close(h); src[ns] := 0AX; INC(ns) END
    RETURN h >= 0
  END File1;

  PROCEDURE Ready*(rate: INTEGER): BOOLEAN;   (* the text becomes notes; FALSE: error = the line that is not understood *)
    VAR at, no, i, p, t, k, order, orderZ, lineNo, sub: INTEGER; ok, found: BOOLEAN; pNo: ARRAY MP OF INTEGER; v: REAL;
  BEGIN
    title := "NO NAME"; by := ""; bpm := 100; bar := 4; grid := 4; echoMs := 375; echoPc := 30; nEv := 0; nP := 0; nQ := 0; order := -1; orderZ := 0;
    error := 0; rnd := 7; FOR i := 0 TO 11 DO uses[i] := FALSE; heavy[i] := 0 END;
    at := 0; no := 0; ok := Line(at, no); i := i0; ok := ok & Word(i) & Is("CRICRI"); IF ~ok THEN error := 1 END;
    WHILE ok & Line(at, no) DO
      i := i0;
      IF Word(i) & (src[i0] # ";") THEN
        IF Is("PART") THEN
          IF nP > 0 THEN pZ[nP - 1] := i0 END;
          ok := Word(i) & (nP < MP);
          IF ok THEN k := 0; WHILE (w[k] # 0X) & (k < 23) DO pName[nP, k] := w[k]; INC(k) END; pName[nP, k] := 0X; pSay[nP, 0] := 0X; pNo[nP] := no;
            ok := Word(i); pLen[nP] := Num(); ok := ok & (pLen[nP] > 0); pA[nP] := at; pZ[nP] := ns; INC(nP) END
        ELSIF Is("SAY") & (nP > 0) THEN Rest(i, pSay[nP - 1])
        ELSIF Is("PLAY") THEN order := i; orderZ := i1; IF nP > 0 THEN pZ[nP - 1] := i0 END
        ELSIF nP = 0 THEN
          IF Is("TITLE") THEN Rest(i, title) ELSIF Is("BY") THEN Rest(i, by)
          ELSIF Is("BPM") THEN ok := Word(i); bpm := Num() DIV 1000; ok := (bpm >= 20) & (bpm <= 400)
          ELSIF Is("BAR") THEN ok := Word(i); bar := Num() DIV 1000; ok := bar > 0
          ELSIF Is("GRID") THEN ok := Word(i); grid := Num() DIV 1000; ok := grid > 0
          ELSIF Is("ECHO") THEN ok := Word(i); echoMs := Num() DIV 1000; IF Word(i) THEN echoPc := Num() DIV 1000 END; IF echoPc > 80 THEN echoPc := 80 END
          ELSE ok := FALSE
          END
        END
      END;
      IF ~ok THEN error := no END
    END;
    IF ok & (order >= 0) THEN
      i := order; i1 := orderZ;
      WHILE ok & Word(i) DO
        found := FALSE; FOR p := 0 TO nP - 1 DO IF ~found & (nQ < MQ) & Same(pName[p]) THEN found := TRUE; qP[nQ] := p END END;
        IF found THEN INC(nQ) ELSE ok := FALSE; error := no END
      END
    ELSIF ok THEN FOR p := 0 TO nP - 1 DO qP[p] := p END; nQ := nP
    END;
    spb := 60.0 * FLT(rate) / FLT(bpm); v := FLT(rate) * 0.15; sub := 0;
    FOR i := 0 TO nQ - 1 DO
      t := FLOOR(v); qT[i] := t; k := grid;
      IF ok THEN ok := Lay(qP[i], t, pLen[qP[i]], 0, lineNo); IF ~ok THEN error := pNo[qP[i]] + lineNo END END;
      grid := k; v := v + FLT(pLen[qP[i]]) * spb / 1000.0
    END;
    length := FLOOR(v) + rate * 3; Sort;
    FOR i := 1 TO 7 DO k := 0; FOR t := 1 TO 11 DO IF heavy[t] > heavy[k] THEN k := t END END; IF heavy[k] > 0 THEN uses[k] := TRUE; heavy[k] := 0 END END
    RETURN ok & (nQ > 0) & (nEv > 0)
  END Ready;

  PROCEDURE Empty*(name: ARRAY OF CHAR; len: INTEGER);   (* no song: only a name *)
    VAR i: INTEGER;
  BEGIN nEv := 0; nQ := 0; length := len; by[0] := 0X; i := 0; WHILE (i < 39) & (i < LEN(name)) & (name[i] # 0X) DO title[i] := name[i]; INC(i) END; title[i] := 0X
  END Empty;

  PROCEDURE M(c: CHAR; s: ARRAY OF CHAR);
    VAR k, i: INTEGER;
  BEGIN IF c >= "A" THEN k := ORD(c) - 65 ELSE k := ORD(c) - 22 END;
    i := 0; WHILE s[i] # 0X DO morse[k, i] := s[i]; INC(i) END; morse[k, i] := 0X
  END M;

BEGIN
  Nodes; ns := 0; nEv := 0; nQ := 0;
  M("A", ".-"); M("B", "-..."); M("C", "-.-."); M("D", "-.."); M("E", "."); M("F", "..-."); M("G", "--."); M("H", "....");
  M("I", ".."); M("J", ".---"); M("K", "-.-"); M("L", ".-.."); M("M", "--"); M("N", "-."); M("O", "---"); M("P", ".--.");
  M("Q", "--.-"); M("R", ".-."); M("S", "..."); M("T", "-"); M("U", "..-"); M("V", "...-"); M("W", ".--"); M("X", "-..-");
  M("Y", "-.--"); M("Z", "--.."); M("0", "-----"); M("1", ".----"); M("2", "..---"); M("3", "...--"); M("4", "....-");
  M("5", "....."); M("6", "-...."); M("7", "--..."); M("8", "---.."); M("9", "----.")
END CriS1.
