MODULE XLM; (* OLL v7 - modules: the symbol files (.smb) and the import.
  A .smb is text, one line per exported thing:
    T key def       type with a global name (key = Module.Name), def = its form
    Y name type     type exported under a name
    C name I|C|B v  integer / character / boolean constant;   C name R top hi lo  = exact real
    V name type     variable (read-only for the importer)
    F name P...     procedure
    E               end
  Types: I R C B S N (INTEGER REAL CHAR BOOLEAN SET none), @key, A length type, ^ type,
    { n field1 type1 ... }  (record),  X @base { n ... }  (extended record: all the fields, the inherited ones too),  P npar result {v|r type}  (procedure; v = value, r = VAR).
  The same type imported along two paths (directly and through another module) is the same object, by its key. *)

  IMPORT XLS, XLB, XLIO;

  CONST MaxMods* = 32; MaxKeys = 2000; MaxQ = 1000;

  TYPE Tok = ARRAY 96 OF CHAR;

  VAR
    mods*: ARRAY MaxMods OF XLB.Object;   (* the loaded modules: name, dsc = the exported objects *)
    direct*: ARRAY MaxMods OF BOOLEAN;   (* imported directly by the module being compiled *)
    nmods*: INTEGER;
    cur*: XLS.Ident;                      (* the module being compiled *)
    libDir*: ARRAY 256 OF CHAR;          (* the library (In, Strings): I look for the .smb here if it is not in the current folder *)
    keys: ARRAY MaxKeys OF XLB.Type; nkeys: INTEGER;
    queue: ARRAY MaxQ OF XLB.Type; nq, pass, anon: INTEGER;
    tok: Tok; peekCh: CHAR;
    ReadTypeP: PROCEDURE (): XLB.Type;  (* recursion without FORWARD *)

  (* ---------- text helpers ---------- *)

  PROCEDURE Append(VAR d: ARRAY OF CHAR; s: ARRAY OF CHAR);
    VAR i, j: INTEGER;
  BEGIN i := 0; WHILE d[i] # 0X DO INC(i) END;
    j := 0; WHILE (j < LEN(s)) & (s[j] # 0X) & (i < LEN(d) - 1) DO d[i] := s[j]; INC(i); INC(j) END;
    d[i] := 0X
  END Append;

  PROCEDURE AppendInt(VAR d: ARRAY OF CHAR; n: INTEGER);
    VAR t: ARRAY 16 OF CHAR; i, k: INTEGER; s: ARRAY 16 OF CHAR;
  BEGIN i := 0;
    REPEAT t[i] := CHR(n MOD 10 + 30H); n := n DIV 10; INC(i) UNTIL n = 0;
    k := 0; REPEAT DEC(i); s[k] := t[i]; INC(k) UNTIL i = 0; s[k] := 0X;
    Append(d, s)
  END AppendInt;

  PROCEDURE ModOf(key: ARRAY OF CHAR; VAR m: XLS.Ident); (* "XLB.Object" -> "XLB" *)
    VAR i: INTEGER;
  BEGIN i := 0;
    WHILE (key[i] # 0X) & (key[i] # ".") & (i < XLS.IdLen - 1) DO m[i] := key[i]; INC(i) END;
    m[i] := 0X
  END ModOf;

  PROCEDURE Own(t: XLB.Type): BOOLEAN; (* is the type of the module being compiled? *)
    VAR m: XLS.Ident;
  BEGIN ModOf(t.key, m)
    RETURN XLS.Equal(m, cur)
  END Own;

  (* ---------- writing ---------- *)

  PROCEDURE W(s: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO XLIO.WriteSym(s[i]); INC(i) END
  END W;

  PROCEDURE WI(n: INTEGER);
    VAR s: ARRAY 16 OF CHAR;
  BEGIN s[0] := 0X;
    IF n < -2147483647 THEN W("-2147483648") (* -n does not fit in 32 bits *)
    ELSE
      IF n < 0 THEN XLIO.WriteSym("-"); n := -n END;
      AppendInt(s, n); W(s)
    END
  END WI;

  PROCEDURE Enqueue(t: XLB.Type);
  BEGIN
    IF (t.mark # pass) & (nq < MaxQ) THEN t.mark := pass; queue[nq] := t; INC(nq) END
  END Enqueue;

  PROCEDURE WriteType(t: XLB.Type);
    VAR f: XLB.Object; i: INTEGER;
  BEGIN
    IF t.form = XLB.Int THEN W(" I")
    ELSIF t.form = XLB.Real THEN W(" R")
    ELSIF t.form = XLB.Char THEN W(" C")
    ELSIF t.form = XLB.Bool THEN W(" B")
    ELSIF t.form = XLB.Set THEN W(" S")
    ELSIF t.form = XLB.NoTyp THEN W(" N")
    ELSE
      IF (t.key[0] = 0X) & (t.form = XLB.Record) THEN (* a record without a name: I give it one *)
        XLS.Copy(cur, t.key); Append(t.key, ".$"); AppendInt(t.key, anon); INC(anon)
      END;
      IF t.key[0] # 0X THEN
        W(" @"); W(t.key);
        IF Own(t) THEN Enqueue(t) END
      ELSIF t.form = XLB.Array THEN W(" A "); WI(t.len); WriteType(t.base)
      ELSIF t.form = XLB.Pointer THEN W(" ^"); WriteType(t.base)
      ELSIF t.form = XLB.Proc0 THEN
        W(" P "); WI(t.nofpar); WriteType(t.base);
        f := t.dsc; i := 0;
        WHILE i < t.nofpar DO
          IF f.class = XLB.Par THEN W(" r") ELSE W(" v") END;
          WriteType(f.type); f := f.next; INC(i)
        END
      ELSE W(" N")
      END
    END
  END WriteType;

  PROCEDURE WriteDef(t: XLB.Type); (* the full form of a type with a key *)
    VAR f: XLB.Object; n: INTEGER; k: XLB.LName;
  BEGIN
    IF t.form = XLB.Record THEN
      IF t.base # NIL THEN W(" X"); WriteType(t.base) END;
      n := 0; f := t.dsc; WHILE f # NIL DO INC(n); f := f.next END;
      W(" { "); WI(n);
      f := t.dsc;
      WHILE f # NIL DO W(" "); W(f.name); WriteType(f.type); f := f.next END;
      W(" }")
    ELSE (* I write the form, not the key *)
      k := t.key; t.key[0] := 0X; WriteType(t); t.key := k
    END
  END WriteDef;

  PROCEDURE Export*(file: ARRAY OF CHAR; list: XLB.Object);
    VAR obj: XLB.Object; i: INTEGER;
  BEGIN
    IF XLIO.OpenSymOut(file) THEN
      INC(pass); nq := 0; anon := 0;
      W("M "); W(cur); XLIO.WriteSym(0AX);
      obj := list;
      WHILE obj # NIL DO
        IF obj.exp THEN
          IF obj.class = XLB.Const THEN
            IF obj.type.form = XLB.Real THEN
              W("C "); W(obj.name); W(" R "); WI(obj.rv.top); W(" "); WI(obj.rv.hi); W(" "); WI(obj.rv.lo); XLIO.WriteSym(0AX)
            ELSIF (obj.type.form = XLB.Int) OR (obj.type.form = XLB.Char) OR (obj.type.form = XLB.Bool) OR (obj.type.form = XLB.Set) THEN
              W("C "); W(obj.name); WriteType(obj.type); W(" "); WI(obj.val); XLIO.WriteSym(0AX)
            END (* string constants are not exported yet *)
          ELSIF obj.class = XLB.Typ THEN W("Y "); W(obj.name); WriteType(obj.type); XLIO.WriteSym(0AX)
          ELSIF obj.class = XLB.Var THEN W("V "); W(obj.name); WriteType(obj.type); XLIO.WriteSym(0AX)
          ELSIF obj.class = XLB.Proc THEN W("F "); W(obj.name); WriteType(obj.type); XLIO.WriteSym(0AX)
          END
        END;
        obj := obj.next
      END;
      i := 0;
      WHILE i < nq DO (* the definitions of the own types used (the list may grow on the way) *)
        W("T "); W(queue[i].key); WriteDef(queue[i]); XLIO.WriteSym(0AX); INC(i)
      END;
      W("E"); XLIO.WriteSym(0AX);
      XLIO.CloseSymOut
    ELSE XLS.Mark("cannot write the .smb file")
    END
  END Export;

  (* ---------- reading ---------- *)

  PROCEDURE FindKey(key: ARRAY OF CHAR): XLB.Type;
    VAR i: INTEGER; t: XLB.Type;
  BEGIN i := 0;
    WHILE (i < nkeys) & ~XLS.Equal(keys[i].key, key) DO INC(i) END;
    IF i < nkeys THEN t := keys[i]
    ELSE t := XLB.NewType(-1); XLS.Copy(key, t.key);   (* I complete it when I reach its T line *)
      IF nkeys < MaxKeys THEN keys[nkeys] := t; INC(nkeys) END
    END
    RETURN t
  END FindKey;

  PROCEDURE Next;
    VAR i: INTEGER; ch: CHAR;
  BEGIN
    ch := peekCh;
    WHILE (ch # 0X) & (ch <= " ") DO XLIO.ReadSym(ch) END;
    i := 0;
    WHILE ch > " " DO
      IF i < LEN(tok) - 1 THEN tok[i] := ch; INC(i) END;
      XLIO.ReadSym(ch)
    END;
    tok[i] := 0X; peekCh := ch
  END Next;

  PROCEDURE Num(): INTEGER;
    VAR i, n: INTEGER; neg: BOOLEAN;
  BEGIN Next; i := 0; n := 0; neg := tok[0] = "-";
    IF neg THEN i := 1 END;
    WHILE (tok[i] >= "0") & (tok[i] <= "9") DO n := n * 10 + ORD(tok[i]) - 30H; INC(i) END;
    IF neg THEN n := -n END
    RETURN n
  END Num;

  PROCEDURE Fill(t: XLB.Type); (* reads the form after the current token into t *)
    VAR n, i: INTEGER; f, last, p: XLB.Object;
  BEGIN
    IF tok[0] = "A" THEN t.form := XLB.Array; t.len := Num(); t.base := ReadTypeP()
    ELSIF tok[0] = "^" THEN t.form := XLB.Pointer; t.base := ReadTypeP()
    ELSIF (tok[0] = "{") OR (tok[0] = "X") THEN
      IF tok[0] = "X" THEN t.base := ReadTypeP(); Next END; (* now tok = "{" *)
      t.form := XLB.Record; n := Num(); last := NIL;
      FOR i := 1 TO n DO
        NEW(f); Next; XLS.Copy(tok, f.name); f.class := XLB.Fld; f.type := ReadTypeP(); f.val := i - 1;
        f.next := NIL; f.dsc := NIL; f.exp := TRUE; f.ext := 1; f.rdo := FALSE; f.lname[0] := 0X;
        IF last = NIL THEN t.dsc := f ELSE last.next := f END;
        last := f
      END;
      Next (* "}" *)
    ELSIF tok[0] = "P" THEN t.form := XLB.Proc0; t.nofpar := Num(); t.base := ReadTypeP(); last := NIL;
      FOR i := 1 TO t.nofpar DO
        NEW(p); Next;
        IF tok[0] = "r" THEN p.class := XLB.Par ELSE p.class := XLB.Var END;
        p.name := "p"; p.type := ReadTypeP(); p.next := NIL; p.dsc := NIL; p.lev := 1;
        p.exp := FALSE; p.ext := 1; p.rdo := FALSE; p.lname[0] := 0X;
        IF last = NIL THEN t.dsc := p ELSE last.next := p END;
        last := p
      END
    ELSE XLS.Mark("broken .smb file")
    END
  END Fill;

  PROCEDURE ReadType0(): XLB.Type;
    VAR t: XLB.Type; i0: INTEGER;
  BEGIN Next;
    IF tok[0] = "I" THEN t := XLB.intType
    ELSIF tok[0] = "R" THEN t := XLB.realType
    ELSIF tok[0] = "C" THEN t := XLB.charType
    ELSIF tok[0] = "B" THEN t := XLB.boolType
    ELSIF tok[0] = "S" THEN t := XLB.setType
    ELSIF tok[0] = "N" THEN t := XLB.noType
    ELSIF tok[0] = "@" THEN
      tok[0] := " "; i0 := 0; WHILE tok[i0 + 1] # 0X DO tok[i0] := tok[i0 + 1]; INC(i0) END; tok[i0] := 0X;
      t := FindKey(tok)
    ELSE t := XLB.NewType(0); Fill(t)
    END
    RETURN t
  END ReadType0;

  PROCEDURE Load(name: ARRAY OF CHAR): INTEGER; (* the index of the module, -1 if missing *)
    VAR file: ARRAY 512 OF CHAR; m, obj, last: XLB.Object; k, idx: INTEGER; t: XLB.Type; msg: XLS.Msg;
  BEGIN idx := -1;
    file[0] := 0X; Append(file, name); Append(file, ".smb");
    IF ~XLIO.OpenSymIn(file) & (libDir[0] # 0X) THEN
      file[0] := 0X; Append(file, libDir); Append(file, "/"); Append(file, name); Append(file, ".smb")
    END;
    IF (nmods < MaxMods) & XLIO.OpenSymIn(file) THEN
      NEW(m); XLS.Copy(name, m.name); m.class := XLB.Mod; m.dsc := NIL; m.next := NIL;
      m.val := 10 + nmods; m.exp := FALSE; m.ext := 1; m.lname[0] := 0X;
      idx := nmods; mods[nmods] := m; direct[nmods] := FALSE; INC(nmods);
      peekCh := " "; last := NIL;
      Next; Next; (* M name *)
      Next;
      WHILE (tok[0] # "E") & (tok[0] # 0X) DO
        IF tok[0] = "T" THEN Next; t := FindKey(tok); Next; Fill(t)
        ELSE
          NEW(obj); obj.next := NIL; obj.dsc := NIL; obj.lev := 0; obj.exp := TRUE; obj.ext := 1;
          obj.rdo := FALSE; obj.val := 0; obj.lname[0] := 0X;
          k := ORD(tok[0]); Next; XLS.Copy(tok, obj.name);
          IF k = ORD("Y") THEN obj.class := XLB.Typ; obj.type := ReadTypeP()
          ELSIF k = ORD("C") THEN obj.class := XLB.Const; Next;
            IF tok[0] = "R" THEN obj.type := XLB.realType; obj.rv.top := Num(); obj.rv.hi := Num(); obj.rv.lo := Num()
            ELSE
              IF tok[0] = "C" THEN obj.type := XLB.charType ELSIF tok[0] = "B" THEN obj.type := XLB.boolType
              ELSIF tok[0] = "S" THEN obj.type := XLB.setType ELSE obj.type := XLB.intType END;
              obj.val := Num()
            END
          ELSE
            IF k = ORD("V") THEN obj.class := XLB.Var; obj.rdo := TRUE ELSE obj.class := XLB.Proc END;
            obj.type := ReadTypeP();
            obj.lname := "@"; Append(obj.lname, name); Append(obj.lname, "."); Append(obj.lname, obj.name)
          END;
          IF last = NIL THEN m.dsc := obj ELSE last.next := obj END;
          last := obj
        END;
        Next
      END;
      XLIO.CloseSymIn
    ELSE
      msg := "missing "; Append(msg, name); Append(msg, ".smb (compile first "); Append(msg, name); Append(msg, ".Mod)");
      XLS.Mark(msg)
    END
    RETURN idx
  END Load;

  PROCEDURE Find(name: ARRAY OF CHAR): INTEGER;
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < nmods) & ~XLS.Equal(mods[i].name, name) DO INC(i) END;
    IF i = nmods THEN i := -1 END
    RETURN i
  END Find;

  PROCEDURE Import*(name: ARRAY OF CHAR): INTEGER;
    VAR i, k, j: INTEGER; m: XLS.Ident; more: BOOLEAN;
  BEGIN
    i := Find(name);
    IF i < 0 THEN i := Load(name) END;
    IF i >= 0 THEN direct[i] := TRUE END;
    REPEAT (* types not yet completed: I look for them in their modules *)
      more := FALSE; k := 0;
      WHILE k < nkeys DO
        IF keys[k].form = -1 THEN
          ModOf(keys[k].key, m);
          IF Find(m) < 0 THEN j := Load(m); more := j >= 0
          ELSIF XLS.errcnt = 0 THEN XLS.Mark("unknown imported type"); keys[k].form := XLB.Int
          ELSE keys[k].form := XLB.Int
          END
        END;
        INC(k)
      END
    UNTIL ~more
    RETURN i
  END Import;

  PROCEDURE This*(mod: INTEGER; name: ARRAY OF CHAR): XLB.Object;
    VAR obj: XLB.Object;
  BEGIN obj := mods[mod].dsc;
    WHILE (obj # NIL) & ~XLS.Equal(obj.name, name) DO obj := obj.next END
    RETURN obj
  END This;

  PROCEDURE SetKey*(t: XLB.Type; name: ARRAY OF CHAR); (* a new type declared in TYPE at module level *)
  BEGIN
    IF (t.key[0] = 0X) & ((t.form = XLB.Array) OR (t.form = XLB.Record) OR (t.form = XLB.Pointer) OR (t.form = XLB.Proc0)) THEN
      XLS.Copy(cur, t.key); Append(t.key, "."); Append(t.key, name)
    END
  END SetKey;

  PROCEDURE SetLib*(dir: ARRAY OF CHAR); (* the folder of the library; "" = none *)
  BEGIN XLS.Copy(dir, libDir)
  END SetLib;

  PROCEDURE Init*(name: ARRAY OF CHAR);
  BEGIN XLS.Copy(name, cur); nmods := 0; nkeys := 0; nq := 0; anon := 0
  END Init;

BEGIN pass := 0; nmods := 0; nkeys := 0; ReadTypeP := ReadType0; libDir[0] := 0X
END XLM.
