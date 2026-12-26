# Arch1.Mod -> 101/Arch2.Mod (once; from then on Arch2.Mod is the source)
import re
s=open('/home/claude/k100/pixipogo/Arch1.Mod').read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(a[:80],s.count(a)); s=s.replace(a,b)
s=s.replace('END Arch1.','END Arch2.')
i=s.index('MODULE Arch1;'); j=s.index('  IMPORT File, Space1;')
s='''MODULE Arch2;  (* ARCH 2 (25 Dec 2026, Toor7-101): the same engine, now also for PORTIA (Portia1), who works on any file of the stick.
     Pion: "I have not seen Ilyrium and Z7 Arch at the fairies". Long work goes on as a second line (Mesh8.Side): Breath lets the screen and the
     sound go on after every few milliseconds, Percent tells how far it is, Stop leaves everything as it was before. PackTo, Look, TakeOut, Search,
     Prove and Join begin one; Work, in every frame, takes it further; busy, well and the lines (Lines, Line) tell the rest.
     The paths may have 159 letters; what is written is looked at again after it was closed (a full stick lost bytes in silence).
   ARCH 1 (19 Nov 2026): Z7 Arch inside Cubicum N. Pion: "put Z7 Arch in Cubicum N".
     The same engine and the same .z7c cubes as Z7 Arch 8 (context mixing, 64 KB cells, the Egg twice, the Ash,
     the cube map with Cubicum FS addresses, search through fingerprints, images/sound/video seen by their shape
     with Spatiu), working on the files of Cubicum N, from its shell:
       ARCH PACK NOTES [FILES...|ALL|.EXT]   ARCH LIST NOTES   ARCH GET NOTES FILE   ARCH ALL NOTES
       ARCH FIND NOTES WORD...   ARCH CHECK NOTES   ARCH ADD NOTES FILES...
     (NOTES means NOTES.Z7C). The shell gives the list of its files (Known) and shows the lines (Lines, Line).
     A cube made here opens in Z7 Arch 8 and the other way round.
     Pion & Claude, 19.11.2026 *)

'''+s[j:]
r('  IMPORT File, Space1;','  IMPORT File, Clock, Mesh8, Space1;')
r('    NF = 128; NH = 40;','    NF* = 128; NH = 40; NO0 = 12;')
r('    WHITE = 0; GREEN = 1; RED = 2; GOLD = 3;','    WHITE* = 0; GREEN* = 1; RED* = 2; GOLD* = 3;')
r('fNm: ARRAY NF, 64 OF CHAR; fStart, fLen, fS1, fS2: ARRAY NF OF INTEGER; fBurnt, fOut: ARRAY NF OF BOOLEAN; nfa: INTEGER;','fNm*: ARRAY NF, 64 OF CHAR; fStart, fLen*, fS1, fS2: ARRAY NF OF INTEGER; fBurnt*, fOut: ARRAY NF OF BOOLEAN; nfa*: INTEGER;')
r('cLinked: ARRAY NC OF BOOLEAN; nca, ver, skipped: INTEGER;','cLinked: ARRAY NC OF BOOLEAN; nca*, ver, skipped: INTEGER;')
r('fKind, fOff, fStr','fKind*, fOff, fStr')
r('names: ARRAY NF, 64 OF CHAR; sizes: ARRAY NF OF INTEGER; nf: INTEGER;','names: ARRAY NF, 160 OF CHAR; sizes: ARRAY NF OF INTEGER; nf*: INTEGER;')
r('hitF: ARRAY NH OF INTEGER; hitS: ARRAY NH, 40 OF CHAR; nh: INTEGER;','hitF*: ARRAY NH OF INTEGER; hitS*: ARRAY NH, 40 OF CHAR; nh*: INTEGER;')
r('    cube: ARRAY 64 OF CHAR;   (* the cube being worked on *)','    cube: ARRAY 160 OF CHAR;   (* the cube being worked on *)')
r('    addrs: BOOLEAN;\n','''    addrs: BOOLEAN;
    (* Toor7-101 *)
    hs: ARRAY NO0 OF INTEGER;   (* the files that are open now, for Stop *)
    busy*, well*, shell: BOOLEAN; tTurn, turn, now, all, half: INTEGER;   (* bytes gone through, of how many; half: a cube is opened (its Egg) *)
    dir, made*: ARRAY 160 OF CHAR; one, got*: INTEGER;   (* where the files go; the file (or folder) that came out; which file (-1: all) *)
    saved: BOOLEAN;   (* the bytes that were written are really there *)
    stack: ARRAY 262144 OF CHAR;
''')
# ---- the open files, kept in hs
i=s.index('  PROCEDURE BaseName(')
s=s[:i]+'''  (* ---------- Toor7-101: the files that are open, the rest between two pieces of work ---------- *)

  PROCEDURE Op(n: ARRAY OF CHAR): INTEGER;
    VAR h, k: INTEGER;
  BEGIN h := File.Open(n); IF h >= 0 THEN k := 0; WHILE (k < NO0 - 1) & (hs[k] >= 0) DO INC(k) END; hs[k] := h END
    RETURN h
  END Op;

  PROCEDURE Cr(n: ARRAY OF CHAR): INTEGER;
    VAR h, k: INTEGER;
  BEGIN h := File.Create(n); IF h >= 0 THEN k := 0; WHILE (k < NO0 - 1) & (hs[k] >= 0) DO INC(k) END; hs[k] := h END
    RETURN h
  END Cr;

  PROCEDURE Cl(h: INTEGER);
    VAR k: INTEGER;
  BEGIN IF h >= 0 THEN File.Close(h); FOR k := 0 TO NO0 - 1 DO IF hs[k] = h THEN hs[k] := -1 END END END
  END Cl;

  PROCEDURE Breath;   (* called every few bytes: after "turn" ms the others have their turn *)
  BEGIN IF ~shell THEN IF Clock.Ms() - tTurn >= turn THEN IF Mesh8.Turn(1) THEN END; Mesh8.Rest; tTurn := Clock.Ms() END END
  END Breath;

  PROCEDURE Went(n: INTEGER); BEGIN IF half = 0 THEN now := now + n END; Breath END Went;

'''.replace('IF Mesh8.Turn(1) THEN END; ','')+s[i:]
i=s.index('  PROCEDURE BaseName('); h,b=s[:i],s[i:]
b=b.replace('File.Open(','Op(').replace('File.Create(','Cr(').replace('File.Close(','Cl(')
s=h+b
# ---- the breath in the long loops
r('''      c := blk[i];
      FOR b := 7 TO 0 BY -1 DO
        y := c DIV LSL(1, b) MOD 2; pr[k] := PredictX(); UpdateX(y); INC(k)
      END
''','''      c := blk[i];
      FOR b := 7 TO 0 BY -1 DO
        y := c DIV LSL(1, b) MOD 2; pr[k] := PredictX(); UpdateX(y); INC(k)
      END;
      IF i MOD 64 = 63 THEN Went(64) END
''')
r('        s1 := (s1 + c) MOD MOD32; s2 := (s2 + s1) MOD MOD32; blk[i] := c\n      END;\n      no := n','        s1 := (s1 + c) MOD MOD32; s2 := (s2 + s1) MOD MOD32; blk[i] := c; IF i MOD 64 = 63 THEN Went(64) END\n      END;\n      no := n')
r('UpdateX(y); c := c * 2 + y\n        END;\n        s1 := (s1 + c) MOD MOD32; s2 := (s2 + s1) MOD MOD32; blk[i] := c; INC(i)','UpdateX(y); c := c * 2 + y\n        END;\n        s1 := (s1 + c) MOD MOD32; s2 := (s2 + s1) MOD MOD32; blk[i] := c; INC(i); IF i MOD 64 = 0 THEN Went(64) END')
r('WHILE c >= 0 DO Put(c); c := File.Read(a) END; Cl(a) END','WHILE c >= 0 DO Put(c); IF written MOD 16384 = 0 THEN Breath END; c := File.Read(a) END; Cl(a) END')
r('WHILE (inByte < to) & ~bad DO b := Get() END','WHILE (inByte < to) & ~bad DO b := Get(); IF inByte MOD 16384 = 0 THEN Breath END END')
r('            INC(k); b := File.Read(h)\n','            INC(k); IF k MOD 16384 = 0 THEN Breath END; b := File.Read(h)\n')
r('IF b < 0 THEN bad := TRUE; b := 0 ELSE INC(inByte);','IF b < 0 THEN bad := TRUE; b := 0 ELSE INC(inByte);')
# the sizes: from the folder, not by reading the whole file
i=s.index('  PROCEDURE FileLen('); j=s.index('  PROCEDURE CopyFile(')
s=s[:i]+'''  PROCEDURE FileLen(VAR n: ARRAY OF CHAR): INTEGER;
    VAR k: INTEGER;
  BEGIN k := Mesh8.Bytes(n); IF k < 0 THEN k := 0 END
    RETURN k
  END FileLen;

'''+s[j:]
r('c := File.Read(a); WHILE c >= 0 DO File.Write(b, c); c := File.Read(a) END END;','c := File.Read(a); i := 0; WHILE c >= 0 DO File.Write(b, c); INC(i); IF i MOD 16384 = 0 THEN Breath END; c := File.Read(a) END END;')
r('    VAR a, b, c: INTEGER;\n  BEGIN\n    a := Op(from); b := Cr(to);','    VAR a, b, c, i: INTEGER;\n  BEGIN\n    a := Op(from); b := Cr(to);')
# what was written is really there
r('''      CopiazaIn("corp.tmp");
      Cl(hout)
    END;''','''      CopiazaIn("corp.tmp");
      Cl(hout); IF Mesh8.Bytes(nm) # written THEN ok := FALSE; File.Delete(nm) END   (* the stick was full *)
    END;''')
r('''    IF h >= 0 THEN Cl(h) END;
    IF ok & ((s1 # fS1[f])''','''    IF h >= 0 THEN Cl(h) END; saved := TRUE; IF ok THEN saved := Mesh8.Bytes(path) = fLen[f]; ok := saved END;
    IF ok & ((s1 # fS1[f])''')
r('    IF ~ok THEN fBurnt[f] := TRUE; File.Delete(path) END','    IF ~ok THEN IF saved THEN fBurnt[f] := TRUE END; File.Delete(path) END')
r('BEGIN Copy(n, d); nr := 2;' if s.count('BEGIN Copy(n, d); nr := 2;') else '    Copy(n, d); nr := 2;','    Copy(n, d); nr := 2;')
r('  PROCEDURE FreeName(VAR n, d: ARRAY OF CHAR);   (* a name not yet used: n, or n with -2, -3 ... before the extension *)','  PROCEDURE FreeName*(VAR n, d: ARRAY OF CHAR);   (* a name not yet used: n, or n with -2, -3 ... before the extension *)')
r('WHILE (p > 0) & (n[p] # ".") DO DEC(p) END; IF p = 0 THEN p := i END;','WHILE (p > 0) & (n[p] # ".") & (n[p] # "/") DO DEC(p) END; IF n[p] # "." THEN p := i END;')
r('WHILE (k < p) & (k < 50) DO','WHILE (k < p) & (k < LEN(d) - 14) DO')
r('''  BEGIN h := Op(n); IF h >= 0 THEN Cl(h) END
    RETURN h >= 0
  END Exists;''','''  BEGIN h := Mesh8.Info(n)
    RETURN h >= 0
  END Exists;''')
r('BaseName(names[i], nm); nm[63] := 0X;','BaseName(names[i], nm); Cut(nm);')
r('  PROCEDURE Squash(d: INTEGER)','''  PROCEDURE Cut(VAR nm: ARRAY OF CHAR);   (* 63 letters at most, the ending stays *)
    VAR n, p, i: INTEGER;
  BEGIN n := 0; WHILE nm[n] # 0X DO INC(n) END;
    IF n > 63 THEN p := n; WHILE (p > 0) & (nm[p] # ".") DO DEC(p) END; IF (p = 0) OR (n - p > 12) THEN nm[63] := 0X ELSE FOR i := 0 TO n - p DO nm[63 - (n - p) + i] := nm[p + i] END END END
  END Cut;

  PROCEDURE Squash(d: INTEGER)''')
r('ok, leg: BOOLEAN; nm: ARRAY 80 OF CHAR;','ok, leg: BOOLEAN; nm: ARRAY 160 OF CHAR;')
open('101/Arch2.Mod','w').write(s)
s=open('101/Arch2.Mod').read()
r('FOR j := 0 TO len - 1 DO fNm[i, j] := CHR(Get()) END; fNm[i, len] := 0X;','FOR j := 0 TO len - 1 DO fNm[i, j] := Fair(Get(), j) END; fNm[i, len] := 0X;')
r('  PROCEDURE OpenCube(): BOOLEAN;','''  PROCEDURE Fair(c, j: INTEGER): CHAR;   (* a letter of a name that stays in its folder: a cube may come from anywhere *)
  BEGIN IF (c < 32) OR (c = 47) OR (c = 92) OR (c = 58) OR (c = 42) OR (c = 63) OR (c = 34) OR (c = 60) OR (c = 62) OR (c = 124) OR (c = 46) & (j = 0) THEN c := 95 END
    RETURN CHR(c)
  END Fair;

  PROCEDURE OpenCube(): BOOLEAN;''')
r('i, h, b, taken, old: INTEGER; fresh: ARRAY 64 OF CHAR;','i, h, b, taken, old: INTEGER; fresh: ARRAY 170 OF CHAR;')
r('    IF ~Choose(3) THEN Say("NO FILES TO ADD", RED)','    IF shell & ~Choose(3) THEN Say("NO FILES TO ADD", RED)')
r('        fresh := "arch-new.tmp";','        Copy(cube, fresh); i := Len(fresh); fresh[i] := "."; fresh[i + 1] := "n"; fresh[i + 2] := "e"; fresh[i + 3] := "w"; fresh[i + 4] := 0X; Copy(fresh, making);')
r('          File.Delete(cube); CopyFile(fresh, cube); File.Delete(fresh);','          File.Delete(cube); IF ~Mesh8.Rename(fresh, cube) THEN CopyFile(fresh, cube); File.Delete(fresh) END; making[0] := 0X; well := TRUE;')
r('      SkipTo(dataStart);\n      hout := Cr("corp.tmp"); written := 0; old := 0;','      SkipTo(dataStart);\n      hout := Cr("corp.tmp"); written := 0; old := 0; half := 0;')
r('dir, made*: ARRAY 160 OF CHAR;','dir, made*, making: ARRAY 160 OF CHAR; job: INTEGER;')
i=s.index('  PROCEDURE Help;')
s=s[:i]+'''  (* ---------- Toor7-101: for PORTIA ---------- *)

  PROCEDURE Clear*; BEGIN IF ~busy THEN nf := 0 END END Clear;   (* no files chosen *)

  PROCEDURE Take*(p: ARRAY OF CHAR): BOOLEAN;   (* one more file to pack *)
    VAR k: INTEGER;
  BEGIN k := -1; IF ~busy & (nf < NF) THEN k := Mesh8.Bytes(p); IF k >= 0 THEN Copy(p, names[nf]); sizes[nf] := k; INC(nf) END END
    RETURN k >= 0
  END Take;

  PROCEDURE Total*(): INTEGER;
    VAR i, t: INTEGER;
  BEGIN t := 0; FOR i := 0 TO nf - 1 DO IF t < 1000000000 THEN t := t + sizes[i] END END
    RETURN t
  END Total;

  PROCEDURE PathOf(VAR nm, p: ARRAY OF CHAR);   (* dir/nm *)
    VAR i, j: INTEGER;
  BEGIN i := Len(dir); FOR j := 0 TO i - 1 DO p[j] := dir[j] END; p[i] := "/"; INC(i); j := 0; WHILE (nm[j] # 0X) & (i < LEN(p) - 1) DO p[i] := nm[j]; INC(i); INC(j) END; p[i] := 0X
  END PathOf;

  PROCEDURE PackAll;   (* names -> made *)
    VAR taken, room: INTEGER;
  BEGIN
    taken := Total(); room := Mesh8.Room(); all := taken + Min(EGG, taken DIV 8);
    IF nf = 0 THEN Say("NO FILES TO PACK", RED)
    ELSIF taken > 156000000 THEN Say("TOO MUCH: MAX 7 CUBES (149 MB), 128 FILES", RED)
    ELSIF (room >= 0) & (taken DIV 512 + 1024 > room) THEN Clr; Add("NOT ENOUGH ROOM ON THE STICK: "); AddN(room DIV 1024); Add(" MB FREE"); Rand(RED)
    ELSE
      nfa := 0; nca := 0; written := 0; Ou(taken); hout := Cr("corp.tmp"); written := 0;
      IF ~Gather(taken) THEN Cl(hout); File.Delete("corp.tmp"); File.Delete("ou.tmp"); Say("TOO MUCH: MAX 7 CUBES (149 MB), 128 FILES", RED)
      ELSE
        Cl(hout); Copy(made, making);
        IF WriteCube(made) THEN
          making[0] := 0X; well := TRUE; got := written;
          Clr; AddN(nf); Add(" FILE(S): "); AddK(taken); Add(" -> "); AddK(written); IF taken > 0 THEN Add(" ("); AddN(FLOOR(FLT(written) * 100.0 / FLT(taken))); Add("%)") END; Rand(GREEN);
          Clr; AddN(nca); Add(" CELL(S) AROUND THE EGG"); Rand(WHITE)
        ELSE Say("THE STICK IS FULL: THE CUBE WAS NOT MADE", RED)
        END
      END
    END
  END PackAll;

  PROCEDURE OutAll;   (* file one (-1: all of them) of the cube -> the folder dir *)
    VAR f, k, nb, from, till: INTEGER; p, d: ARRAY 160 OF CHAR;
  BEGIN
    IF OpenCube() THEN
      half := 0; readCells := 0; lastCell := -1; nb := 0; got := 0; from := one; till := one; IF one < 0 THEN from := 0; till := nfa - 1 END;
      all := 0; FOR k := 0 TO nca - 1 DO IF (one < 0) OR (cBeg[k] < fStart[one] + fLen[one]) & (cBeg[k] + cRaw[k] > fStart[one]) THEN all := all + cRaw[k] END END;
      k := Mesh8.Room();
      IF (k >= 0) & (all DIV 1024 + 1024 > k) THEN Clr; Add("NOT ENOUGH ROOM ON THE STICK: "); AddN(k DIV 1024); Add(" MB FREE"); Rand(RED)
      ELSE
        IF one < 0 THEN Mesh8.MakeDir(dir) END; hin := Op(cube); inByte := 0; bad := FALSE; f := from; saved := TRUE;
        WHILE (f <= till) & saved DO
          PathOf(fNm[f], p); FreeName(p, d); Copy(d, making);
          IF Extract(f, d) THEN INC(got); IF one >= 0 THEN Copy(d, made) END
          ELSIF saved THEN INC(nb); Clr; Add("ASH: "); Add(fNm[f]); Add(" BURNED"); Rand(RED) END;
          making[0] := 0X; INC(f)
        END;
        Cl(hin); IF one < 0 THEN Copy(dir, made) END;
        IF ~saved THEN Say("THE STICK IS FULL", RED)
        ELSE Clr; AddN(got); Add(" FILE(S) TAKEN OUT"); IF nb > 0 THEN Add(", "); AddN(nb); Add(" BURNED"); Rand(GOLD) ELSE Rand(GREEN); well := TRUE END
        END
      END
    END
  END OutAll;

  PROCEDURE Body;   (* the second line *)
  BEGIN
    half := 1;
    IF job = 1 THEN half := 0; PackAll
    ELSIF job = 2 THEN IF OpenCube() THEN well := TRUE END
    ELSIF job = 3 THEN OutAll
    ELSIF job = 4 THEN Find; well := nh > 0
    ELSIF job = 5 THEN Check; FOR one := 0 TO nca - 1 DO IF cBurnt[one] THEN well := FALSE END END
    ELSIF job = 6 THEN AddFiles
    END
  END Body;

  PROCEDURE Begin(j: INTEGER; c: ARRAY OF CHAR): BOOLEAN;
    VAR k: INTEGER;
  BEGIN
    IF ~busy THEN
      IF ~addrs THEN Addresses; addrs := TRUE END;
      nout := 0; job := j; IF c[0] # 0X THEN Copy(c, cube) END; now := 0; all := 0; well := FALSE; shell := FALSE; making[0] := 0X; made[0] := 0X; got := 0; FOR k := 0 TO NO0 - 1 DO hs[k] := -1 END;
      busy := TRUE; Mesh8.Side(0, Body, stack); k := 0
    ELSE k := -1
    END
    RETURN k = 0
  END Begin;

  PROCEDURE PackTo*(p: ARRAY OF CHAR): BOOLEAN;   (* the files of Take -> the new cube p *)
    VAR r: BOOLEAN;
  BEGIN r := Begin(1, p); IF r THEN Copy(p, made) END
    RETURN r
  END PackTo;

  PROCEDURE JoinTo*(p: ARRAY OF CHAR): BOOLEAN;   (* the files of Take into the cube p *)
    VAR r: BOOLEAN;
  BEGIN r := Begin(6, p); IF r THEN all := Total() END
    RETURN r
  END JoinTo;

  PROCEDURE Look*(p: ARRAY OF CHAR): BOOLEAN; BEGIN RETURN Begin(2, p) END Look;   (* its map: fNm, fLen, nfa *)

  PROCEDURE OutTo*(p: ARRAY OF CHAR; f: INTEGER; d: ARRAY OF CHAR): BOOLEAN;   (* file f of cube p (-1: all) into the folder d *)
    VAR r: BOOLEAN;
  BEGIN r := Begin(3, p); IF r THEN one := f; Copy(d, dir) END
    RETURN r
  END OutTo;

  PROCEDURE Search*(p, w: ARRAY OF CHAR): BOOLEAN;
    VAR r: BOOLEAN;
  BEGIN r := Begin(4, p); IF r THEN Copy(w, q); nq := Len(q) END
    RETURN r
  END Search;

  PROCEDURE Prove*(p: ARRAY OF CHAR): BOOLEAN; BEGIN RETURN Begin(5, p) END Prove;   (* every cell is read and its sum compared *)

  PROCEDURE Work*(ms: INTEGER);   (* in every frame *)
  BEGIN IF busy THEN turn := ms; tTurn := Clock.Ms(); IF ~Mesh8.Turn(0) THEN busy := FALSE END END
  END Work;

  PROCEDURE Stop*;   (* leaves nothing half made *)
    VAR k: INTEGER;
  BEGIN
    IF busy THEN
      Mesh8.Quit(0); busy := FALSE; well := FALSE; FOR k := 0 TO NO0 - 1 DO IF hs[k] >= 0 THEN File.Close(hs[k]); hs[k] := -1 END END;
      File.Delete("ou.tmp"); File.Delete("corp.tmp"); IF making[0] # 0X THEN File.Delete(making); making[0] := 0X END; lastCell := -1; sp := FALSE; Say("STOPPED", GOLD)
    END
  END Stop;

  PROCEDURE Percent*(): INTEGER;   (* -1: not known *)
    VAR r: INTEGER;
  BEGIN r := -1; IF all > 0 THEN r := FLOOR(FLT(now) * 100.0 / FLT(all)); IF r > 99 THEN r := 99 END END
    RETURN r
  END Percent;

'''+s[i:]
r('''    nout := 0; Split(s);
    IF ~addrs THEN''','''    shell := TRUE; nout := 0; Split(s);
    IF ~addrs THEN''')
r('    IF ncmd < 3 THEN Help\n','    IF busy THEN Say("PORTIA IS AT WORK: WAIT, OR STOP HER", RED); shell := FALSE\n    ELSIF ncmd < 3 THEN Help\n')
r('BEGIN\n  nout := 0; nk := 0; addrs := FALSE;','BEGIN\n  shell := TRUE; busy := FALSE; well := FALSE; now := 0; all := 0; half := 0; turn := 8; tTurn := 0; making[0] := 0X; made[0] := 0X; nf := 0; nfa := 0; nca := 0; nh := 0; saved := TRUE; one := -1; got := 0; job := 0; FOR nout := 0 TO NO0 - 1 DO hs[nout] := -1 END;\n  nout := 0; nk := 0; addrs := FALSE;')
# progress of the check and of the search
r('      FOR k := 0 TO nca - 1 DO ok := Unpack(k); IF ~ok THEN INC(nb) END END;','      half := 0; all := 0; FOR k := 0 TO nca - 1 DO all := all + cRaw[k] END;\n      FOR k := 0 TO nca - 1 DO ok := Unpack(k); IF ~ok THEN INC(nb) END END; well := nb = 0;')
r('        ok := cFp[k]; j := 0; IF ~ok THEN INC(skipped) END;\n        WHILE ok & (j < nqb) DO ok := Are(k, qb1[j]) & Are(k, qb2[j]); INC(j) END;','        ok := cFp[k]; j := 0; IF ~ok THEN INC(skipped) END;\n        WHILE ok & (j < nqb) DO ok := Are(k, qb1[j]) & Are(k, qb2[j]); INC(j) END; IF ~ok THEN Went(cRaw[k]) END;')
r('      readCells := 0; lastCell := -1; skipped := 0;\n','      readCells := 0; lastCell := -1; skipped := 0; half := 0; all := 0; FOR k := 0 TO nca - 1 DO all := all + cRaw[k] END;\n')
open('101/Arch2.Mod','w').write(s)
s=open('101/Arch2.Mod').read(); r('  PROCEDURE Copy(VAR from, to: ARRAY OF CHAR);','  PROCEDURE Copy(from: ARRAY OF CHAR; VAR to: ARRAY OF CHAR);'); open('101/Arch2.Mod','w').write(s)
s=open('101/Arch2.Mod').read()
r('  PROCEDURE PathOf(','  PROCEDURE Some(n: INTEGER); BEGIN AddN(n); IF n = 1 THEN Add(" FILE") ELSE Add(" FILES") END END Some;\n\n  PROCEDURE PathOf(')
r('Clr; AddN(nf); Add(" FILE(S): "); AddK(taken); Add(" -> "); AddK(written); IF taken > 0','Clr; Some(nf); Add(": "); AddK(taken); Add(" -> "); AddK(written); IF taken > 0')
r('Clr; AddN(got); Add(" FILE(S) TAKEN OUT")','Clr; Some(got); Add(" TAKEN OUT")')
open('101/Arch2.Mod','w').write(s)
s=open('101/Arch2.Mod').read()
r('  PROCEDURE Op(n: ARRAY OF CHAR): INTEGER;\n    VAR h, k: INTEGER;\n  BEGIN h := File.Open(n);','  PROCEDURE Root(n: ARRAY OF CHAR; VAR q: ARRAY OF CHAR);   (* "/A/B" -> ":A/B": for File a name with one "/" alone, "/B", would be PIXIPOGO/B *)\n    VAR i: INTEGER;\n  BEGIN i := 0; WHILE (i < LEN(n)) & (i < LEN(q) - 1) & (n[i] # 0X) DO q[i] := n[i]; INC(i) END; q[i] := 0X; IF q[0] = "/" THEN q[0] := ":" END\n  END Root;\n\n  PROCEDURE Op(n: ARRAY OF CHAR): INTEGER;\n    VAR h, k: INTEGER; q: ARRAY 170 OF CHAR;\n  BEGIN Root(n, q); h := File.Open(q);')
r('  PROCEDURE Cr(n: ARRAY OF CHAR): INTEGER;\n    VAR h, k: INTEGER;\n  BEGIN h := File.Create(n);','  PROCEDURE Cr(n: ARRAY OF CHAR): INTEGER;\n    VAR h, k: INTEGER; q: ARRAY 170 OF CHAR;\n  BEGIN Root(n, q); h := File.Create(q);')
open('101/Arch2.Mod','w').write(s)
