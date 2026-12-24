MODULE Cube1;  (* CUBE 1 (15 dec 2026): English edition of Cub3 - the Cube server - Styx in 3D - written in Oberon, on the Toor7 kernel.
     A single 7x7x7 cube, closed like a torus (after 6 comes 0). Everything is a file and every thing has its place:
       files: x = the type (extension), y = the name, z = the size (0: <1K, 1: <8K ... 6: >=32M);
       one made through the Cube stays in the cell where it was made;
       machines live in the corners: corner k = (6*bit0, 6*bit1, 6*bit2), "me" (this Toor7) is corner 0;
       the running fairies and tasks are files on layer z = 3 (fairy-NAME, kernel-NAME).
     On the wire: 9P2000 (Styx). A directory = a cell; the steps are names: x+  y-  x+y+z-  x+3  3,5,1  corner5  ..
     Every cell has a "map". The registry: CUB24.TXT on the stick (x y z size name).
     The kernel (assembly) calls only the procedures exported from here; what the Cube needs from the kernel
     comes through Nucleu30 (the fairies, the screen, memory, the requests to the corner machines).
     The Romanian step "colt5" and the file "harta" are still understood.
     History: Cub1 10.12.2026 (for metal30), Cub2, Cub3 11.12.2026.
     Pion & Claude, 10.12.2026 / 15.12.2026 *)

  IMPORT SYSTEM, File, Clock, KCube;

  CONST
    OB = 512;          (* things in the cube *)
    FIDS = 64;         (* fids per connection *)
    TAB = 80;          (* connections: 0 COM2, 1..15 network, 16 + id = the fairies *)
    MSIZE = 8192;
    NAMELEN = 48;
    TASKS = 64;

  TYPE
    Name = ARRAY NAMELEN OF CHAR;
    Thing = RECORD name: Name; x, y, z, kind, corner, size: INTEGER END;   (* kind: 0 file, 1 machine, 2 empty slot *)
    Fid = RECORD used, x, y, z, ob, opened, dirty, buf, len, cap: INTEGER END;
      (* ob: -1 the cell directory, -2 the map, 1000 + id = a fairy, otherwise thing ob *)

  VAR
    thing: ARRAY OB OF Thing; n: INTEGER;
    fid: ARRAY TAB OF ARRAY FIDS OF Fid;
    machine: ARRAY 8 OF Name; linked: ARRAY 8 OF INTEGER;
    loaded, started: BOOLEAN;
    ri, ro, op, chan: INTEGER;            (* the message received, the answer, the position in the answer, the connection *)
    deferred: BOOLEAN;
    txt: ARRAY 2048 OF CHAR; nt: INTEGER;
    tmp: Name; data: ARRAY 8 OF INTEGER;

  (* ---------- strings ---------- *)
  PROCEDURE Len(s: ARRAY OF CHAR): INTEGER;
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO INC(i) END
    RETURN i
  END Len;

  PROCEDURE Same(a, b: ARRAY OF CHAR): BOOLEAN;
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(a)) & (i < LEN(b)) & (a[i] # 0X) & (a[i] = b[i]) DO INC(i) END
    RETURN ((i = LEN(a)) OR (a[i] = 0X)) & ((i = LEN(b)) OR (b[i] = 0X))
  END Same;

  PROCEDURE Copy(s: ARRAY OF CHAR; VAR d: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) & (i < LEN(d) - 1) DO d[i] := s[i]; INC(i) END; d[i] := 0X
  END Copy;

  PROCEDURE FromMem(a: INTEGER; VAR d: ARRAY OF CHAR);   (* C string from address a *)
    VAR i, c: INTEGER;
  BEGIN i := 0; c := SYSTEM.GET8(a);
    WHILE (c # 0) & (i < LEN(d) - 1) DO d[i] := CHR(c); INC(i); c := SYSTEM.GET8(a + i) END; d[i] := 0X
  END FromMem;

  PROCEDURE ToMem(s: ARRAY OF CHAR; a: INTEGER);       (* C string to address a *)
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO SYSTEM.PUT8(a + i, ORD(s[i])); INC(i) END; SYSTEM.PUT8(a + i, 0)
  END ToMem;

  PROCEDURE Mod7(v: INTEGER): INTEGER;
  BEGIN RETURN v MOD 7
  END Mod7;

  (* h MOD 7 with h seen as unsigned (as in C): 2^32 MOD 7 = 4 *)
  PROCEDURE Rest7(h: INTEGER): INTEGER;
    VAR r: INTEGER;
  BEGIN r := h MOD 7; IF h < 0 THEN r := (r + 4) MOD 7 END
    RETURN r
  END Rest7;

  PROCEDURE Hash(s: ARRAY OF CHAR; from, upto: INTEGER): INTEGER;   (* djb2, from "from" to "upto"-1 *)
    VAR h, i: INTEGER;
  BEGIN h := 5381; i := from; WHILE (i < upto) & (s[i] # 0X) DO h := h * 33 + ORD(s[i]); INC(i) END
    RETURN h
  END Hash;

  PROCEDURE SizeClass(m: INTEGER): INTEGER;
    VAR z, p: INTEGER;
  BEGIN z := 0; p := 1024; WHILE (z < 6) & (m >= p) DO INC(z); p := p * 8 END
    RETURN z
  END SizeClass;

  PROCEDURE Place*(s: ARRAY OF CHAR; size: INTEGER; VAR x, y, z: INTEGER);   (* type, name, size *)
    VAR k, p: INTEGER;
  BEGIN k := Len(s); p := k; WHILE (p > 0) & (s[p - 1] # ".") DO DEC(p) END;
    IF p > 0 THEN x := Rest7(Hash(s, p, k)); y := Rest7(Hash(s, 0, p - 1)) ELSE x := 0; y := Rest7(Hash(s, 0, k)) END;
    z := SizeClass(size)
  END Place;

  PROCEDURE IsCorner(x, y, z: INTEGER): BOOLEAN;
  BEGIN RETURN ((x = 0) OR (x = 6)) & ((y = 0) OR (y = 6)) & ((z = 0) OR (z = 6))
  END IsCorner;

  (* ---------- the registry ---------- *)
  PROCEDURE Find(s: ARRAY OF CHAR): INTEGER;   (* a file of this machine, by name *)
    VAR i, r: INTEGER;
  BEGIN r := -1; i := 0;
    WHILE (r < 0) & (i < n) DO IF (thing[i].kind = 0) & (thing[i].corner = 0) & Same(thing[i].name, s) THEN r := i END; INC(i) END
    RETURN r
  END Find;

  PROCEDURE Add(s: ARRAY OF CHAR; x, y, z, size, kind, corner: INTEGER): INTEGER;
    VAR i, place: INTEGER;
  BEGIN place := -1; i := 0;
    WHILE (place < 0) & (i < n) DO IF thing[i].kind = 2 THEN place := i END; INC(i) END;   (* a slot left free *)
    IF (place < 0) & (n < OB) THEN place := n; INC(n) END;
    IF place >= 0 THEN
      Copy(s, thing[place].name); thing[place].x := x; thing[place].y := y; thing[place].z := z;
      thing[place].kind := kind; thing[place].corner := corner; thing[place].size := size
    END
    RETURN place
  END Add;

  PROCEDURE Remove(i: INTEGER);
  BEGIN thing[i].kind := 2; thing[i].x := 255; thing[i].name[0] := 0X
  END Remove;

  PROCEDURE WriteNr(f, v: INTEGER);
    VAR t: ARRAY 12 OF CHAR; k: INTEGER;
  BEGIN k := 0; REPEAT t[k] := CHR(ORD("0") + v MOD 10); v := v DIV 10; INC(k) UNTIL v = 0;
    WHILE k > 0 DO DEC(k); File.Write(f, ORD(t[k])) END
  END WriteNr;

  PROCEDURE Save;
    VAR f, i, j: INTEGER;
  BEGIN f := File.Create("CUB24.TXT");
    IF f >= 0 THEN
      FOR i := 0 TO n - 1 DO
        IF (thing[i].kind = 0) & (thing[i].corner = 0) THEN
          WriteNr(f, thing[i].x); File.Write(f, 32); WriteNr(f, thing[i].y); File.Write(f, 32);
          WriteNr(f, thing[i].z); File.Write(f, 32); WriteNr(f, thing[i].size); File.Write(f, 32);
          j := 0; WHILE (j < NAMELEN) & (thing[i].name[j] # 0X) DO File.Write(f, ORD(thing[i].name[j])); INC(j) END;
          File.Write(f, 10)
        END
      END;
      File.Close(f)
    END
  END Save;

  PROCEDURE Load;
    VAR k, f, c, j, i: INTEGER; row: ARRAY 96 OF CHAR; v: ARRAY 4 OF INTEGER; nm: Name;
  BEGIN
    IF ~loaded THEN
      loaded := TRUE;
      FOR k := 0 TO 7 DO
        IF k = 0 THEN nm := "me" ELSE nm := "free" END;
        j := Add(nm, (k MOD 2) * 6, (k DIV 2 MOD 2) * 6, (k DIV 4) * 6, 0, 1, k)
      END;
      f := File.Open("CUB24.TXT");
      IF f < 0 THEN j := Add("CUB24.TXT", 0, 0, 0, 0, 0, 0)
      ELSE
        j := 0;
        REPEAT
          c := File.Read(f);
          IF (c >= 0) & (c # 10) THEN IF j < 95 THEN row[j] := CHR(c); INC(j) END
          ELSE
            row[j] := 0X;
            IF j > 0 THEN
              i := 0;
              FOR k := 0 TO 3 DO
                v[k] := 0;
                WHILE row[i] = " " DO INC(i) END;
                WHILE (row[i] >= "0") & (row[i] <= "9") DO v[k] := v[k] * 10 + ORD(row[i]) - ORD("0"); INC(i) END
              END;
              WHILE row[i] = " " DO INC(i) END;
              k := 0; WHILE (row[i] # 0X) & (k < NAMELEN - 1) DO nm[k] := row[i]; INC(k); INC(i) END; nm[k] := 0X;
              IF (k > 0) & (Find(nm) < 0) THEN k := Add(nm, Mod7(v[0]), Mod7(v[1]), Mod7(v[2]), v[3], 0, 0) END
            END;
            j := 0
          END
        UNTIL c < 0;
        File.Close(f)
      END
    END
  END Load;

  (* ---------- the fairies (from the kernel) ---------- *)
  PROCEDURE Fairy(id: INTEGER; VAR s: Name; VAR x, y, z: INTEGER): BOOLEAN;   (* fairy-NAME / kernel-NAME, on layer z = 3 *)
    VAR kind, h, i: INTEGER; nm: Name;
  BEGIN kind := KCube.Fairy(id, SYSTEM.ADR(tmp));
    IF kind > 0 THEN
      FromMem(SYSTEM.ADR(tmp), nm);
      h := Hash(nm, 0, NAMELEN); x := Rest7(h); y := Rest7(h DIV 7); z := 3;
      IF kind = 1 THEN s := "fairy-" ELSE s := "kernel-" END;
      i := Len(s); h := 0;
      WHILE (nm[h] # 0X) & (i < NAMELEN - 1) DO s[i] := nm[h]; INC(i); INC(h) END; s[i] := 0X
    END
    RETURN kind > 0
  END Fairy;

  PROCEDURE ObName(ob: INTEGER; VAR s: Name);
    VAR x, y, z: INTEGER; b: BOOLEAN;
  BEGIN
    IF ob = -2 THEN s := "map"
    ELSIF ob >= 1000 THEN b := Fairy(ob - 1000, s, x, y, z)
    ELSIF ob >= 0 THEN s := thing[ob].name
    ELSE s := ""
    END
  END ObName;

  PROCEDURE Count(x, y, z: INTEGER): INTEGER;
    VAR i, k, a, b, c: INTEGER; s: Name;
  BEGIN k := 0;
    FOR i := 0 TO n - 1 DO IF (thing[i].x = x) & (thing[i].y = y) & (thing[i].z = z) THEN INC(k) END END;
    FOR i := 2 TO TASKS - 1 DO IF Fairy(i, s, a, b, c) & (a = x) & (b = y) & (c = z) THEN INC(k) END END
    RETURN k
  END Count;

  (* ---------- the text of the things that are not on the stick ---------- *)
  PROCEDURE TS(s: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) & (nt < LEN(txt) - 1) DO txt[nt] := s[i]; INC(nt); INC(i) END
  END TS;

  PROCEDURE NL;
  BEGIN IF nt < LEN(txt) - 1 THEN txt[nt] := 0AX; INC(nt) END
  END NL;

  PROCEDURE TN(v: INTEGER);
    VAR t: ARRAY 12 OF CHAR; k: INTEGER;
  BEGIN IF v < 0 THEN TS("-"); v := -v END;
    k := 0; REPEAT t[k] := CHR(ORD("0") + v MOD 10); v := v DIV 10; INC(k) UNTIL v = 0;
    WHILE k > 0 DO DEC(k); IF nt < LEN(txt) - 1 THEN txt[nt] := t[k]; INC(nt) END END
  END TN;

  PROCEDURE Text(x, y, z, ob: INTEGER);
    VAR dx, dy, dz, k, i: INTEGER; s: Name;
  BEGIN nt := 0;
    IF ob = -2 THEN
      TS("Cube - cell "); TN(x); TS(","); TN(y); TS(","); TN(z); TS("  (the cube is a 7x7x7 torus: after 6 comes 0)"); NL;
      TS("Here: "); TN(Count(x, y, z)); TS(" things."); NL; TS("Neighbours (step: how many things):"); NL;
      FOR dz := -1 TO 1 DO FOR dy := -1 TO 1 DO FOR dx := -1 TO 1 DO
        IF (dx # 0) OR (dy # 0) OR (dz # 0) THEN
          k := Count(Mod7(x + dx), Mod7(y + dy), Mod7(z + dz));
          IF k > 0 THEN
            IF dx > 0 THEN TS("x+") ELSIF dx < 0 THEN TS("x-") END;
            IF dy > 0 THEN TS("y+") ELSIF dy < 0 THEN TS("y-") END;
            IF dz > 0 THEN TS("z+") ELSIF dz < 0 THEN TS("z-") END;
            TS(": "); TN(k); NL
          END
        END
      END END END;
      TS("Steps: cd x+ | cd x+y+z- (diagonal) | cd x+3 | cd 3,5,1 | cd corner5 | cd .. (centre)"); NL
    ELSIF ob >= 1000 THEN
      k := KCube.FairyInfo(ob - 1000, SYSTEM.ADR(data)); ObName(ob, s);
      TS("fairy "); TS(s); NL; TS("task "); TN(ob - 1000);
      IF data[0] = 2 THEN NL; TS("state: sleeping") ELSE NL; TS("state: running") END; NL;
      TS("switches: "); TN(data[1]); NL;
      IF data[3] > 0 THEN TS("panel "); TN(data[2]); TS(", cell "); TN(data[3]); TS(" x "); TN(data[4]); NL END
    ELSIF (ob >= 0) & (thing[ob].kind = 1) & (thing[ob].corner = 0) THEN
      k := KCube.Screen(SYSTEM.ADR(data));
      TS("machine: me (Toor7)"); NL; TS("screen "); TN(data[0]); TS(" x "); TN(data[1]); NL;
      TS("since boot: "); TN(data[2]); TS(" s"); NL; TS("objects in the cube: "); TN(n); NL;
      TS("Cube is written in Oberon (Cube1.Mod), on the Toor7 kernel"); NL
    ELSIF (ob >= 0) & (thing[ob].kind = 1) & (machine[thing[ob].corner][0] # 0X) THEN
      k := 0; FOR i := 0 TO n - 1 DO IF (thing[i].kind = 0) & (thing[i].corner = thing[ob].corner) THEN INC(k) END END;
      TS("machine: "); TS(machine[thing[ob].corner]); TS(" (corner "); TN(thing[ob].corner); TS(")"); NL;
      TS("connected for "); TN((Clock.Ms() - linked[thing[ob].corner]) DIV 1000); TS(" s"); NL;
      TS("its files in the cube: "); TN(k); NL
    ELSIF (ob >= 0) & (thing[ob].kind = 1) THEN TS("corner "); TN(thing[ob].corner); TS(": no machine connected yet"); NL
    ELSIF ob >= 0 THEN TS("file from machine "); TS(machine[thing[ob].corner]); TS(" (corner "); TN(thing[ob].corner); TS(")"); NL
    END
  END Text;

  (* ---------- 9P: reading and writing ---------- *)
  PROCEDURE G(a, k: INTEGER): INTEGER;   (* k bytes, least significant first (k <= 4) *)
    VAR v, i: INTEGER;
  BEGIN v := 0; FOR i := k - 1 TO 0 BY -1 DO v := v * 256 + SYSTEM.GET8(a + i) END
    RETURN v
  END G;

  PROCEDURE P(v, k: INTEGER);
    VAR i: INTEGER;
  BEGIN FOR i := 0 TO k - 1 DO SYSTEM.PUT8(ro + op, v MOD 256); v := ASR(v, 8); INC(op) END
  END P;

  PROCEDURE PS(s: ARRAY OF CHAR);
    VAR i, k: INTEGER;
  BEGIN k := Len(s); P(k, 2); FOR i := 0 TO k - 1 DO SYSTEM.PUT8(ro + op, ORD(s[i])); INC(op) END
  END PS;

  PROCEDURE Str(a: INTEGER; VAR s: ARRAY OF CHAR): INTEGER;   (* a 9P string from a; returns its length *)
    VAR l, i: INTEGER;
  BEGIN l := G(a, 2); i := 0;
    WHILE (i < l) & (i < LEN(s) - 1) DO s[i] := CHR(SYSTEM.GET8(a + 2 + i)); INC(i) END; s[i] := 0X
    RETURN l
  END Str;

  PROCEDURE QPath(VAR f: Fid): INTEGER;   (* qid.path, 32 bits are enough *)
    VAR c: INTEGER;
  BEGIN c := (f.x * 49 + f.y * 7 + f.z) * 65536;
    IF f.ob = -1 THEN c := c + 65535 ELSIF f.ob = -2 THEN c := c + 65534 ELSE c := c + f.ob MOD 32768 END
    RETURN c
  END QPath;

  PROCEDURE Qid(dir: BOOLEAN; qpath: INTEGER);
  BEGIN IF dir THEN P(128, 1) ELSE P(0, 1) END; P(0, 4); P(qpath, 4); P(0, 4)
  END Qid;

  PROCEDURE Stat(s: ARRAY OF CHAR; dir: BOOLEAN; qpath, len: INTEGER);
    VAR start, k: INTEGER;
  BEGIN start := op; P(0, 2); P(0, 2); P(0, 4); Qid(dir, qpath);
    IF dir THEN P(800001EDH, 4) ELSE P(1A4H, 4) END;
    P(0, 4); P(0, 4); P(len, 4); P(0, 4);
    PS(s); PS("pion"); PS("pion"); PS("pion");
    k := op - start - 2; SYSTEM.PUT8(ro + start, k MOD 256); SYSTEM.PUT8(ro + start + 1, k DIV 256)
  END Stat;

  PROCEDURE Error(tag: INTEGER; s: ARRAY OF CHAR);
  BEGIN op := 0; P(0, 4); P(107, 1); P(tag, 2); PS(s)
  END Error;

  PROCEDURE Step(w: ARRAY OF CHAR; VAR x, y, z: INTEGER): BOOLEAN;   (* a step through the cube; FALSE = not a step *)
    VAR a, b, c, i, s, k: INTEGER; ax: CHAR; ok: BOOLEAN;
  BEGIN ok := TRUE;
    IF Same(w, "..") THEN x := 3; y := 3; z := 3
    ELSIF (w[0] = "c") & (w[1] = "o") & (w[2] = "r") & (w[3] = "n") & (w[4] = "e") & (w[5] = "r") & (w[6] >= "0") & (w[6] <= "7") & (w[7] = 0X) THEN   (* corner5 *)
      k := ORD(w[6]) - ORD("0"); x := (k MOD 2) * 6; y := (k DIV 2 MOD 2) * 6; z := (k DIV 4) * 6
    ELSIF (w[0] = "c") & (w[1] = "o") & (w[2] = "l") & (w[3] = "t") & (w[4] >= "0") & (w[4] <= "7") & (w[5] = 0X) THEN   (* colt5, the Romanian name *)
      k := ORD(w[4]) - ORD("0"); x := (k MOD 2) * 6; y := (k DIV 2 MOD 2) * 6; z := (k DIV 4) * 6
    ELSIF (w[0] >= "0") & (w[0] <= "6") & (w[1] = ",") & (w[2] >= "0") & (w[2] <= "6") & (w[3] = ",") & (w[4] >= "0") & (w[4] <= "6") & (w[5] = 0X) THEN
      x := ORD(w[0]) - ORD("0"); y := ORD(w[2]) - ORD("0"); z := ORD(w[4]) - ORD("0")
    ELSE
      a := x; b := y; c := z; i := 0; ok := w[0] # 0X;
      WHILE ok & (w[i] # 0X) DO             (* x+ x- x+y-z+ x+3 ; +x, -y work too *)
        IF (w[i] = "+") OR (w[i] = "-") THEN ax := w[i + 1]; IF w[i] = "+" THEN s := 1 ELSE s := -1 END
        ELSE ax := w[i]; IF w[i + 1] = "+" THEN s := 1 ELSIF w[i + 1] = "-" THEN s := -1 ELSE s := 0 END
        END;
        IF (s = 0) OR (w[i + 1] = 0X) THEN ok := FALSE
        ELSE
          i := i + 2; k := 0;
          WHILE (w[i] >= "0") & (w[i] <= "9") DO k := k * 10 + ORD(w[i]) - ORD("0"); INC(i) END;
          IF k = 0 THEN k := 1 END;
          IF ax = "x" THEN a := a + s * k ELSIF ax = "y" THEN b := b + s * k ELSIF ax = "z" THEN c := c + s * k ELSE ok := FALSE END
        END
      END;
      IF ok THEN x := Mod7(a); y := Mod7(b); z := Mod7(c) END
    END
    RETURN ok
  END Step;

  PROCEDURE Remote(ob: INTEGER): BOOLEAN;
  BEGIN RETURN (ob >= 0) & (ob < 1000) & (thing[ob].kind = 0) & (thing[ob].corner # 0)
  END Remote;

  PROCEDURE IsFile(ob: INTEGER): BOOLEAN;
  BEGIN RETURN (ob >= 0) & (ob < 1000) & (thing[ob].kind = 0)
  END IsFile;

  PROCEDURE Put(VAR f: Fid; c: INTEGER);   (* a byte at the end of the fid's memory *)
    VAR new, i: INTEGER;
  BEGIN
    IF f.len = f.cap THEN
      IF f.cap = 0 THEN f.cap := 4096 ELSE f.cap := f.cap * 2 END;
      new := KCube.Alloc(f.cap);
      FOR i := 0 TO f.len - 1 DO SYSTEM.PUT8(new + i, SYSTEM.GET8(f.buf + i)) END;
      IF f.buf # 0 THEN KCube.Free(f.buf) END;
      f.buf := new
    END;
    SYSTEM.PUT8(f.buf + f.len, c); INC(f.len)
  END Put;

  PROCEDURE LoadFile(VAR f: Fid);
    VAR h, c: INTEGER;
  BEGIN f.len := 0;
    h := File.Open(thing[f.ob].name);
    IF h >= 0 THEN c := File.Read(h); WHILE c >= 0 DO Put(f, c); c := File.Read(h) END; File.Close(h) END
  END LoadFile;

  PROCEDURE Release(VAR f: Fid);
    VAR h, i: INTEGER;
  BEGIN
    IF f.dirty # 0 THEN
      IF IsFile(f.ob) & (thing[f.ob].corner = 0) THEN
        h := File.Create(thing[f.ob].name);
        IF h >= 0 THEN FOR i := 0 TO f.len - 1 DO File.Write(h, SYSTEM.GET8(f.buf + i)) END; File.Close(h) END;
        thing[f.ob].size := f.len; Save
      END
    END;
    IF f.buf # 0 THEN KCube.Free(f.buf) END;
    f.buf := 0; f.len := 0; f.cap := 0; f.used := 0; f.dirty := 0; f.opened := 0
  END Release;

  PROCEDURE TextToFid(VAR f: Fid);
    VAR i: INTEGER;
  BEGIN Text(f.x, f.y, f.z, f.ob); f.len := 0; FOR i := 0 TO nt - 1 DO Put(f, ORD(txt[i])) END
  END TextToFid;

  PROCEDURE List(VAR f: Fid; off, cnt: INTEGER);   (* the directory: the map, the things in the cell, the fairies here *)
    VAR i, x, y, z, pos, start, m: INTEGER; t: Fid; s: Name;
  BEGIN
    t := f; pos := 0; start := op;
    i := -1;
    WHILE i < n + TASKS DO
      m := -100;
      IF i = -1 THEN m := -2
      ELSIF i < n THEN IF (thing[i].x = f.x) & (thing[i].y = f.y) & (thing[i].z = f.z) THEN m := i END
      ELSIF (i - n >= 2) & Fairy(i - n, s, x, y, z) & (x = f.x) & (y = f.y) & (z = f.z) THEN m := 1000 + i - n
      END;
      IF m # -100 THEN
        t.ob := m; ObName(m, s);
        x := op;
        IF IsFile(m) THEN Stat(s, FALSE, QPath(t), thing[m].size) ELSE Stat(s, FALSE, QPath(t), 0) END;
        IF (pos < off) OR (op - start > cnt) THEN y := op - x; op := x; IF pos < off THEN pos := pos + y ELSE i := n + TASKS END
        ELSE pos := pos + (op - x)
        END
      END;
      INC(i)
    END
  END List;

  PROCEDURE Message0(): INTEGER;
    VAR type, tag, a, k, nn, nw, done, pos, l, o, m, x, y, z, off, cnt, mod, perm: INTEGER;
      f, d: INTEGER; t: Fid; w, zn: Name; ok: BOOLEAN;
  BEGIN
    type := SYSTEM.GET8(ri + 4); tag := G(ri + 5, 2); a := ri + 7;
    op := 4; P(type + 1, 1); P(tag, 2); deferred := FALSE;
    IF type = 100 THEN                                   (* Tversion *)
      m := G(a, 4); IF m > MSIZE THEN m := MSIZE END;
      FOR k := 0 TO FIDS - 1 DO IF fid[chan][k].used # 0 THEN Release(fid[chan][k]) END END;
      P(m, 4); PS("9P2000")
    ELSIF type = 102 THEN Error(tag, "Cube asks for no password")
    ELSIF type = 104 THEN                                (* Tattach: you enter the cube at the centre *)
      f := G(a, 4);
      IF (f < 0) OR (f >= FIDS) THEN Error(tag, "too many fids")
      ELSE
        IF fid[chan][f].used # 0 THEN Release(fid[chan][f]) END;
        fid[chan][f].used := 1; fid[chan][f].x := 3; fid[chan][f].y := 3; fid[chan][f].z := 3;
        fid[chan][f].ob := -1; fid[chan][f].opened := 0; fid[chan][f].dirty := 0;
        Qid(TRUE, QPath(fid[chan][f]))
      END
    ELSIF type = 108 THEN                                (* Tflush *)
    ELSIF type = 110 THEN                                (* Twalk: steps through the cube *)
      f := G(a, 4); nn := G(a + 4, 4); nw := G(a + 8, 2);
      IF (f < 0) OR (f >= FIDS) OR (fid[chan][f].used = 0) OR (nn < 0) OR (nn >= FIDS) THEN Error(tag, "unknown fid")
      ELSE
        t := fid[chan][f]; t.buf := 0; t.len := 0; t.cap := 0; t.opened := 0; t.dirty := 0;
        pos := op; P(0, 2); done := 0; d := a + 10; ok := TRUE;
        WHILE ok & (done < nw) DO
          l := Str(d, w); d := d + 2 + l;
          IF t.ob # -1 THEN ok := FALSE
          ELSIF Step(w, t.x, t.y, t.z) THEN Qid(TRUE, QPath(t)); INC(done)
          ELSE
            m := -100;
            IF Same(w, "map") OR Same(w, "harta") THEN m := -2 END;
            k := 0; WHILE (m = -100) & (k < n) DO
              IF (thing[k].x = t.x) & (thing[k].y = t.y) & (thing[k].z = t.z) & Same(thing[k].name, w) THEN m := k END; INC(k)
            END;
            k := 2; WHILE (m = -100) & (k < TASKS) DO
              IF Fairy(k, zn, x, y, z) & (x = t.x) & (y = t.y) & (z = t.z) & Same(zn, w) THEN m := 1000 + k END; INC(k)
            END;
            IF m = -100 THEN ok := FALSE ELSE t.ob := m; Qid(FALSE, QPath(t)); INC(done) END
          END
        END;
        IF (done = 0) & (nw > 0) THEN Error(tag, "nothing there")
        ELSE
          SYSTEM.PUT8(ro + pos, done); SYSTEM.PUT8(ro + pos + 1, 0);
          IF done = nw THEN
            IF (nn # f) & (fid[chan][nn].used # 0) THEN Release(fid[chan][nn]) END;
            fid[chan][nn] := t; fid[chan][nn].used := 1
          END
        END
      END
    ELSIF type = 112 THEN                                (* Topen *)
      f := G(a, 4); mod := SYSTEM.GET8(a + 4);
      IF (f < 0) OR (f >= FIDS) OR (fid[chan][f].used = 0) THEN Error(tag, "unknown fid")
      ELSIF Remote(fid[chan][f].ob) & ((mod MOD 4 # 0) OR (mod DIV 16 MOD 2 = 1)) THEN Error(tag, "file from another machine: read only")
      ELSE
        IF Remote(fid[chan][f].ob) THEN
        ELSIF IsFile(fid[chan][f].ob) THEN
          IF mod DIV 16 MOD 2 = 1 THEN fid[chan][f].len := 0; fid[chan][f].dirty := 1 ELSE LoadFile(fid[chan][f]) END
        ELSIF fid[chan][f].ob # -1 THEN TextToFid(fid[chan][f])
        END;
        fid[chan][f].opened := 1;
        Qid(fid[chan][f].ob = -1, QPath(fid[chan][f])); P(MSIZE - 24, 4)
      END
    ELSIF type = 114 THEN                                (* Tcreate: a new file stays in the cell where you made it *)
      f := G(a, 4); l := Str(a + 4, w); perm := G(a + 6 + l, 4);
      IF (f < 0) OR (f >= FIDS) OR (fid[chan][f].used = 0) OR (fid[chan][f].ob # -1) THEN Error(tag, "files are made only inside a cell")
      ELSIF ASR(perm, 31) # 0 THEN Error(tag, "cells already exist: no folders are made")
      ELSE
        o := Find(w);
        IF o >= 0 THEN thing[o].x := fid[chan][f].x; thing[o].y := fid[chan][f].y; thing[o].z := fid[chan][f].z
        ELSE o := Add(w, fid[chan][f].x, fid[chan][f].y, fid[chan][f].z, 0, 0, 0)
        END;
        IF o < 0 THEN Error(tag, "the cube is full")
        ELSE Save;
          fid[chan][f].ob := o; fid[chan][f].opened := 1; fid[chan][f].dirty := 1; fid[chan][f].len := 0;
          Qid(FALSE, QPath(fid[chan][f])); P(MSIZE - 24, 4)
        END
      END
    ELSIF type = 116 THEN                                (* Tread *)
      f := G(a, 4); off := G(a + 4, 4); cnt := G(a + 12, 4);
      IF cnt > MSIZE - 24 THEN cnt := MSIZE - 24 END;
      IF (f < 0) OR (f >= FIDS) OR (fid[chan][f].used = 0) THEN Error(tag, "unknown fid")
      ELSIF Remote(fid[chan][f].ob) THEN           (* we ask the corner machine for it; the answer comes later *)
        o := fid[chan][f].ob; ToMem(thing[o].name, SYSTEM.ADR(tmp));
        IF KCube.Request(thing[o].corner, SYSTEM.ADR(tmp), off, cnt, tag) = 0 THEN Error(tag, "the corner machine no longer answers")
        ELSE deferred := TRUE
        END
      ELSE
        pos := op; P(0, 4);
        IF fid[chan][f].ob = -1 THEN List(fid[chan][f], off, cnt)
        ELSE
          k := fid[chan][f].len - off; IF k < 0 THEN k := 0 END; IF k > cnt THEN k := cnt END;
          FOR x := 0 TO k - 1 DO SYSTEM.PUT8(ro + op, SYSTEM.GET8(fid[chan][f].buf + off + x)); INC(op) END
        END;
        k := op - pos - 4; SYSTEM.PUT8(ro + pos, k MOD 256); SYSTEM.PUT8(ro + pos + 1, k DIV 256)
      END
    ELSIF type = 118 THEN                                (* Twrite *)
      f := G(a, 4); off := G(a + 4, 4); cnt := G(a + 12, 4);
      IF (f < 0) OR (f >= FIDS) OR (fid[chan][f].used = 0) OR ~IsFile(fid[chan][f].ob) OR Remote(fid[chan][f].ob) THEN Error(tag, "nothing is written here")
      ELSE
        WHILE fid[chan][f].len < off DO Put(fid[chan][f], 0) END;
        FOR x := 0 TO cnt - 1 DO
          IF off + x < fid[chan][f].len THEN SYSTEM.PUT8(fid[chan][f].buf + off + x, SYSTEM.GET8(a + 16 + x))
          ELSE Put(fid[chan][f], SYSTEM.GET8(a + 16 + x))
          END
        END;
        fid[chan][f].dirty := 1; P(cnt, 4)
      END
    ELSIF type = 120 THEN                                (* Tclunk *)
      f := G(a, 4); IF (f >= 0) & (f < FIDS) & (fid[chan][f].used # 0) THEN Release(fid[chan][f]) END
    ELSIF type = 122 THEN                                (* Tremove: takes the file out of the cube (it stays on the stick) *)
      f := G(a, 4);
      IF (f < 0) OR (f >= FIDS) OR (fid[chan][f].used = 0) THEN Error(tag, "unknown fid")
      ELSIF Remote(fid[chan][f].ob) THEN Error(tag, "file from another machine: not deleted from here")
      ELSE
        IF IsFile(fid[chan][f].ob) THEN fid[chan][f].dirty := 0; Remove(fid[chan][f].ob); Save END;
        Release(fid[chan][f])
      END
    ELSIF type = 124 THEN                                (* Tstat *)
      f := G(a, 4);
      IF (f < 0) OR (f >= FIDS) OR (fid[chan][f].used = 0) THEN Error(tag, "unknown fid")
      ELSE
        pos := op; P(0, 2); t := fid[chan][f];
        IF t.ob = -1 THEN
          w[0] := CHR(ORD("0") + t.x); w[1] := ","; w[2] := CHR(ORD("0") + t.y); w[3] := ","; w[4] := CHR(ORD("0") + t.z); w[5] := 0X;
          Stat(w, TRUE, QPath(t), 0)
        ELSE
          ObName(t.ob, w);
          IF Remote(t.ob) THEN Stat(w, FALSE, QPath(t), thing[t.ob].size)
          ELSIF IsFile(t.ob) THEN IF t.opened # 0 THEN Stat(w, FALSE, QPath(t), t.len) ELSE Stat(w, FALSE, QPath(t), thing[t.ob].size) END
          ELSE Text(t.x, t.y, t.z, t.ob); Stat(w, FALSE, QPath(t), nt)
          END
        END;
        k := op - pos - 2; SYSTEM.PUT8(ro + pos, k MOD 256); SYSTEM.PUT8(ro + pos + 1, k DIV 256)
      END
    ELSIF type = 126 THEN                                (* Twstat: accepted, nothing changes *)
    ELSE Error(tag, "unknown message")
    END;
    IF deferred THEN op := 0
    ELSE SYSTEM.PUT8(ro, op MOD 256); SYSTEM.PUT8(ro + 1, op DIV 256 MOD 256); SYSTEM.PUT8(ro + 2, op DIV 65536); SYSTEM.PUT8(ro + 3, 0)
    END
    RETURN op
  END Message0;

  (* ---------- what the kernel calls ---------- *)

  (* a 9P message from address "input"; the answer at "output"; returns the length (0 = it comes later) *)
  PROCEDURE Message*(c, input, output: INTEGER): INTEGER;
    VAR r: INTEGER;
  BEGIN
    IF ~loaded THEN Load END;
    IF (c < 0) OR (c >= TAB) THEN r := -1
    ELSE chan := c; ri := input; ro := output; r := Message0()
    END
    RETURN r
  END Message;

  PROCEDURE Forget*(c: INTEGER);   (* a connection closed / a fairy ended *)
    VAR k: INTEGER;
  BEGIN IF (c >= 0) & (c < TAB) THEN FOR k := 0 TO FIDS - 1 DO IF fid[c][k].used # 0 THEN Release(fid[c][k]) END END END
  END Forget;

  PROCEDURE Start*;
  BEGIN started := TRUE; Load
  END Start;

  PROCEDURE Things*(): INTEGER;
  BEGIN RETURN n
  END Things;

  PROCEDURE New*(nameAdr: INTEGER);   (* a new file made by a program gets its place *)
    VAR x, y, z, k: INTEGER; s: Name;
  BEGIN
    IF started THEN
      IF ~loaded THEN Load END;
      FromMem(nameAdr, s);
      IF Find(s) < 0 THEN Place(s, 0, x, y, z); k := Add(s, x, y, z, 0, 0, 0); IF k >= 0 THEN Save END END
    END
  END New;

  (* the corner machines (called by the network) *)
  PROCEDURE SetName*(corner, nameAdr: INTEGER);
    VAR i: INTEGER; s: Name;
  BEGIN
    IF nameAdr = 0 THEN s := "" ELSE FromMem(nameAdr, s) END;
    Copy(s, machine[corner]); linked[corner] := Clock.Ms();
    FOR i := 0 TO n - 1 DO
      IF (thing[i].kind = 1) & (thing[i].corner = corner) THEN IF s[0] = 0X THEN thing[i].name := "free" ELSE Copy(s, thing[i].name) END END
    END
  END SetName;

  PROCEDURE Used*(corner: INTEGER): INTEGER;
    VAR r: INTEGER;
  BEGIN IF machine[corner][0] # 0X THEN r := 1 ELSE r := 0 END
    RETURN r
  END Used;

  PROCEDURE ClearCorner*(corner: INTEGER);   (* the files of a machine (before a new list or when it leaves) *)
    VAR i: INTEGER;
  BEGIN FOR i := 0 TO n - 1 DO IF (thing[i].kind = 0) & (thing[i].corner = corner) THEN Remove(i) END END
  END ClearCorner;

  PROCEDURE AddCorner*(corner, nameAdr, size: INTEGER);
    VAR x, y, z, k: INTEGER; s: Name;
  BEGIN FromMem(nameAdr, s); Place(s, size, x, y, z); k := Add(s, x, y, z, size, 0, corner)
  END AddCorner;

  (* for the browser: thing i -> name at nameAdr, [x, y, z, kind, size, corner] at dataAdr; FALSE = empty slot *)
  PROCEDURE ThingAt*(i, nameAdr, dataAdr: INTEGER): BOOLEAN;
    VAR ok: BOOLEAN;
  BEGIN ok := (i >= 0) & (i < n) & (thing[i].kind # 2);
    IF ok THEN
      ToMem(thing[i].name, nameAdr);
      SYSTEM.PUT32(dataAdr, thing[i].x); SYSTEM.PUT32(dataAdr + 4, thing[i].y); SYSTEM.PUT32(dataAdr + 8, thing[i].z);
      SYSTEM.PUT32(dataAdr + 12, thing[i].kind); SYSTEM.PUT32(dataAdr + 16, thing[i].size); SYSTEM.PUT32(dataAdr + 20, thing[i].corner)
    END
    RETURN ok
  END ThingAt;

  (* for the browser: fairy id -> name and place; FALSE = there is none *)
  PROCEDURE FairyPlace*(id, nameAdr, dataAdr: INTEGER): BOOLEAN;
    VAR x, y, z: INTEGER; s: Name; ok: BOOLEAN;
  BEGIN ok := Fairy(id, s, x, y, z);
    IF ok THEN ToMem(s, nameAdr); SYSTEM.PUT32(dataAdr, x); SYSTEM.PUT32(dataAdr + 4, y); SYSTEM.PUT32(dataAdr + 8, z) END
    RETURN ok
  END FairyPlace;

  (* for the browser: what is "name" in cell x,y,z? 1 a file on the stick (name at nameAdr), 2 text (at outAdr, the length in SYSTEM.GET32(outAdr - 4) ... see Text), 3 on another machine, 0 nothing *)
  PROCEDURE What*(x, y, z, nameAdr, outAdr: INTEGER): INTEGER;
    VAR k, m, a, b, c, r, i: INTEGER; s, w: Name;
  BEGIN FromMem(nameAdr, w); m := -100;
    IF Same(w, "map") OR Same(w, "harta") THEN m := -2 END;
    k := 0; WHILE (m = -100) & (k < n) DO
      IF (thing[k].kind # 2) & (thing[k].x = x) & (thing[k].y = y) & (thing[k].z = z) & Same(thing[k].name, w) THEN m := k END; INC(k)
    END;
    k := 2; WHILE (m = -100) & (k < TASKS) DO
      IF Fairy(k, s, a, b, c) & (a = x) & (b = y) & (c = z) & Same(s, w) THEN m := 1000 + k END; INC(k)
    END;
    IF m = -100 THEN r := 0
    ELSIF Remote(m) THEN r := 3
    ELSIF IsFile(m) THEN r := 1
    ELSE Text(x, y, z, m); SYSTEM.PUT32(outAdr, nt); FOR i := 0 TO nt - 1 DO SYSTEM.PUT8(outAdr + 4 + i, ORD(txt[i])) END; r := 2
    END
    RETURN r
  END What;

END Cube1.
