MODULE SynthT1;  (* ARIEL, WRITTEN (26 Dec 2026, Toor7-105). Pion: "I want to modify the synth like the Oberon system, with the keyboard as piano keys".
     The synth is four texts in two tracks, as in the Oberon, and the keys at the bottom:
       Sound.Text   the sound itself, as text: every word and number of it can be changed and is heard at once
       Song.Text    the notes: what is played while it records is written here, and what is written here is played
       Synth.Log    what happened
       Synth.Tool   commands: a click on an underlined word does it
     A number under the pointer changes with the wheel (or pulled left and right with the button held).
     The keys of the machine play while no text is being written: Z S X D C ... and Q 2 W 3 E ..., as long as they are held (the kernel says which are
     down: slots 10, 11 and 26 .. 29 of the input, 24 scan codes in each). A click in a text writes there; Esc gives the keys back to the music.
     The song: C4:1 is a note and how many beats it lasts (the same as before if it is not said), C4+E4+G4:2 a chord, -:1 silence, 3,2,5:1 a node of the
     cube (x, y, z), Do Re Mi Fa Sol La Si are known too, # and b after the letter; @2.5 goes to beat 2.5, Voice begins again from beat 0, together with the
     others; Tempo 100, Grid 8 (the parts of a beat what is played is rounded to; 0 = as it was played), Length 16 (the beats of the loop).
     Everything it knows of the engine goes through Synth9.  Pion & Claude, 26.12.2026 *)

  IMPORT Screen, Clock, File, Math, OllGL6, OllGL7, Letters1, Desk6, Host5, Synth9, Mesh8;

  CONST
    NT = 4; TM = 24000; vSound = 0; vSong = 1; vLog = 2; vTool = 3;
    LW = 9; LH = 20; TH = 26;      (* a letter, a row, a title *)
    HELD = 1145851208;             (* "HELD" in slot 10: the kernel says which keys are down *)
    NQ = 128; NN = 1500;           (* the scan codes; the notes of a recording *)
    kPlain = 0; kCommand = 1; kNumber = 2; kWord = 3; kWrong = 4; kHead = 5; kNote = 6;

  VAR
    W, H, D, KY: INTEGER;          (* the screen; where the row of fairies begins; where the keys begin *)
    b: ARRAY NT, TM OF CHAR; n, top, caret: ARRAY NT OF INTEGER;
    vx, vy, vw, vh: ARRAY NT OF INTEGER; open: ARRAY NT OF BOOLEAN; grown, focus: INTEGER;   (* -1 = none *)
    undo: ARRAY 2, TM OF CHAR; un: ARRAY 2 OF INTEGER;
    mx, my, mx0, my0, numV, numA, numAt, numOf, lastX, lastY, wheelX, wheelY: INTEGER; down, moved, ready: BOOLEAN;
    seen: INTEGER; hasHeld: BOOLEAN; beat, beatT: INTEGER;   (* the count of the kernel: when it stops, nobody holds a key *)
    was: ARRAY NQ OF BOOLEAN; fOf: ARRAY NQ OF REAL; nodeOf, t0Of: ARRAY NQ OF INTEGER;   (* what each key began: its frequency, its node + 1, when *)
    stepOf: ARRAY NQ OF INTEGER; pow: ARRAY 24 OF INTEGER; cube, tuned: BOOLEAN; oct, layer: INTEGER; pedal: BOOLEAN; ped: ARRAY NQ OF BOOLEAN; mouse: INTEGER;   (* what each scan code plays; the key under the button: its step, -1 = none *)
    tempo, grid, length: INTEGER; songBeats: REAL; loop, rec: BOOLEAN; recAt, recFrom: INTEGER;
    rA, rB, rN: ARRAY NN OF INTEGER; rF: ARRAY NN OF REAL; nr: INTEGER;   (* what was recorded: from, to (samples), the node + 1, the frequency *)
    evA, evB, evP: ARRAY 2000 OF INTEGER; nev: INTEGER;   (* the notes of the song: from, to (samples), where it stands in the text *)
    soundName, songName, arg: ARRAY 40 OF CHAR; screens: BOOLEAN; wrong: INTEGER;
    ink, paper, bright, dim, line, title1, title2, gold, red, ivory, dark: INTEGER;
    lit: ARRAY 128 OF INTEGER;     (* for each half tone: when it was last sounding *)

  (* ---------- texts ---------- *)

  PROCEDURE Len(VAR s: ARRAY OF CHAR): INTEGER;
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO INC(i) END
    RETURN i
  END Len;

  PROCEDURE Add(v: INTEGER; s: ARRAY OF CHAR);   (* at the end of text v *)
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) & (n[v] < TM - 2) DO b[v][n[v]] := s[i]; INC(n[v]); INC(i) END; b[v][n[v]] := 0X
  END Add;

  PROCEDURE Set(VAR d: ARRAY OF CHAR; s: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) & (i < LEN(d) - 1) DO d[i] := s[i]; INC(i) END; d[i] := 0X
  END Set;

  PROCEDURE Ln(v: INTEGER); BEGIN IF n[v] < TM - 2 THEN b[v][n[v]] := 0AX; INC(n[v]); b[v][n[v]] := 0X END END Ln;

  PROCEDURE AddN(v, k: INTEGER);
    VAR d: ARRAY 12 OF CHAR; s: ARRAY 14 OF CHAR; i, j: INTEGER;
  BEGIN j := 0; IF k < 0 THEN s[0] := "-"; j := 1; k := -k END; i := 0; REPEAT d[i] := CHR(48 + k MOD 10); k := k DIV 10; INC(i) UNTIL k = 0;
    WHILE i > 0 DO DEC(i); s[j] := d[i]; INC(j) END; s[j] := 0X; Add(v, s)
  END AddN;

  PROCEDURE AddT(v, k: INTEGER);   (* k thousandths: 1500 -> 1.5 *)
    VAR s: ARRAY 6 OF CHAR;
  BEGIN IF k < 0 THEN Add(v, "-"); k := -k END; AddN(v, k DIV 1000); k := k MOD 1000;
    IF k > 0 THEN s[0] := "."; s[1] := CHR(48 + k DIV 100); s[2] := CHR(48 + k DIV 10 MOD 10); s[3] := CHR(48 + k MOD 10); s[4] := 0X; IF s[3] = "0" THEN s[3] := 0X; IF s[2] = "0" THEN s[2] := 0X END END; Add(v, s) END
  END AddT;

  PROCEDURE Pad(v, col: INTEGER);   (* blanks up to column col of the row *)
    VAR i: INTEGER;
  BEGIN i := n[v]; WHILE (i > 0) & (b[v][i - 1] # 0AX) DO DEC(i) END; Add(v, " "); WHILE n[v] - i < col DO Add(v, " ") END
  END Pad;

  PROCEDURE Clear(v: INTEGER); BEGIN n[v] := 0; b[v][0] := 0X; top[v] := 0; caret[v] := 0 END Clear;

  PROCEDURE Cols(v: INTEGER): INTEGER; BEGIN RETURN (vw[v] - 24) DIV LW END Cols;

  PROCEDURE Next(v, p: INTEGER): INTEGER;   (* where the next row begins; a long line goes on below; n + 1 = there is none *)
    VAR i, c: INTEGER;
  BEGIN i := p; c := Cols(v); IF c < 10 THEN c := 10 END;
    WHILE (i < n[v]) & (b[v][i] # 0AX) & (i - p < c) DO INC(i) END;
    IF i >= n[v] THEN i := n[v] + 1 ELSIF b[v][i] = 0AX THEN INC(i) ELSE c := i; WHILE (i > p) & (b[v][i - 1] # " ") DO DEC(i) END; IF i = p THEN i := c END END
    RETURN i
  END Next;

  PROCEDURE RowOf(v, p: INTEGER): INTEGER;   (* where the row with place p begins *)
    VAR a, z: INTEGER;
  BEGIN a := p; WHILE (a > 0) & (b[v][a - 1] # 0AX) DO DEC(a) END; z := Next(v, a); WHILE (z <= p) & (z <= n[v]) DO a := z; z := Next(v, a) END
    RETURN a
  END RowOf;

  PROCEDURE Prev(v, p: INTEGER): INTEGER;   (* the row before the one that begins at p *)
  BEGIN IF p > 0 THEN p := RowOf(v, p - 1) END
    RETURN p
  END Prev;

  PROCEDURE RowsIn(v: INTEGER): INTEGER; BEGIN RETURN (vh[v] - TH - 6) DIV LH END RowsIn;

  PROCEDURE Seen(v: INTEGER);   (* the caret is on the screen *)
    VAR a, k: INTEGER;
  BEGIN a := RowOf(v, caret[v]);
    IF a < top[v] THEN top[v] := a ELSE k := 0; WHILE k < RowsIn(v) - 1 DO a := Prev(v, a); INC(k) END; IF a > top[v] THEN top[v] := a END END
  END Seen;

  PROCEDURE Log(s: ARRAY OF CHAR);
  BEGIN IF n[vLog] > TM - 200 THEN Clear(vLog) END; IF n[vLog] > 0 THEN Ln(vLog) END; Add(vLog, s); caret[vLog] := n[vLog]; Seen(vLog)
  END Log;

  PROCEDURE Insert(v: INTEGER; c: CHAR);
    VAR i: INTEGER;
  BEGIN IF n[v] < TM - 2 THEN i := n[v]; WHILE i >= caret[v] DO b[v][i + 1] := b[v][i]; DEC(i) END; b[v][caret[v]] := c; INC(n[v]); INC(caret[v]) END
  END Insert;

  PROCEDURE Delete(v, at, k: INTEGER);
    VAR i: INTEGER;
  BEGIN IF at + k > n[v] THEN k := n[v] - at END; IF k > 0 THEN i := at; WHILE i + k <= n[v] DO b[v][i] := b[v][i + k]; INC(i) END; n[v] := n[v] - k; IF caret[v] > at THEN caret[v] := caret[v] - k; IF caret[v] < at THEN caret[v] := at END END END
  END Delete;

  PROCEDURE KeepIt(v: INTEGER);   (* before a big change: Undo brings it back *)
    VAR i: INTEGER;
  BEGIN IF v <= vSong THEN FOR i := 0 TO n[v] DO undo[v][i] := b[v][i] END; un[v] := n[v] END
  END KeepIt;

  PROCEDURE Swap(v: INTEGER);
    VAR i, m: INTEGER; c: CHAR;
  BEGIN IF un[v] >= 0 THEN m := n[v]; IF un[v] > m THEN m := un[v] END; FOR i := 0 TO m DO c := b[v][i]; b[v][i] := undo[v][i]; undo[v][i] := c END; i := n[v]; n[v] := un[v]; un[v] := i; IF caret[v] > n[v] THEN caret[v] := n[v] END; IF top[v] > n[v] THEN top[v] := 0 END END
  END Swap;

  (* ---------- words ---------- *)

  PROCEDURE Token(v: INTEGER; VAR p, a, z: INTEGER): BOOLEAN;   (* the next word from p: [a, z); FALSE = there is none *)
  BEGIN WHILE (p < n[v]) & (b[v][p] <= " ") DO INC(p) END; a := p; WHILE (p < n[v]) & (b[v][p] > " ") DO INC(p) END; z := p
    RETURN z > a
  END Token;

  PROCEDURE Low(c: CHAR): CHAR;
  BEGIN IF (c >= "A") & (c <= "Z") THEN c := CHR(ORD(c) + 32) END
    RETURN c
  END Low;

  PROCEDURE Is(v, a, z: INTEGER; s: ARRAY OF CHAR): BOOLEAN;   (* the word is s (small and capital letters alike) *)
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (a + i < z) & (i < LEN(s)) & (s[i] # 0X) & (Low(b[v][a + i]) = Low(s[i])) DO INC(i) END
    RETURN (a + i = z) & ((i = LEN(s)) OR (s[i] = 0X))
  END Is;

  PROCEDURE Num(v: INTEGER; VAR p: INTEGER; z: INTEGER; VAR x: INTEGER): BOOLEAN;   (* a number from p, in thousandths: 2 -> 2000, 1.5 -> 1500, 1/4 -> 250 *)
    VAR neg, any: BOOLEAN; f, d: INTEGER;
  BEGIN neg := FALSE; any := FALSE; x := 0; IF (p < z) & ((b[v][p] = "-") OR (b[v][p] = "+")) THEN neg := b[v][p] = "-"; INC(p) END;
    WHILE (p < z) & (b[v][p] >= "0") & (b[v][p] <= "9") DO IF x < 200000 THEN x := x * 10 + ORD(b[v][p]) - 48 END; INC(p); any := TRUE END; x := x * 1000;
    IF (p < z) & (b[v][p] = ".") THEN INC(p); f := 100; WHILE (p < z) & (b[v][p] >= "0") & (b[v][p] <= "9") DO x := x + (ORD(b[v][p]) - 48) * f; f := f DIV 10; INC(p); any := TRUE END
    ELSIF any & (p < z) & (b[v][p] = "/") THEN INC(p); d := 0; WHILE (p < z) & (b[v][p] >= "0") & (b[v][p] <= "9") DO IF d < 1000 THEN d := d * 10 + ORD(b[v][p]) - 48 END; INC(p) END; IF d > 0 THEN x := x DIV d ELSE any := FALSE END
    END;
    IF neg THEN x := -x END
    RETURN any
  END Num;

  PROCEDURE IsCommand(v, a, z: INTEGER): BOOLEAN;   (* Sound.Organ *)
    VAR i: INTEGER; yes: BOOLEAN;
  BEGIN yes := FALSE; IF (b[v][a] >= "A") & (b[v][a] <= "Z") THEN i := a; WHILE (i < z) & (b[v][i] # ".") & (b[v][i] >= "A") DO INC(i) END; yes := (i > a + 1) & (i + 1 < z) & (b[v][i] = ".") & (b[v][i + 1] >= "A") & (b[v][i + 1] <= "Z") END
    RETURN yes
  END IsCommand;

  (* ---------- the sound ---------- *)

  PROCEDURE WaveOf(v, a, z: INTEGER): INTEGER;
    VAR r: INTEGER;
  BEGIN r := -1; IF Is(v, a, z, "sine") OR Is(v, a, z, "sin") THEN r := 0 ELSIF Is(v, a, z, "saw") THEN r := 1 ELSIF Is(v, a, z, "square") THEN r := 2 ELSIF Is(v, a, z, "triangle") THEN r := 3 ELSIF Is(v, a, z, "noise") THEN r := 4 END
    RETURN r
  END WaveOf;

  PROCEDURE Label(v, a, z: INTEGER): INTEGER;   (* 0 .. 12 as in Synth9.Get; 20 osc 21 x 22 cents 23 loud; 30 a word that needs no number; -1 unknown *)
    VAR r: INTEGER;
  BEGIN r := -1;
    IF Is(v, a, z, "filter") THEN r := 30 ELSIF Is(v, a, z, "cut") THEN r := 1 ELSIF Is(v, a, z, "sharp") THEN r := 2 ELSIF Is(v, a, z, "attack") THEN r := 3 ELSIF Is(v, a, z, "release") THEN r := 4
    ELSIF Is(v, a, z, "vibrato") THEN r := 5 ELSIF Is(v, a, z, "deep") THEN r := 6 ELSIF Is(v, a, z, "echo") THEN r := 7 ELSIF Is(v, a, z, "again") THEN r := 8 ELSIF Is(v, a, z, "part") THEN r := 9 ELSIF Is(v, a, z, "volume") THEN r := 10
    ELSIF Is(v, a, z, "fade") THEN r := 11 ELSIF Is(v, a, z, "stay") THEN r := 12 ELSIF Is(v, a, z, "osc") THEN r := 20 ELSIF Is(v, a, z, "x") THEN r := 21 ELSIF Is(v, a, z, "cents") THEN r := 22 ELSIF Is(v, a, z, "loud") THEN r := 23
    ELSIF Is(v, a, z, "ms") OR Is(v, a, z, "hz") OR Is(v, a, z, "%") THEN r := 30 END
    RETURN r
  END Label;

  PROCEDURE Line1(v, a: INTEGER): BOOLEAN;   (* is a in a row that is only told: the name (Sound ...), a remark (- ...) *)
    VAR p, q, z: INTEGER;
  BEGIN WHILE (a > 0) & (b[v][a - 1] # 0AX) DO DEC(a) END; p := a; IF ~Token(v, p, q, z) THEN q := a; z := a END
    RETURN Is(v, q, z, "sound") OR Is(v, q, z, "song") OR Is(v, q, z, "voice") OR (b[v][q] = "(") OR (b[v][q] = "-") & (z = q + 1) & (v = vSound)
  END Line1;

  PROCEDURE ReadSound(v: INTEGER);   (* text v -> the engine *)
    VAR p, a, z, k, osc, x, q, w: INTEGER;
  BEGIN p := 0; osc := -1; k := -1; wrong := 0;
    WHILE Token(v, p, a, z) DO
      IF Line1(v, a) THEN IF Is(v, a, z, "sound") THEN IF Token(v, p, a, z) THEN x := 0; WHILE (a + x < z) & (x < 30) DO soundName[x] := b[v][a + x]; INC(x) END; soundName[x] := 0X END END; WHILE (p < n[v]) & (b[v][p] # 0AX) DO INC(p) END; k := -1
      ELSE
        q := a; w := WaveOf(v, a, z);
        IF w >= 0 THEN IF osc >= 0 THEN Synth9.SetO(osc, 1, w) END
        ELSIF Is(v, a, z, "on") OR Is(v, a, z, "off") THEN IF osc >= 0 THEN IF Is(v, a, z, "on") THEN Synth9.SetO(osc, 0, 1) ELSE Synth9.SetO(osc, 0, 0) END END
        ELSIF Is(v, a, z, "low") THEN Synth9.Set(0, 0) ELSIF Is(v, a, z, "high") THEN Synth9.Set(0, 1) ELSIF Is(v, a, z, "band") THEN Synth9.Set(0, 2)
        ELSIF Num(v, q, z, x) THEN
          IF k = 20 THEN osc := x DIV 1000 - 1 ELSIF k = 21 THEN Synth9.SetO(osc, 2, x DIV 10) ELSIF k = 22 THEN Synth9.SetO(osc, 3, x DIV 1000) ELSIF k = 23 THEN Synth9.SetO(osc, 4, x DIV 1000) ELSIF (k >= 0) & (k <= 12) THEN Synth9.Set(k, x DIV 1000) ELSE INC(wrong) END; k := -1
        ELSE k := Label(v, a, z); IF k < 0 THEN INC(wrong) END; IF k = 30 THEN k := -1 END; IF (k >= 0) & (k <= 12) THEN osc := -1 END
        END
      END
    END;
    Synth9.Done
  END ReadSound;

  PROCEDURE Value(v: INTEGER; s: ARRAY OF CHAR; k: INTEGER; unit: ARRAY OF CHAR); BEGIN Add(v, s); Add(v, " "); AddN(v, Synth9.Get(k)); IF unit[0] # 0X THEN Add(v, " "); Add(v, unit) END END Value;

  PROCEDURE WriteSound;   (* the engine -> Sound.Text *)
    VAR i, k: INTEGER;
  BEGIN Clear(vSound); Add(vSound, "Sound "); Add(vSound, soundName); Ln(vSound);
    FOR i := 0 TO 6 DO
      Add(vSound, "  Osc "); AddN(vSound, i + 1); Pad(vSound, 9); IF Synth9.GetO(i, 0) = 1 THEN Add(vSound, "on") ELSE Add(vSound, "off") END; Pad(vSound, 14); k := Synth9.GetO(i, 1);
      IF k = 0 THEN Add(vSound, "sine") ELSIF k = 1 THEN Add(vSound, "saw") ELSIF k = 2 THEN Add(vSound, "square") ELSIF k = 3 THEN Add(vSound, "triangle") ELSE Add(vSound, "noise") END;
      Pad(vSound, 25); Add(vSound, "x "); AddT(vSound, Synth9.GetO(i, 2) * 10); Pad(vSound, 34); Add(vSound, "cents "); AddN(vSound, Synth9.GetO(i, 3)); Pad(vSound, 46); Add(vSound, "loud "); AddN(vSound, Synth9.GetO(i, 4)); Ln(vSound)
    END;
    Add(vSound, "  Filter "); k := Synth9.Get(0); IF k = 0 THEN Add(vSound, "low") ELSIF k = 1 THEN Add(vSound, "high") ELSE Add(vSound, "band") END; Pad(vSound, 25); Value(vSound, "cut", 1, "Hz"); Pad(vSound, 46); Value(vSound, "sharp", 2, ""); Ln(vSound);
    Value(vSound, "  Attack", 3, "ms"); Pad(vSound, 25); Value(vSound, "fade", 11, "ms"); Pad(vSound, 46); Value(vSound, "stay", 12, "%"); Pad(vSound, 60); Value(vSound, "release", 4, "ms"); Ln(vSound);
    Value(vSound, "  Vibrato", 5, "Hz"); Pad(vSound, 25); Value(vSound, "deep", 6, ""); Ln(vSound); Value(vSound, "  Echo", 7, "ms"); Pad(vSound, 25); Value(vSound, "again", 8, "%"); Pad(vSound, 46); Value(vSound, "part", 9, "%"); Ln(vSound); Value(vSound, "  Volume", 10, ""); Ln(vSound)
  END WriteSound;

  PROCEDURE Plainly;   (* every oscillator off, nothing moves: what a ready sound begins from *)
    VAR i: INTEGER;
  BEGIN FOR i := 0 TO 6 DO Synth9.SetO(i, 0, 0); Synth9.SetO(i, 1, 0); Synth9.SetO(i, 2, 100); Synth9.SetO(i, 3, 0); Synth9.SetO(i, 4, 50) END;
    Synth9.Set(0, 0); Synth9.Set(1, 8000); Synth9.Set(2, 1); Synth9.Set(3, 6); Synth9.Set(4, 120); Synth9.Set(5, 0); Synth9.Set(6, 10); Synth9.Set(7, 240); Synth9.Set(8, 0); Synth9.Set(9, 0); Synth9.Set(10, 60); Synth9.Set(11, 0); Synth9.Set(12, 0)
  END Plainly;

  PROCEDURE Ready(name, s: ARRAY OF CHAR);   (* a ready sound *)
    VAR i: INTEGER;
  BEGIN KeepIt(vSound); Plainly; Clear(vSound); Add(vSound, s); ReadSound(vSound); i := 0; WHILE (i < LEN(name)) & (name[i] # 0X) & (i < 38) DO soundName[i] := name[i]; INC(i) END; soundName[i] := 0X; WriteSound
  END Ready;

  PROCEDURE Preset(v, a, z: INTEGER): BOOLEAN;   (* the word after Sound. *)
    VAR ok: BOOLEAN;
  BEGIN ok := TRUE;
    IF Is(v, a, z, "organ") THEN Ready("Organ", "osc 1 on sine x 1 loud 90 osc 2 on sine x 2 loud 65 osc 3 on sine x 3 loud 40 osc 4 on sine x 0.5 loud 55 osc 5 on sine x 4 loud 22 osc 6 on sine x 6 loud 10 cut 9000 attack 8 release 70 vibrato 6 deep 7 echo 110 again 22 part 16 volume 60")
    ELSIF Is(v, a, z, "flute") THEN Ready("Flute", "osc 1 on triangle x 1 loud 92 osc 2 on sine x 2 loud 14 osc 3 on noise loud 3 cut 2600 sharp 2 attack 55 release 150 vibrato 5 deep 14 echo 260 again 30 part 22 volume 72")
    ELSIF Is(v, a, z, "bell") THEN Ready("Bell", "osc 1 on sine x 1 loud 80 osc 2 on sine x 2.76 loud 46 osc 3 on sine x 5.4 loud 26 osc 4 on sine x 0.5 loud 30 osc 5 on sine x 8.93 loud 12 cut 14000 attack 2 fade 2200 stay 0 release 1500 echo 330 again 35 part 26 volume 66")
    ELSIF Is(v, a, z, "strings") THEN Ready("Strings", "osc 1 on saw x 1 cents -7 loud 60 osc 2 on saw x 1 cents 7 loud 60 osc 3 on saw x 2 cents 3 loud 22 osc 4 on saw x 0.5 cents -3 loud 26 cut 2400 sharp 2 attack 190 release 380 vibrato 5 deep 9 echo 220 again 35 part 30 volume 62")
    ELSIF Is(v, a, z, "bass") THEN Ready("Bass", "osc 1 on square x 1 loud 46 osc 2 on saw x 1 cents 5 loud 40 osc 3 on sine x 0.5 loud 85 cut 720 sharp 7 attack 4 fade 900 stay 35 release 90 volume 78")
    ELSIF Is(v, a, z, "reed") THEN Ready("Reed", "osc 1 on square x 1 cents -6 loud 55 osc 2 on square x 1 cents 6 loud 55 osc 3 on saw x 2 loud 16 cut 3200 sharp 3 attack 28 release 80 vibrato 6 deep 5 echo 140 again 20 part 14 volume 56")
    ELSIF Is(v, a, z, "glass") THEN Ready("Glass", "osc 1 on sine x 1 loud 72 osc 2 on sine x 2.01 loud 32 osc 3 on triangle x 4 loud 9 cut 9000 attack 90 release 1300 vibrato 4 deep 6 echo 333 again 55 part 45 volume 70")
    ELSIF Is(v, a, z, "harp") THEN Ready("Harp", "osc 1 on saw x 1 loud 66 osc 2 on triangle x 2 loud 32 osc 3 on sine x 1 loud 40 cut 2800 sharp 2 attack 2 fade 800 stay 0 release 420 echo 187 again 30 part 22 volume 76")
    ELSIF Is(v, a, z, "piano") THEN Ready("Piano", "osc 1 on triangle x 1 cents -2 loud 88 osc 2 on saw x 1 cents 3 loud 22 osc 3 on sine x 2 loud 26 osc 4 on sine x 3 loud 9 cut 3600 attack 3 fade 1900 stay 0 release 190 echo 90 again 15 part 10 volume 78")
    ELSIF Is(v, a, z, "wind") THEN Ready("Wind", "osc 1 on noise loud 70 osc 2 on sine x 1 loud 30 filter band cut 900 sharp 6 attack 380 release 900 vibrato 3 deep 30 echo 420 again 50 part 40 volume 80")
    ELSIF Is(v, a, z, "cube") THEN Ready("Cube", "osc 1 on sine loud 100 osc 2 off saw cents 7 loud 50 osc 3 off square cents -5 loud 40 osc 4 off triangle cents 12 loud 45 osc 5 off sine cents -12 loud 35 osc 6 off saw cents 19 loud 30 osc 7 off triangle cents -7 loud 40 cut 2000 sharp 2 attack 8 release 55 echo 250 again 50 part 30 volume 70")
    ELSE ok := FALSE END
    RETURN ok
  END Preset;

  (* ---------- notes ---------- *)

  PROCEDURE Hz(k: INTEGER): REAL; BEGIN RETURN 440.0 * Math.exp(FLT(k - 69) * 0.05776226505) END Hz;   (* half tone k: 60 = C4 *)
  PROCEDURE Half(f: REAL): INTEGER; BEGIN RETURN FLOOR(69.5 + Math.ln(f / 440.0) / 0.05776226505) END Half;

  PROCEDURE NodeAt(k: INTEGER): INTEGER;   (* the node of the cube nearest to half tone k, as the piano of the old synth has it *)
    VAR i, r: INTEGER; t, d, m: REAL;
  BEGIN t := Math.ln(Hz(k) / 20.0) * 342.0 / 6.907755279; r := 0; m := 10000.0; FOR i := 0 TO 342 DO d := ABS(FLT(i) - t); IF d < m THEN m := d; r := i END END
    RETURN r
  END NodeAt;

  PROCEDURE NodeHz(i: INTEGER): REAL; BEGIN RETURN Synth9.Freq(i MOD 7, i DIV 7 MOD 7, i DIV 49) END NodeHz;

  PROCEDURE Pitch(v: INTEGER; VAR p: INTEGER; z: INTEGER; VAR node: INTEGER; VAR f: REAL): BOOLEAN;   (* C4, Do#4, 3,2,5 from p *)
    VAR c, d: CHAR; k, x, y: INTEGER; ok: BOOLEAN;
  BEGIN ok := FALSE; node := 0; f := 0.0; c := Low(b[v][p]); d := 0X; IF p + 1 < z THEN d := Low(b[v][p + 1]) END; k := -1;
    IF (c >= "0") & (c <= "6") & (d = ",") THEN
      x := ORD(c) - 48; y := ORD(b[v][p + 2]) - 48; IF (p + 4 < z + 0) & (b[v][p + 3] = ",") & (y >= 0) & (y <= 6) & (b[v][p + 4] >= "0") & (b[v][p + 4] <= "6") THEN node := x + 7 * y + 49 * (ORD(b[v][p + 4]) - 48) + 1; f := NodeHz(node - 1); p := p + 5; ok := TRUE END
    ELSE
      IF (c = "d") & (d = "o") THEN k := 0; INC(p) ELSIF (c = "r") & (d = "e") THEN k := 2; INC(p) ELSIF (c = "m") & (d = "i") THEN k := 4; INC(p) ELSIF (c = "f") & (d = "a") THEN k := 5; INC(p) ELSIF (c = "s") & (d = "o") THEN k := 7; INC(p); IF (p + 1 < z) & (Low(b[v][p + 1]) = "l") THEN INC(p) END ELSIF (c = "l") & (d = "a") THEN k := 9; INC(p) ELSIF (c = "s") & (d = "i") THEN k := 11; INC(p)
      ELSIF c = "c" THEN k := 0 ELSIF c = "d" THEN k := 2 ELSIF c = "e" THEN k := 4 ELSIF c = "f" THEN k := 5 ELSIF c = "g" THEN k := 7 ELSIF c = "a" THEN k := 9 ELSIF c = "b" THEN k := 11 END;
      IF k >= 0 THEN INC(p); IF (p < z) & (b[v][p] = "#") THEN INC(k); INC(p) ELSIF (p < z) & (b[v][p] = "b") THEN DEC(k); INC(p) END;
        IF (p < z) & (b[v][p] >= "0") & (b[v][p] <= "8") THEN k := k + 12 * (ORD(b[v][p]) - 47); INC(p); f := Hz(k); ok := TRUE END END
    END
    RETURN ok
  END Pitch;

  PROCEDURE NoteToken(v, a, z: INTEGER; VAR dur: INTEGER; at: INTEGER; put: BOOLEAN): BOOLEAN;   (* the notes of one word, from beat at (thousandths); put = into the song *)
    VAR p, q, node, x, k, i, ta, tb: INTEGER; f: ARRAY 8 OF REAL; nd: ARRAY 8 OF INTEGER; ok: BOOLEAN; g: REAL;
  BEGIN p := a; k := 0; ok := TRUE;
    IF b[v][p] = "-" THEN INC(p) ELSE REPEAT IF (p < z) & (b[v][p] = "+") THEN INC(p) END; ok := ok & (p < z); IF ok THEN ok := Pitch(v, p, z, node, g) END; IF ok & (k < 8) THEN f[k] := g; nd[k] := node; INC(k) END UNTIL ~ok OR (p >= z) OR (b[v][p] # "+") END;
    IF ok & (p < z) THEN IF b[v][p] = ":" THEN INC(p); q := p; ok := Num(v, q, z, x) & (x > 0) & (q = z); IF ok THEN dur := x; IF dur > 400000 THEN dur := 400000 END END ELSE ok := FALSE END END;
    IF ok & put THEN
      ta := FLOOR(FLT(at) * 0.06 / FLT(tempo) * FLT(Synth9.Rate())); tb := FLOOR(FLT(at + dur) * 0.06 / FLT(tempo) * FLT(Synth9.Rate())) - Synth9.Rate() DIV 200; IF tb <= ta THEN tb := ta + 10 END;
      FOR i := 0 TO k - 1 DO IF nev < 1990 THEN evA[nev] := ta; evB[nev] := tb; evP[nev] := a; Synth9.EvAdd(ta, tb, f[i], (at * 7 + FLOOR(f[i] * 10.0)) MOD 3989); INC(nev) END END
    END
    RETURN ok
  END NoteToken;

  PROCEDURE ReadSong;   (* Song.Text -> the notes of the engine *)
    VAR p, a, z, q, x, at, dur, far, v: INTEGER; w: BOOLEAN;
  BEGIN v := vSong; p := 0; at := 0; dur := 1000; far := 0; nev := 0; length := 0; Synth9.EvClear; wrong := 0;
    WHILE Token(v, p, a, z) DO
      q := a;
      IF Is(v, a, z, "tempo") OR Is(v, a, z, "grid") OR Is(v, a, z, "length") THEN
        w := Is(v, a, z, "tempo"); x := -1; IF Is(v, a, z, "grid") THEN x := -2 END; q := p; IF Token(v, q, a, z) THEN IF Num(v, a, z, dur) THEN p := q; IF w THEN tempo := dur DIV 1000; IF tempo < 20 THEN tempo := 20 ELSIF tempo > 400 THEN tempo := 400 END ELSIF x = -2 THEN grid := dur DIV 1000; IF grid > 64 THEN grid := 64 ELSIF grid < 0 THEN grid := 0 END ELSE length := dur END END END; dur := 1000
      ELSIF Is(v, a, z, "voice") THEN at := 0; dur := 1000; WHILE (p < n[v]) & (b[v][p] # 0AX) DO INC(p) END
      ELSIF Is(v, a, z, "song") THEN IF Token(v, p, a, z) THEN x := 0; WHILE (a + x < z) & (x < 30) DO songName[x] := b[v][a + x]; INC(x) END; songName[x] := 0X END; WHILE (p < n[v]) & (b[v][p] # 0AX) DO INC(p) END
      ELSIF b[v][a] = "(" THEN WHILE (p < n[v]) & (b[v][p] # 0AX) DO INC(p) END
      ELSIF b[v][a] = "|" THEN (* a bar: only to be seen *)
      ELSIF b[v][a] = "@" THEN INC(q); IF Num(v, q, z, x) & (x >= 0) THEN at := x ELSE INC(wrong) END
      ELSIF NoteToken(v, a, z, dur, at, TRUE) THEN at := at + dur; IF at > far THEN far := at END
      ELSE INC(wrong)
      END
    END;
    IF length > 0 THEN far := length ELSE far := (far + 999) DIV 1000 * 1000 END; songBeats := FLT(far) / 1000.0;
    Synth9.EvDone(FLOOR(songBeats * 60.0 / FLT(tempo) * FLT(Synth9.Rate()) + 0.5))
  END ReadSong;

  PROCEDURE Changed(v: INTEGER);   (* text v is another one: it is heard *)
  BEGIN IF v = vSound THEN ReadSound(vSound) ELSIF v = vSong THEN ReadSong END
  END Changed;

  PROCEDURE NoteName(v, k: INTEGER);   (* half tone k: C#4 *)
    VAR s: ARRAY 26 OF CHAR; t: ARRAY 3 OF CHAR; m: INTEGER;
  BEGIN s := "C C#D D#E F F#G G#A A#B "; m := k MOD 12; t[0] := s[2 * m]; t[1] := s[2 * m + 1]; IF t[1] = " " THEN t[1] := 0X END; t[2] := 0X; Add(v, t); AddN(v, k DIV 12 - 1)
  END NoteName;

  PROCEDURE Pitched(v, node: INTEGER; f: REAL);
  BEGIN IF node > 0 THEN DEC(node); AddN(v, node MOD 7); Add(v, ","); AddN(v, node DIV 7 MOD 7); Add(v, ","); AddN(v, node DIV 49) ELSE NoteName(v, Half(f)) END
  END Pitched;

  PROCEDURE Beat(s: INTEGER; up: BOOLEAN): INTEGER;   (* samples -> thousandths of a beat, on the grid *)
    VAR r: REAL; k: INTEGER;
  BEGIN r := FLT(s) / FLT(Synth9.Rate()) * FLT(tempo) / 60.0;
    IF grid = 0 THEN k := FLOOR(r * 100.0 + 0.5) * 10 ELSE k := FLOOR(r * FLT(grid) + 0.5); IF up & (k < 1) THEN k := 1 END; k := k * 1000 DIV grid END; IF up & (k < 10) THEN k := 10 END
    RETURN k
  END Beat;

  PROCEDURE SwapF(j: INTEGER);
    VAR f: REAL;
  BEGIN f := rF[j]; rF[j] := rF[j - 1]; rF[j - 1] := f
  END SwapF;

  PROCEDURE WriteNotes(from: INTEGER);   (* what is recorded, at the end of the song, from place from *)
    VAR i, j, k, at, a, d, dur, row: INTEGER; used: ARRAY NN OF BOOLEAN;
  BEGIN
    n[vSong] := from; b[vSong][from] := 0X; at := 0; dur := -1; row := 0;
    FOR i := 1 TO nr - 1 DO j := i; WHILE (j > 0) & (rA[j - 1] > rA[j]) DO k := rA[j]; rA[j] := rA[j - 1]; rA[j - 1] := k; k := rB[j]; rB[j] := rB[j - 1]; rB[j - 1] := k; k := rN[j]; rN[j] := rN[j - 1]; rN[j - 1] := k; SwapF(j); DEC(j) END END;
    FOR i := 0 TO nr - 1 DO used[i] := FALSE END;
    FOR i := 0 TO nr - 1 DO IF ~used[i] THEN
      a := Beat(rA[i], FALSE); d := Beat(rB[i] - rA[i], TRUE);
      IF row >= 8 THEN Ln(vSong); row := 0 END; IF row > 0 THEN Add(vSong, " ") END;
      IF a # at THEN IF a > at THEN Add(vSong, "-:"); AddT(vSong, a - at); dur := a - at ELSE Add(vSong, "@"); AddT(vSong, a) END; Add(vSong, " ") END;
      Pitched(vSong, rN[i], rF[i]); j := i + 1;
      WHILE (j < nr) & (j < i + 12) DO IF ~used[j] & (Beat(rA[j], FALSE) = a) & (ABS(Beat(rB[j] - rA[j], TRUE) - d) <= 1000 DIV (grid + 1)) THEN Add(vSong, "+"); Pitched(vSong, rN[j], rF[j]); used[j] := TRUE END; INC(j) END;
      IF d # dur THEN Add(vSong, ":"); AddT(vSong, d); dur := d END; at := a + d; INC(row)
    END END;
    Ln(vSong); caret[vSong] := n[vSong]; Seen(vSong)
  END WriteNotes;

  PROCEDURE FromEvents;   (* the song a place gave -> text *)
    VAR i, e: INTEGER;
  BEGIN nr := 0; IF Synth9.beats > 0 THEN tempo := Synth9.beats; grid := 8 ELSE tempo := 120; grid := 0 END;
    FOR i := 0 TO Synth9.EvN() - 1 DO e := Synth9.EvEnd(i);
      IF (e >= 0) & (nr < NN) THEN rA[nr] := FLOOR(FLT(Synth9.EvMs(i)) / 1000.0 * FLT(Synth9.Rate())); rB[nr] := FLOOR(FLT(e) / 1000.0 * FLT(Synth9.Rate())); rF[nr] := Synth9.EvHz(i); rN[nr] := 0; IF rF[nr] < 1.0 THEN rN[nr] := Synth9.EvNode(i) + 1; rF[nr] := NodeHz(rN[nr] - 1) END; INC(nr) END
    END;
    Clear(vSong); Add(vSong, "Song "); Add(vSong, songName); Ln(vSong); Add(vSong, "Tempo "); AddN(vSong, tempo); Add(vSong, "  Grid "); AddN(vSong, grid); Ln(vSong); Ln(vSong); WriteNotes(n[vSong]); top[vSong] := 0; caret[vSong] := 0
  END FromEvents;

  (* ---------- the files: /MUSIC/Name.Sound and /MUSIC/Name.Song, texts too ---------- *)

  PROCEDURE FileOf(v: INTEGER; name: ARRAY OF CHAR; VAR s: ARRAY OF CHAR);
    VAR i, j: INTEGER; e: ARRAY 8 OF CHAR;
  BEGIN Set(s, "/MUSIC/"); i := 7; j := 0; WHILE (j < LEN(name)) & (name[j] # 0X) & (i < LEN(s) - 8) DO s[i] := name[j]; INC(i); INC(j) END; IF v = vSound THEN e := ".Sound" ELSE e := ".Song" END; j := 0; WHILE e[j] # 0X DO s[i] := e[j]; INC(i); INC(j) END; s[i] := 0X
  END FileOf;

  PROCEDURE Store(v: INTEGER; name: ARRAY OF CHAR);
    VAR h, i: INTEGER; s: ARRAY 64 OF CHAR;
  BEGIN FileOf(v, name, s); h := File.Create(s);
    IF h < 0 THEN Mesh8.MakeDir("/MUSIC"); h := File.Create(s) END;
    IF h < 0 THEN Log("It could not be kept: "); Add(vLog, s) ELSE FOR i := 0 TO n[v] - 1 DO File.Write(h, ORD(b[v][i])) END; File.Close(h); Log("kept: "); Add(vLog, s) END; Seen(vLog)
  END Store;

  PROCEDURE Load(v: INTEGER; name: ARRAY OF CHAR);
    VAR h, c: INTEGER; s: ARRAY 64 OF CHAR;
  BEGIN FileOf(v, name, s); h := File.Open(s);
    IF h < 0 THEN Log("There is no "); Add(vLog, s)
    ELSE KeepIt(v); Clear(v); c := File.Read(h); WHILE (c >= 0) & (n[v] < TM - 2) DO IF c # 13 THEN b[v][n[v]] := CHR(c); INC(n[v]) END; c := File.Read(h) END; b[v][n[v]] := 0X; File.Close(h); IF v = vSound THEN Plainly END; Changed(v); open[v] := TRUE; Log("open: "); Add(vLog, s) END
  END Load;

  PROCEDURE Directory;   (* what is kept, as commands *)
    VAR k, r, i, j, m: INTEGER; nm: ARRAY 200 OF CHAR;
  BEGIN k := 0; m := 0; r := Mesh8.Entry("/MUSIC", 0, nm);
    WHILE (r >= 0) & (k < 2000) DO
      i := Len(nm); j := i; WHILE (j > 0) & (nm[j - 1] # ".") DO DEC(j) END;
      IF (j > 1) & (nm[j] >= "S") & (Low(nm[j]) = "s") & (Low(nm[j + 1]) = "o") THEN IF Low(nm[j + 2]) = "u" THEN nm[j - 1] := 0X; Log("  Sound.Open "); Add(vLog, nm); INC(m) ELSIF Low(nm[j + 2]) = "n" THEN nm[j - 1] := 0X; Log("  Song.Open "); Add(vLog, nm); INC(m) END END;
      INC(k); r := Mesh8.Entry("/MUSIC", k, nm)
    END;
    IF m = 0 THEN Log("Nothing kept yet: Store, at the top of a text, keeps it") END
  END Directory;

  (* ---------- the keys ---------- *)

  PROCEDURE Heard(): INTEGER;   (* where the music is now, in samples from the beginning of the song *)
    VAR p: INTEGER;
  BEGIN p := Synth9.Pos(); IF (p < 0) OR ~loop THEN p := Synth9.Played() - recAt END; IF p < 0 THEN p := 0 END
    RETURN p
  END Heard;

  PROCEDURE Begin(id: INTEGER; f: REAL; node: INTEGER);
  BEGIN
    Synth9.Press(f, id); ped[id] := FALSE; IF rec & (recFrom < 0) THEN recFrom := n[vSong]; recAt := Synth9.Played() END;   (* the first note is beat 0 *)
    fOf[id] := f; nodeOf[id] := node; t0Of[id] := Heard()
  END Begin;

  PROCEDURE End(id: INTEGER);
    VAR t: INTEGER;
  BEGIN Synth9.Let(id); ped[id] := FALSE;
    IF rec & (recFrom >= 0) & (nr < NN - 1) & (fOf[id] > 1.0) THEN
      t := Heard(); IF t < t0Of[id] THEN t := t + FLOOR(songBeats * 60.0 / FLT(tempo) * FLT(Synth9.Rate())) END; IF t - t0Of[id] < Synth9.Rate() DIV 50 THEN t := t0Of[id] + Synth9.Rate() DIV 50 END;
      rA[nr] := t0Of[id]; rB[nr] := t; rF[nr] := fOf[id]; rN[nr] := nodeOf[id]; INC(nr); WriteNotes(recFrom); ReadSong
    END;
    fOf[id] := 0.0
  END End;

  PROCEDURE Release(id: INTEGER); BEGIN IF pedal THEN ped[id] := TRUE ELSE End(id) END END Release;

  PROCEDURE AllUp;   (* nobody holds a key any more *)
    VAR c: INTEGER;
  BEGIN pedal := FALSE; mouse := -1; FOR c := 0 TO NQ - 1 DO IF was[c] OR ped[c] THEN was[c] := FALSE; End(c) END END
  END AllUp;

  PROCEDURE NoteOf(step: INTEGER; VAR f: REAL; VAR node: INTEGER): BOOLEAN;   (* piano: half tones from the lowest key; cube: 100 + x + 7 * row *)
    VAR k: INTEGER; ok: BOOLEAN;
  BEGIN ok := TRUE;
    IF step >= 100 THEN node := (step - 100) MOD 7 + 7 * ((step - 100) DIV 7 + oct - 1) + 49 * layer + 1; ok := (node <= 343) & ((step - 100) DIV 7 + oct - 1 <= 6); IF ok THEN f := NodeHz(node - 1) END
    ELSE k := 12 * (oct + 1) + step; node := 0; IF tuned THEN node := NodeAt(k) + 1; f := NodeHz(node - 1) ELSE f := Hz(k) END END
    RETURN ok
  END NoteOf;

  PROCEDURE InitKeys;   (* scan code -> half tones from the lowest C; 40 = nothing *)
    VAR i: INTEGER;
  BEGIN pow[0] := 1; FOR i := 1 TO 23 DO pow[i] := 2 * pow[i - 1] END; FOR i := 0 TO NQ - 1 DO stepOf[i] := -1; was[i] := FALSE; ped[i] := FALSE; fOf[i] := 0.0 END;
    stepOf[44] := 0; stepOf[31] := 1; stepOf[45] := 2; stepOf[32] := 3; stepOf[46] := 4; stepOf[47] := 5; stepOf[34] := 6; stepOf[48] := 7; stepOf[35] := 8; stepOf[49] := 9; stepOf[36] := 10; stepOf[50] := 11; stepOf[51] := 12; stepOf[38] := 13; stepOf[52] := 14; stepOf[39] := 15; stepOf[53] := 16;
    stepOf[16] := 12; stepOf[3] := 13; stepOf[17] := 14; stepOf[4] := 15; stepOf[18] := 16; stepOf[19] := 17; stepOf[6] := 18; stepOf[20] := 19; stepOf[7] := 20; stepOf[21] := 21; stepOf[8] := 22; stepOf[22] := 23;
    stepOf[23] := 24; stepOf[10] := 25; stepOf[24] := 26; stepOf[11] := 27; stepOf[25] := 28; stepOf[26] := 29; stepOf[13] := 30; stepOf[27] := 31
  END InitKeys;

  PROCEDURE StepOf(c: INTEGER): INTEGER;   (* the key of the machine -> what it plays; -1 *)
    VAR r: INTEGER;
  BEGIN r := -1;
    IF cube THEN IF (c >= 16) & (c <= 22) THEN r := 114 + c - 16 ELSIF (c >= 30) & (c <= 36) THEN r := 107 + c - 30 ELSIF (c >= 44) & (c <= 50) THEN r := 100 + c - 44 END
    ELSE r := stepOf[c] END
    RETURN r
  END StepOf;

  PROCEDURE Shift(d: INTEGER); BEGIN AllUp; oct := oct + d; IF cube THEN IF oct < 1 THEN oct := 1 ELSIF oct > 5 THEN oct := 5 END ELSIF oct < 0 THEN oct := 0 ELSIF oct > 7 THEN oct := 7 END END Shift;

  PROCEDURE Kind2(c: BOOLEAN); BEGIN AllUp; IF c # cube THEN cube := c; IF c THEN oct := 1 ELSE oct := 3 END END END Kind2;

  PROCEDURE Held(c: INTEGER): BOOLEAN;   (* the key with scan code c *)
  BEGIN RETURN ODD(Screen.Read(26 + c DIV 24) DIV pow[c MOD 24]) END Held;

  PROCEDURE Hands;   (* what is held, now *)
    VAR c, s, node, m: INTEGER; d, play: BOOLEAN; f: REAL;
  BEGIN
    hasHeld := Screen.Read(10) = HELD; IF Screen.Read(11) # beat THEN beat := Screen.Read(11); beatT := Clock.Ms() END;
    m := Screen.Read(5); play := hasHeld & (Clock.Ms() - beatT < 300) & (focus < 0) & (m DIV 2 = 0);
    IF hasHeld THEN
      d := play & Held(57); IF ~d & pedal THEN pedal := FALSE; FOR c := 0 TO NQ - 1 DO IF ped[c] THEN End(c) END END END; pedal := d;
      FOR c := 1 TO 79 DO
        d := play & Held(c);
        IF d & ~was[c] THEN
          IF cube & (c >= 2) & (c <= 8) THEN layer := c - 2 ELSE s := StepOf(c); IF s >= 0 THEN IF NoteOf(s, f, node) THEN was[c] := TRUE; Begin(c, f, node) END END END
        ELSIF ~d & was[c] THEN was[c] := FALSE; Release(c) END
      END
    END
  END Hands;

  PROCEDURE Away*;   (* another screen is seen: the held notes end; the song goes on *)
  BEGIN IF ready THEN ready := FALSE; IF rec THEN rec := FALSE END; AllUp END
  END Away;

  (* ---------- the commands ---------- *)

  PROCEDURE StartSong; BEGIN ReadSong; Synth9.SetLoop(loop); IF nev = 0 THEN Log("There are no notes yet: Song.Record, or write some") ELSE recAt := Synth9.At(); Synth9.PlayEv(TRUE) END END StartSong;

  PROCEDURE StopSong; BEGIN rec := FALSE; Synth9.PlayEv(FALSE); AllUp END StopSong;

  PROCEDURE Title(v: INTEGER);   (* a song that has nothing yet gets its first rows *)
    VAR p, a, z: INTEGER;
  BEGIN p := 0; IF ~Token(v, p, a, z) THEN Clear(v); Add(v, "Song "); Add(v, songName); Ln(v); Add(v, "Tempo "); AddN(v, tempo); Add(v, "  Grid "); AddN(v, grid); Ln(v); Ln(v) END
  END Title;

  PROCEDURE Record;
  BEGIN
    IF rec THEN StopSong; Log("Stopped: "); AddN(vLog, nr); Add(vLog, " notes")
    ELSE KeepIt(vSong); Title(vSong); ReadSong; nr := 0; focus := -1; AllUp;
      IF nev > 0 THEN IF b[vSong][n[vSong] - 1] # 0AX THEN Ln(vSong) END; Add(vSong, "Voice"); Ln(vSong); recFrom := n[vSong]; Synth9.SetLoop(loop); recAt := Synth9.At(); Synth9.PlayEv(TRUE); Log("It records over the song, from its beginning")
      ELSE IF b[vSong][n[vSong] - 1] # 0AX THEN Ln(vSong) END; recFrom := -1; Log("It records: the first note you play is beat 0") END;
      rec := TRUE
    END
  END Record;

  PROCEDURE Example;   (* a small song of our own *)
  BEGIN KeepIt(vSong); Clear(vSong); Add(vSong, "Song Lavender"); Ln(vSong); Add(vSong, "Tempo 96  Grid 8  Length 16"); Ln(vSong); Ln(vSong);
    Add(vSong, "Voice melody"); Ln(vSong); Add(vSong, "E5:1 G5:0.5 A5 B5:1.5 A5:0.5 | G5:1 E5:0.5 D5 E5:2"); Ln(vSong); Add(vSong, "E5:1 G5:0.5 A5 B5:1 D6 | C6:0.5 B5 A5 G5 A5:2"); Ln(vSong); Ln(vSong);
    Add(vSong, "Voice chords"); Ln(vSong); Add(vSong, "A3+C4+E4:2 E3+G3+B3 F3+A3+C4 C3+E3+G3"); Ln(vSong); Add(vSong, "A3+C4+E4:2 G3+B3+D4 F3+A3+C4 A3+C4+E4"); Ln(vSong); Changed(vSong); top[vSong] := 0
  END Example;

  PROCEDURE Show(v: INTEGER); BEGIN open[v] := TRUE; IF grown >= 0 THEN grown := -1 END END Show;

  PROCEDURE Do(v, a, z: INTEGER);   (* the command [a, z) of text v, with the word after it *)
    VAR p, q, r, i, d: INTEGER; s: ARRAY 40 OF CHAR; m, w: INTEGER; ok: BOOLEAN;
  BEGIN
    p := z; WHILE (p < n[v]) & (b[v][p] = " ") & (p < z + 2) DO INC(p) END; s[0] := 0X;   (* its word stands right after it *)
    IF (p < n[v]) & (b[v][p] > " ") THEN q := p; IF Token(v, p, q, r) THEN IF ~IsCommand(v, q, r) THEN i := 0; WHILE (q + i < r) & (i < 30) DO s[i] := b[v][q + i]; INC(i) END; s[i] := 0X END END END;
    m := a; WHILE b[v][m] # "." DO INC(m) END; w := m + 1; ok := TRUE;
    IF Is(v, a, m, "Sound") THEN
      IF Is(v, w, z, "Store") THEN IF s[0] = 0X THEN Store(vSound, soundName) ELSE soundName := s; WriteSound; Store(vSound, s) END ELSIF Is(v, w, z, "Open") THEN IF s[0] # 0X THEN Load(vSound, s) END
      ELSIF Is(v, w, z, "Text") THEN Show(vSound) ELSIF Is(v, w, z, "Undo") THEN Swap(vSound); Changed(vSound) ELSE ok := Preset(v, w, z); IF ok THEN Log("Sound "); Add(vLog, soundName) END END
    ELSIF Is(v, a, m, "Song") THEN
      IF Is(v, w, z, "Record") THEN Record ELSIF Is(v, w, z, "Play") THEN StartSong ELSIF Is(v, w, z, "Stop") THEN StopSong
      ELSIF Is(v, w, z, "Loop") THEN loop := ~loop; Synth9.SetLoop(loop); IF loop THEN Log("The song goes round; what you record comes back at the next round") ELSE Log("The song plays once") END
      ELSIF Is(v, w, z, "New") THEN StopSong; KeepIt(vSong); Clear(vSong); songName := "New"; Title(vSong); Changed(vSong) ELSIF Is(v, w, z, "Undo") THEN Swap(vSong); Changed(vSong)
      ELSIF Is(v, w, z, "Store") THEN IF s[0] = 0X THEN Store(vSong, songName) ELSE Store(vSong, s) END ELSIF Is(v, w, z, "Open") THEN IF s[0] # 0X THEN Load(vSong, s); top[vSong] := 0 END
      ELSIF Is(v, w, z, "Example") THEN Example; Log("Song Lavender: Song.Play plays it") ELSIF Is(v, w, z, "Text") THEN Show(vSong) ELSIF Is(v, w, z, "Directory") THEN Directory ELSE ok := FALSE END
    ELSIF Is(v, a, m, "Place") THEN i := ORD(s[0]) - 48; IF (i < 1) OR (i > 7) THEN Log("The places are 1 .. 7")
      ELSIF Is(v, w, z, "Store") THEN ReadSong; Synth9.Beats(tempo); IF Synth9.SavePlace(i) THEN Log("In place "); AddN(vLog, i) ELSE Log("It could not be kept") END
      ELSIF Is(v, w, z, "Open") THEN StopSong; KeepIt(vSong); KeepIt(vSound); IF Synth9.LoadPlace(i) THEN soundName := "Place"; songName := "Place"; WriteSound; FromEvents; ReadSong; Log("Place "); AddN(vLog, i) ELSE Log("Nothing in place "); AddN(vLog, i) END ELSE ok := FALSE END
    ELSIF Is(v, a, m, "Keys") THEN
      IF Is(v, w, z, "Piano") THEN Kind2(FALSE) ELSIF Is(v, w, z, "Cube") THEN Kind2(TRUE) ELSIF Is(v, w, z, "Higher") THEN Shift(1) ELSIF Is(v, w, z, "Lower") THEN Shift(-1)
      ELSIF Is(v, w, z, "Tuned") THEN tuned := ~tuned; AllUp; IF tuned THEN Log("The piano is tuned as the cube: each key the node nearest to it") ELSE Log("The piano is tuned as pianos are") END ELSE ok := FALSE END
    ELSIF Is(v, a, m, "Synth") THEN IF Is(v, w, z, "Screens") THEN AllUp; screens := TRUE ELSIF Is(v, w, z, "Silence") THEN StopSong; Synth9.Hush ELSIF Is(v, w, z, "Log") THEN Show(vLog) ELSE ok := FALSE END
    ELSE ok := FALSE
    END;
    IF ~ok THEN Log("I do not know it: "); FOR d := a TO z - 1 DO s[0] := b[v][d]; s[1] := 0X; Add(vLog, s) END END
  END Do;

  PROCEDURE ToolText;
    PROCEDURE L(s: ARRAY OF CHAR); BEGIN Add(vTool, s); Ln(vTool) END L;
  BEGIN Clear(vTool);
    L("The keys of the machine play: Z S X D C .. and"); L("Q 2 W 3 E .., as long as they are held. Space is"); L("the pedal. A click in a text writes there, Esc"); L("gives the keys back to the music."); L("");
    L("SOUNDS"); L("  Sound.Piano    Sound.Organ    Sound.Strings"); L("  Sound.Flute    Sound.Reed     Sound.Harp"); L("  Sound.Bell     Sound.Glass    Sound.Bass"); L("  Sound.Wind     Sound.Cube     as it began"); L("  Sound.Store Mine     Sound.Open Mine"); L("");
    L("A number changes with the wheel, or pulled left"); L("and right with the button held."); L("");
    L("THE SONG"); L("  Song.Record    Song.Play      Song.Stop"); L("  Song.Loop      Song.New       Song.Undo"); L("  Song.Example   Song.Directory"); L("  Song.Store Evening   Song.Open Evening"); L("  C4:1 a note, one beat     C4+E4+G4:2 a chord"); L("  -:1 silence   3,2,5:1 a node of the cube"); L("  Voice: again from the beginning, with the others"); L("");
    L("THE KEYS"); L("  Keys.Piano     Keys.Cube      Keys.Tuned"); L("  Keys.Lower     Keys.Higher    or the arrows"); L("");
    L("THE SEVEN PLACES (Philomel and the games know them)"); L("  Place.Store 1  Place.Open 1"); L("");
    L("  Synth.Silence  Synth.Screens  the synth as it was"); L("  Sound.Text     Song.Text      Synth.Log")
  END ToolText;

  (* ---------- the wheel on a number, on a note ---------- *)

  PROCEDURE Replace(v, a, z: INTEGER; VAR s: ARRAY OF CHAR);   (* [a, z) := s; the columns after it stay where they were, if there are blanks *)
    VAR i, d, l: INTEGER;
  BEGIN l := Len(s); i := caret[v]; d := l - (z - a); Delete(v, a, z - a); caret[v] := a; FOR d := 0 TO l - 1 DO Insert(v, s[d]) END; d := l - (z - a);
    WHILE (d > 0) & (b[v][a + l] = " ") & (b[v][a + l + 1] = " ") DO Delete(v, a + l, 1); DEC(d) END;
    IF (d < 0) & (b[v][a + l] = " ") & (v = vSound) THEN caret[v] := a + l; WHILE d < 0 DO Insert(v, " "); INC(d) END END; caret[v] := i; IF caret[v] > n[v] THEN caret[v] := n[v] END
  END Replace;

  PROCEDURE Turn(v, at, dir: INTEGER): BOOLEAN;   (* the number or the note at place at: one step up or down *)
    VAR p, q, a, z, x, k, st, node, lab: INTEGER; f: REAL; s: ARRAY 40 OF CHAR; ok, fine: BOOLEAN; keep: INTEGER;
  BEGIN ok := FALSE; a := at; WHILE (a > 0) & (b[v][a - 1] > " ") DO DEC(a) END; p := a; fine := ODD(Screen.Read(5)); keep := n[vLog];
    IF (at < n[v]) & (b[v][at] > " ") & Token(v, p, a, z) & (v <= vSong) & ~Line1(v, a) THEN
      q := a;
      IF Num(v, q, z, x) & (q = z) & (b[v][a] # "-") OR (v = vSound) & (b[v][a] = "-") & (z > a + 1) THEN   (* a number alone: how far it goes depends on the word before it *)
        q := a; ok := Num(v, q, z, x); p := a; WHILE (p > 0) & (b[v][p - 1] <= " ") DO DEC(p) END; q := p; WHILE (q > 0) & (b[v][q - 1] > " ") DO DEC(q) END; lab := Label(v, q, p);
        IF lab = 20 THEN ok := FALSE ELSIF lab = 21 THEN st := 500; IF fine THEN st := 10 END; IF ~fine & (x MOD 500 # 0) THEN x := x DIV 500 * 500; IF dir < 0 THEN x := x + 500 END END
        ELSIF fine OR (lab = 22) OR (lab = 5) OR (lab = 2) THEN st := 1000 ELSIF (lab = 1) OR (lab = 3) OR (lab = 4) OR (lab = 7) OR (lab = 11) THEN st := x DIV 12000 * 1000; IF st < 1000 THEN st := 1000 END ELSIF v = vSong THEN st := 1000 ELSE st := 5000; x := x DIV 5000 * 5000 END;
        IF ok THEN x := x + dir * st; IF (lab # 22) & (x < 0) THEN x := 0 END; IF (lab = 21) & (x < 10) THEN x := 10 END END
      ELSIF v = vSong THEN   (* a note: before the : its pitch, after it how long *)
        q := a; WHILE (q < z) & (b[v][q] # ":") DO INC(q) END;
        IF (at > q) & (q < z) THEN INC(q); a := q; IF Num(v, q, z, x) THEN ok := TRUE; IF dir > 0 THEN x := x * 2 ELSE x := x DIV 2 END; IF x < 125 THEN x := 125 ELSIF x > 32000 THEN x := 32000 END END
        ELSE p := a; WHILE ~ok & (p < q) DO k := p; IF Pitch(v, p, q, node, f) THEN IF at < p THEN ok := TRUE; a := k; z := p END; IF (p < q) & (b[v][p] = "+") THEN INC(p) END ELSE p := q END END;
          IF ok THEN IF node > 0 THEN DEC(node); node := node + dir; IF node < 0 THEN node := 0 ELSIF node > 342 THEN node := 342 END; Pitched(vLog, node + 1, f) ELSE k := Half(f) + dir; IF k < 12 THEN k := 12 ELSIF k > 119 THEN k := 119 END; NoteName(vLog, k); node := 0 END;
            k := 0; WHILE keep + k < n[vLog] DO s[k] := b[vLog][keep + k]; INC(k) END; s[k] := 0X; x := -1000000 END
        END
      END;
      IF ok THEN IF x # -1000000 THEN AddT(vLog, x); k := 0; WHILE keep + k < n[vLog] DO s[k] := b[vLog][keep + k]; INC(k) END; s[k] := 0X END; n[vLog] := keep; b[vLog][keep] := 0X; Replace(v, a, z, s); Changed(v) END
    END
    RETURN ok
  END Turn;

  (* ---------- the picture ---------- *)

  PROCEDURE Txt(x, y: INTEGER; s: ARRAY OF CHAR; c: INTEGER); BEGIN OllGL6.Raw2D(x, y, s, LW, c) END Txt;

  PROCEDURE In(x, y, w, h: INTEGER): BOOLEAN; BEGIN RETURN (mx >= x) & (mx < x + w) & (my >= y) & (my < y + h) END In;

  PROCEDURE Place;   (* where the four texts are *)
    VAR l, h: INTEGER;
  BEGIN KY := D - 152; l := W * 62 DIV 100; FOR h := 0 TO 3 DO vw[h] := 0; vh[h] := 0; vy[h] := 0; vx[h] := 0 END;
    IF grown >= 0 THEN vx[grown] := 0; vy[grown] := 0; vw[grown] := W; vh[grown] := KY
    ELSE
      vw[vSound] := l; vw[vSong] := l; h := 13 * LH + TH + 10; IF h > KY * 6 DIV 10 THEN h := KY * 6 DIV 10 END; IF ~open[vSong] THEN h := KY ELSIF ~open[vSound] THEN h := 0 END; vh[vSound] := h; vy[vSong] := h; vh[vSong] := KY - h;
      vx[vLog] := l; vx[vTool] := l; vw[vLog] := W - l; vw[vTool] := W - l; h := 5 * LH + TH + 8; IF ~open[vLog] THEN h := 0 END; vh[vLog] := h; vy[vTool] := h; vh[vTool] := KY - h
    END
  END Place;

  PROCEDURE Which(x, y: INTEGER): INTEGER;   (* the text at (x, y); -1 *)
    VAR v, r: INTEGER;
  BEGIN r := -1; FOR v := 0 TO 3 DO IF (vh[v] > 0) & (vw[v] > 0) & (x >= vx[v]) & (x < vx[v] + vw[v]) & (y >= vy[v]) & (y < vy[v] + vh[v]) THEN r := v END END
    RETURN r
  END Which;

  PROCEDURE CharAt(v, x, y: INTEGER): INTEGER;   (* the place in the text at (x, y); -1 = after the end of a row *)
    VAR p, k, c, e: INTEGER;
  BEGIN p := top[v]; k := (y - vy[v] - TH - 4) DIV LH; WHILE (k > 0) & (p <= n[v]) DO p := Next(v, p); DEC(k) END; c := (x - vx[v] - 14) DIV LW;
    IF (p > n[v]) OR (c < 0) THEN p := -1 ELSE e := Next(v, p); IF (p + c >= e) OR (p + c >= n[v]) THEN p := -1 ELSIF b[v][p + c] = 0AX THEN p := -1 ELSE p := p + c END END
    RETURN p
  END CharAt;

  PROCEDURE CaretAt(v, x, y: INTEGER): INTEGER;   (* where a click writes *)
    VAR p, k, c, e: INTEGER;
  BEGIN p := top[v]; k := (y - vy[v] - TH - 4) DIV LH; WHILE (k > 0) & (Next(v, p) <= n[v]) DO p := Next(v, p); DEC(k) END; c := (x - vx[v] - 14 + LW DIV 2) DIV LW; IF c < 0 THEN c := 0 END; e := Next(v, p) - 1; IF e > n[v] THEN e := n[v] END; p := p + c; IF p > e THEN p := e END
    RETURN p
  END CaretAt;

  PROCEDURE Words(v: INTEGER; VAR s: ARRAY OF CHAR);   (* the words of the title of text v *)
  BEGIN IF v = vSound THEN Set(s, "Close Grow Store Undo") ELSIF v = vSong THEN Set(s, "Close Grow Record Play Stop Loop Store Undo") ELSIF v = vLog THEN Set(s, "Close Grow Clear") ELSE Set(s, "Grow") END
  END Words;

  PROCEDURE TitleDo(v, k: INTEGER);   (* word k of the title of text v *)
  BEGIN
    IF v = vTool THEN INC(k) END;
    IF k = 0 THEN open[v] := FALSE; grown := -1; IF focus = v THEN focus := -1 END; IF ~open[vSound] & ~open[vSong] THEN open[1 - v] := TRUE END ELSIF k = 1 THEN IF grown = v THEN grown := -1 ELSE grown := v END
    ELSIF v = vLog THEN Clear(vLog) ELSIF v = vSound THEN IF k = 2 THEN Store(vSound, soundName) ELSE Swap(vSound); Changed(vSound) END
    ELSIF k = 2 THEN Record ELSIF k = 3 THEN StartSong ELSIF k = 4 THEN StopSong ELSIF k = 5 THEN loop := ~loop; Synth9.SetLoop(loop) ELSIF k = 6 THEN Store(vSong, songName) ELSE Swap(vSong); Changed(vSong) END
  END TitleDo;

  PROCEDURE Boxes(x, y: INTEGER; s: ARRAY OF CHAR; lit1, lit2: INTEGER): INTEGER;   (* words in small boxes, as the titles of the Oberon have; the one under the pointer, -1 *)
    VAR i, j, k, r, c: INTEGER; w: ARRAY 24 OF CHAR;
  BEGIN i := 0; k := 0; r := -1;
    WHILE (i < LEN(s)) & (s[i] # 0X) DO j := 0; WHILE (i < LEN(s)) & (s[i] > " ") DO w[j] := s[i]; INC(i); INC(j) END; w[j] := 0X; WHILE (i < LEN(s)) & (s[i] = " ") DO INC(i) END;
      c := dark; IF (k = lit1) OR (k = lit2) THEN c := gold END; OllGL6.Rect2D(x, y + 3, j * LW + 10, TH - 6, c); IF In(x, y, j * LW + 10, TH) THEN r := k; IF c = dark THEN OllGL6.Rect2D(x, y + 3, j * LW + 10, TH - 6, title2) END END;
      IF c = gold THEN Txt(x + 5, y + 8, w, paper) ELSE Txt(x + 5, y + 8, w, ink) END; x := x + j * LW + 18; INC(k)
    END
    RETURN r
  END Boxes;

  PROCEDURE Kind(v, a, z: INTEGER): INTEGER;   (* how the word is drawn *)
    VAR k, q, x, i: INTEGER; cap: BOOLEAN;
  BEGIN k := kPlain; q := a;
    IF IsCommand(v, a, z) THEN k := kCommand
    ELSIF v = vSound THEN IF Line1(v, a) THEN IF Is(v, a, z, "sound") THEN k := kHead ELSE k := kPlain END ELSIF Num(v, q, z, x) & (q = z) THEN k := kNumber ELSIF (Label(v, a, z) >= 0) OR (WaveOf(v, a, z) >= 0) OR Is(v, a, z, "on") OR Is(v, a, z, "off") OR Is(v, a, z, "low") OR Is(v, a, z, "high") OR Is(v, a, z, "band") THEN k := kWord ELSE k := kWrong END
    ELSIF v = vSong THEN IF Line1(v, a) THEN IF Is(v, a, z, "song") OR Is(v, a, z, "voice") THEN k := kHead END ELSIF Is(v, a, z, "tempo") OR Is(v, a, z, "grid") OR Is(v, a, z, "length") OR (b[v][a] = "|") THEN k := kWord ELSIF b[v][a] = "@" THEN k := kNumber
      ELSIF NoteToken(v, a, z, x, 0, FALSE) THEN k := kNote ELSIF Num(v, q, z, x) & (q = z) THEN k := kNumber ELSE k := kWrong END
    ELSIF v = vTool THEN cap := z > a + 1; FOR i := a TO z - 1 DO IF (b[v][i] >= "a") & (b[v][i] <= "z") OR (b[v][i] >= "0") & (b[v][i] <= "9") OR (b[v][i] = ".") THEN cap := FALSE END END; IF cap THEN k := kHead END
    END
    RETURN k
  END Kind;

  PROCEDURE Viewer(v: INTEGER);
    VAR p, e, r, a, z, q, i, x, y, c, k, h, pos: INTEGER; s: ARRAY 200 OF CHAR; now: BOOLEAN; row: INTEGER;
  BEGIN
    IF vh[v] > TH THEN
      IF v = focus THEN c := title2 ELSE c := title1 END; OllGL6.Rect2D(vx[v], vy[v], vw[v], TH, c); OllGL6.Rect2D(vx[v], vy[v] + TH - 1, vw[v], 1, line); IF vx[v] > 0 THEN OllGL6.Rect2D(vx[v], vy[v], 1, vh[v], line) END;
      IF v = vSound THEN s := "Sound.Text" ELSIF v = vSong THEN s := "Song.Text" ELSIF v = vLog THEN s := "Synth.Log" ELSE s := "Synth.Tool" END; OllGL6.Bold(TRUE); Txt(vx[v] + 7, vy[v] + 8, s, gold); OllGL6.Bold(FALSE);
      Words(v, s); c := -1; k := -1; IF v = vSong THEN IF rec THEN k := 2 ELSIF Synth9.Pos() >= 0 THEN k := 3 END; IF loop THEN c := 5 END END; i := Boxes(vx[v] + 110, vy[v], s, k, c);
      x := vx[v] + 14; y := vy[v] + TH + 4; p := top[v]; row := 0; pos := -1; IF v = vSong THEN pos := Synth9.Pos() END;
      WHILE (row < RowsIn(v)) & (p <= n[v]) DO
        e := Next(v, p); r := p; IF e > n[v] THEN q := n[v] ELSE q := e END;
        WHILE r < q DO
          IF b[v][r] <= " " THEN INC(r)
          ELSE a := r; WHILE (a > 0) & (b[v][a - 1] > " ") DO DEC(a) END; z := r; WHILE (z < n[v]) & (b[v][z] > " ") DO INC(z) END; k := Kind(v, a, z); IF z > q THEN z := q END; h := z - r; IF h > 190 THEN h := 190 END;
            FOR i := 0 TO h - 1 DO s[i] := b[v][r + i] END; s[h] := 0X; i := x + (r - p) * LW; c := ink;
            now := FALSE; IF (pos >= 0) & (k = kNote) THEN c := 0; WHILE c < nev DO IF (evP[c] = a) & (evA[c] <= pos) & (pos < evB[c]) THEN now := TRUE; c := nev ELSE INC(c) END END; c := ink END;
            IF now THEN OllGL6.Rect2D(i - 2, y + row * LH - 1, h * LW + 4, LH - 1, gold); c := paper
            ELSIF k = kCommand THEN c := bright; IF In(i, y + row * LH, h * LW, LH) & ~down THEN OllGL6.Rect2D(i - 2, y + row * LH - 1, h * LW + 4, LH, gold); c := paper ELSE OllGL6.Rect2D(i, y + row * LH + LH - 4, h * LW, 1, bright) END
            ELSIF (k = kNumber) OR (k = kNote) THEN c := bright; IF (v <= vSong) & (numV < 0) & In(i, y + row * LH, h * LW, LH) THEN OllGL6.Rect2D(i - 2, y + row * LH - 1, h * LW + 4, LH - 1, title2) END ELSIF k = kWrong THEN c := red ELSIF k = kHead THEN c := gold; OllGL6.Bold(TRUE) ELSIF k = kPlain THEN IF v <= vSong THEN c := dim END END;
            Txt(i, y + row * LH + 4, s, c); OllGL6.Bold(FALSE); r := z
          END
        END;
        IF (v = focus) & (caret[v] >= p) & ((caret[v] < e) OR (caret[v] = n[v]) & (e > n[v])) & (Clock.Ms() DIV 500 MOD 2 = 0) THEN OllGL6.Rect2D(x + (caret[v] - p) * LW - 1, y + row * LH, 2, LH - 2, gold) END;
        p := e; INC(row)
      END;
      IF (p <= n[v]) OR (top[v] > 0) THEN h := vh[v] - TH; i := h * (p - top[v]) DIV (n[v] + 1); IF i < 14 THEN i := 14 END; k := FLOOR(FLT(h - i) * FLT(top[v]) / FLT(n[v] + 1)); OllGL6.Rect2D(vx[v] + 1, vy[v] + TH, 6, h, dark); OllGL6.Rect2D(vx[v] + 1, vy[v] + TH + k, 6, i, line) END
    END
  END Viewer;

  PROCEDURE Black(k: INTEGER): BOOLEAN; BEGIN k := k MOD 12; RETURN (k = 1) OR (k = 3) OR (k = 6) OR (k = 8) OR (k = 10) END Black;

  PROCEDURE WhiteX(k: INTEGER): INTEGER;   (* how many white keys are before half tone k *)
    VAR m: INTEGER;
  BEGIN m := k MOD 12; RETURN k DIV 12 * 7 + (m * 7 + 5) DIV 12
  END WhiteX;

  PROCEDURE KeyAt(x, y: INTEGER): INTEGER;   (* the key drawn at (x, y): a step for NoteOf; -1 *)
    VAR r, k, w, u: INTEGER;
  BEGIN r := -1; y := y - KY - TH;
    IF (y >= 0) & (KY + TH + y < D) THEN
      IF cube THEN IF y < 3 * ((D - KY - TH) DIV 3) THEN r := 100 + x * 7 DIV W + 7 * (2 - y DIV ((D - KY - TH) DIV 3)) END
      ELSE w := W DIV 20; FOR k := 0 TO 33 DO u := WhiteX(k) * w; IF ~Black(k) & (x >= u) & (x < u + w) THEN r := k END END; IF y < (D - KY - TH) * 6 DIV 10 THEN FOR k := 0 TO 33 DO IF Black(k) THEN u := WhiteX(k) * w; IF (x >= u - w * 3 DIV 10) & (x < u + w * 3 DIV 10) THEN r := k END END END END END
    END
    RETURN r
  END KeyAt;

  PROCEDURE Names(step: INTEGER; VAR s: ARRAY OF CHAR);   (* which keys of the machine play this step *)
    VAR lo, up: ARRAY 40 OF CHAR; k: INTEGER;
  BEGIN lo := "ZSXDCVGBHNJM,L.;/"; up := "Q2W3ER5T6Y7UI9O0P[=]"; k := 0; IF (step >= 12) & (step < 32) THEN s[0] := up[step - 12]; k := 1 END; IF step < 17 THEN IF k = 1 THEN s[1] := " "; k := 2 END; s[k] := lo[step]; INC(k) END; s[k] := 0X
  END Names;

  PROCEDURE Glow(k: INTEGER): BOOLEAN;   (* does half tone k sound now (a key, or the song)? *)
  BEGIN RETURN (k >= 0) & (k < 128) & (lit[k] = 1) END Glow;

  PROCEDURE KeyBoard;
    VAR k, x, w, h, c, v, y0, y1, i, r, half: INTEGER; s: ARRAY 40 OF CHAR; f, g: REAL; node: INTEGER; on: BOOLEAN;
  BEGIN
    OllGL6.Rect2D(0, KY, W, TH, title1); OllGL6.Rect2D(0, KY, W, 1, line); OllGL6.Bold(TRUE); Txt(7, KY + 8, "Keys", gold); OllGL6.Bold(FALSE); h := D - KY - TH; y0 := KY + TH;
    IF cube THEN c := 1 ELSE c := 0 END; IF tuned & ~cube THEN k := 2 ELSE k := -1 END; r := Boxes(60, KY, "Piano Cube Tuned Lower Higher", c, k); s := "C3 "; x := 440;
    FOR k := 0 TO 127 DO lit[k] := 0 END; g := 0.0; FOR v := 0 TO 7 DO f := Synth9.Voice(v); IF f > 0.0 THEN g := f; k := Half(f); IF (k >= 0) & (k < 128) & (~tuned OR (Synth9.Pos() >= 0)) THEN lit[k] := 1 END END END;
    IF tuned & ~cube THEN FOR k := 1 TO 79 DO IF was[k] & (stepOf[k] >= 0) THEN lit[12 * (oct + 1) + stepOf[k]] := 1 END END; IF mouse >= 0 THEN lit[12 * (oct + 1) + mouse] := 1 END END;
    IF cube THEN Txt(x, KY + 8, "layer z", dim); i := Boxes(x + 72, KY, "1 2 3 4 5 6 7", layer, -1) ELSE Txt(x, KY + 8, "from C", dim); s[0] := CHR(48 + oct); s[1] := 0X; Txt(x + 56, KY + 8, s, bright) END;
    IF cube THEN x := x + 300 ELSE x := x + 140 END; IF focus >= 0 THEN Txt(x, KY + 8, "the keys write: Esc, and they play", red) ELSIF rec THEN IF Clock.Ms() DIV 400 MOD 2 = 0 THEN OllGL6.Circle2D(x + 8, KY + 13, 6, red) END; Txt(x + 24, KY + 8, "it records", red)
    ELSIF g > 0.0 THEN Synth9.NoteName(g, s); IF s[1] = "+" THEN s[1] := "#" END; OllGL6.Bold(TRUE); Txt(x, KY + 8, s, bright); OllGL6.Bold(FALSE); i := FLOOR(g * 10.0 + 0.5); k := n[vLog]; AddT(vLog, i * 100); Add(vLog, " Hz"); v := 0; WHILE (k + v < n[vLog]) & (v < 38) DO s[v] := b[vLog][k + v]; INC(v) END; s[v] := 0X; n[vLog] := k; b[vLog][k] := 0X; Txt(x + 54, KY + 8, s, dim)
    ELSIF ~hasHeld THEN Txt(x, KY + 8, "touch the keys", dim) END;
    w := W - 1000; IF w > 340 THEN w := 340 END; x := W - w - 8; OllGL6.Rect2D(x, KY + 3, w, TH - 6, dark); y1 := KY + 13 - Synth9.Wave(0) * 9 DIV 32000; FOR i := 1 TO 85 DO k := KY + 13 - Synth9.Wave(i * 6) * 9 DIV 32000; OllGL6.Line2D(x + (i - 1) * w DIV 85, y1, x + i * w DIV 85, k, 1, bright); y1 := k END;
    IF cube THEN
      h := h DIV 3;
      FOR i := 0 TO 2 DO FOR k := 0 TO 6 DO
        x := k * W DIV 7; y1 := y0 + (2 - i) * h; on := NoteOf(100 + k + 7 * i, f, node); half := i + oct - 1; c := OllGL6.RGB(50 + k * 28, 40 + half * 28, 70 + layer * 28); IF ~on THEN c := dark END;
        FOR v := 0 TO 7 DO g := Synth9.Voice(v); IF on & (ABS(g - f) < 0.01) THEN c := gold END END; OllGL6.Rect2D(x + 1, y1 + 1, W DIV 7 - 2, h - 2, c);
        IF on THEN Synth9.NoteName(f, s); IF s[1] = "+" THEN s[1] := "#" END; IF c = gold THEN c := paper ELSE c := OllGL6.RGB(255, 255, 255) END; Txt(x + 12, y1 + h DIV 2 - 5, s, c); IF i = 2 THEN s := "QWERTYU" ELSIF i = 1 THEN s := "ASDFGHJ" ELSE s := "ZXCVBNM" END; s[0] := s[k]; s[1] := 0X; OllGL6.Bold(TRUE); Txt((k + 1) * W DIV 7 - 24, y1 + h DIV 2 - 5, s, c); OllGL6.Bold(FALSE) END
      END END
    ELSE
      w := W DIV 20;
      FOR k := 0 TO 33 DO IF ~Black(k) THEN x := WhiteX(k) * w; c := ivory; IF Glow(12 * (oct + 1) + k) THEN c := gold END; r := w - 2; IF WhiteX(k) = 19 THEN r := W - x - 1 END; OllGL6.Rect2D(x + 1, y0 + 1, r, h - 1, c); OllGL6.Rect2D(x + 1, y0 + h - 5, r, 5, OllGL7.RGBA(60, 20, 90, 60));
        Names(k, s); OllGL6.Bold(TRUE); Txt(x + (w - Len(s) * LW) DIV 2, y0 + h - 46, s, OllGL6.RGB(96, 44, 150)); OllGL6.Bold(FALSE); IF k MOD 12 = 0 THEN s := "C"; s[1] := CHR(48 + oct + k DIV 12); s[2] := 0X; Txt(x + (w - 2 * LW) DIV 2, y0 + h - 24, s, OllGL6.RGB(150, 120, 170)) END END END;
      FOR k := 0 TO 33 DO IF Black(k) THEN x := WhiteX(k) * w - w * 3 DIV 10; c := OllGL6.RGB(34, 10, 58); r := w * 6 DIV 10; v := h * 6 DIV 10; OllGL6.Round2D(x - 1, y0, r + 2, v + 1, 6, OllGL6.RGB(34, 10, 58)); OllGL6.Rect2D(x - 1, y0, r + 2, 6, OllGL6.RGB(34, 10, 58)); IF Glow(12 * (oct + 1) + k) THEN c := gold; OllGL6.Round2D(x + 1, y0, r - 2, v - 1, 4, c); OllGL6.Rect2D(x + 1, y0, r - 2, 6, c) END; IF c = gold THEN c := paper ELSE c := bright END; Names(k, s); Txt(x + (w * 6 DIV 10 - Len(s) * LW) DIV 2, y0 + h * 6 DIV 10 - 22, s, c) END END;
      OllGL6.Rect2D(0, y0 - 1, W, 1, line)
    END
  END KeyBoard;

  (* ---------- the hands: mouse and keys ---------- *)

  PROCEDURE Editing*(): BOOLEAN; BEGIN RETURN screens OR (focus >= 0) OR (grown >= 0) OR rec END Editing;
  PROCEDURE Escape*; BEGIN IF screens THEN screens := FALSE; WriteSound; hasHeld := FALSE ELSIF focus >= 0 THEN focus := -1 ELSIF rec THEN Record ELSE grown := -1 END END Escape;
  PROCEDURE Screens*(): BOOLEAN; BEGIN RETURN screens END Screens;
  PROCEDURE Back*; BEGIN Escape END Back;

  PROCEDURE Scroll(v, d: INTEGER);
  BEGIN WHILE d > 0 DO IF Next(v, top[v]) <= n[v] THEN top[v] := Next(v, top[v]) END; DEC(d) END; WHILE d < 0 DO top[v] := Prev(v, top[v]); INC(d) END
  END Scroll;

  PROCEDURE CopyLine(cut: BOOLEAN);   (* the row of the caret, for the other fairies too *)
    VAR a, z, h, i: INTEGER;
  BEGIN a := caret[focus]; WHILE (a > 0) & (b[focus][a - 1] # 0AX) DO DEC(a) END; z := a; WHILE (z < n[focus]) & (b[focus][z] # 0AX) DO INC(z) END; h := File.Create("clip-out.txt");
    IF h >= 0 THEN FOR i := a TO z - 1 DO File.Write(h, ORD(b[focus][i])) END; File.Write(h, 10); File.Close(h) END; IF cut THEN KeepIt(focus); Delete(focus, a, z - a + 1); caret[focus] := a; IF a > n[focus] THEN caret[focus] := n[focus] END END
  END CopyLine;

  PROCEDURE Paste;
    VAR h, c: INTEGER;
  BEGIN h := File.Open("clip-out.txt"); IF h >= 0 THEN KeepIt(focus); c := File.Read(h); WHILE c >= 0 DO IF (c = 10) OR (c >= 32) & (c < 127) THEN Insert(focus, CHR(c)) END; c := File.Read(h) END; File.Close(h) END
  END Paste;

  PROCEDURE Type(v, k: INTEGER);   (* a key goes into text v *)
    VAR a, c, i: INTEGER; new: BOOLEAN;
  BEGIN new := TRUE;
    IF (k >= 32) & (k < 127) THEN Insert(v, CHR(k)) ELSIF k = 1066 THEN Insert(v, 0AX) ELSIF k = 9 THEN Insert(v, " "); Insert(v, " ") ELSIF k = 1067 THEN IF caret[v] > 0 THEN Delete(v, caret[v] - 1, 1) END ELSIF k = 1112 THEN Delete(v, caret[v], 1)
    ELSIF k = 26 THEN Swap(v) ELSIF k = 24 THEN CopyLine(TRUE) ELSIF k = 22 THEN Paste
    ELSE new := FALSE; a := RowOf(v, caret[v]); c := caret[v] - a;
      IF k = 1021 THEN IF caret[v] > 0 THEN DEC(caret[v]) END ELSIF k = 1022 THEN IF caret[v] < n[v] THEN INC(caret[v]) END ELSIF k = 3 THEN CopyLine(FALSE)
      ELSIF k = 1122 THEN caret[v] := a ELSIF k = 1123 THEN caret[v] := Next(v, a) - 1; IF caret[v] > n[v] THEN caret[v] := n[v] END
      ELSIF (k = 1019) OR (k = 1092) THEN i := 1; IF k = 1092 THEN i := RowsIn(v) END; WHILE i > 0 DO a := Prev(v, a); DEC(i) END; caret[v] := Next(v, a) - 1; IF a + c < caret[v] THEN caret[v] := a + c END
      ELSIF (k = 1020) OR (k = 1093) THEN i := 1; IF k = 1093 THEN i := RowsIn(v) END; WHILE (i > 0) & (Next(v, a) <= n[v]) DO a := Next(v, a); DEC(i) END; caret[v] := Next(v, a) - 1; IF caret[v] > n[v] THEN caret[v] := n[v] END; IF a + c < caret[v] THEN caret[v] := a + c END
      END
    END;
    Seen(v); IF new THEN Changed(v) END
  END Type;

  PROCEDURE Old(c: CHAR): INTEGER;   (* a letter -> what it plays *)
    VAR lo, up: ARRAY 40 OF CHAR; i, r: INTEGER;
  BEGIN r := -1; IF (c >= "a") & (c <= "z") THEN c := CHR(ORD(c) - 32) END;
    IF cube THEN lo := "ZXCVBNMASDFGHJQWERTYU"; FOR i := 0 TO 20 DO IF lo[i] = c THEN r := 100 + i END END
    ELSE lo := "ZSXDCVGBHNJM,L.;/"; up := "Q2W3ER5T6Y7UI9O0P[=]"; FOR i := 0 TO 16 DO IF lo[i] = c THEN r := i END END; FOR i := 0 TO 19 DO IF up[i] = c THEN r := 12 + i END END END
    RETURN r
  END Old;

  PROCEDURE Key*(k: INTEGER);   (* from CubN58.Hand; Esc comes through Escape *)
    VAR v, at, s, node: INTEGER; done: BOOLEAN; f: REAL;
  BEGIN
    IF (k = 10) OR (k = 13) THEN k := 1066 END; done := FALSE; v := Which(mx, my);
    IF (k = 1019) OR (k = 1020) THEN   (* the wheel, or the arrows: on a number, if the pointer was brought there after the last letter *)
      IF (v >= 0) & (v <= vSong) & (my > vy[v] + TH) & (ABS(mx - wheelX) + ABS(my - wheelY) > 0) THEN at := CharAt(v, mx, my); IF at >= 0 THEN IF (numOf # v) OR (numAt # at) THEN KeepIt(v); numOf := v; numAt := at END; done := Turn(v, at, 2 * (1020 - k) - 1) END END;
      IF ~done & (focus < 0) & (v >= 0) THEN Scroll(v, (2 * (k - 1019) - 1) * 3); done := TRUE END
    END;
    IF done THEN
    ELSIF focus >= 0 THEN wheelX := mx; wheelY := my; numOf := -1; Type(focus, k)
    ELSIF k = 1066 THEN IF Synth9.Pos() >= 0 THEN StopSong ELSE StartSong END
    ELSIF (k = 1021) OR (k = 1092) THEN Shift(-1) ELSIF (k = 1022) OR (k = 1093) THEN Shift(1) ELSIF k = 26 THEN Swap(vSong); Changed(vSong)
    ELSIF ~hasHeld & (k > 32) & (k < 127) THEN   (* a kernel that does not say what is held: a short note *)
      s := Old(CHR(k)); IF s >= 0 THEN IF NoteOf(s, f, node) THEN Synth9.NoteHzV(f, 320, beat MOD 4); INC(beat) END END
    END
  END Key;

  PROCEDURE Click(x, y: INTEGER);
    VAR v, at, a, p, z, i, k: INTEGER; s: ARRAY 60 OF CHAR;
  BEGIN mx := x; my := y; v := Which(x, y);
    IF v >= 0 THEN
      IF y < vy[v] + TH THEN Words(v, s); i := 0; k := 0; a := vx[v] + 110; z := -1; WHILE s[i] # 0X DO p := i; WHILE s[i] > " " DO INC(i) END; IF (x >= a) & (x < a + (i - p) * LW + 10) THEN z := k END; a := a + (i - p) * LW + 18; INC(k); IF s[i] = " " THEN INC(i) END END; IF z >= 0 THEN TitleDo(v, z) END
      ELSE
        at := CharAt(v, x, y); k := 0;
        IF at >= 0 THEN IF b[v][at] > " " THEN a := at; WHILE (a > 0) & (b[v][a - 1] > " ") DO DEC(a) END; p := a; IF Token(v, p, a, z) THEN IF IsCommand(v, a, z) THEN k := 1; Do(v, a, z) END END END END;
        IF k = 0 THEN IF v <= vSong THEN AllUp; focus := v; caret[v] := CaretAt(v, x, y); wheelX := x; wheelY := y; Seen(v) ELSE focus := -1 END END
      END
    ELSIF (y >= KY) & (y < KY + TH) THEN
      focus := -1; a := x - 60; IF (a >= 0) & (a < 55) THEN Kind2(FALSE) ELSIF (a >= 63) & (a < 109) THEN Kind2(TRUE) ELSIF (a >= 117) & (a < 172) THEN AllUp; tuned := ~tuned ELSIF (a >= 180) & (a < 235) THEN Shift(-1) ELSIF (a >= 243) & (a < 307) THEN Shift(1)
      ELSIF cube & (x >= 512) & (x < 512 + 7 * 27) THEN layer := (x - 512) DIV 27 END
    END
  END Click;

  PROCEDURE Frame*(isDown: BOOLEAN; x, y: INTEGER): INTEGER;   (* -1: the row of fairies (CubN58.Go) *)
    VAR r, s, v, at, node, d: INTEGER; f: REAL;
  BEGIN
    r := 0; IF ~ready THEN ready := TRUE; down := TRUE; moved := TRUE; mouse := -1; beatT := Clock.Ms() - 1000 END; mx := Screen.Read(1); my := Screen.Read(2); Place; Hands;
    IF isDown & ~down THEN
      down := TRUE; moved := FALSE; mx0 := x; my0 := y; numV := -1; lastX := x; v := Which(x, y);
      IF (v >= 0) & (v <= vSong) & (y > vy[v] + TH) THEN at := CharAt(v, x, y); IF at >= 0 THEN IF (b[v][at] >= "0") & (b[v][at] <= "9") OR (Kind(v, at, at + 1) = kNote) THEN numV := v; numA := at; KeepIt(v) END END END;
      IF y >= KY + TH THEN focus := -1 END
    ELSIF isDown THEN IF (ABS(x - mx0) > 10) OR (ABS(y - my0) > 10) THEN moved := TRUE END;
      IF (numV >= 0) & moved & (ABS(x - lastX) >= 9) THEN d := 1; IF x < lastX THEN d := -1 END; WHILE (ABS(x - lastX) >= 9) & Turn(numV, numA, d) DO lastX := lastX + 9 * d END; IF ABS(x - lastX) >= 9 THEN lastX := x END END
    ELSIF down THEN down := FALSE; numV := -1; IF ~moved THEN IF y >= D THEN r := -1 ELSIF y < KY + TH THEN Click(mx0, my0) END END
    END;
    (* the piano under the pointer: held = it sounds, pulled over the keys = it goes with it *)
    s := -1; IF isDown & (my0 >= KY + TH) & (y >= KY + TH) & ready & down THEN s := KeyAt(x, y) END;
    IF s # mouse THEN IF mouse >= 0 THEN End(127); mouse := -1 END; IF s >= 0 THEN IF NoteOf(s, f, node) THEN Begin(127, f, node); mouse := s END END END;
    OllGL6.Begin(paper); FOR v := 0 TO 3 DO Viewer(v) END; KeyBoard; Desk6.Bottom; OllGL6.Show
    RETURN r
  END Frame;

  PROCEDURE Enter*; BEGIN ready := FALSE END Enter;

  PROCEDURE Start*(w, h: INTEGER);
    VAR i: INTEGER;
  BEGIN W := w; H := h; D := h - Desk6.TASK;
    ink := OllGL6.RGB(201, 167, 93); paper := OllGL6.RGB(22, 4, 42); bright := OllGL6.RGB(255, 217, 104); dim := OllGL6.RGB(150, 140, 175); line := OllGL6.RGB(92, 60, 140); title1 := OllGL6.RGB(52, 22, 86); title2 := OllGL6.RGB(92, 44, 148); gold := OllGL6.RGB(212, 160, 23); red := OllGL6.RGB(239, 100, 100); ivory := OllGL6.RGB(240, 230, 205); dark := OllGL6.RGB(14, 3, 28);
    FOR i := 0 TO 3 DO vx[i] := 0; vy[i] := 0; vw[i] := w * 6 DIV 10; vh[i] := 200; Clear(i); open[i] := TRUE END; un[0] := -1; un[1] := -1; Place; ToolText; WriteSound; Title(vSong); ReadSong;
    Log("Ariel, written. Play: the letters are on the keys."); Log("A small song: Song.Example  and then  Song.Play")
  END Start;

BEGIN
  W := 1366; H := 768; D := 696; grown := -1; focus := -1; numV := -1; numOf := -1; numAt := -1; wheelX := -1; wheelY := -1; down := FALSE; moved := FALSE; ready := FALSE; hasHeld := FALSE; beat := 0; beatT := 0; cube := FALSE; tuned := FALSE; oct := 3; layer := 3; pedal := FALSE; mouse := -1;
  tempo := 100; grid := 8; length := 0; songBeats := 0.0; loop := FALSE; rec := FALSE; recAt := 0; recFrom := -1; nr := 0; nev := 0; soundName := "Cube"; songName := "New"; screens := FALSE; wrong := 0; InitKeys
END SynthT1.
