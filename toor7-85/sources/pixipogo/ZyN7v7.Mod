MODULE ZyN7v7;  (* ZYN7 v7 (2 Dec 2026): OpenOut, OutByte, CloseOut: the console is opened and written by the engine
     itself (on the phone a file's handle works only in the module that opened it).
   ZYN7 v6 (2 Dec 2026): JSON.parse and fetch are known (their natives, 720 .. 723, are in ZyN7Dom).
   ZYN7 v5 (2 Dec 2026): Map and Set (WeakMap, WeakSet as them): new Map(entries), get, set, has, delete,
     clear, forEach, keys, values, entries, size; for ... of, spread and Array.from go through their items.
   ZYN7 v4 (2 Dec 2026): super.x when x is a getter: on this (Ozana as a fairy said "undefined has undefined wings").
   ZYN7 v3 (1 Dec 2026): step 4. Pion: "do them in order". class (extends, super, constructor, methods,
     static, fields, #private, get/set), regular expressions (/.../gimsy, RegExp, test, exec, match, matchAll, search,
     replace, split; groups, alternatives, classes, \d \w \s \b, quantifiers greedy and lazy, look ahead, back references),
     getters and setters (in classes and object literals, Object.defineProperty), Promise (then, catch, finally, resolve,
     reject, all, allSettled, race), async functions and await (her world is quick: await takes the value a promise has
     after the jobs waiting have run). The jobs of promises run when a script, a listener or a timer ends.
   ZYN7 v2 (1 Dec 2026): the JavaScript engine of Ozana. Pion named it. This is the language (Scanteie 1, grown);
     the page as objects (the DOM, step 2) is ZyN7Dom1, which hooks into it (Hooks): an object of the kind oElem is a node
     of the page, its properties and methods are asked from ZyN7Dom1, and so are the natives 600 .. 699.
   SCANTEIE 1 (1 Dec 2026): a JavaScript engine written in Oberon, for Ozana. Step 1: the language.
     Pion: "of course, what else do we have to do? let's try" (a browser no one has made before; not to break YouTube).
     It knows: numbers (whole ones exact, as INTEGER; others REAL), strings, true/false, null, undefined, NaN, Infinity,
     objects, arrays, functions with closures, arrow functions, rest parameters and spread, default parameters,
     var/let/const (let in loops: a new one each turn), if, for, for-in, for-of, while, do, switch, break, continue,
     return, throw, try/catch/finally, typeof, new, instanceof, in, delete, the operators of JavaScript, template
     strings, Error, console.log, Math, JSON.stringify, parseInt, parseFloat, Object.keys, the methods of strings,
     arrays and numbers.
     How it is made (no RECORD, no pointer, for OLL on the phone): everything lives in arrays.
       source -> tokens (tk...) -> a tree of nodes (n...) -> Eval walks the tree.
       a value is three numbers: kind, a whole number, a REAL; values wait on a value stack (sk, si, sr).
       objects (o...) keep their properties in a chain (p...); an array keeps its elements as the properties -1, -2, ...
       strings live in an arena (sc); names of properties are atoms (at...), kept for ever, and so are the strings of
       the source. A garbage collector (mark, sweep, the strings copied together) frees what nothing reaches.
       Procedures that call each other in a circle do it through procedure variables (Oberon-07 has no FORWARD).
     Use: Run(sourceFile, outFile): what console.log writes, and an error not caught, go to outFile.
   Pion & Claude, 1.12.2026 *)

  IMPORT File;

  CONST
    SRC = 1000000; NT = 250000; NN = 250000;
    MA* = 30000; ATC = 600000; AH = 65536;
    MS* = 120000; SA* = 2000000;
    MO* = 120000; MP* = 700000;
    VS = 20000; MF = 300; TB = 20000;
    MAXSTEPS = 200000000;
    (* value kinds *)
    kU = 0; kNull = 1; kB = 2; kI = 3; kR = 4; kS = 5; kO = 6; kF = 7; kNaN = 8; kInf = 9;
    (* object kinds *)
    oPlain = 0; oArr = 1; oFun = 2; oScope = 3; oErr = 4; oElem = 5; oClass = 6; oFree = 9;
    (* token kinds *)
    tEnd = 0; tName = 1; tNum = 2; tStr = 3; tPunct = 4; tTHead = 5; tTMid = 6; tTTail = 7;
    (* nodes: expressions *)
    eNum = 1; eStr = 2; eName = 3; eThis = 4; eArr = 5; eObj = 6; eProp = 7; eFunc = 8; eUn = 9; eBin = 10; eLog = 11;
    eCond = 12; eAsg = 13; eUpd = 14; eCall = 15; eNew = 16; eMem = 17; eIdx = 18; eSeq = 19; eTmpl = 20; eSpread = 21;
    eParam = 22; eTrue = 23; eFalse = 24; eNull = 25; eUndef = 26; eHole = 27; eClass = 28; eSuper = 29;
    (* nodes: statements *)
    sVar = 40; sDecl = 41; sExpr = 42; sBlock = 43; sIf = 44; sFor = 45; sForIn = 46; sForOf = 47; sWhile = 48; sDo = 49;
    sRet = 50; sBreak = 51; sCont = 52; sThrow = 53; sTry = 54; sFunc = 55; sEmpty = 56; sSwitch = 57; sCase = 58;
    (* operators *)
    opAdd = 1; opSub = 2; opMul = 3; opDiv = 4; opMod = 5; opPow = 6; opEq = 7; opNe = 8; opSeq = 9; opSne = 10;
    opLt = 11; opGt = 12; opLe = 13; opGe = 14; opBand = 15; opBor = 16; opBxor = 17; opShl = 18; opShr = 19; opUshr = 20;
    opIn = 21; opInst = 22; opAnd = 23; opOr = 24; opNullish = 25;
    opNot = 30; opNeg = 31; opPlus = 32; opBnot = 33; opTypeof = 34; opVoid = 35; opDelete = 36; opAwait = 37;
    (* control *)
    cNone = 0; cBreak = 1; cCont = 2; cRet = 3; cThrow = 4;
    (* natives *)
    nLog = 1; nFloor = 2; nCeil = 3; nRound = 4; nAbs = 5; nMax = 6; nMin = 7; nSqrt = 8; nPow = 9; nRandom = 10;
    nTrunc = 11; nParseInt = 12; nParseFloat = 13; nIsNaN = 14; nString = 15; nNumber = 16; nBoolean = 17;
    nIsArray = 18; nKeys = 19; nStringify = 20; nError = 21; nSign = 22; nValues = 23; nEntries = 24; nAssign = 25;
    nFromCharCode = 26; nArray = 27; nObject = 28; nIsInteger = 29;
    nRegExp = 37; nPromise = 38; nSymbol = 39; nCreate = 40; nDefProp = 41; nFreeze = 42; nGetProto = 43; nFrom = 44; nArrOf = 45;
    nThen = 320; nCatch = 321; nFinally = 322; nPResolve = 323; nPReject = 324; nPAll = 325; nPAllSettled = 326; nPRace = 327;
    nRxTest = 310; nRxExec = 311; nRxStr = 312;
    nMap* = 700; nSet* = 710;   (* Map and Set: their natives are in ZyN7Dom (700 .. 799) *)
    nsMatch = 124; nsSearch = 125; nsMatchAll = 126;
    (* regular expressions *)
    RN = 4000; RG = 20;
    xChar = 1; xAny = 2; xClass = 3; xBol = 4; xEol = 5; xWordB = 6; xNWordB = 7; xGroup = 8; xGEnd = 9; xRep = 10; xRLoop = 11;
    xAlt = 12; xBack = 13; xLook = 14; xLookEnd = 15; xJoin = 16;
    (* string methods (this: a string) *)
    nsCharAt = 100; nsCharCodeAt = 101; nsIndexOf = 102; nsLastIndexOf = 103; nsIncludes = 104; nsStartsWith = 105;
    nsEndsWith = 106; nsSlice = 107; nsSubstring = 108; nsSubstr = 109; nsUpper = 110; nsLower = 111; nsTrim = 112;
    nsSplit = 113; nsReplace = 114; nsReplaceAll = 115; nsRepeat = 116; nsPadStart = 117; nsPadEnd = 118;
    nsConcat = 119; nsAt = 120; nsTrimStart = 121; nsTrimEnd = 122; nsToString = 123;
    (* array methods *)
    naPush = 200; naPop = 201; naShift = 202; naUnshift = 203; naJoin = 204; naIndexOf = 205; naIncludes = 206;
    naSlice = 207; naConcat = 208; naReverse = 209; naForEach = 210; naMap = 211; naFilter = 212; naReduce = 213;
    naSome = 214; naEvery = 215; naFind = 216; naFindIndex = 217; naSort = 218; naSplice = 219; naFill = 220;
    naLastIndexOf = 221; naAt = 222; naToString = 223; naFlat = 224;
    (* number methods, object methods *)
    nnToFixed = 300; nnToString = 301; noHasOwn = 400; noToString = 401;

  TYPE
    PI = PROCEDURE (): INTEGER;
    PP = PROCEDURE (n: INTEGER);
    PG* = PROCEDURE (o, key: INTEGER): BOOLEAN;   (* the hooks of the page *)
    PS* = PROCEDURE (o, key, vat: INTEGER): BOOLEAN;
    PM* = PROCEDURE (key: INTEGER): INTEGER;
    PN* = PROCEDURE (id, base, argc: INTEGER);
    PRX = PROCEDURE (n, i: INTEGER): BOOLEAN;

  VAR
    src: ARRAY SRC OF CHAR; srcN: INTEGER;
    tkK, tkA, tkLine: ARRAY NT OF INTEGER; tkR: ARRAY NT OF REAL; tkI: ARRAY NT OF INTEGER; tkReal, tkNl: ARRAY NT OF BOOLEAN;
    ntk, tp: INTEGER;
    nK, nA, nB, nC, nD, nI, nNext: ARRAY NN OF INTEGER; nR: ARRAY NN OF REAL; nn: INTEGER;
    atC*: ARRAY ATC OF CHAR; atOff*, atLen*: ARRAY MA OF INTEGER; atH: ARRAY AH OF INTEGER; nat, atTop: INTEGER;
    sc, sc2: ARRAY SA OF CHAR; scTop*: INTEGER; sOff, sLen: ARRAY MS OF INTEGER; sMark: ARRAY MS OF BOOLEAN; sFree*, ns*: INTEGER;
    oK*, oFirst*, oLast, oProto, oLen*, oNode, oEnv, oTK, oTI: ARRAY MO OF INTEGER; oMark: ARRAY MO OF BOOLEAN; oFreeL*, no*: INTEGER;
    gray: ARRAY MO OF INTEGER;
    pKey*, pK*, pI*, pNext*: ARRAY MP OF INTEGER; pR*: ARRAY MP OF REAL; pFreeL*, np*: INTEGER;
    sk*, si*: ARRAY VS OF INTEGER; sr*: ARRAY VS OF REAL; sp*: INTEGER;
    fEnv, fThisK, fThisI: ARRAY MF OF INTEGER; fp: INTEGER;
    env, global*, thisK, thisI: INTEGER;
    objectProto*, arrayProto*, functionProto, errorProto: INTEGER;
    ctl*: INTEGER; rk, ri: INTEGER; rr: REAL;
    err*: BOOLEAN; errMsg: ARRAY 300 OF CHAR;
    outH: INTEGER;
    tb: ARRAY TB OF CHAR;
    steps, seed: INTEGER;
    pAssign, pStmt, pFunc: PI;
    evalP: PP; callP: PP;
    aLength, aPrototype, aConstructor, aMessage, aName*, aThen: INTEGER;
    noGc*: BOOLEAN;   (* the page's code works with nodes that are not yet tied to anything: no collecting then *)
    maxSteps: INTEGER;   (* how many turns of loops a program may make *)
    rxK, rxA, rxB, rxNext, rxSub, rxAlt, rxMin, rxMax, rxCnt, rxLast, clLo, clHi: ARRAY RN OF INTEGER; rxLazy: ARRAY RN OF BOOLEAN;
    rxN, clN, rxG, rxP, rxPn, rxPos, rxSrcS, rxFlagS, rxRoot, rxS, rxLen, rxEnd, rxSteps: INTEGER;
    rxBad, rxIc, rxMl, rxDot, rxOk: BOOLEAN; cS, cE, gTmp: ARRAY RG OF INTEGER; rxM: PRX;
    regexpProto, promiseProto, aRx, aLastIndex, aSuperV, aClassV, aFields, aPState, aPValue, aPCbs, aJf, aJr, aJp, aJobs, aSetPfx: INTEGER;
    mapProto*, setProto*, aItems*, aSize: INTEGER;   (* Map and Set: their items in #items *)
    awaitMiss*: BOOLEAN;   (* an await found its promise still waiting (a fetch): the page runs again when the answers came *)
    accessors: BOOLEAN;   (* a getter or a setter was made: assignments look for setters *)
    root: INTEGER;   (* one more object that always lives (the page's document) *)
    hGet: PG; hSet: PS; hMethod: PM; hNative: PN;   (* the page (ZyN7Dom1) *)

  (* ---------- little helpers ---------- *)

  PROCEDURE Fail(m: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN
    IF ~err THEN err := TRUE; i := 0; WHILE (i < LEN(m)) & (m[i] # 0X) & (i < LEN(errMsg) - 1) DO errMsg[i] := m[i]; INC(i) END; errMsg[i] := 0X END
  END Fail;

  PROCEDURE IsDigit*(c: CHAR): BOOLEAN;
  BEGIN RETURN (c >= "0") & (c <= "9")
  END IsDigit;

  PROCEDURE IsAlpha(c: CHAR): BOOLEAN;
  BEGIN RETURN (c >= "a") & (c <= "z") OR (c >= "A") & (c <= "Z") OR (c = "_") OR (c = "$") OR (ORD(c) >= 128)
  END IsAlpha;

  PROCEDURE IsSpace*(c: CHAR): BOOLEAN;
  BEGIN RETURN (c = " ") OR (c = 9X) OR (c = 0AX) OR (c = 0DX) OR (c = 0BX) OR (c = 0CX)
  END IsSpace;

  (* ---------- atoms: names kept for ever ---------- *)

  PROCEDURE AtomOf*(VAR b: ARRAY OF CHAR; off, n: INTEGER): INTEGER;   (* the atom of b[off .. off + n - 1] *)
    VAR h, i, k, a: INTEGER; same: BOOLEAN;
  BEGIN
    h := 7; FOR i := 0 TO n - 1 DO h := (h * 31 + ORD(b[off + i])) MOD 1000003 END; h := h MOD AH;
    a := -1;
    WHILE (a < 0) & (atH[h] # 0) DO
      k := atH[h] - 1;
      IF atLen[k] = n THEN
        same := TRUE; i := 0; WHILE same & (i < n) DO IF atC[atOff[k] + i] # b[off + i] THEN same := FALSE END; INC(i) END;
        IF same THEN a := k END
      END;
      IF a < 0 THEN h := (h + 1) MOD AH END
    END;
    IF a < 0 THEN
      IF (nat < MA) & (atTop + n < ATC) THEN
        a := nat; INC(nat); atOff[a] := atTop; atLen[a] := n;
        FOR i := 0 TO n - 1 DO atC[atTop + i] := b[off + i] END; atTop := atTop + n; atH[h] := a + 1
      ELSE Fail("too many names or strings in the program"); a := 0
      END
    END
    RETURN a
  END AtomOf;

  PROCEDURE Atom*(s: ARRAY OF CHAR): INTEGER;
    VAR n: INTEGER; b: ARRAY 64 OF CHAR;
  BEGIN n := 0; WHILE (n < LEN(s)) & (s[n] # 0X) & (n < 63) DO b[n] := s[n]; INC(n) END
    RETURN AtomOf(b, 0, n)
  END Atom;

  PROCEDURE AtomInt(v: INTEGER): INTEGER;   (* the atom of a whole number written in decimal *)
    VAR b: ARRAY 16 OF CHAR; t: ARRAY 16 OF CHAR; n, k: INTEGER; neg: BOOLEAN;
  BEGIN
    neg := v < 0; IF neg THEN v := -v END; k := 0;
    REPEAT t[k] := CHR(ORD("0") + v MOD 10); v := v DIV 10; INC(k) UNTIL v = 0;
    n := 0; IF neg THEN b[0] := "-"; n := 1 END; WHILE k > 0 DO DEC(k); b[n] := t[k]; INC(n) END
    RETURN AtomOf(b, 0, n)
  END AtomInt;

  (* ---------- strings: >= 0 in the arena, < 0 the atom -s - 1 ---------- *)

  PROCEDURE SLen*(s: INTEGER): INTEGER;
    VAR n: INTEGER;
  BEGIN IF s < 0 THEN n := atLen[-s - 1] ELSE n := sLen[s] END
    RETURN n
  END SLen;

  PROCEDURE SCh*(s, k: INTEGER): CHAR;
    VAR c: CHAR;
  BEGIN IF s < 0 THEN c := atC[atOff[-s - 1] + k] ELSE c := sc[sOff[s] + k] END
    RETURN c
  END SCh;

  PROCEDURE StrAtom*(s: INTEGER): INTEGER;   (* the atom of a string: a property's name *)
    VAR a, n, i: INTEGER; b: ARRAY 2000 OF CHAR;
  BEGIN
    IF s < 0 THEN a := -s - 1
    ELSE n := sLen[s]; IF n > 1999 THEN n := 1999 END; FOR i := 0 TO n - 1 DO b[i] := sc[sOff[s] + i] END; a := AtomOf(b, 0, n)
    END
    RETURN a
  END StrAtom;

  PROCEDURE SameStr*(a, b: INTEGER): BOOLEAN;
    VAR n, k: INTEGER; same: BOOLEAN;
  BEGIN
    IF a = b THEN same := TRUE
    ELSE n := SLen(a); same := n = SLen(b); k := 0; WHILE same & (k < n) DO IF SCh(a, k) # SCh(b, k) THEN same := FALSE END; INC(k) END
    END
    RETURN same
  END SameStr;

  PROCEDURE CmpStr(a, b: INTEGER): INTEGER;   (* -1, 0, 1 by the codes of the letters *)
    VAR na, nb, k, r: INTEGER;
  BEGIN
    na := SLen(a); nb := SLen(b); k := 0; r := 0;
    WHILE (r = 0) & (k < na) & (k < nb) DO
      IF SCh(a, k) < SCh(b, k) THEN r := -1 ELSIF SCh(a, k) > SCh(b, k) THEN r := 1 END; INC(k)
    END;
    IF r = 0 THEN IF na < nb THEN r := -1 ELSIF na > nb THEN r := 1 END END
    RETURN r
  END CmpStr;

  PROCEDURE AtomStr*(a: INTEGER): INTEGER;   (* the string value of an atom *)
  BEGIN RETURN -a - 1
  END AtomStr;


  (* ---------- the value stack ---------- *)

  PROCEDURE Push*(k, i: INTEGER; r: REAL);
  BEGIN
    IF sp >= VS THEN Fail("RangeError: the value stack is full")
    ELSE sk[sp] := k; si[sp] := i; sr[sp] := r; INC(sp)
    END
  END Push;

  PROCEDURE PushU*; BEGIN Push(kU, 0, 0.0) END PushU;
  PROCEDURE PushI*(i: INTEGER); BEGIN Push(kI, i, 0.0) END PushI;
  PROCEDURE PushS*(s: INTEGER); BEGIN Push(kS, s, 0.0) END PushS;
  PROCEDURE PushO*(o: INTEGER); BEGIN Push(kO, o, 0.0) END PushO;

  PROCEDURE PushB*(b: BOOLEAN);
  BEGIN IF b THEN Push(kB, 1, 0.0) ELSE Push(kB, 0, 0.0) END
  END PushB;

  PROCEDURE PushR(r: REAL);   (* a number: whole ones as INTEGER *)
    VAR f: INTEGER;
  BEGIN
    IF r > 3.0E38 THEN Push(kInf, 1, 0.0)
    ELSIF r < -3.0E38 THEN Push(kInf, -1, 0.0)
    ELSIF (r < 2147483000.0) & (r > -2147483000.0) THEN
      f := FLOOR(r); IF FLT(f) = r THEN Push(kI, f, 0.0) ELSE Push(kR, 0, r) END
    ELSE Push(kR, 0, r)
    END
  END PushR;

  PROCEDURE Drop*(n: INTEGER);
  BEGIN sp := sp - n; IF sp < 0 THEN sp := 0 END
  END Drop;

  PROCEDURE Collapse(n: INTEGER);   (* the top value stays, the n under it go *)
  BEGIN
    IF sp > n THEN sk[sp - 1 - n] := sk[sp - 1]; si[sp - 1 - n] := si[sp - 1]; sr[sp - 1 - n] := sr[sp - 1]; sp := sp - n END
  END Collapse;

  PROCEDURE Dup*(at: INTEGER);   (* push again the value at the place at *)
  BEGIN Push(sk[at], si[at], sr[at])
  END Dup;

  (* ---------- memory: the garbage collector ---------- *)

  PROCEDURE MarkV(k, i: INTEGER; VAR g: INTEGER);
  BEGIN
    IF k = kO THEN IF (i >= 0) & (i < no) & ~oMark[i] THEN oMark[i] := TRUE; gray[g] := i; INC(g) END
    ELSIF (k = kS) & (i >= 0) & (i < ns) THEN sMark[i] := TRUE
    END
  END MarkV;

  PROCEDURE Gc*;
    VAR g, o, p, i, top, q, nx: INTEGER;
  BEGIN
    FOR i := 0 TO no - 1 DO oMark[i] := FALSE END; FOR i := 0 TO ns - 1 DO sMark[i] := FALSE END;
    g := 0;
    MarkV(kO, global, g); MarkV(kO, env, g); IF root >= 0 THEN MarkV(kO, root, g) END; MarkV(thisK, thisI, g); MarkV(rk, ri, g);
    MarkV(kO, objectProto, g); MarkV(kO, regexpProto, g); MarkV(kO, promiseProto, g); MarkV(kO, mapProto, g); MarkV(kO, setProto, g); MarkV(kO, arrayProto, g); MarkV(kO, functionProto, g); MarkV(kO, errorProto, g);
    FOR i := 0 TO sp - 1 DO MarkV(sk[i], si[i], g) END;
    FOR i := 0 TO fp - 1 DO MarkV(kO, fEnv[i], g); MarkV(fThisK[i], fThisI[i], g) END;
    WHILE g > 0 DO
      DEC(g); o := gray[g];
      IF oProto[o] >= 0 THEN MarkV(kO, oProto[o], g) END;
      IF oEnv[o] >= 0 THEN MarkV(kO, oEnv[o], g) END;
      MarkV(oTK[o], oTI[o], g);
      p := oFirst[o]; WHILE p >= 0 DO MarkV(pK[p], pI[p], g); p := pNext[p] END
    END;
    FOR o := 0 TO no - 1 DO   (* sweep *)
      IF (oK[o] # oFree) & ~oMark[o] THEN
        p := oFirst[o]; WHILE p >= 0 DO nx := pNext[p]; pNext[p] := pFreeL; pFreeL := p; p := nx END;
        oK[o] := oFree; oFirst[o] := oFreeL; oFreeL := o
      END
    END;
    top := 0;   (* the strings: the live ones copied together *)
    FOR q := 0 TO ns - 1 DO
      IF sLen[q] >= 0 THEN
        IF sMark[q] THEN FOR i := 0 TO sLen[q] - 1 DO sc2[top + i] := sc[sOff[q] + i] END; sOff[q] := top; top := top + sLen[q]
        ELSE sLen[q] := -1; sOff[q] := sFree; sFree := q
        END
      END
    END;
    FOR i := 0 TO top - 1 DO sc[i] := sc2[i] END; scTop := top
  END Gc;

  PROCEDURE NewObj*(kind, proto: INTEGER): INTEGER;
    VAR o: INTEGER;
  BEGIN
    IF (oFreeL < 0) & (no >= MO) & ~noGc THEN Gc END;
    IF oFreeL >= 0 THEN o := oFreeL; oFreeL := oFirst[o]
    ELSIF no < MO THEN o := no; INC(no)
    ELSE Fail("RangeError: out of memory (objects)"); o := global
    END;
    oK[o] := kind; oFirst[o] := -1; oLast[o] := -1; oProto[o] := proto; oLen[o] := 0; oNode[o] := -1; oEnv[o] := -1;
    oTK[o] := kU; oTI[o] := 0; oMark[o] := FALSE
    RETURN o
  END NewObj;

  PROCEDURE NewProp(): INTEGER;
    VAR p: INTEGER;
  BEGIN
    IF (pFreeL < 0) & (np >= MP) & ~noGc THEN Gc END;
    IF pFreeL >= 0 THEN p := pFreeL; pFreeL := pNext[p]
    ELSIF np < MP THEN p := np; INC(np)
    ELSE Fail("RangeError: out of memory (properties)"); p := 0
    END;
    pNext[p] := -1
    RETURN p
  END NewProp;

  PROCEDURE NewStr*(VAR b: ARRAY OF CHAR; n: INTEGER): INTEGER;   (* a string of b[0 .. n - 1] *)
    VAR s, i: INTEGER;
  BEGIN
    IF n = 0 THEN s := AtomStr(0)   (* atom 0 is "" *)
    ELSE
      IF (((sFree < 0) & (ns >= MS)) OR (scTop + n > SA)) & ~noGc THEN Gc END;
      IF scTop + n > SA THEN Fail("RangeError: out of memory (strings)"); s := AtomStr(0)
      ELSE
        IF sFree >= 0 THEN s := sFree; sFree := sOff[s]
        ELSIF ns < MS THEN s := ns; INC(ns)
        ELSE s := -1
        END;
        IF s < 0 THEN Fail("RangeError: out of memory (strings)"); s := AtomStr(0)
        ELSE sOff[s] := scTop; sLen[s] := n; FOR i := 0 TO n - 1 DO sc[scTop + i] := b[i] END; scTop := scTop + n
        END
      END
    END
    RETURN s
  END NewStr;

  (* ---------- properties ---------- *)

  PROCEDURE FindOwn*(o, key: INTEGER): INTEGER;   (* the property of o with this key, -1 *)
    VAR p: INTEGER;
  BEGIN p := oFirst[o]; WHILE (p >= 0) & (pKey[p] # key) DO p := pNext[p] END
    RETURN p
  END FindOwn;

  PROCEDURE Find(o, key: INTEGER): INTEGER;   (* along the prototypes *)
    VAR p, n: INTEGER;
  BEGIN
    p := -1; n := 0;
    WHILE (p < 0) & (o >= 0) & (n < 100) DO p := FindOwn(o, key); o := oProto[o]; INC(n) END
    RETURN p
  END Find;

  PROCEDURE SetOwn*(o, key, k, i: INTEGER; r: REAL);   (* o.key := the value (o and the value are kept by the caller) *)
    VAR p: INTEGER;
  BEGIN
    p := FindOwn(o, key);
    IF p < 0 THEN
      p := NewProp(); pKey[p] := key;
      IF oLast[o] >= 0 THEN pNext[oLast[o]] := p ELSE oFirst[o] := p END; oLast[o] := p;
      IF (oK[o] = oArr) & (key < 0) & (-key > oLen[o]) THEN oLen[o] := -key END
    END;
    pK[p] := k; pI[p] := i; pR[p] := r
  END SetOwn;

  PROCEDURE DelOwn*(o, key: INTEGER);
    VAR p, q: INTEGER;
  BEGIN
    p := oFirst[o]; q := -1;
    WHILE (p >= 0) & (pKey[p] # key) DO q := p; p := pNext[p] END;
    IF p >= 0 THEN
      IF q >= 0 THEN pNext[q] := pNext[p] ELSE oFirst[o] := pNext[p] END;
      IF oLast[o] = p THEN oLast[o] := q END;
      pNext[p] := pFreeL; pFreeL := p
    END
  END DelOwn;

  PROCEDURE ArrGet*(o, idx: INTEGER): INTEGER;   (* the property of element idx, -1 *)
    VAR p: INTEGER;
  BEGIN
    p := oLast[o];
    IF (p < 0) OR (pKey[p] # -idx - 1) THEN p := FindOwn(o, -idx - 1) END
    RETURN p
  END ArrGet;

  PROCEDURE ArrPush*(o: INTEGER; k, i: INTEGER; r: REAL);
  BEGIN SetOwn(o, -oLen[o] - 1, k, i, r)
  END ArrPush;

  PROCEDURE NewArr*(): INTEGER;
  BEGIN RETURN NewObj(oArr, arrayProto)
  END NewArr;

  PROCEDURE SetLen*(o, n: INTEGER);   (* arr.length := n: the elements from n on go *)
    VAR p, q, nx: INTEGER;
  BEGIN
    p := oFirst[o]; q := -1;
    WHILE p >= 0 DO
      nx := pNext[p];
      IF (pKey[p] < 0) & (-pKey[p] - 1 >= n) THEN
        IF q >= 0 THEN pNext[q] := nx ELSE oFirst[o] := nx END;
        pNext[p] := pFreeL; pFreeL := p
      ELSE q := p
      END;
      p := nx
    END;
    oLast[o] := q; oLen[o] := n
  END SetLen;


  (* ---------- numbers ---------- *)

  PROCEDURE Pow10(e: INTEGER): REAL;
    VAR r: REAL;
  BEGIN r := 1.0; WHILE e > 0 DO r := r * 10.0; DEC(e) END; WHILE e < 0 DO r := r / 10.0; INC(e) END
    RETURN r
  END Pow10;

  PROCEDURE AddCh*(VAR b: ARRAY OF CHAR; VAR n: INTEGER; c: CHAR);
  BEGIN IF n < LEN(b) - 1 THEN b[n] := c; INC(n) END
  END AddCh;

  PROCEDURE AddStr*(VAR b: ARRAY OF CHAR; VAR n: INTEGER; s: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO AddCh(b, n, s[i]); INC(i) END
  END AddStr;

  PROCEDURE AddS*(VAR b: ARRAY OF CHAR; VAR n: INTEGER; s, from, to: INTEGER);   (* s[from .. to); to < 0: to the end *)
    VAR k: INTEGER; c: CHAR;
  BEGIN
    IF to < 0 THEN to := SLen(s) END;
    FOR k := from TO to - 1 DO c := SCh(s, k); AddCh(b, n, c) END
  END AddS;

  PROCEDURE AddInt*(VAR b: ARRAY OF CHAR; VAR n: INTEGER; v: INTEGER);
    VAR t: ARRAY 12 OF CHAR; k: INTEGER;
  BEGIN
    IF v < 0 THEN AddCh(b, n, "-");
      IF v = -2147483647 - 1 THEN AddStr(b, n, "2147483648"); v := 0; k := -1 ELSE v := -v END
    END;
    k := 0; REPEAT t[k] := CHR(ORD("0") + v MOD 10); v := v DIV 10; INC(k) UNTIL v = 0;
    WHILE k > 0 DO DEC(k); AddCh(b, n, t[k]) END
  END AddInt;

  PROCEDURE RFloor(x: REAL): REAL;   (* floor, also for numbers beyond INTEGER *)
    VAR r: REAL;
  BEGIN
    IF (x >= 16777216.0) OR (x <= -16777216.0) THEN r := x ELSE r := FLT(FLOOR(x)) END
    RETURN r
  END RFloor;

  PROCEDURE AddReal(VAR b: ARRAY OF CHAR; VAR n: INTEGER; r: REAL; frac: INTEGER);   (* frac >= 0: toFixed(frac) *)
    VAR x: REAL; e, k, nd, i, carry: INTEGER; d: ARRAY 24 OF INTEGER;
  BEGIN
    IF r < 0.0 THEN AddCh(b, n, "-"); r := -r END;
    IF frac >= 0 THEN   (* fixed: whole part, then frac digits, rounded *)
      x := r + 0.5 * Pow10(-frac); e := FLOOR(x);
      IF x >= 2147483000.0 THEN AddReal(b, n, r, -1)
      ELSE
        AddInt(b, n, e); x := x - FLT(e);
        IF frac > 0 THEN AddCh(b, n, "."); FOR i := 1 TO frac DO x := x * 10.0; k := FLOOR(x); IF k > 9 THEN k := 9 END; AddCh(b, n, CHR(ORD("0") + k)); x := x - FLT(k) END END
      END
    ELSIF r = 0.0 THEN AddCh(b, n, "0")
    ELSIF (r < 1.0E21) & (r >= 16777216.0) THEN   (* a whole number: m * 2^e, exactly, in decimal *)
      x := r; e := 0; WHILE x >= 16777216.0 DO x := x / 2.0; INC(e) END;
      k := FLOOR(x); nd := 0; REPEAT d[nd] := k MOD 10; k := k DIV 10; INC(nd) UNTIL k = 0;
      WHILE e > 0 DO
        carry := 0; FOR i := 0 TO nd - 1 DO k := d[i] * 2 + carry; d[i] := k MOD 10; carry := k DIV 10 END;
        IF carry > 0 THEN d[nd] := carry; INC(nd) END; DEC(e)
      END;
      WHILE nd > 0 DO DEC(nd); AddCh(b, n, CHR(ORD("0") + d[nd])) END
    ELSE
      x := r; e := 0;
      WHILE x >= 10.0 DO x := x / 10.0; INC(e) END;
      WHILE x < 1.0 DO x := x * 10.0; DEC(e) END;
      FOR i := 0 TO 8 DO k := FLOOR(x); IF k > 9 THEN k := 9 END; d[i] := k; x := (x - FLT(k)) * 10.0 END;
      nd := 7;   (* REAL has about 7 digits *)
      IF d[nd] >= 5 THEN
        i := nd - 1; carry := 1;
        WHILE (carry = 1) & (i >= 0) DO d[i] := d[i] + 1; IF d[i] = 10 THEN d[i] := 0; DEC(i) ELSE carry := 0 END END;
        IF carry = 1 THEN FOR i := nd - 1 TO 1 BY -1 DO d[i] := d[i - 1] END; d[0] := 1; INC(e) END
      END;
      WHILE (nd > 1) & (d[nd - 1] = 0) DO DEC(nd) END;
      IF (e >= 21) OR (e <= -7) THEN
        AddCh(b, n, CHR(ORD("0") + d[0]));
        IF nd > 1 THEN AddCh(b, n, "."); FOR i := 1 TO nd - 1 DO AddCh(b, n, CHR(ORD("0") + d[i])) END END;
        AddCh(b, n, "e"); IF e > 0 THEN AddCh(b, n, "+") END; AddInt(b, n, e)
      ELSIF e >= 0 THEN
        FOR i := 0 TO e DO IF i < nd THEN AddCh(b, n, CHR(ORD("0") + d[i])) ELSE AddCh(b, n, "0") END END;
        IF nd > e + 1 THEN AddCh(b, n, "."); FOR i := e + 1 TO nd - 1 DO AddCh(b, n, CHR(ORD("0") + d[i])) END END
      ELSE
        AddStr(b, n, "0."); FOR i := 1 TO -e - 1 DO AddCh(b, n, "0") END;
        FOR i := 0 TO nd - 1 DO AddCh(b, n, CHR(ORD("0") + d[i])) END
      END
    END
  END AddReal;

  PROCEDURE ParseNum(s: INTEGER; VAR k, i: INTEGER; VAR r: REAL);   (* Number(string) *)
    VAR p, n, e, es, dg, iv: INTEGER; c: CHAR; neg, ok, any, frac, big, expo: BOOLEAN; x, scale: REAL;
  BEGIN
    n := SLen(s); p := 0; WHILE (p < n) & IsSpace(SCh(s, p)) DO INC(p) END;
    WHILE (n > p) & IsSpace(SCh(s, n - 1)) DO DEC(n) END;
    k := kI; i := 0; r := 0.0;
    IF p < n THEN
      neg := FALSE; ok := TRUE; any := FALSE; frac := FALSE; big := FALSE; expo := FALSE; iv := 0;
      c := SCh(s, p); IF (c = "-") OR (c = "+") THEN neg := c = "-"; INC(p) END;
      IF (p + 1 < n) & (SCh(s, p) = "0") & ((SCh(s, p + 1) = "x") OR (SCh(s, p + 1) = "X")) THEN
        p := p + 2; x := 0.0;
        WHILE ok & (p < n) DO
          c := SCh(s, p);
          IF IsDigit(c) THEN dg := ORD(c) - ORD("0") ELSIF (c >= "a") & (c <= "f") THEN dg := ORD(c) - ORD("a") + 10
          ELSIF (c >= "A") & (c <= "F") THEN dg := ORD(c) - ORD("A") + 10 ELSE dg := -1; ok := FALSE
          END;
          IF ok THEN x := x * 16.0 + FLT(dg); any := TRUE END; INC(p)
        END
      ELSIF (n - p = 8) & (SCh(s, p) = "I") THEN x := 0.0; any := TRUE; k := kInf; IF neg THEN i := -1 ELSE i := 1 END
      ELSE
        x := 0.0; scale := 1.0; iv := 0; big := FALSE;
        WHILE (p < n) & (IsDigit(SCh(s, p)) OR (SCh(s, p) = ".") & ~frac) DO
          c := SCh(s, p); dg := ORD(c) - ORD("0");
          IF c = "." THEN frac := TRUE; IF ~big THEN x := FLT(iv) END
          ELSE
            any := TRUE;
            IF frac THEN scale := scale / 10.0; x := x + scale * FLT(dg)
            ELSIF ~big & ((iv < 214748364) OR (iv = 214748364) & (dg <= 7)) THEN iv := iv * 10 + dg
            ELSE IF ~big THEN big := TRUE; x := FLT(iv) END; x := x * 10.0 + FLT(dg)
            END
          END;
          INC(p)
        END;
        IF ~frac & ~big THEN x := FLT(iv) END;
        IF any & (p < n) & ((SCh(s, p) = "e") OR (SCh(s, p) = "E")) THEN
          INC(p); es := 1; e := 0; expo := TRUE;
          IF (p < n) & ((SCh(s, p) = "-") OR (SCh(s, p) = "+")) THEN IF SCh(s, p) = "-" THEN es := -1 END; INC(p) END;
          IF (p < n) & IsDigit(SCh(s, p)) THEN WHILE (p < n) & IsDigit(SCh(s, p)) DO e := e * 10 + ORD(SCh(s, p)) - ORD("0"); INC(p) END ELSE ok := FALSE END;
          x := x * Pow10(es * e)
        END;
        IF p < n THEN ok := FALSE END
      END;
      IF ~ok OR ~any THEN k := kNaN
      ELSIF k # kInf THEN
        IF ~frac & ~big & ~expo THEN k := kI; IF neg THEN i := -iv ELSE i := iv END
        ELSE
          IF neg THEN x := -x END;
          IF (x < 2147483000.0) & (x > -2147483000.0) & (FLT(FLOOR(x)) = x) THEN k := kI; i := FLOOR(x) ELSE k := kR; r := x END
        END
      END
    END
  END ParseNum;

  PROCEDURE ArrIndex(s: INTEGER): INTEGER;   (* "12" -> 12; else -1 *)
    VAR n, k, v: INTEGER; ok: BOOLEAN;
  BEGIN
    n := SLen(s); ok := (n > 0) & (n < 10); v := 0; k := 0;
    IF ok & (n > 1) & (SCh(s, 0) = "0") THEN ok := FALSE END;
    WHILE ok & (k < n) DO IF IsDigit(SCh(s, k)) THEN v := v * 10 + ORD(SCh(s, k)) - ORD("0") ELSE ok := FALSE END; INC(k) END;
    IF ~ok THEN v := -1 END
    RETURN v
  END ArrIndex;

  (* ---------- values as text ---------- *)

  PROCEDURE IsIdent(a: INTEGER): BOOLEAN;   (* an atom that can be written without quotes *)
    VAR k, n: INTEGER; ok: BOOLEAN; c: CHAR;
  BEGIN
    n := atLen[a]; ok := n > 0; k := 0;
    WHILE ok & (k < n) DO c := atC[atOff[a] + k]; ok := IsAlpha(c) OR (k > 0) & IsDigit(c); INC(k) END
    RETURN ok
  END IsIdent;

  PROCEDURE AddKey(VAR b: ARRAY OF CHAR; VAR n: INTEGER; key: INTEGER; quote: BOOLEAN);
    VAR k: INTEGER;
  BEGIN
    IF key < 0 THEN AddInt(b, n, -key - 1)
    ELSE
      IF quote THEN AddCh(b, n, "'") END;
      FOR k := 0 TO atLen[key] - 1 DO AddCh(b, n, atC[atOff[key] + k]) END;
      IF quote THEN AddCh(b, n, "'") END
    END
  END AddKey;

  PROCEDURE FunName(o: INTEGER; VAR b: ARRAY OF CHAR; VAR n: INTEGER);
    VAR nd: INTEGER;
  BEGIN
    nd := oNode[o];
    IF (nd >= 0) & (nI[nd] >= 0) THEN AddKey(b, n, nI[nd], FALSE) END
  END FunName;

  PROCEDURE AddVal*(VAR b: ARRAY OF CHAR; VAR n: INTEGER; k, i: INTEGER; r: REAL; inspect, nested: BOOLEAN; depth: INTEGER);
    VAR p, q, m, cnt, jj, ee: INTEGER; first: BOOLEAN;
  BEGIN
    IF k = kU THEN AddStr(b, n, "undefined")
    ELSIF k = kNull THEN AddStr(b, n, "null")
    ELSIF k = kB THEN IF i # 0 THEN AddStr(b, n, "true") ELSE AddStr(b, n, "false") END
    ELSIF k = kI THEN AddInt(b, n, i)
    ELSIF k = kR THEN AddReal(b, n, r, -1)
    ELSIF k = kNaN THEN AddStr(b, n, "NaN")
    ELSIF k = kInf THEN IF i < 0 THEN AddCh(b, n, "-") END; AddStr(b, n, "Infinity")
    ELSIF k = kS THEN
      IF inspect & nested THEN AddCh(b, n, "'") END;
      AddS(b, n, i, 0, -1);
      IF inspect & nested THEN AddCh(b, n, "'") END
    ELSIF k = kF THEN IF inspect THEN AddStr(b, n, "[Function (native)]") ELSE AddStr(b, n, "function () { [native code] }") END
    ELSIF (k = kO) & (oK[i] = oFun) THEN
      IF inspect THEN
        q := oNode[i];
        IF (q >= 0) & (nI[q] >= 0) THEN AddStr(b, n, "[Function: "); FunName(i, b, n); AddCh(b, n, "]") ELSE AddStr(b, n, "[Function (anonymous)]") END
      ELSE AddStr(b, n, "function")
      END
    ELSIF (k = kO) & (oK[i] = oErr) THEN
      p := Find(i, aName); IF p >= 0 THEN AddVal(b, n, pK[p], pI[p], pR[p], FALSE, FALSE, depth + 1) ELSE AddStr(b, n, "Error") END;
      p := Find(i, aMessage);
      IF (p >= 0) & ~((pK[p] = kS) & (SLen(pI[p]) = 0)) THEN AddStr(b, n, ": "); AddVal(b, n, pK[p], pI[p], pR[p], FALSE, FALSE, depth + 1) END
    ELSIF (k = kO) & (oK[i] = oElem) THEN   (* an element of the page: <tag> *)
      p := FindOwn(i, Atom("#tag"));
      IF inspect THEN AddCh(b, n, "<"); IF (p >= 0) & (pK[p] = kS) THEN AddS(b, n, pI[p], 0, -1) END; AddCh(b, n, ">")
      ELSE AddStr(b, n, "[object HTMLElement]")
      END
    ELSIF (k = kO) & (oK[i] = oArr) THEN
      IF depth > 8 THEN AddStr(b, n, "[Array]")
      ELSIF inspect THEN
        IF oLen[i] = 0 THEN AddStr(b, n, "[]")
        ELSE
          AddStr(b, n, "[ ");
          FOR m := 0 TO oLen[i] - 1 DO
            IF m > 0 THEN AddStr(b, n, ", ") END;
            p := ArrGet(i, m); IF p >= 0 THEN AddVal(b, n, pK[p], pI[p], pR[p], TRUE, TRUE, depth + 1) ELSE AddStr(b, n, "<1 empty item>") END
          END;
          AddStr(b, n, " ]")
        END
      ELSE
        FOR m := 0 TO oLen[i] - 1 DO
          IF m > 0 THEN AddCh(b, n, ",") END;
          p := ArrGet(i, m); IF (p >= 0) & (pK[p] # kU) & (pK[p] # kNull) THEN AddVal(b, n, pK[p], pI[p], pR[p], FALSE, FALSE, depth + 1) END
        END
      END
    ELSIF (k = kO) & (FindOwn(i, aRx) >= 0) THEN   (* a RegExp: /source/flags *)
      AddCh(b, n, "/"); p := FindOwn(i, Atom("source")); IF p >= 0 THEN AddS(b, n, pI[p], 0, -1) END; AddCh(b, n, "/");
      p := FindOwn(i, Atom("flags")); IF p >= 0 THEN AddS(b, n, pI[p], 0, -1) END
    ELSIF (k = kO) & (FindOwn(i, aPState) >= 0) & inspect THEN AddStr(b, n, "Promise { ... }")
    ELSIF (k = kO) & (FindOwn(i, aItems) >= 0) & (depth <= 8) THEN   (* Map(2) { 'a' => 1, 'b' => 2 }, Set(2) { 1, 2 } *)
      p := FindOwn(i, aItems); q := pI[p];
      IF oProto[i] = mapProto THEN AddStr(b, n, "Map(") ELSE AddStr(b, n, "Set(") END;
      AddInt(b, n, oLen[q]); AddStr(b, n, ") {");
      FOR jj := 0 TO oLen[q] - 1 DO
        IF jj > 0 THEN AddCh(b, n, ",") END; AddCh(b, n, " ");
        p := ArrGet(q, jj);
        IF (p >= 0) & (oProto[i] = mapProto) & (pK[p] = kO) THEN
          ee := pI[p]; p := ArrGet(ee, 0); AddVal(b, n, pK[p], pI[p], pR[p], TRUE, TRUE, depth + 1); AddStr(b, n, " => ");
          p := ArrGet(ee, 1); AddVal(b, n, pK[p], pI[p], pR[p], TRUE, TRUE, depth + 1)
        ELSIF p >= 0 THEN AddVal(b, n, pK[p], pI[p], pR[p], TRUE, TRUE, depth + 1)
        END
      END;
      IF oLen[q] > 0 THEN AddStr(b, n, " }") ELSE AddCh(b, n, "}") END
    ELSIF k = kO THEN
      IF ~inspect THEN AddStr(b, n, "[object Object]")
      ELSIF depth > 4 THEN AddStr(b, n, "[Object]")
      ELSE
        p := oFirst[i]; cnt := 0; first := TRUE;
        q := p; WHILE q >= 0 DO INC(cnt); q := pNext[q] END;
        IF cnt = 0 THEN AddStr(b, n, "{}")
        ELSE
          AddStr(b, n, "{ ");
          WHILE p >= 0 DO
            IF ~first THEN AddStr(b, n, ", ") END; first := FALSE;
            AddKey(b, n, pKey[p], (pKey[p] >= 0) & ~IsIdent(pKey[p])); AddStr(b, n, ": ");
            AddVal(b, n, pK[p], pI[p], pR[p], TRUE, TRUE, depth + 1);
            p := pNext[p]
          END;
          AddStr(b, n, " }")
        END
      END
    END
  END AddVal;

  PROCEDURE ToStr*(at: INTEGER): INTEGER;   (* the value at stack place at, as a string (it stays there) *)
    VAR s, n: INTEGER;
  BEGIN
    IF sk[at] = kS THEN s := si[at]
    ELSE n := 0; AddVal(tb, n, sk[at], si[at], sr[at], FALSE, FALSE, 0); s := NewStr(tb, n)
    END
    RETURN s
  END ToStr;

  PROCEDURE Truthy*(k, i: INTEGER; r: REAL): BOOLEAN;
    VAR t: BOOLEAN;
  BEGIN
    IF (k = kU) OR (k = kNull) OR (k = kNaN) THEN t := FALSE
    ELSIF (k = kB) OR (k = kI) THEN t := i # 0
    ELSIF k = kR THEN t := r # 0.0
    ELSIF k = kS THEN t := SLen(i) > 0
    ELSE t := TRUE
    END
    RETURN t
  END Truthy;

  PROCEDURE ToNum*(k, i: INTEGER; r: REAL; VAR nk, ni: INTEGER; VAR nr: REAL);
    VAR p: INTEGER;
  BEGIN
    nk := kI; ni := 0; nr := 0.0;
    IF (k = kI) OR (k = kB) THEN ni := i
    ELSIF k = kR THEN nk := kR; nr := r
    ELSIF k = kNull THEN
    ELSIF k = kInf THEN nk := kInf; ni := i
    ELSIF k = kS THEN ParseNum(i, nk, ni, nr)
    ELSIF (k = kO) & (oK[i] = oArr) & (oLen[i] <= 1) THEN
      IF oLen[i] = 1 THEN p := ArrGet(i, 0); IF (p >= 0) & (pK[p] # kO) THEN ToNum(pK[p], pI[p], pR[p], nk, ni, nr) ELSE nk := kNaN END END
    ELSE nk := kNaN
    END
  END ToNum;

  PROCEDURE NumR(k, i: INTEGER; r: REAL): REAL;   (* a number as REAL *)
    VAR x: REAL;
  BEGIN
    IF k = kI THEN x := FLT(i) ELSIF k = kR THEN x := r ELSIF k = kInf THEN x := FLT(i) * 3.4E38 ELSE x := 0.0 END
    RETURN x
  END NumR;

  PROCEDURE ToInt32(k, i: INTEGER; r: REAL): INTEGER;   (* for the bit operators *)
    VAR nk, ni: INTEGER; nr: REAL; v: INTEGER;
  BEGIN
    ToNum(k, i, r, nk, ni, nr);
    IF nk = kI THEN v := ni ELSIF (nk = kR) & (nr < 2147483000.0) & (nr > -2147483000.0) THEN
      IF nr >= 0.0 THEN v := FLOOR(nr) ELSE v := -FLOOR(-nr) END
    ELSE v := 0
    END
    RETURN v
  END ToInt32;

  PROCEDURE TypeAtom(k, i: INTEGER): INTEGER;   (* typeof, as an atom *)
    VAR a: INTEGER;
  BEGIN
    IF k = kU THEN a := Atom("undefined") ELSIF k = kNull THEN a := Atom("object") ELSIF k = kB THEN a := Atom("boolean")
    ELSIF (k = kI) OR (k = kR) OR (k = kNaN) OR (k = kInf) THEN a := Atom("number") ELSIF k = kS THEN a := Atom("string")
    ELSIF (k = kF) OR (k = kO) & (oK[i] = oFun) THEN a := Atom("function") ELSE a := Atom("object")
    END
    RETURN a
  END TypeAtom;


  (* ---------- the lexer: source -> tokens ---------- *)

  PROCEDURE Utf8*(VAR b: ARRAY OF CHAR; VAR n: INTEGER; u: INTEGER);
  BEGIN
    IF u < 128 THEN AddCh(b, n, CHR(u))
    ELSIF u < 2048 THEN AddCh(b, n, CHR(192 + u DIV 64)); AddCh(b, n, CHR(128 + u MOD 64))
    ELSIF u < 65536 THEN AddCh(b, n, CHR(224 + u DIV 4096)); AddCh(b, n, CHR(128 + u DIV 64 MOD 64)); AddCh(b, n, CHR(128 + u MOD 64))
    ELSE AddCh(b, n, CHR(240 + u DIV 262144)); AddCh(b, n, CHR(128 + u DIV 4096 MOD 64)); AddCh(b, n, CHR(128 + u DIV 64 MOD 64)); AddCh(b, n, CHR(128 + u MOD 64))
    END
  END Utf8;

  PROCEDURE HexV*(c: CHAR): INTEGER;
    VAR v: INTEGER;
  BEGIN
    IF IsDigit(c) THEN v := ORD(c) - ORD("0") ELSIF (c >= "a") & (c <= "f") THEN v := ORD(c) - ORD("a") + 10
    ELSIF (c >= "A") & (c <= "F") THEN v := ORD(c) - ORD("A") + 10 ELSE v := -1
    END
    RETURN v
  END HexV;

  PROCEDURE Escape(VAR p: INTEGER; VAR b: ARRAY OF CHAR; VAR n: INTEGER);   (* after a backslash at src[p] *)
    VAR c: CHAR; u, k: INTEGER;
  BEGIN
    c := src[p]; INC(p);
    IF c = "n" THEN AddCh(b, n, 0AX) ELSIF c = "t" THEN AddCh(b, n, 9X) ELSIF c = "r" THEN AddCh(b, n, 0DX)
    ELSIF c = "b" THEN AddCh(b, n, 8X) ELSIF c = "f" THEN AddCh(b, n, 0CX) ELSIF c = "v" THEN AddCh(b, n, 0BX)
    ELSIF c = "0" THEN AddCh(b, n, 0X)
    ELSIF c = "x" THEN u := HexV(src[p]) * 16 + HexV(src[p + 1]); p := p + 2; Utf8(b, n, u)
    ELSIF c = "u" THEN
      IF src[p] = "{" THEN INC(p); u := 0; WHILE (p < srcN) & (src[p] # "}") DO u := u * 16 + HexV(src[p]); INC(p) END; INC(p)
      ELSE u := 0; FOR k := 0 TO 3 DO u := u * 16 + HexV(src[p]); INC(p) END;
        IF (u >= 0D800H) & (u < 0DC00H) & (src[p] = "\") & (src[p + 1] = "u") THEN   (* a pair: one letter *)
          p := p + 2;
          u := 65536 + (u - 0D800H) * 1024 + (HexV(src[p]) * 4096 + HexV(src[p + 1]) * 256 + HexV(src[p + 2]) * 16 + HexV(src[p + 3]) - 0DC00H);
          p := p + 4
        END
      END;
      Utf8(b, n, u)
    ELSIF c = 0AX THEN   (* a line continued *)
    ELSE AddCh(b, n, c)
    END
  END Escape;

  PROCEDURE Emit(k, a: INTEGER; nl: BOOLEAN; line: INTEGER);
  BEGIN
    IF ntk < NT - 1 THEN tkK[ntk] := k; tkA[ntk] := a; tkNl[ntk] := nl; tkLine[ntk] := line; tkI[ntk] := 0; tkR[ntk] := 0.0; tkReal[ntk] := FALSE; INC(ntk)
    ELSE Fail("SyntaxError: the program is too long")
    END
  END Emit;

  PROCEDURE RegexOk(): BOOLEAN;   (* may a "/" here start a regular expression? *)
    VAR ok: BOOLEAN; a: INTEGER;
  BEGIN
    IF (ntk = 0) OR (tkK[ntk - 1] = tEnd) THEN ok := TRUE
    ELSE
      a := tkA[ntk - 1];
      IF tkK[ntk - 1] = tPunct THEN ok := ~((a = Atom(")")) OR (a = Atom("]")) OR (a = Atom("}")))
      ELSIF tkK[ntk - 1] = tName THEN
        ok := (a = Atom("return")) OR (a = Atom("typeof")) OR (a = Atom("case")) OR (a = Atom("in")) OR (a = Atom("of"))
          OR (a = Atom("new")) OR (a = Atom("delete")) OR (a = Atom("void")) OR (a = Atom("throw"))
      ELSE ok := FALSE
      END
    END
    RETURN ok
  END RegexOk;

  PROCEDURE Lex(start: INTEGER);   (* src[start .. srcN) -> tokens, after those there are *)
    VAR p, line, n, depth, tsp, k, st, a: INTEGER; nl, isReal, inCls, more: BOOLEAN; c, q: CHAR; x: REAL;
      b: ARRAY 20000 OF CHAR; tstk: ARRAY 64 OF INTEGER; v: INTEGER;
      puncts: ARRAY 40 OF ARRAY 5 OF CHAR; np2: INTEGER;
  BEGIN
    puncts[0] := ">>>="; puncts[1] := "==="; puncts[2] := "!=="; puncts[3] := "**="; puncts[4] := "<<="; puncts[5] := ">>=";
    puncts[6] := ">>>"; puncts[7] := "..."; puncts[8] := "&&="; puncts[9] := "||="; puncts[10] := "??="; puncts[11] := "=>";
    puncts[12] := "=="; puncts[13] := "!="; puncts[14] := "<="; puncts[15] := ">="; puncts[16] := "&&"; puncts[17] := "||";
    puncts[18] := "??"; puncts[19] := "?."; puncts[20] := "++"; puncts[21] := "--"; puncts[22] := "+="; puncts[23] := "-=";
    puncts[24] := "*="; puncts[25] := "/="; puncts[26] := "%="; puncts[27] := "&="; puncts[28] := "|="; puncts[29] := "^=";
    puncts[30] := "**"; puncts[31] := "<<"; puncts[32] := ">>"; np2 := 33;
    p := start; line := 1; depth := 0; tsp := 0;
    WHILE (p <= srcN) & ~err DO
      nl := FALSE; more := TRUE;
      WHILE more DO   (* spaces and comments *)
        more := FALSE;
        WHILE (p < srcN) & IsSpace(src[p]) DO IF src[p] = 0AX THEN nl := TRUE; INC(line) END; INC(p) END;
        IF (p + 1 < srcN) & (src[p] = "/") & (src[p + 1] = "/") THEN
          WHILE (p < srcN) & (src[p] # 0AX) DO INC(p) END; more := TRUE
        ELSIF (p + 1 < srcN) & (src[p] = "/") & (src[p + 1] = "*") THEN
          p := p + 2; WHILE (p + 1 < srcN) & ~((src[p] = "*") & (src[p + 1] = "/")) DO IF src[p] = 0AX THEN nl := TRUE; INC(line) END; INC(p) END;
          p := p + 2; more := TRUE
        END
      END;
      IF p >= srcN THEN Emit(tEnd, 0, TRUE, line); p := srcN + 1
      ELSE
        c := src[p];
        IF IsAlpha(c) OR (c = "\") OR (c = "#") & (p + 1 < srcN) & IsAlpha(src[p + 1]) & (ntk > 0) THEN
          st := p; IF c = "#" THEN INC(p) END; WHILE (p < srcN) & (IsAlpha(src[p]) OR IsDigit(src[p])) DO INC(p) END;
          Emit(tName, AtomOf(src, st, p - st), nl, line)
        ELSIF IsDigit(c) OR (c = ".") & (p + 1 < srcN) & IsDigit(src[p + 1]) THEN
          isReal := FALSE; x := 0.0; v := 0;
          IF (c = "0") & (p + 1 < srcN) & ((src[p + 1] = "x") OR (src[p + 1] = "X") OR (src[p + 1] = "b") OR (src[p + 1] = "B") OR (src[p + 1] = "o") OR (src[p + 1] = "O")) THEN
            q := src[p + 1]; p := p + 2; IF (q = "x") OR (q = "X") THEN k := 16 ELSIF (q = "b") OR (q = "B") THEN k := 2 ELSE k := 8 END;
            WHILE (p < srcN) & ((HexV(src[p]) >= 0) & (HexV(src[p]) < k) OR (src[p] = "_")) DO
              IF src[p] # "_" THEN x := x * FLT(k) + FLT(HexV(src[p])) END; INC(p)
            END
          ELSE
            n := 0;
            WHILE (p < srcN) & (IsDigit(src[p]) OR (src[p] = ".") OR (src[p] = "_") OR
                  ((src[p] = "e") OR (src[p] = "E")) OR ((src[p] = "+") OR (src[p] = "-")) & (n > 0) & ((b[n - 1] = "e") OR (b[n - 1] = "E"))) DO
              IF src[p] # "_" THEN AddCh(b, n, src[p]) END; INC(p)
            END;
            a := AtomStr(AtomOf(b, 0, n)); ParseNum(a, k, v, x); isReal := k = kR;
            IF k = kI THEN x := FLT(v) END
          END;
          Emit(tNum, 0, nl, line);
          IF ~isReal & (x < 2147483000.0) THEN tkI[ntk - 1] := FLOOR(x) ELSE tkReal[ntk - 1] := TRUE; tkR[ntk - 1] := x END
        ELSIF (c = 22X) OR (c = "'") THEN
          q := c; INC(p); n := 0;
          WHILE (p < srcN) & (src[p] # q) & (src[p] # 0AX) DO
            IF src[p] = "\" THEN INC(p); Escape(p, b, n) ELSE AddCh(b, n, src[p]); INC(p) END
          END;
          INC(p); Emit(tStr, AtomOf(b, 0, n), nl, line)
        ELSIF (c = "`") OR (c = "}") & (tsp > 0) & (depth = tstk[tsp - 1]) THEN
          IF c = "}" THEN DEC(tsp) END;
          INC(p); n := 0;
          WHILE (p < srcN) & (src[p] # "`") & ~((src[p] = "$") & (src[p + 1] = "{")) DO
            IF src[p] = "\" THEN INC(p); Escape(p, b, n) ELSE IF src[p] = 0AX THEN INC(line) END; AddCh(b, n, src[p]); INC(p) END
          END;
          a := AtomOf(b, 0, n);
          IF src[p] = "`" THEN INC(p); IF c = "`" THEN Emit(tStr, a, nl, line) ELSE Emit(tTTail, a, nl, line) END
          ELSE p := p + 2; IF c = "`" THEN Emit(tTHead, a, nl, line) ELSE Emit(tTMid, a, nl, line) END;
            IF tsp < 64 THEN tstk[tsp] := depth; INC(tsp) END
          END
        ELSIF (c = "/") & RegexOk() THEN
          st := p; INC(p); inCls := FALSE;
          WHILE (p < srcN) & ((src[p] # "/") OR inCls) & (src[p] # 0AX) DO
            IF src[p] = "\" THEN INC(p) ELSIF src[p] = "[" THEN inCls := TRUE ELSIF src[p] = "]" THEN inCls := FALSE END; INC(p)
          END;
          INC(p); WHILE (p < srcN) & IsAlpha(src[p]) DO INC(p) END;
          Emit(tPunct, Atom("/regex/"), nl, line); tkI[ntk - 1] := AtomOf(src, st, p - st)
        ELSE
          k := 0; a := -1;
          WHILE (a < 0) & (k < np2) DO
            n := 0; WHILE (puncts[k][n] # 0X) & (p + n < srcN) & (src[p + n] = puncts[k][n]) DO INC(n) END;
            IF puncts[k][n] = 0X THEN a := AtomOf(src, p, n); p := p + n END;
            INC(k)
          END;
          IF a < 0 THEN
            IF c = "{" THEN INC(depth) ELSIF c = "}" THEN DEC(depth) END;
            a := AtomOf(src, p, 1); INC(p)
          END;
          Emit(tPunct, a, nl, line)
        END
      END
    END
  END Lex;


  (* ---------- the parser: tokens -> a tree of nodes ---------- *)

  PROCEDURE Node(k: INTEGER): INTEGER;
    VAR x: INTEGER;
  BEGIN
    IF nn >= NN - 1 THEN Fail("SyntaxError: the program is too big"); x := 0
    ELSE x := nn; INC(nn); nK[x] := k; nA[x] := -1; nB[x] := -1; nC[x] := -1; nD[x] := 0; nI[x] := -1; nR[x] := 0.0; nNext[x] := -1
    END
    RETURN x
  END Node;

  PROCEDURE Is(s: ARRAY OF CHAR): BOOLEAN;
  BEGIN RETURN ((tkK[tp] = tPunct) OR (tkK[tp] = tName)) & (tkA[tp] = Atom(s))
  END Is;

  PROCEDURE IsAt(t: INTEGER; s: ARRAY OF CHAR): BOOLEAN;
  BEGIN RETURN (t < ntk) & ((tkK[t] = tPunct) OR (tkK[t] = tName)) & (tkA[t] = Atom(s))
  END IsAt;

  PROCEDURE SynErr(m: ARRAY OF CHAR);
    VAR b: ARRAY 300 OF CHAR; n, k: INTEGER;
  BEGIN
    IF ~err THEN
      n := 0; AddStr(b, n, "SyntaxError: "); AddStr(b, n, m); AddStr(b, n, " (line "); AddInt(b, n, tkLine[tp]); AddStr(b, n, ", near '");
      IF tkK[tp] # tEnd THEN FOR k := 0 TO atLen[tkA[tp]] - 1 DO IF k < 30 THEN AddCh(b, n, atC[atOff[tkA[tp]] + k]) END END ELSE AddStr(b, n, "the end") END;
      AddStr(b, n, "')"); b[n] := 0X; Fail(b)
    END
  END SynErr;

  PROCEDURE Expect(s: ARRAY OF CHAR);
    VAR b: ARRAY 40 OF CHAR; n: INTEGER;
  BEGIN
    IF Is(s) THEN INC(tp) ELSE n := 0; AddStr(b, n, "expected '"); AddStr(b, n, s); AddStr(b, n, "'"); b[n] := 0X; SynErr(b) END
  END Expect;

  PROCEDURE Semi;
  BEGIN
    IF Is(";") THEN INC(tp)
    ELSIF ~(Is("}") OR (tkK[tp] = tEnd) OR tkNl[tp]) THEN SynErr("expected ';'")
    END
  END Semi;

  PROCEDURE Reserved(a: INTEGER): BOOLEAN;
  BEGIN
    RETURN (a = Atom("var")) OR (a = Atom("let")) OR (a = Atom("const")) OR (a = Atom("function")) OR (a = Atom("return"))
      OR (a = Atom("if")) OR (a = Atom("else")) OR (a = Atom("for")) OR (a = Atom("while")) OR (a = Atom("do"))
      OR (a = Atom("break")) OR (a = Atom("continue")) OR (a = Atom("new")) OR (a = Atom("typeof")) OR (a = Atom("delete"))
      OR (a = Atom("void")) OR (a = Atom("in")) OR (a = Atom("instanceof")) OR (a = Atom("throw")) OR (a = Atom("try"))
      OR (a = Atom("catch")) OR (a = Atom("finally")) OR (a = Atom("switch")) OR (a = Atom("case")) OR (a = Atom("default"))
      OR (a = Atom("class")) OR (a = Atom("this"))
  END Reserved;

  PROCEDURE Name(): INTEGER;   (* a name (of a variable) *)
    VAR a: INTEGER;
  BEGIN
    a := 0;
    IF (tkK[tp] = tName) & ~Reserved(tkA[tp]) THEN a := tkA[tp]; INC(tp) ELSE SynErr("expected a name") END
    RETURN a
  END Name;

  PROCEDURE Chain(VAR first, last: INTEGER; x: INTEGER);
  BEGIN IF first < 0 THEN first := x ELSE nNext[last] := x END; last := x
  END Chain;

  PROCEDURE Pattern(): INTEGER;   (* a name, or { a, b: c, d = 1 } / [ a, , b ] to take apart *)
    VAR x, first, last, e: INTEGER;
  BEGIN
    IF Is("{") THEN
      INC(tp); x := Node(eObj); nD[x] := 1; first := -1; last := -1;
      WHILE ~Is("}") & ~err & (tkK[tp] # tEnd) DO
        e := Node(eProp);
        IF Is("...") THEN INC(tp); nD[e] := 2; nA[e] := Pattern()
        ELSE
          IF (tkK[tp] = tName) OR (tkK[tp] = tStr) THEN nI[e] := tkA[tp]; INC(tp) ELSE SynErr("expected a name") END;
          IF Is(":") THEN INC(tp); nA[e] := Pattern() ELSE nA[e] := Node(eName); nI[nA[e]] := nI[e] END;
          IF Is("=") THEN INC(tp); nB[e] := pAssign() END
        END;
        Chain(first, last, e); IF ~Is("}") THEN Expect(",") END
      END;
      Expect("}"); nA[x] := first
    ELSIF Is("[") THEN
      INC(tp); x := Node(eArr); nD[x] := 1; first := -1; last := -1;
      WHILE ~Is("]") & ~err & (tkK[tp] # tEnd) DO
        IF Is(",") THEN e := Node(eHole)
        ELSIF Is("...") THEN INC(tp); e := Node(eSpread); nA[e] := Pattern()
        ELSE e := Node(eProp); nA[e] := Pattern(); IF Is("=") THEN INC(tp); nB[e] := pAssign() END
        END;
        Chain(first, last, e); IF ~Is("]") THEN Expect(",") END
      END;
      Expect("]"); nA[x] := first
    ELSE x := Node(eName); nI[x] := Name()
    END
    RETURN x
  END Pattern;

  PROCEDURE Params(): INTEGER;   (* ( a, b = 1, {c}, ...rest ) *)
    VAR first, last, x: INTEGER;
  BEGIN
    first := -1; last := -1; Expect("(");
    WHILE ~Is(")") & ~err & (tkK[tp] # tEnd) DO
      x := Node(eParam);
      IF Is("...") THEN INC(tp); nD[x] := 1 END;
      nB[x] := Pattern(); IF nK[nB[x]] = eName THEN nI[x] := nI[nB[x]] END;
      IF Is("=") THEN INC(tp); nA[x] := pAssign() END;
      Chain(first, last, x); IF ~Is(")") THEN Expect(",") END
    END;
    Expect(")")
    RETURN first
  END Params;

  PROCEDURE Body(): INTEGER;   (* { statements } -> the first *)
    VAR first, last, x: INTEGER;
  BEGIN
    first := -1; last := -1; Expect("{");
    WHILE ~Is("}") & ~err & (tkK[tp] # tEnd) DO x := pStmt(); IF x >= 0 THEN Chain(first, last, x) END END;
    Expect("}")
    RETURN first
  END Body;

  PROCEDURE FuncRest(name: INTEGER): INTEGER;   (* (params) { body } *)
    VAR x: INTEGER;
  BEGIN x := Node(eFunc); nI[x] := name; nA[x] := Params(); nB[x] := Body()
    RETURN x
  END FuncRest;

  PROCEDURE ParseFunction(): INTEGER;   (* after "function" *)
    VAR name: INTEGER;
  BEGIN
    name := -1; IF Is("*") THEN SynErr("generators (function*) are not known yet") END;
    IF tkK[tp] = tName THEN name := Name() END
    RETURN FuncRest(name)
  END ParseFunction;

  PROCEDURE MemberKey(e: INTEGER);   (* the key of a member: name, "string", number, [computed] *)
  BEGIN
    IF Is("[") THEN INC(tp); nB[e] := pAssign(); Expect("]"); nC[e] := 1
    ELSIF (tkK[tp] = tName) OR (tkK[tp] = tStr) THEN nI[e] := tkA[tp]; INC(tp)
    ELSIF (tkK[tp] = tNum) & ~tkReal[tp] THEN nI[e] := AtomInt(tkI[tp]); INC(tp)
    ELSE SynErr("expected a name of a member")
    END
  END MemberKey;

  PROCEDURE Accessor(VAR kind: INTEGER);   (* get x() / set x() / async x(): the word before the name *)
    VAR n: INTEGER;
  BEGIN
    n := tp + 1;
    IF ((tkK[n] = tName) OR (tkK[n] = tStr) OR (tkK[n] = tNum) OR IsAt(n, "[")) & ~tkNl[n] THEN
      IF Is("get") THEN kind := 2; INC(tp) ELSIF Is("set") THEN kind := 3; INC(tp) ELSIF Is("async") THEN kind := 1; INC(tp) END
    END
  END Accessor;

  PROCEDURE ParseClass(): INTEGER;   (* after "class": [name] [extends expr] { members } *)
    VAR x, first, last, e, f, kind, d: INTEGER; st: BOOLEAN;
  BEGIN
    x := Node(eClass);
    IF (tkK[tp] = tName) & ~Is("extends") THEN nI[x] := Name() END;
    IF Is("extends") THEN INC(tp); nA[x] := pAssign() END;
    d := Node(eFunc); nI[d] := nI[x]; nD[x] := d;   (* the constructor when none is written *)
    Expect("{"); first := -1; last := -1;
    WHILE ~Is("}") & ~err & (tkK[tp] # tEnd) DO
      IF Is(";") THEN INC(tp)
      ELSE
        st := FALSE; kind := 0;
        IF Is("static") & ~IsAt(tp + 1, "(") & ~IsAt(tp + 1, "=") & ~IsAt(tp + 1, ";") THEN INC(tp); st := TRUE END;
        IF st & Is("{") THEN SynErr("static blocks are not known yet") END;
        Accessor(kind);
        IF Is("*") THEN SynErr("generators are not known yet") END;
        e := Node(eProp); nC[e] := 0; MemberKey(e);
        IF Is("(") THEN
          f := FuncRest(nI[e]); nD[f] := kind; nA[e] := f;
          IF kind >= 2 THEN accessors := TRUE END;
          IF st THEN nD[e] := 1 ELSE nD[e] := 0 END;
          IF ~st & (nI[e] = Atom("constructor")) & (nC[e] = 0) THEN nC[x] := f; e := -1 END
        ELSE   (* a field *)
          IF Is("=") THEN INC(tp); nA[e] := pAssign() END;
          IF Is(";") THEN INC(tp) END;
          IF st THEN nD[e] := 3 ELSE nD[e] := 2 END
        END;
        IF e >= 0 THEN Chain(first, last, e) END
      END
    END;
    Expect("}"); nB[x] := first
    RETURN x
  END ParseClass;

  PROCEDURE Args(VAR first: INTEGER);   (* ( a, ...b ) *)
    VAR last, x: INTEGER;
  BEGIN
    first := -1; last := -1; Expect("(");
    WHILE ~Is(")") & ~err & (tkK[tp] # tEnd) DO
      IF Is("...") THEN INC(tp); x := Node(eSpread); nA[x] := pAssign() ELSE x := pAssign() END;
      Chain(first, last, x); IF ~Is(")") THEN Expect(",") END
    END;
    Expect(")")
  END Args;

  PROCEDURE Primary(): INTEGER;
    VAR x, e, first, last, a, k: INTEGER; more: BOOLEAN;
  BEGIN
    x := -1; k := tkK[tp]; a := tkA[tp];
    IF k = tNum THEN
      x := Node(eNum); IF tkReal[tp] THEN nD[x] := 1; nR[x] := tkR[tp] ELSE nI[x] := tkI[tp] END; INC(tp)
    ELSIF k = tStr THEN x := Node(eStr); nI[x] := a; INC(tp)
    ELSIF k = tTHead THEN
      x := Node(eTmpl); first := -1; last := -1;
      e := Node(eStr); nI[e] := a; Chain(first, last, e); INC(tp);
      more := TRUE;
      WHILE more DO
        e := pAssign(); Chain(first, last, e);
        IF err THEN more := FALSE
        ELSIF tkK[tp] = tTMid THEN e := Node(eStr); nI[e] := tkA[tp]; Chain(first, last, e); INC(tp)
        ELSIF tkK[tp] = tTTail THEN e := Node(eStr); nI[e] := tkA[tp]; Chain(first, last, e); INC(tp); more := FALSE
        ELSE SynErr("a template string not closed"); more := FALSE
        END
      END;
      nA[x] := first
    ELSIF Is("(") THEN
      INC(tp); x := pAssign(); WHILE Is(",") DO INC(tp); e := Node(eSeq); nA[e] := x; nB[e] := pAssign(); x := e END; Expect(")")
    ELSIF Is("[") THEN
      INC(tp); x := Node(eArr); first := -1; last := -1;
      WHILE ~Is("]") & ~err & (tkK[tp] # tEnd) DO
        IF Is(",") THEN e := Node(eHole)
        ELSIF Is("...") THEN INC(tp); e := Node(eSpread); nA[e] := pAssign()
        ELSE e := pAssign()
        END;
        Chain(first, last, e); IF ~Is("]") THEN Expect(",") END
      END;
      Expect("]"); nA[x] := first
    ELSIF Is("{") THEN
      INC(tp); x := Node(eObj); first := -1; last := -1;
      WHILE ~Is("}") & ~err & (tkK[tp] # tEnd) DO
        e := Node(eProp); k := 0;
        IF Is("...") THEN INC(tp); nD[e] := 2; nA[e] := pAssign()
        ELSE
          Accessor(k);
          IF Is("[") THEN INC(tp); nD[e] := 1; nB[e] := pAssign(); Expect("]")
          ELSIF (tkK[tp] = tName) OR (tkK[tp] = tStr) THEN nI[e] := tkA[tp]; INC(tp)
          ELSIF tkK[tp] = tNum THEN IF tkReal[tp] THEN SynErr("a key not known yet") ELSE nI[e] := AtomInt(tkI[tp]) END; INC(tp)
          ELSE SynErr("expected a key")
          END;
          IF Is(":") THEN INC(tp); nA[e] := pAssign()
          ELSIF Is("(") THEN nA[e] := FuncRest(nI[e]); nD[nA[e]] := k; IF k >= 2 THEN accessors := TRUE END
          ELSIF (Is(",") OR Is("}")) & (nD[e] = 0) THEN nA[e] := Node(eName); nI[nA[e]] := nI[e]
          ELSE SynErr("expected ':'")
          END
        END;
        Chain(first, last, e); IF ~Is("}") THEN Expect(",") END
      END;
      Expect("}"); nA[x] := first
    ELSIF k = tName THEN
      IF a = Atom("function") THEN INC(tp); x := pFunc()
      ELSIF a = Atom("true") THEN x := Node(eTrue); INC(tp)
      ELSIF a = Atom("false") THEN x := Node(eFalse); INC(tp)
      ELSIF a = Atom("null") THEN x := Node(eNull); INC(tp)
      ELSIF a = Atom("this") THEN x := Node(eThis); INC(tp)
      ELSIF a = Atom("class") THEN INC(tp); x := ParseClass()
      ELSIF a = Atom("super") THEN x := Node(eSuper); INC(tp)
      ELSIF (a = Atom("async")) & IsAt(tp + 1, "function") & ~tkNl[tp + 1] THEN INC(tp); INC(tp); x := pFunc(); nD[x] := 1
      ELSE x := Node(eName); nI[x] := Name()
      END
    ELSIF Is("/regex/") THEN x := Node(eStr); nI[x] := tkI[tp]; nD[x] := 2; INC(tp)
    ELSE SynErr("unexpected")
    END;
    IF x < 0 THEN x := Node(eUndef) END
    RETURN x
  END Primary;

  PROCEDURE Postfix(): INTEGER;
    VAR x, e, a: INTEGER; more: BOOLEAN;
  BEGIN
    IF Is("new") THEN
      INC(tp); x := Node(eNew); e := Primary();
      WHILE Is(".") OR Is("[") DO
        IF Is(".") THEN INC(tp); a := Node(eMem); nA[a] := e; nI[a] := tkA[tp]; INC(tp); e := a
        ELSE INC(tp); a := Node(eIdx); nA[a] := e; nB[a] := pAssign(); Expect("]"); e := a
        END
      END;
      nA[x] := e; IF Is("(") THEN Args(e); nB[x] := e END
    ELSE x := Primary()
    END;
    more := TRUE;
    WHILE more DO
      IF err THEN more := FALSE
      ELSIF Is(".") THEN INC(tp); e := Node(eMem); nA[e] := x; nI[e] := tkA[tp]; INC(tp); x := e
      ELSIF Is("?.") THEN
        INC(tp);
        IF Is("(") THEN e := Node(eCall); nA[e] := x; Args(a); nB[e] := a
        ELSIF Is("[") THEN INC(tp); e := Node(eIdx); nA[e] := x; nB[e] := pAssign(); Expect("]")
        ELSE e := Node(eMem); nA[e] := x; nI[e] := tkA[tp]; INC(tp)
        END;
        nD[e] := 1; x := e
      ELSIF Is("[") THEN INC(tp); e := Node(eIdx); nA[e] := x; nB[e] := pAssign(); Expect("]"); x := e
      ELSIF Is("(") THEN e := Node(eCall); nA[e] := x; Args(a); nB[e] := a; x := e
      ELSIF (Is("++") OR Is("--")) & ~tkNl[tp] THEN
        e := Node(eUpd); nA[e] := x; IF Is("++") THEN nI[e] := 1 ELSE nI[e] := -1 END; INC(tp); x := e; more := FALSE
      ELSE more := FALSE
      END
    END
    RETURN x
  END Postfix;

  PROCEDURE Unary(): INTEGER;
    VAR x, op: INTEGER;
  BEGIN
    op := 0;
    IF Is("!") THEN op := opNot ELSIF Is("-") THEN op := opNeg ELSIF Is("+") THEN op := opPlus ELSIF Is("~") THEN op := opBnot
    ELSIF Is("typeof") THEN op := opTypeof ELSIF Is("void") THEN op := opVoid ELSIF Is("delete") THEN op := opDelete
    ELSIF Is("await") & ~IsAt(tp + 1, ")") & ~IsAt(tp + 1, ";") & ~IsAt(tp + 1, ",") & ~IsAt(tp + 1, "=") THEN op := opAwait
    END;
    IF op # 0 THEN INC(tp); x := Node(eUn); nI[x] := op; nA[x] := Unary()
    ELSIF Is("++") OR Is("--") THEN
      x := Node(eUpd); IF Is("++") THEN nI[x] := 1 ELSE nI[x] := -1 END; nC[x] := 1; INC(tp); nA[x] := Unary()
    ELSE x := Postfix()
    END
    RETURN x
  END Unary;

  PROCEDURE Node2(k, op, x, y: INTEGER): INTEGER;
    VAR e: INTEGER;
  BEGIN e := Node(k); nI[e] := op; nA[e] := x; nB[e] := y
    RETURN e
  END Node2;

  PROCEDURE ToPattern(x: INTEGER): INTEGER;   (* [a, b] = ... : the array written becomes a pattern *)
    VAR e, w, first, last: INTEGER;
  BEGIN
    nD[x] := 1;
    IF nK[x] = eArr THEN
      e := nA[x]; first := -1; last := -1;
      WHILE e >= 0 DO
        IF (nK[e] = eHole) OR (nK[e] = eSpread) THEN w := e
        ELSE w := Node(eProp); nA[w] := e; IF (nK[e] = eObj) OR (nK[e] = eArr) THEN nA[w] := ToPattern(e) END
        END;
        e := nNext[e]; nNext[w] := -1; Chain(first, last, w)
      END;
      nA[x] := first
    END
    RETURN x
  END ToPattern;

  PROCEDURE BinOp(VAR op, prec: INTEGER);   (* the operator at tp, and how strongly it binds; 0 = none *)
  BEGIN
    op := 0; prec := 0;
    IF tkK[tp] = tPunct THEN
      IF Is("??") THEN op := opNullish; prec := 1 ELSIF Is("||") THEN op := opOr; prec := 2 ELSIF Is("&&") THEN op := opAnd; prec := 3
      ELSIF Is("|") THEN op := opBor; prec := 4 ELSIF Is("^") THEN op := opBxor; prec := 5 ELSIF Is("&") THEN op := opBand; prec := 6
      ELSIF Is("==") THEN op := opEq; prec := 7 ELSIF Is("!=") THEN op := opNe; prec := 7
      ELSIF Is("===") THEN op := opSeq; prec := 7 ELSIF Is("!==") THEN op := opSne; prec := 7
      ELSIF Is("<") THEN op := opLt; prec := 8 ELSIF Is(">") THEN op := opGt; prec := 8
      ELSIF Is("<=") THEN op := opLe; prec := 8 ELSIF Is(">=") THEN op := opGe; prec := 8
      ELSIF Is("<<") THEN op := opShl; prec := 9 ELSIF Is(">>") THEN op := opShr; prec := 9 ELSIF Is(">>>") THEN op := opUshr; prec := 9
      ELSIF Is("+") THEN op := opAdd; prec := 10 ELSIF Is("-") THEN op := opSub; prec := 10
      ELSIF Is("*") THEN op := opMul; prec := 11 ELSIF Is("/") THEN op := opDiv; prec := 11 ELSIF Is("%") THEN op := opMod; prec := 11
      ELSIF Is("**") THEN op := opPow; prec := 12
      END
    ELSIF tkK[tp] = tName THEN
      IF Is("instanceof") THEN op := opInst; prec := 8 ELSIF Is("in") THEN op := opIn; prec := 8 END
    END
  END BinOp;

  PROCEDURE Binary(min: INTEGER): INTEGER;
    VAR x, y, op, prec: INTEGER;
  BEGIN
    x := Unary(); BinOp(op, prec);
    WHILE (op # 0) & (prec >= min) & ~err DO
      INC(tp);
      IF op = opPow THEN y := Binary(prec) ELSE y := Binary(prec + 1) END;
      IF (op = opAnd) OR (op = opOr) OR (op = opNullish) THEN x := Node2(eLog, op, x, y) ELSE x := Node2(eBin, op, x, y) END;
      BinOp(op, prec)
    END
    RETURN x
  END Binary;

  PROCEDURE ArrowAhead(): BOOLEAN;   (* ( ... ) => or name => *)
    VAR t, d: INTEGER; r: BOOLEAN;
  BEGIN
    r := FALSE;
    IF (tkK[tp] = tName) & IsAt(tp + 1, "=>") THEN r := TRUE
    ELSIF Is("(") THEN
      t := tp; d := 0;
      REPEAT IF IsAt(t, "(") THEN INC(d) ELSIF IsAt(t, ")") THEN DEC(d) END; INC(t) UNTIL (d = 0) OR (t >= ntk) OR (tkK[t] = tEnd);
      r := IsAt(t, "=>")
    END
    RETURN r
  END ArrowAhead;

  PROCEDURE Assign(): INTEGER;
    VAR x, y, e, op: INTEGER; async: BOOLEAN;
  BEGIN
    async := FALSE;
    IF IsAt(tp, "async") & ~tkNl[tp + 1] & (IsAt(tp + 1, "(") OR (tkK[tp + 1] = tName) & IsAt(tp + 2, "=>")) THEN
      INC(tp); IF ArrowAhead() THEN async := TRUE ELSE DEC(tp) END
    END;
    IF ArrowAhead() THEN
      x := Node(eFunc); nC[x] := 1;
      IF Is("(") THEN nA[x] := Params() ELSE e := Node(eParam); nI[e] := tkA[tp]; nB[e] := Node(eName); nI[nB[e]] := tkA[tp]; INC(tp); nA[x] := e END;
      Expect("=>");
      IF Is("{") THEN nB[x] := Body() ELSE e := Node(sRet); nA[e] := Assign(); nB[x] := e END;
      IF async THEN nD[x] := 1 END
    ELSE
      x := Binary(1);
      IF Is("?") THEN
        INC(tp); e := Node(eCond); nA[e] := x; nB[e] := Assign(); Expect(":"); nC[e] := Assign(); x := e
      ELSIF tkK[tp] = tPunct THEN
        op := -1;
        IF Is("=") THEN op := 0 ELSIF Is("+=") THEN op := opAdd ELSIF Is("-=") THEN op := opSub ELSIF Is("*=") THEN op := opMul
        ELSIF Is("/=") THEN op := opDiv ELSIF Is("%=") THEN op := opMod ELSIF Is("**=") THEN op := opPow
        ELSIF Is("&=") THEN op := opBand ELSIF Is("|=") THEN op := opBor ELSIF Is("^=") THEN op := opBxor
        ELSIF Is("<<=") THEN op := opShl ELSIF Is(">>=") THEN op := opShr ELSIF Is(">>>=") THEN op := opUshr
        ELSIF Is("&&=") THEN op := opAnd ELSIF Is("||=") THEN op := opOr ELSIF Is("??=") THEN op := opNullish
        END;
        IF op >= 0 THEN
          IF (op = 0) & ((nK[x] = eObj) OR (nK[x] = eArr)) THEN x := ToPattern(x) END;
          INC(tp); y := Assign(); e := Node(eAsg); nI[e] := op; nA[e] := x; nB[e] := y; x := e
        END
      END
    END
    RETURN x
  END Assign;

  PROCEDURE Expr(): INTEGER;
    VAR x, e: INTEGER;
  BEGIN
    x := Assign(); WHILE Is(",") DO INC(tp); e := Node(eSeq); nA[e] := x; nB[e] := Assign(); x := e END
    RETURN x
  END Expr;

  PROCEDURE VarDecl(kind: INTEGER): INTEGER;   (* after var / let / const: a, b = 1, {c} = o *)
    VAR x, first, last, d: INTEGER;
  BEGIN
    x := Node(sVar); nI[x] := kind; first := -1; last := -1;
    REPEAT
      IF Is(",") THEN INC(tp) END;
      d := Node(sDecl); nB[d] := Pattern(); IF nK[nB[d]] = eName THEN nI[d] := nI[nB[d]] END;
      IF Is("=") THEN INC(tp); nA[d] := Assign() END;
      Chain(first, last, d)
    UNTIL ~Is(",") OR err;
    nA[x] := first
    RETURN x
  END VarDecl;

  PROCEDURE Stmt(): INTEGER;
    VAR x, e, first, last, kind, t, sw, y, c, d: INTEGER;
  BEGIN
    x := -1;
    IF Is("async") & IsAt(tp + 1, "function") & ~tkNl[tp + 1] THEN
      INC(tp); INC(tp); x := Node(sFunc); e := ParseFunction(); nD[e] := 1; nA[x] := e; nI[x] := nI[e]
    ELSIF Is("{") THEN
      x := Node(sBlock); nA[x] := Body();
      e := nA[x]; WHILE e >= 0 DO IF (nK[e] = sVar) & (nI[e] > 0) OR (nK[e] = sFunc) THEN nC[x] := 1 END; e := nNext[e] END
    ELSIF Is(";") THEN INC(tp); x := Node(sEmpty)
    ELSIF Is("var") OR Is("let") & ((tkK[tp + 1] = tName) OR IsAt(tp + 1, "{") OR IsAt(tp + 1, "[")) OR Is("const") THEN
      IF Is("var") THEN kind := 0 ELSIF Is("let") THEN kind := 1 ELSE kind := 2 END; INC(tp);
      x := VarDecl(kind); Semi
    ELSIF Is("function") THEN
      INC(tp); x := Node(sFunc); e := ParseFunction(); nA[x] := e; nI[x] := nI[e]
    ELSIF Is("if") THEN
      INC(tp); x := Node(sIf); Expect("("); nA[x] := Expr(); Expect(")"); nB[x] := Stmt();
      IF Is("else") THEN INC(tp); nC[x] := Stmt() END
    ELSIF Is("while") THEN
      INC(tp); x := Node(sWhile); Expect("("); nA[x] := Expr(); Expect(")"); nB[x] := Stmt()
    ELSIF Is("do") THEN
      INC(tp); x := Node(sDo); nB[x] := Stmt(); Expect("while"); Expect("("); nA[x] := Expr(); Expect(")"); IF Is(";") THEN INC(tp) END
    ELSIF Is("for") THEN
      INC(tp); Expect("(");
      kind := -1; IF Is("var") THEN kind := 0 ELSIF Is("let") THEN kind := 1 ELSIF Is("const") THEN kind := 2 END;
      t := tp; IF kind >= 0 THEN INC(t) END;
      IF (tkK[t] = tName) & (IsAt(t + 1, "of") OR IsAt(t + 1, "in")) THEN
        IF IsAt(t + 1, "of") THEN x := Node(sForOf) ELSE x := Node(sForIn) END;
        IF kind >= 0 THEN INC(tp); e := Node(sVar); nI[e] := kind; nA[e] := Node(sDecl); nI[nA[e]] := Name(); nB[nA[e]] := Node(eName); nI[nB[nA[e]]] := nI[nA[e]]
        ELSE e := Node(eName); nI[e] := Name()
        END;
        nA[x] := e; INC(tp); nB[x] := Expr(); Expect(")"); nC[x] := Stmt(); IF kind > 0 THEN nI[x] := 1 END
      ELSIF (kind >= 0) & (IsAt(t, "{") OR IsAt(t, "[")) THEN   (* for (const [a, b] of ...) *)
        INC(tp); e := Node(sVar); nI[e] := kind; nA[e] := Node(sDecl); nB[nA[e]] := Pattern();
        IF Is("of") THEN x := Node(sForOf) ELSE x := Node(sForIn) END; INC(tp);
        nA[x] := e; nB[x] := Expr(); Expect(")"); nC[x] := Stmt(); IF kind > 0 THEN nI[x] := 1 END
      ELSE
        x := Node(sFor);
        IF kind >= 0 THEN INC(tp); nA[x] := VarDecl(kind); IF kind > 0 THEN nI[x] := 1 END
        ELSIF ~Is(";") THEN e := Node(sExpr); nA[e] := Expr(); nA[x] := e
        END;
        Expect(";"); IF ~Is(";") THEN nB[x] := Expr() END; Expect(";");
        IF ~Is(")") THEN nC[x] := Expr() END; Expect(")"); nD[x] := Stmt()
      END
    ELSIF Is("return") THEN
      INC(tp); x := Node(sRet); IF ~(Is(";") OR Is("}") OR tkNl[tp] OR (tkK[tp] = tEnd)) THEN nA[x] := Expr() END; Semi
    ELSIF Is("break") THEN INC(tp); x := Node(sBreak); IF (tkK[tp] = tName) & ~tkNl[tp] THEN INC(tp) END; Semi
    ELSIF Is("continue") THEN INC(tp); x := Node(sCont); IF (tkK[tp] = tName) & ~tkNl[tp] THEN INC(tp) END; Semi
    ELSIF Is("throw") THEN INC(tp); x := Node(sThrow); nA[x] := Expr(); Semi
    ELSIF Is("try") THEN
      INC(tp); x := Node(sTry); nA[x] := Body();
      IF Is("catch") THEN
        INC(tp); nB[x] := 1;
        IF Is("(") THEN INC(tp); nI[x] := Name(); Expect(")") END;
        nC[x] := Body()
      END;
      IF Is("finally") THEN INC(tp); nD[x] := Body() ELSE nD[x] := -1 END
    ELSIF Is("switch") THEN
      INC(tp); sw := Node(sSwitch); Expect("("); nA[sw] := Expr(); Expect(")"); Expect("{"); first := -1; last := -1;
      WHILE ~Is("}") & ~err & (tkK[tp] # tEnd) DO
        e := Node(sCase);
        IF Is("default") THEN INC(tp) ELSE Expect("case"); nA[e] := Expr() END;
        Expect(":"); Chain(first, last, e);
        t := -1; kind := -1;
        WHILE ~Is("case") & ~Is("default") & ~Is("}") & ~err & (tkK[tp] # tEnd) DO
          y := Stmt(); IF y >= 0 THEN IF t < 0 THEN t := y ELSE nNext[kind] := y END; kind := y END
        END;
        nB[e] := t
      END;
      Expect("}"); nB[sw] := first; x := sw
    ELSIF (tkK[tp] = tName) & IsAt(tp + 1, ":") & ~Reserved(tkA[tp]) THEN INC(tp); INC(tp); x := Stmt()   (* a label: not used *)
    ELSIF Is("class") THEN   (* class A {} : let A = class A {} *)
      INC(tp); c := ParseClass(); x := Node(sVar); nI[x] := 1; d := Node(sDecl); nI[d] := nI[c];
      nB[d] := Node(eName); nI[nB[d]] := nI[c]; nA[d] := c; nA[x] := d
    ELSE x := Node(sExpr); nA[x] := Expr(); Semi
    END
    RETURN x
  END Stmt;


  (* ---------- throwing ---------- *)

  PROCEDURE ThrowErr*(name: ARRAY OF CHAR; m1, m2, m3: ARRAY OF CHAR);   (* throw new NAME(m1 + m2 + m3) *)
    VAR o, s, n: INTEGER; b: ARRAY 400 OF CHAR;
  BEGIN
    IF ctl # cThrow THEN
      o := NewObj(oErr, errorProto); PushO(o);
      n := 0; AddStr(b, n, m1); AddStr(b, n, m2); AddStr(b, n, m3); s := NewStr(b, n);
      SetOwn(o, aMessage, kS, s, 0.0); SetOwn(o, aName, kS, AtomStr(Atom(name)), 0.0);
      Drop(1); rk := kO; ri := o; rr := 0.0; ctl := cThrow
    END
  END ThrowErr;

  PROCEDURE NodeName(x: INTEGER; VAR b: ARRAY OF CHAR);   (* a short name of an expression, for the messages *)
    VAR n: INTEGER;
  BEGIN
    n := 0;
    IF (x >= 0) & ((nK[x] = eName) OR (nK[x] = eMem)) THEN
      IF nK[x] = eMem THEN
        IF nK[nA[x]] = eName THEN AddKey(b, n, nI[nA[x]], FALSE); AddCh(b, n, ".") ELSIF nK[nA[x]] = eThis THEN AddStr(b, n, "this.") END
      END;
      AddKey(b, n, nI[x], FALSE)
    ELSE AddStr(b, n, "the expression")
    END;
    b[n] := 0X
  END NodeName;

  PROCEDURE KeyName(key: INTEGER; VAR b: ARRAY OF CHAR);
    VAR n: INTEGER;
  BEGIN n := 0; AddKey(b, n, key, FALSE); b[n] := 0X
  END KeyName;

  (* ---------- variables ---------- *)

  PROCEDURE LookupVar(a: INTEGER): INTEGER;   (* the property that holds the variable a, -1 *)
    VAR e, p: INTEGER;
  BEGIN
    e := env; p := -1;
    WHILE (p < 0) & (e >= 0) DO p := FindOwn(e, a); e := oProto[e] END
    RETURN p
  END LookupVar;

  PROCEDURE AssignVar(a, at: INTEGER);   (* a := the value at the stack place at *)
    VAR p: INTEGER;
  BEGIN
    p := LookupVar(a);
    IF p >= 0 THEN pK[p] := sk[at]; pI[p] := si[at]; pR[p] := sr[at] ELSE SetOwn(global, a, sk[at], si[at], sr[at]) END
  END AssignVar;

  PROCEDURE NewFun(n: INTEGER): INTEGER;   (* a closure of the function node n, here *)
    VAR f: INTEGER;
  BEGIN
    f := NewObj(oFun, functionProto); oNode[f] := n; oEnv[f] := env;
    IF nC[n] = 1 THEN oTK[f] := thisK; oTI[f] := thisI END
    RETURN f
  END NewFun;

  PROCEDURE PatNames(x: INTEGER);   (* var: every name of a pattern, declared (undefined) in env *)
    VAR e: INTEGER;
  BEGIN
    IF x >= 0 THEN
      IF nK[x] = eName THEN IF FindOwn(env, nI[x]) < 0 THEN SetOwn(env, nI[x], kU, 0, 0.0) END
      ELSIF (nK[x] = eObj) OR (nK[x] = eArr) THEN e := nA[x]; WHILE e >= 0 DO PatNames(nA[e]); e := nNext[e] END
      END
    END
  END PatNames;

  PROCEDURE Hoist(s: INTEGER; list: BOOLEAN);   (* var and function declarations, at the start of a function *)
    VAR d, f: INTEGER;
  BEGIN
    WHILE s >= 0 DO
      IF (nK[s] = sVar) & (nI[s] = 0) THEN d := nA[s]; WHILE d >= 0 DO PatNames(nB[d]); d := nNext[d] END
      ELSIF nK[s] = sFunc THEN f := NewFun(nA[s]); PushO(f); SetOwn(env, nI[s], kO, f, 0.0); Drop(1)
      ELSIF nK[s] = sBlock THEN Hoist(nA[s], TRUE)
      ELSIF nK[s] = sIf THEN Hoist(nB[s], FALSE); Hoist(nC[s], FALSE)
      ELSIF (nK[s] = sWhile) OR (nK[s] = sDo) THEN Hoist(nB[s], FALSE)
      ELSIF nK[s] = sFor THEN Hoist(nA[s], FALSE); Hoist(nD[s], FALSE)
      ELSIF (nK[s] = sForIn) OR (nK[s] = sForOf) THEN Hoist(nA[s], FALSE); Hoist(nC[s], FALSE)
      ELSIF nK[s] = sTry THEN Hoist(nA[s], TRUE); Hoist(nC[s], TRUE); Hoist(nD[s], TRUE)
      ELSIF nK[s] = sSwitch THEN d := nB[s]; WHILE d >= 0 DO Hoist(nB[d], TRUE); d := nNext[d] END
      END;
      IF list THEN s := nNext[s] ELSE s := -1 END
    END
  END Hoist;

  (* ---------- members ---------- *)

  PROCEDURE StrMethod(a: INTEGER): INTEGER;
    VAR m: INTEGER;
  BEGIN
    m := 0;
    IF a = Atom("charAt") THEN m := nsCharAt ELSIF a = Atom("charCodeAt") THEN m := nsCharCodeAt ELSIF a = Atom("indexOf") THEN m := nsIndexOf
    ELSIF a = Atom("lastIndexOf") THEN m := nsLastIndexOf ELSIF a = Atom("includes") THEN m := nsIncludes ELSIF a = Atom("startsWith") THEN m := nsStartsWith
    ELSIF a = Atom("endsWith") THEN m := nsEndsWith ELSIF a = Atom("slice") THEN m := nsSlice ELSIF a = Atom("substring") THEN m := nsSubstring
    ELSIF a = Atom("substr") THEN m := nsSubstr ELSIF a = Atom("toUpperCase") THEN m := nsUpper ELSIF a = Atom("toLowerCase") THEN m := nsLower
    ELSIF a = Atom("trim") THEN m := nsTrim ELSIF a = Atom("split") THEN m := nsSplit ELSIF a = Atom("replace") THEN m := nsReplace
    ELSIF a = Atom("replaceAll") THEN m := nsReplaceAll ELSIF a = Atom("repeat") THEN m := nsRepeat ELSIF a = Atom("padStart") THEN m := nsPadStart
    ELSIF a = Atom("padEnd") THEN m := nsPadEnd ELSIF a = Atom("concat") THEN m := nsConcat ELSIF a = Atom("at") THEN m := nsAt
    ELSIF a = Atom("trimStart") THEN m := nsTrimStart ELSIF a = Atom("trimEnd") THEN m := nsTrimEnd ELSIF a = Atom("toString") THEN m := nsToString
    ELSIF a = Atom("match") THEN m := nsMatch ELSIF a = Atom("search") THEN m := nsSearch ELSIF a = Atom("matchAll") THEN m := nsMatchAll
    END
    RETURN m
  END StrMethod;

  PROCEDURE ArrMethod(a: INTEGER): INTEGER;
    VAR m: INTEGER;
  BEGIN
    m := 0;
    IF a = Atom("push") THEN m := naPush ELSIF a = Atom("pop") THEN m := naPop ELSIF a = Atom("shift") THEN m := naShift
    ELSIF a = Atom("unshift") THEN m := naUnshift ELSIF a = Atom("join") THEN m := naJoin ELSIF a = Atom("indexOf") THEN m := naIndexOf
    ELSIF a = Atom("includes") THEN m := naIncludes ELSIF a = Atom("slice") THEN m := naSlice ELSIF a = Atom("concat") THEN m := naConcat
    ELSIF a = Atom("reverse") THEN m := naReverse ELSIF a = Atom("forEach") THEN m := naForEach ELSIF a = Atom("map") THEN m := naMap
    ELSIF a = Atom("filter") THEN m := naFilter ELSIF a = Atom("reduce") THEN m := naReduce ELSIF a = Atom("some") THEN m := naSome
    ELSIF a = Atom("every") THEN m := naEvery ELSIF a = Atom("find") THEN m := naFind ELSIF a = Atom("findIndex") THEN m := naFindIndex
    ELSIF a = Atom("sort") THEN m := naSort ELSIF a = Atom("splice") THEN m := naSplice ELSIF a = Atom("fill") THEN m := naFill
    ELSIF a = Atom("lastIndexOf") THEN m := naLastIndexOf ELSIF a = Atom("at") THEN m := naAt ELSIF a = Atom("toString") THEN m := naToString
    ELSIF a = Atom("flat") THEN m := naFlat
    END
    RETURN m
  END ArrMethod;

  PROCEDURE StaticOf(fid, a: INTEGER): INTEGER;   (* Object.keys, Array.isArray, String.fromCharCode, Number.isInteger ... *)
    VAR m: INTEGER;
  BEGIN
    m := 0;
    IF fid = nObject THEN
      IF a = Atom("keys") THEN m := nKeys ELSIF a = Atom("values") THEN m := nValues ELSIF a = Atom("entries") THEN m := nEntries
      ELSIF a = Atom("assign") THEN m := nAssign ELSIF a = Atom("create") THEN m := nCreate ELSIF a = Atom("defineProperty") THEN m := nDefProp
      ELSIF (a = Atom("freeze")) OR (a = Atom("seal")) OR (a = Atom("preventExtensions")) THEN m := nFreeze ELSIF a = Atom("getPrototypeOf") THEN m := nGetProto
      END
    ELSIF fid = nArray THEN IF a = Atom("isArray") THEN m := nIsArray ELSIF a = Atom("from") THEN m := nFrom ELSIF a = Atom("of") THEN m := nArrOf END
    ELSIF fid = nString THEN IF a = Atom("fromCharCode") THEN m := nFromCharCode END
    ELSIF fid = nPromise THEN
      IF a = Atom("resolve") THEN m := nPResolve ELSIF a = Atom("reject") THEN m := nPReject ELSIF a = Atom("all") THEN m := nPAll
      ELSIF a = Atom("allSettled") THEN m := nPAllSettled ELSIF a = Atom("race") THEN m := nPRace
      END
    ELSIF fid = nNumber THEN
      IF a = Atom("isInteger") THEN m := nIsInteger ELSIF a = Atom("parseFloat") THEN m := nParseFloat ELSIF a = Atom("parseInt") THEN m := nParseInt
      ELSIF a = Atom("isNaN") THEN m := nIsNaN
      END
    END
    RETURN m
  END StaticOf;

  PROCEDURE KeyOf(objAt, keyAt: INTEGER): INTEGER;   (* the key for obj[key]: -1 - index for arrays and strings, else an atom *)
    VAR k, key, s, v: INTEGER;
  BEGIN
    k := sk[keyAt];
    IF ((sk[objAt] = kO) & (oK[si[objAt]] = oArr) OR (sk[objAt] = kS)) & (k = kI) & (si[keyAt] >= 0) THEN key := -si[keyAt] - 1
    ELSIF k = kS THEN
      key := StrAtom(si[keyAt]);
      IF (sk[objAt] = kO) & (oK[si[objAt]] = oArr) OR (sk[objAt] = kS) THEN v := ArrIndex(si[keyAt]); IF v >= 0 THEN key := -v - 1 END END
    ELSIF k = kI THEN key := AtomInt(si[keyAt])
    ELSE s := ToStr(keyAt); key := StrAtom(s)
    END
    RETURN key
  END KeyOf;

  PROCEDURE CharAt*(s, idx: INTEGER): INTEGER;   (* the letter idx of s as a string (bytes: UTF-8 letters kept whole when they start there) *)
    VAR b: ARRAY 8 OF CHAR; n, c, k: INTEGER;
  BEGIN
    n := 0;
    IF (idx >= 0) & (idx < SLen(s)) THEN
      c := ORD(SCh(s, idx)); b[0] := SCh(s, idx); n := 1;
      IF c >= 192 THEN k := idx + 1; WHILE (k < SLen(s)) & (ORD(SCh(s, k)) >= 128) & (ORD(SCh(s, k)) < 192) & (n < 4) DO b[n] := SCh(s, k); INC(n); INC(k) END END
    END
    RETURN NewStr(b, n)
  END CharAt;

  PROCEDURE AddKeyAtom(key: INTEGER);   (* "@@" and the name: a symbol, as a string *)
    VAR b: ARRAY 64 OF CHAR; n, k: INTEGER;
  BEGIN
    b[0] := "@"; b[1] := "@"; n := 2; k := 0; WHILE (k < atLen[key]) & (n < 63) DO b[n] := atC[atOff[key] + k]; INC(n); INC(k) END;
    PushS(AtomStr(AtomOf(b, 0, n)))
  END AddKeyAtom;

  PROCEDURE SetterOf(o, key: INTEGER): INTEGER;   (* the setter of key, along the prototypes; -1 *)
    VAR p, s, n: INTEGER; b: ARRAY 64 OF CHAR;
  BEGIN
    s := -1; p := Find(o, key);
    IF (p >= 0) & (pK[p] = kO) & (oK[pI[p]] = oFun) & (oNode[pI[p]] >= 0) & (nD[oNode[pI[p]]] >= 2) THEN
      b[0] := "#"; b[1] := "s"; b[2] := " "; n := 3; s := 0; WHILE (s < atLen[key]) & (n < 63) DO b[n] := atC[atOff[key] + s]; INC(n); INC(s) END;
      p := Find(o, AtomOf(b, 0, n)); s := -2; IF (p >= 0) & (pK[p] = kO) THEN s := pI[p] END
    END
    RETURN s
  END SetterOf;

  PROCEDURE GetMember(at, key: INTEGER);   (* push (the value at at)[key] *)
    VAR k, o, p, m, f: INTEGER; b: ARRAY 64 OF CHAR;
  BEGIN
    k := sk[at]; o := si[at];
    IF (k = kU) OR (k = kNull) THEN
      KeyName(key, b);
      IF k = kU THEN ThrowErr("TypeError", "Cannot read properties of undefined (reading '", b, "')")
      ELSE ThrowErr("TypeError", "Cannot read properties of null (reading '", b, "')")
      END;
      PushU
    ELSIF k = kS THEN
      IF key = aLength THEN PushI(SLen(o))
      ELSIF key < 0 THEN IF -key - 1 < SLen(o) THEN PushS(CharAt(o, -key - 1)) ELSE PushU END
      ELSE m := StrMethod(key); IF m # 0 THEN Push(kF, m, 0.0) ELSE PushU END
      END
    ELSIF (k = kI) OR (k = kR) OR (k = kNaN) OR (k = kInf) THEN
      IF key = Atom("toFixed") THEN Push(kF, nnToFixed, 0.0) ELSIF key = Atom("toString") THEN Push(kF, nnToString, 0.0) ELSE PushU END
    ELSIF k = kF THEN
      m := StaticOf(o, key);
      IF m # 0 THEN Push(kF, m, 0.0)
      ELSIF (o = nSymbol) & (key >= 0) THEN AddKeyAtom(key)   (* Symbol.iterator: "@@iterator" *)
      ELSIF (o = nRegExp) & (key = aPrototype) THEN PushO(regexpProto)
      ELSIF (o = nPromise) & (key = aPrototype) THEN PushO(promiseProto)
      ELSE PushU
      END
    ELSIF k = kO THEN
      IF (oK[o] = oElem) & hGet(o, key) THEN   (* the page: computed (ZyN7Dom1) *)
      ELSIF (oK[o] = oArr) & (key = aLength) THEN PushI(oLen[o])
      ELSIF (oK[o] = oArr) & (key < 0) THEN p := ArrGet(o, -key - 1); IF p >= 0 THEN Push(pK[p], pI[p], pR[p]) ELSE PushU END
      ELSIF (key = aSize) & (FindOwn(o, aItems) >= 0) THEN p := FindOwn(o, aItems); PushI(oLen[pI[p]])   (* a Map, a Set *)
      ELSE
        p := Find(o, key);
        IF (p >= 0) & accessors & (pK[p] = kO) & (oK[pI[p]] = oFun) & (oNode[pI[p]] >= 0) & (nD[oNode[pI[p]]] >= 2) THEN   (* a getter *)
          IF nD[oNode[pI[p]]] = 2 THEN Push(kO, pI[p], 0.0); Push(k, o, 0.0); callP(0) ELSE PushU END
        ELSIF p >= 0 THEN Push(pK[p], pI[p], pR[p])
        ELSIF (oK[o] = oFun) & (key = aPrototype) THEN
          f := NewObj(oPlain, objectProto); PushO(f); SetOwn(o, aPrototype, kO, f, 0.0); SetOwn(f, aConstructor, kO, o, 0.0)
        ELSIF (oK[o] = oFun) & (key = aName) THEN m := oNode[o]; IF (m >= 0) & (nI[m] >= 0) THEN PushS(AtomStr(nI[m])) ELSE PushS(AtomStr(0)) END
        ELSIF (oK[o] = oFun) & (key = Atom("call")) THEN Push(kF, 500, 0.0)
        ELSIF (oK[o] = oFun) & (key = Atom("apply")) THEN Push(kF, 501, 0.0)
        ELSIF oK[o] = oArr THEN m := ArrMethod(key); IF m # 0 THEN Push(kF, m, 0.0) ELSE PushU END
        ELSIF (oK[o] = oElem) & (hMethod(key) # 0) THEN Push(kF, hMethod(key), 0.0)
        ELSIF key = Atom("hasOwnProperty") THEN Push(kF, noHasOwn, 0.0)
        ELSIF key = Atom("toString") THEN Push(kF, noToString, 0.0)
        ELSE PushU
        END
      END
    ELSE PushU
    END
  END GetMember;

  PROCEDURE SetMember(at, key, vat: INTEGER);   (* (the value at at)[key] := the value at vat *)
    VAR k, o, n: INTEGER; nk, ni: INTEGER; nr: REAL; b: ARRAY 64 OF CHAR;
  BEGIN
    k := sk[at]; o := si[at];
    IF (k = kU) OR (k = kNull) THEN
      KeyName(key, b);
      IF k = kU THEN ThrowErr("TypeError", "Cannot set properties of undefined (setting '", b, "')")
      ELSE ThrowErr("TypeError", "Cannot set properties of null (setting '", b, "')")
      END
    ELSIF k = kO THEN
      IF (oK[o] = oElem) & hSet(o, key, vat) THEN   (* the page: it does something (ZyN7Dom1) *)
      ELSIF (oK[o] = oArr) & (key = aLength) THEN
        ToNum(sk[vat], si[vat], sr[vat], nk, ni, nr); IF (nk = kI) & (ni >= 0) THEN n := ni; SetLen(o, n) END
      ELSIF accessors & (key >= 0) & (SetterOf(o, key) # -1) THEN   (* a setter (-2: a getter alone: nothing) *)
        n := SetterOf(o, key); IF n >= 0 THEN PushO(n); Dup(at); Dup(vat); callP(1); Drop(1) END
      ELSE SetOwn(o, key, sk[vat], si[vat], sr[vat])
      END
    END
  END SetMember;

  (* ---------- operators ---------- *)

  PROCEDURE Sqrt(x: REAL): REAL;
    VAR g: REAL; k: INTEGER;
  BEGIN
    IF x <= 0.0 THEN g := 0.0
    ELSE g := x; IF g < 1.0 THEN g := 1.0 END; FOR k := 1 TO 60 DO g := (g + x / g) / 2.0 END
    END
    RETURN g
  END Sqrt;

  PROCEDURE Ln(x: REAL): REAL;   (* x > 0 *)
    VAR k, i: INTEGER; y, y2, t, s: REAL;
  BEGIN
    k := 0; WHILE x >= 2.0 DO x := x / 2.0; INC(k) END; WHILE x < 1.0 DO x := x * 2.0; DEC(k) END;
    y := (x - 1.0) / (x + 1.0); y2 := y * y; t := y; s := 0.0;
    FOR i := 0 TO 20 DO s := s + t / FLT(2 * i + 1); t := t * y2 END
    RETURN 2.0 * s + FLT(k) * 0.6931472
  END Ln;

  PROCEDURE Exp(x: REAL): REAL;
    VAR k, i: INTEGER; s, t: REAL;
  BEGIN
    k := FLOOR(x / 0.6931472); x := x - FLT(k) * 0.6931472;
    s := 1.0; t := 1.0; FOR i := 1 TO 20 DO t := t * x / FLT(i); s := s + t END;
    WHILE k > 0 DO s := s * 2.0; DEC(k) END; WHILE k < 0 DO s := s / 2.0; INC(k) END
    RETURN s
  END Exp;

  PROCEDURE Half(v: INTEGER; VAR hi, lo: INTEGER);   (* 32 bits as two halves of 16 *)
  BEGIN lo := v MOD 65536; hi := (v DIV 65536) MOD 65536
  END Half;

  PROCEDURE Whole(hi, lo: INTEGER): INTEGER;
    VAR v: INTEGER;
  BEGIN IF hi >= 32768 THEN v := (hi - 65536) * 65536 + lo ELSE v := hi * 65536 + lo END
    RETURN v
  END Whole;

  PROCEDURE Bits16(a, b, op: INTEGER): INTEGER;
    VAR r, k, p, x, y, z: INTEGER;
  BEGIN
    r := 0; p := 1;
    FOR k := 0 TO 15 DO
      x := a DIV p MOD 2; y := b DIV p MOD 2;
      IF op = opBand THEN z := x * y ELSIF op = opBor THEN z := x + y - x * y ELSE z := (x + y) MOD 2 END;
      r := r + z * p; p := p * 2
    END
    RETURN r
  END Bits16;

  PROCEDURE BitOp(a, b, op: INTEGER): INTEGER;
    VAR ah, al, bh, bl, h, l, k, r: INTEGER; x: REAL;
  BEGIN
    IF (op = opBand) OR (op = opBor) OR (op = opBxor) THEN
      Half(a, ah, al); Half(b, bh, bl); r := Whole(Bits16(ah, bh, op), Bits16(al, bl, op))
    ELSIF op = opShl THEN
      Half(a, h, l); b := b MOD 32;
      FOR k := 1 TO b DO l := l * 2; h := (h * 2 + l DIV 65536) MOD 65536; l := l MOD 65536 END;
      r := Whole(h, l)
    ELSIF op = opShr THEN b := b MOD 32; r := a; FOR k := 1 TO b DO r := r DIV 2 END
    ELSE   (* >>> : as unsigned; may be above 2^31: then REAL, see Arith *)
      b := b MOD 32; IF a < 0 THEN x := FLT(a) + 4294967296.0 ELSE x := FLT(a) END;
      FOR k := 1 TO b DO x := FLT(FLOOR(x / 2.0)) END;
      IF x < 2147483000.0 THEN r := FLOOR(x) ELSE r := -1 END
    END
    RETURN r
  END BitOp;

  PROCEDURE StrictEq(a, b: INTEGER): BOOLEAN;   (* === of the values at a and b *)
    VAR ka, kb: INTEGER; e: BOOLEAN;
  BEGIN
    ka := sk[a]; kb := sk[b];
    IF (ka = kI) & (kb = kI) THEN e := si[a] = si[b]
    ELSIF ((ka = kI) OR (ka = kR)) & ((kb = kI) OR (kb = kR)) THEN e := NumR(ka, si[a], sr[a]) = NumR(kb, si[b], sr[b])
    ELSIF ka # kb THEN e := FALSE
    ELSIF ka = kNaN THEN e := FALSE
    ELSIF (ka = kU) OR (ka = kNull) THEN e := TRUE
    ELSIF ka = kS THEN e := SameStr(si[a], si[b])
    ELSE e := si[a] = si[b]
    END
    RETURN e
  END StrictEq;

  PROCEDURE LooseEq(a, b: INTEGER): BOOLEAN;
    VAR ka, kb, nk, ni, mk, mi: INTEGER; nr, mr: REAL; e: BOOLEAN;
  BEGIN
    ka := sk[a]; kb := sk[b];
    IF ((ka = kU) OR (ka = kNull)) & ((kb = kU) OR (kb = kNull)) THEN e := TRUE
    ELSIF (ka = kU) OR (ka = kNull) OR (kb = kU) OR (kb = kNull) THEN e := FALSE
    ELSIF (ka = kb) OR (ka = kO) & (kb = kO) THEN e := StrictEq(a, b)
    ELSIF (ka = kO) OR (kb = kO) THEN   (* an object and a primitive: as text *)
      PushS(ToStr(a)); PushS(ToStr(b)); e := SameStr(si[sp - 2], si[sp - 1]); Drop(2)
    ELSE
      ToNum(ka, si[a], sr[a], nk, ni, nr); ToNum(kb, si[b], sr[b], mk, mi, mr);
      IF (nk = kNaN) OR (mk = kNaN) THEN e := FALSE
      ELSIF (nk = kI) & (mk = kI) THEN e := ni = mi
      ELSE e := NumR(nk, ni, nr) = NumR(mk, mi, mr)
      END
    END
    RETURN e
  END LooseEq;

  PROCEDURE Arith(op: INTEGER);   (* the two values on top -> their result *)
    VAR ak, ai, bk, bi, a, b, n, r, k: INTEGER; ar, br, x, y: REAL; isNum: BOOLEAN;
  BEGIN
    a := sp - 2; b := sp - 1;
    IF (op = opAdd) & ((sk[a] = kS) OR (sk[b] = kS) OR (sk[a] = kO) OR (sk[b] = kO)) THEN
      n := 0; AddVal(tb, n, sk[a], si[a], sr[a], FALSE, FALSE, 0); AddVal(tb, n, sk[b], si[b], sr[b], FALSE, FALSE, 0);
      r := NewStr(tb, n); Drop(2); PushS(r)
    ELSIF (op = opLt) OR (op = opGt) OR (op = opLe) OR (op = opGe) THEN
      IF (sk[a] = kS) & (sk[b] = kS) THEN
        r := CmpStr(si[a], si[b]); Drop(2);
        IF op = opLt THEN PushB(r < 0) ELSIF op = opGt THEN PushB(r > 0) ELSIF op = opLe THEN PushB(r <= 0) ELSE PushB(r >= 0) END
      ELSE
        ToNum(sk[a], si[a], sr[a], ak, ai, ar); ToNum(sk[b], si[b], sr[b], bk, bi, br); Drop(2);
        IF (ak = kNaN) OR (bk = kNaN) THEN PushB(FALSE)
        ELSIF (ak = kI) & (bk = kI) THEN
          IF op = opLt THEN PushB(ai < bi) ELSIF op = opGt THEN PushB(ai > bi) ELSIF op = opLe THEN PushB(ai <= bi) ELSE PushB(ai >= bi) END
        ELSE
          x := NumR(ak, ai, ar); y := NumR(bk, bi, br);
          IF op = opLt THEN PushB(x < y) ELSIF op = opGt THEN PushB(x > y) ELSIF op = opLe THEN PushB(x <= y) ELSE PushB(x >= y) END
        END
      END
    ELSIF (op = opEq) OR (op = opNe) THEN isNum := LooseEq(a, b); Drop(2); PushB(isNum = (op = opEq))
    ELSIF (op = opSeq) OR (op = opSne) THEN isNum := StrictEq(a, b); Drop(2); PushB(isNum = (op = opSeq))
    ELSIF (op = opBand) OR (op = opBor) OR (op = opBxor) OR (op = opShl) OR (op = opShr) OR (op = opUshr) THEN
      ai := ToInt32(sk[a], si[a], sr[a]); bi := ToInt32(sk[b], si[b], sr[b]); Drop(2);
      r := BitOp(ai, bi, op);
      IF (op = opUshr) & (r = -1) & (ai < 0) THEN x := FLT(ai) + 4294967296.0; FOR k := 1 TO bi MOD 32 DO x := FLT(FLOOR(x / 2.0)) END; PushR(x)
      ELSE PushI(r)
      END
    ELSE   (* + - * / % ** on numbers *)
      ToNum(sk[a], si[a], sr[a], ak, ai, ar); ToNum(sk[b], si[b], sr[b], bk, bi, br); Drop(2);
      IF (ak = kNaN) OR (bk = kNaN) THEN Push(kNaN, 0, 0.0)
      ELSIF (ak = kI) & (bk = kI) & (op = opAdd) & ~((bi > 0) & (ai > 2147483647 - bi) OR (bi < 0) & (ai < -2147483647 - bi)) THEN PushI(ai + bi)
      ELSIF (ak = kI) & (bk = kI) & (op = opSub) & ~((bi < 0) & (ai > 2147483647 + bi) OR (bi > 0) & (ai < -2147483647 + bi)) THEN PushI(ai - bi)
      ELSIF (ak = kI) & (bk = kI) & (op = opMul) & (ABS(ai) < 46340) & (ABS(bi) < 46340) THEN PushI(ai * bi)
      ELSIF (ak = kI) & (bk = kI) & (op = opMod) & (bi # 0) THEN r := ABS(ai) MOD ABS(bi); IF ai < 0 THEN r := -r END; PushI(r)
      ELSIF (ak = kI) & (bk = kI) & (op = opDiv) & (bi # 0) & (ai MOD bi = 0) THEN PushI(ai DIV bi)
      ELSE
        x := NumR(ak, ai, ar); y := NumR(bk, bi, br);
        IF (op = opAdd) & (ak = kI) & (bk = kI) THEN PushR(FLT(ai DIV 2 + bi DIV 2) * 2.0 + FLT(ai MOD 2 + bi MOD 2))
        ELSIF (op = opSub) & (ak = kI) & (bk = kI) THEN PushR(FLT(ai DIV 2 - bi DIV 2) * 2.0 + FLT(ai MOD 2 - bi MOD 2))
        ELSIF op = opAdd THEN
          IF (ak = kInf) & (bk = kInf) & (ai # bi) THEN Push(kNaN, 0, 0.0) ELSIF ak = kInf THEN Push(kInf, ai, 0.0) ELSIF bk = kInf THEN Push(kInf, bi, 0.0) ELSE PushR(x + y) END
        ELSIF op = opSub THEN
          IF (ak = kInf) & (bk = kInf) & (ai = bi) THEN Push(kNaN, 0, 0.0) ELSIF ak = kInf THEN Push(kInf, ai, 0.0) ELSIF bk = kInf THEN Push(kInf, -bi, 0.0) ELSE PushR(x - y) END
        ELSIF op = opMul THEN PushR(x * y)
        ELSIF op = opDiv THEN
          IF y = 0.0 THEN IF x = 0.0 THEN Push(kNaN, 0, 0.0) ELSIF x > 0.0 THEN Push(kInf, 1, 0.0) ELSE Push(kInf, -1, 0.0) END
          ELSIF bk = kInf THEN PushI(0)
          ELSE PushR(x / y)
          END
        ELSIF op = opMod THEN
          IF (y = 0.0) OR (ak = kInf) THEN Push(kNaN, 0, 0.0) ELSIF bk = kInf THEN PushR(x)
          ELSE r := FLOOR(ABS(x) / ABS(y)); x := ABS(x) - FLT(r) * ABS(y); IF NumR(ak, ai, ar) < 0.0 THEN x := -x END; PushR(x)
          END
        ELSE   (* ** *)
          IF (bk = kI) & (bi >= 0) THEN r := bi; x := NumR(ak, ai, ar); y := 1.0; WHILE r > 0 DO y := y * x; DEC(r) END; PushR(y)
          ELSIF (bk = kI) & (bi < 0) THEN r := -bi; x := NumR(ak, ai, ar); y := 1.0; WHILE r > 0 DO y := y * x; DEC(r) END; IF y = 0.0 THEN Push(kInf, 1, 0.0) ELSE PushR(1.0 / y) END
          ELSIF x > 0.0 THEN PushR(Exp(y * Ln(x)))
          ELSIF x = 0.0 THEN PushI(0)
          ELSE Push(kNaN, 0, 0.0)
          END
        END
      END
    END
  END Arith;


  (* ---------- the built-in functions ---------- *)

  PROCEDURE Ret*(base, k, i: INTEGER; r: REAL);   (* the result of a native: in the place of the function *)
  BEGIN sk[base] := k; si[base] := i; sr[base] := r; sp := base + 1
  END Ret;

  PROCEDURE ArgNum(base, argc, j: INTEGER; VAR k, i: INTEGER; VAR r: REAL);
  BEGIN IF j < argc THEN ToNum(sk[base + 2 + j], si[base + 2 + j], sr[base + 2 + j], k, i, r) ELSE k := kNaN; i := 0; r := 0.0 END
  END ArgNum;

  PROCEDURE ArgInt*(base, argc, j, def: INTEGER): INTEGER;   (* a whole number, toward zero *)
    VAR k, i: INTEGER; r: REAL;
  BEGIN
    IF (j < argc) & (sk[base + 2 + j] # kU) THEN
      ToNum(sk[base + 2 + j], si[base + 2 + j], sr[base + 2 + j], k, i, r);
      IF k = kI THEN def := i ELSIF k = kR THEN IF r > 2.0E9 THEN def := 2000000000 ELSIF r < -2.0E9 THEN def := -2000000000 ELSIF r >= 0.0 THEN def := FLOOR(r) ELSE def := -FLOOR(-r) END
      ELSIF k = kInf THEN IF i > 0 THEN def := 2000000000 ELSE def := -2000000000 END
      ELSIF k = kNaN THEN def := 0
      END
    END
    RETURN def
  END ArgInt;

  PROCEDURE ArgStr*(base, argc, j: INTEGER): INTEGER;
    VAR s: INTEGER;
  BEGIN IF j < argc THEN s := ToStr(base + 2 + j) ELSE s := AtomStr(Atom("undefined")) END
    RETURN s
  END ArgStr;

  PROCEDURE Clamp(v, len: INTEGER): INTEGER;   (* an index that may count from the end *)
  BEGIN IF v < 0 THEN v := v + len; IF v < 0 THEN v := 0 END ELSIF v > len THEN v := len END
    RETURN v
  END Clamp;

  PROCEDURE IndexIn(s, sub, from: INTEGER): INTEGER;
    VAR n, m, k, j, r: INTEGER; ok: BOOLEAN;
  BEGIN
    n := SLen(s); m := SLen(sub); r := -1; IF from < 0 THEN from := 0 END; k := from;
    WHILE (r < 0) & (k + m <= n) DO
      ok := TRUE; j := 0; WHILE ok & (j < m) DO IF SCh(s, k + j) # SCh(sub, j) THEN ok := FALSE END; INC(j) END;
      IF ok THEN r := k END; INC(k)
    END
    RETURN r
  END IndexIn;

  PROCEDURE Sub*(s, a, b: INTEGER): INTEGER;   (* s[a .. b) as a new string *)
    VAR n, k: INTEGER;
  BEGIN
    n := 0; IF a < 0 THEN a := 0 END; IF b > SLen(s) THEN b := SLen(s) END;
    AddS(tb, n, s, a, b)
    RETURN NewStr(tb, n)
  END Sub;

  PROCEDURE Call1(fnAt, thisAt: INTEGER; k, i: INTEGER; r: REAL; idx, arrAt: INTEGER);   (* fn(value, idx, arr) -> on top *)
  BEGIN
    Dup(fnAt); IF thisAt >= 0 THEN Dup(thisAt) ELSE PushU END;
    Push(k, i, r); PushI(idx); Dup(arrAt); callP(3)
  END Call1;

  PROCEDURE HexC(v: INTEGER): CHAR;
    VAR c: CHAR;
  BEGIN IF v < 10 THEN c := CHR(ORD("0") + v) ELSE c := CHR(ORD("a") + v - 10) END
    RETURN c
  END HexC;

  PROCEDURE JsonStr(VAR b: ARRAY OF CHAR; VAR n: INTEGER; s: INTEGER);
    VAR k: INTEGER; c: CHAR;
  BEGIN
    AddCh(b, n, 22X);
    FOR k := 0 TO SLen(s) - 1 DO
      c := SCh(s, k);
      IF c = 22X THEN AddCh(b, n, "\"); AddCh(b, n, 22X) ELSIF c = "\" THEN AddCh(b, n, "\"); AddCh(b, n, "\") ELSIF c = 0AX THEN AddStr(b, n, "\n")
      ELSIF c = 0DX THEN AddStr(b, n, "\r") ELSIF c = 9X THEN AddStr(b, n, "\t") ELSIF ORD(c) < 32 THEN AddStr(b, n, "\u00"); AddCh(b, n, CHR(ORD("0") + ORD(c) DIV 16)); c := HexC(ORD(c) MOD 16); AddCh(b, n, c)
      ELSE AddCh(b, n, c)
      END
    END;
    AddCh(b, n, 22X)
  END JsonStr;

  PROCEDURE JsonNl(VAR b: ARRAY OF CHAR; VAR n: INTEGER; ind, lvl: INTEGER);
    VAR k: INTEGER;
  BEGIN IF ind > 0 THEN AddCh(b, n, 0AX); FOR k := 1 TO ind * lvl DO AddCh(b, n, " ") END END
  END JsonNl;

  PROCEDURE Json(VAR b: ARRAY OF CHAR; VAR n: INTEGER; k, i: INTEGER; r: REAL; ind, lvl: INTEGER);
    VAR p, m: INTEGER; first: BOOLEAN;
  BEGIN
    IF (k = kU) OR (k = kF) OR (k = kO) & (oK[i] = oFun) THEN AddStr(b, n, "null")
    ELSIF (k = kNaN) OR (k = kInf) THEN AddStr(b, n, "null")
    ELSIF k = kS THEN JsonStr(b, n, i)
    ELSIF (k = kO) & (oK[i] = oArr) THEN
      IF lvl > 30 THEN AddStr(b, n, "null")
      ELSE
        AddCh(b, n, "[");
        FOR m := 0 TO oLen[i] - 1 DO
          IF m > 0 THEN AddCh(b, n, ",") END; JsonNl(b, n, ind, lvl + 1);
          p := ArrGet(i, m); IF p >= 0 THEN Json(b, n, pK[p], pI[p], pR[p], ind, lvl + 1) ELSE AddStr(b, n, "null") END
        END;
        IF oLen[i] > 0 THEN JsonNl(b, n, ind, lvl) END; AddCh(b, n, "]")
      END
    ELSIF k = kO THEN
      IF lvl > 30 THEN AddStr(b, n, "null")
      ELSE
        AddCh(b, n, "{"); first := TRUE; p := oFirst[i];
        WHILE p >= 0 DO
          IF ~((pK[p] = kU) OR (pK[p] = kF) OR (pK[p] = kO) & (oK[pI[p]] = oFun)) THEN
            IF ~first THEN AddCh(b, n, ",") END; first := FALSE; JsonNl(b, n, ind, lvl + 1);
            AddCh(b, n, 22X); AddKey(b, n, pKey[p], FALSE); AddCh(b, n, 22X); AddCh(b, n, ":"); IF ind > 0 THEN AddCh(b, n, " ") END;
            Json(b, n, pK[p], pI[p], pR[p], ind, lvl + 1)
          END;
          p := pNext[p]
        END;
        IF ~first THEN JsonNl(b, n, ind, lvl) END; AddCh(b, n, "}")
      END
    ELSE AddVal(b, n, k, i, r, FALSE, FALSE, 0)
    END
  END Json;

  PROCEDURE NativeObj(id, base, argc: INTEGER);   (* the global functions *)
    VAR k, i, k2, i2, n, s, o, r, j, p, q, rad: INTEGER; x, y: REAL; neg, any: BOOLEAN; c: CHAR;
  BEGIN
    IF id = nLog THEN
      n := 0;
      FOR j := 0 TO argc - 1 DO IF j > 0 THEN AddCh(tb, n, " ") END; AddVal(tb, n, sk[base + 2 + j], si[base + 2 + j], sr[base + 2 + j], TRUE, FALSE, 0) END;
      FOR j := 0 TO n - 1 DO File.Write(outH, ORD(tb[j])) END; File.Write(outH, 10);
      Ret(base, kU, 0, 0.0)
    ELSIF (id = nFloor) OR (id = nCeil) OR (id = nRound) OR (id = nTrunc) OR (id = nAbs) OR (id = nSign) OR (id = nSqrt) THEN
      ArgNum(base, argc, 0, k, i, x);
      IF (k = kI) & (id # nAbs) & (id # nSign) & (id # nSqrt) THEN Ret(base, kI, i, 0.0)
      ELSIF k = kNaN THEN Ret(base, kNaN, 0, 0.0)
      ELSIF k = kInf THEN IF id = nSign THEN Ret(base, kI, i, 0.0) ELSIF (id = nAbs) OR (id = nSqrt) & (i > 0) THEN Ret(base, kInf, 1, 0.0) ELSIF id = nSqrt THEN Ret(base, kNaN, 0, 0.0) ELSE Ret(base, kInf, i, 0.0) END
      ELSE
        IF k = kI THEN x := FLT(i) END; sp := base;
        IF id = nFloor THEN PushR(FLT(FLOOR(x))) ELSIF id = nCeil THEN IF FLT(FLOOR(x)) = x THEN PushR(x) ELSE PushR(FLT(FLOOR(x) + 1)) END
        ELSIF id = nRound THEN PushR(FLT(FLOOR(x + 0.5))) ELSIF id = nTrunc THEN IF x >= 0.0 THEN PushR(FLT(FLOOR(x))) ELSE PushR(-FLT(FLOOR(-x))) END
        ELSIF id = nAbs THEN PushR(ABS(x)) ELSIF id = nSign THEN IF x > 0.0 THEN PushI(1) ELSIF x < 0.0 THEN PushI(-1) ELSE PushI(0) END
        ELSE IF x < 0.0 THEN Push(kNaN, 0, 0.0) ELSE PushR(Sqrt(x)) END
        END
      END
    ELSIF (id = nMax) OR (id = nMin) THEN
      IF argc = 0 THEN IF id = nMax THEN Ret(base, kInf, -1, 0.0) ELSE Ret(base, kInf, 1, 0.0) END
      ELSE
        ToNum(sk[base + 2], si[base + 2], sr[base + 2], k, i, x); any := k = kNaN;
        FOR j := 1 TO argc - 1 DO
          ToNum(sk[base + 2 + j], si[base + 2 + j], sr[base + 2 + j], k2, i2, y);
          IF k2 = kNaN THEN any := TRUE
          ELSIF (id = nMax) & (NumR(k2, i2, y) > NumR(k, i, x)) OR (id = nMin) & (NumR(k2, i2, y) < NumR(k, i, x)) THEN k := k2; i := i2; x := y
          END
        END;
        IF any THEN Ret(base, kNaN, 0, 0.0) ELSE Ret(base, k, i, x) END
      END
    ELSIF id = nPow THEN
      ArgNum(base, argc, 0, k, i, x); ArgNum(base, argc, 1, k2, i2, y); sp := base; Push(k, i, x); Push(k2, i2, y); Arith(opPow)
    ELSIF id = nRandom THEN
      p := seed DIV 127773; q := seed MOD 127773; seed := 16807 * q - 2836 * p; IF seed <= 0 THEN seed := seed + 2147483647 END;
      Ret(base, kR, 0, FLT(seed) / 2147483647.0)
    ELSIF (id = nParseInt) OR (id = nParseFloat) THEN
      s := ArgStr(base, argc, 0); n := SLen(s); p := 0; WHILE (p < n) & IsSpace(SCh(s, p)) DO INC(p) END;
      neg := FALSE; IF (p < n) & ((SCh(s, p) = "-") OR (SCh(s, p) = "+")) THEN neg := SCh(s, p) = "-"; INC(p) END;
      IF id = nParseInt THEN
        rad := ArgInt(base, argc, 1, 0);
        IF ((rad = 0) OR (rad = 16)) & (p + 1 < n) & (SCh(s, p) = "0") & ((SCh(s, p + 1) = "x") OR (SCh(s, p + 1) = "X")) THEN rad := 16; p := p + 2 END;
        IF rad = 0 THEN rad := 10 END;
        x := 0.0; any := FALSE;
        j := 0;
        WHILE (p < n) & (j >= 0) DO
          j := HexV(SCh(s, p));
          IF (j < 0) & (SCh(s, p) >= "g") & (SCh(s, p) <= "z") THEN j := ORD(SCh(s, p)) - ORD("a") + 10 END;
          IF (j >= 0) & (j < rad) THEN x := x * FLT(rad) + FLT(j); any := TRUE; INC(p) ELSE j := -1 END
        END;
        IF ~any THEN Ret(base, kNaN, 0, 0.0) ELSE IF neg THEN x := -x END; sp := base; PushR(x) END
      ELSE
        q := p; WHILE (q < n) & (IsDigit(SCh(s, q)) OR (SCh(s, q) = ".")) DO INC(q) END;
        IF (q < n) & ((SCh(s, q) = "e") OR (SCh(s, q) = "E")) THEN
          INC(q); IF (q < n) & ((SCh(s, q) = "-") OR (SCh(s, q) = "+")) THEN INC(q) END; WHILE (q < n) & IsDigit(SCh(s, q)) DO INC(q) END
        END;
        n := 0; IF neg THEN AddCh(tb, n, "-") END; AddS(tb, n, s, p, q);
        IF (q - p >= 8) & (SCh(s, p) = "I") THEN Ret(base, kInf, 1, 0.0)
        ELSE r := AtomStr(AtomOf(tb, 0, n)); ParseNum(r, k, i, x); Ret(base, k, i, x)
        END
      END
    ELSIF id = nIsNaN THEN ArgNum(base, argc, 0, k, i, x); sp := base; PushB(k = kNaN)
    ELSIF id = nIsInteger THEN
      IF argc > 0 THEN k := sk[base + 2]; x := sr[base + 2] ELSE k := kU; x := 0.0 END; sp := base; PushB((k = kI) OR (k = kR) & (FLT(FLOOR(x)) = x))
    ELSIF id = nString THEN IF argc = 0 THEN Ret(base, kS, AtomStr(0), 0.0) ELSE s := ToStr(base + 2); Ret(base, kS, s, 0.0) END
    ELSIF id = nNumber THEN IF argc = 0 THEN Ret(base, kI, 0, 0.0) ELSE ArgNum(base, argc, 0, k, i, x); Ret(base, k, i, x) END
    ELSIF id = nBoolean THEN IF argc = 0 THEN Ret(base, kB, 0, 0.0) ELSE sp := base; PushB(Truthy(sk[base + 2], si[base + 2], sr[base + 2])) END
    ELSIF id = nIsArray THEN sp := base; PushB((argc > 0) & (sk[base + 2] = kO) & (oK[si[base + 2]] = oArr))
    ELSIF (id = nKeys) OR (id = nValues) OR (id = nEntries) THEN
      r := NewArr(); PushO(r);
      IF (argc > 0) & (sk[base + 2] = kO) THEN
        o := si[base + 2];
        IF oK[o] = oArr THEN
          FOR j := 0 TO oLen[o] - 1 DO
            p := ArrGet(o, j);
            IF p >= 0 THEN
              IF id = nKeys THEN ArrPush(r, kS, AtomStr(AtomInt(j)), 0.0)
              ELSIF id = nValues THEN ArrPush(r, pK[p], pI[p], pR[p])
              ELSE q := NewArr(); ArrPush(r, kO, q, 0.0); ArrPush(q, kS, AtomStr(AtomInt(j)), 0.0); ArrPush(q, pK[p], pI[p], pR[p])
              END
            END
          END
        ELSE
          p := oFirst[o];
          WHILE p >= 0 DO
            IF pKey[p] >= 0 THEN
              IF id = nKeys THEN ArrPush(r, kS, AtomStr(pKey[p]), 0.0)
              ELSIF id = nValues THEN ArrPush(r, pK[p], pI[p], pR[p])
              ELSE q := NewArr(); ArrPush(r, kO, q, 0.0); ArrPush(q, kS, AtomStr(pKey[p]), 0.0); ArrPush(q, pK[p], pI[p], pR[p])
              END
            END;
            p := pNext[p]
          END
        END
      END;
      Ret(base, kO, r, 0.0)
    ELSIF id = nAssign THEN
      IF (argc > 0) & (sk[base + 2] = kO) THEN
        o := si[base + 2];
        FOR j := 1 TO argc - 1 DO
          IF sk[base + 2 + j] = kO THEN p := oFirst[si[base + 2 + j]]; WHILE p >= 0 DO SetOwn(o, pKey[p], pK[p], pI[p], pR[p]); p := pNext[p] END END
        END;
        Ret(base, kO, o, 0.0)
      ELSE Ret(base, kU, 0, 0.0)
      END
    ELSIF id = nStringify THEN
      IF (argc = 0) OR (sk[base + 2] = kU) THEN Ret(base, kU, 0, 0.0)
      ELSE j := ArgInt(base, argc, 2, 0); n := 0; Json(tb, n, sk[base + 2], si[base + 2], sr[base + 2], j, 0); s := NewStr(tb, n); Ret(base, kS, s, 0.0)
      END
    ELSIF (id = nError) OR (id >= 30) & (id <= 33) THEN
      IF sk[base + 1] = kO THEN o := si[base + 1] ELSE o := NewObj(oErr, errorProto) END; sk[base] := kO; si[base] := o;   (* super(message) in a class: on this *)
      IF (argc > 0) & (sk[base + 2] # kU) THEN s := ToStr(base + 2); SetOwn(o, aMessage, kS, s, 0.0) END;
      IF id = 30 THEN SetOwn(o, aName, kS, AtomStr(Atom("TypeError")), 0.0) ELSIF id = 31 THEN SetOwn(o, aName, kS, AtomStr(Atom("RangeError")), 0.0)
      ELSIF id = 32 THEN SetOwn(o, aName, kS, AtomStr(Atom("SyntaxError")), 0.0) ELSIF id = 33 THEN SetOwn(o, aName, kS, AtomStr(Atom("ReferenceError")), 0.0)
      END;
      sp := base + 1
    ELSIF id = nFromCharCode THEN
      n := 0; FOR j := 0 TO argc - 1 DO k := ArgInt(base, argc, j, 0); Utf8(tb, n, k) END; s := NewStr(tb, n); Ret(base, kS, s, 0.0)
    ELSIF id = nArray THEN
      r := NewArr(); sk[base] := kO; si[base] := r;
      IF (argc = 1) & (sk[base + 2] = kI) THEN oLen[r] := si[base + 2]
      ELSE FOR j := 0 TO argc - 1 DO ArrPush(r, sk[base + 2 + j], si[base + 2 + j], sr[base + 2 + j]) END
      END;
      sp := base + 1
    ELSIF id = nObject THEN
      IF (argc > 0) & (sk[base + 2] = kO) THEN Ret(base, kO, si[base + 2], 0.0) ELSE o := NewObj(oPlain, objectProto); Ret(base, kO, o, 0.0) END
    ELSE c := "?"; ThrowErr("TypeError", "a function not known", "", ""); Ret(base, kU, 0, 0.0)
    END
  END NativeObj;


  (* ---------- little things ZyN7 v3 needs everywhere ---------- *)

  PROCEDURE B2I0(b: BOOLEAN): INTEGER;
    VAR i: INTEGER;
  BEGIN IF b THEN i := 1 ELSE i := 0 END
    RETURN i
  END B2I0;

  PROCEDURE Iterable*(at: INTEGER);   (* a Map or a Set at the stack place at: its items (an array) instead *)
    VAR p: INTEGER;
  BEGIN
    IF sk[at] = kO THEN p := FindOwn(si[at], aItems); IF (p >= 0) & (pK[p] = kO) THEN si[at] := pI[p] END END
  END Iterable;

  PROCEDURE ObjOf0(o, key: INTEGER): INTEGER;   (* the object in o's own property key; -1 *)
    VAR p, r: INTEGER;
  BEGIN r := -1; IF o >= 0 THEN p := FindOwn(o, key); IF (p >= 0) & (pK[p] = kO) THEN r := pI[p] END END
    RETURN r
  END ObjOf0;

  PROCEDURE IntOf0(o, key: INTEGER): INTEGER;
    VAR p, v: INTEGER;
  BEGIN p := FindOwn(o, key); v := 0; IF (p >= 0) & (pK[p] = kI) THEN v := pI[p] END
    RETURN v
  END IntOf0;

  PROCEDURE ArrRemove*(a, k, i: INTEGER): BOOLEAN;   (* the element (k, i) out of the array a; those after it move down *)
    VAR p, q, nx: INTEGER; found: BOOLEAN;
  BEGIN
    p := oFirst[a]; q := -1; found := FALSE;
    WHILE p >= 0 DO
      nx := pNext[p];
      IF found THEN pKey[p] := pKey[p] + 1; q := p
      ELSIF (pK[p] = k) & (pI[p] = i) THEN
        found := TRUE;
        IF q >= 0 THEN pNext[q] := nx ELSE oFirst[a] := nx END;
        IF oLast[a] = p THEN oLast[a] := q END;
        pNext[p] := pFreeL; pFreeL := p
      ELSE q := p
      END;
      p := nx
    END;
    IF found THEN DEC(oLen[a]) END
    RETURN found
  END ArrRemove;

  PROCEDURE ArrInsert*(a, bk, bi, k, i: INTEGER): BOOLEAN;   (* (k, i) into the array a before the element (bk, bi); FALSE: no such element *)
    VAR p, q, nw: INTEGER; found: BOOLEAN;
  BEGIN
    p := oFirst[a]; q := -1; WHILE (p >= 0) & ~((pK[p] = bk) & (pI[p] = bi)) DO q := p; p := pNext[p] END;
    found := p >= 0;
    IF found THEN
      nw := NewProp(); pKey[nw] := pKey[p]; pK[nw] := k; pI[nw] := i; pR[nw] := 0.0;
      pNext[nw] := p; IF q >= 0 THEN pNext[q] := nw ELSE oFirst[a] := nw END;
      WHILE p >= 0 DO pKey[p] := pKey[p] - 1; p := pNext[p] END;
      INC(oLen[a])
    END
    RETURN found
  END ArrInsert;


  (* ---------- regular expressions (ZyN7 v3): /pattern/flags, a backtracking matcher on a tree of nodes ---------- *)

  PROCEDURE RxNode(k: INTEGER): INTEGER;
    VAR x: INTEGER;
  BEGIN
    IF rxN >= RN - 1 THEN rxBad := TRUE; x := RN - 1
    ELSE x := rxN; INC(rxN)
    END;
    rxK[x] := k; rxA[x] := 0; rxB[x] := 0; rxNext[x] := -1; rxSub[x] := -1; rxAlt[x] := -1; rxMin[x] := 0; rxMax[x] := 0; rxLazy[x] := FALSE
    RETURN x
  END RxNode;

  PROCEDURE RxCh(): CHAR;   (* the letter of the pattern at rxPos; 0X at the end *)
    VAR c: CHAR;
  BEGIN IF rxPos < rxPn THEN c := SCh(rxP, rxPos) ELSE c := 0X END
    RETURN c
  END RxCh;

  PROCEDURE RxRange(lo, hi: INTEGER);
  BEGIN IF clN < RN THEN clLo[clN] := lo; clHi[clN] := hi; INC(clN) ELSE rxBad := TRUE END
  END RxRange;

  PROCEDURE RxHex(n: INTEGER): INTEGER;   (* n hex digits after the escape letter; -1 if they are not there *)
    VAR v, k, d: INTEGER;
  BEGIN
    v := 0; k := 0;
    WHILE (k < n) & (v >= 0) DO d := HexV(RxCh()); IF d < 0 THEN v := -1 ELSE v := v * 16 + d; INC(rxPos) END; INC(k) END
    RETURN v
  END RxHex;

  PROCEDURE RxEsc(VAR cls: INTEGER): INTEGER;   (* after \: a letter's code; or cls < 0: a set (-1 \d, -2 \w, -3 \s, -4 -5 -6 their opposites) *)
    VAR c: CHAR; v: INTEGER;
  BEGIN
    c := RxCh(); INC(rxPos); cls := 0; v := ORD(c);
    IF c = "d" THEN cls := -1 ELSIF c = "w" THEN cls := -2 ELSIF c = "s" THEN cls := -3
    ELSIF c = "D" THEN cls := -4 ELSIF c = "W" THEN cls := -5 ELSIF c = "S" THEN cls := -6
    ELSIF c = "n" THEN v := 10 ELSIF c = "t" THEN v := 9 ELSIF c = "r" THEN v := 13 ELSIF c = "f" THEN v := 12 ELSIF c = "v" THEN v := 11
    ELSIF c = "0" THEN v := 0
    ELSIF c = "x" THEN v := RxHex(2); IF v < 0 THEN v := ORD("x") END
    ELSIF c = "u" THEN
      IF RxCh() = "{" THEN INC(rxPos); v := 0; WHILE (RxCh() # "}") & (RxCh() # 0X) DO v := v * 16 + HexV(RxCh()); INC(rxPos) END; INC(rxPos)
      ELSE v := RxHex(4); IF v < 0 THEN v := ORD("u") END
      END
    END
    RETURN v
  END RxEsc;

  PROCEDURE RxSet(cls: INTEGER);   (* \d \w \s ... as a class of one set *)
  BEGIN RxRange(cls, cls)
  END RxSet;

  PROCEDURE RxClass(): INTEGER;   (* after [: the class, up to ] *)
    VAR x, lo, hi, cls: INTEGER; c: CHAR;
  BEGIN
    x := RxNode(xClass); rxA[x] := clN;
    IF RxCh() = "^" THEN rxLazy[x] := TRUE; INC(rxPos) END;   (* rxLazy of a class: negated *)
    IF RxCh() = "]" THEN RxRange(93, 93); INC(rxPos) END;
    WHILE (RxCh() # "]") & (RxCh() # 0X) DO
      c := RxCh(); INC(rxPos); cls := 0;
      IF c = "\" THEN lo := RxEsc(cls); IF c = "b" THEN lo := 8 END ELSE lo := ORD(c) END;
      IF cls < 0 THEN RxSet(cls)
      ELSIF (RxCh() = "-") & (rxPos + 1 < rxPn) & (SCh(rxP, rxPos + 1) # "]") THEN
        INC(rxPos); c := RxCh(); INC(rxPos);
        IF c = "\" THEN hi := RxEsc(cls) ELSE hi := ORD(c) END;
        RxRange(lo, hi)
      ELSE RxRange(lo, lo)
      END
    END;
    INC(rxPos); rxB[x] := clN - rxA[x]
    RETURN x
  END RxClass;

  PROCEDURE RxChars(v: INTEGER; VAR h, t: INTEGER);   (* the letter v (UTF-8: its bytes, one node each) *)
    VAR b: ARRAY 8 OF CHAR; n, k, x: INTEGER;
  BEGIN
    n := 0; Utf8(b, n, v); h := -1; t := -1;
    FOR k := 0 TO n - 1 DO x := RxNode(xChar); rxA[x] := ORD(b[k]); IF h < 0 THEN h := x ELSE rxNext[t] := x END; t := x END
  END RxChars;

  PROCEDURE RxAlt(VAR h, t: INTEGER);   (* branches with | : h the first node, t the last (where what follows is tied) *)
    VAR bh, bt, a, last, join, x, cls, v, g, lo, hi, n, ah, at, r, l, k: INTEGER; c: CHAR; more, any: BOOLEAN;
  BEGIN
    join := RxNode(xJoin); h := -1; last := -1; more := TRUE;
    WHILE more & ~rxBad DO
      bh := -1; bt := -1;   (* a sequence *)
      WHILE (RxCh() # "|") & (RxCh() # ")") & (RxCh() # 0X) & ~rxBad DO
        c := RxCh(); INC(rxPos); ah := -1; at := -1;
        IF c = "." THEN ah := RxNode(xAny); at := ah
        ELSIF c = "^" THEN ah := RxNode(xBol); at := ah
        ELSIF c = "$" THEN ah := RxNode(xEol); at := ah
        ELSIF c = "[" THEN ah := RxClass(); at := ah
        ELSIF c = "(" THEN
          k := xGroup; g := -1;
          IF RxCh() = "?" THEN
            INC(rxPos); c := RxCh(); INC(rxPos);
            IF c = ":" THEN g := -1
            ELSIF (c = "=") OR (c = "!") THEN k := xLook
            ELSIF (c = "<") & ((RxCh() = "=") OR (RxCh() = "!")) THEN rxBad := TRUE   (* look behind: not known *)
            ELSIF c = "<" THEN WHILE (RxCh() # ">") & (RxCh() # 0X) DO INC(rxPos) END; INC(rxPos); g := rxG; INC(rxG)
            ELSE rxBad := TRUE
            END
          ELSE g := rxG; INC(rxG)
          END;
          IF k = xLook THEN
            ah := RxNode(xLook); IF c = "!" THEN rxA[ah] := 1 END;
            RxAlt(a, n); x := RxNode(xLookEnd); rxNext[n] := x; rxSub[ah] := a; at := ah
          ELSE
            ah := RxNode(xGroup); rxA[ah] := g;
            RxAlt(a, n); at := RxNode(xGEnd); rxA[at] := g; rxNext[n] := at; rxSub[ah] := a
          END;
          IF RxCh() = ")" THEN INC(rxPos) ELSE rxBad := TRUE END
        ELSIF c = "\" THEN
          IF RxCh() = "b" THEN INC(rxPos); ah := RxNode(xWordB); at := ah
          ELSIF RxCh() = "B" THEN INC(rxPos); ah := RxNode(xNWordB); at := ah
          ELSIF (RxCh() >= "1") & (RxCh() <= "9") THEN ah := RxNode(xBack); rxA[ah] := ORD(RxCh()) - ORD("0"); INC(rxPos); at := ah
          ELSE
            v := RxEsc(cls);
            IF cls < 0 THEN ah := RxNode(xClass); rxA[ah] := clN; RxSet(cls); rxB[ah] := 1; at := ah ELSE RxChars(v, ah, at) END
          END
        ELSE
          v := ORD(c);
          IF v >= 192 THEN   (* a letter of several bytes: one node for each *)
            n := 1; WHILE (rxPos < rxPn) & (ORD(RxCh()) >= 128) & (ORD(RxCh()) < 192) & (n < 4) DO INC(rxPos); INC(n) END;
            FOR k := rxPos - n TO rxPos - 1 DO x := RxNode(xChar); rxA[x] := ORD(SCh(rxP, k)); IF ah < 0 THEN ah := x ELSE rxNext[at] := x END; at := x END
          ELSE ah := RxNode(xChar); rxA[ah] := v; at := ah
          END
        END;
        (* a quantifier after it *)
        c := RxCh(); lo := -1; hi := -1;
        IF c = "*" THEN lo := 0; hi := 1000000000; INC(rxPos)
        ELSIF c = "+" THEN lo := 1; hi := 1000000000; INC(rxPos)
        ELSIF c = "?" THEN lo := 0; hi := 1; INC(rxPos)
        ELSIF (c = "{") & (rxPos + 1 < rxPn) & IsDigit(SCh(rxP, rxPos + 1)) THEN
          INC(rxPos); lo := 0; WHILE IsDigit(RxCh()) DO lo := lo * 10 + ORD(RxCh()) - ORD("0"); INC(rxPos) END; hi := lo;
          IF RxCh() = "," THEN INC(rxPos); IF IsDigit(RxCh()) THEN hi := 0; WHILE IsDigit(RxCh()) DO hi := hi * 10 + ORD(RxCh()) - ORD("0"); INC(rxPos) END ELSE hi := 1000000000 END END;
          IF RxCh() = "}" THEN INC(rxPos) ELSE rxBad := TRUE END
        END;
        IF (lo >= 0) & (ah >= 0) THEN
          r := RxNode(xRep); rxSub[r] := ah; rxMin[r] := lo; rxMax[r] := hi;
          IF RxCh() = "?" THEN rxLazy[r] := TRUE; INC(rxPos) END;
          l := RxNode(xRLoop); rxA[l] := r; rxNext[at] := l; ah := r; at := r
        END;
        IF ah >= 0 THEN IF bh < 0 THEN bh := ah ELSE rxNext[bt] := ah END; bt := at END
      END;
      IF bh < 0 THEN bh := join ELSE rxNext[bt] := join END;
      x := RxNode(xAlt); rxSub[x] := bh; IF last < 0 THEN h := x ELSE rxAlt[last] := x END; last := x;
      IF RxCh() = "|" THEN INC(rxPos) ELSE more := FALSE END
    END;
    IF rxAlt[h] < 0 THEN h := rxSub[h] END;   (* one branch: no choice to make *)
    t := join;
    any := FALSE
  END RxAlt;

  PROCEDURE RxCompile(src, flags: INTEGER): BOOLEAN;   (* the pattern src (a string), flags (g i m s u y) *)
    VAR h, t, k: INTEGER; c: CHAR;
  BEGIN
    IF (src # rxSrcS) OR (flags # rxFlagS) OR ~SameStr(src, rxSrcS) OR ~SameStr(flags, rxFlagS) THEN
      rxN := 0; clN := 0; rxG := 1; rxBad := FALSE; rxP := src; rxPn := SLen(src); rxPos := 0;
      rxIc := FALSE; rxMl := FALSE; rxDot := FALSE;
      FOR k := 0 TO SLen(flags) - 1 DO c := SCh(flags, k); IF c = "i" THEN rxIc := TRUE ELSIF c = "m" THEN rxMl := TRUE ELSIF c = "s" THEN rxDot := TRUE END END;
      RxAlt(h, t); IF rxPos < rxPn THEN rxBad := TRUE END;
      rxRoot := h; rxNext[t] := -1;
      rxSrcS := src; rxFlagS := flags; rxOk := ~rxBad
    END
    RETURN rxOk
  END RxCompile;

  PROCEDURE RxLow(c: INTEGER): INTEGER;
  BEGIN IF (c >= ORD("A")) & (c <= ORD("Z")) THEN c := c + 32 END
    RETURN c
  END RxLow;

  PROCEDURE RxIsW(i: INTEGER): BOOLEAN;   (* a letter of a word at i of the subject *)
    VAR c: CHAR;
  BEGIN
    IF (i < 0) OR (i >= rxLen) THEN c := " " ELSE c := SCh(rxS, i) END
    RETURN (c >= "a") & (c <= "z") OR (c >= "A") & (c <= "Z") OR (c >= "0") & (c <= "9") OR (c = "_")
  END RxIsW;

  PROCEDURE RxInSet(set, c: INTEGER): BOOLEAN;
    VAR r: BOOLEAN;
  BEGIN
    IF (set = -1) OR (set = -4) THEN r := (c >= ORD("0")) & (c <= ORD("9"))
    ELSIF (set = -2) OR (set = -5) THEN r := (c >= ORD("a")) & (c <= ORD("z")) OR (c >= ORD("A")) & (c <= ORD("Z")) OR (c >= ORD("0")) & (c <= ORD("9")) OR (c = ORD("_"))
    ELSE r := (c = 32) OR (c >= 9) & (c <= 13) OR (c = 160)
    END;
    IF set <= -4 THEN r := ~r END
    RETURN r
  END RxInSet;

  PROCEDURE RxOne(n, i: INTEGER): BOOLEAN;   (* node n (a letter, ., a class) matches the letter at i *)
    VAR c, k, lo, hi: INTEGER; r: BOOLEAN;
  BEGIN
    r := FALSE;
    IF i < rxLen THEN
      c := ORD(SCh(rxS, i));
      IF rxK[n] = xChar THEN r := (c = rxA[n]) OR rxIc & (RxLow(c) = RxLow(rxA[n]))
      ELSIF rxK[n] = xAny THEN r := rxDot OR (c # 10) & (c # 13)
      ELSE
        k := rxA[n];
        WHILE ~r & (k < rxA[n] + rxB[n]) DO
          lo := clLo[k]; hi := clHi[k];
          IF lo < 0 THEN r := RxInSet(lo, c)
          ELSE r := (c >= lo) & (c <= hi) OR rxIc & ((RxLow(c) >= RxLow(lo)) & (RxLow(c) <= RxLow(hi)) OR (c + 32 >= lo) & (c + 32 <= hi) & (c >= ORD("A")) & (c <= ORD("Z")) OR (c - 32 >= lo) & (c - 32 <= hi) & (c >= ORD("a")) & (c <= ORD("z")))
          END;
          INC(k)
        END;
        IF rxLazy[n] THEN r := ~r END
      END
    END
    RETURN r
  END RxOne;

  PROCEDURE RxRepTry(r, i: INTEGER): BOOLEAN;   (* forward: Match (through rxM) *)
    VAR ok: BOOLEAN; old: INTEGER;
  BEGIN
    ok := FALSE;
    IF rxLazy[r] THEN
      IF rxCnt[r] >= rxMin[r] THEN ok := rxM(rxNext[r], i) END;
      IF ~ok & (rxCnt[r] < rxMax[r]) & ~((rxCnt[r] >= rxMin[r]) & (i = rxLast[r])) THEN old := rxLast[r]; rxLast[r] := i; ok := rxM(rxSub[r], i); rxLast[r] := old END
    ELSE
      IF (rxCnt[r] < rxMax[r]) & ~((rxCnt[r] >= rxMin[r]) & (i = rxLast[r])) THEN old := rxLast[r]; rxLast[r] := i; ok := rxM(rxSub[r], i); rxLast[r] := old END;
      IF ~ok & (rxCnt[r] >= rxMin[r]) THEN ok := rxM(rxNext[r], i) END
    END
    RETURN ok
  END RxRepTry;

  PROCEDURE RxMatch(n, i: INTEGER): BOOLEAN;   (* the pattern from node n matches the subject from i on *)
    VAR ok: BOOLEAN; k, old, old2, c, m, j: INTEGER;
  BEGIN
    INC(rxSteps); ok := FALSE;
    IF rxSteps > 2000000 THEN ok := FALSE
    ELSIF n < 0 THEN rxEnd := i; ok := TRUE
    ELSE
      k := rxK[n];
      IF (k = xChar) OR (k = xAny) OR (k = xClass) THEN ok := RxOne(n, i) & RxMatch(rxNext[n], i + 1)
      ELSIF k = xJoin THEN ok := RxMatch(rxNext[n], i)
      ELSIF k = xAlt THEN
        WHILE ~ok & (n >= 0) DO ok := RxMatch(rxSub[n], i); n := rxAlt[n] END
      ELSIF k = xBol THEN ok := ((i = 0) OR rxMl & (SCh(rxS, i - 1) = 0AX)) & RxMatch(rxNext[n], i)
      ELSIF k = xEol THEN ok := ((i = rxLen) OR rxMl & (SCh(rxS, i) = 0AX)) & RxMatch(rxNext[n], i)
      ELSIF k = xWordB THEN ok := (RxIsW(i - 1) # RxIsW(i)) & RxMatch(rxNext[n], i)
      ELSIF k = xNWordB THEN ok := (RxIsW(i - 1) = RxIsW(i)) & RxMatch(rxNext[n], i)
      ELSIF k = xGroup THEN
        IF rxA[n] >= 0 THEN old := gTmp[rxA[n]]; gTmp[rxA[n]] := i; ok := RxMatch(rxSub[n], i); IF ~ok THEN gTmp[rxA[n]] := old END
        ELSE ok := RxMatch(rxSub[n], i)
        END
      ELSIF k = xGEnd THEN
        IF rxA[n] >= 0 THEN
          m := rxA[n]; old := cS[m]; old2 := cE[m]; cS[m] := gTmp[m]; cE[m] := i;
          ok := RxMatch(rxNext[n], i); IF ~ok THEN cS[m] := old; cE[m] := old2 END
        ELSE ok := RxMatch(rxNext[n], i)
        END
      ELSIF k = xBack THEN
        m := rxA[n]; ok := TRUE; j := 0;
        IF (m < RG) & (cS[m] >= 0) THEN
          WHILE ok & (j < cE[m] - cS[m]) DO
            IF (i + j >= rxLen) OR (SCh(rxS, cS[m] + j) # SCh(rxS, i + j)) THEN ok := FALSE END; INC(j)
          END
        END;
        ok := ok & RxMatch(rxNext[n], i + j)
      ELSIF k = xLook THEN
        old := rxEnd; ok := RxMatch(rxSub[n], i); rxEnd := old;
        IF rxA[n] = 1 THEN ok := ~ok END;
        ok := ok & RxMatch(rxNext[n], i)
      ELSIF k = xLookEnd THEN ok := TRUE
      ELSIF k = xRep THEN
        m := rxSub[n];
        IF ~rxLazy[n] & ((rxK[m] = xChar) OR (rxK[m] = xAny) OR (rxK[m] = xClass)) & (rxK[rxNext[m]] = xRLoop) THEN   (* quick: one letter again and again *)
          c := 0; WHILE (c < rxMax[n]) & RxOne(m, i + c) DO INC(c) END;
          WHILE ~ok & (c >= rxMin[n]) DO ok := RxMatch(rxNext[n], i + c); DEC(c) END
        ELSE
          old := rxCnt[n]; old2 := rxLast[n]; rxCnt[n] := 0; rxLast[n] := -1;
          ok := RxRepTry(n, i); rxCnt[n] := old; rxLast[n] := old2
        END
      ELSIF k = xRLoop THEN
        m := rxA[n]; old := rxCnt[m]; INC(rxCnt[m]); ok := RxRepTry(m, i); rxCnt[m] := old
      END
    END
    RETURN ok
  END RxMatch;

  PROCEDURE RxExec(s, from: INTEGER): INTEGER;   (* the first match in s from from on: where it starts (cS[0], cE[0]); -1 *)
    VAR i, r, k: INTEGER;
  BEGIN
    rxS := s; rxLen := SLen(s); r := -1; i := from; rxSteps := 0;
    WHILE (r < 0) & (i <= rxLen) & (rxSteps <= 2000000) DO
      FOR k := 0 TO RG - 1 DO cS[k] := -1; cE[k] := -1 END;
      IF RxMatch(rxRoot, i) THEN r := i; cS[0] := i; cE[0] := rxEnd ELSE INC(i) END
    END
    RETURN r
  END RxExec;

  PROCEDURE IsRx(at: INTEGER): BOOLEAN;   (* the value at stack place at is a regular expression *)
  BEGIN RETURN (sk[at] = kO) & (FindOwn(si[at], aRx) >= 0)
  END IsRx;

  PROCEDURE NewRx(src, flags: INTEGER): INTEGER;   (* a RegExp object (on the stack) *)
    VAR o, k: INTEGER; g: BOOLEAN;
  BEGIN
    o := NewObj(oPlain, regexpProto); PushO(o);
    SetOwn(o, aRx, kB, 1, 0.0); SetOwn(o, Atom("source"), kS, src, 0.0); SetOwn(o, Atom("flags"), kS, flags, 0.0);
    g := FALSE; FOR k := 0 TO SLen(flags) - 1 DO IF SCh(flags, k) = "g" THEN g := TRUE END END;
    SetOwn(o, Atom("global"), kB, B2I0(g), 0.0); SetOwn(o, aLastIndex, kI, 0, 0.0)
    RETURN o
  END NewRx;

  PROCEDURE RxLiteral(a: INTEGER);   (* the atom "/src/flags" of the source: a RegExp, pushed *)
    VAR s, k, n, src, fl, o: INTEGER;
  BEGIN
    s := AtomStr(a); n := SLen(s); k := n - 1; WHILE (k > 0) & (SCh(s, k) # "/") DO DEC(k) END;
    n := 0; AddS(tb, n, s, 1, k); src := NewStr(tb, n); PushS(src);
    n := 0; AddS(tb, n, s, k + 1, -1); fl := NewStr(tb, n); PushS(fl);
    o := NewRx(src, fl); Collapse(2)
  END RxLiteral;

  PROCEDURE RxOf(o: INTEGER; VAR src, flags: INTEGER; VAR g: BOOLEAN);
    VAR p: INTEGER;
  BEGIN
    p := FindOwn(o, Atom("source")); src := pI[p]; p := FindOwn(o, Atom("flags")); flags := pI[p];
    p := FindOwn(o, Atom("global")); g := (p >= 0) & (pI[p] # 0)
  END RxOf;

  PROCEDURE MatchArr(s: INTEGER): INTEGER;   (* the last match as an array [whole, groups ...], with index and input; on the stack *)
    VAR r, k, x: INTEGER;
  BEGIN
    r := NewArr(); PushO(r);
    FOR k := 0 TO rxG - 1 DO
      IF (k < RG) & (cS[k] >= 0) THEN x := Sub(s, cS[k], cE[k]); ArrPush(r, kS, x, 0.0) ELSE ArrPush(r, kU, 0, 0.0) END
    END;
    SetOwn(r, Atom("index"), kI, cS[0], 0.0); SetOwn(r, Atom("input"), kS, s, 0.0)
    RETURN r
  END MatchArr;

  PROCEDURE RxError(base: INTEGER);
  BEGIN ThrowErr("SyntaxError", "a regular expression she does not know (look behind, or a mistake)", "", ""); Ret(base, kU, 0, 0.0)
  END RxError;

  PROCEDURE RxMethod(id, base, argc: INTEGER);   (* re.test(s), re.exec(s); s.match/matchAll/search/replace/split with a RegExp *)
    VAR o, s, src, fl, k, li, r, n, a, j, p, m, rep, t, cnt: INTEGER; g: BOOLEAN; c: CHAR;
  BEGIN
    IF (id = nRxTest) OR (id = nRxExec) THEN o := si[base + 1]; s := ArgStr(base, argc, 0) ELSE s := si[base + 1]; o := si[base + 2] END;
    PushS(s); RxOf(o, src, fl, g);
    IF ~RxCompile(src, fl) THEN RxError(base)
    ELSIF (id = nRxTest) OR (id = nRxExec) THEN
      li := 0; IF g THEN p := FindOwn(o, aLastIndex); IF (p >= 0) & (pK[p] = kI) THEN li := pI[p] END END;
      k := -1; IF li <= SLen(s) THEN k := RxExec(s, li) END;
      IF g THEN IF k >= 0 THEN li := cE[0]; IF li = k THEN INC(li) END ELSE li := 0 END; SetOwn(o, aLastIndex, kI, li, 0.0) END;
      IF id = nRxTest THEN Ret(base, kB, B2I0(k >= 0), 0.0)
      ELSIF k < 0 THEN Ret(base, kNull, 0, 0.0)
      ELSE r := MatchArr(s); Ret(base, kO, r, 0.0)
      END
    ELSIF id = nsSearch THEN k := RxExec(s, 0); Ret(base, kI, k, 0.0)
    ELSIF (id = nsMatch) & ~g THEN
      k := RxExec(s, 0); IF k < 0 THEN Ret(base, kNull, 0, 0.0) ELSE r := MatchArr(s); Ret(base, kO, r, 0.0) END
    ELSIF (id = nsMatch) OR (id = nsMatchAll) THEN
      r := NewArr(); PushO(r); a := 0; k := RxExec(s, 0);
      WHILE (k >= 0) & ~err DO
        IF id = nsMatch THEN j := Sub(s, cS[0], cE[0]); ArrPush(r, kS, j, 0.0) ELSE j := MatchArr(s); ArrPush(r, kO, j, 0.0); Drop(1) END;
        a := cE[0]; IF a = k THEN INC(a) END; IF a <= SLen(s) THEN k := RxExec(s, a) ELSE k := -1 END
      END;
      IF (id = nsMatch) & (oLen[r] = 0) THEN Ret(base, kNull, 0, 0.0) ELSE Ret(base, kO, r, 0.0) END
    ELSIF id = nsSplit THEN
      r := NewArr(); PushO(r); cnt := ArgInt(base, argc, 1, 1000000000); a := 0; t := 0;
      k := RxExec(s, 0);
      WHILE (k >= 0) & (oLen[r] < cnt) DO
        IF (cE[0] = k) & (k = a) THEN   (* an empty match where the last one ended: one letter further *)
          IF k < SLen(s) THEN k := RxExec(s, k + 1) ELSE k := -1 END
        ELSE
          IF (k < SLen(s)) OR (cE[0] > k) THEN j := Sub(s, a, k); ArrPush(r, kS, j, 0.0);
            FOR m := 1 TO rxG - 1 DO IF (m < RG) & (cS[m] >= 0) THEN j := Sub(s, cS[m], cE[m]); ArrPush(r, kS, j, 0.0) ELSE ArrPush(r, kU, 0, 0.0) END END
          END;
          a := cE[0]; IF a = k THEN INC(a) END;
          IF a <= SLen(s) THEN k := RxExec(s, a) ELSE k := -1 END
        END
      END;
      IF oLen[r] < cnt THEN j := Sub(s, a, SLen(s)); ArrPush(r, kS, j, 0.0) END;
      Ret(base, kO, r, 0.0)
    ELSE   (* replace, replaceAll *)
      r := NewArr(); PushO(r); a := 0; k := RxExec(s, 0); rep := base + 3;
      WHILE (k >= 0) & (ctl = cNone) & ~err DO
        j := Sub(s, a, k); ArrPush(r, kS, j, 0.0);
        IF (argc > 1) & ((sk[rep] = kF) OR (sk[rep] = kO) & (oK[si[rep]] = oFun)) THEN
          Dup(rep); PushU; n := 0;
          FOR m := 0 TO rxG - 1 DO IF (m < RG) & (cS[m] >= 0) THEN j := Sub(s, cS[m], cE[m]); PushS(j) ELSE PushU END; INC(n) END;
          PushI(k); PushS(s); m := cE[0]; callP(n + 2); cE[0] := m;
          j := ToStr(sp - 1); ArrPush(r, kS, j, 0.0); Drop(1)
        ELSE
          t := ArgStr(base, argc, 1); n := 0; m := 0;
          WHILE m < SLen(t) DO
            c := SCh(t, m);
            IF (c = "$") & (m + 1 < SLen(t)) THEN
              c := SCh(t, m + 1);
              IF c = "$" THEN AddCh(tb, n, "$"); m := m + 2
              ELSIF c = "&" THEN AddS(tb, n, s, cS[0], cE[0]); m := m + 2
              ELSIF (c >= "1") & (c <= "9") THEN j := ORD(c) - ORD("0"); IF (j < RG) & (cS[j] >= 0) THEN AddS(tb, n, s, cS[j], cE[j]) END; m := m + 2
              ELSE AddCh(tb, n, "$"); INC(m)
              END
            ELSE AddCh(tb, n, c); INC(m)
            END
          END;
          j := NewStr(tb, n); ArrPush(r, kS, j, 0.0)
        END;
        a := cE[0];
        IF ~g & (id # nsReplaceAll) THEN k := -1
        ELSE IF a = k THEN IF a < SLen(s) THEN j := Sub(s, a, a + 1); ArrPush(r, kS, j, 0.0) END; INC(a) END; IF a <= SLen(s) THEN k := RxExec(s, a) ELSE k := -1 END
        END
      END;
      IF a <= SLen(s) THEN j := Sub(s, a, SLen(s)); ArrPush(r, kS, j, 0.0) END;
      n := 0; FOR k := 0 TO oLen[r] - 1 DO p := ArrGet(r, k); IF pK[p] = kS THEN AddS(tb, n, pI[p], 0, -1) END END;
      j := NewStr(tb, n); Ret(base, kS, j, 0.0)
    END
  END RxMethod;


  (* ---------- promises (ZyN7 v3): Promise, then/catch/finally, async/await on a queue of jobs run at the top ---------- *)

  PROCEDURE IsPromise(k, i: INTEGER): BOOLEAN;
  BEGIN RETURN (k = kO) & (i >= 0) & (i < no) & (oK[i] # oFree) & (FindOwn(i, aPState) >= 0)
  END IsPromise;

  PROCEDURE NewPromise*(): INTEGER;   (* pending; on the stack *)
    VAR p, a: INTEGER;
  BEGIN
    p := NewObj(oPlain, promiseProto); PushO(p); SetOwn(p, aPState, kI, 0, 0.0);
    a := NewArr(); PushO(a); SetOwn(p, aPCbs, kO, a, 0.0); Drop(1)
    RETURN p
  END NewPromise;

  PROCEDURE Resolver(p, kind: INTEGER): INTEGER;   (* a function that settles p (kind -2 resolve, -3 reject); on the stack *)
    VAR f: INTEGER;
  BEGIN f := NewObj(oFun, functionProto); oNode[f] := kind; oEnv[f] := p; PushO(f)
    RETURN f
  END Resolver;

  PROCEDURE Enqueue(rec, st: INTEGER; vk, vi: INTEGER; vr: REAL);   (* a job: the reaction rec, for a promise settled st with the value *)
    VAR q, j: INTEGER;
  BEGIN
    q := ObjOf0(global, aJobs); IF q < 0 THEN q := NewArr(); PushO(q); SetOwn(global, aJobs, kO, q, 0.0); Drop(1) END;
    j := NewObj(oPlain, -1); PushO(j); SetOwn(j, aJp, kO, rec, 0.0); SetOwn(j, aPState, kI, st, 0.0); SetOwn(j, aPValue, vk, vi, vr);
    ArrPush(q, kO, j, 0.0); Drop(1)
  END Enqueue;

  PROCEDURE Settle*(p, st, at: INTEGER);   (* promise p: fulfilled (1) or rejected (2) with the value at the stack place at *)
    VAR a, k, q, rec, x: INTEGER;
  BEGIN
    IF IsPromise(kO, p) & (IntOf0(p, aPState) = 0) THEN
      IF (st = 1) & IsPromise(sk[at], si[at]) & (si[at] # p) THEN   (* it takes the state of the other one *)
        q := si[at]; rec := NewObj(oPlain, -1); PushO(rec); SetOwn(rec, aJp, kO, p, 0.0);
        IF IntOf0(q, aPState) = 0 THEN a := ObjOf0(q, aPCbs); ArrPush(a, kO, rec, 0.0)
        ELSE x := FindOwn(q, aPValue); Enqueue(rec, IntOf0(q, aPState), pK[x], pI[x], pR[x])
        END;
        Drop(1)
      ELSE
        SetOwn(p, aPState, kI, st, 0.0); SetOwn(p, aPValue, sk[at], si[at], sr[at]);
        a := ObjOf0(p, aPCbs);
        IF a >= 0 THEN FOR k := 0 TO oLen[a] - 1 DO x := ArrGet(a, k); IF x >= 0 THEN Enqueue(pI[x], st, sk[at], si[at], sr[at]) END END; SetLen(a, 0) END
      END
    END
  END Settle;

  PROCEDURE Callable(k, i: INTEGER): BOOLEAN;
  BEGIN RETURN (k = kF) OR (k = kO) & (oK[i] = oFun)
  END Callable;

  PROCEDURE Drain*;   (* the jobs waiting: the reactions of promises that settled *)
    VAR q, j, rec, st, p2, h, x, guard: INTEGER; gone: BOOLEAN;
  BEGIN
    guard := 0;
    q := ObjOf0(global, aJobs);
    WHILE (q >= 0) & (oLen[q] > 0) & ~err & (guard < 20000) DO
      x := ArrGet(q, 0); j := pI[x]; PushO(j); gone := ArrRemove(q, kO, j);
      x := FindOwn(j, aJp); rec := pI[x]; st := IntOf0(j, aPState); p2 := ObjOf0(rec, aJp);
      IF st = 1 THEN x := FindOwn(rec, aJf) ELSE x := FindOwn(rec, aJr) END;
      h := FindOwn(j, aPValue);
      IF (x >= 0) & Callable(pK[x], pI[x]) THEN
        Push(pK[x], pI[x], 0.0); PushU; Push(pK[h], pI[h], pR[h]); callP(1);
        IF ctl = cThrow THEN ctl := cNone; Push(rk, ri, rr); rk := kU; Settle(p2, 2, sp - 1); Drop(1)
        ELSE Settle(p2, 1, sp - 1)
        END;
        Drop(1)
      ELSE Push(pK[h], pI[h], pR[h]); Settle(p2, st, sp - 1); Drop(1)
      END;
      Drop(1); INC(guard); q := ObjOf0(global, aJobs)
    END
  END Drain;

  PROCEDURE Then(p, fAt, rAt: INTEGER): INTEGER;   (* p.then(f, r): the new promise, on the stack *)
    VAR p2, rec, a, x: INTEGER;
  BEGIN
    p2 := NewPromise(); rec := NewObj(oPlain, -1); PushO(rec);
    SetOwn(rec, aJp, kO, p2, 0.0);
    IF fAt >= 0 THEN SetOwn(rec, aJf, sk[fAt], si[fAt], sr[fAt]) END;
    IF rAt >= 0 THEN SetOwn(rec, aJr, sk[rAt], si[rAt], sr[rAt]) END;
    IF IntOf0(p, aPState) = 0 THEN a := ObjOf0(p, aPCbs); ArrPush(a, kO, rec, 0.0)
    ELSE x := FindOwn(p, aPValue); Enqueue(rec, IntOf0(p, aPState), pK[x], pI[x], pR[x])
    END;
    Drop(1)
    RETURN p2
  END Then;

  PROCEDURE PromiseNative(id, base, argc: INTEGER);
    VAR p, r1, r2, a, k, x, n, st: INTEGER; bad, pend: BOOLEAN;
  BEGIN
    IF id = nPromise THEN   (* new Promise(executor) *)
      p := NewPromise(); r1 := Resolver(p, -2); r2 := Resolver(p, -3);
      IF (argc > 0) & Callable(sk[base + 2], si[base + 2]) THEN
        Dup(base + 2); PushU; Dup(sp - 4); Dup(sp - 4); callP(2);
        IF ctl = cThrow THEN ctl := cNone; Push(rk, ri, rr); rk := kU; Settle(p, 2, sp - 1); Drop(1) END
      END;
      Ret(base, kO, p, 0.0)
    ELSIF (id = nThen) OR (id = nCatch) OR (id = nFinally) THEN
      IF IsPromise(sk[base + 1], si[base + 1]) THEN
        p := si[base + 1];
        IF id = nThen THEN
          IF argc > 1 THEN r2 := base + 3 ELSE r2 := -1 END; IF argc > 0 THEN r1 := base + 2 ELSE r1 := -1 END
        ELSIF id = nCatch THEN r1 := -1; IF argc > 0 THEN r2 := base + 2 ELSE r2 := -1 END
        ELSE IF argc > 0 THEN r1 := base + 2; r2 := base + 2 ELSE r1 := -1; r2 := -1 END
        END;
        x := Then(p, r1, r2); Ret(base, kO, x, 0.0)
      ELSE Ret(base, kU, 0, 0.0)
      END
    ELSIF (id = nPResolve) OR (id = nPReject) THEN
      IF (id = nPResolve) & (argc > 0) & IsPromise(sk[base + 2], si[base + 2]) THEN Ret(base, kO, si[base + 2], 0.0)
      ELSE
        p := NewPromise(); IF argc > 0 THEN Dup(base + 2) ELSE PushU END;
        IF id = nPResolve THEN Settle(p, 1, sp - 1) ELSE Settle(p, 2, sp - 1) END; Drop(1); Ret(base, kO, p, 0.0)
      END
    ELSIF (id = nPAll) OR (id = nPAllSettled) OR (id = nPRace) THEN   (* now: what is settled now *)
      Drain;
      p := NewPromise(); a := NewArr(); PushO(a); bad := FALSE; pend := FALSE;
      IF (argc > 0) & (sk[base + 2] = kO) & (oK[si[base + 2]] = oArr) THEN
        n := oLen[si[base + 2]];
        FOR k := 0 TO n - 1 DO
          x := ArrGet(si[base + 2], k);
          IF (x >= 0) & IsPromise(pK[x], pI[x]) THEN
            st := IntOf0(pI[x], aPState); r1 := FindOwn(pI[x], aPValue);
            IF st = 0 THEN pend := TRUE; ArrPush(a, kU, 0, 0.0)
            ELSIF id = nPAllSettled THEN
              r2 := NewObj(oPlain, objectProto); ArrPush(a, kO, r2, 0.0);
              IF st = 1 THEN SetOwn(r2, Atom("status"), kS, AtomStr(Atom("fulfilled")), 0.0); SetOwn(r2, Atom("value"), pK[r1], pI[r1], pR[r1])
              ELSE SetOwn(r2, Atom("status"), kS, AtomStr(Atom("rejected")), 0.0); SetOwn(r2, Atom("reason"), pK[r1], pI[r1], pR[r1])
              END
            ELSIF st = 2 THEN IF ~bad THEN bad := TRUE; Push(pK[r1], pI[r1], pR[r1]); Settle(p, 2, sp - 1); Drop(1) END
            ELSE ArrPush(a, pK[r1], pI[r1], pR[r1])
            END
          ELSIF (x >= 0) & (id = nPAllSettled) THEN
            r2 := NewObj(oPlain, objectProto); ArrPush(a, kO, r2, 0.0);
            SetOwn(r2, Atom("status"), kS, AtomStr(Atom("fulfilled")), 0.0); SetOwn(r2, Atom("value"), pK[x], pI[x], pR[x])
          ELSIF x >= 0 THEN ArrPush(a, pK[x], pI[x], pR[x])
          ELSE ArrPush(a, kU, 0, 0.0)
          END
        END
      END;
      IF id = nPRace THEN IF oLen[a] > 0 THEN x := ArrGet(a, 0); IF x >= 0 THEN Push(pK[x], pI[x], pR[x]); Settle(p, 1, sp - 1); Drop(1) END END
      ELSIF ~bad & ~pend THEN Dup(sp - 1); Settle(p, 1, sp - 1); Drop(1)
      END;
      Ret(base, kO, p, 0.0)
    ELSE Ret(base, kU, 0, 0.0)
    END
  END PromiseNative;

  PROCEDURE AwaitTop;   (* await: the value on top, a promise: its value now (or it throws) *)
    VAR p, x, st: INTEGER;
  BEGIN
    IF IsPromise(sk[sp - 1], si[sp - 1]) THEN
      p := si[sp - 1]; IF IntOf0(p, aPState) = 0 THEN Drain END;   (* still waiting: the jobs before it may settle it *)
      st := IntOf0(p, aPState); x := FindOwn(p, aPValue);
      IF st = 1 THEN sk[sp - 1] := pK[x]; si[sp - 1] := pI[x]; sr[sp - 1] := pR[x]
      ELSIF st = 2 THEN rk := pK[x]; ri := pI[x]; rr := pR[x]; ctl := cThrow; sk[sp - 1] := kU
      ELSE sk[sp - 1] := kU; awaitMiss := TRUE
      END
    END
  END AwaitTop;

  PROCEDURE AsyncResult;   (* the end of an async function: its result on top becomes a promise (or the error it threw) *)
    VAR p: INTEGER;
  BEGIN
    IF ctl = cThrow THEN
      ctl := cNone; p := NewPromise(); Push(rk, ri, rr); rk := kU; Settle(p, 2, sp - 1); Drop(1); Collapse(1); si[sp - 1] := p
    ELSIF ~IsPromise(sk[sp - 1], si[sp - 1]) THEN p := NewPromise(); Settle(p, 1, sp - 2); Collapse(1)
    END
  END AsyncResult;

  PROCEDURE SetterKey(key: INTEGER): INTEGER;   (* "#s name": where the setter of name is kept *)
    VAR b: ARRAY 64 OF CHAR; n, k: INTEGER;
  BEGIN
    b[0] := "#"; b[1] := "s"; b[2] := " "; n := 3; k := 0;
    IF key >= 0 THEN WHILE (k < atLen[key]) & (n < 63) DO b[n] := atC[atOff[key] + k]; INC(n); INC(k) END END
    RETURN AtomOf(b, 0, n)
  END SetterKey;

  PROCEDURE FindVal(o, key: INTEGER): INTEGER;   (* the object in o.key along the prototypes (-1 when it is not an object) *)
    VAR p, r: INTEGER;
  BEGIN r := -1; p := Find(o, key); IF (p >= 0) & (pK[p] = kO) THEN r := pI[p] END
    RETURN r
  END FindVal;

  PROCEDURE AccKind(k, i: INTEGER): INTEGER;   (* 2 a getter, 3 a setter, else 0 *)
    VAR r: INTEGER;
  BEGIN
    r := 0; IF (k = kO) & (i >= 0) & (oK[i] = oFun) & (oNode[i] >= 0) & (nD[oNode[i]] >= 2) THEN r := nD[oNode[i]] END
    RETURN r
  END AccKind;

  PROCEDURE PutVal(o, key, at: INTEGER);   (* o.key := the value at at; a getter or a setter goes where they are looked for *)
    VAR kind, p: INTEGER;
  BEGIN
    kind := AccKind(sk[at], si[at]);
    IF kind = 3 THEN
      accessors := TRUE; SetOwn(o, SetterKey(key), kO, si[at], 0.0);
      p := FindOwn(o, key); IF ~((p >= 0) & (AccKind(pK[p], pI[p]) = 2)) THEN SetOwn(o, key, kO, si[at], 0.0) END
    ELSE IF kind = 2 THEN accessors := TRUE END; SetOwn(o, key, sk[at], si[at], sr[at])
    END
  END PutVal;

  PROCEDURE NativeMore(id, base, argc: INTEGER);   (* RegExp, Symbol, Object.create ..., Array.from, Array.of *)
    VAR o, s, f, k, r, p, n, j, d, ln: INTEGER; g: BOOLEAN;
  BEGIN
    IF id = nRegExp THEN
      f := AtomStr(0);
      IF (argc > 0) & IsRx(base + 2) THEN RxOf(si[base + 2], s, f, g) ELSIF (argc > 0) & (sk[base + 2] # kU) THEN s := ToStr(base + 2) ELSE s := AtomStr(0) END;
      IF (argc > 1) & (sk[base + 3] # kU) THEN f := ToStr(base + 3) END;
      PushS(s); PushS(f); o := NewRx(s, f); Ret(base, kO, o, 0.0)
    ELSIF id = nRxStr THEN s := ToStr(base + 1); Ret(base, kS, s, 0.0)
    ELSIF id = nSymbol THEN
      n := 0; AddStr(tb, n, "@@"); INC(seed); AddInt(tb, n, seed MOD 100000);
      IF argc > 0 THEN AddCh(tb, n, ":"); s := ToStr(base + 2); AddS(tb, n, s, 0, -1) END;
      s := NewStr(tb, n); Ret(base, kS, s, 0.0)
    ELSIF id = nCreate THEN
      IF (argc > 0) & (sk[base + 2] = kO) THEN p := si[base + 2] ELSE p := -1 END; o := NewObj(oPlain, p); Ret(base, kO, o, 0.0)
    ELSIF id = nDefProp THEN
      IF (argc > 2) & (sk[base + 2] = kO) & (sk[base + 4] = kO) THEN
        o := si[base + 2]; k := KeyOf(base + 2, base + 3); d := si[base + 4];
        p := FindOwn(d, Atom("value")); IF p >= 0 THEN SetOwn(o, k, pK[p], pI[p], pR[p]) END;
        p := FindOwn(d, Atom("get"));
        IF (p >= 0) & (pK[p] = kO) & (oK[pI[p]] = oFun) & (oNode[pI[p]] >= 0) THEN nD[oNode[pI[p]]] := 2; Push(pK[p], pI[p], 0.0); PutVal(o, k, sp - 1); Drop(1) END;
        p := FindOwn(d, Atom("set"));
        IF (p >= 0) & (pK[p] = kO) & (oK[pI[p]] = oFun) & (oNode[pI[p]] >= 0) THEN nD[oNode[pI[p]]] := 3; Push(pK[p], pI[p], 0.0); PutVal(o, k, sp - 1); Drop(1) END
      END;
      IF argc > 0 THEN Ret(base, sk[base + 2], si[base + 2], sr[base + 2]) ELSE Ret(base, kU, 0, 0.0) END
    ELSIF id = nFreeze THEN IF argc > 0 THEN Ret(base, sk[base + 2], si[base + 2], sr[base + 2]) ELSE Ret(base, kU, 0, 0.0) END
    ELSIF id = nGetProto THEN
      IF (argc > 0) & (sk[base + 2] = kO) & (oProto[si[base + 2]] >= 0) THEN Ret(base, kO, oProto[si[base + 2]], 0.0) ELSE Ret(base, kNull, 0, 0.0) END
    ELSIF id = nArrOf THEN
      r := NewArr(); PushO(r); FOR j := 0 TO argc - 1 DO ArrPush(r, sk[base + 2 + j], si[base + 2 + j], sr[base + 2 + j]) END; Ret(base, kO, r, 0.0)
    ELSIF id = nFrom THEN
      r := NewArr(); PushO(r);
      IF argc > 0 THEN
        Iterable(base + 2);
        IF (sk[base + 2] = kO) & (oK[si[base + 2]] = oArr) THEN
          o := si[base + 2]; FOR j := 0 TO oLen[o] - 1 DO p := ArrGet(o, j); IF p >= 0 THEN ArrPush(r, pK[p], pI[p], pR[p]) ELSE ArrPush(r, kU, 0, 0.0) END END
        ELSIF sk[base + 2] = kS THEN
          s := si[base + 2]; j := 0; WHILE j < SLen(s) DO k := CharAt(s, j); ArrPush(r, kS, k, 0.0); j := j + SLen(k) END
        ELSIF sk[base + 2] = kO THEN
          GetMember(base + 2, aLength); ln := 0; IF sk[sp - 1] = kI THEN ln := si[sp - 1] END; Drop(1);
          FOR j := 0 TO ln - 1 DO PushI(j); k := KeyOf(base + 2, sp - 1); Drop(1); GetMember(base + 2, k); ArrPush(r, sk[sp - 1], si[sp - 1], sr[sp - 1]); Drop(1) END
        END;
        IF (argc > 1) & Callable(sk[base + 3], si[base + 3]) THEN
          FOR j := 0 TO oLen[r] - 1 DO
            p := ArrGet(r, j); Dup(base + 3); PushU; IF p >= 0 THEN Push(pK[p], pI[p], pR[p]) ELSE PushU END; PushI(j); callP(2);
            SetOwn(r, -j - 1, sk[sp - 1], si[sp - 1], sr[sp - 1]); Drop(1)
          END
        END
      END;
      Ret(base, kO, r, 0.0)
    ELSE Ret(base, kU, 0, 0.0)
    END
  END NativeMore;


  PROCEDURE NativeStr(id, base, argc: INTEGER);   (* the methods of strings; this: the string at base + 1 *)
    VAR s, sub, n, m, a, b, k, j, p, r, cnt, ln: INTEGER; c: CHAR; any: BOOLEAN;
  BEGIN
    IF sk[base + 1] = kS THEN s := si[base + 1] ELSE s := ToStr(base + 1); sk[base + 1] := kS; si[base + 1] := s END;
    ln := SLen(s);
    IF id = nsCharAt THEN Ret(base, kS, CharAt(s, ArgInt(base, argc, 0, 0)), 0.0)
    ELSIF id = nsAt THEN k := ArgInt(base, argc, 0, 0); IF k < 0 THEN k := k + ln END; IF (k >= 0) & (k < ln) THEN Ret(base, kS, CharAt(s, k), 0.0) ELSE Ret(base, kU, 0, 0.0) END
    ELSIF id = nsCharCodeAt THEN
      k := ArgInt(base, argc, 0, 0);
      IF (k < 0) OR (k >= ln) THEN Ret(base, kNaN, 0, 0.0)
      ELSE
        j := ORD(SCh(s, k));
        IF (j >= 192) & (j < 224) & (k + 1 < ln) THEN j := (j - 192) * 64 + ORD(SCh(s, k + 1)) - 128
        ELSIF (j >= 224) & (j < 240) & (k + 2 < ln) THEN j := (j - 224) * 4096 + (ORD(SCh(s, k + 1)) - 128) * 64 + ORD(SCh(s, k + 2)) - 128
        END;
        Ret(base, kI, j, 0.0)
      END
    ELSIF (id = nsIndexOf) OR (id = nsIncludes) OR (id = nsLastIndexOf) THEN
      sub := ArgStr(base, argc, 0);
      IF id = nsLastIndexOf THEN
        r := -1; k := IndexIn(s, sub, 0); WHILE k >= 0 DO r := k; k := IndexIn(s, sub, k + 1) END; Ret(base, kI, r, 0.0)
      ELSE
        r := IndexIn(s, sub, ArgInt(base, argc, 1, 0));
        IF id = nsIndexOf THEN Ret(base, kI, r, 0.0) ELSE sp := base; PushB(r >= 0) END
      END
    ELSIF id = nsStartsWith THEN
      sub := ArgStr(base, argc, 0); k := ArgInt(base, argc, 1, 0); m := SLen(sub); any := k + m <= ln;
      j := 0; WHILE any & (j < m) DO IF SCh(s, k + j) # SCh(sub, j) THEN any := FALSE END; INC(j) END; sp := base; PushB(any)
    ELSIF id = nsEndsWith THEN
      sub := ArgStr(base, argc, 0); m := SLen(sub); k := ArgInt(base, argc, 1, ln) - m; any := k >= 0;
      j := 0; WHILE any & (j < m) DO IF SCh(s, k + j) # SCh(sub, j) THEN any := FALSE END; INC(j) END; sp := base; PushB(any)
    ELSIF id = nsSlice THEN
      a := Clamp(ArgInt(base, argc, 0, 0), ln); b := Clamp(ArgInt(base, argc, 1, ln), ln); IF b < a THEN b := a END;
      r := Sub(s, a, b); Ret(base, kS, r, 0.0)
    ELSIF id = nsSubstring THEN
      a := ArgInt(base, argc, 0, 0); b := ArgInt(base, argc, 1, ln);
      IF a < 0 THEN a := 0 END; IF b < 0 THEN b := 0 END; IF a > ln THEN a := ln END; IF b > ln THEN b := ln END;
      IF a > b THEN k := a; a := b; b := k END;
      r := Sub(s, a, b); Ret(base, kS, r, 0.0)
    ELSIF id = nsSubstr THEN
      a := Clamp(ArgInt(base, argc, 0, 0), ln); m := ArgInt(base, argc, 1, ln - a); IF m < 0 THEN m := 0 END;
      r := Sub(s, a, a + m); Ret(base, kS, r, 0.0)
    ELSIF (id = nsUpper) OR (id = nsLower) THEN
      n := 0;
      FOR k := 0 TO ln - 1 DO
        c := SCh(s, k);
        IF (id = nsUpper) & (c >= "a") & (c <= "z") THEN c := CHR(ORD(c) - 32) ELSIF (id = nsLower) & (c >= "A") & (c <= "Z") THEN c := CHR(ORD(c) + 32) END;
        AddCh(tb, n, c)
      END;
      r := NewStr(tb, n); Ret(base, kS, r, 0.0)
    ELSIF (id = nsTrim) OR (id = nsTrimStart) OR (id = nsTrimEnd) THEN
      a := 0; b := ln;
      IF id # nsTrimEnd THEN WHILE (a < b) & IsSpace(SCh(s, a)) DO INC(a) END END;
      IF id # nsTrimStart THEN WHILE (b > a) & IsSpace(SCh(s, b - 1)) DO DEC(b) END END;
      r := Sub(s, a, b); Ret(base, kS, r, 0.0)
    ELSIF id = nsSplit THEN
      r := NewArr(); PushO(r);
      IF (argc = 0) OR (sk[base + 2] = kU) THEN ArrPush(r, kS, s, 0.0)
      ELSE
        sub := ArgStr(base, argc, 0); m := SLen(sub); cnt := ArgInt(base, argc, 1, 1000000000);
        IF m = 0 THEN k := 0; WHILE (k < ln) & (oLen[r] < cnt) DO j := CharAt(s, k); ArrPush(r, kS, j, 0.0); k := k + SLen(j) END
        ELSE
          a := 0; k := IndexIn(s, sub, 0);
          WHILE (k >= 0) & (oLen[r] < cnt) DO j := Sub(s, a, k); ArrPush(r, kS, j, 0.0); a := k + m; k := IndexIn(s, sub, a) END;
          IF oLen[r] < cnt THEN j := Sub(s, a, ln); ArrPush(r, kS, j, 0.0) END
        END
      END;
      Ret(base, kO, r, 0.0)
    ELSIF (id = nsReplace) OR (id = nsReplaceAll) THEN
      sub := ArgStr(base, argc, 0); m := SLen(sub); PushS(sub);   (* kept *)
      r := NewArr(); PushO(r);   (* the pieces *)
      a := 0; k := IndexIn(s, sub, 0); any := FALSE;
      WHILE (k >= 0) & ~((id = nsReplace) & any) & (ctl = cNone) DO
        j := Sub(s, a, k); ArrPush(r, kS, j, 0.0);
        IF (argc > 1) & ((sk[base + 3] = kF) OR (sk[base + 3] = kO) & (oK[si[base + 3]] = oFun)) THEN
          Dup(base + 3); PushU; j := Sub(s, k, k + m); PushS(j); PushI(k); callP(2);
          j := ToStr(sp - 1); ArrPush(r, kS, j, 0.0); Drop(1)
        ELSE j := ArgStr(base, argc, 1); ArrPush(r, kS, j, 0.0)
        END;
        any := TRUE; a := k + m; IF m = 0 THEN INC(a) END;
        IF a <= ln THEN k := IndexIn(s, sub, a) ELSE k := -1 END
      END;
      j := Sub(s, a, ln); ArrPush(r, kS, j, 0.0);
      n := 0; FOR k := 0 TO oLen[r] - 1 DO p := ArrGet(r, k); AddVal(tb, n, pK[p], pI[p], pR[p], FALSE, FALSE, 0) END;
      j := NewStr(tb, n); Ret(base, kS, j, 0.0)
    ELSIF id = nsRepeat THEN
      k := ArgInt(base, argc, 0, 0); n := 0; FOR j := 1 TO k DO AddS(tb, n, s, 0, ln) END;
      r := NewStr(tb, n); Ret(base, kS, r, 0.0)
    ELSIF (id = nsPadStart) OR (id = nsPadEnd) THEN
      k := ArgInt(base, argc, 0, 0); IF argc > 1 THEN sub := ArgStr(base, argc, 1) ELSE sub := AtomStr(Atom(" ")) END; m := SLen(sub);
      n := 0;
      IF id = nsPadEnd THEN AddS(tb, n, s, 0, ln) END;
      j := 0; WHILE (ln + j < k) & (m > 0) DO c := SCh(sub, j MOD m); AddCh(tb, n, c); INC(j) END;
      IF id = nsPadStart THEN AddS(tb, n, s, 0, ln) END;
      r := NewStr(tb, n); Ret(base, kS, r, 0.0)
    ELSIF id = nsConcat THEN
      n := 0; AddVal(tb, n, kS, s, 0.0, FALSE, FALSE, 0);
      FOR j := 0 TO argc - 1 DO AddVal(tb, n, sk[base + 2 + j], si[base + 2 + j], sr[base + 2 + j], FALSE, FALSE, 0) END;
      r := NewStr(tb, n); Ret(base, kS, r, 0.0)
    ELSE Ret(base, kS, s, 0.0)   (* toString *)
    END
  END NativeStr;

  PROCEDURE IsFun(at: INTEGER): BOOLEAN;
  BEGIN RETURN (sk[at] = kF) OR (sk[at] = kO) & (oK[si[at]] = oFun)
  END IsFun;

  PROCEDURE NativeArr(id, base, argc: INTEGER);   (* the methods of arrays; this: the array at base + 1 *)
    VAR o, ln, r, k, j, p, q, a, b, n, del, fnAt, cnt: INTEGER; t: BOOLEAN; pa: ARRAY 4000 OF INTEGER;
  BEGIN
    IF (sk[base + 1] # kO) OR (oK[si[base + 1]] # oArr) THEN ThrowErr("TypeError", "an array method called on something else", "", ""); Ret(base, kU, 0, 0.0)
    ELSE
      o := si[base + 1]; ln := oLen[o]; fnAt := base + 2;
      IF (id >= naForEach) & (id <= naFindIndex) & ~((argc > 0) & IsFun(fnAt)) & (id # naReduce) OR (id = naReduce) & ~((argc > 0) & IsFun(fnAt)) THEN
        ThrowErr("TypeError", "the callback is not a function", "", ""); Ret(base, kU, 0, 0.0)
      ELSIF id = naPush THEN FOR j := 0 TO argc - 1 DO ArrPush(o, sk[base + 2 + j], si[base + 2 + j], sr[base + 2 + j]) END; Ret(base, kI, oLen[o], 0.0)
      ELSIF id = naPop THEN
        IF ln = 0 THEN Ret(base, kU, 0, 0.0)
        ELSE p := ArrGet(o, ln - 1); IF p >= 0 THEN Ret(base, pK[p], pI[p], pR[p]) ELSE Ret(base, kU, 0, 0.0) END; SetLen(o, ln - 1)
        END
      ELSIF id = naShift THEN
        IF ln = 0 THEN Ret(base, kU, 0, 0.0)
        ELSE
          p := ArrGet(o, 0); IF p >= 0 THEN Ret(base, pK[p], pI[p], pR[p]) ELSE Ret(base, kU, 0, 0.0) END;
          DelOwn(o, -1); p := oFirst[o]; WHILE p >= 0 DO IF pKey[p] < 0 THEN pKey[p] := pKey[p] + 1 END; p := pNext[p] END;
          oLen[o] := ln - 1
        END
      ELSIF id = naUnshift THEN
        p := oFirst[o]; WHILE p >= 0 DO IF pKey[p] < 0 THEN pKey[p] := pKey[p] - argc END; p := pNext[p] END;
        oLen[o] := ln + argc;
        FOR j := 0 TO argc - 1 DO SetOwn(o, -j - 1, sk[base + 2 + j], si[base + 2 + j], sr[base + 2 + j]) END;
        Ret(base, kI, oLen[o], 0.0)
      ELSIF (id = naJoin) OR (id = naToString) THEN
        IF (id = naJoin) & (argc > 0) & (sk[base + 2] # kU) THEN q := ToStr(base + 2) ELSE q := AtomStr(Atom(",")) END;
        n := 0;
        FOR j := 0 TO ln - 1 DO
          IF j > 0 THEN AddS(tb, n, q, 0, -1) END;
          p := ArrGet(o, j); IF (p >= 0) & (pK[p] # kU) & (pK[p] # kNull) THEN AddVal(tb, n, pK[p], pI[p], pR[p], FALSE, FALSE, 0) END
        END;
        r := NewStr(tb, n); Ret(base, kS, r, 0.0)
      ELSIF (id = naIndexOf) OR (id = naIncludes) OR (id = naLastIndexOf) THEN
        IF argc = 0 THEN PushU; a := sp - 1 ELSE a := base + 2 END;
        r := -1;
        IF id = naLastIndexOf THEN j := ln - 1; WHILE (r < 0) & (j >= 0) DO p := ArrGet(o, j); IF p >= 0 THEN Push(pK[p], pI[p], pR[p]); IF StrictEq(sp - 1, a) THEN r := j END; Drop(1) END; DEC(j) END
        ELSE
          j := Clamp(ArgInt(base, argc, 1, 0), ln);
          WHILE (r < 0) & (j < ln) DO
            p := ArrGet(o, j);
            IF p >= 0 THEN Push(pK[p], pI[p], pR[p]); IF StrictEq(sp - 1, a) OR (id = naIncludes) & (pK[p] = kNaN) & (sk[a] = kNaN) THEN r := j END; Drop(1)
            ELSIF (id = naIncludes) & (sk[a] = kU) THEN r := j
            END;
            INC(j)
          END
        END;
        IF id = naIncludes THEN sp := base; PushB(r >= 0) ELSE Ret(base, kI, r, 0.0) END
      ELSIF id = naSlice THEN
        a := Clamp(ArgInt(base, argc, 0, 0), ln); b := Clamp(ArgInt(base, argc, 1, ln), ln);
        r := NewArr(); PushO(r);
        FOR j := a TO b - 1 DO p := ArrGet(o, j); IF p >= 0 THEN ArrPush(r, pK[p], pI[p], pR[p]) ELSE INC(oLen[r]) END END;
        Ret(base, kO, r, 0.0)
      ELSIF id = naConcat THEN
        r := NewArr(); PushO(r);
        FOR j := 0 TO ln - 1 DO p := ArrGet(o, j); IF p >= 0 THEN ArrPush(r, pK[p], pI[p], pR[p]) ELSE INC(oLen[r]) END END;
        FOR k := 0 TO argc - 1 DO
          a := base + 2 + k;
          IF (sk[a] = kO) & (oK[si[a]] = oArr) THEN
            q := si[a]; FOR j := 0 TO oLen[q] - 1 DO p := ArrGet(q, j); IF p >= 0 THEN ArrPush(r, pK[p], pI[p], pR[p]) ELSE INC(oLen[r]) END END
          ELSE ArrPush(r, sk[a], si[a], sr[a])
          END
        END;
        Ret(base, kO, r, 0.0)
      ELSIF id = naReverse THEN
        p := oFirst[o]; WHILE p >= 0 DO IF pKey[p] < 0 THEN pKey[p] := -(ln - (-pKey[p] - 1) - 1) - 1 END; p := pNext[p] END;
        oLast[o] := -1; p := oFirst[o]; WHILE p >= 0 DO oLast[o] := p; p := pNext[p] END;
        Ret(base, kO, o, 0.0)
      ELSIF id = naReduce THEN
        j := 0;
        IF argc > 1 THEN Dup(base + 3)
        ELSE WHILE (j < ln) & (ArrGet(o, j) < 0) DO INC(j) END;
          IF j >= ln THEN ThrowErr("TypeError", "Reduce of empty array with no initial value", "", ""); PushU
          ELSE p := ArrGet(o, j); Push(pK[p], pI[p], pR[p]); INC(j)
          END
        END;
        a := sp - 1;   (* the accumulator *)
        WHILE (j < oLen[o]) & (ctl = cNone) & ~err DO
          p := ArrGet(o, j);
          IF p >= 0 THEN Dup(fnAt); PushU; Dup(a); Push(pK[p], pI[p], pR[p]); PushI(j); Dup(base + 1); callP(4);
            sk[a] := sk[sp - 1]; si[a] := si[sp - 1]; sr[a] := sr[sp - 1]; Drop(1)
          END;
          INC(j)
        END;
        Ret(base, sk[a], si[a], sr[a])
      ELSIF (id >= naForEach) & (id <= naFindIndex) THEN
        IF (id = naMap) OR (id = naFilter) THEN r := NewArr(); PushO(r) ELSE r := -1 END;
        IF argc > 1 THEN q := base + 3 ELSE q := -1 END;
        k := -1; j := 0;
        WHILE (j < oLen[o]) & (k < 0) & (ctl = cNone) & ~err DO
          p := ArrGet(o, j);
          IF p >= 0 THEN
            Call1(fnAt, q, pK[p], pI[p], pR[p], j, base + 1);
            IF ctl = cNone THEN
              t := Truthy(sk[sp - 1], si[sp - 1], sr[sp - 1]);
              IF id = naMap THEN SetOwn(r, -j - 1, sk[sp - 1], si[sp - 1], sr[sp - 1])
              ELSIF id = naFilter THEN IF t THEN p := ArrGet(o, j); IF p >= 0 THEN ArrPush(r, pK[p], pI[p], pR[p]) END END
              ELSIF (id = naSome) & t OR (id = naEvery) & ~t OR ((id = naFind) OR (id = naFindIndex)) & t THEN k := j
              END
            END;
            Drop(1)
          ELSIF (id = naFind) OR (id = naFindIndex) THEN
            Call1(fnAt, q, kU, 0, 0.0, j, base + 1); IF (ctl = cNone) & Truthy(sk[sp - 1], si[sp - 1], sr[sp - 1]) THEN k := j END; Drop(1)
          END;
          INC(j)
        END;
        IF id = naMap THEN oLen[r] := ln; Ret(base, kO, r, 0.0)
        ELSIF id = naFilter THEN Ret(base, kO, r, 0.0)
        ELSIF id = naSome THEN sp := base; PushB(k >= 0)
        ELSIF id = naEvery THEN sp := base; PushB(k < 0)
        ELSIF id = naFind THEN IF k >= 0 THEN p := ArrGet(o, k); IF p >= 0 THEN Ret(base, pK[p], pI[p], pR[p]) ELSE Ret(base, kU, 0, 0.0) END ELSE Ret(base, kU, 0, 0.0) END
        ELSIF id = naFindIndex THEN Ret(base, kI, k, 0.0)
        ELSE Ret(base, kU, 0, 0.0)
        END
      ELSIF id = naSort THEN
        cnt := 0; FOR j := 0 TO ln - 1 DO p := ArrGet(o, j); IF (p >= 0) & (cnt < 4000) THEN pa[cnt] := p; INC(cnt) END END;
        FOR j := 1 TO cnt - 1 DO   (* insertion sort, stable *)
          Push(pK[pa[j]], pI[pa[j]], pR[pa[j]]); a := sp - 1; k := j - 1; t := TRUE;
          WHILE t & (k >= 0) & (ctl = cNone) & ~err DO
            IF sk[a] = kU THEN t := pK[pa[k]] # kU
            ELSIF pK[pa[k]] = kU THEN t := TRUE
            ELSIF (argc > 0) & IsFun(fnAt) THEN
              Dup(fnAt); PushU; Push(pK[pa[k]], pI[pa[k]], pR[pa[k]]); Dup(a); callP(2);
              t := (ctl = cNone) & (NumR(sk[sp - 1], si[sp - 1], sr[sp - 1]) > 0.0) & (sk[sp - 1] # kNaN); Drop(1)
            ELSE
              Push(pK[pa[k]], pI[pa[k]], pR[pa[k]]); q := ToStr(sp - 1); PushS(q); b := ToStr(a); t := CmpStr(q, b) > 0; Drop(2)
            END;
            IF t THEN pK[pa[k + 1]] := pK[pa[k]]; pI[pa[k + 1]] := pI[pa[k]]; pR[pa[k + 1]] := pR[pa[k]]; DEC(k) END
          END;
          pK[pa[k + 1]] := sk[a]; pI[pa[k + 1]] := si[a]; pR[pa[k + 1]] := sr[a]; Drop(1)
        END;
        Ret(base, kO, o, 0.0)
      ELSIF id = naSplice THEN
        a := Clamp(ArgInt(base, argc, 0, 0), ln);
        IF argc > 1 THEN del := ArgInt(base, argc, 1, 0) ELSE del := ln - a END; IF del < 0 THEN del := 0 END; IF a + del > ln THEN del := ln - a END;
        r := NewArr(); PushO(r); q := NewArr(); PushO(q);
        FOR j := 0 TO ln - 1 DO p := ArrGet(o, j); IF p >= 0 THEN SetOwn(q, -j - 1, pK[p], pI[p], pR[p]) END END; oLen[q] := ln;
        FOR j := a TO a + del - 1 DO p := ArrGet(q, j); IF p >= 0 THEN SetOwn(r, -(j - a) - 1, pK[p], pI[p], pR[p]) END END; oLen[r] := del;
        SetLen(o, 0); n := 0;
        FOR j := 0 TO a - 1 DO p := ArrGet(q, j); IF p >= 0 THEN SetOwn(o, -n - 1, pK[p], pI[p], pR[p]) END; INC(n) END;
        FOR j := 2 TO argc - 1 DO SetOwn(o, -n - 1, sk[base + 2 + j], si[base + 2 + j], sr[base + 2 + j]); INC(n) END;
        FOR j := a + del TO ln - 1 DO p := ArrGet(q, j); IF p >= 0 THEN SetOwn(o, -n - 1, pK[p], pI[p], pR[p]) END; INC(n) END;
        oLen[o] := n; Ret(base, kO, r, 0.0)
      ELSIF id = naFill THEN
        a := Clamp(ArgInt(base, argc, 1, 0), ln); b := Clamp(ArgInt(base, argc, 2, ln), ln);
        IF argc = 0 THEN PushU; k := sp - 1 ELSE k := base + 2 END;
        FOR j := a TO b - 1 DO SetOwn(o, -j - 1, sk[k], si[k], sr[k]) END; Ret(base, kO, o, 0.0)
      ELSIF id = naAt THEN
        k := ArgInt(base, argc, 0, 0); IF k < 0 THEN k := k + ln END; p := -1; IF (k >= 0) & (k < ln) THEN p := ArrGet(o, k) END;
        IF p >= 0 THEN Ret(base, pK[p], pI[p], pR[p]) ELSE Ret(base, kU, 0, 0.0) END
      ELSIF id = naFlat THEN
        r := NewArr(); PushO(r);
        FOR j := 0 TO ln - 1 DO
          p := ArrGet(o, j);
          IF p >= 0 THEN
            IF (pK[p] = kO) & (oK[pI[p]] = oArr) THEN q := pI[p]; FOR k := 0 TO oLen[q] - 1 DO b := ArrGet(q, k); IF b >= 0 THEN ArrPush(r, pK[b], pI[b], pR[b]) END END
            ELSE ArrPush(r, pK[p], pI[p], pR[p])
            END
          END
        END;
        Ret(base, kO, r, 0.0)
      ELSE Ret(base, kU, 0, 0.0)
      END
    END
  END NativeArr;

  PROCEDURE Native(id, base, argc: INTEGER);
    VAR n, k, i, j, rad, ln, s, o, p: INTEGER; x: REAL; t: ARRAY 40 OF CHAR; neg: BOOLEAN;
  BEGIN
    IF (id >= 600) & (id < 800) THEN hNative(id, base, argc)   (* the page, Map and Set (ZyN7Dom) *)
    ELSIF (id >= 100) & (id < 200) THEN
      IF ((id = nsMatch) OR (id = nsSearch) OR (id = nsMatchAll)) & (sk[base + 1] = kS) THEN
        IF argc = 0 THEN PushS(AtomStr(0)); argc := 1 END;
        IF ~IsRx(base + 2) THEN s := ToStr(base + 2); PushS(s); o := NewRx(s, AtomStr(0)); sk[base + 2] := kO; si[base + 2] := o; sp := base + 3 END
      END;
      IF ((id = nsReplace) OR (id = nsReplaceAll) OR (id = nsSplit) OR (id = nsMatch) OR (id = nsSearch) OR (id = nsMatchAll))
          & (argc > 0) & (sk[base + 1] = kS) & IsRx(base + 2) THEN RxMethod(id, base, argc)
      ELSE NativeStr(id, base, argc)
      END
    ELSIF (id = nRxTest) OR (id = nRxExec) THEN
      IF IsRx(base + 1) THEN RxMethod(id, base, argc) ELSE Ret(base, kU, 0, 0.0) END
    ELSIF (id >= 320) & (id <= 327) OR (id = nPromise) THEN PromiseNative(id, base, argc)
    ELSIF (id = nRegExp) OR (id = nRxStr) OR (id >= nSymbol) & (id <= nArrOf) THEN NativeMore(id, base, argc)
    ELSIF (id >= 200) & (id < 300) THEN NativeArr(id, base, argc)
    ELSIF id = nnToFixed THEN
      ToNum(sk[base + 1], si[base + 1], sr[base + 1], k, i, x); j := ArgInt(base, argc, 0, 0); n := 0;
      IF k = kI THEN AddInt(tb, n, i); IF j > 0 THEN AddCh(tb, n, "."); FOR i := 1 TO j DO AddCh(tb, n, "0") END END
      ELSIF k = kR THEN AddReal(tb, n, x, j)
      ELSE AddVal(tb, n, k, i, x, FALSE, FALSE, 0)
      END;
      s := NewStr(tb, n); Ret(base, kS, s, 0.0)
    ELSIF id = nnToString THEN
      rad := ArgInt(base, argc, 0, 10); ToNum(sk[base + 1], si[base + 1], sr[base + 1], k, i, x);
      IF (k = kI) & (rad >= 2) & (rad <= 36) & (rad # 10) THEN
        neg := i < 0; IF neg THEN i := -i END; ln := 0;
        REPEAT j := i MOD rad; IF j < 10 THEN t[ln] := CHR(ORD("0") + j) ELSE t[ln] := CHR(ORD("a") + j - 10) END; INC(ln); i := i DIV rad UNTIL i = 0;
        n := 0; IF neg THEN AddCh(tb, n, "-") END; WHILE ln > 0 DO DEC(ln); AddCh(tb, n, t[ln]) END;
        s := NewStr(tb, n); Ret(base, kS, s, 0.0)
      ELSE s := ToStr(base + 1); Ret(base, kS, s, 0.0)
      END
    ELSIF id = noHasOwn THEN
      IF (argc > 0) & (sk[base + 1] = kO) THEN o := si[base + 1]; k := KeyOf(base + 1, base + 2);
        IF (oK[o] = oArr) & (k < 0) THEN p := ArrGet(o, -k - 1) ELSE p := FindOwn(o, k) END; sp := base; PushB(p >= 0)
      ELSE sp := base; PushB(FALSE)
      END
    ELSIF id = noToString THEN s := ToStr(base + 1); Ret(base, kS, s, 0.0)
    ELSIF id = 500 THEN   (* f.call(this, ...) *)
      FOR j := base TO sp - 2 DO sk[j] := sk[j + 1]; si[j] := si[j + 1]; sr[j] := sr[j + 1] END; DEC(sp);
      IF argc = 0 THEN PushU; callP(0) ELSE callP(argc - 1) END
    ELSIF id = 501 THEN   (* f.apply(this, [ ... ]) *)
      sk[base] := sk[base + 1]; si[base] := si[base + 1]; sr[base] := sr[base + 1];
      IF argc > 0 THEN sk[base + 1] := sk[base + 2]; si[base + 1] := si[base + 2]; sr[base + 1] := sr[base + 2] ELSE sk[base + 1] := kU END;
      IF (argc > 1) & (sk[base + 3] = kO) & (oK[si[base + 3]] = oArr) THEN o := si[base + 3] ELSE o := -1 END;
      sp := base + 2; n := 0;
      IF o >= 0 THEN FOR j := 0 TO oLen[o] - 1 DO p := ArrGet(o, j); IF p >= 0 THEN Push(pK[p], pI[p], pR[p]) ELSE PushU END; INC(n) END END;
      callP(n)
    ELSE NativeObj(id, base, argc)
    END
  END Native;


  (* ---------- taking values apart (patterns) ---------- *)


  PROCEDURE RunFields(f: INTEGER);   (* the fields of the class f (written x = ...), on this *)
    VAR p, m, key, x: INTEGER;
  BEGIN
    p := FindOwn(f, aFields);
    IF (p >= 0) & (pK[p] = kI) THEN
      x := pI[p]; m := nB[x];
      WHILE (m >= 0) & (ctl = cNone) & ~err DO
        IF nD[m] = 2 THEN
          Push(thisK, thisI, 0.0);
          IF nC[m] = 1 THEN evalP(nB[m]); key := KeyOf(sp - 1, sp - 1); Drop(1) ELSE key := nI[m] END;
          IF nA[m] >= 0 THEN evalP(nA[m]) ELSE PushU END;
          SetMember(sp - 2, key, sp - 1); Drop(2)
        END;
        m := nNext[m]
      END
    END
  END RunFields;

  PROCEDURE ClassEval(x: INTEGER);   (* class: its constructor, pushed *)
    VAR e, old, f, pr, pk, pi, m, key, o, base, pp, ok, oi, any: INTEGER;
  BEGIN
    base := sp; old := env;
    e := NewObj(oScope, env); PushO(e); env := e;
    pk := kU; pi := 0; pp := objectProto;
    IF nA[x] >= 0 THEN
      evalP(nA[x]); pk := sk[sp - 1]; pi := si[sp - 1];
      SetOwn(e, aSuperV, pk, pi, 0.0);
      IF (pk = kO) & (oK[pi] = oFun) THEN GetMember(sp - 1, aPrototype); IF sk[sp - 1] = kO THEN pp := si[sp - 1] END; Drop(1)
      ELSIF (pk = kF) & ((pi = nError) OR (pi >= 30) & (pi <= 33)) THEN pp := errorProto
      ELSIF pk = kNull THEN pp := -1
      END
    END;
    IF nC[x] >= 0 THEN f := NewFun(nC[x])
    ELSIF (pk = kO) & (oK[pi] = oFun) THEN f := NewObj(oFun, functionProto); oNode[f] := oNode[pi]; oEnv[f] := oEnv[pi]   (* the parent's constructor *)
    ELSE f := NewFun(nD[x])
    END;
    PushO(f);
    pr := NewObj(oPlain, pp); PushO(pr); SetOwn(f, aPrototype, kO, pr, 0.0); SetOwn(pr, aConstructor, kO, f, 0.0);
    IF (pk = kO) & (oK[pi] = oFun) THEN oProto[f] := pi END;   (* the static ones are inherited *)
    SetOwn(e, aClassV, kO, f, 0.0); IF nI[x] >= 0 THEN SetOwn(e, nI[x], kO, f, 0.0) END;
    any := 0; m := nB[x]; WHILE m >= 0 DO IF nD[m] = 2 THEN any := 1 END; m := nNext[m] END;
    IF any = 1 THEN IF nA[x] >= 0 THEN SetOwn(f, aFields, kI, x, 1.0) ELSE SetOwn(f, aFields, kI, x, 0.0) END END;
    m := nB[x]; ok := thisK; oi := thisI;
    WHILE (m >= 0) & (ctl # cThrow) & ~err DO
      IF nC[m] = 1 THEN evalP(nB[m]); key := KeyOf(sp - 1, sp - 1); Drop(1) ELSE key := nI[m] END;
      IF nD[m] <= 1 THEN
        o := NewFun(nA[m]); PushO(o);
        IF nD[m] = 1 THEN PutVal(f, key, sp - 1) ELSE PutVal(pr, key, sp - 1) END; Drop(1)
      ELSIF nD[m] = 3 THEN   (* a static field: this is the class *)
        thisK := kO; thisI := f; IF nA[m] >= 0 THEN evalP(nA[m]) ELSE PushU END; thisK := ok; thisI := oi;
        SetOwn(f, key, sk[sp - 1], si[sp - 1], sr[sp - 1]); Drop(1)
      END;
      m := nNext[m]
    END;
    env := old; sp := base; PushO(f)
  END ClassEval;

  PROCEDURE Bind(x, at: INTEGER; decl: BOOLEAN);   (* the pattern x gets the value at the stack place at *)
    VAR e, k, p, o, r, j: INTEGER;
  BEGIN
    IF (x < 0) OR err OR (ctl = cThrow) THEN
    ELSIF nK[x] = eName THEN IF decl THEN SetOwn(env, nI[x], sk[at], si[at], sr[at]) ELSE AssignVar(nI[x], at) END
    ELSIF nK[x] = eMem THEN evalP(nA[x]); SetMember(sp - 1, nI[x], at); Drop(1)
    ELSIF nK[x] = eIdx THEN evalP(nA[x]); evalP(nB[x]); k := KeyOf(sp - 2, sp - 1); SetMember(sp - 2, k, at); Drop(2)
    ELSIF nK[x] = eObj THEN
      e := nA[x];
      WHILE (e >= 0) & (ctl # cThrow) & ~err DO
        IF nD[e] = 2 THEN   (* ...rest: the keys not named *)
          o := NewObj(oPlain, objectProto); PushO(o);
          IF sk[at] = kO THEN
            p := oFirst[si[at]];
            WHILE p >= 0 DO
              r := nA[x]; k := 0; WHILE (r >= 0) & (r # e) DO IF nI[r] = pKey[p] THEN k := 1 END; r := nNext[r] END;
              IF k = 0 THEN SetOwn(o, pKey[p], pK[p], pI[p], pR[p]) END; p := pNext[p]
            END
          END;
          Bind(nA[e], sp - 1, decl); Drop(1)
        ELSE
          GetMember(at, nI[e]);
          IF (sk[sp - 1] = kU) & (nB[e] >= 0) THEN Drop(1); evalP(nB[e]) END;
          Bind(nA[e], sp - 1, decl); Drop(1)
        END;
        e := nNext[e]
      END
    ELSIF nK[x] = eArr THEN
      e := nA[x]; j := 0;
      WHILE (e >= 0) & (ctl # cThrow) & ~err DO
        IF nK[e] = eSpread THEN
          o := NewArr(); PushO(o);
          IF (sk[at] = kO) & (oK[si[at]] = oArr) THEN
            WHILE j < oLen[si[at]] DO p := ArrGet(si[at], j); IF p >= 0 THEN ArrPush(o, pK[p], pI[p], pR[p]) ELSE INC(oLen[o]) END; INC(j) END
          END;
          Bind(nA[e], sp - 1, decl); Drop(1)
        ELSIF nK[e] # eHole THEN
          IF (sk[at] = kO) & (oK[si[at]] = oArr) THEN p := ArrGet(si[at], j); IF p >= 0 THEN Push(pK[p], pI[p], pR[p]) ELSE PushU END
          ELSIF sk[at] = kS THEN IF j < SLen(si[at]) THEN PushS(CharAt(si[at], j)) ELSE PushU END
          ELSE PushU
          END;
          IF (sk[sp - 1] = kU) & (nB[e] >= 0) THEN Drop(1); evalP(nB[e]) END;
          Bind(nA[e], sp - 1, decl); Drop(1)
        END;
        INC(j); e := nNext[e]
      END
    END
  END Bind;

  (* ---------- calling a function ---------- *)

  PROCEDURE CallNow(argc: INTEGER);   (* [fn][this][args] on top -> the result in the place of fn *)
    VAR base, f, nd, e, p, k, j, r, s: INTEGER; b: ARRAY 80 OF CHAR;
  BEGIN
    base := sp - argc - 2;
    IF err THEN sp := base; PushU
    ELSIF sk[base] = kF THEN Native(si[base], base, argc)
    ELSIF (sk[base] = kO) & (oK[si[base]] = oFun) & (oNode[si[base]] < 0) THEN   (* resolve / reject of a promise *)
      f := si[base]; IF argc > 0 THEN Dup(base + 2) ELSE PushU END;
      IF oNode[f] = -2 THEN Settle(oEnv[f], 1, sp - 1) ELSE Settle(oEnv[f], 2, sp - 1) END;
      sp := base; PushU
    ELSIF (sk[base] = kO) & (oK[si[base]] = oFun) THEN
      f := si[base]; nd := oNode[f];
      IF fp >= MF - 1 THEN ThrowErr("RangeError", "Maximum call stack size exceeded", "", ""); sp := base; PushU
      ELSE
        fEnv[fp] := env; fThisK[fp] := thisK; fThisI[fp] := thisI; INC(fp);
        e := NewObj(oScope, oEnv[f]); env := e;
        IF nC[nd] = 1 THEN thisK := oTK[f]; thisI := oTI[f] ELSE thisK := sk[base + 1]; thisI := si[base + 1] END;
        p := nA[nd]; k := 0;
        WHILE (p >= 0) & (ctl # cThrow) & ~err DO
          IF nD[p] = 1 THEN   (* ...rest *)
            r := NewArr(); PushO(r); FOR j := k TO argc - 1 DO ArrPush(r, sk[base + 2 + j], si[base + 2 + j], sr[base + 2 + j]) END
          ELSIF (k < argc) & (sk[base + 2 + k] # kU) THEN Dup(base + 2 + k)
          ELSIF nA[p] >= 0 THEN evalP(nA[p])
          ELSE PushU
          END;
          Bind(nB[p], sp - 1, TRUE); Drop(1);
          INC(k); p := nNext[p]
        END;
        IF ctl # cThrow THEN
          r := NewArr(); PushO(r); FOR j := 0 TO argc - 1 DO ArrPush(r, sk[base + 2 + j], si[base + 2 + j], sr[base + 2 + j]) END;
          IF FindOwn(env, Atom("arguments")) < 0 THEN SetOwn(env, Atom("arguments"), kO, r, 0.0) END; Drop(1);
          Hoist(nB[nd], TRUE);
          p := FindOwn(f, aFields); r := 0;
          IF p >= 0 THEN IF pR[p] = 0.0 THEN r := 1 ELSIF nC[pI[p]] < 0 THEN r := 2 END END;
          IF r = 1 THEN RunFields(f) END;   (* a class: its fields first *)
          s := nB[nd]; WHILE (s >= 0) & (ctl = cNone) & ~err DO evalP(s); s := nNext[s] END;
          IF (r = 2) & (ctl # cThrow) THEN RunFields(f) END   (* derived, no constructor of its own: after the parent's *)
        END;
        DEC(fp); env := fEnv[fp]; thisK := fThisK[fp]; thisI := fThisI[fp];
        sp := base;
        IF ctl = cRet THEN Push(rk, ri, rr); ctl := cNone; rk := kU
        ELSE IF ctl # cThrow THEN ctl := cNone END; PushU
        END;
        IF nD[nd] = 1 THEN AsyncResult END   (* async: a promise *)
      END
    ELSE
      b := "is not a function"; ThrowErr("TypeError", "this value ", b, ""); sp := base; PushU
    END
  END CallNow;

  (* ---------- the evaluator ---------- *)

  PROCEDURE LoopCtl(VAR stop: BOOLEAN);   (* after a body of a loop *)
  BEGIN
    INC(steps); IF steps > maxSteps THEN ThrowErr("RangeError", "the script runs too long", "", "") END;
    IF ctl = cBreak THEN ctl := cNone; stop := TRUE ELSIF ctl = cCont THEN ctl := cNone ELSIF (ctl # cNone) OR err THEN stop := TRUE END
  END LoopCtl;

  PROCEDURE Eval(x: INTEGER);   (* an expression: its value pushed; a statement: nothing *)
    VAR k, o, e, a, b, op, key, cnt, base, old, j, p, n, s, t, tk, ti: INTEGER; stop, tr, skip: BOOLEAN; nm: ARRAY 80 OF CHAR; rt: REAL;
  BEGIN
    k := nK[x];
    IF err THEN IF k < sVar THEN PushU END
    ELSIF k = eNum THEN IF nD[x] = 1 THEN PushR(nR[x]) ELSE PushI(nI[x]) END
    ELSIF k = eStr THEN
      IF nD[x] = 2 THEN RxLiteral(nI[x]) ELSE PushS(AtomStr(nI[x])) END
    ELSIF k = eClass THEN ClassEval(x)
    ELSIF k = eSuper THEN   (* super.x: on the parent's prototype *)
      p := LookupVar(aSuperV); IF p >= 0 THEN Push(pK[p], pI[p], pR[p]); GetMember(sp - 1, aPrototype); Collapse(1) ELSE PushU END
    ELSIF k = eTrue THEN PushB(TRUE) ELSIF k = eFalse THEN PushB(FALSE) ELSIF k = eNull THEN Push(kNull, 0, 0.0) ELSIF k = eUndef THEN PushU
    ELSIF k = eThis THEN Push(thisK, thisI, 0.0)
    ELSIF k = eName THEN
      p := LookupVar(nI[x]);
      IF p >= 0 THEN Push(pK[p], pI[p], pR[p]) ELSE KeyName(nI[x], nm); ThrowErr("ReferenceError", nm, " is not defined", ""); PushU END
    ELSIF k = eArr THEN
      o := NewArr(); PushO(o); e := nA[x];
      WHILE (e >= 0) & (ctl # cThrow) DO
        IF nK[e] = eHole THEN INC(oLen[o])
        ELSIF nK[e] = eSpread THEN
          evalP(nA[e]); Iterable(sp - 1);
          IF (sk[sp - 1] = kO) & (oK[si[sp - 1]] = oArr) THEN
            b := si[sp - 1]; FOR j := 0 TO oLen[b] - 1 DO p := ArrGet(b, j); IF p >= 0 THEN ArrPush(o, pK[p], pI[p], pR[p]) ELSE INC(oLen[o]) END END
          ELSIF sk[sp - 1] = kS THEN
            b := si[sp - 1]; j := 0; WHILE j < SLen(b) DO s := CharAt(b, j); ArrPush(o, kS, s, 0.0); j := j + SLen(s) END
          END;
          Drop(1)
        ELSE evalP(e); ArrPush(o, sk[sp - 1], si[sp - 1], sr[sp - 1]); Drop(1)
        END;
        e := nNext[e]
      END
    ELSIF k = eObj THEN
      o := NewObj(oPlain, objectProto); PushO(o); e := nA[x];
      WHILE (e >= 0) & (ctl # cThrow) DO
        IF nD[e] = 2 THEN
          evalP(nA[e]);
          IF sk[sp - 1] = kO THEN p := oFirst[si[sp - 1]]; WHILE p >= 0 DO SetOwn(o, pKey[p], pK[p], pI[p], pR[p]); p := pNext[p] END END;
          Drop(1)
        ELSIF nD[e] = 1 THEN evalP(nB[e]); key := KeyOf(sp - 2, sp - 1); evalP(nA[e]); PutVal(o, key, sp - 1); Drop(2)
        ELSE evalP(nA[e]); PutVal(o, nI[e], sp - 1); Drop(1)
        END;
        e := nNext[e]
      END
    ELSIF k = eFunc THEN o := NewFun(x); PushO(o)
    ELSIF k = eTmpl THEN
      e := nA[x]; cnt := 0; base := sp;
      WHILE (e >= 0) & (ctl # cThrow) DO evalP(e); INC(cnt); e := nNext[e] END;
      n := 0; FOR j := base TO sp - 1 DO AddVal(tb, n, sk[j], si[j], sr[j], FALSE, FALSE, 0) END;
      s := NewStr(tb, n); sp := base; PushS(s)
    ELSIF k = eSeq THEN evalP(nA[x]); Drop(1); evalP(nB[x])
    ELSIF k = eCond THEN
      evalP(nA[x]); tr := Truthy(sk[sp - 1], si[sp - 1], sr[sp - 1]); Drop(1);
      IF tr THEN evalP(nB[x]) ELSE evalP(nC[x]) END
    ELSIF k = eLog THEN
      evalP(nA[x]); op := nI[x];
      tr := Truthy(sk[sp - 1], si[sp - 1], sr[sp - 1]);
      IF (op = opAnd) & tr OR (op = opOr) & ~tr OR (op = opNullish) & ((sk[sp - 1] = kU) OR (sk[sp - 1] = kNull)) THEN Drop(1); evalP(nB[x]) END
    ELSIF k = eBin THEN
      evalP(nA[x]); evalP(nB[x]); op := nI[x];
      IF op = opIn THEN
        IF sk[sp - 1] # kO THEN ThrowErr("TypeError", "Cannot use 'in' operator here", "", ""); Drop(2); PushU
        ELSE key := KeyOf(sp - 1, sp - 2); o := si[sp - 1];
          IF (oK[o] = oArr) & (key < 0) THEN p := ArrGet(o, -key - 1) ELSIF (oK[o] = oArr) & (key = aLength) THEN p := 0 ELSE p := Find(o, key) END;
          Drop(2); PushB(p >= 0)
        END
      ELSIF op = opInst THEN
        tr := FALSE;
        IF (sk[sp - 1] = kF) & (si[sp - 1] = nArray) THEN tr := (sk[sp - 2] = kO) & (oK[si[sp - 2]] = oArr)
        ELSIF (sk[sp - 1] = kF) & ((si[sp - 1] = nError) OR (si[sp - 1] >= 30) & (si[sp - 1] <= 33)) THEN
          tr := (sk[sp - 2] = kO) & (oK[si[sp - 2]] = oErr);
          IF ~tr & (sk[sp - 2] = kO) THEN o := oProto[si[sp - 2]]; j := 0; WHILE (o >= 0) & ~tr & (j < 100) DO IF o = errorProto THEN tr := TRUE END; o := oProto[o]; INC(j) END END
        ELSIF (sk[sp - 1] = kF) & (si[sp - 1] = nObject) THEN tr := sk[sp - 2] = kO
        ELSIF (sk[sp - 1] = kF) & (si[sp - 1] = nPromise) THEN tr := IsPromise(sk[sp - 2], si[sp - 2])
        ELSIF (sk[sp - 1] = kF) & ((si[sp - 1] = nMap) OR (si[sp - 1] = nSet)) THEN
          tr := (sk[sp - 2] = kO) & ((si[sp - 1] = nMap) & (oProto[si[sp - 2]] = mapProto) OR (si[sp - 1] = nSet) & (oProto[si[sp - 2]] = setProto))
        ELSIF (sk[sp - 1] = kF) & (si[sp - 1] = nRegExp) THEN tr := IsRx(sp - 2)
        ELSIF (sk[sp - 1] = kO) & (oK[si[sp - 1]] = oFun) & (sk[sp - 2] = kO) THEN
          GetMember(sp - 1, aPrototype); b := si[sp - 1]; Drop(1);
          o := oProto[si[sp - 2]]; j := 0; WHILE (o >= 0) & ~tr & (j < 100) DO IF o = b THEN tr := TRUE END; o := oProto[o]; INC(j) END
        END;
        Drop(2); PushB(tr)
      ELSE Arith(op)
      END
    ELSIF k = eUn THEN
      op := nI[x]; a := nA[x];
      IF (op = opTypeof) & (nK[a] = eName) & (LookupVar(nI[a]) < 0) THEN PushS(AtomStr(Atom("undefined")))
      ELSIF op = opDelete THEN
        IF (nK[a] = eMem) OR (nK[a] = eIdx) THEN
          evalP(nA[a]); IF nK[a] = eMem THEN key := nI[a] ELSE evalP(nB[a]); key := KeyOf(sp - 2, sp - 1); Drop(1) END;
          IF sk[sp - 1] = kO THEN DelOwn(si[sp - 1], key) END; Drop(1)
        END;
        PushB(TRUE)
      ELSE
        evalP(a); j := sp - 1;
        IF op = opNot THEN tr := Truthy(sk[j], si[j], sr[j]); Drop(1); PushB(~tr)
        ELSIF op = opTypeof THEN s := AtomStr(TypeAtom(sk[j], si[j])); Drop(1); PushS(s)
        ELSIF op = opVoid THEN Drop(1); PushU
        ELSIF op = opAwait THEN AwaitTop
        ELSIF op = opBnot THEN o := ToInt32(sk[j], si[j], sr[j]); Drop(1); PushI(-o - 1)
        ELSE
          ToNum(sk[j], si[j], sr[j], o, b, rt); Drop(1);   
          IF op = opPlus THEN Push(o, b, rt)
          ELSIF o = kI THEN IF b = -2147483647 - 1 THEN PushR(-FLT(b)) ELSE PushI(-b) END
          ELSIF o = kR THEN PushR(-rt) ELSIF o = kInf THEN Push(kInf, -b, 0.0) ELSE Push(o, b, rt)
          END
        END
      END
    ELSIF (k = eAsg) OR (k = eUpd) THEN
      a := nA[x]; op := nI[x];
      IF (k = eAsg) & (op = 0) & (nD[a] = 1) THEN evalP(nB[x]); Bind(a, sp - 1, FALSE)
      ELSIF (nK[a] # eName) & (nK[a] # eMem) & (nK[a] # eIdx) THEN SynErr("an assignment to something that cannot be assigned"); PushU
      ELSE
        base := sp; key := 0;
        IF nK[a] = eMem THEN evalP(nA[a]); key := nI[a]
        ELSIF nK[a] = eIdx THEN evalP(nA[a]); evalP(nB[a]); key := KeyOf(sp - 2, sp - 1); Drop(1)
        END;
        IF (k = eAsg) & (op = 0) THEN evalP(nB[x])
        ELSE
          IF nK[a] = eName THEN
            p := LookupVar(nI[a]); IF p >= 0 THEN Push(pK[p], pI[p], pR[p]) ELSE KeyName(nI[a], nm); ThrowErr("ReferenceError", nm, " is not defined", ""); PushU END
          ELSE GetMember(base, key)
          END;
          IF k = eUpd THEN
            ToNum(sk[sp - 1], si[sp - 1], sr[sp - 1], o, b, rt); Drop(1); Push(o, b, rt); Dup(sp - 1);
            PushI(op); Arith(opAdd)
          ELSIF (op = opAnd) OR (op = opOr) OR (op = opNullish) THEN
            tr := Truthy(sk[sp - 1], si[sp - 1], sr[sp - 1]);
            IF (op = opAnd) & tr OR (op = opOr) & ~tr OR (op = opNullish) & ((sk[sp - 1] = kU) OR (sk[sp - 1] = kNull)) THEN Drop(1); evalP(nB[x]) END
          ELSE evalP(nB[x]); Arith(op)
          END
        END;
        IF ctl # cThrow THEN
          IF nK[a] = eName THEN AssignVar(nI[a], sp - 1) ELSE SetMember(base, key, sp - 1) END
        END;
        IF (k = eUpd) & (nC[x] # 1) THEN   (* x++: the old value *)
          sk[sp - 1] := sk[sp - 2]; si[sp - 1] := si[sp - 2]; sr[sp - 1] := sr[sp - 2]
        END;
        IF k = eUpd THEN Collapse(1) END;
        Collapse(sp - 1 - base)
      END
    ELSIF k = eMem THEN
      evalP(nA[x]);
      IF (nD[x] = 1) & ((sk[sp - 1] = kU) OR (sk[sp - 1] = kNull)) THEN sk[sp - 1] := kU
      ELSIF (nK[nA[x]] = eSuper) & (sk[sp - 1] = kO) & (AccKind(kO, FindVal(si[sp - 1], nI[x])) = 2) THEN   (* super.getter: on this *)
        o := FindVal(si[sp - 1], nI[x]); Drop(1); PushO(o); Push(thisK, thisI, 0.0); callP(0)
      ELSE GetMember(sp - 1, nI[x]); Collapse(1)
      END
    ELSIF k = eIdx THEN
      evalP(nA[x]);
      IF (nD[x] = 1) & ((sk[sp - 1] = kU) OR (sk[sp - 1] = kNull)) THEN sk[sp - 1] := kU
      ELSE evalP(nB[x]); key := KeyOf(sp - 2, sp - 1); GetMember(sp - 2, key); Collapse(2)
      END
    ELSIF (k = eCall) OR (k = eNew) THEN
      a := nA[x]; base := sp; o := -1; skip := FALSE;
      IF (k = eCall) & (nK[a] = eSuper) THEN   (* super(...): the parent's constructor, on this *)
        p := LookupVar(aSuperV); IF p >= 0 THEN Push(pK[p], pI[p], pR[p]) ELSE PushU END; Push(thisK, thisI, 0.0)
      ELSIF (k = eCall) & ((nK[a] = eMem) OR (nK[a] = eIdx)) THEN
        evalP(nA[a]);
        IF (nD[a] = 1) & ((sk[sp - 1] = kU) OR (sk[sp - 1] = kNull)) THEN PushU; skip := TRUE
        ELSE
          IF nK[a] = eMem THEN key := nI[a] ELSE evalP(nB[a]); key := KeyOf(sp - 2, sp - 1); Drop(1) END;
          GetMember(base, key)
        END;
        tk := sk[base]; ti := si[base]; rt := sr[base];   (* [obj][fn] -> [fn][obj] *)
        sk[base] := sk[base + 1]; si[base] := si[base + 1]; sr[base] := sr[base + 1];
        sk[base + 1] := tk; si[base + 1] := ti; sr[base + 1] := rt;
        IF nK[nA[a]] = eSuper THEN sk[base + 1] := thisK; si[base + 1] := thisI END   (* super.m(): this stays *)
      ELSE
        evalP(a);
        IF k = eNew THEN
          IF (sk[sp - 1] = kO) & (oK[si[sp - 1]] = oFun) THEN
            GetMember(sp - 1, aPrototype); b := sk[sp - 1]; j := si[sp - 1]; Drop(1);
            IF b = kO THEN o := NewObj(oPlain, j) ELSE o := NewObj(oPlain, objectProto) END; PushO(o)
          ELSE PushU
          END
        ELSE PushU
        END
      END;
      IF (ctl = cThrow) OR err OR skip THEN sp := base; PushU
      ELSIF (nD[x] = 1) & ((sk[base] = kU) OR (sk[base] = kNull)) THEN sp := base; PushU   (* f?.() *)
      ELSIF (sk[base] # kF) & ~((sk[base] = kO) & (oK[si[base]] = oFun)) THEN
        NodeName(a, nm); ThrowErr("TypeError", nm, " is not a function", ""); sp := base; PushU
      ELSE
        cnt := 0; e := nB[x];
        WHILE (e >= 0) & (ctl # cThrow) & ~err DO
          IF nK[e] = eSpread THEN
            evalP(nA[e]); Iterable(sp - 1);
            IF (sk[sp - 1] = kO) & (oK[si[sp - 1]] = oArr) THEN
              b := si[sp - 1]; Drop(1); FOR j := 0 TO oLen[b] - 1 DO p := ArrGet(b, j); IF p >= 0 THEN Push(pK[p], pI[p], pR[p]) ELSE PushU END; INC(cnt) END
            ELSE INC(cnt)
            END
          ELSE evalP(e); INC(cnt)
          END;
          e := nNext[e]
        END;
        IF ctl = cThrow THEN sp := base; PushU
        ELSE
          callP(cnt);
          IF (k = eNew) & (o >= 0) & (sk[sp - 1] # kO) THEN sk[sp - 1] := kO; si[sp - 1] := o END;
          IF (k = eCall) & (nK[a] = eSuper) & (ctl = cNone) THEN   (* after super(): the fields of this class *)
            sk[sp - 1] := kU; p := LookupVar(aClassV); IF (p >= 0) & (pK[p] = kO) THEN RunFields(pI[p]) END
          END
        END
      END
    (* ---- statements ---- *)
    ELSIF k = sExpr THEN evalP(nA[x]); Drop(1)
    ELSIF k = sVar THEN
      e := nA[x];
      WHILE (e >= 0) & (ctl # cThrow) & ~err DO
        IF nA[e] >= 0 THEN evalP(nA[e]); Bind(nB[e], sp - 1, nI[x] > 0); Drop(1)
        ELSIF nI[x] > 0 THEN PushU; Bind(nB[e], sp - 1, TRUE); Drop(1)
        END;
        e := nNext[e]
      END
    ELSIF k = sBlock THEN
      old := env; IF nC[x] = 1 THEN env := NewObj(oScope, old) END;
      e := nA[x]; WHILE (e >= 0) & (ctl = cNone) & ~err DO evalP(e); e := nNext[e] END;
      env := old
    ELSIF k = sIf THEN
      evalP(nA[x]); tr := Truthy(sk[sp - 1], si[sp - 1], sr[sp - 1]); Drop(1);
      IF tr THEN evalP(nB[x]) ELSIF nC[x] >= 0 THEN evalP(nC[x]) END
    ELSIF k = sWhile THEN
      stop := FALSE;
      WHILE ~stop DO
        evalP(nA[x]); tr := Truthy(sk[sp - 1], si[sp - 1], sr[sp - 1]); Drop(1);
        IF ~tr OR (ctl # cNone) THEN stop := TRUE ELSE evalP(nB[x]); LoopCtl(stop) END
      END
    ELSIF k = sDo THEN
      stop := FALSE;
      WHILE ~stop DO
        evalP(nB[x]); LoopCtl(stop);
        IF ~stop THEN evalP(nA[x]); tr := Truthy(sk[sp - 1], si[sp - 1], sr[sp - 1]); Drop(1); IF ~tr OR (ctl # cNone) THEN stop := TRUE END END
      END
    ELSIF k = sFor THEN
      old := env; IF nI[x] = 1 THEN env := NewObj(oScope, old) END;
      IF nA[x] >= 0 THEN evalP(nA[x]) END;
      stop := ctl # cNone;
      WHILE ~stop DO
        IF nB[x] >= 0 THEN evalP(nB[x]); tr := Truthy(sk[sp - 1], si[sp - 1], sr[sp - 1]); Drop(1) ELSE tr := TRUE END;
        IF ~tr OR (ctl # cNone) THEN stop := TRUE
        ELSE
          evalP(nD[x]); LoopCtl(stop);
          IF ~stop THEN
            IF nI[x] = 1 THEN   (* let: a new set of the variables for the next turn *)
              e := NewObj(oScope, old); p := oFirst[env]; WHILE p >= 0 DO SetOwn(e, pKey[p], pK[p], pI[p], pR[p]); p := pNext[p] END; env := e
            END;
            IF nC[x] >= 0 THEN evalP(nC[x]); Drop(1) END;
            IF ctl # cNone THEN stop := TRUE END
          END
        END
      END;
      env := old
    ELSIF (k = sForIn) OR (k = sForOf) THEN
      old := env; t := sp; evalP(nB[x]); base := sp - 1; IF k = sForOf THEN Iterable(base) END;
      IF k = sForIn THEN   (* the keys, as an array *)
        o := NewArr(); PushO(o);
        IF sk[base] = kO THEN
          b := si[base];
          IF oK[b] = oArr THEN FOR j := 0 TO oLen[b] - 1 DO IF ArrGet(b, j) >= 0 THEN ArrPush(o, kS, AtomStr(AtomInt(j)), 0.0) END END
          ELSE p := oFirst[b]; WHILE p >= 0 DO IF pKey[p] >= 0 THEN ArrPush(o, kS, AtomStr(pKey[p]), 0.0) END; p := pNext[p] END
          END
        ELSIF sk[base] = kS THEN FOR j := 0 TO SLen(si[base]) - 1 DO ArrPush(o, kS, AtomStr(AtomInt(j)), 0.0) END
        END;
        base := sp - 1
      END;
      j := 0; stop := FALSE;
      WHILE ~stop DO
        IF (sk[base] = kO) & (oK[si[base]] = oArr) THEN
          IF j >= oLen[si[base]] THEN stop := TRUE ELSE p := ArrGet(si[base], j); IF p >= 0 THEN Push(pK[p], pI[p], pR[p]) ELSE PushU END; INC(j) END
        ELSIF sk[base] = kS THEN
          IF j >= SLen(si[base]) THEN stop := TRUE ELSE s := CharAt(si[base], j); PushS(s); j := j + SLen(s) END
        ELSE
          IF sk[base] # kO THEN IF (sk[base] = kU) OR (sk[base] = kNull) OR (k = sForOf) THEN IF k = sForOf THEN ThrowErr("TypeError", "the value is not iterable", "", "") END END END;
          stop := TRUE
        END;
        IF ~stop THEN
          IF nK[nA[x]] = sVar THEN
            IF nI[nA[x]] > 0 THEN env := NewObj(oScope, old) END;
            Bind(nB[nA[nA[x]]], sp - 1, nI[nA[x]] > 0)
          ELSE Bind(nA[x], sp - 1, FALSE)
          END;
          Drop(1);
          IF ctl = cNone THEN evalP(nC[x]) END; LoopCtl(stop);
          env := old
        END
      END;
      sp := t; env := old
    ELSIF k = sRet THEN
      IF nA[x] >= 0 THEN evalP(nA[x]) ELSE PushU END;
      IF ctl # cThrow THEN rk := sk[sp - 1]; ri := si[sp - 1]; rr := sr[sp - 1]; ctl := cRet END; Drop(1)
    ELSIF k = sBreak THEN ctl := cBreak
    ELSIF k = sCont THEN ctl := cCont
    ELSIF k = sThrow THEN
      evalP(nA[x]); IF ctl # cThrow THEN rk := sk[sp - 1]; ri := si[sp - 1]; rr := sr[sp - 1]; ctl := cThrow END; Drop(1)
    ELSIF k = sTry THEN
      base := sp; old := env; t := fp;
      e := nA[x]; WHILE (e >= 0) & (ctl = cNone) & ~err DO evalP(e); e := nNext[e] END;
      IF (ctl = cThrow) & (nB[x] = 1) & ~err THEN
        ctl := cNone; sp := base; env := old; fp := t;
        env := NewObj(oScope, old); IF nI[x] >= 0 THEN SetOwn(env, nI[x], rk, ri, rr) END; rk := kU;
        e := nC[x]; WHILE (e >= 0) & (ctl = cNone) & ~err DO evalP(e); e := nNext[e] END;
        env := old
      END;
      IF (nD[x] >= 0) & ~err THEN
        IF ctl = cThrow THEN sp := base; env := old END;
        Push(rk, ri, rr); j := ctl; ctl := cNone;
        e := nD[x]; WHILE (e >= 0) & (ctl = cNone) & ~err DO evalP(e); e := nNext[e] END;
        IF ctl = cNone THEN ctl := j; rk := sk[sp - 1]; ri := si[sp - 1]; rr := sr[sp - 1] END;
        Drop(1)
      END
    ELSIF k = sSwitch THEN
      evalP(nA[x]); base := sp - 1; e := nB[x]; a := -1; b := -1;
      WHILE (e >= 0) & (a < 0) & (ctl = cNone) DO
        IF nA[e] < 0 THEN b := e ELSE evalP(nA[e]); IF StrictEq(base, sp - 1) THEN a := e END; Drop(1) END;
        e := nNext[e]
      END;
      IF a < 0 THEN a := b END;
      WHILE (a >= 0) & (ctl = cNone) & ~err DO
        e := nB[a]; WHILE (e >= 0) & (ctl = cNone) & ~err DO evalP(e); e := nNext[e] END;
        a := nNext[a]
      END;
      IF ctl = cBreak THEN ctl := cNone END;
      sp := base
    ELSIF (k = sFunc) OR (k = sEmpty) OR (k = sDecl) THEN
    ELSE IF k < sVar THEN PushU END
    END
  END Eval;


  (* ---------- the program ---------- *)

  PROCEDURE Program(): INTEGER;   (* the statements of the whole program, chained *)
    VAR first, last, x: INTEGER;
  BEGIN
    first := -1; last := -1;
    WHILE (tkK[tp] # tEnd) & ~err DO x := Stmt(); IF x >= 0 THEN Chain(first, last, x) END END
    RETURN first
  END Program;

  PROCEDURE G*(name: ARRAY OF CHAR; k, i: INTEGER);   (* a global *)
  BEGIN SetOwn(global, Atom(name), k, i, 0.0)
  END G;

  PROCEDURE M*(o: INTEGER; name: ARRAY OF CHAR; id: INTEGER);   (* a native function as a property *)
  BEGIN SetOwn(o, Atom(name), kF, id, 0.0)
  END M;

  PROCEDURE Init;
    VAR o, i: INTEGER;
  BEGIN
    err := FALSE; errMsg[0] := 0X; ctl := cNone; rk := kU; ri := 0; rr := 0.0; steps := 0; maxSteps := MAXSTEPS;
    root := -1; noGc := FALSE; srcN := 0; awaitMiss := FALSE;
    nat := 0; atTop := 0; FOR i := 0 TO AH - 1 DO atH[i] := 0 END;
    i := Atom("");   (* atom 0: the empty string *)
    ns := 0; sFree := -1; scTop := 0; no := 0; oFreeL := -1; np := 0; pFreeL := -1; sp := 0; fp := 0; nn := 0; ntk := 0; tp := 0;
    aLength := Atom("length"); aPrototype := Atom("prototype"); aConstructor := Atom("constructor");
    aMessage := Atom("message"); aName := Atom("name"); aThen := Atom("then");
    global := -1; env := -1; objectProto := -1; regexpProto := -1; promiseProto := -1; mapProto := -1; setProto := -1; arrayProto := -1; functionProto := -1; errorProto := -1; thisK := kU; thisI := 0;
    objectProto := NewObj(oPlain, -1); arrayProto := NewObj(oPlain, objectProto); functionProto := NewObj(oPlain, objectProto);
    errorProto := NewObj(oPlain, objectProto); SetOwn(errorProto, aName, kS, AtomStr(Atom("Error")), 0.0); SetOwn(errorProto, aMessage, kS, AtomStr(0), 0.0);
    global := NewObj(oPlain, -1); env := global;
    G("undefined", kU, 0); G("NaN", kNaN, 0); G("Infinity", kInf, 1);
    o := NewObj(oPlain, objectProto); G("console", kO, o); M(o, "log", nLog); M(o, "warn", nLog); M(o, "error", nLog); M(o, "info", nLog); M(o, "debug", nLog);
    o := NewObj(oPlain, objectProto); G("Math", kO, o);
    M(o, "floor", nFloor); M(o, "ceil", nCeil); M(o, "round", nRound); M(o, "abs", nAbs); M(o, "max", nMax); M(o, "min", nMin);
    M(o, "sqrt", nSqrt); M(o, "pow", nPow); M(o, "random", nRandom); M(o, "trunc", nTrunc); M(o, "sign", nSign);
    SetOwn(o, Atom("PI"), kR, 0, 3.1415927); SetOwn(o, Atom("E"), kR, 0, 2.7182817);
    o := NewObj(oPlain, objectProto); G("JSON", kO, o); M(o, "stringify", nStringify); M(o, "parse", 723);
    G("parseInt", kF, nParseInt); G("parseFloat", kF, nParseFloat); G("isNaN", kF, nIsNaN);
    G("String", kF, nString); G("Number", kF, nNumber); G("Boolean", kF, nBoolean); G("Array", kF, nArray); G("Object", kF, nObject);
    G("Error", kF, nError); G("TypeError", kF, 30); G("RangeError", kF, 31); G("SyntaxError", kF, 32); G("ReferenceError", kF, 33);
    G("globalThis", kO, global);
    aRx := Atom("#rx"); aLastIndex := Atom("lastIndex"); aSuperV := Atom("#super"); aClassV := Atom("#class"); aFields := Atom("#fields");
    aPState := Atom("#pstate"); aPValue := Atom("#pvalue"); aPCbs := Atom("#pcbs"); aJf := Atom("#jf"); aJr := Atom("#jr"); aJp := Atom("#jp");
    aJobs := Atom("#jobs"); accessors := FALSE; rxSrcS := 1000000000; rxFlagS := 1000000000; rxOk := FALSE;
    regexpProto := NewObj(oPlain, objectProto); M(regexpProto, "test", nRxTest); M(regexpProto, "exec", nRxExec); M(regexpProto, "toString", nRxStr);
    promiseProto := NewObj(oPlain, objectProto); M(promiseProto, "then", nThen); M(promiseProto, "catch", nCatch); M(promiseProto, "finally", nFinally);
    G("RegExp", kF, nRegExp); G("Promise", kF, nPromise); G("Symbol", kF, nSymbol);
    aItems := Atom("#items"); aSize := Atom("size");
    mapProto := NewObj(oPlain, objectProto); M(mapProto, "get", 701); M(mapProto, "set", 702); M(mapProto, "has", 703);
    M(mapProto, "delete", 704); M(mapProto, "clear", 705); M(mapProto, "forEach", 706); M(mapProto, "keys", 707);
    M(mapProto, "values", 708); M(mapProto, "entries", 709);
    setProto := NewObj(oPlain, objectProto); M(setProto, "add", 711); M(setProto, "has", 712); M(setProto, "delete", 713);
    M(setProto, "clear", 714); M(setProto, "forEach", 715); M(setProto, "values", 716); M(setProto, "keys", 716); M(setProto, "entries", 717);
    G("Map", kF, nMap); G("WeakMap", kF, nMap); G("Set", kF, nSet); G("WeakSet", kF, nSet); G("fetch", kF, 720)
  END Init;

  PROCEDURE Load(name: ARRAY OF CHAR): BOOLEAN;
    VAR h, c: INTEGER;
  BEGIN
    srcN := 0; h := File.Open(name);
    IF h >= 0 THEN
      c := File.Read(h); WHILE (c >= 0) & (srcN < SRC - 2) DO src[srcN] := CHR(c); INC(srcN); c := File.Read(h) END;
      File.Close(h)
    END;
    src[srcN] := 0X; src[srcN + 1] := 0X
    RETURN h >= 0
  END Load;


  (* ---------- for the page (ZyN7Dom1): its hooks, and what it asks of the language ---------- *)

  PROCEDURE NoGet(o, key: INTEGER): BOOLEAN;
  BEGIN RETURN FALSE
  END NoGet;

  PROCEDURE NoSet(o, key, vat: INTEGER): BOOLEAN;
  BEGIN RETURN FALSE
  END NoSet;

  PROCEDURE NoMethod(key: INTEGER): INTEGER;
  BEGIN RETURN 0
  END NoMethod;

  PROCEDURE NoNative(id, base, argc: INTEGER);
  BEGIN Ret(base, kU, 0, 0.0)
  END NoNative;

  PROCEDURE Hooks*(g: PG; s: PS; m: PM; n: PN);   (* the page: its properties, its methods, its natives (600 .. 699) *)
  BEGIN hGet := g; hSet := s; hMethod := m; hNative := n
  END Hooks;

  PROCEDURE Start*(out: INTEGER);   (* all new (as Run does), the console into the file out *)
  BEGIN Init; outH := out
  END Start;

  PROCEDURE SetRoot*(o: INTEGER);
  BEGIN root := o
  END SetRoot;

  PROCEDURE SetOut*(h: INTEGER);
  BEGIN outH := h
  END SetOut;

  PROCEDURE OpenOut*(name: ARRAY OF CHAR): INTEGER;   (* the console into the file name, opened here: on the phone the
    handle of a file works only in the module that opened it (the console of ZyN7Dom stayed empty) *)
  BEGIN outH := File.Create(name)
    RETURN outH
  END OpenOut;

  PROCEDURE OutByte*(b: INTEGER);   (* one byte into the console *)
  BEGIN IF outH >= 0 THEN File.Write(outH, b) END
  END OutByte;

  PROCEDURE CloseOut*;
  BEGIN IF outH >= 0 THEN File.Close(outH); outH := -1 END
  END CloseOut;

  PROCEDURE SetLimit*(n: INTEGER);   (* how many turns of loops, from now *)
  BEGIN maxSteps := n; steps := 0
  END SetLimit;

  PROCEDURE SetSp*(n: INTEGER);
  BEGIN sp := n
  END SetSp;

  PROCEDURE SetNoGc*(b: BOOLEAN);
  BEGIN noGc := b
  END SetNoGc;

  PROCEDURE SetFn*(o, key, k, i: INTEGER);   (* a property, without a REAL *)
  BEGIN SetOwn(o, key, k, i, 0.0)
  END SetFn;

  PROCEDURE Call*(argc: INTEGER);   (* [fn][this][args] on top -> the result in the place of fn *)
  BEGIN callP(argc)
  END Call;

  PROCEDURE WriteOut*(VAR b: ARRAY OF CHAR; n: INTEGER);   (* a line of the console *)
    VAR j: INTEGER;
  BEGIN IF outH >= 0 THEN FOR j := 0 TO n - 1 DO File.Write(outH, ORD(b[j])) END; File.Write(outH, 10) END
  END WriteOut;

  PROCEDURE Uncaught*;   (* what was thrown and not caught, into the console; the error goes on (err) *)
    VAR n: INTEGER;
  BEGIN
    IF ctl = cThrow THEN
      n := 0; AddStr(tb, n, "Uncaught "); AddVal(tb, n, rk, ri, rr, (rk # kO) OR (oK[ri] # oErr), FALSE, 0); WriteOut(tb, n); rk := kU
    END;
    ctl := cNone
  END Uncaught;

  PROCEDURE TopReset*;   (* at the top (a script, a listener, a timer is over): report, the jobs of promises, then all as at the start *)
    VAR n: INTEGER;
  BEGIN
    Uncaught; IF ~err THEN sp := 0; fp := 0; env := global; thisK := kU; Drain; Uncaught END;
    IF err THEN n := 0; AddStr(tb, n, errMsg); WriteOut(tb, n); err := FALSE; errMsg[0] := 0X END;
    sp := 0; fp := 0; env := global; thisK := kU; thisI := 0; ctl := cNone; rk := kU; noGc := FALSE
  END TopReset;

  PROCEDURE SrcAdd(s: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) & (srcN < SRC - 2) DO src[srcN] := s[i]; INC(srcN); INC(i) END
  END SrcAdd;

  PROCEDURE RunCode*(VAR b: ARRAY OF CHAR; from, n: INTEGER): BOOLEAN;   (* b[from .. from + n): a script, run in the global scope *)
    VAR s, t, prog, k: INTEGER; ok: BOOLEAN;
  BEGIN
    ok := srcN + n + 2 < SRC;
    IF ok THEN
      s := srcN; FOR k := 0 TO n - 1 DO src[srcN] := b[from + k]; INC(srcN) END; src[srcN] := 0X; src[srcN + 1] := 0X;
      t := ntk; Lex(s);
      IF ~err THEN tp := t; prog := Program() END;
      IF ~err THEN
        env := global; Hoist(prog, TRUE);
        k := prog; WHILE (k >= 0) & (ctl = cNone) & ~err DO Eval(k); k := nNext[k] END
      END
    END
    RETURN ok
  END RunCode;

  PROCEDURE CompileFn*(VAR b: ARRAY OF CHAR; n: INTEGER): BOOLEAN;   (* the code b[0 .. n) as function (event) { ... }: pushed *)
    VAR start, t0, x, k, e: INTEGER; ok: BOOLEAN;
  BEGIN
    ok := FALSE;
    IF srcN + n + 40 < SRC THEN
      start := srcN; SrcAdd("(function (event) {"); FOR k := 0 TO n - 1 DO src[srcN] := b[k]; INC(srcN) END; SrcAdd(" ");
      src[srcN] := 0AX; INC(srcN); SrcAdd("})"); src[srcN] := 0X; src[srcN + 1] := 0X;
      t0 := ntk; Lex(start);
      IF ~err THEN
        tp := t0; x := Expr();
        IF ~err THEN e := env; env := global; Eval(x); env := e; ok := ~err & (ctl = cNone) END
      END
    END;
    IF ~ok & ~err THEN PushU END
    RETURN ok
  END CompileFn;

  PROCEDURE Run*(srcFile, outFile: ARRAY OF CHAR): BOOLEAN;   (* TRUE: it ran to the end without an error *)
    VAR prog, s, n: INTEGER; ok: BOOLEAN;
  BEGIN
    outH := File.Create(outFile); ok := FALSE;
    IF outH >= 0 THEN
      Init;
      IF ~Load(srcFile) THEN Fail("the program file is not there")
      ELSE
        Lex(0); tp := 0;
        IF ~err THEN prog := Program() END;
        IF ~err THEN
          Hoist(prog, TRUE);
          s := prog; WHILE (s >= 0) & (ctl = cNone) & ~err DO Eval(s); s := nNext[s] END;
          IF ctl = cNone THEN Drain END;
          IF ctl = cThrow THEN
            n := 0; AddStr(tb, n, "Uncaught "); AddVal(tb, n, rk, ri, rr, (rk # kO) OR (oK[ri] # oErr), FALSE, 0); WriteOut(tb, n)
          ELSE ok := ~err
          END
        END
      END;
      IF err THEN n := 0; AddStr(tb, n, errMsg); WriteOut(tb, n) END;
      File.Close(outH); outH := -1
    END
    RETURN ok
  END Run;

  PROCEDURE Steps*(): INTEGER;
  BEGIN RETURN steps
  END Steps;

BEGIN
  rxM := RxMatch; pAssign := Assign; pStmt := Stmt; pFunc := ParseFunction; evalP := Eval; callP := CallNow; seed := 12345;
  root := -1; outH := -1; hGet := NoGet; hSet := NoSet; hMethod := NoMethod; hNative := NoNative
END ZyN7v7.
