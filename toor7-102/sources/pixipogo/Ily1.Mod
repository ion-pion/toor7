MODULE Ily1;  (* ILY 1 (25 Dec 2026, Toor7-101): a file locked with ILYRIUM, and with ChaCha20-Poly1305 around it.
     Inside is Pion's cipher as it is (Ilyrium2: 7 cubes, a trajectory of 13 nodes, CBC). It is an experiment that nobody has tried to break in
     earnest, its key counts at most 2^58 (see Ilyrium2), and it does not notice a changed byte; so every piece goes, once more, through
     ChaCha20-Poly1305 (RFC 8439), the one that Tls8 uses: that one keeps the file closed and tells if a byte was changed or the password is wrong.
     The password becomes 96 bytes through PBKDF2-HMAC-SHA256, 2^18 rounds, with 16 bytes of salt: 32 for ChaCha20, 38 for the cubes and the nodes.
     NAME.ily:  "ILY2", the rounds (18 = 2^18), 0 0 0, salt 16, nonce 12, the IV 16 and the salt 8 of Ilyrium: 60 bytes;
       then pieces: 1 if it is the last one, the length n (3 bytes), n bytes, the tag (16). A piece has at most 65536 bytes; its nonce is the nonce
       with the number of the piece in its last 4 bytes (XOR); the head, the number and the length are signed with it.
       The first piece begins with the name (length, letters) and the size (4 bytes) of the file.
     Step does a little work in every frame.
     Pion & Claude, 25.12.2026 *)

  IMPORT Clock, Mesh8, Sum1, Cipher3, Ilyrium2;

  CONST CH = 65536; HD = 60; TURN = 1024; LOG = 18;
    Idle* = 0; Key0 = 1; Works = 2; Done* = 3; Failed* = 4;

  VAR
    state*, now*, all*: INTEGER; why*: ARRAY 80 OF CHAR; result*: ARRAY 170 OF CHAR; open*: BOOLEAN;
    fi, fo, block, rounds, count, at, prev, seed, n, done: INTEGER; last, first: BOOLEAN;   (* done: bytes of this piece that ILYRIUM has seen *)
    hd: ARRAY HD + 8 OF CHAR; mk: ARRAY 96 OF CHAR; key: ARRAY 32 OF CHAR; k: Ilyrium2.Key; iv: ARRAY 16 OF CHAR; is: ARRAY 8 OF CHAR;
    b: ARRAY CH + 400 OF CHAR; tmp, folder, name: ARRAY 170 OF CHAR; size, wrote: INTEGER;

  PROCEDURE Len(VAR s: ARRAY OF CHAR): INTEGER;
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO INC(i) END
    RETURN i
  END Len;

  PROCEDURE Copy(s: ARRAY OF CHAR; VAR d: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (i < LEN(d) - 1) & (s[i] # 0X) DO d[i] := s[i]; INC(i) END; d[i] := 0X
  END Copy;

  PROCEDURE Add(VAR d: ARRAY OF CHAR; s: ARRAY OF CHAR);
    VAR i, j: INTEGER;
  BEGIN j := Len(d); i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) & (j < LEN(d) - 1) DO d[j] := s[i]; INC(j); INC(i) END; d[j] := 0X
  END Add;

  PROCEDURE Shut(st: INTEGER; w: ARRAY OF CHAR);
  BEGIN
    IF fi >= 0 THEN Mesh8.CloseFile(fi); fi := -1 END;
    IF fo >= 0 THEN Mesh8.CloseFile(fo); fo := -1; IF st # Done THEN IF Mesh8.Delete(tmp) THEN END END END;
    state := st; Copy(w, why); FOR n := 0 TO 95 DO mk[n] := 0X END; FOR n := 0 TO 31 DO key[n] := 0X END
  END Shut;

  PROCEDURE Stop*; BEGIN IF (state = Key0) OR (state = Works) THEN Shut(Failed, "STOPPED") END END Stop;

  PROCEDURE Forget*; BEGIN IF (state # Key0) & (state # Works) THEN state := Idle END END Forget;

  PROCEDURE FreeName(VAR p: ARRAY OF CHAR);   (* a name nobody has: NAME-2.EXT ... *)
    VAR q, e: ARRAY 170 OF CHAR; i, j, m: INTEGER; d: ARRAY 5 OF CHAR;
  BEGIN
    IF Mesh8.Info(p) >= 0 THEN
      i := Len(p); WHILE (i > 0) & (p[i] # ".") & (p[i] # "/") DO DEC(i) END; e[0] := 0X; IF p[i] = "." THEN j := 0; REPEAT e[j] := p[i + j]; INC(j) UNTIL e[j - 1] = 0X; p[i] := 0X END;
      m := 2; REPEAT Copy(p, q); d[0] := "-"; IF m > 9 THEN d[1] := CHR(48 + m DIV 10 MOD 10); d[2] := CHR(48 + m MOD 10); d[3] := 0X ELSE d[1] := CHR(48 + m); d[2] := 0X END; Add(q, d); Add(q, e); INC(m) UNTIL (Mesh8.Info(q) < 0) OR (m > 99);
      Copy(q, p)
    END
  END FreeName;

  PROCEDURE Begin(pw: ARRAY OF CHAR);   (* the head is in hd: the password begins to become the key *)
    VAR s: ARRAY 16 OF CHAR; i: INTEGER;
  BEGIN
    FOR i := 0 TO 15 DO s[i] := hd[8 + i]; iv[i] := hd[36 + i] END; FOR i := 0 TO 7 DO is[i] := hd[52 + i] END;
    i := 0; WHILE (i < LEN(pw)) & (pw[i] # 0X) DO INC(i) END; Sum1.Key(pw, i); block := 1; Sum1.First(s, 16, 1); rounds := 1; state := Key0
  END Begin;

  PROCEDURE MakeKey;   (* mk -> the keys of both *)
    VAR i, v: INTEGER;
  BEGIN
    FOR i := 0 TO 31 DO key[i] := mk[i] END; k.axis[0] := "X"; k.steps[0] := 0; k.n := 13;
    FOR i := 1 TO 6 DO k.axis[i] := CHR(ORD("X") + ORD(mk[30 + 2 * i]) MOD 256 MOD 3); k.steps[i] := ORD(mk[31 + 2 * i]) MOD 256 MOD 7 END;
    FOR i := 0 TO 12 DO v := (ORD(mk[44 + 2 * i]) MOD 256 * 256 + ORD(mk[45 + 2 * i]) MOD 256) MOD 343; k.px[i] := v DIV 49; k.py[i] := v DIV 7 MOD 7; k.pz[i] := v MOD 7 END;
    seed := Ilyrium2.KeySeed(k, is); prev := ORD(iv[0]) MOD 256; at := 0; count := 0; state := Works; n := -1; first := TRUE
  END MakeKey;

  PROCEDURE Lock*(path, to, pw: ARRAY OF CHAR);   (* the file path -> the locked file to *)
    VAR r: ARRAY 64 OF CHAR; i, j: INTEGER;
  BEGIN
    Stop; open := FALSE; now := 0; why[0] := 0X; Copy(to, result); FreeName(result); Copy(result, tmp); Add(tmp, ".part"); fo := -1; wrote := 0;
    fi := Mesh8.OpenBig(path); IF fi >= 0 THEN all := Mesh8.Size(fi) ELSE all := -1 END;
    j := 0; i := 0; WHILE (i < LEN(path)) & (path[i] # 0X) DO IF path[i] = "/" THEN j := i + 1 END; INC(i) END; i := 0; WHILE (j < LEN(path)) & (path[j] # 0X) & (i < 160) DO name[i] := path[j]; INC(i); INC(j) END; name[i] := 0X;
    IF all < 0 THEN Shut(Failed, "THE FILE CANNOT BE READ")
    ELSE
      Mesh8.Dice(r); FOR i := 0 TO HD - 1 DO hd[i] := 0X END; hd[0] := "I"; hd[1] := "L"; hd[2] := "Y"; hd[3] := "2"; hd[4] := CHR(LOG); FOR i := 0 TO 51 DO hd[8 + i] := r[i] END;
      fo := Mesh8.Create(tmp); IF fo < 0 THEN Shut(Failed, "THE STICK CANNOT BE WRITTEN") ELSIF Mesh8.Store(fo, hd, 0, HD) # HD THEN Shut(Failed, "THE STICK IS FULL") ELSE Begin(pw) END
    END
  END Lock;

  PROCEDURE Unlock*(path, dir, pw: ARRAY OF CHAR);   (* the locked file path -> its own name, in the folder dir *)
    VAR i: INTEGER;
  BEGIN
    Stop; open := TRUE; now := 0; why[0] := 0X; result[0] := 0X; Copy(dir, folder); Copy(dir, tmp); Add(tmp, "/open.part"); fo := -1; wrote := 0; size := -1;
    fi := Mesh8.OpenBig(path); all := 0; IF fi >= 0 THEN all := Mesh8.Size(fi); i := Mesh8.Fetch(fi, hd, 0, HD) ELSE i := 0 END;
    IF fi < 0 THEN Shut(Failed, "THE FILE CANNOT BE READ")
    ELSIF (i # HD) OR (hd[0] # "I") OR (hd[1] # "L") OR (hd[2] # "Y") OR (hd[3] # "2") THEN Shut(Failed, "THIS IS NOT A FILE LOCKED BY VIOLA")
    ELSIF (hd[4] < 10X) OR (hd[4] > 18X) THEN Shut(Failed, "IT WAS LOCKED BY A NEWER VIOLA")
    ELSE now := HD; fo := Mesh8.Create(tmp); IF fo < 0 THEN Shut(Failed, "THE STICK CANNOT BE WRITTEN") ELSE Begin(pw) END
    END
  END Unlock;

  PROCEDURE Nonce(VAR a: ARRAY OF CHAR; VAR x: ARRAY OF CHAR);   (* the nonce of this piece; what is signed with it: the head, its number, its length *)
    VAR i, c: INTEGER;
  BEGIN
    FOR i := 0 TO 11 DO a[i] := hd[24 + i] END; c := count; FOR i := 11 TO 8 BY -1 DO a[i] := CHR(Sum1.X8(ORD(a[i]) MOD 256, c MOD 256)); c := c DIV 256 END;
    FOR i := 0 TO HD - 1 DO x[i] := hd[i] END; c := count; FOR i := 3 TO 0 BY -1 DO x[HD + i] := CHR(c MOD 256); c := c DIV 256 END;
    IF last THEN x[HD + 4] := 1X ELSE x[HD + 4] := 0X END; x[HD + 5] := CHR(n DIV 65536); x[HD + 6] := CHR(n DIV 256 MOD 256); x[HD + 7] := CHR(n MOD 256)
  END Nonce;

  PROCEDURE NextIn;   (* the next piece of the open file into b[4 ..] *)
    VAR i, g: INTEGER;
  BEGIN
    n := 0;
    IF first THEN i := Len(name); b[4] := CHR(i); FOR g := 0 TO i - 1 DO b[5 + g] := name[g] END; n := i + 5; b[n] := CHR(all DIV 16777216 MOD 256); b[n + 1] := CHR(all DIV 65536 MOD 256); b[n + 2] := CHR(all DIV 256 MOD 256); b[n + 3] := CHR(all MOD 256) END;
    g := Mesh8.Fetch(fi, b, 4 + n, CH - n); IF g < 0 THEN g := 0 END; now := now + g; n := n + g; first := FALSE; last := now >= all; done := 0;
    IF (g = 0) & ~last THEN Shut(Failed, "THE FILE BECAME SHORTER MEANWHILE") END
  END NextIn;

  PROCEDURE PutOut;   (* a piece is closed: it goes to the stick *)
    VAR a: ARRAY 12 OF CHAR; x: ARRAY HD + 8 OF CHAR; i: INTEGER;
  BEGIN
    Nonce(a, x); FOR i := 0 TO 3 DO b[i] := x[HD + 4 + i] END; Cipher3.Seal(key, a, x, 0, HD + 8, b, 4, n); i := n + 20;
    IF Mesh8.Store(fo, b, 0, i) # i THEN Shut(Failed, "THE STICK IS FULL")
    ELSE wrote := wrote + i; INC(count); n := -1;
      IF last THEN Mesh8.CloseFile(fo); fo := -1; IF Mesh8.Bytes(tmp) # wrote + HD THEN Shut(Failed, "THE STICK IS FULL") ELSIF Mesh8.Rename(tmp, result) THEN Shut(Done, "") ELSE Shut(Failed, "IT COULD NOT BE GIVEN ITS NAME") END END
    END
  END PutOut;

  PROCEDURE PieceIn;   (* the next piece of the locked file: read, proved and freed of ChaCha20 *)
    VAR a: ARRAY 12 OF CHAR; x: ARRAY HD + 8 OF CHAR; g: INTEGER;
  BEGIN
    g := Mesh8.Fetch(fi, b, 0, 4); n := 0; IF g = 4 THEN n := ORD(b[1]) MOD 256 * 65536 + ORD(b[2]) MOD 256 * 256 + ORD(b[3]) MOD 256 END; last := b[0] = 1X; done := 0;
    IF (g # 4) OR (n > CH) THEN Shut(Failed, "THE FILE IS CUT OR BROKEN")
    ELSIF Mesh8.Fetch(fi, b, 4, n + 16) # n + 16 THEN Shut(Failed, "THE FILE IS CUT OR BROKEN")
    ELSE
      Nonce(a, x); now := now + n + 20;
      IF ~Cipher3.Open(key, a, x, 0, HD + 8, b, 4, n) THEN IF count = 0 THEN Shut(Failed, "THE PASSWORD IS NOT RIGHT, OR THE FILE WAS CHANGED") ELSE Shut(Failed, "THE FILE WAS CHANGED OR IS BROKEN") END END
    END
  END PieceIn;

  PROCEDURE PutIn;   (* a piece is open: it goes to the stick *)
    VAR i, g, l, from: INTEGER; c: CHAR;
  BEGIN
    from := 4;
    IF first THEN
      first := FALSE; l := ORD(b[4]) MOD 256; IF (n < l + 5) OR (l = 0) OR (l > 160) THEN l := 0; Shut(Failed, "THE FILE IS BROKEN INSIDE") END;
      IF l > 0 THEN
        FOR i := 0 TO l - 1 DO c := b[5 + i]; IF (c < " ") OR (c = "/") OR (c = 5CX) OR (c = ":") OR (c = "*") OR (c = "?") OR (c = 22X) OR (c = "<") OR (c = ">") OR (c = "|") THEN c := "_" END; name[i] := c END; name[l] := 0X; IF name[0] = "." THEN name[0] := "_" END;
        from := 9 + l; size := ((ORD(b[5 + l]) MOD 128 * 256 + ORD(b[6 + l]) MOD 256) * 256 + ORD(b[7 + l]) MOD 256) * 256 + ORD(b[8 + l]) MOD 256
      END
    END;
    IF state = Works THEN
      i := n + 4 - from;
      g := 0; IF i > 0 THEN g := Mesh8.Store(fo, b, from, i) END;   (* an empty file has nothing to store *)
      IF g # i THEN Shut(Failed, "THE STICK IS FULL")
      ELSE wrote := wrote + i; INC(count); n := -1;
        IF last THEN
          Mesh8.CloseFile(fo); fo := -1; Copy(folder, result); Add(result, "/"); Add(result, name); FreeName(result);
          IF wrote # size THEN Shut(Failed, "THE FILE IS BROKEN INSIDE") ELSIF Mesh8.Bytes(tmp) # wrote THEN Shut(Failed, "THE STICK IS FULL") ELSIF Mesh8.Rename(tmp, result) THEN Shut(Done, "") ELSE Shut(Failed, "IT COULD NOT BE GIVEN ITS NAME") END
        END
      END
    END
  END PutIn;

  PROCEDURE Step*(ms: INTEGER);   (* in every frame *)
    VAR t0, i, most: INTEGER; s: ARRAY 16 OF CHAR;
  BEGIN
    t0 := Clock.Ms();
    IF state = Key0 THEN
      most := LSL(1, ORD(hd[4]));
      REPEAT
        i := most - rounds; IF i > 4096 THEN i := 4096 END; Sum1.Rounds(i); rounds := rounds + i;
        IF rounds >= most THEN
          Sum1.Made(mk, (block - 1) * 32); INC(block);
          IF block <= 3 THEN FOR i := 0 TO 15 DO s[i] := hd[8 + i] END; Sum1.First(s, 16, block); rounds := 1 ELSE MakeKey END
        END
      UNTIL (state # Key0) OR (Clock.Ms() - t0 >= ms)
    ELSIF state = Works THEN
      REPEAT
        IF n < 0 THEN IF open THEN PieceIn ELSE NextIn END
        ELSIF done < n THEN i := n - done; IF i > TURN THEN i := TURN END; Ilyrium2.Step(k, iv, seed, b, 4 + done, i, at, prev, open); at := at + i; done := done + i
        ELSIF open THEN PutIn ELSE PutOut
        END
      UNTIL (state # Works) OR (Clock.Ms() - t0 >= ms)
    END
  END Step;

  PROCEDURE Percent*(): INTEGER;
    VAR r, g: INTEGER;
  BEGIN r := 0; g := now; IF n > 0 THEN g := g - n + done END; IF (state = Works) & (all > 0) THEN r := FLOOR(FLT(g) * 100.0 / FLT(all)); IF r > 100 THEN r := 100 ELSIF r < 0 THEN r := 0 END ELSIF state = Done THEN r := 100 END
    RETURN r
  END Percent;

  PROCEDURE Busy*(): BOOLEAN; BEGIN RETURN (state = Key0) OR (state = Works) END Busy;
  PROCEDURE Making*(): BOOLEAN; BEGIN RETURN state = Key0 END Making;   (* the password is becoming a key *)

BEGIN state := Idle; fi := -1; fo := -1; n := -1; now := 0; all := 0; why[0] := 0X; result[0] := 0X
END Ily1.
