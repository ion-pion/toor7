MODULE Shelf;  (* SHELF (23 Dec 2026, Toor7-95): the files of some kinds, from a folder and from the folders in it, in the order of their names.
     Music and Pictures take their songs and pictures from here.   Pion & Claude, 23.12.2026 *)

  IMPORT Kern;

  CONST MOST* = 400; LEN0* = 160;

  TYPE Name* = ARRAY LEN0 OF CHAR; List* = RECORD n*: INTEGER; name*: ARRAY MOST OF Name END;

  PROCEDURE Low(c: CHAR): CHAR; BEGIN IF (c >= "A") & (c <= "Z") THEN c := CHR(ORD(c) + 32) END; RETURN c END Low;

  PROCEDURE Copy*(a: ARRAY OF CHAR; VAR b: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(a)) & (a[i] # 0X) & (i < LEN(b) - 1) DO b[i] := a[i]; INC(i) END; b[i] := 0X
  END Copy;

  PROCEDURE Add*(VAR a: ARRAY OF CHAR; b: ARRAY OF CHAR);
    VAR i, k: INTEGER;
  BEGIN i := 0; WHILE a[i] # 0X DO INC(i) END; k := 0; WHILE (k < LEN(b)) & (b[k] # 0X) & (i < LEN(a) - 1) DO a[i] := b[k]; INC(i); INC(k) END; a[i] := 0X
  END Add;

  PROCEDURE Is*(name, kinds: ARRAY OF CHAR): BOOLEAN;   (* does the name end with one of these? ".mp3 .wav" *)
    VAR n, i, k, m: INTEGER; ok: BOOLEAN;
  BEGIN ok := FALSE; n := 0; WHILE (n < LEN(name)) & (name[n] # 0X) DO INC(n) END; i := 0;
    WHILE ~ok & (i < LEN(kinds)) & (kinds[i] # 0X) DO
      k := i; WHILE (k < LEN(kinds)) & (kinds[k] > " ") DO INC(k) END; m := k - i;
      IF (m > 0) & (n > m) THEN m := 1; WHILE (i + m <= k) & (Low(name[n - m]) = kinds[k - m]) DO INC(m) END; ok := i + m > k END;
      i := k; WHILE (i < LEN(kinds)) & (kinds[i] = " ") DO INC(i) END
    END
    RETURN ok
  END Is;

  PROCEDURE Last*(path: ARRAY OF CHAR; VAR s: ARRAY OF CHAR);   (* the name without its folders *)
    VAR i, a, k: INTEGER;
  BEGIN i := 0; a := 0; WHILE (i < LEN(path)) & (path[i] # 0X) DO IF path[i] = "/" THEN a := i + 1 END; INC(i) END;
    k := 0; WHILE (a < i) & (k < LEN(s) - 1) DO s[k] := path[a]; INC(a); INC(k) END; s[k] := 0X
  END Last;

  PROCEDURE Fill*(VAR L: List; folder, kinds: ARRAY OF CHAR; deep: BOOLEAN);   (* more names into L *)
    VAR e, i: INTEGER; nm, p: Name;
  BEGIN i := 0;
    REPEAT e := Kern.Entry(folder, i, nm); INC(i);
      IF (e >= 0) & (nm[0] # ".") THEN Copy(folder, p); Add(p, "/"); Add(p, nm);
        IF ODD(e) THEN IF deep THEN Fill(L, p, kinds, FALSE) END
        ELSIF Is(nm, kinds) & (L.n < MOST) THEN L.name[L.n] := p; INC(L.n)
        END
      END
    UNTIL e < 0
  END Fill;

  PROCEDURE Before(a, b: ARRAY OF CHAR): BOOLEAN;
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (a[i] # 0X) & (Low(a[i]) = Low(b[i])) DO INC(i) END; RETURN Low(a[i]) < Low(b[i])
  END Before;

  PROCEDURE Sort*(VAR L: List);
    VAR i, j: INTEGER; p: Name;
  BEGIN
    FOR i := 1 TO L.n - 1 DO p := L.name[i]; j := i; WHILE (j > 0) & Before(p, L.name[j - 1]) DO L.name[j] := L.name[j - 1]; DEC(j) END; L.name[j] := p END
  END Sort;

  PROCEDURE Find*(VAR L: List; name: ARRAY OF CHAR): INTEGER;   (* its place, -1 = it is not there; also without its folder *)
    VAR i, r: INTEGER; s: Name;

    PROCEDURE Same(a, b: ARRAY OF CHAR): BOOLEAN; VAR i: INTEGER; BEGIN i := 0; WHILE (a[i] # 0X) & (Low(a[i]) = Low(b[i])) DO INC(i) END; RETURN Low(a[i]) = Low(b[i]) END Same;

  BEGIN r := -1; FOR i := L.n - 1 TO 0 BY -1 DO Last(L.name[i], s); IF Same(L.name[i], name) OR Same(s, name) THEN r := i END END; RETURN r
  END Find;

END Shelf.
