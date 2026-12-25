MODULE XLB; (* OLL v7 - objects, types and scopes, after Wirth's ORB *)

  IMPORT XLS, XLR;

  CONST
    LNameLen* = 80;
    (* object classes *)
    Head* = 0; Const* = 1; Var* = 2; Par* = 3; Fld* = 4; Typ* = 5;
    SProc* = 6; SFunc* = 7; Mod* = 8; Proc* = 9;
    (* type forms *)
    Bool* = 2; Char* = 3; Int* = 4; Real* = 5; Set* = 6; NoTyp* = 9; Proc0* = 10;
    String* = 11; Array* = 12; Record* = 13; Pointer* = 14; NilTyp* = 15;

  TYPE
    LName* = ARRAY LNameLen OF CHAR;
    Object* = POINTER TO ObjDesc;
    Type* = POINTER TO TypeDesc;

    ObjDesc* = RECORD
      class*, lev*: INTEGER;
      next*, dsc*: Object;
      type*: Type;
      name*: XLS.Ident;
      lname*: LName;     (* the name in LLVM IR *)
      val*: INTEGER;     (* integer constant / standard procedure code / field index *)
      rv*: XLR.Real;     (* real constant, exact *)
      rdo*: BOOLEAN;     (* read-only *)
      exp*: BOOLEAN;     (* exported (marked with * ) *)
      ext*: INTEGER      (* 0 = of the module; 1 = imported; 2 = imported and used *)
    END;

    TypeDesc* = RECORD
      form*, len*, nofpar*: INTEGER;
      base*: Type;       (* array/pointer: the element; procedure: the result; record: the base record (extension) *)
      dsc*: Object;      (* record fields / procedure parameters *)
      key*: LName;       (* the global name of the type, e.g. XLB.Object (for import) *)
      mark*: INTEGER     (* used when writing the symbol file *)
    END;

  VAR
    topScope*, universe*: Object;
    boolType*, charType*, intType*, realType*, setType*, noType*, strType*, nilType*: Type;

  PROCEDURE NewObj*(VAR obj: Object; id: XLS.Ident; class: INTEGER);
    VAR new, x: Object;
  BEGIN x := topScope;
    WHILE (x.next # NIL) & ~XLS.Equal(x.next.name, id) DO x := x.next END;
    IF x.next = NIL THEN
      NEW(new); new.name := id; new.class := class; new.next := NIL;
      new.rdo := FALSE; new.dsc := NIL; new.lname[0] := 0X; new.val := 0; new.exp := FALSE; new.ext := 0;
      x.next := new; obj := new
    ELSE obj := x.next; XLS.Mark("declared twice")
    END
  END NewObj;

  PROCEDURE thisObj*(id: XLS.Ident): Object;
    VAR s, x: Object;
  BEGIN s := topScope; x := NIL;
    WHILE (s # NIL) & (x = NIL) DO
      x := s.next;
      WHILE (x # NIL) & ~XLS.Equal(x.name, id) DO x := x.next END;
      s := s.dsc
    END
    RETURN x
  END thisObj;

  PROCEDURE thisField*(rec: Type; id: XLS.Ident): Object;
    VAR fld: Object;
  BEGIN fld := rec.dsc;
    WHILE (fld # NIL) & ~XLS.Equal(fld.name, id) DO fld := fld.next END
    RETURN fld
  END thisField;

  PROCEDURE OpenScope*;
    VAR s: Object;
  BEGIN NEW(s); s.class := Head; s.dsc := topScope; s.next := NIL; topScope := s
  END OpenScope;

  PROCEDURE CloseScope*;
  BEGIN topScope := topScope.dsc
  END CloseScope;

  PROCEDURE NewType*(form: INTEGER): Type;
    VAR t: Type;
  BEGIN NEW(t); t.form := form; t.len := 0; t.nofpar := 0; t.base := NIL; t.dsc := NIL; t.key[0] := 0X; t.mark := 0
    RETURN t
  END NewType;

  PROCEDURE Enter(name: ARRAY OF CHAR; cl: INTEGER; type: Type; n: INTEGER);
    VAR obj: Object;
  BEGIN NEW(obj); XLS.Copy(name, obj.name); obj.class := cl; obj.type := type;
    obj.val := n; obj.dsc := NIL; obj.lev := 0; obj.rdo := FALSE; obj.exp := FALSE; obj.ext := 0;
    obj.next := topScope.next; topScope.next := obj
  END Enter;

  PROCEDURE Init*;
  BEGIN
    topScope := NIL; OpenScope; universe := topScope;
    boolType := NewType(Bool); charType := NewType(Char);
    intType := NewType(Int); realType := NewType(Real); setType := NewType(Set);
    noType := NewType(NoTyp); strType := NewType(String); nilType := NewType(NilTyp);
    Enter("BOOLEAN", Typ, boolType, 0); Enter("CHAR", Typ, charType, 0);
    Enter("INTEGER", Typ, intType, 0); Enter("REAL", Typ, realType, 0);
    Enter("BYTE", Typ, intType, 0); Enter("SET", Typ, setType, 0);
    (* standard functions: val = code *)
    Enter("ABS", SFunc, intType, 1); Enter("ODD", SFunc, boolType, 2);
    Enter("ORD", SFunc, intType, 3); Enter("CHR", SFunc, charType, 4);
    Enter("FLT", SFunc, realType, 5); Enter("FLOOR", SFunc, intType, 6);
    Enter("LSL", SFunc, intType, 7); Enter("ASR", SFunc, intType, 8);
    Enter("LEN", SFunc, intType, 9); Enter("ROR", SFunc, intType, 10);
    (* standard procedures *)
    Enter("INC", SProc, noType, 1); Enter("DEC", SProc, noType, 2);
    Enter("ASSERT", SProc, noType, 3); Enter("NEW", SProc, noType, 4);
    Enter("INCL", SProc, noType, 5); Enter("EXCL", SProc, noType, 6)
  END Init;

END XLB.
