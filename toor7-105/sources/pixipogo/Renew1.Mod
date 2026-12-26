MODULE Renew1;  (* Toor7-102: on the disk the Gate of the package goes to /GATE.NEW; the Gate itself puts it in its place at the next start.
   RENEW 1 (25 Dec 2026, Toor7-101): Toor7 brings its new version itself. Pion: "we need a way to update too".
     Titania (SETTINGS) has the button LOOK FOR A NEW VERSION. A release on GitHub carries, next to the package, a small text UPDATE.TXT:
       TOOR7 UPDATE
       VERSION 103
       FILE Toor7-103.pxp        (next to UPDATE.TXT, or a whole address)
       SIZE 15055949
       SHA256 64 letters
       DATE 3 January 2027
       NEW what is new (up to 8 lines)
     It is asked for at ADR over her own HTTPS (the certificate is checked); another address may stand in PIXIPOGO/update.cfg (http only in the house).
     The package comes through Load1 into /UPDATE; its size and its SHA-256 must be the ones of UPDATE.TXT. A .pxp that is on the stick already
     (from the phone, toor7.local/files) can be installed too: without a sum to compare, and the screen says so.
     How it is installed, so that a break of the power in the middle leaves a Toor7 that starts:
       1. the new files, one by one, each read again after it was written; the same ones are passed over; the menu still starts the old Toor7;
          the Pixipogo of now is kept as PIXIOLD.ELF, texts of the Oberon that were changed by hand are kept in /UPDATE/OLD;
       2. the menu gets a row for the Toor7 of now with PIXIOLD.ELF;
       3. the new PIXIPOGO.ELF, then the new menu (limine.conf), with that row in it: the way back.
     While this goes on /UPDATE/HALF.TXT is there (the package, its size, its sum); if it is found after a start, the update is offered again.
     The Gate on the internal disk (outside our folder) stays as it is; on the stick it is a file like the others.
     The work is one line of its own (Mesh8.Side 1), with a rest after every few milliseconds.
     Pion & Claude, 25.12.2026 *)

  IMPORT Clock, File, Mesh8, Sum1, Load1, OllGL6, Desk6, Pick1, Host5;

  CONST
    VER* = 105; ADR = "https://github.com/ion-pion/toor7/releases/latest/download/UPDATE.TXT"; LIST = "/UPDATE/UPDATE.TXT"; HALF = "/UPDATE/HALF.TXT";   (* HALF: is there while the files are being changed *)
    Quiet = 0; Asks = 1; Newer = 2; Newest = 3; NoWord = 4; Comes = 5; Works = 6; Done = 7; Failed = 8; Lies = 9; Broken = 10;   (* Broken: the power went in the middle of an update; Lies: a package lies on the stick, nothing was done with it yet *)
    NF = 420; BIG = 65536; TXT = 12000;

  VAR
    W, H, state, turn, tTurn: INTEGER; why, step: ARRAY 100 OF CHAR;
    adr: ARRAY 400 OF CHAR; ver, size: INTEGER; file: ARRAY 700 OF CHAR; sum: ARRAY 70 OF CHAR; date: ARRAY 40 OF CHAR; new: ARRAY 8, 100 OF CHAR; nNew: INTEGER;   (* what UPDATE.TXT says *)
    pack: ARRAY 160 OF CHAR; own: BOOLEAN; pver: INTEGER;   (* the package; it was brought by us; its number *)
    now, all: INTEGER;   (* bytes gone through *)
    nm: ARRAY NF, 100 OF CHAR; at, sz: ARRAY NF OF INTEGER; nf, total: INTEGER;
    hp, rn, rat: INTEGER; rb: ARRAY BIG OF CHAR;   (* the package being read: rb holds the bytes rat .. rat + rn *)
    stack: ARRAY 262144 OF CHAR; b1, b2: ARRAY BIG OF CHAR; ho, hi: INTEGER;
    old, conf, fresh, b2T: ARRAY TXT OF CHAR; written, passed: INTEGER;
    found: ARRAY 6, 160 OF CHAR; nFound: INTEGER; looked, rotten: BOOLEAN; tStart: INTEGER;

  (* ---------- words ---------- *)

  PROCEDURE Begins(VAR s: ARRAY OF CHAR; a: INTEGER; w: ARRAY OF CHAR): BOOLEAN;   (* small or capital alike; w in small letters *)
    VAR i: INTEGER; c: CHAR; ok: BOOLEAN;
  BEGIN i := 0; ok := a >= 0;
    WHILE ok & (i < LEN(w)) & (w[i] # 0X) DO IF a + i >= LEN(s) THEN ok := FALSE ELSE c := s[a + i]; IF (c >= "A") & (c <= "Z") THEN c := CHR(ORD(c) + 32) END; ok := c = w[i] END; INC(i) END
    RETURN ok
  END Begins;

  PROCEDURE House(VAR u: ARRAY OF CHAR): BOOLEAN;   (* an address that may be asked: https, or http of the house *)
  BEGIN RETURN Begins(u, 0, "https://") OR Begins(u, 0, "http://192.168.") OR Begins(u, 0, "http://10.")
  END House;

  PROCEDURE Rest(VAR s: ARRAY OF CHAR; a: INTEGER; VAR d: ARRAY OF CHAR);   (* the word(s) after a key, to the end of the line *)
    VAR i: INTEGER;
  BEGIN WHILE s[a] = " " DO INC(a) END; i := 0; WHILE (a < LEN(s)) & (s[a] >= " ") & (i < LEN(d) - 1) DO d[i] := s[a]; INC(i); INC(a) END; WHILE (i > 0) & (d[i - 1] = " ") DO DEC(i) END; d[i] := 0X
  END Rest;

  PROCEDURE Num(VAR s: ARRAY OF CHAR; a: INTEGER): INTEGER;
    VAR v: INTEGER;
  BEGIN WHILE s[a] = " " DO INC(a) END; v := 0; WHILE (a < LEN(s)) & (s[a] >= "0") & (s[a] <= "9") & (v < 200000000) DO v := v * 10 + ORD(s[a]) - 48; INC(a) END
    RETURN v
  END Num;

  PROCEDURE Breath; BEGIN IF Clock.Ms() - tTurn >= turn THEN Mesh8.Rest; tTurn := Clock.Ms() END END Breath;

  PROCEDURE ReadText(p: ARRAY OF CHAR; VAR t: ARRAY OF CHAR): BOOLEAN;
    VAR h, n: INTEGER;
  BEGIN h := Mesh8.OpenBig(p); n := -1; t[0] := 0X; IF h >= 0 THEN n := Mesh8.Size(h); IF n < LEN(t) THEN n := Mesh8.Fetch(h, t, 0, n); IF n >= 0 THEN t[n] := 0X END ELSE n := -1 END; Mesh8.CloseFile(h) END
    RETURN n > 0
  END ReadText;

  PROCEDURE Number(VAR s: ARRAY OF CHAR): INTEGER;   (* "... Toor7-102 ..." -> 102; 0 *)
    VAR a, v: INTEGER;
  BEGIN a := 0; v := 0; WHILE (a < LEN(s) - 8) & (s[a] # 0X) & ~Begins(s, a, "toor7-") DO INC(a) END; IF Begins(s, a, "toor7-") THEN v := Num(s, a + 6) END
    RETURN v
  END Number;

  PROCEDURE Head(p: ARRAY OF CHAR): INTEGER;   (* the number in the first line of package p; 0: not a package of Toor7 *)
    VAR h, k, v: INTEGER; t: ARRAY 60 OF CHAR;
  BEGIN v := 0; h := Mesh8.OpenBig(p); IF h >= 0 THEN k := Mesh8.Fetch(h, t, 0, 40); Mesh8.CloseFile(h); IF k = 40 THEN t[40] := 0X; IF Begins(t, 0, "pxp1 toor7-") THEN v := Number(t) END END END
    RETURN v
  END Head;

  (* ---------- UPDATE.TXT ---------- *)

  PROCEDURE Understand(): BOOLEAN;   (* old holds UPDATE.TXT *)
    VAR a, k: INTEGER; f: ARRAY 300 OF CHAR;
  BEGIN
    ver := 0; size := -1; file[0] := 0X; sum[0] := 0X; date[0] := 0X; nNew := 0; a := 0; f[0] := 0X;
    IF Begins(old, 0, "toor7 update") THEN
      WHILE old[a] # 0X DO
        IF Begins(old, a, "version ") THEN ver := Num(old, a + 8) ELSIF Begins(old, a, "file ") THEN Rest(old, a + 5, f) ELSIF Begins(old, a, "size ") THEN size := Num(old, a + 5)
        ELSIF Begins(old, a, "sha256 ") THEN Rest(old, a + 7, sum) ELSIF Begins(old, a, "date ") THEN Rest(old, a + 5, date) ELSIF Begins(old, a, "new ") & (nNew < 8) THEN Rest(old, a + 4, new[nNew]); INC(nNew) END;
        WHILE (old[a] # 0X) & (old[a] # 0AX) DO INC(a) END; IF old[a] = 0AX THEN INC(a) END
      END;
      IF Begins(f, 0, "http") THEN Pick1.Copy(f, file) ELSIF f[0] # 0X THEN Pick1.Copy(adr, file); k := Pick1.Len(file); WHILE (k > 0) & (file[k - 1] # "/") DO DEC(k) END; file[k] := 0X; Pick1.Add(file, f) END;
      FOR k := 0 TO Pick1.Len(sum) - 1 DO IF (sum[k] >= "A") & (sum[k] <= "F") THEN sum[k] := CHR(ORD(sum[k]) + 32) END END
    END
    RETURN (ver > 0) & (size > 0) & (Pick1.Len(sum) = 64) & House(file)
  END Understand;

  PROCEDURE Unfinished(): BOOLEAN;   (* HALF.TXT is there, and so is its package *)
    VAR a, i: INTEGER;
  BEGIN
    i := 0; IF ReadText(HALF, old) THEN Rest(old, 0, pack); a := 0; WHILE (old[a] # 0X) & (old[a] # 0AX) DO INC(a) END; IF old[a] # 0X THEN INC(a) END; size := Num(old, a); WHILE (old[a] # 0X) & (old[a] # 0AX) DO INC(a) END; IF old[a] # 0X THEN INC(a) END; Rest(old, a, sum);
      own := sum[0] # 0X; pver := Head(pack); i := pver END
    RETURN i > 0
  END Unfinished;

  PROCEDURE Ask*;   (* is there a new version? *)
    VAR h, c, i: INTEGER;
  BEGIN
    IF (state # Works) & (state # Comes) & (state # Asks) & (state # Done) & Unfinished() THEN state := Broken
    ELSIF (state # Works) & (state # Comes) & (state # Asks) THEN
      Pick1.Copy(ADR, adr); h := File.Open("update.cfg");
      IF h >= 0 THEN i := 0; c := File.Read(h); WHILE (c > 32) & (i < LEN(adr) - 1) DO adr[i] := CHR(c); INC(i); c := File.Read(h) END; adr[i] := 0X; File.Close(h) END;
      why[0] := 0X;
      IF ~House(adr) THEN state := NoWord; Pick1.Copy("THE ADDRESS IN UPDATE.CFG IS NOT HTTPS", why)
      ELSIF ~Host5.Net() THEN state := NoWord; Pick1.Copy("THERE IS NO WAY TO THE NET NOW", why)
      ELSE Mesh8.MakeDir("/UPDATE"); IF Mesh8.Delete(LIST) THEN END; i := Load1.Find(LIST); IF i >= 0 THEN Load1.Drop(i) END;
        IF Load1.Add(adr, LIST) >= 0 THEN state := Asks ELSE state := NoWord; Pick1.Copy("THE LIST OF DOWNLOADS IS FULL", why) END END
    END
  END Ask;

  (* ---------- the package ---------- *)

  PROCEDURE B(p: INTEGER): INTEGER;   (* byte p of the package; -1: there is none *)
    VAR v: INTEGER;
  BEGIN v := -1;
    IF (p < rat) OR (p >= rat + rn) THEN rat := p; rn := 0; IF Mesh8.Jump(hp, p) >= 0 THEN rn := Mesh8.Fetch(hp, rb, 0, BIG); IF rn < 0 THEN rn := 0 END END; Breath END;
    IF p < rat + rn THEN v := ORD(rb[p - rat]) MOD 256 END
    RETURN v
  END B;

  PROCEDURE Shut;
  BEGIN IF hp >= 0 THEN Mesh8.CloseFile(hp); hp := -1 END; IF ho >= 0 THEN Mesh8.CloseFile(ho); ho := -1 END; IF hi >= 0 THEN Mesh8.CloseFile(hi); hi := -1 END
  END Shut;

  PROCEDURE Fail(w, n: ARRAY OF CHAR); BEGIN IF state # Failed THEN Pick1.Copy(w, why); Pick1.Add(why, n); state := Failed END END Fail;

  PROCEDURE Table(): BOOLEAN;   (* the names, the places, the sizes: nothing is written before all of it was found in order *)
    VAR p, c, k, n, end: INTEGER; ok, go: BOOLEAN;
  BEGIN
    nf := 0; total := 0; rn := 0; rat := 0; p := 0; end := Mesh8.Size(hp); REPEAT c := B(p); INC(p) UNTIL (c = 10) OR (c < 0) OR (p > 300); ok := c = 10; go := ok;
    WHILE go DO
      c := B(p);
      IF (c = 69) & (B(p + 1) = 78) & (B(p + 2) = 68) THEN go := FALSE
      ELSIF (c = 70) & (B(p + 1) = 32) & (nf < NF) THEN
        p := p + 2; n := 0; k := 0; c := B(p); WHILE (c >= 48) & (c <= 57) & (k < 9) DO n := n * 10 + c - 48; INC(k); INC(p); c := B(p) END; ok := (c = 32) & (k > 0); INC(p);
        k := 0; c := B(p); WHILE ok & (c # 10) DO ok := (c > 32) & (c # 92) & (c # 58) & (k < 98); nm[nf, k] := CHR(c MOD 256); INC(k); INC(p); c := B(p) END; nm[nf, k] := 0X; INC(p);
        ok := ok & (k > 0) & (nm[nf, 0] # "/") & (n <= end - p);
        FOR c := 0 TO k - 2 DO IF (nm[nf, c] = ".") & (nm[nf, c + 1] = ".") THEN ok := FALSE END END;   (* never out of our folder *)
        IF ok THEN at[nf] := p; sz[nf] := n; total := total + n; INC(nf); p := p + n; IF B(p) = 10 THEN INC(p) END END; go := ok
      ELSE ok := FALSE; go := FALSE END
    END
    RETURN ok & (nf > 0)
  END Table;

  PROCEDURE Which(n: ARRAY OF CHAR): INTEGER;
    VAR i: INTEGER;
  BEGIN i := nf - 1; WHILE (i >= 0) & ~Pick1.Same(nm[i], n) DO DEC(i) END
    RETURN i
  END Which;

  PROCEDURE Piece(i, o, n: INTEGER): BOOLEAN;   (* n bytes of file i, from o on, into b1 *)
    VAR k: INTEGER;
  BEGIN k := -1; IF Mesh8.Jump(hp, at[i] + o) >= 0 THEN k := Mesh8.Fetch(hp, b1, 0, n) END; rn := 0
    RETURN k = n
  END Piece;

  PROCEDURE Equal(i: INTEGER; p: ARRAY OF CHAR): BOOLEAN;   (* is the file p on the stick the same as file i of the package? *)
    VAR o, n, j: INTEGER; ok: BOOLEAN;
  BEGIN
    ok := Mesh8.Bytes(p) = sz[i];
    IF ok THEN
      hi := Mesh8.OpenBig(p); ok := hi >= 0; o := 0;
      WHILE ok & (o < sz[i]) DO
        n := sz[i] - o; IF n > BIG THEN n := BIG END; ok := Piece(i, o, n) & (Mesh8.Fetch(hi, b2, 0, n) = n); j := 0; WHILE ok & (j < n) DO ok := b1[j] = b2[j]; INC(j) END; o := o + n; now := now + n; Breath
      END;
      IF hi >= 0 THEN Mesh8.CloseFile(hi); hi := -1 END; IF ~ok THEN now := now - o END
    END
    RETURN ok
  END Equal;

  PROCEDURE Folders(p: ARRAY OF CHAR);   (* the folders of p are there *)
    VAR i: INTEGER; d: ARRAY 160 OF CHAR;
  BEGIN i := 1; d[0] := p[0]; WHILE (i < LEN(p)) & (p[i] # 0X) DO IF p[i] = "/" THEN d[i] := 0X; IF Mesh8.Info(d) < 0 THEN Mesh8.MakeDir(d) END END; d[i] := p[i]; INC(i) END
  END Folders;

  PROCEDURE Write(i: INTEGER; p: ARRAY OF CHAR): BOOLEAN;
    VAR o, n: INTEGER; ok: BOOLEAN;
  BEGIN
    Folders(p); ho := Mesh8.Create(p); ok := ho >= 0; o := 0;
    WHILE ok & (o < sz[i]) DO n := sz[i] - o; IF n > BIG THEN n := BIG END; ok := Piece(i, o, n) & (Mesh8.Store(ho, b1, 0, n) = n); o := o + n; now := now + n; Breath END;
    IF ho >= 0 THEN Mesh8.CloseFile(ho); ho := -1 END
    RETURN ok
  END Write;

  PROCEDURE CopyFile(a, b: ARRAY OF CHAR): BOOLEAN;   (* and it is read again *)
    VAR n, m, j, s: INTEGER; ok: BOOLEAN;
  BEGIN
    Folders(b); s := Mesh8.Bytes(a); hi := Mesh8.OpenBig(a); ho := Mesh8.Create(b); ok := (s >= 0) & (hi >= 0) & (ho >= 0); m := 0;
    WHILE ok & (m < s) DO n := s - m; IF n > BIG THEN n := BIG END; ok := (Mesh8.Fetch(hi, b1, 0, n) = n) & (Mesh8.Store(ho, b1, 0, n) = n); m := m + n; Breath END;
    IF ho >= 0 THEN Mesh8.CloseFile(ho); ho := -1 END;
    IF ok THEN ho := Mesh8.OpenBig(b); ok := (ho >= 0) & (Mesh8.Size(ho) = s) & (Mesh8.Jump(hi, 0) >= 0); m := 0;
      WHILE ok & (m < s) DO n := s - m; IF n > BIG THEN n := BIG END; ok := (Mesh8.Fetch(hi, b1, 0, n) = n) & (Mesh8.Fetch(ho, b2, 0, n) = n); j := 0; WHILE ok & (j < n) DO ok := b1[j] = b2[j]; INC(j) END; m := m + n; Breath END;
      IF ho >= 0 THEN Mesh8.CloseFile(ho); ho := -1 END
    END;
    IF hi >= 0 THEN Mesh8.CloseFile(hi); hi := -1 END
    RETURN ok
  END CopyFile;

  PROCEDURE Put(i: INTEGER);   (* file i goes to its place, if it is not the same there already *)
    VAR p, k: ARRAY 160 OF CHAR; t0, try: INTEGER; ok: BOOLEAN;
  BEGIN
    p := "/"; Pick1.Add(p, nm[i]); t0 := now;
    IF Equal(i, p) THEN INC(passed)
    ELSE
      IF (Pick1.Ends(p, ".tool") OR Pick1.Ends(p, ".text")) & (Mesh8.Info(p) >= 0) THEN Pick1.Base(p, step); k := "/UPDATE/OLD/"; Pick1.Add(k, step); IF CopyFile(p, k) THEN END END;   (* perhaps he wrote in it *)
      Pick1.Base(p, step); try := 0; REPEAT now := t0; ok := Write(i, p); IF ok THEN ok := Equal(i, p) END; INC(try) UNTIL ok OR (try = 2);
      IF ok THEN INC(written) ELSIF (Mesh8.Room() >= 0) & (Mesh8.Room() < sz[i] DIV 1024 + 64) THEN IF Mesh8.OnDisk() = 1 THEN Fail("THE DISK IS FULL: ", p) ELSE Fail("THE STICK IS FULL: ", p) END ELSE Fail("IT COULD NOT BE WRITTEN: START TOOR7 AGAIN AND TRY ONCE MORE. ", p) END
    END;
    now := t0 + 2 * sz[i]
  END Put;

  (* ---------- the menu ---------- *)

  PROCEDURE Find(VAR t: ARRAY OF CHAR; w: ARRAY OF CHAR; from: INTEGER): INTEGER;   (* the last place of w before "from"; -1 *)
    VAR i: INTEGER;
  BEGIN i := from; WHILE (i >= 0) & ~Begins(t, i, w) DO DEC(i) END
    RETURN i
  END Find;

  PROCEDURE Row(VAR t: ARRAY OF CHAR; i: INTEGER; VAR a, z: INTEGER);   (* the row of the menu that holds place i: t[a .. z) *)
  BEGIN a := i; WHILE (a > 0) & ~((t[a] = "/") & (t[a - 1] = 0AX)) DO DEC(a) END; z := i; WHILE (t[z] # 0X) & ~((t[z] = 0AX) & (t[z + 1] = "/")) DO INC(z) END; IF t[z] = 0AX THEN INC(z) END
  END Row;

  PROCEDURE Way(VAR row: ARRAY OF CHAR; same: BOOLEAN);   (* the row of the Toor7 of now, with PIXIOLD.ELF; or the one that is there already *)
    VAR i, a, z, k, j: INTEGER; s: ARRAY 100 OF CHAR;
  BEGIN
    row[0] := 0X; k := Pick1.Len(old);
    IF same THEN i := Find(old, "init=pixiold.elf", k); IF i >= 0 THEN Row(old, i, a, z); IF z - a < LEN(row) - 2 THEN FOR j := a TO z - 1 DO row[j - a] := old[j] END; row[z - a] := 0X END END
    ELSE
      i := Find(old, "init=pixipogo.elf", k);
      IF i >= 0 THEN
        Row(old, i, a, z); j := a; WHILE (j < z) & ~Begins(old, j, "path:") DO INC(j) END; Rest(old, j, s); k := Number(s);
        Pick1.Copy("/Toor7-", row); Pick1.AddN(row, k); Pick1.Add(row, " Pixipogo (the one before, the way back)"); k := Pick1.Len(row);
        WHILE (a < z) & (old[a] # 0AX) DO INC(a) END;   (* its title is gone, the rest stays, with the other Pixipogo *)
        WHILE (a < z) & (k < LEN(row) - 20) DO IF a = i THEN row[k] := 0X; Pick1.Add(row, "init=PIXIOLD.ELF"); k := k + 16; a := a + 17 ELSE row[k] := old[a]; INC(k); INC(a) END END; row[k] := 0X;
        IF (k > 1) & (row[k - 2] # 0AX) THEN row[k] := 0AX; row[k + 1] := 0X END
      END
    END
  END Way;

  PROCEDURE Insert(VAR t, row, d: ARRAY OF CHAR);   (* d := t with the row before its last one *)
    VAR i, k, n: INTEGER;
  BEGIN
    n := Pick1.Len(t); i := n; WHILE (i > 0) & ~((t[i] = "/") & (t[i - 1] = 0AX)) DO DEC(i) END; IF i = 0 THEN i := n END;
    FOR k := 0 TO i - 1 DO IF k < LEN(d) - 1 THEN d[k] := t[k] END END; d[i] := 0X; Pick1.Add(d, row); n := Pick1.Len(d); k := i; WHILE (t[k] # 0X) & (n < LEN(d) - 1) DO d[n] := t[k]; INC(n); INC(k) END; d[n] := 0X
  END Insert;

  PROCEDURE Without(VAR t: ARRAY OF CHAR);   (* a package that Stick 9 writes too has a row for the one before already: ours takes its place *)
    VAR i, a, z: INTEGER;
  BEGIN i := Find(t, "init=pixiold.elf", Pick1.Len(t)); IF i >= 0 THEN Row(t, i, a, z); WHILE t[z] # 0X DO t[a] := t[z]; INC(a); INC(z) END; t[a] := 0X END
  END Without;

  PROCEDURE Zone(VAR d: ARRAY OF CHAR);   (* the time zone he had stays *)
    VAR i, a, k, j, n: INTEGER; z: ARRAY 12 OF CHAR;
  BEGIN
    i := Find(old, " tz=", Pick1.Len(old));
    IF i >= 0 THEN
      k := 0; a := i + 4; WHILE (old[a] > " ") & (k < 10) DO z[k] := old[a]; INC(a); INC(k) END; z[k] := 0X; i := Pick1.Len(d);
      REPEAT i := Find(d, " tz=", i - 1);
        IF i >= 0 THEN j := i + 4; a := j; WHILE d[a] > " " DO INC(a) END; n := Pick1.Len(d);
          IF a - j = k THEN FOR a := 0 TO k - 1 DO d[j + a] := z[a] END
          ELSIF a - j > k THEN FOR n := a TO n DO d[n - (a - j) + k] := d[n] END; FOR a := 0 TO k - 1 DO d[j + a] := z[a] END
          ELSIF n + k < LEN(d) - 1 THEN FOR n := n TO a BY -1 DO d[n + k - (a - j)] := d[n] END; FOR a := 0 TO k - 1 DO d[j + a] := z[a] END END
        END
      UNTIL i <= 0
    END
  END Zone;

  PROCEDURE Menu(VAR t: ARRAY OF CHAR): BOOLEAN;   (* t becomes /limine.conf *)
    VAR n: INTEGER; ok: BOOLEAN;
  BEGIN
    n := Pick1.Len(t); ho := Mesh8.Create("/limine.conf"); ok := ho >= 0; IF ok THEN ok := Mesh8.Store(ho, t, 0, n) = n; Mesh8.CloseFile(ho); ho := -1 END;
    IF ok THEN ok := ReadText("/limine.conf", conf) & Pick1.Same(conf, t) END
    RETURN ok
  END Menu;

  (* ---------- the whole work, one line of its own ---------- *)

  PROCEDURE Body;
    VAR i, pix, cnf, prev, k, n: INTEGER; d: ARRAY 32 OF CHAR; s: ARRAY 70 OF CHAR; same, had: BOOLEAN; row: ARRAY 600 OF CHAR;
  BEGIN
    Pick1.Copy("READING THE PACKAGE", step); hp := Mesh8.OpenBig(pack); now := 0; all := 0; written := 0; passed := 0; pix := -1; cnf := -1; prev := -1;
    IF hp < 0 THEN Fail("THE PACKAGE CANNOT BE READ", "")
    ELSE
      IF own THEN
        Pick1.Copy("IS IT THE RIGHT ONE? ITS SHA-256", step); n := Mesh8.Size(hp); all := n;
        IF n # size THEN rotten := TRUE; Fail("THE PACKAGE IS NOT AS LONG AS UPDATE.TXT SAYS", "")
        ELSE Sum1.Init(0); k := 1; WHILE (now < n) & (k > 0) DO k := Mesh8.Fetch(hp, b1, 0, BIG); IF k > 0 THEN Sum1.Data(0, b1, 0, k); now := now + k; Breath END END; Sum1.Done(0, d, 0); Sum1.Hex(d, 32, s);
          IF ~Pick1.Same(s, sum) THEN rotten := TRUE; Fail("THE SUM OF THE PACKAGE IS NOT THE ONE IN UPDATE.TXT: IT IS NOT INSTALLED", "") END END
      END;
      IF state = Works THEN
        now := 0; all := 0; IF ~Table() THEN Fail("THE PACKAGE IS BROKEN: NOTHING WAS CHANGED", "") ELSE pix := Which("PIXIPOGO/PIXIPOGO.ELF"); cnf := Which("limine.conf"); prev := Which("PIXIPOGO/PIXIOLD.ELF"); IF (pix < 0) OR (cnf < 0) OR (sz[cnf] > TXT - 1000) THEN Fail("THERE IS NO PIXIPOGO IN THIS PACKAGE: NOTHING WAS CHANGED", "") END END
      END;
      IF state = Works THEN
        k := 6000; FOR i := 0 TO nf - 1 DO s[0] := 0X; row[0] := "/"; row[1] := 0X; Pick1.Add(row, nm[i]); IF Mesh8.Info(row) < 0 THEN k := k + sz[i] DIV 1024 + 8 END; Breath END;
        n := Mesh8.Room(); IF (n >= 0) & (n < k) THEN why := "NOT ENOUGH ROOM: IT NEEDS "; Pick1.AddN(why, k DIV 1024 + 1); Pick1.Add(why, " MB, FREE ARE "); Pick1.AddN(why, n DIV 1024); Pick1.Add(why, " MB"); state := Failed END
      END;
      IF state = Works THEN   (* from here on files change *)
        Mesh8.MakeDir("/UPDATE"); Pick1.Copy(pack, row); k := Pick1.Len(row); row[k] := 0AX; row[k + 1] := 0X; Pick1.AddN(row, Mesh8.Size(hp)); k := Pick1.Len(row); row[k] := 0AX; row[k + 1] := 0X; IF own THEN Pick1.Add(row, sum) END;
        ho := Mesh8.Create(HALF); IF ho >= 0 THEN IF Mesh8.Store(ho, row, 0, Pick1.Len(row)) < 0 THEN END; Mesh8.CloseFile(ho); ho := -1 END;
        all := 2 * total; i := 0; had := ReadText("/limine.conf", old);
        WHILE (i < nf) & (state = Works) DO
          IF (i # pix) & (i # cnf) & (i # prev) & ~((Mesh8.OnDisk() = 1) & Begins(nm[i], 0, "efi/")) THEN Put(i)
          ELSIF (Mesh8.OnDisk() = 1) & Begins(nm[i], 0, "efi/boot/bootx64.efi") THEN IF ~Write(i, "/GATE.NEW") THEN IF Mesh8.Delete("/GATE.NEW") THEN END END END; INC(i)
        END
      END;
      IF state = Works THEN   (* everything new is there, and the menu still starts the old one *)
        Pick1.Copy("PIXIPOGO AND THE MENU", step); same := Equal(pix, "/PIXIPOGO/PIXIPOGO.ELF");
        IF ~same & (Mesh8.Info("/PIXIPOGO/PIXIPOGO.ELF") >= 0) THEN IF ~CopyFile("/PIXIPOGO/PIXIPOGO.ELF", "/PIXIPOGO/PIXIOLD.ELF") THEN Fail("THE OLD PIXIPOGO COULD NOT BE KEPT: THE MENU WAS NOT CHANGED", "") END END;
        IF state = Works THEN
          row[0] := 0X; IF had THEN Way(row, same) END; k := 0; IF Mesh8.Jump(hp, at[cnf]) >= 0 THEN k := Mesh8.Fetch(hp, fresh, 0, sz[cnf]) END; rn := 0;
          IF k # sz[cnf] THEN Fail("THE PACKAGE CANNOT BE READ", "") ELSE fresh[k] := 0X; IF had THEN Zone(fresh) END; IF row[0] # 0X THEN Without(fresh) END END;
          IF (state = Works) & (prev >= 0) & (Mesh8.Info("/PIXIPOGO/PIXIOLD.ELF") < 0) THEN Put(prev) END
        END;
        IF (state = Works) & ~same & (row[0] # 0X) THEN Without(old); Insert(old, row, b2T); IF ~Menu(b2T) THEN Fail("THE MENU COULD NOT BE WRITTEN", "") END END;   (* the way back is in the menu before the new one is *)
        IF (state = Works) & ~same THEN IF ~Write(pix, "/PIXIPOGO/PIXIPOGO.ELF") THEN Fail("PIXIPOGO COULD NOT BE WRITTEN: START THE ONE BEFORE FROM THE MENU", "") ELSIF ~Equal(pix, "/PIXIPOGO/PIXIPOGO.ELF") THEN Fail("PIXIPOGO COULD NOT BE WRITTEN: START THE ONE BEFORE FROM THE MENU", "") END; INC(written) END;
        IF state = Works THEN IF row[0] # 0X THEN Insert(fresh, row, b2T) ELSE Pick1.Copy(fresh, b2T) END; IF ~Menu(b2T) THEN Fail("THE MENU COULD NOT BE WRITTEN", "") END END;
        IF state = Works THEN IF Mesh8.Delete(HALF) THEN END; state := Done END
      END
    END;
    Shut
  END Body;

  PROCEDURE Install;
  BEGIN state := Works; rotten := FALSE; why[0] := 0X; step[0] := 0X; now := 0; all := 0; Shut; Mesh8.Side(1, Body, stack)
  END Install;

  PROCEDURE Bring;   (* the package *)
    VAR i: INTEGER;
  BEGIN
    pack := "/UPDATE/Toor7-"; Pick1.AddN(pack, ver); Pick1.Add(pack, ".pxp"); own := TRUE; pver := ver;
    i := Load1.Find(pack); IF (i >= 0) & (Load1.state[i] = Load1.Done) THEN Load1.Drop(i) END;
    IF Mesh8.Bytes(pack) = size THEN Install   (* it came already, last time *)
    ELSE IF Mesh8.Delete(pack) THEN END; IF Load1.Add(file, pack) >= 0 THEN state := Comes; why[0] := 0X ELSE state := Failed; Pick1.Copy("THE LIST OF DOWNLOADS IS FULL", why) END END
  END Bring;

  PROCEDURE Local*(p: ARRAY OF CHAR);   (* a package that lies on the stick (Down1, the list below) *)
  BEGIN IF (state # Works) & (state # Comes) & (state # Asks) THEN Pick1.Copy(p, pack); own := FALSE; why[0] := 0X; pver := Head(pack); IF pver > 0 THEN state := Lies ELSE state := Failed; Pick1.Copy("THIS IS NOT A PACKAGE OF TOOR7", why) END END
  END Local;

  PROCEDURE Look;   (* the packages on the stick *)
    VAR k: INTEGER;

    PROCEDURE In0(d: ARRAY OF CHAR);
      VAR k, r: INTEGER; s: ARRAY 110 OF CHAR; a: ARRAY 20 OF CHAR;
    BEGIN Pick1.Copy(d, a); IF a[0] = 0X THEN a := "/" END; k := 0; r := Mesh8.Entry(a, 0, s);
      WHILE (r # -1) & (k < 500) DO IF (r >= 0) & ~ODD(r) & Pick1.Ends(s, ".pxp") & (nFound < 6) THEN Pick1.Copy(d, found[nFound]); Pick1.Add(found[nFound], "/"); Pick1.Add(found[nFound], s); INC(nFound) END; INC(k); r := Mesh8.Entry(a, k, s) END
    END In0;

  BEGIN nFound := 0; In0("/UPDATE"); In0("/SHARED"); In0("/DOWNLOAD"); In0("")
  END Look;

  PROCEDURE Tick*;   (* in every frame, on every screen *)
    VAR i: INTEGER;
  BEGIN
    IF ~looked & (Clock.Ms() - tStart > 5000) THEN looked := TRUE; IF ~Host5.Hosted() & (Mesh8.Info(HALF) >= 0) THEN Desk6.Say("AN UPDATE WAS NOT FINISHED: SEE TITANIA") END END;
    IF state = Asks THEN
      i := Load1.Find(LIST);
      IF i < 0 THEN state := NoWord; Pick1.Copy("STOPPED", why)
      ELSIF Load1.state[i] = Load1.Done THEN
        IF ReadText(LIST, old) & Understand() THEN IF ver > VER THEN state := Newer ELSE state := Newest END ELSE state := NoWord; Pick1.Copy("UPDATE.TXT CANNOT BE UNDERSTOOD", why) END; Load1.Drop(i); IF Mesh8.Delete(LIST) THEN END
      ELSIF Load1.state[i] >= Load1.Failed THEN state := NoWord; Pick1.Copy(Load1.why[i], why); IF Pick1.Ends(why, "answer 404") THEN Pick1.Copy("THE NEWEST RELEASE HAS NO UPDATE.TXT YET: NOTHING TO BRING", why) END; Load1.Drop(i) END
    ELSIF state = Comes THEN
      i := Load1.Find(pack);
      IF i < 0 THEN state := NoWord; Pick1.Copy("STOPPED", why) ELSIF Load1.state[i] = Load1.Done THEN Install ELSIF Load1.state[i] = Load1.Failed THEN state := Failed; Pick1.Copy(Load1.why[i], why) END
    ELSIF state = Works THEN
      turn := 10; tTurn := Clock.Ms(); IF Mesh8.Turn(1) THEN END;
      IF state = Done THEN
        IF own THEN i := Load1.Find(pack); IF i >= 0 THEN Load1.Drop(i) END; IF Mesh8.Delete(pack) THEN END END; Look; Desk6.Say("THE NEW TOOR7 IS READY: START AGAIN")
      ELSIF state = Failed THEN Shut; IF rotten & own THEN i := Load1.Find(pack); IF i >= 0 THEN Load1.Drop(i) END; IF Mesh8.Delete(pack) THEN END END;   (* a second try brings it again *)
        Desk6.Say("THE UPDATE DID NOT GO: SEE TITANIA") END
    END
  END Tick;

  (* ---------- the screen ---------- *)

  PROCEDURE L(x, y: INTEGER; s: ARRAY OF CHAR; w, c: INTEGER); BEGIN OllGL6.Write2D(x, y, s, w, c) END L;

  PROCEDURE Frame*(isDown: BOOLEAN; x, y: INTEGER): INTEGER;   (* -1 HOME, 7 the settings *)
    VAR r, i, w, yy, p, k: INTEGER; s: ARRAY 160 OF CHAR;
  BEGIN
    r := 0; Pick1.Hand(isDown, x, y); IF Pick1.Home() THEN r := -1 END;
    OllGL6.Begin(Desk6.bg); w := W - 56; IF w > 1100 THEN w := 1100 END; x := (W - w) DIV 2; yy := 116; OllGL6.Round2D(x, yy, w, H - 92 - yy, 18, Desk6.surface); x := x + 32; w := w - 64;
    L(x, yy + 28, "THIS TOOR7 IS NUMBER", 12, Desk6.muted); s[0] := 0X; Pick1.AddN(s, VER); L(x + 252, yy + 24, s, 18, Desk6.text); yy := yy + 78;
    IF state = Asks THEN L(x, yy, "ASKING GITHUB FOR THE NEWEST ONE ...", 13, Desk6.text); i := Load1.Find(LIST); IF i >= 0 THEN IF Load1.why[i, 0] # 0X THEN Pick1.Copy(Load1.why[i], s); Pick1.Add(s, ": AGAIN"); L(x, yy + 32, s, 10, Desk6.muted) END; IF Pick1.Button(x, yy + 70, 180, "STOP", 0) THEN Load1.Drop(i) END END
    ELSIF state = Newest THEN s := "IT IS THE NEWEST ONE"; IF ver < VER THEN s := "ON GITHUB THE NEWEST ONE IS "; Pick1.AddN(s, ver); Pick1.Add(s, ": THIS ONE IS NEWER") END; L(x, yy, s, 13, Desk6.green); IF Pick1.Button(x, yy + 50, 240, "LOOK AGAIN", 0) THEN Ask END
    ELSIF state = NoWord THEN L(x, yy, "NO WORD ABOUT A NEW ONE", 13, Desk6.text); k := Pick1.Para(x, yy + 32, w, why, 10, Desk6.muted); IF Pick1.Button(x, yy + 70, 240, "LOOK AGAIN", 0) THEN Ask END
    ELSIF state = Newer THEN
      s := "TOOR7-"; Pick1.AddN(s, ver); Pick1.Add(s, " IS OUT"); L(x, yy, s, 18, Desk6.Accent()); Pick1.Copy(date, s); IF s[0] # 0X THEN Pick1.Add(s, " . ") END; Pick1.AddSize(s, size); L(x, yy + 40, s, 11, Desk6.muted);
      FOR i := 0 TO nNew - 1 DO OllGL6.Circle2D(x + 6, yy + 79 + i * 26, 3, Desk6.Accent()); OllGL6.Raw2D(x + 20, yy + 72 + i * 26, new[i], 10, Desk6.text) END; yy := yy + 86 + nNew * 26;
      IF Pick1.Button(x, yy, 320, "BRING IT AND INSTALL IT", 1) THEN Bring END
    ELSIF state = Comes THEN
      s := "TOOR7-"; Pick1.AddN(s, ver); Pick1.Add(s, " COMES"); L(x, yy, s, 13, Desk6.text); i := Load1.Find(pack);
      IF i >= 0 THEN p := Load1.Percent(i); Pick1.Bar(x, yy + 36, w, p); s[0] := 0X; Pick1.AddSize(s, Load1.Here(i)); Pick1.Add(s, " OF "); Pick1.AddSize(s, size); IF Load1.why[i, 0] # 0X THEN Pick1.Add(s, " . "); Pick1.Add(s, Load1.why[i]); Pick1.Add(s, ": AGAIN") END; L(x, yy + 62, s, 10, Desk6.muted);
        IF Load1.state[i] = Load1.Stopped THEN IF Pick1.Button(x, yy + 96, 180, "GO ON", 1) THEN Load1.Go(i) END ELSIF Pick1.Button(x, yy + 96, 180, "STOP", 0) THEN Load1.Stop(i) END END;
      L(x, yy + 170, "YOU CAN GO TO ANOTHER FAIRY, IT GOES ON", 10, Desk6.muted)
    ELSIF state = Works THEN
      s := "TOOR7-"; Pick1.AddN(s, pver); Pick1.Add(s, " IS BEING INSTALLED"); L(x, yy, s, 13, Desk6.text); p := -1; IF all > 0 THEN p := FLOOR(FLT(now) * 100.0 / FLT(all)) END; Pick1.Bar(x, yy + 36, w, p);
      IF Pick1.Ends(step, ".mod") OR Pick1.Ends(step, ".obj") OR Pick1.Ends(step, ".elf") THEN Pick1.Name2D(x, yy + 62, step, 10, 60, Desk6.muted) ELSE L(x, yy + 62, step, 10, Desk6.muted) END;
      k := Pick1.Para(x, yy + 100, w, "DO NOT TAKE THE STICK OUT. IF THE POWER GOES, THE OLD TOOR7 STILL STARTS: THEN JUST INSTALL AGAIN", 10, Desk6.muted)
    ELSIF state = Done THEN
      s := "TOOR7-"; Pick1.AddN(s, pver); Pick1.Add(s, " IS READY"); L(x, yy, s, 18, Desk6.Accent()); s[0] := 0X; Pick1.AddN(s, written); Pick1.Add(s, " FILES WRITTEN AND READ AGAIN, "); Pick1.AddN(s, passed); Pick1.Add(s, " WERE THE SAME ALREADY"); L(x, yy + 40, s, 10, Desk6.muted);
      k := Pick1.Para(x, yy + 64, w, "THE TOOR7 OF BEFORE STAYS IN THE MENU, RIGHT UNDER THE NEW ONE: THE WAY BACK", 10, Desk6.muted);
      IF Mesh8.OnDisk() # 1 THEN k := Pick1.Para(x, yy + 162, w, "IF ANOTHER SYSTEM STARTS INSTEAD: START THE LAPTOP AGAIN, PRESS ESC (OR F12) AT ITS FIRST PICTURE AND CHOOSE THE STICK", 10, Desk6.muted) END;
      IF Pick1.Button(x, yy + 100, 280, "START AGAIN NOW", 1) THEN IF Mesh8.Word("reboot") < 0 THEN Desk6.Say("TURN IT OFF AND ON") END END; IF Pick1.Button(x + 300, yy + 100, 180, "LATER", 0) THEN r := 7 END
    ELSIF state = Failed THEN
      L(x, yy, "IT DID NOT GO", 13, Desk6.red); k := Pick1.Para(x, yy + 32, w, why, 10, Desk6.text); L(x, yy + 54, "THE TOOR7 OF NOW GOES ON AS BEFORE", 10, Desk6.muted); IF pack[0] # 0X THEN IF Pick1.Button(x, yy + 90, 240, "TRY AGAIN", 1) THEN IF own & (file[0] # 0X) THEN Bring ELSIF own THEN Install ELSE Local(pack) END END END; IF Pick1.Button(x + 260, yy + 90, 240, "LOOK AGAIN", 0) THEN Ask END
    ELSIF state = Broken THEN
      s := "THE UPDATE TO TOOR7-"; Pick1.AddN(s, pver); Pick1.Add(s, " WAS NOT FINISHED"); L(x, yy, s, 15, Desk6.text); k := Pick1.Para(x, yy + 36, w, "IT STOPPED IN THE MIDDLE. THE PACKAGE IS STILL HERE: WHAT WAS WRITTEN ALREADY IS PASSED OVER.", 10, Desk6.muted);
      IF Pick1.Button(x, yy + 100, 220, "FINISH IT", 1) THEN Install END; IF Pick1.Button(x + 240, yy + 100, 180, "LEAVE IT SO", 0) THEN IF Mesh8.Delete(HALF) THEN END; state := Quiet END
    ELSIF state = Lies THEN
      s := "TOOR7-"; Pick1.AddN(s, pver); IF pver > VER THEN Pick1.Add(s, ", NEWER THAN THIS ONE") ELSIF pver < VER THEN Pick1.Add(s, ", OLDER THAN THIS ONE") ELSE Pick1.Add(s, ", THE SAME NUMBER AS THIS ONE") END; L(x, yy, s, 15, Desk6.text); Pick1.Name2D(x, yy + 36, pack, 11, w DIV 11, Desk6.muted);
      k := Pick1.Para(x, yy + 64, w, "IT LIES ON THE STICK: THERE IS NO SUM TO COMPARE IT WITH. INSTALL IT ONLY IF YOU PUT IT THERE", 10, Desk6.muted);
      IF Pick1.Button(x, yy + 100, 220, "INSTALL IT", 1) THEN Install END; IF Pick1.Button(x + 240, yy + 100, 180, "NOT NOW", 0) THEN state := Quiet END
    ELSE L(x, yy, "THE NEW ONES COME FROM GITHUB.COM/ION-PION/TOOR7", 12, Desk6.muted); IF Pick1.Button(x, yy + 44, 340, "LOOK FOR A NEW VERSION", 1) THEN Ask END END;
    IF (state # Works) & (state # Comes) & (state # Lies) & (state # Broken) & ((state # Newer) OR (nNew + nFound < 9)) & (nFound > 0) THEN
      yy := H - 124 - nFound * 34; OllGL6.Rect2D(x, yy - 34, w, 1, Desk6.edge); L(x, yy - 20, "PACKAGES ON THE STICK (PRESS ONE)", 10, Desk6.Accent());
      FOR i := 0 TO nFound - 1 DO k := yy + 6 + i * 34; IF Pick1.Over(x, k - 6, w, 32) THEN OllGL6.Round2D(x, k - 7, w, 32, 10, Desk6.surface2) END; Pick1.Name2D(x + 8, k, found[i], 11, (w - 20) DIV 11, Desk6.text); IF Pick1.In(x, k - 6, w, 32) THEN Local(found[i]) END END
    END;
    Desk6.Header("TITANIA", "A NEW VERSION"); Desk6.Bottom; Desk6.Hints("ENTER: THE GOLD BUTTON", "ESC: BACK"); Desk6.Toast(H - 150); OllGL6.Show
    RETURN r
  END Frame;

  PROCEDURE Working*(): BOOLEAN; BEGIN RETURN state = Works END Working;

  PROCEDURE Key*(k: INTEGER): INTEGER;   (* an action; 0 none; -9 not hers *)
    VAR r: INTEGER;
  BEGIN r := 0;
    IF k = Pick1.ENTER THEN
      IF state = Newer THEN Bring ELSIF (state = Lies) OR (state = Broken) THEN Install ELSIF state = Done THEN IF Mesh8.Word("reboot") < 0 THEN END ELSIF (state = Quiet) OR (state = Newest) OR (state = NoWord) THEN Ask END
    ELSIF k = Pick1.ESC THEN r := 7 ELSE r := -9 END
    RETURN r
  END Key;

  PROCEDURE Enter*; BEGIN Pick1.Enter; IF state # Works THEN Look; IF ((state = Quiet) OR (state = Newest) OR (state = NoWord)) & Unfinished() THEN state := Broken END END END Enter;
  PROCEDURE Start*(w, h: INTEGER); BEGIN W := w; H := h; tStart := Clock.Ms() END Start;

BEGIN looked := FALSE; rotten := FALSE; file[0] := 0X; sum[0] := 0X; tStart := 0; W := 1; H := 1; state := Quiet; hp := -1; ho := -1; hi := -1; rn := 0; rat := 0; nf := 0; nFound := 0; why[0] := 0X; step[0] := 0X; pack[0] := 0X; own := FALSE; ver := 0; pver := 0; nNew := 0; now := 0; all := 0; turn := 10; tTurn := 0; written := 0; passed := 0
END Renew1.
