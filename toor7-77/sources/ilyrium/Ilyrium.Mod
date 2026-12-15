MODULE Ilyrium;  (* ILYRIUM (15 dec 2026): the ILYRIUM v1 cipher as a utility - ILYRIUM.ELF, on Toor7 (from the shell) and on any Linux.
       ILYRIUM.ELF key NAME.KEY [n]      a new secret key: 6 cubes + a Nephilim trajectory of n nodes (5..13, 7 by default)
       ILYRIUM.ELF enc NAME.KEY IN OUT   encrypts file IN into OUT (text: IV + salt + ciphertext, in hex, as v1)
       ILYRIUM.ELF dec NAME.KEY IN OUT   decrypts OUT of enc back into the original file
       ILYRIUM.ELF text NAME.KEY words   encrypts the words, writes the hex on the screen
       ILYRIUM.ELF hex NAME.KEY HEX      decrypts a hex message, writes the text on the screen
       ILYRIUM.ELF show NAME.KEY         the cubes, the trajectory and the size of the key space
       ILYRIUM.ELF test                  checks the cipher against vectors made by ilyrium_v1.html
     The key file is text: "cubes: X3 Y0 Z5 X1 Y6 Z2" and "path: 0,4,1 3,6,4 ..." - it is the whole secret.
     A new key takes every node of the trajectory at random (the browser page derives them from a seed, which
     uses only part of the 343^n space); the cipher is the same, so both kinds of key work everywhere.
     The IV and the salt are new random bytes for every message (RDRAND or getrandom) and travel with it.
     The cipher itself is in Ilyrium1 (the same as the browser page). Files up to 4 MB.
     Pion & Claude, 15.12.2026 *)

  IMPORT Out, File, Arg, Ilyrium1;

  CONST MAX = 4194304;

  VAR buf: ARRAY MAX OF CHAR; n: INTEGER;
    iv: ARRAY 16 OF CHAR; salt: ARRAY 8 OF CHAR;
    key: Ilyrium1.Key;
    cmd, a1, a2, a3: ARRAY 256 OF CHAR;

  (* ---------- small helpers ---------- *)

  PROCEDURE Same(VAR a: ARRAY OF CHAR; b: ARRAY OF CHAR): BOOLEAN;
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (a[i] # 0X) & (a[i] = b[i]) DO INC(i) END; RETURN a[i] = b[i]
  END Same;

  PROCEDURE Hex(v: INTEGER);   (* one byte, 2 hex digits *)
    VAR d: ARRAY 17 OF CHAR;
  BEGIN d := "0123456789abcdef"; Out.Char(d[v DIV 16]); Out.Char(d[v MOD 16])
  END Hex;

  PROCEDURE HexVal(c: CHAR): INTEGER;   (* -1 if c is not a hex digit *)
    VAR v: INTEGER;
  BEGIN v := -1;
    IF (c >= "0") & (c <= "9") THEN v := ORD(c) - ORD("0")
    ELSIF (c >= "a") & (c <= "f") THEN v := ORD(c) - ORD("a") + 10
    ELSIF (c >= "A") & (c <= "F") THEN v := ORD(c) - ORD("A") + 10
    END;
    RETURN v
  END HexVal;

  PROCEDURE Help;
  BEGIN
    Out.String("ILYRIUM v1 - the Z7 cipher (7 cubes, the Nephilim trajectory, CBC), in Oberon"); Out.Ln;
    Out.String("  ILYRIUM.ELF key NAME.KEY [n]      a new secret key (n = 5..13 trajectory nodes, 7 by default)"); Out.Ln;
    Out.String("  ILYRIUM.ELF enc NAME.KEY IN OUT   encrypt a file (OUT is hex text: IV + salt + ciphertext)"); Out.Ln;
    Out.String("  ILYRIUM.ELF dec NAME.KEY IN OUT   decrypt it back"); Out.Ln;
    Out.String("  ILYRIUM.ELF text NAME.KEY words   encrypt the words, show the hex"); Out.Ln;
    Out.String("  ILYRIUM.ELF hex NAME.KEY HEX      decrypt a hex message, show the text"); Out.Ln;
    Out.String("  ILYRIUM.ELF show NAME.KEY         show the key and the key space"); Out.Ln;
    Out.String("  ILYRIUM.ELF test                  check against the vectors of ilyrium_v1.html"); Out.Ln
  END Help;

  (* ---------- files ---------- *)

  PROCEDURE Load(VAR name: ARRAY OF CHAR): BOOLEAN;   (* the whole file into buf[0..n) *)
    VAR f, c: INTEGER; ok: BOOLEAN;
  BEGIN n := 0; ok := FALSE; f := File.Open(name);
    IF f < 0 THEN Out.String("ILYRIUM: cannot open "); Out.String(name); Out.Ln
    ELSE
      c := File.Read(f);
      WHILE (c >= 0) & (n < MAX) DO buf[n] := CHR(c); INC(n); c := File.Read(f) END;
      File.Close(f);
      IF c >= 0 THEN Out.String("ILYRIUM: the file is larger than 4 MB"); Out.Ln ELSE ok := TRUE END
    END;
    RETURN ok
  END Load;

  PROCEDURE Create(VAR name: ARRAY OF CHAR): INTEGER;
    VAR f: INTEGER;
  BEGIN f := File.Create(name);
    IF f < 0 THEN Out.String("ILYRIUM: cannot write "); Out.String(name); Out.Ln END;
    RETURN f
  END Create;

  PROCEDURE WriteHex(f, v: INTEGER);
    VAR d: ARRAY 17 OF CHAR;
  BEGIN d := "0123456789abcdef"; File.Write(f, ORD(d[v DIV 16])); File.Write(f, ORD(d[v MOD 16]))
  END WriteHex;

  PROCEDURE WriteText(f: INTEGER; s: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO File.Write(f, ORD(s[i])); INC(i) END
  END WriteText;

  (* ---------- the key file ---------- *)

  PROCEDURE ParseKey(): BOOLEAN;   (* the text in buf[0..n) -> key *)
    VAR i, c, k, v, t: INTEGER; ok: BOOLEAN;

    PROCEDURE Find(w: ARRAY OF CHAR): INTEGER;   (* the position after "w", -1 *)
      VAR p, j, r: INTEGER;
    BEGIN p := 0; r := -1;
      WHILE (r < 0) & (p < n) DO
        j := 0; WHILE (w[j] # 0X) & (p + j < n) & (buf[p + j] = w[j]) DO INC(j) END;
        IF w[j] = 0X THEN r := p + j END;
        INC(p)
      END;
      RETURN r
    END Find;

  BEGIN ok := TRUE;
    i := Find("cubes:"); IF i < 0 THEN ok := FALSE; i := n END;
    key.axis[0] := "X"; key.steps[0] := 0;
    k := 1;
    WHILE (k <= 6) & (i < n) DO
      c := ORD(buf[i]);
      IF (c = ORD("X")) OR (c = ORD("Y")) OR (c = ORD("Z")) OR (c = ORD("x")) OR (c = ORD("y")) OR (c = ORD("z")) THEN
        IF c >= ORD("x") THEN c := c - 32 END;
        key.axis[k] := CHR(c); INC(i);
        IF (i < n) & (buf[i] >= "0") & (buf[i] <= "6") THEN key.steps[k] := ORD(buf[i]) - ORD("0"); INC(k) ELSE ok := FALSE END
      END;
      INC(i)
    END;
    IF k <= 6 THEN ok := FALSE END;
    i := Find("path:"); IF i < 0 THEN ok := FALSE; i := n END;
    key.n := 0; t := 0;
    WHILE (i < n) & (buf[i] # 0AX) & (key.n < 13) DO
      IF (buf[i] >= "0") & (buf[i] <= "6") THEN
        v := ORD(buf[i]) - ORD("0");
        IF t = 0 THEN key.px[key.n] := v ELSIF t = 1 THEN key.py[key.n] := v ELSE key.pz[key.n] := v; INC(key.n) END;
        t := (t + 1) MOD 3
      END;
      INC(i)
    END;
    RETURN ok & (t = 0) & (key.n >= 5)
  END ParseKey;

  PROCEDURE LoadKey(VAR name: ARRAY OF CHAR): BOOLEAN;
    VAR ok: BOOLEAN;
  BEGIN ok := Load(name);
    IF ok & ~ParseKey() THEN Out.String("ILYRIUM: "); Out.String(name); Out.String(" is not a good key file"); Out.Ln; ok := FALSE END;
    RETURN ok
  END LoadKey;

  PROCEDURE ShowKey;
    VAR i, e: INTEGER; l: REAL;
  BEGIN
    Out.String("cubes: Nephilim (static)");
    FOR i := 1 TO 6 DO Out.Char(" "); Out.Char(key.axis[i]); Out.Int(key.steps[i], 0) END; Out.Ln;
    Out.String("path: ");
    FOR i := 0 TO key.n - 1 DO
      Out.Int(key.px[i], 0); Out.Char(","); Out.Int(key.py[i], 0); Out.Char(","); Out.Int(key.pz[i], 0); Out.Char(" ")
    END; Out.Ln;
    l := 7.9333 + FLT(key.n) * 2.5353;   (* log10(3^6 * 7^6) + n * log10(343) *)
    e := FLOOR(l);
    Out.String("key space: 3^6 x 7^6 x 343^"); Out.Int(key.n, 0); Out.String(" = about 10^"); Out.Int(e, 0); Out.Ln
  END ShowKey;

  PROCEDURE NewKey(VAR name: ARRAY OF CHAR; nodes: INTEGER);   (* every node of the trajectory chosen at random: the whole 343^n *)
    VAR r: ARRAY 48 OF CHAR; i, f, v: INTEGER;
  BEGIN
    IF nodes < 5 THEN nodes := 5 ELSIF nodes > 13 THEN nodes := 13 END;
    Arg.Random(r, 12 + 2 * nodes);
    key.axis[0] := "X"; key.steps[0] := 0;
    FOR i := 1 TO 6 DO
      key.axis[i] := CHR(ORD("X") + ORD(r[2 * i - 2]) MOD 3);
      key.steps[i] := ORD(r[2 * i - 1]) MOD 7
    END;
    key.n := nodes;
    FOR i := 0 TO nodes - 1 DO
      v := (ORD(r[12 + 2 * i]) * 256 + ORD(r[13 + 2 * i])) MOD 343;
      key.px[i] := v DIV 49; key.py[i] := v DIV 7 MOD 7; key.pz[i] := v MOD 7
    END;
    f := Create(name);
    IF f >= 0 THEN
      WriteText(f, "ILYRIUM v1 key - keep it secret (whoever has this file can read the messages)"); File.Write(f, 10);
      WriteText(f, "cubes:");
      FOR i := 1 TO 6 DO File.Write(f, 32); File.Write(f, ORD(key.axis[i])); File.Write(f, ORD("0") + key.steps[i]) END;
      File.Write(f, 10);
      WriteText(f, "path:");
      FOR i := 0 TO key.n - 1 DO
        File.Write(f, 32); File.Write(f, ORD("0") + key.px[i]); File.Write(f, ORD(","));
        File.Write(f, ORD("0") + key.py[i]); File.Write(f, ORD(",")); File.Write(f, ORD("0") + key.pz[i])
      END;
      File.Write(f, 10); File.Close(f);
      Out.String("ILYRIUM: new key in "); Out.String(name); Out.Ln; ShowKey
    END
  END NewKey;

  (* ---------- encrypting and decrypting ---------- *)

  PROCEDURE Fresh;   (* a new IV and salt *)
    VAR r: ARRAY 24 OF CHAR; i: INTEGER;
  BEGIN Arg.Random(r, 24);
    FOR i := 0 TO 15 DO iv[i] := r[i] END;
    FOR i := 0 TO 7 DO salt[i] := r[16 + i] END
  END Fresh;

  PROCEDURE Unhex(): BOOLEAN;   (* the hex text in buf -> iv, salt and the ciphertext in buf[0..n) *)
    VAR i, m, h, v, b: INTEGER;
  BEGIN m := 0; h := -1;
    FOR i := 0 TO n - 1 DO
      v := HexVal(buf[i]);
      IF v >= 0 THEN
        IF h < 0 THEN h := v
        ELSE b := h * 16 + v; h := -1;
          IF m < 16 THEN iv[m] := CHR(b) ELSIF m < 24 THEN salt[m - 16] := CHR(b) ELSE buf[m - 24] := CHR(b) END;
          INC(m)
        END
      END
    END;
    IF (m < 24) OR (h >= 0) THEN Out.String("ILYRIUM: not an ILYRIUM message (IV 32 + salt 16 hex digits, then the ciphertext)"); Out.Ln; n := -1
    ELSE n := m - 24
    END;
    RETURN n >= 0
  END Unhex;

  PROCEDURE EncFile;
    VAR f, i: INTEGER;
  BEGIN
    IF LoadKey(a1) & Load(a2) THEN
      Fresh; Ilyrium1.Encrypt(key, iv, salt, buf, n);
      f := Create(a3);
      IF f >= 0 THEN
        FOR i := 0 TO 15 DO WriteHex(f, ORD(iv[i])) END;
        FOR i := 0 TO 7 DO WriteHex(f, ORD(salt[i])) END;
        FOR i := 0 TO n - 1 DO WriteHex(f, ORD(buf[i])); IF i MOD 32 = 31 THEN File.Write(f, 10) END END;
        File.Write(f, 10); File.Close(f);
        Out.String("ILYRIUM: "); Out.Int(n, 0); Out.String(" bytes encrypted into "); Out.String(a3); Out.Ln
      END
    END
  END EncFile;

  PROCEDURE DecFile;
    VAR f, i: INTEGER;
  BEGIN
    IF LoadKey(a1) & Load(a2) & Unhex() THEN
      Ilyrium1.Decrypt(key, iv, salt, buf, n);
      f := Create(a3);
      IF f >= 0 THEN
        FOR i := 0 TO n - 1 DO File.Write(f, ORD(buf[i])) END;
        File.Close(f);
        Out.String("ILYRIUM: "); Out.Int(n, 0); Out.String(" bytes decrypted into "); Out.String(a3); Out.Ln;
        Out.String("  (there is no integrity check in v1: with a wrong key the bytes come out wrong, without an error)"); Out.Ln
      END
    END
  END DecFile;

  PROCEDURE EncText;   (* the words from argument 3 on *)
    VAR w: ARRAY 256 OF CHAR; k, j, i: INTEGER;
  BEGIN
    IF LoadKey(a1) THEN
      n := 0;
      FOR k := 3 TO Arg.N() - 1 DO
        Arg.Ia(k, w);
        IF k > 3 THEN buf[n] := " "; INC(n) END;
        j := 0; WHILE w[j] # 0X DO buf[n] := w[j]; INC(n); INC(j) END
      END;
      Fresh; Ilyrium1.Encrypt(key, iv, salt, buf, n);
      FOR i := 0 TO 15 DO Hex(ORD(iv[i])) END;
      FOR i := 0 TO 7 DO Hex(ORD(salt[i])) END;
      FOR i := 0 TO n - 1 DO Hex(ORD(buf[i])) END;
      Out.Ln
    END
  END EncText;

  PROCEDURE DecText;
    VAR i, j: INTEGER;
  BEGIN
    IF LoadKey(a1) THEN
      n := 0; j := 0; WHILE a2[j] # 0X DO buf[n] := a2[j]; INC(n); INC(j) END;
      IF Unhex() THEN
        Ilyrium1.Decrypt(key, iv, salt, buf, n);
        FOR i := 0 TO n - 1 DO Out.Char(buf[i]) END; Out.Ln
      END
    END
  END DecText;

  (* ---------- the test vectors (made by ilyrium_v1.html, with node) ---------- *)

  PROCEDURE Test;
    VAR sb: ARRAY 24 OF CHAR; want, got: ARRAY 256 OF CHAR; text: ARRAY 64 OF CHAR;
      i, m, h, ok, seed: INTEGER; d: ARRAY 17 OF CHAR;
  BEGIN ok := 0; d := "0123456789abcdef";
    key.axis[0] := "X"; key.steps[0] := 0;
    key.axis[1] := "Y"; key.steps[1] := 1; key.axis[2] := "Z"; key.steps[2] := 2; key.axis[3] := "X"; key.steps[3] := 3;
    key.axis[4] := "Y"; key.steps[4] := 4; key.axis[5] := "Z"; key.steps[5] := 5; key.axis[6] := "X"; key.steps[6] := 6;
    FOR i := 0 TO 15 DO iv[i] := CHR((i * 37 + 11) MOD 256) END;
    FOR i := 0 TO 7 DO salt[i] := CHR((i * 91 + 5) MOD 256) END;
    FOR i := 0 TO 23 DO sb[i] := CHR((i * 53 + 7) MOD 256) END;
    Ilyrium1.Trajectory(key, 7, sb);
    (* 1. the trajectory: [[0,4,1],[3,6,4],[6,2,2],[3,2,3],[1,3,2],[1,1,2],[4,0,1]] *)
    m := key.px[0] * 100 + key.py[0] * 10 + key.pz[0] + key.px[6] * 100000 + key.py[6] * 10000 + key.pz[6] * 1000;
    Out.String("trajectory   "); IF (m = 401041) & (key.px[3] = 3) & (key.py[3] = 2) & (key.pz[3] = 3) THEN Out.String("ok"); INC(ok) ELSE Out.String("WRONG") END; Out.Ln;
    (* 2. the key seed: 3930650850 *)
    seed := Ilyrium1.KeySeed(key, salt);
    Out.String("key seed     "); IF seed = -364316446 THEN Out.String("ok"); INC(ok) ELSE Out.String("WRONG "); Out.Int(seed, 0) END; Out.Ln;
    (* 3. a short text *)
    text := "E pur si torque. Toor7-77 + ILYRIUM in Oberon!";
    n := 0; WHILE text[n] # 0X DO buf[n] := text[n]; INC(n) END;
    Ilyrium1.Encrypt(key, iv, salt, buf, n);
    want := "0b30557a9fc4e90e33587da2c7ec11360560bb1671cc278233c85d29ddcabaf1a39a56bd67debf89e89057d5e80867f4e35e36a9eb3c976ee688a35d5ffb7a70a6cf1332b091";
    m := 0;
    FOR i := 0 TO 15 DO got[m] := d[ORD(iv[i]) DIV 16]; got[m + 1] := d[ORD(iv[i]) MOD 16]; INC(m, 2) END;
    FOR i := 0 TO 7 DO got[m] := d[ORD(salt[i]) DIV 16]; got[m + 1] := d[ORD(salt[i]) MOD 16]; INC(m, 2) END;
    FOR i := 0 TO n - 1 DO got[m] := d[ORD(buf[i]) DIV 16]; got[m + 1] := d[ORD(buf[i]) MOD 16]; INC(m, 2) END;
    got[m] := 0X;
    Out.String("short text   "); IF Same(got, want) THEN Out.String("ok"); INC(ok) ELSE Out.String("WRONG"); Out.Ln; Out.String(got) END; Out.Ln;
    Ilyrium1.Decrypt(key, iv, salt, buf, n);
    Out.String("back again   "); buf[n] := 0X; m := 0;
    WHILE (m < n) & (buf[m] = text[m]) DO INC(m) END;
    IF m = n THEN Out.String("ok"); INC(ok) ELSE Out.String("WRONG") END; Out.Ln;
    (* 4. 3000 bytes (i * 7): FNV-1a of the ciphertext = 1682067998 *)
    n := 3000; FOR i := 0 TO n - 1 DO buf[i] := CHR(i * 7 MOD 256) END;
    Ilyrium1.Encrypt(key, iv, salt, buf, n);
    h := -2128831035; FOR i := 0 TO n - 1 DO h := Ilyrium1.Xor(h, ORD(buf[i])) * 16777619 END;
    Out.String("3000 bytes   "); IF h = 1682067998 THEN Out.String("ok"); INC(ok) ELSE Out.String("WRONG "); Out.Int(h, 0) END; Out.Ln;
    Out.Int(ok, 0); Out.String(" of 5 the same as ilyrium_v1.html"); Out.Ln
  END Test;

  PROCEDURE Number(VAR s: ARRAY OF CHAR): INTEGER;
    VAR i, v: INTEGER;
  BEGIN v := 0; i := 0; WHILE (s[i] >= "0") & (s[i] <= "9") DO v := v * 10 + ORD(s[i]) - ORD("0"); INC(i) END; RETURN v
  END Number;

BEGIN
  cmd[0] := 0X; a1[0] := 0X; a2[0] := 0X; a3[0] := 0X;
  IF Arg.N() > 1 THEN Arg.Ia(1, cmd) END;
  IF Arg.N() > 2 THEN Arg.Ia(2, a1) END;
  IF Arg.N() > 3 THEN Arg.Ia(3, a2) END;
  IF Arg.N() > 4 THEN Arg.Ia(4, a3) END;
  IF Same(cmd, "test") THEN Test
  ELSIF Same(cmd, "key") & (a1[0] # 0X) THEN
    IF a2[0] # 0X THEN NewKey(a1, Number(a2)) ELSE NewKey(a1, 7) END
  ELSIF Same(cmd, "enc") & (a3[0] # 0X) THEN EncFile
  ELSIF Same(cmd, "dec") & (a3[0] # 0X) THEN DecFile
  ELSIF Same(cmd, "text") & (a2[0] # 0X) THEN EncText
  ELSIF Same(cmd, "hex") & (a2[0] # 0X) THEN DecText
  ELSIF Same(cmd, "show") & (a1[0] # 0X) THEN IF LoadKey(a1) THEN ShowKey END
  ELSE Help
  END
END Ilyrium.
