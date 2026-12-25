MODULE Share1;  (* SHARE 1 (23 dec 2026, Toor7-91): the shared folder of the house, for the server (Net2).
     Pion: "how do I link the phone, the computer and the laptop, with the laptop as the server?"
     Four folders on the disk (or on the stick), the same ones the fairies read, so what the phone sends can be used at once:
       MUSIC (PHILOMEL)   PICTURES (IRIS)   BOOKS (PEASEBLOSSOM)   FILMS (JUNO)   SHARED (everything else)
     A file goes into the folder of its kind by itself; the name is cleaned of what FAT does not allow.
     Files are also in the cube, by the same rule as all the others (Cube1.Place), so Toor7 on the phone and on Fedora
       sees them in a VISIT and can BRING them.
     And the origin of the torus. Pion (16 dec): it is the moment Toor7 first runs on bare metal without the stick; every copy
       keeps it. So: the first start from the internal disk writes origin.txt, once; a stick never makes one.
     Pion & Claude, 23.12.2026 *)

  IMPORT SYSTEM, Out, Clock, Files2, KZone;

  CONST
    NF* = 5;
    Reserve = 40 * 1024;      (* KB that stay free on the internal disk: its partition also belongs to the other system *)

  VAR
    dir*: ARRAY NF OF ARRAY 12 OF CHAR;
    utc*, id*: INTEGER; from*: ARRAY 48 OF CHAR;   (* the origin; utc = 0: none *)

  PROCEDURE Len(s: ARRAY OF CHAR): INTEGER;
    VAR n: INTEGER;
  BEGIN n := 0; WHILE (n < LEN(s)) & (s[n] # 0X) DO INC(n) END
    RETURN n
  END Len;

  PROCEDURE Ends(s, e: ARRAY OF CHAR): BOOLEAN;   (* does s end with e (small letters)? *)
    VAR n, m, i: INTEGER; c: CHAR; ok: BOOLEAN;
  BEGIN n := Len(s); m := Len(e); ok := n > m; i := 0;
    WHILE ok & (i < m) DO c := s[n - m + i]; IF (c >= "A") & (c <= "Z") THEN c := CHR(ORD(c) + 32) END; ok := c = e[i]; INC(i) END
    RETURN ok
  END Ends;

  PROCEDURE Kind*(s: ARRAY OF CHAR): INTEGER;   (* the folder of a file, by its ending *)
    VAR r: INTEGER;
  BEGIN r := 3;
    IF Ends(s, ".mp3") OR Ends(s, ".wav") OR Ends(s, ".cri") OR Ends(s, ".ogg") OR Ends(s, ".m4a") OR Ends(s, ".flac") THEN r := 0
    ELSIF Ends(s, ".jpg") OR Ends(s, ".jpeg") OR Ends(s, ".png") OR Ends(s, ".gif") OR Ends(s, ".webp") THEN r := 1
    ELSIF Ends(s, ".mp4") OR Ends(s, ".m4v") OR Ends(s, ".mov") THEN r := 4
    ELSIF Ends(s, ".txt") OR Ends(s, ".pdf") OR Ends(s, ".epub") THEN r := 2
    END
    RETURN r
  END Kind;

  PROCEDURE Clean*(VAR s: ARRAY OF CHAR): BOOLEAN;   (* a name that every system can write; FALSE = nothing is left of it *)
    VAR i, n: INTEGER; c: CHAR;
  BEGIN n := Len(s); i := 0;
    WHILE i < n DO c := s[i];
      IF (c < " ") OR (c = "/") OR (c = 5CX) OR (c = ":") OR (c = "*") OR (c = "?") OR (c = 22X) OR (c = "<") OR (c = ">") OR (c = "|") OR (c = 7FX) THEN s[i] := "_" END;
      INC(i)
    END;
    WHILE (n > 0) & ((s[n - 1] = " ") OR (s[n - 1] = ".")) DO DEC(n) END; s[n] := 0X;
    WHILE (s[0] = " ") OR (s[0] = ".") DO i := 0; REPEAT s[i] := s[i + 1]; INC(i) UNTIL s[i - 1] = 0X END
    RETURN s[0] # 0X
  END Clean;

  PROCEDURE Folder*(s: ARRAY OF CHAR; VAR rest: INTEGER): INTEGER;   (* "MUSIC/name" -> 0, rest = where the name begins; -1 = none of ours *)
    VAR k, i, r: INTEGER;
  BEGIN r := -1; rest := 0;
    FOR k := 0 TO NF - 1 DO
      i := 0; WHILE (dir[k][i] # 0X) & (s[i] = dir[k][i]) DO INC(i) END;
      IF (dir[k][i] = 0X) & (s[i] = "/") THEN r := k; rest := i + 1 END
    END
    RETURN r
  END Folder;

  PROCEDURE Path*(k: INTEGER; s: ARRAY OF CHAR; at: INTEGER; VAR p: ARRAY OF CHAR);   (* ":MUSIC/name" (the name from s[at]); ":" = from the root *)
    VAR i, j: INTEGER;
  BEGIN p[0] := ":"; j := 1; i := 0; WHILE dir[k][i] # 0X DO p[j] := dir[k][i]; INC(i); INC(j) END; p[j] := "/"; INC(j);
    i := at; WHILE (i < LEN(s)) & (s[i] # 0X) & (j < LEN(p) - 1) DO p[j] := s[i]; INC(i); INC(j) END; p[j] := 0X
  END Path;

  PROCEDURE Good*(s: ARRAY OF CHAR; at: INTEGER): BOOLEAN;   (* a name, not a path *)
    VAR i: INTEGER; ok: BOOLEAN;
  BEGIN ok := (at < LEN(s)); IF ok THEN ok := (s[at] # 0X) & (s[at] # ".") END; i := at;
    WHILE ok & (i < LEN(s)) & (s[i] # 0X) DO ok := (s[i] # "/") & (s[i] # 5CX) & (s[i] # ":") & (s[i] >= " "); INC(i) END
    RETURN ok
  END Good;

  PROCEDURE Open*(k: INTEGER; s: ARRAY OF CHAR; at: INTEGER): INTEGER;   (* for reading; 0 = it is not there *)
    VAR p: ARRAY 340 OF CHAR; r: INTEGER;
  BEGIN r := 0; IF Good(s, at) THEN Path(k, s, at, p); r := Files2.Open(SYSTEM.ADR(p[0]), FALSE) END
    RETURN r
  END Open;

  PROCEDURE Fits*(bytes: INTEGER): BOOLEAN;
    VAR r: INTEGER;
  BEGIN r := Files2.Room() - 256; IF Files2.OnDisk() THEN r := r - Reserve END
    RETURN bytes DIV 1024 < r
  END Fits;

  PROCEDURE Free*(): INTEGER;   (* MB that can still be used *)
    VAR r: INTEGER;
  BEGIN r := Files2.Room() - 256; IF Files2.OnDisk() THEN r := r - Reserve END; IF r < 0 THEN r := 0 END
    RETURN r DIV 1024
  END Free;

  PROCEDURE New*(k: INTEGER; s: ARRAY OF CHAR; at: INTEGER): INTEGER;   (* a new file; 0 = it cannot be *)
    VAR p: ARRAY 340 OF CHAR; r: INTEGER; ok: BOOLEAN;
  BEGIN r := 0;
    IF Good(s, at) & Files2.OnStick() THEN
      ok := Files2.MakeDirS(dir[k]);
      IF ok THEN Path(k, s, at, p); r := Files2.Open(SYSTEM.ADR(p[0]), TRUE) END
    END
    RETURN r
  END New;

  PROCEDURE Delete*(k: INTEGER; s: ARRAY OF CHAR; at: INTEGER): BOOLEAN;
    VAR p: ARRAY 340 OF CHAR; i: INTEGER; ok: BOOLEAN;
  BEGIN ok := Good(s, at);
    IF ok THEN Path(k, s, at, p); i := 0; REPEAT p[i] := p[i + 1]; INC(i) UNTIL p[i - 1] = 0X; ok := Files2.DeleteS(p) END
    RETURN ok
  END Delete;

  PROCEDURE FromCube*(s: ARRAY OF CHAR): INTEGER;   (* name s of the cube, opened; the other Toor7s cut names at 47 letters *)
    VAR k, r, n, i, sz, ds: INTEGER; nm: ARRAY 260 OF CHAR; ok: BOOLEAN;
  BEGIN r := 0; k := 0;
    WHILE (r = 0) & (k < NF) DO r := Open(k, s, 0); INC(k) END;
    n := Len(s); k := 0;
    IF (r = 0) & (n >= 45) & (n <= 47) THEN
      WHILE (r = 0) & (k < NF) DO
        IF Files2.Dir(dir[k]) THEN
          ok := FALSE;
          WHILE ~ok & Files2.Next(nm, sz, ds) DO i := 0; WHILE (i < n) & (nm[i] = s[i]) DO INC(i) END; ok := (i = n) & (ds = 0) END;
          IF ok THEN r := Open(k, nm, 0) END
        END;
        INC(k)
      END
    END
    RETURN r
  END FromCube;

  (* ---------- the clock and the origin ---------- *)

  PROCEDURE Cmos(r: INTEGER): INTEGER;
    VAR v: INTEGER;
  BEGIN SYSTEM.OUT8(70H, r); v := SYSTEM.IN8(71H) MOD 256
    RETURN v DIV 16 * 10 + v MOD 16
  END Cmos;

  PROCEDURE Now*(): INTEGER;   (* seconds since 1970, UTC, from the board clock; 0 = it is not set *)
    VAR y, m, d, h, mi, s, s2, era, yoe, doy, r: INTEGER;
  BEGIN
    REPEAT s2 := Cmos(0); y := Cmos(9) + 2000; m := Cmos(8); d := Cmos(7); h := Cmos(4) MOD 80; mi := Cmos(2); s := Cmos(0) UNTIL s = s2;
    r := 0;
    IF (y >= 2026) & (y < 2038) & (m >= 1) & (m <= 12) & (d >= 1) & (d <= 31) & (h < 24) & (mi < 60) & (s < 60) THEN
      IF m <= 2 THEN DEC(y); m := m + 9 ELSE m := m - 3 END;
      era := y DIV 400; yoe := y - era * 400; doy := (153 * m + 2) DIV 5 + d - 1;
      r := (era * 146097 + yoe * 365 + yoe DIV 4 - yoe DIV 100 + doy - 719468) * 86400 + h * 3600 + mi * 60 + s
    END
    RETURN r
  END Now;

  PROCEDURE Num(h: INTEGER; VAR c: INTEGER): INTEGER;
    VAR v: INTEGER;
  BEGIN
    WHILE (c >= 0) & ((c < ORD("0")) OR (c > ORD("9"))) DO c := Files2.Read(h) END; v := 0;
    WHILE (c >= ORD("0")) & (c <= ORD("9")) DO v := v * 10 + c - ORD("0"); c := Files2.Read(h) END
    RETURN v
  END Num;

  PROCEDURE WS(h: INTEGER; s: ARRAY OF CHAR);
    VAR i, r: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO r := Files2.Write(h, ORD(s[i])); INC(i) END
  END WS;

  PROCEDURE WN(h, v: INTEGER);
    VAR t: ARRAY 12 OF CHAR; k, r: INTEGER;
  BEGIN k := 0; REPEAT t[k] := CHR(ORD("0") + v MOD 10); v := v DIV 10; INC(k) UNTIL v = 0;
    WHILE k > 0 DO DEC(k); r := Files2.Write(h, ORD(t[k])) END
  END WN;

  PROCEDURE Origin*;   (* reads the origin; the first start from the internal disk makes it. The file is as on the phone and on Fedora *)
    VAR h, c, i, n: INTEGER; nm: ARRAY 12 OF CHAR;
  BEGIN
    utc := 0; nm := "origin.txt"; h := Files2.Open(SYSTEM.ADR(nm[0]), FALSE);
    IF h # 0 THEN
      c := Files2.Read(h); utc := Num(h, c); id := Num(h, c); WHILE c = 32 DO c := Files2.Read(h) END;
      i := 0; WHILE (c >= 32) & (i < 47) DO from[i] := CHR(c); INC(i); c := Files2.Read(h) END; from[i] := 0X; Files2.Close(h)
    ELSIF Files2.OnDisk() THEN
      n := Now();
      IF n > 0 THEN
        id := (Clock.Ms() * 7919 + n) MOD 1000000007; from := "TOOR7 ON METAL";
        h := Files2.Open(SYSTEM.ADR(nm[0]), TRUE);
        IF h # 0 THEN
          WS(h, "ORIGIN "); WN(h, n); WS(h, " "); WN(h, id); WS(h, " "); WS(h, from); i := Files2.Write(h, 10);
          WS(h, "LOCAL "); WN(h, n + KZone.TimeZone() * 60); i := Files2.Write(h, 10);
          IF Files2.End(h) THEN utc := n; Out.String("Share1: the origin of the torus is now: Toor7 runs on bare metal without the stick for the first time"); Out.Ln END
        END
      END
    END
  END Origin;

BEGIN dir[0] := "MUSIC"; dir[1] := "PICTURES"; dir[2] := "BOOKS"; dir[3] := "SHARED"; dir[4] := "FILMS"; utc := 0; id := 0; from[0] := 0X
END Share1.
