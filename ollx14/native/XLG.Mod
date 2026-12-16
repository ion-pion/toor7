MODULE XLG; (* OLL v9 - LLVM IR generator, in text form.
  The place of ORG in Wirth's compiler: instead of RISC5 instructions
  it writes .ll text, which clang turns into native code (ARM64, x86-64, RISC-V...).
  The local variables live in "alloca"; clang -O2 lifts them into registers (mem2reg).
  English edition (OLLX 13, 15.12.2026): English labels and runtime names in the IR too; the code is the same. *)

  IMPORT XLS, XLB, XLIO, XLR, XLM;

  CONST
    (* Item modes *)
    Const* = 1; Var* = 2; Reg* = 3; Str* = 4; Typ* = 5; ProcM* = 6; SProcM* = 7; SFuncM* = 8;
    PoolMax = 160000; StrMaxN = 4000; MaxDesc = 256; MaxExt* = 8;

  TYPE
    Item* = RECORD
      mode*: INTEGER;
      type*: XLB.Type;
      a*, b*, c*: INTEGER;  (* Const: a=value; Reg: a=temp no.; Var: a=address temp if adr="" ; Str: a=string index, b=length; c: mark for arguments / & OR *)
      r*: XLR.Real;         (* real constant, exact *)
      adr*: XLB.LName;      (* named address: @Mod.x, %v.x, %p.x *)
      ln*: XLB.LName;       (* open array: the name of the length, %p.x.len *)
      rdo*: BOOLEAN;
      obj*: XLB.Object
    END;

  VAR
    inFunc*: BOOLEAN;
    curLab*: INTEGER;
    modName: XLS.Ident;
    tmp, lab, nproc, retLab, t0: INTEGER;
    pool: ARRAY PoolMax OF CHAR; npool: INTEGER;
    strStart, strLen, strSize: ARRAY StrMaxN OF INTEGER; nstr: INTEGER;
    hex: ARRAY 17 OF CHAR;
    desc: ARRAY MaxDesc OF XLB.Type; ndesc, nanon: INTEGER;  (* the type descriptors (for IS and guards) *)

  (* ---------- writing text ---------- *)

  PROCEDURE W(s: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0;
    WHILE (i < LEN(s)) & (s[i] # 0X) DO XLIO.Write(s[i]); INC(i) END
  END W;

  PROCEDURE WC(ch: CHAR);
  BEGIN XLIO.Write(ch)
  END WC;

  PROCEDURE WLn;
  BEGIN XLIO.Write(0AX)
  END WLn;

  PROCEDURE WI(n: INTEGER);
    VAR d: ARRAY 24 OF CHAR; i: INTEGER;
  BEGIN
    IF n < -2147483647 THEN W("-2147483648"); n := 0; i := -1 (* -n does not fit in 32 bits *)
    ELSE
      IF n < 0 THEN WC("-"); n := -n END;
      i := 0
    END;
    IF i = 0 THEN
    REPEAT d[i] := CHR(n MOD 10 + 30H); n := n DIV 10; INC(i) UNTIL n = 0;
    REPEAT DEC(i); WC(d[i]) UNTIL i = 0
    END
  END WI;

  PROCEDURE WTemp(n: INTEGER);
  BEGIN W("%t"); WI(n)
  END WTemp;

  PROCEDURE WLab(n: INTEGER);
  BEGIN W("%L"); WI(n)
  END WLab;

  PROCEDURE NewTemp(): INTEGER;
  BEGIN INC(tmp)
    RETURN tmp
  END NewTemp;

  PROCEDURE NewLab*(): INTEGER;
  BEGIN INC(lab)
    RETURN lab
  END NewLab;

  PROCEDURE PutLab*(n: INTEGER);
  BEGIN W("L"); WI(n); WC(":"); WLn; curLab := n
  END PutLab;

  PROCEDURE Br*(n: INTEGER);
  BEGIN W("  br label "); WLab(n); WLn
  END Br;

  (* double constant written exactly, as 16 IEEE-754 hex digits *)
  PROCEDURE PutReal(x: XLR.Real);
    VAR k, j, d, b: INTEGER;
  BEGIN
    W("0x"); WC(hex[x.top DIV 256 MOD 16]); WC(hex[x.top DIV 16 MOD 16]); WC(hex[x.top MOD 16]);
    FOR k := 0 TO 12 DO
      d := 0;
      FOR j := 51 - 4 * k TO 48 - 4 * k BY -1 DO
        IF j >= 26 THEN b := x.hi DIV LSL(1, j - 26) MOD 2 ELSE b := x.lo DIV LSL(1, j) MOD 2 END;
        d := d * 2 + b
      END;
      WC(hex[d])
    END
  END PutReal;

  PROCEDURE PutType*(t: XLB.Type);
    VAR f: XLB.Object;
  BEGIN
    IF (t.form = XLB.Int) OR (t.form = XLB.Set) THEN W("i32")
    ELSIF t.form = XLB.Real THEN W("double")
    ELSIF t.form = XLB.Char THEN W("i8")
    ELSIF t.form = XLB.Bool THEN W("i1")
    ELSIF (t.form = XLB.Pointer) OR (t.form = XLB.NilTyp) OR (t.form = XLB.Proc0) THEN W("ptr")
    ELSIF t.form = XLB.Array THEN W("["); WI(t.len); W(" x "); PutType(t.base); W("]")
    ELSIF t.form = XLB.Record THEN W("{"); f := t.dsc;
      WHILE f # NIL DO PutType(f.type); f := f.next; IF f # NIL THEN W(", ") END END;
      W("}")
    ELSE W("void")
    END
  END PutType;

  PROCEDURE PutVal(VAR x: Item);
  BEGIN
    IF x.mode = Const THEN
      IF x.type.form = XLB.Real THEN PutReal(x.r)
      ELSIF x.type.form = XLB.Bool THEN
        IF x.a # 0 THEN W("true") ELSE W("false") END
      ELSIF (x.type.form = XLB.Pointer) OR (x.type.form = XLB.NilTyp) THEN W("null")
      ELSE WI(x.a)
      END
    ELSIF x.mode = ProcM THEN W(x.obj.lname)  (* procedure used as a value *)
    ELSE WTemp(x.a)
    END
  END PutVal;

  PROCEDURE PutAdr(VAR x: Item);
  BEGIN
    IF x.adr[0] # 0X THEN W(x.adr) ELSE WTemp(x.a) END
  END PutAdr;

  PROCEDURE Append(VAR dst: ARRAY OF CHAR; s: ARRAY OF CHAR);
    VAR i, j: INTEGER;
  BEGIN i := 0;
    WHILE dst[i] # 0X DO INC(i) END;
    j := 0;
    WHILE (j < LEN(s)) & (s[j] # 0X) & (i < LEN(dst) - 1) DO dst[i] := s[j]; INC(i); INC(j) END;
    dst[i] := 0X
  END Append;

  PROCEDURE AppendInt(VAR dst: ARRAY OF CHAR; n: INTEGER);
    VAR d: ARRAY 24 OF CHAR; i, k: INTEGER; s: ARRAY 24 OF CHAR;
  BEGIN i := 0;
    REPEAT d[i] := CHR(n MOD 10 + 30H); n := n DIV 10; INC(i) UNTIL n = 0;
    k := 0; REPEAT DEC(i); s[k] := d[i]; INC(k) UNTIL i = 0;
    s[k] := 0X; Append(dst, s)
  END AppendInt;

  (* ---------- constant strings ---------- *)

  PROCEDURE MakeString*(VAR x: Item; s: ARRAY OF CHAR; len: INTEGER);
    VAR i: INTEGER;
  BEGIN
    IF (nstr < StrMaxN) & (npool + len < PoolMax) THEN
      strStart[nstr] := npool; strLen[nstr] := len; strSize[nstr] := len + 1;
      FOR i := 0 TO len - 1 DO pool[npool] := s[i]; INC(npool) END;
      x.a := nstr; INC(nstr)
    ELSE XLS.Mark("too many strings"); x.a := 0
    END;
    x.mode := Str; x.type := XLB.strType; x.b := len; x.rdo := TRUE
  END MakeString;

  PROCEDURE PutStrBody(id, size: INTEGER); (* c"..." padded with 0X up to size *)
    VAR i, k: INTEGER; ch: CHAR;
  BEGIN W("c"); WC(22X);
    FOR i := 0 TO size - 1 DO
      IF i < strLen[id] THEN ch := pool[strStart[id] + i] ELSE ch := 0X END;
      k := ORD(ch);
      IF (k >= 20H) & (k < 7FH) & (ch # 22X) & (ch # "\") THEN WC(ch)
      ELSE WC("\"); WC(hex[k DIV 16]); WC(hex[k MOD 16])
      END
    END;
    WC(22X)
  END PutStrBody;

  (* string passed to an ARRAY n OF CHAR parameter: a global copy padded with 0X up to n *)
  PROCEDURE PadString(VAR x: Item; size: INTEGER);
  BEGIN
    IF (strSize[x.a] < size) & (nstr < StrMaxN) THEN
      strStart[nstr] := strStart[x.a]; strLen[nstr] := strLen[x.a]; strSize[nstr] := size;
      x.a := nstr; INC(nstr)
    END
  END PadString;

  PROCEDURE StrToChar*(VAR x: Item);
  BEGIN
    IF (x.mode = Str) & (x.b = 1) THEN
      x.mode := Const; x.type := XLB.charType; x.a := ORD(pool[strStart[x.a]])
    END
  END StrToChar;

  (* ---------- types ---------- *)

  (* t is t0 or an extension of it (record) *)
  PROCEDURE IsExt*(t, t0: XLB.Type): BOOLEAN;
  BEGIN WHILE (t # NIL) & (t # t0) DO t := t.base END
    RETURN t = t0
  END IsExt;

  PROCEDURE CompTypes*(t0, t1: XLB.Type): BOOLEAN;
    VAR ok: BOOLEAN; p0, p1: XLB.Object; i: INTEGER;
  BEGIN
    IF t0 = t1 THEN ok := TRUE
    ELSIF (t0.form = t1.form) & (t0.form <= XLB.Set) THEN ok := TRUE
    ELSIF (t0.form = XLB.Array) & (t1.form = XLB.Array) THEN
      ok := (t0.len = t1.len) & CompTypes(t0.base, t1.base)
    ELSIF (t0.form = XLB.Pointer) & (t1.form = XLB.NilTyp) OR (t0.form = XLB.NilTyp) & (t1.form = XLB.Pointer) THEN ok := TRUE
    ELSIF (t0.form = XLB.Pointer) & (t1.form = XLB.Pointer) THEN ok := IsExt(t1.base, t0.base)
    ELSIF (t0.form = XLB.Record) & (t1.form = XLB.Record) THEN ok := IsExt(t1, t0)
    ELSIF (t0.form = XLB.Proc0) & (t1.form = XLB.NilTyp) OR (t0.form = XLB.NilTyp) & (t1.form = XLB.Proc0) THEN ok := TRUE
    ELSIF (t0.form = XLB.Proc0) & (t1.form = XLB.Proc0) THEN (* the same signature *)
      ok := (t0.nofpar = t1.nofpar) & ((t0.base = t1.base) OR (t0.base.form = t1.base.form) & (t0.base.form <= XLB.Set));
      p0 := t0.dsc; p1 := t1.dsc; i := 0;
      WHILE ok & (i < t0.nofpar) DO
        ok := (p0.class = p1.class) & ((p0.type = p1.type) OR CompTypes(p0.type, p1.type)
          & ((p0.type.form # XLB.Array) OR (p0.type.len = p1.type.len)));
        p0 := p0.next; p1 := p1.next; INC(i)
      END
    ELSE ok := FALSE
    END
    RETURN ok
  END CompTypes;

  PROCEDURE IsStruct*(t: XLB.Type): BOOLEAN;
  BEGIN RETURN (t.form = XLB.Array) OR (t.form = XLB.Record)
  END IsStruct;

  (* ---------- Items ---------- *)

  PROCEDURE MakeConst*(VAR x: Item; t: XLB.Type; v: INTEGER);
  BEGIN x.mode := Const; x.type := t; x.a := v; XLR.Zero(x.r, FALSE); x.rdo := TRUE; x.adr[0] := 0X
  END MakeConst;

  PROCEDURE MakeReal*(VAR x: Item; v: XLR.Real);
  BEGIN x.mode := Const; x.type := XLB.realType; x.r := v; x.a := 0; x.rdo := TRUE; x.adr[0] := 0X
  END MakeReal;

  PROCEDURE MakeItem*(VAR x: Item; obj: XLB.Object; curlev: INTEGER);
  BEGIN x.obj := obj; x.type := obj.type; x.rdo := obj.rdo; x.adr[0] := 0X;
    x.a := 0; x.b := 0; x.c := 0;
    IF obj.ext = 1 THEN obj.ext := 2 END;  (* imported and used: I declare it external at the end *)
    IF (obj.class = XLB.Const) & (obj.type.form = XLB.String) THEN
      x.mode := Str; x.a := obj.val; x.b := obj.type.len; x.rdo := TRUE
    ELSIF obj.class = XLB.Const THEN x.mode := Const; x.a := obj.val; x.r := obj.rv
    ELSIF (obj.class = XLB.Var) OR (obj.class = XLB.Par) THEN
      x.mode := Var; x.adr := obj.lname;
      IF (obj.type.form = XLB.Array) & (obj.type.len < 0) THEN x.ln := obj.lname; Append(x.ln, ".len") END;
      IF (obj.lev > 0) & (obj.lev # curlev) THEN XLS.Mark("access to a local variable of another procedure") END
    ELSIF obj.class = XLB.Typ THEN x.mode := Typ
    ELSIF obj.class = XLB.Proc THEN x.mode := ProcM
    ELSIF obj.class = XLB.SProc THEN x.mode := SProcM; x.a := obj.val
    ELSIF obj.class = XLB.SFunc THEN x.mode := SFuncM; x.a := obj.val
    ELSE x.mode := Typ; XLS.Mark("object not allowed here")
    END
  END MakeItem;

  PROCEDURE load*(VAR x: Item);
    VAR t: INTEGER;
  BEGIN
    IF x.mode = Var THEN
      t := NewTemp();
      W("  "); WTemp(t); W(" = load "); PutType(x.type); W(", ptr "); PutAdr(x); WLn;
      x.mode := Reg; x.a := t; x.adr[0] := 0X
    ELSIF x.mode = Str THEN StrToChar(x);
      IF x.mode = Str THEN XLS.Mark("string not allowed here"); MakeConst(x, XLB.intType, 0) END
    ELSIF x.mode = ProcM THEN
      IF x.obj.lev # 0 THEN XLS.Mark("only top-level procedures can be values") END
    ELSIF (x.mode # Const) & (x.mode # Reg) THEN
      XLS.Mark("not a value"); MakeConst(x, XLB.intType, 0)
    END
  END load;

  PROCEDURE Bin(op: ARRAY OF CHAR; VAR x, y: Item; rt: XLB.Type);
    VAR t: INTEGER;
  BEGIN load(x); load(y); t := NewTemp();
    W("  "); WTemp(t); W(" = "); W(op); WC(" "); PutType(x.type); WC(" ");
    PutVal(x); W(", "); PutVal(y); WLn;
    x.mode := Reg; x.a := t; x.type := rt
  END Bin;

  PROCEDURE Conv(op: ARRAY OF CHAR; VAR x: Item; rt: XLB.Type);
    VAR t: INTEGER;
  BEGIN load(x); t := NewTemp();
    W("  "); WTemp(t); W(" = "); W(op); WC(" "); PutType(x.type); WC(" "); PutVal(x);
    W(" to "); PutType(rt); WLn;
    x.mode := Reg; x.a := t; x.type := rt
  END Conv;

  PROCEDURE Intrinsic(name: ARRAY OF CHAR; VAR x: Item);
    VAR t: INTEGER;
  BEGIN load(x); t := NewTemp();
    W("  "); WTemp(t); W(" = call double @llvm."); W(name); W(".f64(double "); PutVal(x); W(")"); WLn;
    x.mode := Reg; x.a := t; x.type := XLB.realType
  END Intrinsic;

  PROCEDURE Trap(VAR c: Item); (* stop if c is true *)
    VAR bad, ok: INTEGER;
  BEGIN bad := NewLab(); ok := NewLab();
    W("  br i1 "); PutVal(c); W(", label "); WLab(bad); W(", label "); WLab(ok); WLn;
    PutLab(bad); W("  call i32 (ptr, ...) @printf(ptr @.fs, ptr @.stopped)"); WLn;
    W("  call i32 @fflush(ptr null)"); WLn;
    W("  call void @llvm.trap()"); WLn; W("  unreachable"); WLn;
    PutLab(ok)
  END Trap;

  (* ---------- expressions ---------- *)

  (* ---------- sets (SET): 32 bits, the constants kept as signed 32-bit INTEGERs. The operations on constants are done bit by bit, so the result is the same on any host (32 or 64 bits). *)

  PROCEDURE Split(v: INTEGER; VAR low, b31: INTEGER); (* v = bits 0..30 (low) + bit 31 *)
  BEGIN
    IF v < 0 THEN b31 := 1; low := v + 2147483647 + 1 ELSE b31 := 0; low := v END
  END Split;

  PROCEDURE Join(low, b31: INTEGER): INTEGER;
  BEGIN IF b31 = 1 THEN low := low - 2147483647 - 1 END
    RETURN low
  END Join;

  (* op: 1 = OR (plus), 2 = AND (times), 3 = EXCLUSIVE OR (slash), 4 = AND NOT (minus) *)
  PROCEDURE SetBits(op, a, b: INTEGER): INTEGER;
    VAR la, ha, lb, hb, i, p, x, y, r: INTEGER;
  BEGIN Split(a, la, ha); Split(b, lb, hb); r := 0; p := 1;
    FOR i := 0 TO 31 DO
      IF i < 31 THEN x := la DIV p MOD 2; y := lb DIV p MOD 2 ELSE x := ha; y := hb END;
      IF op = 1 THEN x := ORD((x = 1) OR (y = 1))
      ELSIF op = 2 THEN x := ORD((x = 1) & (y = 1))
      ELSIF op = 3 THEN x := ORD(x # y)
      ELSE x := ORD((x = 1) & (y = 0))
      END;
      IF i < 31 THEN r := r + x * p; IF i < 30 THEN p := p * 2 END ELSE r := Join(r, x) END
    END
    RETURN r
  END SetBits;

  PROCEDURE SetRange(lo, hi: INTEGER): INTEGER; (* {lo..hi} constant *)
    VAR i, p, r, b31: INTEGER;
  BEGIN r := 0; p := 1; b31 := 0;
    FOR i := 0 TO 31 DO
      IF (i >= lo) & (i <= hi) THEN IF i < 31 THEN r := r + p ELSE b31 := 1 END END;
      IF i < 30 THEN p := p * 2 END
    END
    RETURN Join(r, b31)
  END SetRange;

  PROCEDURE SetHas(s, i: INTEGER): BOOLEAN;
    VAR low, b31, p, k: INTEGER;
  BEGIN Split(s, low, b31);
    IF i = 31 THEN k := b31 ELSE p := 1; WHILE i > 0 DO p := p * 2; DEC(i) END; k := low DIV p MOD 2 END
    RETURN k = 1
  END SetHas;

  PROCEDURE Neg*(VAR x: Item);
    VAR t: INTEGER;
  BEGIN
    IF x.type.form = XLB.Int THEN
      IF x.mode = Const THEN x.a := -x.a
      ELSE load(x); t := NewTemp(); W("  "); WTemp(t); W(" = sub i32 0, "); PutVal(x); WLn;
        x.mode := Reg; x.a := t
      END
    ELSIF x.type.form = XLB.Real THEN
      IF x.mode = Const THEN XLR.Neg(x.r)
      ELSE load(x); t := NewTemp(); W("  "); WTemp(t); W(" = fneg double "); PutVal(x); WLn;
        x.mode := Reg; x.a := t
      END
    ELSIF x.type.form = XLB.Set THEN (* the complement *)
      IF x.mode = Const THEN x.a := SetBits(3, x.a, -1)
      ELSE load(x); t := NewTemp(); W("  "); WTemp(t); W(" = xor i32 "); PutVal(x); W(", -1"); WLn;
        x.mode := Reg; x.a := t
      END
    ELSE XLS.Mark("minus not allowed here")
    END
  END Neg;

  PROCEDURE Not*(VAR x: Item);
    VAR t: INTEGER;
  BEGIN
    IF x.type.form # XLB.Bool THEN XLS.Mark("BOOLEAN expected")
    ELSIF x.mode = Const THEN x.a := 1 - x.a
    ELSE load(x); t := NewTemp(); W("  "); WTemp(t); W(" = xor i1 "); PutVal(x); W(", true"); WLn;
      x.mode := Reg; x.a := t
    END
  END Not;

  PROCEDURE SetOp(op: INTEGER; VAR x, y: Item);
    VAR t: INTEGER;
  BEGIN
    IF (x.mode = Const) & (y.mode = Const) THEN x.a := SetBits(op, x.a, y.a)
    ELSIF op = 1 THEN Bin("or", x, y, XLB.setType)
    ELSIF op = 2 THEN Bin("and", x, y, XLB.setType)
    ELSIF op = 3 THEN Bin("xor", x, y, XLB.setType)
    ELSE load(x); load(y); t := NewTemp();
      W("  "); WTemp(t); W(" = xor i32 "); PutVal(y); W(", -1"); WLn;
      y.mode := Reg; y.a := t; Bin("and", x, y, XLB.setType)
    END
  END SetOp;

  PROCEDURE AddOp*(op: INTEGER; VAR x, y: Item);
  BEGIN
    IF (x.type.form = XLB.Int) & (y.type.form = XLB.Int) THEN
      IF (x.mode = Const) & (y.mode = Const) THEN
        IF op = XLS.plus THEN x.a := x.a + y.a ELSE x.a := x.a - y.a END
      ELSIF op = XLS.plus THEN Bin("add", x, y, XLB.intType)
      ELSE Bin("sub", x, y, XLB.intType)
      END
    ELSIF (x.type.form = XLB.Real) & (y.type.form = XLB.Real) THEN
      IF (x.mode = Const) & (y.mode = Const) THEN
        IF op = XLS.plus THEN XLR.AddR(x.r, x.r, y.r) ELSE XLR.SubR(x.r, x.r, y.r) END;
        IF XLR.overflow THEN XLS.Mark("real constant too large") END
      ELSIF op = XLS.plus THEN Bin("fadd", x, y, XLB.realType)
      ELSE Bin("fsub", x, y, XLB.realType)
      END
    ELSIF (x.type.form = XLB.Set) & (y.type.form = XLB.Set) THEN
      IF op = XLS.plus THEN SetOp(1, x, y) ELSE SetOp(4, x, y) END
    ELSE XLS.Mark("incompatible types")
    END
  END AddOp;

  PROCEDURE DivMod(op: INTEGER; VAR x, y: Item); (* DIV and MOD rounding down, as in Oberon *)
    VAR q, r, nz, xs, ng, adj, f, res: INTEGER;
  BEGIN load(x); load(y);
    q := NewTemp(); r := NewTemp(); nz := NewTemp(); xs := NewTemp(); ng := NewTemp();
    adj := NewTemp(); f := NewTemp(); res := NewTemp();
    W("  "); WTemp(q); W(" = sdiv i32 "); PutVal(x); W(", "); PutVal(y); WLn;
    W("  "); WTemp(r); W(" = srem i32 "); PutVal(x); W(", "); PutVal(y); WLn;
    W("  "); WTemp(nz); W(" = icmp ne i32 "); WTemp(r); W(", 0"); WLn;
    W("  "); WTemp(xs); W(" = xor i32 "); WTemp(r); W(", "); PutVal(y); WLn;
    W("  "); WTemp(ng); W(" = icmp slt i32 "); WTemp(xs); W(", 0"); WLn;
    W("  "); WTemp(adj); W(" = and i1 "); WTemp(nz); W(", "); WTemp(ng); WLn;
    IF op = XLS.div THEN
      W("  "); WTemp(f); W(" = sub i32 "); WTemp(q); W(", 1"); WLn;
      W("  "); WTemp(res); W(" = select i1 "); WTemp(adj); W(", i32 "); WTemp(f); W(", i32 "); WTemp(q); WLn
    ELSE
      W("  "); WTemp(f); W(" = add i32 "); WTemp(r); W(", "); PutVal(y); WLn;
      W("  "); WTemp(res); W(" = select i1 "); WTemp(adj); W(", i32 "); WTemp(f); W(", i32 "); WTemp(r); WLn
    END;
    x.mode := Reg; x.a := res; x.type := XLB.intType
  END DivMod;

  PROCEDURE MulOp*(op: INTEGER; VAR x, y: Item);
  BEGIN
    IF (x.type.form = XLB.Int) & (y.type.form = XLB.Int) THEN
      IF (op = XLS.div) OR (op = XLS.mod) THEN
        IF (y.mode = Const) & (y.a <= 0) THEN XLS.Mark("DIV/MOD need a positive divisor")
        ELSIF (x.mode = Const) & (y.mode = Const) THEN
          IF op = XLS.div THEN x.a := x.a DIV y.a ELSE x.a := x.a MOD y.a END
        ELSE DivMod(op, x, y)
        END
      ELSIF op = XLS.times THEN
        IF (x.mode = Const) & (y.mode = Const) THEN x.a := x.a * y.a
        ELSE Bin("mul", x, y, XLB.intType)
        END
      ELSE XLS.Mark("/ needs REAL; for integers use DIV")
      END
    ELSIF (x.type.form = XLB.Real) & (y.type.form = XLB.Real) THEN
      IF op = XLS.times THEN
        IF (x.mode = Const) & (y.mode = Const) THEN XLR.MulR(x.r, x.r, y.r);
          IF XLR.overflow THEN XLS.Mark("real constant too large") END
        ELSE Bin("fmul", x, y, XLB.realType)
        END
      ELSIF op = XLS.rdiv THEN
        IF (x.mode = Const) & (y.mode = Const) & ~XLR.IsZero(y.r) THEN XLR.DivR(x.r, x.r, y.r);
          IF XLR.overflow THEN XLS.Mark("real constant too large") END
        ELSE Bin("fdiv", x, y, XLB.realType)
        END
      ELSE XLS.Mark("DIV/MOD need INTEGER")
      END
    ELSIF (x.type.form = XLB.Set) & (y.type.form = XLB.Set) THEN
      IF op = XLS.times THEN SetOp(2, x, y) ELSIF op = XLS.rdiv THEN SetOp(3, x, y)
      ELSE XLS.Mark("DIV/MOD need INTEGER")
      END
    ELSE XLS.Mark("incompatible types")
    END
  END MulOp;

  PROCEDURE Relation*(op: INTEGER; VAR x, y: Item);
    VAR f, k: INTEGER; res: BOOLEAN; cmp: ARRAY 8 OF CHAR;
  BEGIN
    IF (x.type.form = XLB.Char) OR (y.type.form = XLB.Char)
      OR (x.mode = Str) & (y.mode = Str) & (x.b = 1) & (y.b = 1) THEN StrToChar(x); StrToChar(y) END;
    f := x.type.form;
    IF ((f = XLB.Pointer) OR (f = XLB.NilTyp) OR (f = XLB.Proc0)) & (CompTypes(x.type, y.type) OR CompTypes(y.type, x.type)) THEN
      IF (op # XLS.eql) & (op # XLS.neq) THEN XLS.Mark("pointers are compared only with = and #"); MakeConst(x, XLB.boolType, 0)
      ELSIF (x.mode = Const) & (y.mode = Const) THEN MakeConst(x, XLB.boolType, ORD(op = XLS.eql))
      ELSE load(x); load(y); k := NewTemp(); W("  "); WTemp(k);
        IF op = XLS.eql THEN W(" = icmp eq ptr ") ELSE W(" = icmp ne ptr ") END;
        PutVal(x); W(", "); PutVal(y); WLn; x.mode := Reg; x.a := k; x.type := XLB.boolType
      END
    ELSIF (f # y.type.form) OR ~((f = XLB.Int) OR (f = XLB.Real) OR (f = XLB.Char) OR (f = XLB.Bool) OR (f = XLB.Set)) THEN
      XLS.Mark("comparison of incompatible types"); MakeConst(x, XLB.boolType, 0)
    ELSIF ((f = XLB.Bool) OR (f = XLB.Set)) & (op # XLS.eql) & (op # XLS.neq) THEN
      XLS.Mark("BOOLEAN and SET are compared only with = and #"); MakeConst(x, XLB.boolType, 0)
    ELSIF (x.mode = Const) & (y.mode = Const) THEN
      IF f = XLB.Real THEN
        k := XLR.CmpR(x.r, y.r);
        IF op = XLS.eql THEN res := k = 0 ELSIF op = XLS.neq THEN res := k # 0
        ELSIF op = XLS.lss THEN res := k < 0 ELSIF op = XLS.leq THEN res := k <= 0
        ELSIF op = XLS.gtr THEN res := k > 0 ELSE res := k >= 0
        END
      ELSE
        IF op = XLS.eql THEN res := x.a = y.a ELSIF op = XLS.neq THEN res := x.a # y.a
        ELSIF op = XLS.lss THEN res := x.a < y.a ELSIF op = XLS.leq THEN res := x.a <= y.a
        ELSIF op = XLS.gtr THEN res := x.a > y.a ELSE res := x.a >= y.a
        END
      END;
      IF res THEN k := 1 ELSE k := 0 END;
      MakeConst(x, XLB.boolType, k)
    ELSE
      IF f = XLB.Real THEN
        IF op = XLS.eql THEN cmp := "oeq" ELSIF op = XLS.neq THEN cmp := "une"
        ELSIF op = XLS.lss THEN cmp := "olt" ELSIF op = XLS.leq THEN cmp := "ole"
        ELSIF op = XLS.gtr THEN cmp := "ogt" ELSE cmp := "oge"
        END
      ELSIF (f = XLB.Int) OR (f = XLB.Set) THEN
        IF op = XLS.eql THEN cmp := "eq" ELSIF op = XLS.neq THEN cmp := "ne"
        ELSIF op = XLS.lss THEN cmp := "slt" ELSIF op = XLS.leq THEN cmp := "sle"
        ELSIF op = XLS.gtr THEN cmp := "sgt" ELSE cmp := "sge"
        END
      ELSE (* CHAR unsigned, BOOLEAN *)
        IF op = XLS.eql THEN cmp := "eq" ELSIF op = XLS.neq THEN cmp := "ne"
        ELSIF op = XLS.lss THEN cmp := "ult" ELSIF op = XLS.leq THEN cmp := "ule"
        ELSIF op = XLS.gtr THEN cmp := "ugt" ELSE cmp := "uge"
        END
      END;
      load(x); load(y); k := NewTemp();
      W("  "); WTemp(k);
      IF f = XLB.Real THEN W(" = fcmp ") ELSE W(" = icmp ") END;
      W(cmp); WC(" "); PutType(x.type); WC(" "); PutVal(x); W(", "); PutVal(y); WLn;
      x.mode := Reg; x.a := k; x.type := XLB.boolType
    END
  END Relation;

  (* & and OR short-circuit: branch + phi *)
  PROCEDURE And1*(VAR x: Item);
    VAR rhs: INTEGER;
  BEGIN
    IF x.type.form # XLB.Bool THEN XLS.Mark("BOOLEAN expected"); MakeConst(x, XLB.boolType, 0) END;
    IF ~inFunc THEN x.c := -1
    ELSE load(x); rhs := NewLab(); x.c := NewLab(); x.b := curLab;
      W("  br i1 "); PutVal(x); W(", label "); WLab(rhs); W(", label "); WLab(x.c); WLn;
      PutLab(rhs)
    END
  END And1;

  PROCEDURE Or1*(VAR x: Item);
    VAR rhs: INTEGER;
  BEGIN
    IF x.type.form # XLB.Bool THEN XLS.Mark("BOOLEAN expected"); MakeConst(x, XLB.boolType, 0) END;
    IF ~inFunc THEN x.c := -1
    ELSE load(x); rhs := NewLab(); x.c := NewLab(); x.b := curLab;
      W("  br i1 "); PutVal(x); W(", label "); WLab(x.c); W(", label "); WLab(rhs); WLn;
      PutLab(rhs)
    END
  END Or1;

  PROCEDURE Logic2(isAnd: BOOLEAN; VAR x, y: Item);
    VAR ylab, t: INTEGER;
  BEGIN
    IF y.type.form # XLB.Bool THEN XLS.Mark("BOOLEAN expected"); MakeConst(y, XLB.boolType, 0) END;
    IF x.c = -1 THEN
      IF (x.mode = Const) & (y.mode = Const) THEN
        IF isAnd THEN x.a := x.a * y.a ELSIF (x.a + y.a) > 0 THEN x.a := 1 ELSE x.a := 0 END
      ELSE XLS.Mark("not a constant expression")
      END
    ELSE
      load(y); ylab := curLab; Br(x.c); PutLab(x.c); t := NewTemp();
      W("  "); WTemp(t); W(" = phi i1 [ ");
      IF isAnd THEN W("false") ELSE W("true") END;
      W(", "); WLab(x.b); W(" ], [ "); PutVal(y); W(", "); WLab(ylab); W(" ]"); WLn;
      x.mode := Reg; x.a := t; x.type := XLB.boolType
    END
  END Logic2;

  PROCEDURE And2*(VAR x, y: Item);
  BEGIN Logic2(TRUE, x, y)
  END And2;

  PROCEDURE Or2*(VAR x, y: Item);
  BEGIN Logic2(FALSE, x, y)
  END Or2;

  (* ---------- selectors ---------- *)

  PROCEDURE Index*(VAR x, y: Item);
    VAR t: INTEGER; c: Item;
  BEGIN
    IF x.type.form # XLB.Array THEN XLS.Mark("not an array")
    ELSIF y.type.form # XLB.Int THEN XLS.Mark("the index must be INTEGER")
    ELSE
      IF x.type.len < 0 THEN (* open array: the length comes as a parameter *)
        IF (y.mode = Const) & (y.a < 0) THEN XLS.Mark("negative index") END;
        load(y);
        t := NewTemp(); W("  "); WTemp(t); W(" = icmp uge i32 "); PutVal(y); W(", "); W(x.ln); WLn;
        c.mode := Reg; c.a := t; c.type := XLB.boolType; Trap(c);
        t := NewTemp();
        W("  "); WTemp(t); W(" = getelementptr "); PutType(x.type.base); W(", ptr "); PutAdr(x);
        W(", i32 "); PutVal(y); WLn
      ELSE
      IF y.mode = Const THEN
        IF (y.a < 0) OR (y.a >= x.type.len) THEN XLS.Mark("index outside the array") END
      ELSE load(y);
        t := NewTemp(); W("  "); WTemp(t); W(" = icmp uge i32 "); PutVal(y); W(", "); WI(x.type.len); WLn;
        c.mode := Reg; c.a := t; c.type := XLB.boolType; Trap(c)
      END;
      t := NewTemp();
      W("  "); WTemp(t); W(" = getelementptr "); PutType(x.type); W(", ptr "); PutAdr(x);
      W(", i32 0, i32 "); PutVal(y); WLn
      END;
      x.adr[0] := 0X; x.a := t; x.type := x.type.base
    END
  END Index;

  PROCEDURE Field*(VAR x: Item; f: XLB.Object);
    VAR t: INTEGER;
  BEGIN t := NewTemp();
    W("  "); WTemp(t); W(" = getelementptr "); PutType(x.type); W(", ptr "); PutAdr(x);
    W(", i32 0, i32 "); WI(f.val); WLn;
    x.adr[0] := 0X; x.a := t; x.type := f.type
  END Field;

  (* p^ or p.field: I load the pointer, stop the program if it is NIL, then work at its address *)
  PROCEDURE Deref*(VAR x: Item);
    VAR t: INTEGER; c: Item;
  BEGIN
    IF x.type.form # XLB.Pointer THEN XLS.Mark("not a pointer")
    ELSE load(x); t := NewTemp();
      W("  "); WTemp(t); W(" = icmp eq ptr "); PutVal(x); W(", null"); WLn;
      c.mode := Reg; c.a := t; c.type := XLB.boolType; Trap(c);
      x.mode := Var; x.adr[0] := 0X; x.type := x.type.base; x.rdo := FALSE
    END
  END Deref;

  (* ---------- type descriptors: @"oll.td.Module.Type" = [8 x ptr], the ancestors from the root to the type itself. linkonce_odr: every module that uses it writes it, the linker keeps only one. *)

  PROCEDURE Key(t: XLB.Type);
  BEGIN
    IF t.key[0] = 0X THEN XLS.Copy(modName, t.key); Append(t.key, ".$d"); AppendInt(t.key, nanon); INC(nanon) END
  END Key;

  PROCEDURE DescName(t: XLB.Type);
  BEGIN Key(t); W("@"); WC(22X); W("oll.td."); W(t.key); WC(22X)
  END DescName;

  PROCEDURE Level*(t: XLB.Type): INTEGER;
    VAR n: INTEGER;
  BEGIN n := 0; WHILE t.base # NIL DO INC(n); t := t.base END
    RETURN n
  END Level;

  PROCEDURE UseDesc(t: XLB.Type);
    VAR i: INTEGER;
  BEGIN
    WHILE t # NIL DO
      i := 0; WHILE (i < ndesc) & (desc[i] # t) DO INC(i) END;
      IF (i = ndesc) & (ndesc < MaxDesc) THEN Key(t); desc[ndesc] := t; INC(ndesc) END;
      t := t.base
    END
  END UseDesc;

  PROCEDURE PutDescs;
    VAR i, k, n: INTEGER; anc: ARRAY MaxExt OF XLB.Type; t: XLB.Type;
  BEGIN
    FOR i := 0 TO ndesc - 1 DO
      t := desc[i]; n := Level(t) + 1; k := n;
      WHILE (t # NIL) & (k > 0) DO DEC(k); IF k < MaxExt THEN anc[k] := t END; t := t.base END;
      DescName(desc[i]); W(" = linkonce_odr constant ["); WI(MaxExt); W(" x ptr] [");
      FOR k := 0 TO MaxExt - 1 DO
        IF k > 0 THEN W(", ") END;
        W("ptr "); IF k < n THEN DescName(anc[k]) ELSE W("null") END
      END;
      WC("]"); WLn
    END
  END PutDescs;

  (* x IS T (guard = FALSE) or x(T) (guard = TRUE, stops the program if it is not); x is a pointer, T a record *)
  PROCEDURE TypeTest*(VAR x: Item; T: XLB.Type; guard: BOOLEAN);
    VAR from, lt, le, nz, h, d, s, e, r, res: INTEGER; c: Item;
  BEGIN
    IF (x.type.form # XLB.Pointer) OR (T.form # XLB.Record) THEN XLS.Mark("IS and the guard need a pointer and a record type")
    ELSIF ~IsExt(T, x.type.base) THEN XLS.Mark("the type is not an extension of the variable's type")
    ELSIF Level(T) >= MaxExt THEN XLS.Mark("extension too deep")
    ELSIF guard & (T = x.type.base) THEN (* static guard: nothing to check *)
    ELSE load(x); UseDesc(T);
      from := curLab; lt := NewLab(); le := NewLab(); nz := NewTemp();
      W("  "); WTemp(nz); W(" = icmp ne ptr "); PutVal(x); W(", null"); WLn;
      W("  br i1 "); WTemp(nz); W(", label "); WLab(lt); W(", label "); WLab(le); WLn;
      PutLab(lt); h := NewTemp(); d := NewTemp(); s := NewTemp(); e := NewTemp(); r := NewTemp();
      W("  "); WTemp(h); W(" = getelementptr i8, ptr "); PutVal(x); W(", i64 -8"); WLn;
      W("  "); WTemp(d); W(" = load ptr, ptr "); WTemp(h); WLn;
      W("  "); WTemp(s); W(" = getelementptr ["); WI(MaxExt); W(" x ptr], ptr "); WTemp(d); W(", i32 0, i32 "); WI(Level(T)); WLn;
      W("  "); WTemp(e); W(" = load ptr, ptr "); WTemp(s); WLn;
      W("  "); WTemp(r); W(" = icmp eq ptr "); WTemp(e); W(", "); DescName(T); WLn;
      Br(le); PutLab(le); res := NewTemp();
      W("  "); WTemp(res); W(" = phi i1 [ false, "); WLab(from); W(" ], [ "); WTemp(r); W(", "); WLab(lt); W(" ]"); WLn;
      IF guard THEN
        c.mode := Reg; c.a := res; c.type := XLB.boolType; Not(c); Trap(c)
      ELSE x.mode := Reg; x.a := res; x.type := XLB.boolType
      END
    END
  END TypeTest;

  (* ---------- the set constructor { a, b..c } and IN ---------- *)

  PROCEDURE SetElem*(VAR x, lo, hi: Item; range: BOOLEAN); (* x := x + {lo} or x + {lo..hi} *)
    VAR y: Item; a, b, c, m: INTEGER;
  BEGIN
    IF ~range THEN hi := lo END;
    IF (lo.type.form # XLB.Int) OR (hi.type.form # XLB.Int) THEN XLS.Mark("the elements of a set are INTEGER 0..31")
    ELSIF (lo.mode = Const) & (hi.mode = Const) THEN
      IF (lo.a < 0) OR (lo.a > 31) OR (hi.a < 0) OR (hi.a > 31) THEN XLS.Mark("set element outside 0..31")
      ELSE MakeConst(y, XLB.setType, SetRange(lo.a, hi.a)); SetOp(1, x, y)
      END
    ELSE load(lo); m := NewTemp();
      IF ~range THEN W("  "); WTemp(m); W(" = shl i32 1, "); PutVal(lo); WLn
      ELSE load(hi); a := NewTemp(); b := NewTemp(); c := NewTemp();
        W("  "); WTemp(a); W(" = shl i32 -1, "); PutVal(lo); WLn;
        W("  "); WTemp(b); W(" = sub i32 31, "); PutVal(hi); WLn;
        W("  "); WTemp(c); W(" = lshr i32 -1, "); WTemp(b); WLn;
        W("  "); WTemp(m); W(" = and i32 "); WTemp(a); W(", "); WTemp(c); WLn
      END;
      y.mode := Reg; y.a := m; y.type := XLB.setType; SetOp(1, x, y)
    END
  END SetElem;

  PROCEDURE In*(VAR x, y: Item); (* x IN y *)
    VAR a, b, c: INTEGER;
  BEGIN
    IF (x.type.form # XLB.Int) OR (y.type.form # XLB.Set) THEN XLS.Mark("IN needs INTEGER IN SET"); MakeConst(x, XLB.boolType, 0)
    ELSIF (x.mode = Const) & (y.mode = Const) THEN MakeConst(x, XLB.boolType, ORD((x.a >= 0) & (x.a <= 31) & SetHas(y.a, x.a)))
    ELSE load(x); load(y); a := NewTemp(); b := NewTemp(); c := NewTemp();
      W("  "); WTemp(a); W(" = and i32 "); PutVal(x); W(", 31"); WLn;
      W("  "); WTemp(b); W(" = lshr i32 "); PutVal(y); W(", "); WTemp(a); WLn;
      W("  "); WTemp(c); W(" = trunc i32 "); WTemp(b); W(" to i1"); WLn;
      x.mode := Reg; x.a := c; x.type := XLB.boolType
    END
  END In;

  PROCEDURE NewP*(VAR x: Item); (* NEW(p): new memory, full of zeros *)
    VAR s, n, p: INTEGER;
  BEGIN
    IF (x.mode # Var) OR x.rdo OR (x.type.form # XLB.Pointer) THEN XLS.Mark("NEW needs a pointer variable")
    ELSE s := NewTemp(); n := NewTemp(); p := NewTemp();
      (* 8 bytes in front of the record: the type descriptor, for IS and guards *)
      W("  "); WTemp(s); W(" = getelementptr "); PutType(x.type.base); W(", ptr null, i32 1"); WLn;
      W("  "); WTemp(n); W(" = ptrtoint ptr "); WTemp(s); W(" to i64"); WLn;
      s := NewTemp(); W("  "); WTemp(s); W(" = add i64 "); WTemp(n); W(", 8"); WLn;
      W("  "); WTemp(p); W(" = call ptr @calloc(i64 1, i64 "); WTemp(s); W(")"); WLn;
      UseDesc(x.type.base);
      W("  store ptr "); DescName(x.type.base); W(", ptr "); WTemp(p); WLn;
      s := NewTemp(); W("  "); WTemp(s); W(" = getelementptr i8, ptr "); WTemp(p); W(", i64 8"); WLn;
      W("  store ptr "); WTemp(s); W(", ptr "); PutAdr(x); WLn
    END
  END NewP;

  (* CASE: c := c OR (x = lo) or (lo <= x <= hi) *)
  PROCEDURE CaseLabel*(VAR x, c: Item; lo, hi: INTEGER; first: BOOLEAN);
    VAR a, b, t: INTEGER;
  BEGIN a := NewTemp();
    IF lo = hi THEN W("  "); WTemp(a); W(" = icmp eq "); PutType(x.type); WC(" "); PutVal(x); W(", "); WI(lo); WLn
    ELSE b := NewTemp(); t := NewTemp();
      IF x.type.form = XLB.Char THEN
        W("  "); WTemp(b); W(" = icmp uge i8 "); PutVal(x); W(", "); WI(lo); WLn;
        W("  "); WTemp(t); W(" = icmp ule i8 "); PutVal(x); W(", "); WI(hi); WLn
      ELSE
        W("  "); WTemp(b); W(" = icmp sge i32 "); PutVal(x); W(", "); WI(lo); WLn;
        W("  "); WTemp(t); W(" = icmp sle i32 "); PutVal(x); W(", "); WI(hi); WLn
      END;
      W("  "); WTemp(a); W(" = and i1 "); WTemp(b); W(", "); WTemp(t); WLn
    END;
    IF first THEN c.mode := Reg; c.a := a; c.type := XLB.boolType
    ELSE t := NewTemp(); W("  "); WTemp(t); W(" = or i1 "); WTemp(c.a); W(", "); WTemp(a); WLn; c.a := t
    END
  END CaseLabel;

  PROCEDURE CaseFail*; (* no branch matches *)
    VAR c: Item;
  BEGIN MakeConst(c, XLB.boolType, 1); Trap(c)
  END CaseFail;

  (* ---------- statements ---------- *)

  PROCEDURE CondBr*(VAR x: Item; t, f: INTEGER);
  BEGIN
    IF x.type.form # XLB.Bool THEN XLS.Mark("BOOLEAN expected"); MakeConst(x, XLB.boolType, 0) END;
    load(x);
    W("  br i1 "); PutVal(x); W(", label "); WLab(t); W(", label "); WLab(f); WLn
  END CondBr;

  PROCEDURE Store*(VAR x, y: Item);
  BEGIN
    IF x.mode # Var THEN XLS.Mark("the left side cannot be assigned")
    ELSIF x.rdo THEN XLS.Mark("read-only variable")
    ELSIF (y.mode = Str) & (x.type.form = XLB.Array) & (x.type.base.form = XLB.Char) THEN
      IF y.b + 1 > x.type.len THEN XLS.Mark("the string does not fit")
      ELSE W("  store ["); WI(y.b + 1); W(" x i8] "); PutStrBody(y.a, y.b + 1); W(", ptr "); PutAdr(x); WLn
      END
    ELSE
      IF x.type.form = XLB.Char THEN StrToChar(y) END;
      IF ~CompTypes(x.type, y.type) THEN XLS.Mark("assignment between incompatible types")
      ELSE
        IF (x.type.form = XLB.Record) & (y.mode = Var) THEN y.type := x.type END; (* only the base part *)
        load(y);
        W("  store "); PutType(x.type); WC(" "); PutVal(y); W(", ptr "); PutAdr(x); WLn
      END
    END
  END Store;

  PROCEDURE Increment*(inc: BOOLEAN; VAR x, y: Item); (* INC/DEC *)
    VAR v: Item;
  BEGIN
    IF (x.mode # Var) OR x.rdo OR (x.type.form # XLB.Int) THEN XLS.Mark("INC/DEC need an INTEGER variable")
    ELSIF y.type.form # XLB.Int THEN XLS.Mark("the step must be INTEGER")
    ELSE v := x;
      IF inc THEN AddOp(XLS.plus, v, y) ELSE AddOp(XLS.minus, v, y) END;
      Store(x, v)
    END
  END Increment;

  PROCEDURE Include*(incl: BOOLEAN; VAR x, y: Item); (* INCL(v, x) / EXCL(v, x) *)
    VAR v, e: Item;
  BEGIN
    IF (x.mode # Var) OR x.rdo OR (x.type.form # XLB.Set) THEN XLS.Mark("INCL/EXCL need a SET variable")
    ELSE v := x; MakeConst(e, XLB.setType, 0); SetElem(e, y, y, FALSE);
      IF incl THEN SetOp(1, v, e) ELSE SetOp(4, v, e) END;
      Store(x, v)
    END
  END Include;

  PROCEDURE Assert*(VAR x: Item);
  BEGIN
    IF x.type.form # XLB.Bool THEN XLS.Mark("BOOLEAN expected")
    ELSE Not(x); load(x); Trap(x)
    END
  END Assert;

  (* FOR v := beg TO lim BY step: test at the start of the loop *)
  PROCEDURE ForTest*(VAR v, lim: Item; step: INTEGER; body, exit: INTEGER);
    VAR c, cur: Item;
  BEGIN cur := v;
    IF step > 0 THEN Relation(XLS.leq, cur, lim) ELSE Relation(XLS.geq, cur, lim) END;
    c := cur; CondBr(c, body, exit)
  END ForTest;

  (* ---------- standard ---------- *)

  PROCEDURE NameArg(VAR x: Item); (* file name: constant string or array of CHAR *)
  BEGIN
    IF x.mode = Str THEN W("ptr @.s"); WI(x.a)
    ELSIF (x.mode = Var) & (x.type.form = XLB.Array) & (x.type.base.form = XLB.Char) THEN W("ptr "); PutAdr(x)
    ELSE XLS.Mark("a file name expected"); W("ptr null")
    END
  END NameArg;

  (* ---------- SYSTEM (OLLX 11): INTEGER addresses (32 bits, below 4 GB), x86 ports ---------- *)

  PROCEDURE Q;   (* quotes in the LLVM text *)
  BEGIN WC(22X)
  END Q;

  PROCEDURE Address(VAR x: Item): INTEGER;   (* INTEGER -> ptr *)
    VAR z, p: INTEGER;
  BEGIN
    IF x.type.form # XLB.Int THEN XLS.Mark("the address must be INTEGER") END;
    load(x); z := NewTemp(); p := NewTemp();
    W("  "); WTemp(z); W(" = zext i32 "); PutVal(x); W(" to i64"); WLn;
    W("  "); WTemp(p); W(" = inttoptr i64 "); WTemp(z); W(" to ptr"); WLn
    RETURN p
  END Address;

  PROCEDURE Port(VAR x: Item): INTEGER;   (* INTEGER -> i16 *)
    VAR p: INTEGER;
  BEGIN
    load(x); p := NewTemp();
    W("  "); WTemp(p); W(" = trunc i32 "); PutVal(x); W(" to i16"); WLn
    RETURN p
  END Port;

  PROCEDURE Latime(code: INTEGER);   (* i8, i16, i32 *)
  BEGIN
    IF code = 0 THEN W("i8") ELSIF code = 1 THEN W("i16") ELSE W("i32") END
  END Latime;

  PROCEDURE SystemFunc*(code: INTEGER; VAR x: Item);
    VAR p, v, t, k: INTEGER;
  BEGIN
    IF code = 83 THEN (* ADR(v) *)
      IF x.mode # Var THEN XLS.Mark("ADR needs a variable"); MakeConst(x, XLB.intType, 0)
      ELSE p := NewTemp(); t := NewTemp();
        W("  "); WTemp(p); W(" = ptrtoint ptr "); PutAdr(x); W(" to i64"); WLn;
        W("  "); WTemp(t); W(" = trunc i64 "); WTemp(p); W(" to i32"); WLn;
        x.mode := Reg; x.a := t; x.adr[0] := 0X; x.type := XLB.intType
      END
    ELSE
      IF code <= 82 THEN k := code - 80; p := Address(x); v := NewTemp();
        W("  "); WTemp(v); W(" = load volatile "); Latime(k); W(", ptr "); WTemp(p); WLn
      ELSE k := code - 84; p := Port(x); v := NewTemp();
        W("  "); WTemp(v); W(" = call "); Latime(k); W(" asm sideeffect "); Q;
        IF k = 0 THEN W("inb $1, $0") ELSIF k = 1 THEN W("inw $1, $0") ELSE W("inl $1, $0") END;
        Q; W(", "); Q; W("={ax},{dx},~{dirflag},~{fpsr},~{flags}"); Q; W("(i16 "); WTemp(p); W(")"); WLn
      END;
      IF k = 2 THEN t := v
      ELSE t := NewTemp(); W("  "); WTemp(t); W(" = zext "); Latime(k); W(" "); WTemp(v); W(" to i32"); WLn
      END;
      x.mode := Reg; x.a := t; x.adr[0] := 0X; x.type := XLB.intType
    END
  END SystemFunc;

  PROCEDURE SystemProc*(code: INTEGER; VAR x, y: Item);
    VAR p, v, k: INTEGER;
  BEGIN
    IF y.type.form # XLB.Int THEN XLS.Mark("the value must be INTEGER") END;
    IF code <= 89 THEN k := code - 87; p := Address(x) ELSE k := code - 90; p := Port(x) END;
    load(y);
    IF k = 2 THEN v := -1
    ELSE v := NewTemp(); W("  "); WTemp(v); W(" = trunc i32 "); PutVal(y); W(" to "); Latime(k); WLn
    END;
    IF code <= 89 THEN
      W("  store volatile "); Latime(k); W(" ");
      IF v < 0 THEN PutVal(y) ELSE WTemp(v) END;
      W(", ptr "); WTemp(p); WLn
    ELSE
      W("  call void asm sideeffect "); Q;
      IF k = 0 THEN W("outb $0, $1") ELSIF k = 1 THEN W("outw $0, $1") ELSE W("outl $0, $1") END;
      Q; W(", "); Q; W("{ax},{dx},~{dirflag},~{fpsr},~{flags}"); Q; W("("); Latime(k); W(" ");
      IF v < 0 THEN PutVal(y) ELSE WTemp(v) END;
      W(", i16 "); WTemp(p); W(")"); WLn
    END
  END SystemProc;

  PROCEDURE StdFunc*(code: INTEGER; VAR x, y: Item);
    VAR t, n, c: INTEGER; r: XLR.Real;
  BEGIN
    IF (code = 3) & (x.type.form = XLB.String) THEN StrToChar(x) END;
    IF code = 1 THEN (* ABS *)
      IF x.type.form = XLB.Int THEN
        IF x.mode = Const THEN x.a := ABS(x.a)
        ELSE load(x); n := NewTemp(); c := NewTemp(); t := NewTemp();
          W("  "); WTemp(n); W(" = sub i32 0, "); PutVal(x); WLn;
          W("  "); WTemp(c); W(" = icmp slt i32 "); PutVal(x); W(", 0"); WLn;
          W("  "); WTemp(t); W(" = select i1 "); WTemp(c); W(", i32 "); WTemp(n); W(", i32 "); PutVal(x); WLn;
          x.mode := Reg; x.a := t
        END
      ELSIF x.type.form = XLB.Real THEN
        IF x.mode = Const THEN XLR.Abs(x.r) ELSE Intrinsic("fabs", x) END
      ELSE XLS.Mark("ABS needs a number")
      END
    ELSIF code = 2 THEN (* ODD *)
      IF x.type.form # XLB.Int THEN XLS.Mark("ODD needs INTEGER")
      ELSIF x.mode = Const THEN MakeConst(x, XLB.boolType, ORD(ODD(x.a)))
      ELSE load(x); n := NewTemp(); t := NewTemp();
        W("  "); WTemp(n); W(" = and i32 "); PutVal(x); W(", 1"); WLn;
        W("  "); WTemp(t); W(" = icmp ne i32 "); WTemp(n); W(", 0"); WLn;
        x.mode := Reg; x.a := t; x.type := XLB.boolType
      END
    ELSIF code = 3 THEN (* ORD *)
      IF (x.type.form = XLB.Char) OR (x.type.form = XLB.Bool) THEN
        IF x.mode = Const THEN x.type := XLB.intType ELSE Conv("zext", x, XLB.intType) END
      ELSIF x.type.form = XLB.Set THEN x.type := XLB.intType  (* the same 32 bits *)
      ELSE XLS.Mark("ORD needs CHAR, BOOLEAN or SET")
      END
    ELSIF code = 4 THEN (* CHR *)
      IF x.type.form # XLB.Int THEN XLS.Mark("CHR needs INTEGER")
      ELSIF x.mode = Const THEN x.type := XLB.charType; x.a := x.a MOD 256
      ELSE Conv("trunc", x, XLB.charType)
      END
    ELSIF code = 5 THEN (* FLT *)
      IF x.type.form # XLB.Int THEN XLS.Mark("FLT needs INTEGER")
      ELSIF x.mode = Const THEN XLR.FromInt(x.a, r); MakeReal(x, r)
      ELSE Conv("sitofp", x, XLB.realType)
      END
    ELSIF code = 6 THEN (* FLOOR *)
      IF x.type.form # XLB.Real THEN XLS.Mark("FLOOR needs REAL")
      ELSIF x.mode = Const THEN
        IF ~XLR.Floor(x.r, n) THEN XLS.Mark("FLOOR: the result does not fit in INTEGER") END;
        MakeConst(x, XLB.intType, n)
      ELSE Intrinsic("floor", x); Conv("fptosi", x, XLB.intType)
      END
    ELSIF (code = 7) OR (code = 8) THEN (* LSL, ASR *)
      IF (x.type.form # XLB.Int) OR (y.type.form # XLB.Int) THEN XLS.Mark("LSL/ASR need INTEGER")
      ELSIF (x.mode = Const) & (y.mode = Const) THEN
        IF code = 7 THEN x.a := LSL(x.a, y.a) ELSE x.a := ASR(x.a, y.a) END
      ELSIF code = 7 THEN Bin("shl", x, y, XLB.intType)
      ELSE Bin("ashr", x, y, XLB.intType)
      END
    ELSIF code = 10 THEN (* ROR: rotate right on 32 bits; no computation at compile time (it would depend on the host) *)
      IF (x.type.form # XLB.Int) OR (y.type.form # XLB.Int) THEN XLS.Mark("ROR needs INTEGER")
      ELSE load(x); load(y); t := NewTemp();
        W("  "); WTemp(t); W(" = call i32 @llvm.fshr.i32(i32 "); PutVal(x); W(", i32 "); PutVal(x); W(", i32 "); PutVal(y); W(")"); WLn;
        x.mode := Reg; x.a := t; x.type := XLB.intType
      END
    ELSIF code = 9 THEN (* LEN *)
      IF (x.type.form = XLB.Array) & (x.type.len < 0) THEN
        t := NewTemp(); W("  "); WTemp(t); W(" = add i32 "); W(x.ln); W(", 0"); WLn;
        x.mode := Reg; x.a := t; x.type := XLB.intType
      ELSIF x.type.form = XLB.Array THEN MakeConst(x, XLB.intType, x.type.len)
      ELSIF x.mode = Str THEN MakeConst(x, XLB.intType, x.b + 1)
      ELSE XLS.Mark("LEN needs an array")
      END
    ELSIF code = 40 THEN (* Clock.Ms(): milliseconds since a fixed moment (monotonic clock) *)
      t := NewTemp(); n := NewTemp(); c := NewTemp();
      W("  call i32 @clock_gettime(i32 1, ptr @.ts)"); WLn;
      W("  "); WTemp(t); W(" = load i64, ptr @.ts"); WLn;
      W("  "); WTemp(n); W(" = load i64, ptr getelementptr inbounds ({i64, i64}, ptr @.ts, i32 0, i32 1)"); WLn;
      W("  "); WTemp(c); W(" = mul i64 "); WTemp(t); W(", 1000"); WLn;
      t := NewTemp(); W("  "); WTemp(t); W(" = sdiv i64 "); WTemp(n); W(", 1000000"); WLn;
      n := NewTemp(); W("  "); WTemp(n); W(" = add i64 "); WTemp(c); W(", "); WTemp(t); WLn;
      t := NewTemp(); W("  "); WTemp(t); W(" = trunc i64 "); WTemp(n); W(" to i32"); WLn;
      x.mode := Reg; x.a := t; x.type := XLB.intType
    ELSIF (code = 45) OR (code = 46) THEN (* File.Open / Create: handle 0..15 or -1 *)
      t := NewTemp(); W("  "); WTemp(t); W(" = call i32 @oll.fopen(");
      NameArg(x); IF code = 45 THEN W(", ptr @.frb)") ELSE W(", ptr @.fw)") END; WLn;
      x.mode := Reg; x.a := t; x.type := XLB.intType
    ELSIF code = 51 THEN MakeConst(x, XLB.intType, 16)  (* File.Input(): the keyboard handle (stdin) *)
    ELSIF code = 47 THEN (* File.Read(handle): the byte 0..255 or -1 at the end *)
      load(x); t := NewTemp();
      W("  "); WTemp(t); W(" = call i32 @oll.fget(i32 "); PutVal(x); W(")"); WLn;
      x.mode := Reg; x.a := t; x.type := XLB.intType
    ELSIF (code >= 60) & (code <= 62) OR (code = 66) OR (code = 67) THEN (* Net.Listen(port) / Accept(s) / Read(c) / v14: ListenAll(port) / Ready(s or c) *)
      IF x.type.form # XLB.Int THEN XLS.Mark("Net needs a number (port or connection)")
      ELSE load(x); t := NewTemp(); W("  "); WTemp(t);
        IF code = 60 THEN W(" = call i32 @oll.rlisten(i32 ") ELSIF code = 61 THEN W(" = call i32 @oll.raccept(i32 ")
        ELSIF code = 66 THEN W(" = call i32 @oll.rlistenall(i32 ") ELSIF code = 67 THEN W(" = call i32 @oll.rready(i32 ")
        ELSE W(" = call i32 @oll.rget(i32 ")
        END;
        PutVal(x); W(")"); WLn;
        x.mode := Reg; x.a := t; x.type := XLB.intType
      END
    ELSIF (code = 70) OR (code = 74) THEN (* Screen.Open() / Screen.IsOpen(): BOOLEAN *)
      t := NewTemp(); W("  "); WTemp(t);
      IF code = 70 THEN W(" = call i32 @oll.eopen()") ELSE W(" = call i32 @oll.eisopen()") END; WLn;
      n := NewTemp(); W("  "); WTemp(n); W(" = icmp ne i32 "); WTemp(t); W(", 0"); WLn;
      x.mode := Reg; x.a := n; x.type := XLB.boolType
    ELSIF (code = 71) OR (code = 72) THEN (* Screen.Width() / Height() *)
      t := NewTemp(); W("  "); WTemp(t);
      IF code = 71 THEN W(" = load i32, ptr @oll.ewidth") ELSE W(" = load i32, ptr @oll.eina") END; WLn;
      x.mode := Reg; x.a := t; x.type := XLB.intType
    ELSIF code = 73 THEN (* Screen.Read(k): touches, sensors, clock *)
      IF x.type.form # XLB.Int THEN XLS.Mark("Screen.Read needs a number 0..63")
      ELSE load(x); t := NewTemp(); W("  "); WTemp(t); W(" = call i32 @oll.eread(i32 "); PutVal(x); W(")"); WLn;
        x.mode := Reg; x.a := t; x.type := XLB.intType
      END
    ELSIF code = 30 THEN Intrinsic("sqrt", x)
    ELSIF code = 31 THEN Intrinsic("sin", x)
    ELSIF code = 32 THEN Intrinsic("cos", x)
    ELSIF code = 33 THEN Intrinsic("exp", x)
    ELSIF code = 34 THEN Intrinsic("log", x)
    ELSIF code = 35 THEN (* Math.power(x, y) *)
      load(x); load(y); t := NewTemp();
      W("  "); WTemp(t); W(" = call double @llvm.pow.f64(double "); PutVal(x); W(", double "); PutVal(y); W(")"); WLn;
      x.mode := Reg; x.a := t; x.type := XLB.realType
    END
  END StdFunc;

  PROCEDURE OutProc*(code: INTEGER; VAR x, y: Item);
  BEGIN
    IF code = 20 THEN (* Out.Int(x, n) *)
      load(x); load(y);
      W("  call i32 (ptr, ...) @printf(ptr @.fi, i32 "); PutVal(y); W(", i32 "); PutVal(x); W(")"); WLn
    ELSIF code = 21 THEN (* Out.Real(x, n) *)
      load(x); load(y);
      W("  call i32 (ptr, ...) @printf(ptr @.fr, i32 "); PutVal(y); W(", double "); PutVal(x); W(")"); WLn
    ELSIF code = 22 THEN (* Out.Char *)
      StrToChar(x); load(x); Conv("zext", x, XLB.intType);
      W("  call i32 @putchar(i32 "); PutVal(x); W(")"); WLn
    ELSIF code = 23 THEN (* Out.String *)
      IF x.mode = Str THEN W("  call i32 (ptr, ...) @printf(ptr @.fs, ptr @.s"); WI(x.a); W(")"); WLn
      ELSIF (x.mode = Var) & (x.type.form = XLB.Array) & (x.type.base.form = XLB.Char) THEN
        W("  call i32 (ptr, ...) @printf(ptr @.fs, ptr "); PutAdr(x); W(")"); WLn
      ELSE XLS.Mark("Out.String needs a string")
      END
    ELSIF code = 24 THEN W("  call i32 @putchar(i32 10)"); WLn
    ELSIF code = 26 THEN W("  call i32 @fflush(ptr null)"); WLn  (* Out.Flush: what was written appears now *)
    END
  END OutProc;

  (* Clock.Wait(ms), File.New(name), File.Byte(n), File.Finish *)
  PROCEDURE SysProc*(code: INTEGER; VAR x, y: Item);
    VAR t, f: INTEGER;
  BEGIN
    IF code = 41 THEN
      IF x.type.form # XLB.Int THEN XLS.Mark("Clock.Wait needs milliseconds (INTEGER)")
      ELSE load(x); t := NewTemp();
        W("  call i32 @fflush(ptr null)"); WLn;  (* what was written appears on the screen before the pause *)
        W("  "); WTemp(t); W(" = mul i32 "); PutVal(x); W(", 1000"); WLn;
        W("  call i32 @usleep(i32 "); WTemp(t); W(")"); WLn
      END
    ELSIF code = 42 THEN
      f := NewTemp();
      IF x.mode = Str THEN W("  "); WTemp(f); W(" = call ptr @fopen(ptr @.s"); WI(x.a); W(", ptr @.fw)"); WLn
      ELSIF (x.mode = Var) & (x.type.form = XLB.Array) & (x.type.base.form = XLB.Char) THEN
        W("  "); WTemp(f); W(" = call ptr @fopen(ptr "); PutAdr(x); W(", ptr @.fw)"); WLn
      ELSE XLS.Mark("File.New needs the file name")
      END;
      W("  call void @oll.close()"); WLn;
      W("  store ptr "); WTemp(f); W(", ptr @.fis"); WLn
    ELSIF code = 43 THEN
      StrToChar(x);
      IF x.type.form = XLB.Char THEN load(x); Conv("zext", x, XLB.intType) END;
      IF x.type.form # XLB.Int THEN XLS.Mark("File.Byte needs a number 0..255")
      ELSE load(x); t := NewTemp();
        W("  "); WTemp(t); W(" = and i32 "); PutVal(x); W(", 255"); WLn;
        W("  call void @oll.byte(i32 "); WTemp(t); W(")"); WLn
      END
    ELSIF code = 44 THEN W("  call void @oll.close()"); WLn
    ELSIF code = 48 THEN (* File.Write(handle, byte) *)
      StrToChar(y); IF y.type.form = XLB.Char THEN load(y); Conv("zext", y, XLB.intType) END;
      load(x); load(y); t := NewTemp();
      W("  "); WTemp(t); W(" = and i32 "); PutVal(y); W(", 255"); WLn;
      W("  call void @oll.fput(i32 "); PutVal(x); W(", i32 "); WTemp(t); W(")"); WLn
    ELSIF code = 49 THEN load(x); W("  call void @oll.fdone(i32 "); PutVal(x); W(")"); WLn
    ELSIF code = 50 THEN W("  call i32 @remove("); NameArg(x); W(")"); WLn
    ELSIF code = 63 THEN (* Net.Write(connection, byte) *)
      StrToChar(y); IF y.type.form = XLB.Char THEN load(y); Conv("zext", y, XLB.intType) END;
      load(x); load(y); t := NewTemp();
      W("  "); WTemp(t); W(" = and i32 "); PutVal(y); W(", 255"); WLn;
      W("  call void @oll.rput(i32 "); PutVal(x); W(", i32 "); WTemp(t); W(")"); WLn
    ELSIF code = 64 THEN load(x); W("  call void @oll.rflush()"); WLn
    ELSIF code = 65 THEN load(x); W("  call void @oll.rclose(i32 "); PutVal(x); W(")"); WLn
    END
  END SysProc;

  (* v9: Screen.Put(x, y, colour), Screen.Fill(colour), Screen.Show, Screen.Note(hz, ms, volume) *)
  PROCEDURE ScreenProc*(code: INTEGER; VAR x, y, z: Item);
  BEGIN
    IF code = 75 THEN load(x); load(y); load(z);
      W("  call void @oll.eput(i32 "); PutVal(x); W(", i32 "); PutVal(y); W(", i32 "); PutVal(z); W(")"); WLn
    ELSIF code = 76 THEN load(x); W("  call void @oll.efill(i32 "); PutVal(x); W(")"); WLn
    ELSIF code = 77 THEN W("  call void @oll.eshow()"); WLn
    ELSIF code = 78 THEN load(x); load(y); load(z);
      W("  call void @oll.enote(i32 "); PutVal(x); W(", i32 "); PutVal(y); W(", i32 "); PutVal(z); W(")"); WLn
    END
  END ScreenProc;

  (* ---------- procedures ---------- *)

  PROCEDURE Param*(VAR x: Item; par: XLB.Object); (* prepares an argument *)
  BEGIN x.c := 0;
    IF (par.type.form = XLB.Array) & (par.type.len < 0) THEN (* open array parameter: address + length *)
      IF (x.mode = Str) & (par.type.base.form = XLB.Char) & (par.class # XLB.Par) THEN x.c := 3
      ELSIF x.mode # Var THEN XLS.Mark("the argument must be an array")
      ELSIF (par.class = XLB.Par) & x.rdo THEN XLS.Mark("read-only variable")
      ELSIF (x.type.form # XLB.Array) OR ~CompTypes(par.type.base, x.type.base) THEN XLS.Mark("argument of the wrong type")
      ELSIF x.type.len < 0 THEN x.c := 5
      ELSE x.c := 4
      END
    ELSIF (par.class = XLB.Par) OR IsStruct(par.type) THEN
      IF (x.mode = Str) & (par.type.form = XLB.Array) & (par.type.base.form = XLB.Char) & (par.class # XLB.Par) THEN
        IF x.b + 1 > par.type.len THEN XLS.Mark("the string does not fit") ELSE PadString(x, par.type.len) END;
        x.c := 2
      ELSIF x.mode # Var THEN XLS.Mark("the argument must be a variable")
      ELSIF (par.class = XLB.Par) & x.rdo THEN XLS.Mark("read-only variable")
      ELSIF ~CompTypes(par.type, x.type) THEN XLS.Mark("argument of the wrong type")
      ELSE x.c := 1
      END
    ELSE
      IF par.type.form = XLB.Char THEN StrToChar(x) END;
      IF ~CompTypes(par.type, x.type) THEN XLS.Mark("argument of the wrong type") END;
      load(x)
    END
  END Param;

  PROCEDURE Call*(VAR x: Item; VAR args: ARRAY OF Item; n: INTEGER);
    VAR i, t: INTEGER; rt: XLB.Type; c: Item;
  BEGIN rt := x.type.base;
    IF x.mode # ProcM THEN (* call through a procedure variable: stop if it is NIL *)
      load(x); t := NewTemp();
      W("  "); WTemp(t); W(" = icmp eq ptr "); PutVal(x); W(", null"); WLn;
      c.mode := Reg; c.a := t; c.type := XLB.boolType; Trap(c)
    END;
    IF rt.form = XLB.NoTyp THEN W("  call void ")
    ELSE t := NewTemp(); W("  "); WTemp(t); W(" = call "); PutType(rt); WC(" ")
    END;
    IF x.mode = ProcM THEN W(x.obj.lname) ELSE PutVal(x) END;
    WC("(");
    FOR i := 0 TO n - 1 DO
      IF i > 0 THEN W(", ") END;
      IF args[i].c = 1 THEN W("ptr "); PutAdr(args[i])
      ELSIF args[i].c = 2 THEN W("ptr @.s"); WI(args[i].a)
      ELSIF args[i].c = 3 THEN W("ptr @.s"); WI(args[i].a); W(", i32 "); WI(args[i].b + 1)
      ELSIF args[i].c = 4 THEN W("ptr "); PutAdr(args[i]); W(", i32 "); WI(args[i].type.len)
      ELSIF args[i].c = 5 THEN W("ptr "); PutAdr(args[i]); W(", i32 "); W(args[i].ln)
      ELSE PutType(args[i].type); WC(" "); PutVal(args[i])
      END
    END;
    WC(")"); WLn;
    x.mode := Reg; x.a := t; x.type := rt; x.adr[0] := 0X
  END Call;

  PROCEDURE SetName(VAR obj: XLB.Object; prefix: ARRAY OF CHAR; withMod: BOOLEAN);
  BEGIN obj.lname[0] := 0X; Append(obj.lname, prefix);
    IF withMod THEN Append(obj.lname, modName); Append(obj.lname, ".") END;
    Append(obj.lname, obj.name)
  END SetName;

  PROCEDURE GlobalVar*(obj: XLB.Object);
  BEGIN SetName(obj, "@", TRUE);
    W(obj.lname); W(" = global "); PutType(obj.type); W(" zeroinitializer"); WLn
  END GlobalVar;

  PROCEDURE LocalVar*(obj: XLB.Object);
  BEGIN SetName(obj, "%v.", FALSE)
  END LocalVar;

  PROCEDURE ParamName*(obj: XLB.Object); (* VAR and array/record: the address %p.x; otherwise a local copy %v.x *)
  BEGIN
    IF (obj.class = XLB.Par) OR IsStruct(obj.type) THEN SetName(obj, "%p.", FALSE)
    ELSE SetName(obj, "%v.", FALSE)
    END
  END ParamName;

  PROCEDURE ProcName*(obj: XLB.Object; lev: INTEGER);
  BEGIN SetName(obj, "@", TRUE);
    IF lev > 0 THEN INC(nproc); Append(obj.lname, "."); AppendInt(obj.lname, nproc) END
  END ProcName;

  PROCEDURE Enter*(proc: XLB.Object; scope: XLB.Object);
    VAR p: XLB.Object; i, l: INTEGER;
  BEGIN
    IF proc.lev = 0 THEN W("define ") ELSE W("define internal ") END;
    PutType(proc.type.base); WC(" "); W(proc.lname); WC("(");
    p := scope; i := 0;
    WHILE i < proc.type.nofpar DO
      IF i > 0 THEN W(", ") END;
      IF (p.class = XLB.Par) OR IsStruct(p.type) THEN W("ptr %p.")
      ELSE PutType(p.type); W(" %p.")
      END;
      W(p.name);
      IF (p.type.form = XLB.Array) & (p.type.len < 0) THEN W(", i32 %p."); W(p.name); W(".len") END;
      p := p.next; INC(i)
    END;
    W(") {"); WLn;
    inFunc := TRUE; l := NewLab(); PutLab(l);
    p := scope; i := 0;
    WHILE p # NIL DO
      IF (p.class = XLB.Var) & ((i >= proc.type.nofpar) OR ~IsStruct(p.type)) THEN
        W("  "); W(p.lname); W(" = alloca "); PutType(p.type); WLn;
        W("  store "); PutType(p.type);
        IF i < proc.type.nofpar THEN W(" %p."); W(p.name) ELSE W(" zeroinitializer") END;
        W(", ptr "); W(p.lname); WLn
      END;
      p := p.next; INC(i)
    END
  END Enter;

  PROCEDURE Return*(VAR x: Item; t: XLB.Type);
  BEGIN
    IF t.form = XLB.Char THEN StrToChar(x) END;
    IF ~CompTypes(t, x.type) THEN XLS.Mark("the result type does not match") END;
    load(x);
    W("  ret "); PutType(t); WC(" "); PutVal(x); WLn
  END Return;

  PROCEDURE Exit*(proper: BOOLEAN);
  BEGIN
    IF proper THEN W("  ret void"); WLn END;
    WC("}"); WLn; WLn; inFunc := FALSE
  END Exit;

  (* the module body becomes @M.init(): it runs only once, after the inits of the imported modules *)
  PROCEDURE EnterMain*;
    VAR l, go, i: INTEGER;
  BEGIN
    W("@"); W(modName); W(".init.done = internal global i1 false"); WLn;
    W("define void @"); W(modName); W(".init() {"); WLn; inFunc := TRUE;
    l := NewLab(); go := NewLab(); retLab := NewLab(); PutLab(l);
    t0 := NewTemp(); W("  "); WTemp(t0); W(" = load i1, ptr @"); W(modName); W(".init.done"); WLn;
    W("  br i1 "); WTemp(t0); W(", label "); WLab(retLab); W(", label "); WLab(go); WLn;
    PutLab(go); W("  store i1 true, ptr @"); W(modName); W(".init.done"); WLn;
    FOR i := 0 TO XLM.nmods - 1 DO
      IF XLM.direct[i] THEN W("  call void @"); W(XLM.mods[i].name); W(".init()"); WLn END
    END
  END EnterMain;

  PROCEDURE ExitMain*(isMain: BOOLEAN);
  BEGIN Br(retLab); PutLab(retLab); W("  ret void"); WLn; WC("}"); WLn; WLn; inFunc := FALSE;
    IF isMain THEN
      W("define i32 @main() {"); WLn; W("  call void @"); W(modName); W(".init()"); WLn;
      W("  call void @oll.close()"); WLn; W("  ret i32 0"); WLn; WC("}"); WLn; WLn
    END
  END ExitMain;

  PROCEDURE ParTypes(t: XLB.Type); (* the LLVM types of the parameters, for declare *)
    VAR p: XLB.Object; i: INTEGER;
  BEGIN p := t.dsc; i := 0;
    WHILE i < t.nofpar DO
      IF i > 0 THEN W(", ") END;
      IF (p.class = XLB.Par) OR IsStruct(p.type) THEN W("ptr") ELSE PutType(p.type) END;
      IF (p.type.form = XLB.Array) & (p.type.len < 0) THEN W(", i32") END;
      p := p.next; INC(i)
    END
  END ParTypes;

  PROCEDURE Externals; (* what I used from the imported modules *)
    VAR i: INTEGER; obj: XLB.Object;
  BEGIN
    FOR i := 0 TO XLM.nmods - 1 DO
      IF XLM.direct[i] THEN W("declare void @"); W(XLM.mods[i].name); W(".init()"); WLn END;
      obj := XLM.mods[i].dsc;
      WHILE obj # NIL DO
        IF obj.ext = 2 THEN
          IF obj.class = XLB.Var THEN W(obj.lname); W(" = external global "); PutType(obj.type); WLn
          ELSIF obj.class = XLB.Proc THEN
            W("declare "); PutType(obj.type.base); WC(" "); W(obj.lname); WC("("); ParTypes(obj.type); WC(")"); WLn
          END
        END;
        obj := obj.next
      END
    END
  END Externals;

  PROCEDURE Open*(name: XLS.Ident);
  BEGIN modName := name; tmp := 0; lab := 0; nproc := 0; npool := 0; nstr := 0;
    inFunc := FALSE; curLab := 0;
    ndesc := 0; nanon := 0;
    W("; generated by OLLX (Oberon -> LLVM IR) from module "); W(name); WLn; WLn
  END Open;

  (* v8: Net, TCP on 127.0.0.1 (the bridge to the Eula apps). The handles are the descriptors themselves; the input and the output each have a 64 KB buffer, shared by all modules (linkonce_odr), so one module can write and another send. Before it waits (Read, Accept), it sends what is in the buffer, so the other end does not wait in vain. v8.1: accept4 with SOCK_CLOEXEC (musl turns accept4 with 0 into accept), because Android stops the accept call (the seccomp filter: "Bad system call", code 159). *)
  PROCEDURE NetRt;
  BEGIN
    W("@oll.rib = linkonce_odr global [65536 x i8] zeroinitializer"); WLn;
    W("@oll.rob = linkonce_odr global [65536 x i8] zeroinitializer"); WLn;
    W("@oll.rin = linkonce_odr global i32 0"); WLn;
    W("@oll.rip = linkonce_odr global i32 0"); WLn;
    W("@oll.rif = linkonce_odr global i32 -1"); WLn;
    W("@oll.ron = linkonce_odr global i32 0"); WLn;
    W("@oll.rof = linkonce_odr global i32 -1"); WLn;
    W("@oll.rone = linkonce_odr global i32 1"); WLn;
    W("@oll.rsa = linkonce_odr global [16 x i8] zeroinitializer"); WLn;
    W("define linkonce_odr i32 @oll.rlisten(i32 %port) {"); WLn;
    W("  %s = call i32 @socket(i32 2, i32 1, i32 0)"); WLn;
    W("  %bad = icmp slt i32 %s, 0"); WLn;
    W("  br i1 %bad, label %no, label %yes"); WLn;
    W("yes:"); WLn;
    W("  call i32 @setsockopt(i32 %s, i32 1, i32 2, ptr @oll.rone, i32 4)"); WLn;
    W("  store i16 2, ptr @oll.rsa"); WLn;
    W("  %h = lshr i32 %port, 8"); WLn;
    W("  %h8 = trunc i32 %h to i8"); WLn;
    W("  %l8 = trunc i32 %port to i8"); WLn;
    W("  %p2 = getelementptr i8, ptr @oll.rsa, i32 2"); WLn;
    W("  store i8 %h8, ptr %p2"); WLn;
    W("  %p3 = getelementptr i8, ptr @oll.rsa, i32 3"); WLn;
    W("  store i8 %l8, ptr %p3"); WLn;
    W("  %p4 = getelementptr i8, ptr @oll.rsa, i32 4"); WLn;
    W("  store i32 16777343, ptr %p4"); WLn;
    W("  %b = call i32 @bind(i32 %s, ptr @oll.rsa, i32 16)"); WLn;
    W("  %bbad = icmp slt i32 %b, 0"); WLn;
    W("  br i1 %bbad, label %close, label %listen"); WLn;
    W("listen:"); WLn;
    W("  call i32 @listen(i32 %s, i32 4)"); WLn;
    W("  ret i32 %s"); WLn;
    W("close:"); WLn;
    W("  call i32 @close(i32 %s)"); WLn;
    W("  br label %no"); WLn;
    W("no:"); WLn;
    W("  ret i32 -1"); WLn;
    W("}"); WLn;
    (* v14 (16 Dec 2026, Toor7 A4): ListenAll = Listen on every network (0.0.0.0), so the laptop and the desktop reach
       the phone; Ready = poll with no waiting: 1 when Accept (a listening socket) or Read (a connection: bytes, or its
       end) will not wait, else 0. The interface keeps drawing while the server waits. *)
    W("@oll.rpfd = linkonce_odr global [2 x i32] zeroinitializer"); WLn;
    W("define linkonce_odr i32 @oll.rlistenall(i32 %port) {"); WLn;
    W("  %s = call i32 @socket(i32 2, i32 1, i32 0)"); WLn;
    W("  %bad = icmp slt i32 %s, 0"); WLn;
    W("  br i1 %bad, label %no, label %yes"); WLn;
    W("yes:"); WLn;
    W("  call i32 @setsockopt(i32 %s, i32 1, i32 2, ptr @oll.rone, i32 4)"); WLn;
    W("  store i16 2, ptr @oll.rsa"); WLn;
    W("  %h = lshr i32 %port, 8"); WLn;
    W("  %h8 = trunc i32 %h to i8"); WLn;
    W("  %l8 = trunc i32 %port to i8"); WLn;
    W("  %p2 = getelementptr i8, ptr @oll.rsa, i32 2"); WLn;
    W("  store i8 %h8, ptr %p2"); WLn;
    W("  %p3 = getelementptr i8, ptr @oll.rsa, i32 3"); WLn;
    W("  store i8 %l8, ptr %p3"); WLn;
    W("  %p4 = getelementptr i8, ptr @oll.rsa, i32 4"); WLn;
    W("  store i32 0, ptr %p4"); WLn;
    W("  %b = call i32 @bind(i32 %s, ptr @oll.rsa, i32 16)"); WLn;
    W("  %bbad = icmp slt i32 %b, 0"); WLn;
    W("  br i1 %bbad, label %close, label %listen"); WLn;
    W("listen:"); WLn;
    W("  call i32 @listen(i32 %s, i32 8)"); WLn;
    W("  ret i32 %s"); WLn;
    W("close:"); WLn;
    W("  call i32 @close(i32 %s)"); WLn;
    W("  br label %no"); WLn;
    W("no:"); WLn;
    W("  ret i32 -1"); WLn;
    W("}"); WLn;
    W("define linkonce_odr i32 @oll.rready(i32 %c) {"); WLn;
    W("entry:"); WLn;
    W("  %f = load i32, ptr @oll.rif"); WLn;
    W("  %same = icmp eq i32 %f, %c"); WLn;
    W("  %p = load i32, ptr @oll.rip"); WLn;
    W("  %n = load i32, ptr @oll.rin"); WLn;
    W("  %left = icmp slt i32 %p, %n"); WLn;
    W("  %buffered = and i1 %same, %left"); WLn;
    W("  br i1 %buffered, label %yes, label %ask"); WLn;
    W("ask:"); WLn;
    W("  call void @oll.rflush()"); WLn;
    W("  store i32 %c, ptr @oll.rpfd"); WLn;
    W("  %ev = getelementptr i8, ptr @oll.rpfd, i32 4"); WLn;
    W("  store i32 1, ptr %ev"); WLn;
    W("  %r = call i32 @poll(ptr @oll.rpfd, i64 1, i32 0)"); WLn;
    W("  %got = icmp sgt i32 %r, 0"); WLn;
    W("  br i1 %got, label %yes, label %not"); WLn;
    W("yes:"); WLn;
    W("  ret i32 1"); WLn;
    W("not:"); WLn;
    W("  ret i32 0"); WLn;
    W("}"); WLn;
    W("define linkonce_odr i32 @oll.raccept(i32 %s) {"); WLn;
    W("  call void @oll.rflush()"); WLn;
    W("  %c = call i32 @accept4(i32 %s, ptr null, ptr null, i32 524288)"); WLn;
    W("  ret i32 %c"); WLn;
    W("}"); WLn;
    W("define linkonce_odr i32 @oll.rget(i32 %c) {"); WLn;
    W("entry:"); WLn;
    W("  %f = load i32, ptr @oll.rif"); WLn;
    W("  %same = icmp eq i32 %f, %c"); WLn;
    W("  br i1 %same, label %has, label %another"); WLn;
    W("another:"); WLn;
    W("  store i32 %c, ptr @oll.rif"); WLn;
    W("  store i32 0, ptr @oll.rin"); WLn;
    W("  store i32 0, ptr @oll.rip"); WLn;
    W("  br label %has"); WLn;
    W("has:"); WLn;
    W("  %p = load i32, ptr @oll.rip"); WLn;
    W("  %n = load i32, ptr @oll.rin"); WLn;
    W("  %empty = icmp sge i32 %p, %n"); WLn;
    W("  br i1 %empty, label %fill, label %yes"); WLn;
    W("fill:"); WLn;
    W("  call void @oll.rflush()"); WLn;
    W("  %r = call i64 @recv(i32 %c, ptr @oll.rib, i64 65536, i32 0)"); WLn;
    W("  %r32 = trunc i64 %r to i32"); WLn;
    W("  %ok = icmp sgt i32 %r32, 0"); WLn;
    W("  br i1 %ok, label %placed, label %end"); WLn;
    W("placed:"); WLn;
    W("  store i32 %r32, ptr @oll.rin"); WLn;
    W("  store i32 0, ptr @oll.rip"); WLn;
    W("  br label %yes"); WLn;
    W("end:"); WLn;
    W("  store i32 0, ptr @oll.rin"); WLn;
    W("  store i32 0, ptr @oll.rip"); WLn;
    W("  ret i32 -1"); WLn;
    W("yes:"); WLn;
    W("  %p2 = load i32, ptr @oll.rip"); WLn;
    W("  %q = getelementptr [65536 x i8], ptr @oll.rib, i32 0, i32 %p2"); WLn;
    W("  %v = load i8, ptr %q"); WLn;
    W("  %v32 = zext i8 %v to i32"); WLn;
    W("  %p3 = add i32 %p2, 1"); WLn;
    W("  store i32 %p3, ptr @oll.rip"); WLn;
    W("  ret i32 %v32"); WLn;
    W("}"); WLn;
    W("define linkonce_odr void @oll.rflush() {"); WLn;
    W("entry:"); WLn;
    W("  %f = load i32, ptr @oll.rof"); WLn;
    W("  %n = load i32, ptr @oll.ron"); WLn;
    W("  %nothing = icmp sle i32 %n, 0"); WLn;
    W("  %none = icmp slt i32 %f, 0"); WLn;
    W("  %x = or i1 %nothing, %none"); WLn;
    W("  br i1 %x, label %done, label %loop"); WLn;
    W("loop:"); WLn;
    W("  %d = phi i32 [0, %entry], [%d2, %more]"); WLn;
    W("  %rest = sub i32 %n, %d"); WLn;
    W("  %rest64 = sext i32 %rest to i64"); WLn;
    W("  %q = getelementptr [65536 x i8], ptr @oll.rob, i32 0, i32 %d"); WLn;
    W("  %r = call i64 @send(i32 %f, ptr %q, i64 %rest64, i32 16384)"); WLn;
    W("  %r32 = trunc i64 %r to i32"); WLn;
    W("  %bad = icmp sle i32 %r32, 0"); WLn;
    W("  br i1 %bad, label %done, label %more"); WLn;
    W("more:"); WLn;
    W("  %d2 = add i32 %d, %r32"); WLn;
    W("  %still = icmp slt i32 %d2, %n"); WLn;
    W("  br i1 %still, label %loop, label %done"); WLn;
    W("done:"); WLn;
    W("  store i32 0, ptr @oll.ron"); WLn;
    W("  ret void"); WLn;
    W("}"); WLn;
    W("define linkonce_odr void @oll.rput(i32 %c, i32 %b) {"); WLn;
    W("entry:"); WLn;
    W("  %f = load i32, ptr @oll.rof"); WLn;
    W("  %same = icmp eq i32 %f, %c"); WLn;
    W("  br i1 %same, label %place, label %another"); WLn;
    W("another:"); WLn;
    W("  call void @oll.rflush()"); WLn;
    W("  store i32 %c, ptr @oll.rof"); WLn;
    W("  br label %place"); WLn;
    W("place:"); WLn;
    W("  %n = load i32, ptr @oll.ron"); WLn;
    W("  %full = icmp sge i32 %n, 65536"); WLn;
    W("  br i1 %full, label %drain, label %put"); WLn;
    W("drain:"); WLn;
    W("  call void @oll.rflush()"); WLn;
    W("  br label %put"); WLn;
    W("put:"); WLn;
    W("  %n2 = load i32, ptr @oll.ron"); WLn;
    W("  %q = getelementptr [65536 x i8], ptr @oll.rob, i32 0, i32 %n2"); WLn;
    W("  %b8 = trunc i32 %b to i8"); WLn;
    W("  store i8 %b8, ptr %q"); WLn;
    W("  %n3 = add i32 %n2, 1"); WLn;
    W("  store i32 %n3, ptr @oll.ron"); WLn;
    W("  ret void"); WLn;
    W("}"); WLn;
    W("define linkonce_odr void @oll.rclose(i32 %c) {"); WLn;
    W("entry:"); WLn;
    W("  %f = load i32, ptr @oll.rof"); WLn;
    W("  %a = icmp eq i32 %f, %c"); WLn;
    W("  br i1 %a, label %drain, label %in"); WLn;
    W("drain:"); WLn;
    W("  call void @oll.rflush()"); WLn;
    W("  store i32 -1, ptr @oll.rof"); WLn;
    W("  br label %in"); WLn;
    W("in:"); WLn;
    W("  %g = load i32, ptr @oll.rif"); WLn;
    W("  %b = icmp eq i32 %g, %c"); WLn;
    W("  br i1 %b, label %forget, label %close"); WLn;
    W("forget:"); WLn;
    W("  store i32 -1, ptr @oll.rif"); WLn;
    W("  store i32 0, ptr @oll.rin"); WLn;
    W("  store i32 0, ptr @oll.rip"); WLn;
    W("  br label %close"); WLn;
    W("close:"); WLn;
    W("  call i32 @close(i32 %c)"); WLn;
    W("  ret void"); WLn;
    W("}"); WLn
  END NetRt;

  (* v9: Screen, the native window of Byz7 (the activity EcranNativ). The program asks for the window with a line ESC ] 7777;ecran-nativ BEL on the terminal (these protocol names stay as the app knows them); Java makes two files in $EULA_ECRAN: .fb (a 32-byte header: "ENF1", width, height, frame, ready, closed; then the pixels, one INTEGER each: R + 256 G + 65536 B + alpha) and .in (64 numbers written by Java: touches, sensors, clock; then the queue of notes for the synthesizer). Both are mapped (mmap). v9.1: the drawing goes into a second memory (the program's own); Show copies it at once into the mapped one and only then increases the frame, so Java never catches half a frame. *)
  PROCEDURE ScreenRt;
  BEGIN
    W("@oll.efb = linkonce_odr global ptr null"); WLn;
    W("@oll.eback = linkonce_odr global ptr null"); WLn;
    W("@oll.ein = linkonce_odr global ptr null"); WLn;
    W("@oll.ewidth = linkonce_odr global i32 0"); WLn;
    W("@oll.eina = linkonce_odr global i32 0"); WLn;
    W("@oll.elen = linkonce_odr global i64 0"); WLn;
    W("@oll.ebuf = linkonce_odr global [600 x i8] zeroinitializer"); WLn;
    W("@oll.ebuf2 = linkonce_odr global [600 x i8] zeroinitializer"); WLn;
    W("@oll.epath = linkonce_odr constant [11 x i8] c"); WC(22X); W("EULA_ECRAN\00"); WC(22X); WLn;
    W("@oll.efbs = linkonce_odr constant [4 x i8] c"); WC(22X); W(".fb\00"); WC(22X); WLn;
    W("@oll.eins = linkonce_odr constant [4 x i8] c"); WC(22X); W(".in\00"); WC(22X); WLn;
    W("@oll.eosc = linkonce_odr constant [20 x i8] c"); WC(22X); W("\1B]7777;ecran-nativ\07\00"); WC(22X); WLn;
    W("define linkonce_odr ptr @oll.emap(ptr %c) {"); WLn;
    W("entry:"); WLn;
    W("  %fd = call i32 (ptr, i32, ...) @open(ptr %c, i32 2)"); WLn;
    W("  %bad = icmp slt i32 %fd, 0"); WLn;
    W("  br i1 %bad, label %no, label %yes"); WLn;
    W("yes:"); WLn;
    W("  %n = call i64 @lseek(i32 %fd, i64 0, i32 2)"); WLn;
    W("  %small = icmp slt i64 %n, 32"); WLn;
    W("  br i1 %small, label %cls, label %map"); WLn;
    W("map:"); WLn;
    W("  %p = call ptr @mmap(ptr null, i64 %n, i32 3, i32 1, i32 %fd, i64 0)"); WLn;
    W("  call i32 @close(i32 %fd)"); WLn;
    W("  %pi = ptrtoint ptr %p to i64"); WLn;
    W("  %e = icmp eq i64 %pi, -1"); WLn;
    W("  br i1 %e, label %no, label %ok"); WLn;
    W("ok:"); WLn;
    W("  store i64 %n, ptr @oll.elen"); WLn;
    W("  ret ptr %p"); WLn;
    W("cls:"); WLn;
    W("  call i32 @close(i32 %fd)"); WLn;
    W("  br label %no"); WLn;
    W("no:"); WLn;
    W("  ret ptr null"); WLn;
    W("}"); WLn;
    W("define linkonce_odr i32 @oll.eopen() {"); WLn;
    W("entry:"); WLn;
    W("  %v = call ptr @getenv(ptr @oll.epath)"); WLn;
    W("  %z = icmp eq ptr %v, null"); WLn;
    W("  br i1 %z, label %no, label %has"); WLn;
    W("has:"); WLn;
    W("  call ptr @strcpy(ptr @oll.ebuf, ptr %v)"); WLn;
    W("  call ptr @strcat(ptr @oll.ebuf, ptr @oll.efbs)"); WLn;
    W("  call ptr @strcpy(ptr @oll.ebuf2, ptr %v)"); WLn;
    W("  call ptr @strcat(ptr @oll.ebuf2, ptr @oll.eins)"); WLn;
    W("  call i32 (ptr, ...) @printf(ptr @oll.eosc)"); WLn;
    W("  call i32 @fflush(ptr null)"); WLn;
    W("  br label %loop"); WLn;
    W("loop:"); WLn;
    W("  %i = phi i32 [0, %has], [%i2, %wait]"); WLn;
    W("  %p = call ptr @oll.emap(ptr @oll.ebuf)"); WLn;
    W("  %pz = icmp eq ptr %p, null"); WLn;
    W("  br i1 %pz, label %wait, label %check"); WLn;
    W("check:"); WLn;
    W("  %pg = getelementptr i8, ptr %p, i64 16"); WLn;
    W("  %g = load volatile i32, ptr %pg"); WLn;
    W("  %pc = getelementptr i8, ptr %p, i64 20"); WLn;
    W("  %c = load volatile i32, ptr %pc"); WLn;
    W("  %g1 = icmp eq i32 %g, 1"); WLn;
    W("  %c0 = icmp eq i32 %c, 0"); WLn;
    W("  %good = and i1 %g1, %c0"); WLn;
    W("  br i1 %good, label %in, label %unmap"); WLn;
    W("unmap:"); WLn;
    W("  %l = load i64, ptr @oll.elen"); WLn;
    W("  call i32 @munmap(ptr %p, i64 %l)"); WLn;
    W("  br label %wait"); WLn;
    W("in:"); WLn;
    W("  %q = call ptr @oll.emap(ptr @oll.ebuf2)"); WLn;
    W("  %qz = icmp eq ptr %q, null"); WLn;
    W("  br i1 %qz, label %no, label %done"); WLn;
    W("done:"); WLn;
    W("  store ptr %p, ptr @oll.efb"); WLn;
    W("  store ptr %q, ptr @oll.ein"); WLn;
    W("  %pw = getelementptr i8, ptr %p, i64 4"); WLn;
    W("  %w = load i32, ptr %pw"); WLn;
    W("  %ph = getelementptr i8, ptr %p, i64 8"); WLn;
    W("  %h = load i32, ptr %ph"); WLn;
    W("  store i32 %w, ptr @oll.ewidth"); WLn;
    W("  store i32 %h, ptr @oll.eina"); WLn;
    W("  %wh = mul i32 %w, %h"); WLn;
    W("  %wh64 = zext i32 %wh to i64"); WLn;
    W("  %sp = call ptr @calloc(i64 %wh64, i64 4)"); WLn;
    W("  store ptr %sp, ptr @oll.eback"); WLn;
    W("  ret i32 1"); WLn;
    W("wait:"); WLn;
    W("  call i32 @usleep(i32 50000)"); WLn;
    W("  %i2 = add i32 %i, 1"); WLn;
    W("  %still = icmp slt i32 %i2, 300"); WLn;
    W("  br i1 %still, label %loop, label %no"); WLn;
    W("no:"); WLn;
    W("  ret i32 0"); WLn;
    W("}"); WLn;
    W("define linkonce_odr i32 @oll.eisopen() {"); WLn;
    W("entry:"); WLn;
    W("  %p = load ptr, ptr @oll.efb"); WLn;
    W("  %z = icmp eq ptr %p, null"); WLn;
    W("  br i1 %z, label %no, label %yes"); WLn;
    W("yes:"); WLn;
    W("  %pc = getelementptr i8, ptr %p, i64 20"); WLn;
    W("  %c = load volatile i32, ptr %pc"); WLn;
    W("  %c0 = icmp eq i32 %c, 0"); WLn;
    W("  %r = zext i1 %c0 to i32"); WLn;
    W("  ret i32 %r"); WLn;
    W("no:"); WLn;
    W("  ret i32 0"); WLn;
    W("}"); WLn;
    W("define linkonce_odr void @oll.eput(i32 %x, i32 %y, i32 %c) {"); WLn;
    W("entry:"); WLn;
    W("  %p = load ptr, ptr @oll.efb"); WLn;
    W("  %w = load i32, ptr @oll.ewidth"); WLn;
    W("  %h = load i32, ptr @oll.eina"); WLn;
    W("  %a = icmp ult i32 %x, %w"); WLn;
    W("  %b = icmp ult i32 %y, %h"); WLn;
    W("  %ab = and i1 %a, %b"); WLn;
    W("  %z = icmp ne ptr %p, null"); WLn;
    W("  %ok = and i1 %ab, %z"); WLn;
    W("  br i1 %ok, label %yes, label %no"); WLn;
    W("yes:"); WLn;
    W("  %r = mul i32 %y, %w"); WLn;
    W("  %i = add i32 %r, %x"); WLn;
    W("  %i64 = zext i32 %i to i64"); WLn;
    W("  %o = shl i64 %i64, 2"); WLn;
    W("  %sp = load ptr, ptr @oll.eback"); WLn;
    W("  %q = getelementptr i8, ptr %sp, i64 %o"); WLn;
    W("  store i32 %c, ptr %q"); WLn;
    W("  ret void"); WLn;
    W("no:"); WLn;
    W("  ret void"); WLn;
    W("}"); WLn;
    W("define linkonce_odr void @oll.efill(i32 %c) {"); WLn;
    W("entry:"); WLn;
    W("  %p = load ptr, ptr @oll.efb"); WLn;
    W("  %z = icmp eq ptr %p, null"); WLn;
    W("  br i1 %z, label %done, label %yes"); WLn;
    W("yes:"); WLn;
    W("  %w = load i32, ptr @oll.ewidth"); WLn;
    W("  %h = load i32, ptr @oll.eina"); WLn;
    W("  %n = mul i32 %w, %h"); WLn;
    W("  %n64 = zext i32 %n to i64"); WLn;
    W("  %b = load ptr, ptr @oll.eback"); WLn;
    W("  %empty = icmp eq i64 %n64, 0"); WLn;
    W("  br i1 %empty, label %done, label %loop"); WLn;
    W("loop:"); WLn;
    W("  %i = phi i64 [0, %yes], [%i2, %loop]"); WLn;
    W("  %q = getelementptr i32, ptr %b, i64 %i"); WLn;
    W("  store i32 %c, ptr %q"); WLn;
    W("  %i2 = add i64 %i, 1"); WLn;
    W("  %still = icmp ult i64 %i2, %n64"); WLn;
    W("  br i1 %still, label %loop, label %done"); WLn;
    W("done:"); WLn;
    W("  ret void"); WLn;
    W("}"); WLn;
    W("define linkonce_odr void @oll.eshow() {"); WLn;
    W("entry:"); WLn;
    W("  %p = load ptr, ptr @oll.efb"); WLn;
    W("  %z = icmp eq ptr %p, null"); WLn;
    W("  br i1 %z, label %done, label %yes"); WLn;
    W("yes:"); WLn;
    W("  %w = load i32, ptr @oll.ewidth"); WLn;
    W("  %h = load i32, ptr @oll.eina"); WLn;
    W("  %n = mul i32 %w, %h"); WLn;
    W("  %n64 = zext i32 %n to i64"); WLn;
    W("  %byte = shl i64 %n64, 2"); WLn;
    W("  %pix = getelementptr i8, ptr %p, i64 32"); WLn;
    W("  %sp = load ptr, ptr @oll.eback"); WLn;
    W("  call void @llvm.memcpy.p0.p0.i64(ptr %pix, ptr %sp, i64 %byte, i1 false)"); WLn;
    W("  fence release"); WLn;
    W("  %pc = getelementptr i8, ptr %p, i64 12"); WLn;
    W("  %c = load volatile i32, ptr %pc"); WLn;
    W("  %c2 = add i32 %c, 1"); WLn;
    W("  store volatile i32 %c2, ptr %pc"); WLn;
    W("  br label %done"); WLn;
    W("done:"); WLn;
    W("  ret void"); WLn;
    W("}"); WLn;
    W("define linkonce_odr i32 @oll.eread(i32 %k) {"); WLn;
    W("entry:"); WLn;
    W("  %p = load ptr, ptr @oll.ein"); WLn;
    W("  %z = icmp eq ptr %p, null"); WLn;
    W("  %outside = icmp uge i32 %k, 64"); WLn;
    W("  %no1 = or i1 %z, %outside"); WLn;
    W("  br i1 %no1, label %no, label %yes"); WLn;
    W("yes:"); WLn;
    W("  %k64 = zext i32 %k to i64"); WLn;
    W("  %q = getelementptr i32, ptr %p, i64 %k64"); WLn;
    W("  %v = load volatile i32, ptr %q"); WLn;
    W("  ret i32 %v"); WLn;
    W("no:"); WLn;
    W("  ret i32 0"); WLn;
    W("}"); WLn;
    W("define linkonce_odr void @oll.enote(i32 %hz, i32 %ms, i32 %vol) {"); WLn;
    W("entry:"); WLn;
    W("  %p = load ptr, ptr @oll.ein"); WLn;
    W("  %z = icmp eq ptr %p, null"); WLn;
    W("  br i1 %z, label %done, label %yes"); WLn;
    W("yes:"); WLn;
    W("  %pw = getelementptr i32, ptr %p, i64 64"); WLn;
    W("  %pr = getelementptr i32, ptr %p, i64 65"); WLn;
    W("  %w = load volatile i32, ptr %pw"); WLn;
    W("  %r = load volatile i32, ptr %pr"); WLn;
    W("  %d = sub i32 %w, %r"); WLn;
    W("  %full = icmp sge i32 %d, 32"); WLn;
    W("  br i1 %full, label %done, label %put"); WLn;
    W("put:"); WLn;
    W("  %m = and i32 %w, 31"); WLn;
    W("  %m3 = mul i32 %m, 3"); WLn;
    W("  %b = add i32 %m3, 66"); WLn;
    W("  %b64 = zext i32 %b to i64"); WLn;
    W("  %q0 = getelementptr i32, ptr %p, i64 %b64"); WLn;
    W("  store volatile i32 %hz, ptr %q0"); WLn;
    W("  %q1 = getelementptr i32, ptr %q0, i64 1"); WLn;
    W("  store volatile i32 %ms, ptr %q1"); WLn;
    W("  %q2 = getelementptr i32, ptr %q0, i64 2"); WLn;
    W("  store volatile i32 %vol, ptr %q2"); WLn;
    W("  fence release"); WLn;
    W("  %w2 = add i32 %w, 1"); WLn;
    W("  store volatile i32 %w2, ptr %pw"); WLn;
    W("  br label %done"); WLn;
    W("done:"); WLn;
    W("  ret void"); WLn;
    W("}"); WLn
  END ScreenRt;

  PROCEDURE Close*;
    VAR i: INTEGER;
  BEGIN
    FOR i := 0 TO nstr - 1 DO
      W("@.s"); WI(i); W(" = private unnamed_addr constant ["); WI(strSize[i]); W(" x i8] ");
      PutStrBody(i, strSize[i]); WLn
    END;
    W("@.fi = private unnamed_addr constant [4 x i8] c"); WC(22X); W("%*d\00"); WC(22X); WLn;
    W("@.fr = private unnamed_addr constant [4 x i8] c"); WC(22X); W("%*g\00"); WC(22X); WLn;
    W("@.fs = private unnamed_addr constant [3 x i8] c"); WC(22X); W("%s\00"); WC(22X); WLn;
    W("@.stopped = private unnamed_addr constant [67 x i8] c"); WC(22X);
    W("\0Astopped: index outside an array, NIL, ASSERT, CASE or type guard\0A\00"); WC(22X); WLn;
    WLn;
    W("@.ts = internal global {i64, i64} zeroinitializer"); WLn;
    W("@.fis = internal global ptr null"); WLn;
    W("@.fw = private unnamed_addr constant [3 x i8] c"); WC(22X); W("wb\00"); WC(22X); WLn;
    W("define internal void @oll.byte(i32 %b) {"); WLn;
    W("  %f = load ptr, ptr @.fis"); WLn;
    W("  %z = icmp eq ptr %f, null"); WLn;
    W("  br i1 %z, label %done, label %write"); WLn;
    W("write:"); WLn; W("  call i32 @fputc(i32 %b, ptr %f)"); WLn; W("  br label %done"); WLn;
    W("done:"); WLn; W("  ret void"); WLn; WC("}"); WLn;
    W("@.fh = internal global [16 x ptr] zeroinitializer"); WLn;
    W("@.frb = private unnamed_addr constant [3 x i8] c"); WC(22X); W("rb\00"); WC(22X); WLn;
    W("define internal i32 @oll.fopen(ptr %n, ptr %m) {"); WLn;
    W("entry:"); WLn; W("  br label %loop"); WLn;
    W("loop:"); WLn; W("  %i = phi i32 [ 0, %entry ], [ %i1, %next ]"); WLn;
    W("  %c = icmp slt i32 %i, 16"); WLn; W("  br i1 %c, label %body, label %bad"); WLn;
    W("body:"); WLn; W("  %p = getelementptr [16 x ptr], ptr @.fh, i32 0, i32 %i"); WLn;
    W("  %v = load ptr, ptr %p"); WLn; W("  %z = icmp eq ptr %v, null"); WLn;
    W("  br i1 %z, label %open, label %next"); WLn;
    W("next:"); WLn; W("  %i1 = add i32 %i, 1"); WLn; W("  br label %loop"); WLn;
    W("open:"); WLn; W("  %f = call ptr @fopen(ptr %n, ptr %m)"); WLn;
    W("  %fz = icmp eq ptr %f, null"); WLn; W("  br i1 %fz, label %bad, label %good"); WLn;
    W("good:"); WLn; W("  store ptr %f, ptr %p"); WLn; W("  ret i32 %i"); WLn;
    W("bad:"); WLn; W("  ret i32 -1"); WLn; WC("}"); WLn;
    W("define internal ptr @oll.fptr(i32 %h) {"); WLn;
    W("  %in = icmp eq i32 %h, 16"); WLn; W("  br i1 %in, label %kbd, label %other"); WLn;
    W("kbd:"); WLn; W("  %s = load ptr, ptr @stdin"); WLn; W("  ret ptr %s"); WLn;
    W("other:"); WLn;
    W("  %c = icmp ult i32 %h, 16"); WLn; W("  br i1 %c, label %yes, label %no"); WLn;
    W("yes:"); WLn; W("  %p = getelementptr [16 x ptr], ptr @.fh, i32 0, i32 %h"); WLn;
    W("  %v = load ptr, ptr %p"); WLn; W("  ret ptr %v"); WLn;
    W("no:"); WLn; W("  ret ptr null"); WLn; WC("}"); WLn;
    W("define internal i32 @oll.fget(i32 %h) {"); WLn;
    W("  %f = call ptr @oll.fptr(i32 %h)"); WLn; W("  %z = icmp eq ptr %f, null"); WLn;
    W("  br i1 %z, label %no, label %yes"); WLn;
    W("yes:"); WLn; W("  %b = call i32 @fgetc(ptr %f)"); WLn; W("  ret i32 %b"); WLn;
    W("no:"); WLn; W("  ret i32 -1"); WLn; WC("}"); WLn;
    W("define internal void @oll.fput(i32 %h, i32 %b) {"); WLn;
    W("  %f = call ptr @oll.fptr(i32 %h)"); WLn; W("  %z = icmp eq ptr %f, null"); WLn;
    W("  br i1 %z, label %done, label %yes"); WLn;
    W("yes:"); WLn; W("  call i32 @fputc(i32 %b, ptr %f)"); WLn; W("  br label %done"); WLn;
    W("done:"); WLn; W("  ret void"); WLn; WC("}"); WLn;
    W("define internal void @oll.fdone(i32 %h) {"); WLn;
    W("  %f = call ptr @oll.fptr(i32 %h)"); WLn; W("  %z = icmp eq ptr %f, null"); WLn;
    W("  br i1 %z, label %done, label %yes"); WLn;
    W("yes:"); WLn; W("  %ok = icmp ult i32 %h, 16"); WLn; W("  br i1 %ok, label %close, label %done"); WLn; (* the keyboard stays open *)
    W("close:"); WLn; W("  call i32 @fclose(ptr %f)"); WLn;
    W("  %p = getelementptr [16 x ptr], ptr @.fh, i32 0, i32 %h"); WLn; W("  store ptr null, ptr %p"); WLn;
    W("  br label %done"); WLn;
    W("done:"); WLn; W("  ret void"); WLn; WC("}"); WLn;
    W("define internal void @oll.close() {"); WLn;
    W("  %f = load ptr, ptr @.fis"); WLn;
    W("  %z = icmp eq ptr %f, null"); WLn;
    W("  br i1 %z, label %done, label %close"); WLn;
    W("close:"); WLn; W("  call i32 @fclose(ptr %f)"); WLn; W("  store ptr null, ptr @.fis"); WLn; W("  br label %done"); WLn;
    W("done:"); WLn; W("  ret void"); WLn; WC("}"); WLn; WLn;
    NetRt; ScreenRt;
    PutDescs;
    Externals;
    W("@stdin = external global ptr"); WLn;
    W("declare ptr @calloc(i64, i64)"); WLn;
    W("declare i32 @clock_gettime(i32, ptr)"); WLn;
    W("declare i32 @usleep(i32)"); WLn;
    W("declare ptr @fopen(ptr, ptr)"); WLn;
    W("declare i32 @fputc(i32, ptr)"); WLn;
    W("declare i32 @fclose(ptr)"); WLn;
    W("declare i32 @fgetc(ptr)"); WLn;
    W("declare i32 @remove(ptr)"); WLn;
    W("declare i32 @printf(ptr, ...)"); WLn;
    W("declare i32 @putchar(i32)"); WLn;
    W("declare i32 @fflush(ptr)"); WLn;
    W("declare i32 @socket(i32, i32, i32)"); WLn;
    W("declare i32 @setsockopt(i32, i32, i32, ptr, i32)"); WLn;
    W("declare i32 @bind(i32, ptr, i32)"); WLn;
    W("declare i32 @listen(i32, i32)"); WLn;
    W("declare i32 @accept4(i32, ptr, ptr, i32)"); WLn;
    W("declare i32 @poll(ptr, i64, i32)"); WLn;
    W("declare i64 @recv(i32, ptr, i64, i32)"); WLn;
    W("declare i64 @send(i32, ptr, i64, i32)"); WLn;
    W("declare i32 @close(i32)"); WLn;
    W("declare ptr @getenv(ptr)"); WLn;
    W("declare ptr @strcpy(ptr, ptr)"); WLn;
    W("declare ptr @strcat(ptr, ptr)"); WLn;
    W("declare i32 @open(ptr, i32, ...)"); WLn;
    W("declare i64 @lseek(i32, i64, i32)"); WLn;
    W("declare ptr @mmap(ptr, i64, i32, i32, i32, i64)"); WLn;
    W("declare i32 @munmap(ptr, i64)"); WLn;
    W("declare void @llvm.memcpy.p0.p0.i64(ptr, ptr, i64, i1)"); WLn;
    W("declare void @llvm.trap()"); WLn;
    W("declare double @llvm.floor.f64(double)"); WLn;
    W("declare double @llvm.fabs.f64(double)"); WLn;
    W("declare double @llvm.sqrt.f64(double)"); WLn;
    W("declare double @llvm.sin.f64(double)"); WLn;
    W("declare double @llvm.cos.f64(double)"); WLn;
    W("declare double @llvm.exp.f64(double)"); WLn;
    W("declare double @llvm.log.f64(double)"); WLn;
    W("declare double @llvm.pow.f64(double, double)"); WLn;
    W("declare i32 @llvm.fshr.i32(i32, i32, i32)"); WLn
  END Close;

BEGIN hex := "0123456789ABCDEF"
END XLG.
