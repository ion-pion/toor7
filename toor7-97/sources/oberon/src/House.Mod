MODULE House;  (* HOUSE (23 Dec 2026, Toor7-94): the other Toor7s of the house - the phone, the computer, the laptop - as corners of the cube.
     Who is where is written in corners.txt, the same file that Toor7 on the phone (A5) and on Fedora (F4) read:  1 LAPTOP 192.168.0.5:80
     (corner 1 .. 7, a name, the address; port 7007 on the phone and on Fedora, 80 on bare metal). A corner is asked for its cube (/api/cub) and
     gives its files (/f/X,Y,Z/NAME); so this Toor7 can bring from them what they can bring from this one.
     Pion: "all my devices, each with its interface and each a server, talking to each other as servers".
     Pion & Claude, 23.12.2026 *)

  IMPORT File, Kern, Modules, Texts, Viewers, Oberon, TextFrames, System, Web;

  CONST LOOK = 100; WHO = 200; BRING = 300; LAST = 399;   (* the tags of its jobs: LOOK + corner ... *)

  VAR
    W: Texts.Writer; name, addr: ARRAY 8, 64 OF CHAR; asked: INTEGER;   (* the corners; when they were asked *)
    more: BOOLEAN; phone: BOOLEAN;

  PROCEDURE Str(s: ARRAY OF CHAR); BEGIN Texts.WriteString(W, s) END Str;
  PROCEDURE Num(x: INTEGER); BEGIN Texts.WriteInt(W, x, 0) END Num;
  PROCEDURE Ln; BEGIN Texts.WriteLn(W) END Ln;
  PROCEDURE End; BEGIN Texts.WriteLn(W); Texts.Append(Oberon.Log, W) END End;

  PROCEDURE Read(): INTEGER;   (* corners.txt -> name, addr; how many have an address *)
    VAR h, c, k, n: INTEGER;

    PROCEDURE Word(h: INTEGER; VAR c: INTEGER; VAR s: ARRAY OF CHAR);
      VAR i: INTEGER;
    BEGIN WHILE (c = 32) OR (c = 9) DO c := File.Read(h) END; i := 0; WHILE (c > 32) & (i < 62) DO s[i] := CHR(c); INC(i); c := File.Read(h) END; s[i] := 0X
    END Word;

  BEGIN n := 0; FOR k := 0 TO 7 DO name[k][0] := 0X; addr[k][0] := 0X END; h := File.Open("corners.txt");
    IF h >= 0 THEN c := File.Read(h);
      WHILE c >= 0 DO
        WHILE (c >= 0) & (c <= 32) DO c := File.Read(h) END;
        IF (c >= 49) & (c <= 55) THEN k := c - 48; c := File.Read(h); IF c = 32 THEN Word(h, c, name[k]); Word(h, c, addr[k]); IF addr[k][0] # 0X THEN INC(n) END END END;
        WHILE (c >= 0) & (c # 10) DO c := File.Read(h) END
      END;
      File.Close(h)
    END
    RETURN n
  END Read;

  PROCEDURE None;   (* no corners yet: how to write them *)
  BEGIN Str("No corners yet.   House.Corners    writes them: which Toor7 is where"); End
  END None;

  PROCEDURE Corners*;   (* corners.txt in a viewer; the first time with an example in it *)
    VAR F: TextFrames.Frame; T: Texts.Text; o: Texts.Writer;
  BEGIN
    IF Kern.Info("corners.txt") >= 0 THEN F := System.OpenFile("corners.txt")
    ELSE T := Texts.New(); Texts.OpenWriter(o);
      Texts.WriteString(o, "# the other Toor7s of the house, one on a line: corner (1 to 7), name, address."); Texts.WriteLn(o);
      Texts.WriteString(o, "# These two are examples: write your own addresses over them, then Edit.Store and House.Who"); Texts.WriteLn(o);
      Texts.WriteString(o, "1 DESKTOP 192.168.0.10:7007"); Texts.WriteLn(o); Texts.WriteString(o, "2 PHONE 192.168.0.20:7007"); Texts.WriteLn(o);
      Texts.Append(T, o); Texts.Clean(T); F := System.NewViewer(T, "corners.txt", "corners.txt", Viewers.USER); Viewers.SetFocus(F)
    END
  END Corners;

  PROCEDURE Show*;   (* the corners *)
    VAR k: INTEGER;
  BEGIN
    IF Read() = 0 THEN None
    ELSE FOR k := 1 TO 7 DO IF addr[k][0] # 0X THEN Str("  House.Look "); Num(k); Str("    "); Str(name[k]); Str("  "); Str(addr[k]); Ln END END; Str("  House.Who    which of them are awake"); End
    END
  END Show;

  PROCEDURE Address(k: INTEGER; path: ARRAY OF CHAR; VAR u: Web.Url);
  BEGIN u := "http://"; Web.Add(u, addr[k]); Web.Add(u, path)
  END Address;

  PROCEDURE Corner(VAR S: Texts.Scanner): INTEGER;   (* the corner a command is about: its number or its name; 0 = none *)
    VAR k, r, i: INTEGER; a, b: CHAR;
  BEGIN r := 0; k := Read();
    IF S.class = Texts.Int THEN IF (S.i >= 1) & (S.i <= 7) THEN r := S.i END
    ELSIF S.class = Texts.Name THEN
      FOR k := 1 TO 7 DO i := 0; REPEAT a := S.s[i]; b := name[k][i]; IF (a >= "a") & (a <= "z") THEN a := CHR(ORD(a) - 32) END; IF (b >= "a") & (b <= "z") THEN b := CHR(ORD(b) - 32) END; INC(i) UNTIL (a # b) OR (a = 0X);
        IF (a = b) & (addr[k][0] # 0X) THEN r := k END END
    END;
    IF r > 0 THEN IF addr[r][0] = 0X THEN r := 0 END END
    RETURN r
  END Corner;

  (* ---------- the cube of another one ---------- *)

  PROCEDURE Hex(v: INTEGER): CHAR; BEGIN IF v < 10 THEN v := v + 48 ELSE v := v + 55 END; RETURN CHR(v) END Hex;

  PROCEDURE Listing(k: INTEGER);   (* Web.mem: {"machine":"..","objects":[[x,y,z,kind,"name",size,corner],...]} *)
    VAR p, n, x, y, z, kind, size, files, i, m: INTEGER; nm: ARRAY 200 OF CHAR; T: Texts.Text; F: TextFrames.Frame; o: Texts.Writer; ok: BOOLEAN;

    PROCEDURE Int(VAR p: INTEGER; n: INTEGER): INTEGER;
      VAR v: INTEGER;
    BEGIN v := 0; WHILE (p < n) & ((Web.mem[p] < "0") OR (Web.mem[p] > "9")) & (Web.mem[p] # 22X) & (Web.mem[p] # "]") DO INC(p) END;
      WHILE (p < n) & (Web.mem[p] >= "0") & (Web.mem[p] <= "9") DO v := v * 10 + ORD(Web.mem[p]) - 48; INC(p) END; RETURN v
    END Int;

  BEGIN p := 0; n := Web.n; files := 0; Texts.OpenWriter(o); ok := FALSE;
    WHILE (p + 10 < n) & ~ok DO ok := (Web.mem[p] = 22X) & (Web.mem[p + 1] = "o") & (Web.mem[p + 2] = "b") & (Web.mem[p + 3] = "j") & (Web.mem[p + 8] = 22X); INC(p) END;
    IF ~ok THEN Str(name[k]); Str(" has no cube to show"); End
    ELSE
      WHILE (p < n) & (Web.mem[p] # "[") DO INC(p) END; INC(p);
      WHILE p < n DO
        WHILE (p < n) & (Web.mem[p] # "[") & (Web.mem[p] # "]") DO INC(p) END;
        IF (p < n) & (Web.mem[p] = "[") THEN INC(p);
          x := Int(p, n); y := Int(p, n); z := Int(p, n); kind := Int(p, n); WHILE (p < n) & (Web.mem[p] # 22X) DO INC(p) END; INC(p);
          i := 0; m := 0; WHILE (p < n) & (Web.mem[p] # 22X) DO IF Web.mem[p] = "\" THEN INC(p) END; IF i < 198 THEN nm[i] := Web.mem[p]; INC(i) ELSE m := 1 END; IF (Web.mem[p] < " ") OR (Web.mem[p] = 22X) THEN m := 1 END; INC(p) END; nm[i] := 0X; INC(p);
          size := Int(p, n); WHILE (p < n) & (Web.mem[p] # "]") DO INC(p) END; INC(p);
          IF (kind = 0) & (m = 0) & (i > 0) THEN INC(files);
            Texts.WriteString(o, "House.Bring "); Texts.WriteInt(o, k, 0); Texts.Write(o, " "); Texts.WriteInt(o, x, 0); Texts.Write(o, ","); Texts.WriteInt(o, y, 0); Texts.Write(o, ","); Texts.WriteInt(o, z, 0);
            Texts.Write(o, " "); Texts.Write(o, 22X); Texts.WriteString(o, nm); Texts.Write(o, 22X); IF size > 0 THEN Texts.WriteString(o, "   "); Texts.WriteInt(o, (size + 1023) DIV 1024, 0); Texts.WriteString(o, " KB") END; Texts.WriteLn(o)
          END
        ELSE p := n
        END
      END;
      Str(name[k]); Str(": "); Num(files); Str(" files"); IF Web.n >= Web.MEM - 1 THEN Str(" (the list was too long; this is its beginning)") END; End;
      IF phone THEN Texts.Append(Oberon.Log, o) ELSE T := Texts.New(); Texts.Append(T, o); nm := "House."; Web.Add(nm, name[k]); Web.Add(nm, ".Tool"); System.ShowList(T, nm) END
    END
  END Listing;

  PROCEDURE Ended(ok: BOOLEAN; tag: INTEGER);   (* from Web *)
    VAR k: INTEGER;
  BEGIN k := tag MOD 100;
    IF tag < WHO THEN IF ok THEN Listing(k) END
    ELSIF tag < BRING THEN IF ok THEN Str("  "); Str(name[k]); Str(" is awake   House.Look "); Num(k); End END
    END
  END Ended;

  PROCEDURE Look*;   (* House.Look 1     House.Look LAPTOP *)
    VAR S: Texts.Scanner; k: INTEGER; u: Web.Url;
  BEGIN Oberon.OpenPar(S); k := Corner(S); phone := Oberon.FromPhone();
    IF k = 0 THEN Show ELSE Address(k, "/api/cub", u); IF Web.Start(u, "", Ended, LOOK + k) THEN END END
  END Look;

  PROCEDURE Who*;   (* who is awake? *)
    VAR k: INTEGER; u: Web.Url;
  BEGIN IF Read() = 0 THEN None ELSE FOR k := 1 TO 7 DO IF addr[k][0] # 0X THEN Address(k, "/api/origin", u); IF Web.Start(u, "", Ended, WHO + k) THEN END END END END
  END Who;

  PROCEDURE Bring*;   (* House.Bring 1 2,0,3 "Song one.mp3"     maybe: => Name.   Songs go to /MUSIC, pictures to /PICTURES, books to /BOOKS *)
    VAR S: Texts.Scanner; k, i, j, c: INTEGER; u: Web.Url; f, g: Web.Name; ok: BOOLEAN; at: ARRAY 3 OF INTEGER;
  BEGIN Oberon.OpenPar(S); k := Corner(S); ok := k > 0;
    FOR i := 0 TO 2 DO Texts.Scan(S); IF (S.class = Texts.Char) & (S.c = ",") THEN Texts.Scan(S) END; ok := ok & (S.class = Texts.Int); at[i] := S.i END; Texts.Scan(S);
    ok := ok & ((S.class = Texts.Name) OR (S.class = Texts.String)) & (S.line = 0) & (S.len > 0);
    IF ~ok THEN Str("House.Bring corner x,y,z name: House.Look shows the lines"); End
    ELSE Address(k, "/f/", u); i := 0; WHILE u[i] # 0X DO INC(i) END;
      FOR j := 0 TO 2 DO u[i] := CHR(48 + at[j] MOD 10); u[i + 1] := ","; i := i + 2 END; u[i - 1] := "/";
      j := 0; WHILE (S.s[j] # 0X) & (i < LEN(u) - 4) DO c := ORD(S.s[j]);
        IF (c >= 97) & (c <= 122) OR (c >= 65) & (c <= 90) OR (c >= 48) & (c <= 57) OR (c = 46) OR (c = 45) OR (c = 95) THEN u[i] := S.s[j]; INC(i) ELSE u[i] := "%"; u[i + 1] := Hex(c DIV 16); u[i + 2] := Hex(c MOD 16); i := i + 3 END; INC(j)
      END; u[i] := 0X;
      j := 0; WHILE (S.s[j] # 0X) & (j < 120) DO IF (S.s[j] = "/") OR (S.s[j] = ":") OR (S.s[j] = "\") OR (S.s[j] = "*") OR (S.s[j] = "?") OR (S.s[j] = "<") OR (S.s[j] = ">") OR (S.s[j] = "|") THEN g[j] := "_" ELSE g[j] := S.s[j] END; INC(j) END; g[j] := 0X;
      Web.Place(g, f); Texts.Scan(S);
      IF (S.class = Texts.Char) & (S.c = "=") & (S.line = 0) THEN Texts.Scan(S); IF (S.class = Texts.Char) & (S.c = ">") THEN Texts.Scan(S) END; IF (S.class = Texts.Name) OR (S.class = Texts.String) THEN FOR j := 0 TO 150 DO f[j] := S.s[j] END; f[151] := 0X END END;
      IF Web.Start(u, f, NIL, BRING + k) THEN Str("bringing "); Str(f); Str(" from "); Str(name[k]) ELSE Str("32 wait already") END; End
    END
  END Bring;

  PROCEDURE AtEnd; BEGIN Web.Forget(LOOK, LAST) END AtEnd;

BEGIN Texts.OpenWriter(W); phone := FALSE; Modules.AtEnd(AtEnd)
END House.
