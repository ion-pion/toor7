MODULE XLP; (* OLL v7 - one-pass Oberon-07 parser, after Wirth's ORP.
  Subset: INTEGER (32 bits, like OBNC and Project Oberon), REAL (double), CHAR, BOOLEAN, ARRAY n OF T, RECORD,
  procedures and functions (value and VAR parameters, recursion, nested),
  IF/ELSIF/ELSE, WHILE (with ELSIF), REPEAT, FOR ... BY, ABS ODD ORD CHR FLT FLOOR
  LSL ASR LEN INC DEC ASSERT, the modules Out, Math, Clock (Ms, Wait) and File (New, Byte, Close).
  v4: POINTER TO RECORD, NEW, NIL, p^ / p.field, open arrays (ARRAY OF T as parameters), CASE.
  v5: procedure variables, imported modules (.smb).
  v6: SET ({a, b..c}, + - * /, IN, INCL, EXCL), record extension RECORD (Base), IS and the guard p(T) on pointers.
  v8: the module Net (TCP on 127.0.0.1: Listen, Accept, Read, Write, Send, Close), the bridge to Eula.
  v9: the module Screen (Byz7 2): the screen, the touches, the sensors and the notes, through a window of the app.
  The Romanian module and member names (Ceas, Fisier, Ecran, Retea ...) are still accepted next to the English ones. *)

  IMPORT XLS, XLB, XLG, XLIO, XLM;

  CONST MaxPar = 16;

  VAR
    sym, level: INTEGER; expFlag: BOOLEAN;
    (* POINTER TO Name declared further down: resolved at the end of the TYPE section *)
    npend: INTEGER; pendTyp: ARRAY 64 OF XLB.Type; pendId: ARRAY 64 OF XLS.Ident;
    (* Oberon-07 has no FORWARD: we use procedure variables, like Wirth in ORP *)
    expression: PROCEDURE (VAR x: XLG.Item);
    StatSeq: PROCEDURE;
    FormalPars: PROCEDURE (t: XLB.Type);
    Type: PROCEDURE (VAR t: XLB.Type);
    ProcDecl: PROCEDURE;

  PROCEDURE Concat(a, b: ARRAY OF CHAR; VAR msg: ARRAY OF CHAR);
    VAR i, j: INTEGER;
  BEGIN i := 0;
    WHILE (i < LEN(a)) & (a[i] # 0X) & (i < LEN(msg) - 1) DO msg[i] := a[i]; INC(i) END;
    j := 0;
    WHILE (j < LEN(b)) & (b[j] # 0X) & (i < LEN(msg) - 1) DO msg[i] := b[j]; INC(i); INC(j) END;
    msg[i] := 0X
  END Concat;

  PROCEDURE Check(s: INTEGER; msg: ARRAY OF CHAR);
  BEGIN
    IF sym = s THEN XLS.Get(sym) ELSE XLS.Mark(msg) END
  END Check;

  PROCEDURE ExportMark; (* "*" after the name = exported *)
  BEGIN expFlag := sym = XLS.times; IF expFlag THEN XLS.Get(sym) END
  END ExportMark;

  (* ---------- designators ---------- *)

  PROCEDURE Member(VAR x: XLG.Item; m: XLB.Object);
    VAR code: INTEGER;
  BEGIN code := 0;
    IF sym # XLS.period THEN XLS.Mark("missing . after the module name")
    ELSE XLS.Get(sym);
      IF sym # XLS.ident THEN XLS.Mark("missing name")
      ELSE
        IF m.val = 1 THEN (* Out *)
          IF XLS.Equal(XLS.id, "Int") THEN code := 20
          ELSIF XLS.Equal(XLS.id, "Real") THEN code := 21
          ELSIF XLS.Equal(XLS.id, "Char") THEN code := 22
          ELSIF XLS.Equal(XLS.id, "String") THEN code := 23
          ELSIF XLS.Equal(XLS.id, "Ln") THEN code := 24
          ELSIF XLS.Equal(XLS.id, "Open") THEN code := 25
          ELSIF XLS.Equal(XLS.id, "Flush") THEN code := 26
          END;
          x.mode := XLG.SProcM; x.type := XLB.noType
        ELSIF m.val = 3 THEN (* Clock *)
          IF XLS.Equal(XLS.id, "Ms") THEN code := 40; x.mode := XLG.SFuncM; x.type := XLB.intType
          ELSIF (XLS.Equal(XLS.id, "Asteapta") OR XLS.Equal(XLS.id, "Wait")) THEN code := 41; x.mode := XLG.SProcM; x.type := XLB.noType
          END
        ELSIF m.val = 4 THEN (* File *)
          x.mode := XLG.SProcM; x.type := XLB.noType;
          IF (XLS.Equal(XLS.id, "Nou") OR XLS.Equal(XLS.id, "New")) THEN code := 42
          ELSIF (XLS.Equal(XLS.id, "Octet") OR XLS.Equal(XLS.id, "Byte")) THEN code := 43
          ELSIF (XLS.Equal(XLS.id, "Inchide") OR XLS.Equal(XLS.id, "Finish")) THEN code := 44
          (* with handles: several files at once *)
          ELSIF (XLS.Equal(XLS.id, "Deschide") OR XLS.Equal(XLS.id, "Open")) THEN code := 45; x.mode := XLG.SFuncM; x.type := XLB.intType
          ELSIF (XLS.Equal(XLS.id, "Creeaza") OR XLS.Equal(XLS.id, "Create")) THEN code := 46; x.mode := XLG.SFuncM; x.type := XLB.intType
          ELSIF (XLS.Equal(XLS.id, "Citeste") OR XLS.Equal(XLS.id, "Read")) THEN code := 47; x.mode := XLG.SFuncM; x.type := XLB.intType
          ELSIF (XLS.Equal(XLS.id, "Scrie") OR XLS.Equal(XLS.id, "Write")) THEN code := 48
          ELSIF (XLS.Equal(XLS.id, "Gata") OR XLS.Equal(XLS.id, "Close")) THEN code := 49
          ELSIF (XLS.Equal(XLS.id, "Sterge") OR XLS.Equal(XLS.id, "Delete")) THEN code := 50
          ELSIF (XLS.Equal(XLS.id, "Intrare") OR XLS.Equal(XLS.id, "Input")) THEN code := 51; x.mode := XLG.SFuncM; x.type := XLB.intType
          END
        ELSIF m.val = 6 THEN (* Screen, v9: the native window of Byz7 *)
          x.mode := XLG.SFuncM; x.type := XLB.intType;
          IF (XLS.Equal(XLS.id, "Deschide") OR XLS.Equal(XLS.id, "Open")) THEN code := 70; x.type := XLB.boolType
          ELSIF (XLS.Equal(XLS.id, "Latime") OR XLS.Equal(XLS.id, "Width")) THEN code := 71
          ELSIF (XLS.Equal(XLS.id, "Inaltime") OR XLS.Equal(XLS.id, "Height")) THEN code := 72
          ELSIF (XLS.Equal(XLS.id, "Citeste") OR XLS.Equal(XLS.id, "Read")) THEN code := 73
          ELSIF (XLS.Equal(XLS.id, "Deschis") OR XLS.Equal(XLS.id, "IsOpen")) THEN code := 74; x.type := XLB.boolType
          ELSE x.mode := XLG.SProcM; x.type := XLB.noType;
            IF (XLS.Equal(XLS.id, "Pune") OR XLS.Equal(XLS.id, "Put")) THEN code := 75
            ELSIF (XLS.Equal(XLS.id, "Umple") OR XLS.Equal(XLS.id, "Fill")) THEN code := 76
            ELSIF (XLS.Equal(XLS.id, "Arata") OR XLS.Equal(XLS.id, "Show")) THEN code := 77
            ELSIF (XLS.Equal(XLS.id, "Nota") OR XLS.Equal(XLS.id, "Note")) THEN code := 78
            END
          END
        ELSIF m.val = 7 THEN (* SYSTEM, OLLX 11: the memory and the ports, for bare-metal drivers (x86_64) *)
          x.mode := XLG.SFuncM; x.type := XLB.intType;
          IF XLS.Equal(XLS.id, "GET8") THEN code := 80
          ELSIF XLS.Equal(XLS.id, "GET16") THEN code := 81
          ELSIF XLS.Equal(XLS.id, "GET32") THEN code := 82
          ELSIF XLS.Equal(XLS.id, "ADR") THEN code := 83
          ELSIF XLS.Equal(XLS.id, "IN8") THEN code := 84
          ELSIF XLS.Equal(XLS.id, "IN16") THEN code := 85
          ELSIF XLS.Equal(XLS.id, "IN32") THEN code := 86
          ELSE x.mode := XLG.SProcM; x.type := XLB.noType;
            IF XLS.Equal(XLS.id, "PUT8") THEN code := 87
            ELSIF XLS.Equal(XLS.id, "PUT16") THEN code := 88
            ELSIF XLS.Equal(XLS.id, "PUT32") THEN code := 89
            ELSIF XLS.Equal(XLS.id, "OUT8") THEN code := 90
            ELSIF XLS.Equal(XLS.id, "OUT16") THEN code := 91
            ELSIF XLS.Equal(XLS.id, "OUT32") THEN code := 92
            END
          END
        ELSIF m.val = 5 THEN (* Net, v8: TCP only on 127.0.0.1, the bridge to the Eula apps *)
          x.mode := XLG.SFuncM; x.type := XLB.intType;
          IF (XLS.Equal(XLS.id, "Asculta") OR XLS.Equal(XLS.id, "Listen")) THEN code := 60
          ELSIF (XLS.Equal(XLS.id, "Accepta") OR XLS.Equal(XLS.id, "Accept")) THEN code := 61
          ELSIF (XLS.Equal(XLS.id, "Citeste") OR XLS.Equal(XLS.id, "Read")) THEN code := 62
          ELSIF (XLS.Equal(XLS.id, "AscultaToti") OR XLS.Equal(XLS.id, "ListenAll")) THEN code := 66   (* v14: every network, not only 127.0.0.1 *)
          ELSIF (XLS.Equal(XLS.id, "Gata") OR XLS.Equal(XLS.id, "Ready")) THEN code := 67   (* v14: 1 = Accept / Read will not wait *)
          ELSE x.mode := XLG.SProcM; x.type := XLB.noType;
            IF (XLS.Equal(XLS.id, "Scrie") OR XLS.Equal(XLS.id, "Write")) THEN code := 63
            ELSIF (XLS.Equal(XLS.id, "Trimite") OR XLS.Equal(XLS.id, "Send")) THEN code := 64
            ELSIF (XLS.Equal(XLS.id, "Inchide") OR XLS.Equal(XLS.id, "Close")) THEN code := 65
            END
          END
        ELSE (* Math *)
          IF XLS.Equal(XLS.id, "sqrt") THEN code := 30
          ELSIF XLS.Equal(XLS.id, "sin") THEN code := 31
          ELSIF XLS.Equal(XLS.id, "cos") THEN code := 32
          ELSIF XLS.Equal(XLS.id, "exp") THEN code := 33
          ELSIF XLS.Equal(XLS.id, "ln") THEN code := 34
          ELSIF XLS.Equal(XLS.id, "power") THEN code := 35
          END;
          x.mode := XLG.SFuncM; x.type := XLB.realType
        END;
        IF code = 0 THEN XLS.Mark("unknown procedure in module") END;
        x.a := code; XLS.Get(sym)
      END
    END
  END Member;

  PROCEDURE Qualified(m: XLB.Object): XLB.Object; (* Module.name, after reading Module *)
    VAR obj: XLB.Object; msg: XLS.Msg;
  BEGIN obj := NIL;
    IF sym # XLS.period THEN XLS.Mark("missing . after the module name")
    ELSE XLS.Get(sym);
      IF sym = XLS.ident THEN
        obj := XLM.This(m.val - 10, XLS.id);
        IF obj = NIL THEN Concat("not exported: ", XLS.id, msg); XLS.Mark(msg) END;
        XLS.Get(sym)
      ELSE XLS.Mark("missing name")
      END
    END
    RETURN obj
  END Qualified;

  PROCEDURE TypeName(): XLB.Object; (* a type name (and Module.Type) *)
    VAR obj: XLB.Object;
  BEGIN obj := NIL;
    IF sym = XLS.ident THEN
      obj := XLB.thisObj(XLS.id); XLS.Get(sym);
      IF (obj # NIL) & (obj.class = XLB.Mod) & (obj.val >= 10) THEN obj := Qualified(obj) END;
      IF (obj = NIL) OR (obj.class # XLB.Typ) THEN XLS.Mark("a type expected"); obj := NIL END
    ELSE XLS.Mark("a type expected")
    END
    RETURN obj
  END TypeName;

  PROCEDURE designator(VAR x: XLG.Item);
    VAR obj, f: XLB.Object; y: XLG.Item; msg: XLS.Msg;
  BEGIN
    obj := XLB.thisObj(XLS.id); XLS.Get(sym);
    IF (obj # NIL) & (obj.class = XLB.Mod) & (obj.val >= 10) THEN obj := Qualified(obj) END;
    IF obj = NIL THEN
      Concat("undeclared: ", XLS.id, msg); XLS.Mark(msg);
      XLG.MakeConst(x, XLB.intType, 0)
    ELSIF obj.class = XLB.Mod THEN Member(x, obj)
    ELSE XLG.MakeItem(x, obj, level);
      WHILE (sym = XLS.lbrak) OR (sym = XLS.period) OR (sym = XLS.arrow)
        OR (sym = XLS.lparen) & (x.type.form = XLB.Pointer) & (x.mode # XLG.ProcM) DO
        IF sym = XLS.arrow THEN XLS.Get(sym); XLG.Deref(x)
        ELSIF sym = XLS.lparen THEN XLS.Get(sym); (* the type guard: p(T) *)
          f := TypeName();
          IF f # NIL THEN
            IF f.type.form = XLB.Pointer THEN XLG.TypeTest(x, f.type.base, TRUE); x.type := f.type
            ELSE XLS.Mark("the guard p(T) needs a POINTER type")
            END
          END;
          Check(XLS.rparen, "missing )")
        ELSIF sym = XLS.lbrak THEN
          REPEAT XLS.Get(sym); expression(y); XLG.Index(x, y) UNTIL sym # XLS.comma;
          Check(XLS.rbrak, "missing ]")
        ELSE XLS.Get(sym);
          IF (sym = XLS.ident) & (x.type.form = XLB.Pointer) THEN XLG.Deref(x) END;
          IF sym = XLS.ident THEN
            IF (x.mode = XLG.Var) & (x.type.form = XLB.Record) THEN
              f := XLB.thisField(x.type, XLS.id);
              IF f # NIL THEN XLG.Field(x, f)
              ELSE Concat("undefined field: ", XLS.id, msg); XLS.Mark(msg)
              END
            ELSE XLS.Mark("not a record")
            END;
            XLS.Get(sym)
          ELSE XLS.Mark("missing field name")
          END
        END
      END;
    END
  END designator;

  (* ---------- calls ---------- *)

  PROCEDURE ProcCall(VAR x: XLG.Item);
    VAR args: ARRAY MaxPar OF XLG.Item; n: INTEGER; par: XLB.Object; y: XLG.Item;
  BEGIN n := 0; par := x.type.dsc;
    IF sym = XLS.lparen THEN XLS.Get(sym);
      IF sym # XLS.rparen THEN
        REPEAT
          IF n > 0 THEN XLS.Get(sym) END;
          IF (n < x.type.nofpar) & (n < MaxPar) THEN
            expression(args[n]); XLG.Param(args[n], par); par := par.next
          ELSE expression(y)
          END;
          INC(n)
        UNTIL sym # XLS.comma
      END;
      Check(XLS.rparen, "missing )")
    END;
    IF n # x.type.nofpar THEN XLS.Mark("wrong number of arguments")
    ELSE XLG.Call(x, args, n)
    END
  END ProcCall;

  PROCEDURE StandFunc(VAR x: XLG.Item);
    VAR code: INTEGER; y: XLG.Item;
  BEGIN code := x.a; XLG.MakeConst(y, XLB.intType, 0);
    IF sym = XLS.lparen THEN XLS.Get(sym);
      IF sym # XLS.rparen THEN expression(x);
        IF sym = XLS.comma THEN XLS.Get(sym); expression(y) END
      ELSIF (code # 40) & (code # 51) & (code # 70) & (code # 71) & (code # 72) & (code # 74) THEN XLS.Mark("missing argument")
      END;
      Check(XLS.rparen, "missing )");
      IF (code >= 80) & (code <= 86) THEN XLG.SystemFunc(code, x) ELSE XLG.StdFunc(code, x, y) END
    ELSE XLS.Mark("missing (")
    END
  END StandFunc;

  PROCEDURE StandProc(VAR x: XLG.Item);
    VAR code, n: INTEGER; y, z: XLG.Item;
  BEGIN code := x.a; XLG.MakeConst(y, XLB.intType, 1); XLG.MakeConst(z, XLB.intType, 0); n := 0;
    IF sym = XLS.lparen THEN XLS.Get(sym);
      IF sym # XLS.rparen THEN
        expression(x); n := 1;
        IF sym = XLS.comma THEN XLS.Get(sym); expression(y); n := 2;
          IF sym = XLS.comma THEN XLS.Get(sym); expression(z); n := 3 END
        END
      END;
      Check(XLS.rparen, "missing )")
    ELSIF (code # 24) & (code # 25) & (code # 26) & (code # 44) & (code # 77) THEN XLS.Mark("missing (")
    END;
    IF ((code = 20) OR (code = 21)) & (n # 2) THEN XLS.Mark("Out.Int/Out.Real need two arguments: value and width")
    ELSIF (code = 48) & (n # 2) THEN XLS.Mark("File.Write needs the handle and the byte")
    ELSIF (code = 63) & (n # 2) THEN XLS.Mark("Net.Write needs the connection and the byte")
    ELSIF (code = 75) & (n # 3) THEN XLS.Mark("Screen.Put needs x, y and the color")
    ELSIF (code = 78) & (n # 3) THEN XLS.Mark("Screen.Note needs the frequency (Hz), the duration (ms) and the volume (0..100)")
    ELSIF (code = 77) & (n # 0) THEN XLS.Mark("Screen.Show has no arguments")
    ELSIF (code >= 87) & (code <= 92) & (n # 2) THEN XLS.Mark("SYSTEM.PUT/OUT need the address (or the port) and the value")
    ELSIF (code >= 87) & (code <= 92) THEN XLG.SystemProc(code, x, y)
    ELSIF (n = 3) & (code # 75) & (code # 78) THEN XLS.Mark("too many arguments")
    ELSIF ((code = 3) OR (code = 4) OR (code = 22) OR (code = 23) OR (code >= 41) & (code <= 43) OR (code >= 49) & (code <= 67) & (code # 63) OR (code = 76)) & (n # 1) THEN XLS.Mark("a single argument expected")
    ELSIF ((code = 1) OR (code = 2)) & (n = 0) THEN XLS.Mark("missing variable")
    ELSIF ((code = 5) OR (code = 6)) & (n # 2) THEN XLS.Mark("INCL/EXCL need the variable and the element")
    ELSIF code = 5 THEN XLG.Include(TRUE, x, y)
    ELSIF code = 6 THEN XLG.Include(FALSE, x, y)
    ELSIF code = 1 THEN XLG.Increment(TRUE, x, y)
    ELSIF code = 2 THEN XLG.Increment(FALSE, x, y)
    ELSIF code = 3 THEN XLG.Assert(x)
    ELSIF code = 4 THEN XLG.NewP(x)
    ELSIF (code >= 20) & (code <= 24) OR (code = 26) THEN XLG.OutProc(code, x, y)
    ELSIF (code >= 41) & (code <= 50) OR (code >= 63) & (code <= 65) THEN XLG.SysProc(code, x, y)
    ELSIF (code >= 75) & (code <= 78) THEN XLG.ScreenProc(code, x, y, z)
    END
  END StandProc;

  (* ---------- expressions ---------- *)

  PROCEDURE factor(VAR x: XLG.Item);
    VAR lo, hi: XLG.Item; mai: BOOLEAN;
  BEGIN
    IF sym = XLS.ident THEN designator(x);
      IF x.mode = XLG.SFuncM THEN StandFunc(x)
      ELSIF ((x.mode = XLG.ProcM) OR (x.type.form = XLB.Proc0)) & (sym = XLS.lparen) THEN
        IF x.type.base.form = XLB.NoTyp THEN XLS.Mark("the procedure returns no value") END;
        ProcCall(x)
      ELSIF (x.mode = XLG.Typ) OR (x.mode = XLG.SProcM) THEN
        XLS.Mark("not a value"); XLG.MakeConst(x, XLB.intType, 0)
      END
    ELSIF sym = XLS.int THEN XLG.MakeConst(x, XLB.intType, XLS.ival); XLS.Get(sym)
    ELSIF sym = XLS.real THEN XLG.MakeReal(x, XLS.rv); XLS.Get(sym)
    ELSIF sym = XLS.char THEN XLG.MakeConst(x, XLB.charType, XLS.ival); XLS.Get(sym)
    ELSIF sym = XLS.string THEN XLG.MakeString(x, XLS.str, XLS.slen); XLS.Get(sym)
    ELSIF sym = XLS.nil THEN XLG.MakeConst(x, XLB.nilType, 0); XLS.Get(sym)
    ELSIF sym = XLS.true THEN XLG.MakeConst(x, XLB.boolType, 1); XLS.Get(sym)
    ELSIF sym = XLS.false THEN XLG.MakeConst(x, XLB.boolType, 0); XLS.Get(sym)
    ELSIF sym = XLS.lparen THEN XLS.Get(sym); expression(x); Check(XLS.rparen, "missing )")
    ELSIF sym = XLS.lbrace THEN XLS.Get(sym); XLG.MakeConst(x, XLB.setType, 0);
      IF sym # XLS.rbrace THEN
        mai := TRUE;
        WHILE mai DO
          expression(lo);
          IF sym = XLS.upto THEN XLS.Get(sym); expression(hi); XLG.SetElem(x, lo, hi, TRUE)
          ELSE XLG.SetElem(x, lo, hi, FALSE)
          END;
          IF sym = XLS.comma THEN XLS.Get(sym) ELSE mai := FALSE END
        END
      END;
      Check(XLS.rbrace, "missing }")
    ELSIF sym = XLS.not THEN XLS.Get(sym); factor(x); XLG.Not(x)
    ELSE XLS.Mark("bad factor"); XLG.MakeConst(x, XLB.intType, 0);
      IF sym # XLS.eot THEN XLS.Get(sym) END
    END
  END factor;

  PROCEDURE term(VAR x: XLG.Item);
    VAR y: XLG.Item; op: INTEGER;
  BEGIN factor(x);
    WHILE (sym >= XLS.times) & (sym <= XLS.and) DO
      op := sym; XLS.Get(sym);
      IF op = XLS.and THEN XLG.And1(x); factor(y); XLG.And2(x, y)
      ELSE factor(y); XLG.MulOp(op, x, y)
      END
    END
  END term;

  PROCEDURE SimpleExpression(VAR x: XLG.Item);
    VAR y: XLG.Item; op: INTEGER;
  BEGIN
    IF sym = XLS.minus THEN XLS.Get(sym); term(x); XLG.Neg(x)
    ELSIF sym = XLS.plus THEN XLS.Get(sym); term(x)
    ELSE term(x)
    END;
    WHILE (sym >= XLS.plus) & (sym <= XLS.or) DO
      op := sym; XLS.Get(sym);
      IF op = XLS.or THEN XLG.Or1(x); term(y); XLG.Or2(x, y)
      ELSE term(y); XLG.AddOp(op, x, y)
      END
    END
  END SimpleExpression;

  PROCEDURE expression0(VAR x: XLG.Item);
    VAR y: XLG.Item; op: INTEGER; obj: XLB.Object;
  BEGIN SimpleExpression(x);
    IF (sym >= XLS.eql) & (sym <= XLS.geq) THEN
      op := sym; XLS.Get(sym); SimpleExpression(y); XLG.Relation(op, x, y)
    ELSIF sym = XLS.in THEN XLS.Get(sym); SimpleExpression(y); XLG.In(x, y)
    ELSIF sym = XLS.is THEN XLS.Get(sym); obj := TypeName();
      IF obj # NIL THEN
        IF obj.type.form = XLB.Pointer THEN XLG.TypeTest(x, obj.type.base, FALSE)
        ELSE XLG.TypeTest(x, obj.type, FALSE)
        END
      ELSE XLG.MakeConst(x, XLB.boolType, 0)
      END
    END
  END expression0;

  (* ---------- statements ---------- *)

  PROCEDURE CaseLabelConst(VAR v: INTEGER);
    VAR x: XLG.Item;
  BEGIN expression(x); XLG.StrToChar(x);
    IF (x.mode # XLG.Const) OR ~((x.type.form = XLB.Int) OR (x.type.form = XLB.Char)) THEN
      XLS.Mark("a CASE label must be an INTEGER or CHAR constant"); v := 0
    ELSE v := x.a
    END
  END CaseLabelConst;

  PROCEDURE CaseStat;
    VAR x, c: XLG.Item; e, t, f, lo, hi: INTEGER; first: BOOLEAN;
  BEGIN
    expression(x); XLG.StrToChar(x);
    IF (x.type.form # XLB.Int) & (x.type.form # XLB.Char) THEN XLS.Mark("CASE needs INTEGER or CHAR") END;
    XLG.load(x); e := XLG.NewLab();
    Check(XLS.of, "missing OF");
    REPEAT
      IF sym = XLS.bar THEN XLS.Get(sym) END;
      IF (sym # XLS.bar) & (sym # XLS.else) & (sym # XLS.end) & (sym # XLS.eot) THEN
        first := TRUE;
        REPEAT
          IF ~first THEN XLS.Get(sym) END;
          CaseLabelConst(lo); hi := lo;
          IF sym = XLS.upto THEN XLS.Get(sym); CaseLabelConst(hi) END;
          XLG.CaseLabel(x, c, lo, hi, first); first := FALSE
        UNTIL sym # XLS.comma;
        Check(XLS.colon, "missing :");
        t := XLG.NewLab(); f := XLG.NewLab();
        XLG.CondBr(c, t, f); XLG.PutLab(t); StatSeq; XLG.Br(e); XLG.PutLab(f)
      END
    UNTIL sym # XLS.bar;
    IF sym = XLS.else THEN XLS.Get(sym); StatSeq ELSE XLG.CaseFail END;
    XLG.Br(e); XLG.PutLab(e);
    Check(XLS.end, "missing END")
  END CaseStat;

  PROCEDURE StatSequence;
    VAR x, y, v, lim, st: XLG.Item; obj: XLB.Object;
      t, f, e, head, body, step: INTEGER; more: BOOLEAN;
  BEGIN
    REPEAT
      IF sym = XLS.ident THEN designator(x);
        IF sym = XLS.becomes THEN XLS.Get(sym); expression(y); XLG.Store(x, y)
        ELSIF sym = XLS.eql THEN XLS.Mark("assignment is written :="); XLS.Get(sym); expression(y)
        ELSIF (x.mode = XLG.ProcM) OR (x.mode = XLG.Var) & (x.type.form = XLB.Proc0) THEN
          IF x.type.base.form # XLB.NoTyp THEN XLS.Mark("a function is used in an expression") END;
          ProcCall(x)
        ELSIF x.mode = XLG.SProcM THEN StandProc(x)
        ELSE XLS.Mark("bad statement")
        END
      ELSIF sym = XLS.if THEN XLS.Get(sym);
        e := XLG.NewLab();
        expression(x); t := XLG.NewLab(); f := XLG.NewLab();
        XLG.CondBr(x, t, f); Check(XLS.then, "missing THEN");
        XLG.PutLab(t); StatSequence; XLG.Br(e); XLG.PutLab(f);
        WHILE sym = XLS.elsif DO XLS.Get(sym);
          expression(x); t := XLG.NewLab(); f := XLG.NewLab();
          XLG.CondBr(x, t, f); Check(XLS.then, "missing THEN");
          XLG.PutLab(t); StatSequence; XLG.Br(e); XLG.PutLab(f)
        END;
        IF sym = XLS.else THEN XLS.Get(sym); StatSequence END;
        XLG.Br(e); XLG.PutLab(e);
        Check(XLS.end, "missing END")
      ELSIF sym = XLS.while THEN XLS.Get(sym);
        head := XLG.NewLab(); XLG.Br(head); XLG.PutLab(head);
        expression(x); body := XLG.NewLab(); f := XLG.NewLab();
        XLG.CondBr(x, body, f); Check(XLS.do, "missing DO");
        XLG.PutLab(body); StatSequence; XLG.Br(head); XLG.PutLab(f);
        WHILE sym = XLS.elsif DO XLS.Get(sym);
          expression(x); body := XLG.NewLab(); f := XLG.NewLab();
          XLG.CondBr(x, body, f); Check(XLS.do, "missing DO");
          XLG.PutLab(body); StatSequence; XLG.Br(head); XLG.PutLab(f)
        END;
        Check(XLS.end, "missing END")
      ELSIF sym = XLS.repeat THEN XLS.Get(sym);
        body := XLG.NewLab(); XLG.Br(body); XLG.PutLab(body);
        StatSequence;
        IF sym = XLS.until THEN XLS.Get(sym);
          expression(x); f := XLG.NewLab(); XLG.CondBr(x, f, body); XLG.PutLab(f)
        ELSE XLS.Mark("missing UNTIL")
        END
      ELSIF sym = XLS.for THEN XLS.Get(sym);
        IF sym = XLS.ident THEN
          obj := XLB.thisObj(XLS.id); XLS.Get(sym);
          IF (obj = NIL) OR ((obj.class # XLB.Var) & (obj.class # XLB.Par)) OR (obj.type.form # XLB.Int) THEN
            XLS.Mark("FOR needs an INTEGER variable"); XLG.MakeConst(v, XLB.intType, 0)
          ELSE XLG.MakeItem(v, obj, level)
          END;
          Check(XLS.becomes, "missing :=");
          expression(y); x := v; XLG.Store(x, y);
          Check(XLS.to, "missing TO"); expression(lim);
          IF lim.type.form # XLB.Int THEN XLS.Mark("the limit must be INTEGER") END;
          XLG.load(lim);
          step := 1;
          IF sym = XLS.by THEN XLS.Get(sym); expression(st);
            IF (st.mode # XLG.Const) OR (st.type.form # XLB.Int) OR (st.a = 0) THEN
              XLS.Mark("the BY step must be a non-zero constant")
            ELSE step := st.a
            END
          END;
          Check(XLS.do, "missing DO");
          head := XLG.NewLab(); body := XLG.NewLab(); f := XLG.NewLab();
          XLG.Br(head); XLG.PutLab(head);
          x := v; XLG.ForTest(x, lim, step, body, f);
          XLG.PutLab(body); StatSequence;
          x := v; XLG.MakeConst(st, XLB.intType, step); XLG.Increment(TRUE, x, st);
          XLG.Br(head); XLG.PutLab(f);
          Check(XLS.end, "missing END")
        ELSE XLS.Mark("missing FOR variable")
        END
      ELSIF sym = XLS.case THEN XLS.Get(sym); CaseStat
      END;
      more := sym = XLS.semicolon;
      IF more THEN XLS.Get(sym)
      ELSIF (sym = XLS.ident) OR (sym = XLS.if) OR (sym = XLS.while) OR (sym = XLS.repeat) OR (sym = XLS.for) THEN
        XLS.Mark("missing ;"); more := TRUE
      END
    UNTIL ~more
  END StatSequence;

  (* ---------- declarations ---------- *)

  PROCEDURE IdentList(class: INTEGER; VAR first: XLB.Object);
    VAR obj: XLB.Object;
  BEGIN first := NIL;
    IF sym = XLS.ident THEN
      XLB.NewObj(first, XLS.id, class); XLS.Get(sym); ExportMark; first.exp := expFlag;
      WHILE sym = XLS.comma DO XLS.Get(sym);
        IF sym = XLS.ident THEN XLB.NewObj(obj, XLS.id, class); XLS.Get(sym); ExportMark; obj.exp := expFlag
        ELSE XLS.Mark("missing name")
        END
      END
    ELSE XLS.Mark("missing name")
    END
  END IdentList;

  PROCEDURE ArrayType(VAR t: XLB.Type);
    VAR x: XLG.Item;
  BEGIN expression(x);
    t := XLB.NewType(XLB.Array);
    IF (x.mode # XLG.Const) OR (x.type.form # XLB.Int) OR (x.a <= 0) THEN
      XLS.Mark("the array length must be a positive constant"); t.len := 1
    ELSE t.len := x.a
    END;
    IF sym = XLS.comma THEN XLS.Get(sym); ArrayType(t.base)
    ELSE Check(XLS.of, "missing OF"); Type(t.base)
    END
  END ArrayType;

  PROCEDURE Type0(VAR t: XLB.Type);
    VAR obj, first, f: XLB.Object; ft: XLB.Type; n: INTEGER; msg: XLS.Msg;
  BEGIN t := XLB.intType;
    IF sym = XLS.ident THEN
      obj := XLB.thisObj(XLS.id); XLS.Get(sym);
      IF (obj # NIL) & (obj.class = XLB.Mod) & (obj.val >= 10) THEN obj := Qualified(obj) END;
      IF (obj # NIL) & (obj.class = XLB.Typ) THEN t := obj.type
      ELSE Concat("not a type: ", XLS.id, msg); XLS.Mark(msg)
      END
    ELSIF sym = XLS.array THEN XLS.Get(sym);
      IF sym = XLS.of THEN XLS.Mark("open arrays are not in v1 yet") END;
      ArrayType(t)
    ELSIF sym = XLS.record THEN XLS.Get(sym);
      t := XLB.NewType(XLB.Record);
      XLB.OpenScope;
      IF sym = XLS.lparen THEN XLS.Get(sym); (* RECORD (Base): the fields of the base come first *)
        obj := TypeName();
        IF obj # NIL THEN
          ft := obj.type;
          IF (ft.form = XLB.Pointer) & (ft.base # NIL) THEN ft := ft.base END;
          IF ft.form # XLB.Record THEN XLS.Mark("the base must be a record")
          ELSIF XLG.Level(ft) + 1 >= XLG.MaxExt THEN XLS.Mark("extension too deep")
          ELSE t.base := ft; f := ft.dsc;
            WHILE f # NIL DO XLB.NewObj(first, f.name, XLB.Fld); first.type := f.type; first.exp := f.exp; f := f.next END
          END
        END;
        Check(XLS.rparen, "missing )")
      END;
      WHILE sym = XLS.ident DO
        IdentList(XLB.Fld, first); Check(XLS.colon, "missing :"); Type(ft);
        f := first; WHILE f # NIL DO f.type := ft; f := f.next END;
        IF sym = XLS.semicolon THEN XLS.Get(sym)
        ELSIF sym # XLS.end THEN XLS.Mark("missing ;")
        END
      END;
      t.dsc := XLB.topScope.next; XLB.CloseScope;
      f := t.dsc; n := 0; WHILE f # NIL DO f.val := n; INC(n); f := f.next END;
      Check(XLS.end, "missing END")
    ELSIF sym = XLS.procedure THEN XLS.Get(sym); (* procedure type *)
      t := XLB.NewType(XLB.Proc0); t.base := XLB.noType;
      XLB.OpenScope; FormalPars(t); t.dsc := XLB.topScope.next; XLB.CloseScope
    ELSIF sym = XLS.pointer THEN XLS.Get(sym);
      Check(XLS.to, "missing TO");
      t := XLB.NewType(XLB.Pointer);
      IF sym = XLS.ident THEN
        obj := XLB.thisObj(XLS.id);
        IF (obj # NIL) & (obj.class = XLB.Mod) & (obj.val >= 10) THEN (* POINTER TO Module.Type *)
          XLS.Get(sym); obj := Qualified(obj);
          IF (obj # NIL) & (obj.class = XLB.Typ) & (obj.type.form = XLB.Record) THEN t.base := obj.type
          ELSE XLS.Mark("POINTER TO needs a RECORD")
          END
        ELSE
          IF obj = NIL THEN (* declared further down *)
            IF npend < 64 THEN pendTyp[npend] := t; pendId[npend] := XLS.id; INC(npend) END
          ELSIF (obj.class = XLB.Typ) & (obj.type.form = XLB.Record) THEN t.base := obj.type
          ELSE XLS.Mark("POINTER TO needs a RECORD")
          END;
          XLS.Get(sym)
        END
      ELSIF sym = XLS.record THEN Type(ft); t.base := ft
      ELSE XLS.Mark("POINTER TO needs a RECORD")
      END
    ELSE XLS.Mark("bad type")
    END
  END Type0;

  PROCEDURE FPSection(ptype: XLB.Type);
    VAR first, p: XLB.Object; cl: INTEGER; t: XLB.Type;
  BEGIN
    IF sym = XLS.var THEN cl := XLB.Par; XLS.Get(sym) ELSE cl := XLB.Var END;
    IdentList(cl, first); Check(XLS.colon, "missing :");
    IF sym = XLS.array THEN XLS.Get(sym);
      IF sym = XLS.of THEN XLS.Get(sym); (* open array: ARRAY OF T *)
        t := XLB.NewType(XLB.Array); t.len := -1;
        IF sym = XLS.array THEN XLS.Mark("only one open dimension (ARRAY OF T)") END;
        Type(t.base)
      ELSE ArrayType(t)
      END
    ELSE Type(t)
    END;
    p := first;
    WHILE p # NIL DO
      p.type := t; p.lev := level;
      IF (cl = XLB.Var) & XLG.IsStruct(t) THEN p.rdo := TRUE END;
      XLG.ParamName(p); INC(ptype.nofpar); p := p.next
    END
  END FPSection;

  PROCEDURE ResolvePointers;
    VAR i: INTEGER; obj: XLB.Object; msg: XLS.Msg;
  BEGIN
    FOR i := 0 TO npend - 1 DO
      obj := XLB.thisObj(pendId[i]);
      IF (obj # NIL) & (obj.class = XLB.Typ) & (obj.type.form = XLB.Record) THEN pendTyp[i].base := obj.type
      ELSE Concat("POINTER TO undeclared type: ", pendId[i], msg); XLS.Mark(msg)
      END
    END;
    npend := 0
  END ResolvePointers;

  PROCEDURE Declarations;
    VAR obj, first: XLB.Object; x: XLG.Item; t: XLB.Type; id: XLS.Ident; exp: BOOLEAN;
  BEGIN
    IF sym = XLS.const THEN XLS.Get(sym);
      WHILE sym = XLS.ident DO
        id := XLS.id; XLS.Get(sym); ExportMark;
        Check(XLS.eql, "missing =");
        exp := expFlag; expression(x);
        XLB.NewObj(obj, id, XLB.Const); obj.lev := level; obj.exp := exp;
        IF x.mode = XLG.Str THEN
          t := XLB.NewType(XLB.String); t.len := x.b; obj.type := t; obj.val := x.a
        ELSIF x.mode = XLG.Const THEN obj.type := x.type; obj.val := x.a; obj.rv := x.r
        ELSE XLS.Mark("the expression is not constant"); obj.type := XLB.intType
        END;
        Check(XLS.semicolon, "missing ;")
      END
    END;
    IF sym = XLS.type THEN XLS.Get(sym);
      WHILE sym = XLS.ident DO
        id := XLS.id; XLS.Get(sym); ExportMark;
        Check(XLS.eql, "missing =");
        exp := expFlag; Type(t); XLB.NewObj(obj, id, XLB.Typ); obj.type := t; obj.lev := level; obj.exp := exp;
        IF level = 0 THEN XLM.SetKey(t, id) END;
        Check(XLS.semicolon, "missing ;")
      END;
      ResolvePointers
    END;
    IF sym = XLS.var THEN XLS.Get(sym);
      WHILE sym = XLS.ident DO
        IdentList(XLB.Var, first); Check(XLS.colon, "missing :"); Type(t);
        obj := first;
        WHILE obj # NIL DO
          obj.type := t; obj.lev := level;
          IF level = 0 THEN XLG.GlobalVar(obj) ELSE XLG.LocalVar(obj) END;
          obj := obj.next
        END;
        Check(XLS.semicolon, "missing ;")
      END
    END;
    WHILE sym = XLS.procedure DO ProcDecl; Check(XLS.semicolon, "missing ;") END
  END Declarations;

  PROCEDURE FormalParams(ptype: XLB.Type);
    VAR obj: XLB.Object;
  BEGIN
      IF sym = XLS.lparen THEN XLS.Get(sym);
      IF sym # XLS.rparen THEN
        FPSection(ptype);
        WHILE sym = XLS.semicolon DO XLS.Get(sym); FPSection(ptype) END
      END;
      Check(XLS.rparen, "missing )");
      IF sym = XLS.colon THEN XLS.Get(sym);
        IF sym = XLS.ident THEN
          obj := XLB.thisObj(XLS.id); XLS.Get(sym);
          IF (obj # NIL) & (obj.class = XLB.Mod) & (obj.val >= 10) THEN obj := Qualified(obj) END;
          IF (obj # NIL) & (obj.class = XLB.Typ) & ((obj.type.form <= XLB.Set) OR (obj.type.form = XLB.Pointer) OR (obj.type.form = XLB.Proc0)) THEN ptype.base := obj.type
          ELSE XLS.Mark("the result must be a basic type or a pointer")
          END
        ELSE XLS.Mark("missing result type")
        END
      END
    END;
  END FormalParams;

  PROCEDURE ProcDecl0;
    VAR proc: XLB.Object; ptype: XLB.Type; x: XLG.Item; id: XLS.Ident;
  BEGIN XLS.Get(sym);
    IF sym = XLS.ident THEN
      id := XLS.id; XLB.NewObj(proc, id, XLB.Proc); XLS.Get(sym); ExportMark; proc.exp := expFlag;
      ptype := XLB.NewType(XLB.Proc0); ptype.base := XLB.noType; proc.type := ptype;
      proc.lev := level; XLG.ProcName(proc, level);
      INC(level); XLB.OpenScope;
      FormalParams(ptype);
      ptype.dsc := XLB.topScope.next;
      Check(XLS.semicolon, "missing ;");
      Declarations;
      XLG.Enter(proc, XLB.topScope.next);
      IF sym = XLS.begin THEN XLS.Get(sym); StatSequence END;
      IF sym = XLS.return THEN XLS.Get(sym); expression(x);
        IF ptype.base = XLB.noType THEN XLS.Mark("a procedure without a result has no RETURN")
        ELSE XLG.Return(x, ptype.base)
        END;
        XLG.Exit(FALSE)
      ELSE
        IF ptype.base # XLB.noType THEN XLS.Mark("missing RETURN") END;
        XLG.Exit(TRUE)
      END;
      Check(XLS.end, "missing END");
      IF sym = XLS.ident THEN
        IF ~XLS.Equal(XLS.id, id) THEN XLS.Mark("the name after END does not match") END;
        XLS.Get(sym)
      ELSE XLS.Mark("missing procedure name after END")
      END;
      XLB.CloseScope; DEC(level)
    ELSE XLS.Mark("missing procedure name")
    END
  END ProcDecl0;

  PROCEDURE Module(isMain: BOOLEAN; smb: ARRAY OF CHAR);
    VAR obj: XLB.Object; modid: XLS.Ident; k: INTEGER;
  BEGIN
    XLS.Get(sym);
    IF sym = XLS.module THEN XLS.Get(sym);
      IF sym = XLS.ident THEN modid := XLS.id; XLS.Get(sym) ELSE modid := "M"; XLS.Mark("missing module name") END;
      XLG.Open(modid); XLM.Init(modid);
      Check(XLS.semicolon, "missing ;");
      XLB.OpenScope; level := 0;
      IF sym = XLS.import THEN XLS.Get(sym);
        WHILE sym = XLS.ident DO
          IF XLS.Equal(XLS.id, "Out") THEN XLB.NewObj(obj, XLS.id, XLB.Mod); obj.val := 1
          ELSIF XLS.Equal(XLS.id, "Math") THEN XLB.NewObj(obj, XLS.id, XLB.Mod); obj.val := 2
          ELSIF XLS.Equal(XLS.id, "Ceas") OR XLS.Equal(XLS.id, "Clock") THEN XLB.NewObj(obj, XLS.id, XLB.Mod); obj.val := 3
          ELSIF XLS.Equal(XLS.id, "Fisier") OR XLS.Equal(XLS.id, "File") THEN XLB.NewObj(obj, XLS.id, XLB.Mod); obj.val := 4
          ELSIF XLS.Equal(XLS.id, "Retea") OR XLS.Equal(XLS.id, "Net") THEN XLB.NewObj(obj, XLS.id, XLB.Mod); obj.val := 5
          ELSIF XLS.Equal(XLS.id, "Ecran") OR XLS.Equal(XLS.id, "Screen") THEN XLB.NewObj(obj, XLS.id, XLB.Mod); obj.val := 6
          ELSIF XLS.Equal(XLS.id, "SYSTEM") THEN XLB.NewObj(obj, XLS.id, XLB.Mod); obj.val := 7
          ELSE k := XLM.Import(XLS.id);
            IF k >= 0 THEN XLB.NewObj(obj, XLS.id, XLB.Mod); obj.val := 10 + k END
          END;
          XLS.Get(sym);
          IF sym = XLS.comma THEN XLS.Get(sym) END
        END;
        Check(XLS.semicolon, "missing ;")
      END;
      Declarations;
      XLG.EnterMain;
      IF sym = XLS.begin THEN XLS.Get(sym); StatSequence END;
      XLG.ExitMain(isMain);
      Check(XLS.end, "missing END");
      IF sym = XLS.ident THEN
        IF ~XLS.Equal(XLS.id, modid) THEN XLS.Mark("the name after END does not match") END;
        XLS.Get(sym)
      ELSE XLS.Mark("missing module name after END")
      END;
      IF sym # XLS.period THEN XLS.Mark("missing . at the end") END;
      XLG.Close;
      IF XLS.errcnt = 0 THEN XLM.Export(smb, XLB.topScope.next) END
    ELSE XLS.Mark("the file must start with MODULE")
    END
  END Module;

  (* compiles src into out (.ll) and writes the .smb next to it (what the module exports); isMain = the module with main; returns the number of errors (-1 = cannot open the files) *)
  PROCEDURE Compile*(src, out: ARRAY OF CHAR; isMain: BOOLEAN): INTEGER;
    VAR n, i, k: INTEGER; smb: ARRAY 512 OF CHAR;
  BEGIN
    i := 0; k := -1;
    WHILE (i < LEN(out)) & (out[i] # 0X) & (i < LEN(smb) - 5) DO smb[i] := out[i]; IF out[i] = "." THEN k := i END; INC(i) END;
    IF k < 0 THEN k := i END;
    smb[k] := "."; smb[k + 1] := "s"; smb[k + 2] := "m"; smb[k + 3] := "b"; smb[k + 4] := 0X;
    IF ~XLIO.OpenIn(src) OR ~XLIO.OpenOut(out) THEN n := -1
    ELSE
      XLS.Init; XLB.Init; Module(isMain, smb); XLIO.CloseOut; n := XLS.errcnt;
      IF n > 0 THEN XLIO.Delete(out) END
    END
    RETURN n
  END Compile;

BEGIN
  expression := expression0; Type := Type0; ProcDecl := ProcDecl0; StatSeq := StatSequence; FormalPars := FormalParams; npend := 0; expFlag := FALSE
END XLP.
