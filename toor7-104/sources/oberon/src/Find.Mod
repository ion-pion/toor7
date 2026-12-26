MODULE Find;  (* FIND (23 Dec 2026, Toor7-94): a word in all the texts of the stick. Every place found is a line that is itself a command: a click opens
     the text there. A word in small letters finds the capitals too; with a capital in it, only itself.
     Pion & Claude, 23.12.2026 *)

  IMPORT File, Kern, Texts, Viewers, Oberon, TextFrames, System;

  CONST MOST = 500; LINE = 400;

  VAR W: Texts.Writer;

  PROCEDURE Str(s: ARRAY OF CHAR); BEGIN Texts.WriteString(W, s) END Str;
  PROCEDURE Low(c: CHAR): CHAR; BEGIN IF (c >= "A") & (c <= "Z") THEN c := CHR(ORD(c) + 32) END; RETURN c END Low;

  PROCEDURE In(name, w: ARRAY OF CHAR; n: INTEGER; any: BOOLEAN; VAR found: INTEGER): BOOLEAN;   (* the places of w[0..n) in a file; FALSE = it is not a text *)
    VAR h, c, line, col, k, i, m: INTEGER; s: ARRAY LINE OF CHAR; text, first: BOOLEAN;
  BEGIN h := File.Open(name); text := TRUE; first := TRUE; line := 1; k := 0;
    IF h >= 0 THEN
      REPEAT c := File.Read(h);
        IF c = 0 THEN text := FALSE
        ELSIF (c = 10) OR (c < 0) OR (k = LINE - 1) THEN
          i := 0; col := -1;
          WHILE (col < 0) & (i + n <= k) DO m := 0; WHILE (m < n) & ((s[i + m] = w[m]) OR any & (Low(s[i + m]) = w[m])) DO INC(m) END; IF m = n THEN col := 0; FOR m := 0 TO i DO IF ORD(s[m]) DIV 64 # 2 THEN INC(col) END END ELSE INC(i) END END;
          IF (col > 0) & (found < MOST) THEN INC(found);
            Str("Edit.Open "); Str(name); Str(" "); Texts.WriteInt(W, line, 0); Str(" "); Texts.WriteInt(W, col, 0); Str("   ");
            i := 0; WHILE (i < k) & (s[i] <= " ") DO INC(i) END; m := i; WHILE (i < k) & (i < m + 100) DO Texts.Write(W, s[i]); INC(i) END; WHILE (i < k) & (ORD(s[i]) DIV 64 = 2) DO Texts.Write(W, s[i]); INC(i) END; Texts.WriteLn(W)
          END;
          IF c = 10 THEN INC(line) END; IF (c # 10) & (c >= 0) THEN s[0] := CHR(c); k := 1 ELSE k := 0 END
        ELSIF c # 13 THEN s[k] := CHR(c); INC(k)
        END
      UNTIL (c < 0) OR ~text;
      File.Close(h)
    END
    RETURN text
  END In;

  PROCEDURE Ends(s, e: ARRAY OF CHAR): BOOLEAN;
    VAR i, k: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO INC(i) END; k := 0; WHILE (k < LEN(e)) & (e[k] # 0X) DO INC(k) END; WHILE (k > 0) & (i > 0) & (Low(s[i - 1]) = e[k - 1]) DO DEC(i); DEC(k) END; RETURN k = 0
  END Ends;

  PROCEDURE Text*;   (* Find.Text word     Find.Text "two words" *.Tool     without a pattern: *.Mod *.Tool *.Text *.txt *)
    VAR s, w, p, nm: ARRAY 256 OF CHAR; i, k, n, e, files, found: INTEGER; any, take: BOOLEAN; F: TextFrames.Frame; T: Texts.Text; q: CHAR;
  BEGIN Oberon.Rest(s); i := 0; n := 0; any := TRUE; q := " "; IF s[0] = 22X THEN q := 22X; i := 1 END;
    WHILE (s[i] # 0X) & (s[i] # q) DO w[n] := s[i]; IF Low(s[i]) # s[i] THEN any := FALSE END; INC(i); INC(n) END; IF s[i] # 0X THEN INC(i) END; WHILE s[i] = " " DO INC(i) END;
    k := 0; WHILE s[i] > " " DO p[k] := s[i]; INC(i); INC(k) END; p[k] := 0X;
    IF (n = 1) & (w[0] = "^") & (Oberon.sel.text # NIL) & (Oberon.sel.beg < Oberon.sel.end) THEN n := 0; any := TRUE; i := Oberon.sel.beg; WHILE (i < Oberon.sel.end) & (n < 200) DO w[n] := Texts.At(Oberon.sel.text, i); IF Low(w[n]) # w[n] THEN any := FALSE END; INC(n); INC(i) END END;
    IF n = 0 THEN Str("Find.Text word, or word *.Mod"); Texts.WriteLn(W); Texts.Append(Oberon.Log, W)
    ELSE i := 0; files := 0; found := 0;
      REPEAT e := Kern.Entry("/PIXIPOGO", i, nm); INC(i);
        IF (e >= 0) & ~ODD(e) THEN
          IF p[0] # 0X THEN take := System.Match(nm, p, 0, 0) ELSE take := Ends(nm, ".mod") OR Ends(nm, ".tool") OR Ends(nm, ".text") OR Ends(nm, ".txt") END;
          k := 0; WHILE nm[k] # 0X DO IF (nm[k] = " ") THEN take := FALSE END; INC(k) END;
          IF take & (found < MOST) THEN IF In(nm, w, n, any, found) THEN INC(files) END END
        END
      UNTIL e < 0;
      Texts.WriteInt(W, found, 0); IF found = MOST THEN Str(" places and maybe more") ELSE Str(" places") END; Str(" in "); Texts.WriteInt(W, files, 0); Str(" files"); Texts.WriteLn(W);
      IF Oberon.FromPhone() THEN Texts.Append(Oberon.Log, W) ELSE T := Texts.New(); Texts.Append(T, W); System.ShowList(T, "Find.Tool") END
    END
  END Text;

BEGIN Texts.OpenWriter(W)
END Find.
