MODULE Llx2;  (* LLX 3 (23 Dec 2026, Toor7-93): Toor7's own back end, now a library. The LLVM IR that OLLX writes -> x86-64 machine
     code. No clang, no assembler, no linker: every instruction is encoded here, byte by byte.
       Reset; then the text of a module: Source(file) or Text(buffer); then
       Object(out ...)   ONE module -> an object file (.Obj) that Modules loads into the running Oberon (Obj7 calls it), or
       Runtime(bin, sym) first, and Link(out) at the end: a whole program (LlxN, the program LLX.ELF):
         fairy = FALSE: a static-pie program for Linux / the bridge (runtime rt.bin + rt.sym, from rt8.s)
         fairy = TRUE: a Toor7 fairy at 512 GB (ET_EXEC; rtu.bin + rtu.sym, from rtu1.s); table = TRUE: with the names of everything in it
         at the end of the file, for Modules (OBERON.ELF).
     LLX 2 (15 Dec 2026): faster code - a result stays in its register for the next instruction (and is not stored when
     nobody else needs it), loads used once are done where they are used, icmp + br become cmp + jcc, constants become
     immediates, DIV / MOD by 2^k become shifts, results nobody uses are not computed; the runtime's slots (@imp:)
     tie it to the program (main, Maths1.Sin ...). About the speed of clang -O0.
     The code is simple: every IR value has its own 8-byte place in the frame; an instruction loads its operands into
     rax / rcx (or xmm0 / xmm1), computes and stores the result back.
     LLX 3: a quarter of the memory (measured on Pixipogo: the tables were 4 .. 20 times too large), and the object files.
     Written after the prototype ll2x.py, which checked the design (OLLX 13 built with it compiles itself identically).
     Pion & Claude, 15.12.2026 / 23.12.2026 *)

  IMPORT Out, File;

  CONST
    TXT = 4194304;      (* one .ll file *)
    CB = 6291456;       (* the machine code of all functions *)
    GD = 2097152;       (* the initial values of the globals *)
    NP = 1048576;       (* the names of the symbols *)
    NS = 32768; HS = 65536;   (* symbols, hash table *)
    NFX = 250000;       (* code fixups *)
    NGR = 60000;        (* data relocations *)
    NT = 20000; NF = 40000;   (* types, struct fields *)
    NV = 16384; HV = 32768; VP = 262144;   (* values of one function *)
    NL = 8192; HL = 16384;      (* labels of one function *)
    NLF = 16384;                (* label fixups of one function *)
    NLN = 32768;                (* lines of one function *)
    NPH = 8192;                 (* phi lines *)
    BASE = 0;                   (* a static-pie program (ET_DYN): it relocates itself, Toor7 loads it at 512 GB *)
    RTAT = 4096;                (* the runtime from 0x1000 *)
    (* registers *)
    RAX = 0; RCX = 1; RDX = 2; RBX = 3; RSP = 4; RBP = 5; RSI = 6; RDI = 7; R11 = 11;
    (* type kinds *)
    KI = 0; KD = 1; KP = 2; KV = 3; KA = 4; KS = 5;
    (* primitive types *)
    T1 = 0; T8 = 1; T16 = 2; T32 = 3; T64 = 4; TD = 5; TP = 6; TV = 7;
    (* symbol kinds *)
    SREF = 0; SFUN = 1; SINI = 2; SZER = 3; SRT = 4;

  VAR
    txt: ARRAY TXT OF CHAR; tlen, p: INTEGER;
    cb: ARRAY CB OF CHAR; cn: INTEGER;
    gd: ARRAY GD OF CHAR; gn: INTEGER;
    np: ARRAY NP OF CHAR; npn: INTEGER;
    sName, sLen, sKind, sAddr, sC0, sC1, sF0, sF1, sD, sSize, sAl, sR0, sR1: ARRAY NS OF INTEGER;
    sLive: ARRAY NS OF BOOLEAN; nsym: INTEGER;
    hs: ARRAY HS OF INTEGER;
    fxPos, fxSym: ARRAY NFX OF INTEGER; fxAbs: ARRAY NFX OF BOOLEAN; nfx: INTEGER;
    grOff, grSym: ARRAY NGR OF INTEGER; ngr: INTEGER;
    fOrd, gOrd: ARRAY NS OF INTEGER; nfo, ngo: INTEGER;
    (* types *)
    tK, tSize, tAl, tElem, tN, tF0, tNF: ARRAY NT OF INTEGER; nt: INTEGER;
    fT, fOff: ARRAY NF OF INTEGER; nfl: INTEGER;
    (* names *)
    nm: ARRAY 1024 OF CHAR; nml: INTEGER;
    (* the private / internal names of the current file *)
    lp: ARRAY 1048576 OF CHAR; lpn: INTEGER; lh: ARRAY 65536 OF INTEGER; lhs: ARRAY 65536 OF INTEGER; lhl: ARRAY 65536 OF INTEGER;
    fileNo: INTEGER;
    (* one function *)
    vp: ARRAY VP OF CHAR; vpn: INTEGER;
    vName, vLen, vOff: ARRAY NV OF INTEGER; vAgg: ARRAY NV OF BOOLEAN; nv: INTEGER; hv: ARRAY HV OF INTEGER;
    lName, lLen, lPos, lPhi: ARRAY NL OF INTEGER; nl: INTEGER; hl: ARRAY HL OF INTEGER;
    lfPos, lfLab: ARRAY NLF OF INTEGER; nlf: INTEGER;
    lnS: ARRAY NLN OF INTEGER; nln: INTEGER;
    phLine, phNext: ARRAY NPH OF INTEGER; nph: INTEGER;
    frame, curLab: INTEGER;
    argr: ARRAY 6 OF INTEGER;
    (* the runtime *)
    rtb: ARRAY 65536 OF CHAR; rtn, rtEnd, rtDyn, rtStart, rtStdin, rtFin: INTEGER;
    impA, impS: ARRAY 64 OF INTEGER; nimp: INTEGER;   (* the runtime's jmp slots to the program (main, Maths1.Sin...) *)
    stackTest: BOOLEAN;   (* an object file: every procedure looks at its start if the stack still has room *)
    fairy, table: BOOLEAN; hiBase: INTEGER;   (* -t: a Toor7 fairy at 512 GB (ET_EXEC, runtime rtu), else a static-pie program *)
    mods: ARRAY 128, 40 OF CHAR; nmods: INTEGER;   (* the modules read, for the table *)
    errors*: INTEGER; agg: INTEGER;
    hiv, lov: INTEGER;   (* a 64-bit constant: high and low 32 bits *)
    cacheAt: INTEGER;   (* where the instruction's code starts: the cache holds only if nothing was emitted since *)
    gepc: PROCEDURE (r: INTEGER);   (* GepC, called from Val before it is declared *)
    mst: ARRAY NS OF INTEGER;   (* the work list of Mark *)
    fl0: INTEGER;
    (* LLX 2: faster code *)
    uses: ARRAY NV OF INTEGER;          (* how many times each value is used *)
    useLn, defLn, fKind, fA, fSize: ARRAY NV OF INTEGER;
    noSt: ARRAY NV OF BOOLEAN;
    dead: ARRAY NLN OF BOOLEAN;   (* a line whose result nobody uses (and has no effect): no code *)   (* used once, right away, as the first operand: it is never stored *)   (* folded loads: 1 = from a frame place fA, 2 = from global fA *)
    cacheV, cacheR, cv, cr: INTEGER;    (* the last result is still in register cacheR (valid for the first operand only) *)
    firstVal: BOOLEAN;
    fuseV, fuseCC, curLn: INTEGER;      (* icmp fused with the br after it: the condition is left in the flags *)

  (* ---------------------------------------------------------------- small helpers *)

  PROCEDURE Err(s: ARRAY OF CHAR);
    VAR i, e: INTEGER;
  BEGIN
    INC(errors); Out.String("llx: "); Out.String(s); Out.String("  [");
    i := p; WHILE (i > 0) & (txt[i - 1] # 0AX) DO DEC(i) END;
    e := i; WHILE (e < tlen) & (txt[e] # 0AX) & (e - i < 100) DO Out.Char(txt[e]); INC(e) END;
    Out.String("]"); Out.Ln
  END Err;

  PROCEDURE Al(x, a: INTEGER): INTEGER;
  BEGIN RETURN (x + a - 1) DIV a * a
  END Al;

  PROCEDURE Sp;
  BEGIN WHILE (p < tlen) & (txt[p] = " ") DO INC(p) END
  END Sp;

  PROCEDURE Look(s: ARRAY OF CHAR): BOOLEAN;
    VAR i: INTEGER; ok: BOOLEAN;
  BEGIN
    i := 0; ok := TRUE;
    WHILE ok & (i < LEN(s)) & (s[i] # 0X) DO
      IF (p + i >= tlen) OR (txt[p + i] # s[i]) THEN ok := FALSE END; INC(i)
    END
    RETURN ok
  END Look;

  PROCEDURE Eat(s: ARRAY OF CHAR): BOOLEAN;
    VAR ok: BOOLEAN; i: INTEGER;
  BEGIN
    Sp; ok := Look(s);
    IF ok THEN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO INC(i) END; p := p + i END
    RETURN ok
  END Eat;

  PROCEDURE Need(s: ARRAY OF CHAR);
  BEGIN IF ~Eat(s) THEN Err("expected something else here") END
  END Need;

  PROCEDURE IdCh(c: CHAR): BOOLEAN;
  BEGIN RETURN (c >= "a") & (c <= "z") OR (c >= "A") & (c <= "Z") OR (c >= "0") & (c <= "9") OR (c = "_") OR (c = ".") OR (c = "$") OR (c = "-")
  END IdCh;

  PROCEDURE NextLine;
  BEGIN WHILE (p < tlen) & (txt[p] # 0AX) DO INC(p) END; IF p < tlen THEN INC(p) END
  END NextLine;

  (* a name after @ or %, quoted or not, into nm *)
  PROCEDURE ReadName;
  BEGIN
    nml := 0;
    IF (p < tlen) & (txt[p] = 22X) THEN
      INC(p); WHILE (p < tlen) & (txt[p] # 22X) DO nm[nml] := txt[p]; INC(nml); INC(p) END; INC(p)
    ELSE WHILE (p < tlen) & IdCh(txt[p]) DO nm[nml] := txt[p]; INC(nml); INC(p) END
    END;
    nm[nml] := 0X
  END ReadName;

  (* ---------------------------------------------------------------- 64-bit constants *)

  PROCEDURE Mul10Add(d: INTEGER);   (* (hiv, lov) := (hiv, lov) * 10 + d, unsigned, with 16-bit limbs *)
    VAR a, b, c, e, t: INTEGER;
  BEGIN
    a := lov MOD 65536; b := lov DIV 65536 MOD 65536; c := hiv MOD 65536; e := hiv DIV 65536 MOD 65536;
    t := a * 10 + d; a := t MOD 65536; t := t DIV 65536;
    t := b * 10 + t; b := t MOD 65536; t := t DIV 65536;
    t := c * 10 + t; c := t MOD 65536; t := t DIV 65536;
    t := e * 10 + t; e := t MOD 65536;
    lov := b * 65536 + a; hiv := e * 65536 + c
  END Mul10Add;

  PROCEDURE Neg64;
  BEGIN
    lov := -lov - 1; hiv := -hiv - 1;   (* NOT *)
    IF lov = -1 THEN lov := 0; INC(hiv) ELSE INC(lov) END
  END Neg64;

  (* a number at p (decimal, -decimal, 0x... 16 hex digits) -> hiv, lov *)
  PROCEDURE Num;
    VAR neg: BOOLEAN; d, k: INTEGER;
  BEGIN
    hiv := 0; lov := 0; neg := FALSE;
    IF txt[p] = "-" THEN neg := TRUE; INC(p) END;
    IF (txt[p] = "0") & (txt[p + 1] = "x") THEN
      p := p + 2; k := 0;
      WHILE IdCh(txt[p]) DO
        IF txt[p] <= "9" THEN d := ORD(txt[p]) - 48 ELSIF txt[p] >= "a" THEN d := ORD(txt[p]) - 87 ELSE d := ORD(txt[p]) - 55 END;
        hiv := hiv * 16 + lov DIV 268435456 MOD 16; lov := lov * 16 + d; INC(p); INC(k)
      END
    ELSE
      WHILE (txt[p] >= "0") & (txt[p] <= "9") DO Mul10Add(ORD(txt[p]) - 48); INC(p) END
    END;
    IF neg THEN Neg64 END
  END Num;

  (* ---------------------------------------------------------------- symbols *)

  PROCEDURE HashNm(): INTEGER;
    VAR h, i: INTEGER;
  BEGIN h := 0; FOR i := 0 TO nml - 1 DO h := (h * 31 + ORD(nm[i])) MOD 1048573 END
    RETURN h
  END HashNm;

  PROCEDURE SameS(s: INTEGER): BOOLEAN;
    VAR i: INTEGER; ok: BOOLEAN;
  BEGIN ok := sLen[s] = nml; i := 0;
    WHILE ok & (i < nml) DO IF np[sName[s] + i] # nm[i] THEN ok := FALSE END; INC(i) END
    RETURN ok
  END SameS;

  PROCEDURE Sym(): INTEGER;   (* the symbol named nm (created if new) *)
    VAR h, s, i: INTEGER;
  BEGIN
    h := HashNm() MOD HS;
    WHILE (hs[h] # 0) & ~SameS(hs[h] - 1) DO h := (h + 1) MOD HS END;
    IF hs[h] # 0 THEN s := hs[h] - 1
    ELSE
      s := nsym; INC(nsym); hs[h] := s + 1;
      sName[s] := npn; sLen[s] := nml; FOR i := 0 TO nml - 1 DO np[npn] := nm[i]; INC(npn) END;
      sKind[s] := SREF; sAddr[s] := 0; sLive[s] := FALSE
    END
    RETURN s
  END Sym;

  PROCEDURE SetNm(s: ARRAY OF CHAR);
  BEGIN nml := 0; WHILE (nml < LEN(s)) & (s[nml] # 0X) DO nm[nml] := s[nml]; INC(nml) END; nm[nml] := 0X
  END SetNm;

  (* the private names of this file *)
  PROCEDURE LocalHash(): INTEGER;
  BEGIN RETURN HashNm() MOD 65536
  END LocalHash;

  PROCEDURE IsLocal(): BOOLEAN;
    VAR h, i: INTEGER; found, same: BOOLEAN;
  BEGIN
    h := LocalHash(); found := FALSE;
    WHILE ~found & (lh[h] # 0) DO
      same := lhl[h] = nml; i := 0;
      WHILE same & (i < nml) DO IF lp[lhs[h] + i] # nm[i] THEN same := FALSE END; INC(i) END;
      IF same THEN found := TRUE ELSE h := (h + 1) MOD 65536 END
    END
    RETURN found
  END IsLocal;

  PROCEDURE AddLocal;
    VAR h, i: INTEGER;
  BEGIN
    IF ~IsLocal() THEN
      h := LocalHash(); WHILE lh[h] # 0 DO h := (h + 1) MOD 65536 END;
      lh[h] := 1; lhs[h] := lpn; lhl[h] := nml; FOR i := 0 TO nml - 1 DO lp[lpn] := nm[i]; INC(lpn) END
    END
  END AddLocal;

  (* @name at p -> its symbol; a private name gets the file number in front: m3#.s1 *)
  PROCEDURE GSym(): INTEGER;
    VAR i, k: INTEGER; d: ARRAY 12 OF CHAR;
  BEGIN
    INC(p); ReadName;
    IF IsLocal() THEN
      FOR i := nml TO 0 BY -1 DO nm[i + 12] := nm[i] END;
      k := 0; i := fileNo; REPEAT d[k] := CHR(48 + i MOD 10); i := i DIV 10; INC(k) UNTIL i = 0;
      nm[0] := "m"; i := 1; WHILE k > 0 DO DEC(k); nm[i] := d[k]; INC(i) END; nm[i] := "#"; INC(i);
      k := 12; WHILE nm[k] # 0X DO nm[i] := nm[k]; INC(i); INC(k) END; nm[i] := 0X; nml := i
    END
    RETURN Sym()
  END GSym;

  (* ---------------------------------------------------------------- types *)

  PROCEDURE NewT(k, size, al: INTEGER): INTEGER;
  BEGIN tK[nt] := k; tSize[nt] := size; tAl[nt] := al; tElem[nt] := 0; tN[nt] := 0; tF0[nt] := 0; tNF[nt] := 0; INC(nt)
    RETURN nt - 1
  END NewT;

  PROCEDURE TypeP(): INTEGER;
    VAR t, e, n, off, a, k: INTEGER; ft, fo: ARRAY 256 OF INTEGER;
  BEGIN
    Sp; t := TV;
    IF txt[p] = "[" THEN
      INC(p); Num; n := lov; Need("x"); e := TypeP(); Need("]");
      t := NewT(KA, n * tSize[e], tAl[e]); tElem[t] := e; tN[t] := n
    ELSIF txt[p] = "{" THEN
      INC(p); t := NewT(KS, 0, 1); off := 0; a := 1; k := 0;
      WHILE ~Eat("}") DO   (* the fields first in ft / fo: a nested struct puts its own fields in between *)
        e := TypeP(); IF tAl[e] > a THEN a := tAl[e] END;
        off := Al(off, tAl[e]); ft[k] := e; fo[k] := off; INC(k); off := off + tSize[e];
        IF Eat(",") THEN END
      END;
      tF0[t] := nfl; FOR e := 0 TO k - 1 DO fT[nfl] := ft[e]; fOff[nfl] := fo[e]; INC(nfl) END;
      tNF[t] := k; tAl[t] := a; tSize[t] := Al(off, a)
    ELSIF Look("i1") & ~IdCh(txt[p + 2]) THEN t := T1; p := p + 2
    ELSIF Look("i8") THEN t := T8; p := p + 2
    ELSIF Look("i16") THEN t := T16; p := p + 3
    ELSIF Look("i32") THEN t := T32; p := p + 3
    ELSIF Look("i64") THEN t := T64; p := p + 3
    ELSIF Look("double") THEN t := TD; p := p + 6
    ELSIF Look("ptr") THEN t := TP; p := p + 3
    ELSIF Look("void") THEN t := TV; p := p + 4
    ELSE Err("unknown type")
    END
    RETURN t
  END TypeP;

  (* ---------------------------------------------------------------- machine code *)

  PROCEDURE B(x: INTEGER);
  BEGIN cb[cn] := CHR(x MOD 256); INC(cn)
  END B;

  PROCEDURE B2(x, y: INTEGER); BEGIN B(x); B(y) END B2;
  PROCEDURE B3(x, y, z: INTEGER); BEGIN B(x); B(y); B(z) END B3;

  PROCEDURE D32(x: INTEGER);
  BEGIN B(x); B(x DIV 256); B(x DIV 65536); B(x DIV 16777216)
  END D32;

  PROCEDURE Put32(at, x: INTEGER);
  BEGIN cb[at] := CHR(x MOD 256); cb[at + 1] := CHR(x DIV 256 MOD 256); cb[at + 2] := CHR(x DIV 65536 MOD 256); cb[at + 3] := CHR(x DIV 16777216 MOD 256)
  END Put32;

  PROCEDURE Rex(w, r, b: INTEGER; force: BOOLEAN);
    VAR v: INTEGER;
  BEGIN
    v := 64; IF w # 0 THEN v := v + 8 END; IF r >= 8 THEN v := v + 4 END; IF b >= 8 THEN v := v + 1 END;
    IF (v # 64) OR force THEN B(v) END
  END Rex;

  PROCEDURE Mem(r, base, disp: INTEGER);   (* modrm for [base + disp32] *)
  BEGIN
    IF base MOD 8 = 4 THEN B(128 + r MOD 8 * 8 + 4); B(36) ELSE B(128 + r MOD 8 * 8 + base MOD 8) END; D32(disp)
  END Mem;

  PROCEDURE RR(r, m: INTEGER);
  BEGIN B(192 + r MOD 8 * 8 + m MOD 8)
  END RR;

  PROCEDURE LdOp(r, base, size: INTEGER; signed: BOOLEAN);   (* the load opcode for the width; the address follows *)
  BEGIN
    IF size = 8 THEN Rex(1, r, base, FALSE); B(8BH)
    ELSIF size = 4 THEN IF signed THEN Rex(1, r, base, FALSE); B(63H) ELSE Rex(0, r, base, FALSE); B(8BH) END
    ELSIF size = 2 THEN Rex(1, r, base, FALSE); B(0FH); IF signed THEN B(0BFH) ELSE B(0B7H) END
    ELSE Rex(1, r, base, FALSE); B(0FH); IF signed THEN B(0BEH) ELSE B(0B6H) END
    END
  END LdOp;

  PROCEDURE StOp(r, base, size: INTEGER);
  BEGIN
    IF size = 8 THEN Rex(1, r, base, FALSE); B(89H)
    ELSIF size = 4 THEN Rex(0, r, base, FALSE); B(89H)
    ELSIF size = 2 THEN B(66H); Rex(0, r, base, FALSE); B(89H)
    ELSE Rex(0, r, base, TRUE); B(88H)
    END
  END StOp;

  PROCEDURE Ld(r, base, disp, size: INTEGER; signed: BOOLEAN);
  BEGIN LdOp(r, base, size, signed); Mem(r, base, disp)
  END Ld;

  PROCEDURE St(r, base, disp, size: INTEGER);
  BEGIN StOp(r, base, size); Mem(r, base, disp)
  END St;

  PROCEDURE Lea(r, base, disp: INTEGER);
  BEGIN Rex(1, r, base, FALSE); B(8DH); Mem(r, base, disp)
  END Lea;

  PROCEDURE MovImm(r, hi, lo: INTEGER);   (* r := the 64-bit (hi, lo) *)
  BEGIN
    IF (hi = 0) & (lo >= 0) THEN Rex(0, 0, r, FALSE); B(0B8H + r MOD 8); D32(lo)
    ELSE Rex(1, 0, r, FALSE); B(0B8H + r MOD 8); D32(lo); D32(hi)
    END
  END MovImm;

  PROCEDURE MovI(r, v: INTEGER);   (* a small 32-bit value, sign-extended *)
  BEGIN IF v < 0 THEN MovImm(r, -1, v) ELSE MovImm(r, 0, v) END
  END MovI;

  PROCEDURE MovRR(d, s: INTEGER);
  BEGIN Rex(1, s, d, FALSE); B(89H); RR(s, d)
  END MovRR;

  PROCEDURE Alu(op, d, s, w: INTEGER);   (* add 01 or 09 and 21 sub 29 xor 31 cmp 39 *)
  BEGIN Rex(w, s, d, FALSE); B(op); RR(s, d)
  END Alu;

  PROCEDURE Sx(r, size: INTEGER);
  BEGIN
    IF size = 4 THEN Rex(1, r, r, FALSE); B(63H); RR(r, r)
    ELSIF size = 2 THEN Rex(1, r, r, FALSE); B2(0FH, 0BFH); RR(r, r)
    ELSIF size = 1 THEN Rex(1, r, r, FALSE); B2(0FH, 0BEH); RR(r, r)
    END
  END Sx;

  PROCEDURE Zx(r, size: INTEGER);
  BEGIN
    IF size = 4 THEN Rex(0, r, r, FALSE); B(89H); RR(r, r)
    ELSIF size = 2 THEN Rex(1, r, r, FALSE); B2(0FH, 0B7H); RR(r, r)
    ELSIF size = 1 THEN Rex(1, r, r, FALSE); B2(0FH, 0B6H); RR(r, r)
    END
  END Zx;

  PROCEDURE SseMem(pre, op, x, base, disp: INTEGER);
  BEGIN B(pre); Rex(0, x, base, FALSE); B2(0FH, op); Mem(x, base, disp)
  END SseMem;

  PROCEDURE SseRR(pre, op, x, y, w: INTEGER);
  BEGIN B(pre); Rex(w, x, y, FALSE); B2(0FH, op); RR(x, y)
  END SseRR;

  PROCEDURE AddImm(r, v: INTEGER);   (* add r, imm32 (r = rax) *)
  BEGIN IF v # 0 THEN B2(48H, 05H); D32(v) END
  END AddImm;

  PROCEDURE Fix(s: INTEGER; abs: BOOLEAN);   (* the next 4 bytes: rel32 to symbol s *)
  BEGIN fxPos[nfx] := cn; fxSym[nfx] := s; fxAbs[nfx] := abs; INC(nfx)
  END Fix;

  PROCEDURE MemR(r, s: INTEGER);   (* modrm for [rip + s] *)
  BEGIN B(r MOD 8 * 8 + 5); Fix(s, FALSE); D32(0)
  END MemR;

  (* ---------------------------------------------------------------- values and labels of a function *)

  PROCEDURE HashBuf(VAR b: ARRAY OF CHAR; s, n: INTEGER): INTEGER;
    VAR h, i: INTEGER;
  BEGIN h := 0; FOR i := 0 TO n - 1 DO h := (h * 31 + ORD(b[s + i])) MOD 1048573 END
    RETURN h
  END HashBuf;

  PROCEDURE SameBuf(VAR b: ARRAY OF CHAR; s, n: INTEGER): BOOLEAN;
    VAR i: INTEGER; ok: BOOLEAN;
  BEGIN ok := n = nml; i := 0; WHILE ok & (i < n) DO IF b[s + i] # nm[i] THEN ok := FALSE END; INC(i) END
    RETURN ok
  END SameBuf;

  PROCEDURE Val0(create: BOOLEAN): INTEGER;   (* the value named nm; -1 if missing *)
    VAR h, v, i: INTEGER;
  BEGIN
    h := HashNm() MOD HV; v := -1;
    WHILE (hv[h] # 0) & ~SameBuf(vp, vName[hv[h] - 1], vLen[hv[h] - 1]) DO h := (h + 1) MOD HV END;
    IF hv[h] # 0 THEN v := hv[h] - 1
    ELSIF create THEN
      v := nv; INC(nv); hv[h] := v + 1; vName[v] := vpn; vLen[v] := nml;
      FOR i := 0 TO nml - 1 DO vp[vpn] := nm[i]; INC(vpn) END; vAgg[v] := FALSE; vOff[v] := 0
    END
    RETURN v
  END Val0;

  PROCEDURE Lab(): INTEGER;   (* the label named nm *)
    VAR h, l, i: INTEGER;
  BEGIN
    h := HashNm() MOD HL;
    WHILE (hl[h] # 0) & ~SameBuf(vp, lName[hl[h] - 1], lLen[hl[h] - 1]) DO h := (h + 1) MOD HL END;
    IF hl[h] # 0 THEN l := hl[h] - 1
    ELSE
      l := nl; INC(nl); hl[h] := l + 1; lName[l] := vpn; lLen[l] := nml;
      FOR i := 0 TO nml - 1 DO vp[vpn] := nm[i]; INC(vpn) END; lPos[l] := -1; lPhi[l] := -1
    END
    RETURN l
  END Lab;

  (* ---------------------------------------------------------------- operands *)

  (* the operand at p into integer register r; ty = its type (for the width), signed = sign-extend it *)
  PROCEDURE Val(r, ty: INTEGER; signed: BOOLEAN);
    VAR v, s, size: INTEGER;
  BEGIN
    firstVal := firstVal & (cn = cacheAt);
    Sp; size := 8; IF (ty >= 0) & (tK[ty] = KI) THEN size := tSize[ty] END;
    IF txt[p] = "%" THEN
      INC(p); ReadName; v := Val0(FALSE);
      IF v < 0 THEN Err("unknown value")
      ELSIF vAgg[v] THEN Lea(r, RBP, vOff[v])
      ELSIF fKind[v] = 1 THEN Ld(r, RBP, fA[v], fSize[v], signed)                (* a folded load, done here *)
      ELSIF fKind[v] = 2 THEN LdOp(r, 0, fSize[v], signed); MemR(r, fA[v])
      ELSIF firstVal & (v = cv) THEN IF r # cr THEN MovRR(r, cr) END; IF signed THEN Sx(r, size) END   (* still in a register *)
      ELSIF noSt[v] THEN Err("internal: a value that was not stored")
      ELSE Ld(r, RBP, vOff[v], size, signed)
      END
    ELSIF txt[p] = "@" THEN
      s := GSym(); Rex(1, r, 0, FALSE); B(8DH); B(r MOD 8 * 8 + 5); Fix(s, FALSE); D32(0)   (* lea r, [rip + s] *)
    ELSIF Eat("true") THEN MovImm(r, 0, 1)
    ELSIF Eat("false") OR Eat("null") OR Eat("zeroinitializer") OR Eat("undef") THEN MovImm(r, 0, 0)
    ELSIF Look("getelementptr") THEN gepc(r)
    ELSE Num; MovImm(r, hiv, lov)
    END;
    firstVal := FALSE
  END Val;

  PROCEDURE XVal(x: INTEGER);   (* a double operand at p into xmm x *)
    VAR v: INTEGER;
  BEGIN
    Sp; firstVal := FALSE;
    IF txt[p] = "%" THEN INC(p); ReadName; v := Val0(FALSE);
      IF v < 0 THEN Err("unknown value")
      ELSIF fKind[v] = 1 THEN SseMem(0F2H, 10H, x, RBP, fA[v])
      ELSIF fKind[v] = 2 THEN B(0F2H); Rex(0, x, 0, FALSE); B2(0FH, 10H); MemR(x, fA[v])
      ELSE SseMem(0F2H, 10H, x, RBP, vOff[v])
      END
    ELSE
      IF Eat("zeroinitializer") OR Eat("undef") THEN hiv := 0; lov := 0 ELSE Num END;
      MovImm(R11, hiv, lov); SseRR(66H, 6EH, x, R11, 1)
    END
  END XVal;

  PROCEDURE SetV(v, r: INTEGER);
  BEGIN IF ~noSt[v] THEN St(r, RBP, vOff[v], 8) END; cacheV := v; cacheR := r
  END SetV;

  PROCEDURE SetX(v, x: INTEGER);
  BEGIN SseMem(0F2H, 11H, x, RBP, vOff[v])
  END SetX;

  (* getelementptr T, ptr base, idx... at p (after the word): the address into rax *)
  PROCEDURE Gep;
    VAR ty, t, it, esz, k: INTEGER; first: BOOLEAN;
  BEGIN
    IF Eat("inbounds") THEN END;
    ty := TypeP(); Need(","); t := TypeP(); Val(RAX, TP, FALSE);
    t := ty; first := TRUE;
    WHILE Eat(",") DO
      it := TypeP(); Sp;
      IF first THEN esz := tSize[t]; first := FALSE
      ELSIF tK[t] = KA THEN esz := tSize[tElem[t]]; t := tElem[t]
      ELSIF tK[t] = KS THEN esz := -1
      ELSE Err("getelementptr into a simple type"); esz := 0
      END;
      IF esz = -1 THEN   (* a struct field: a constant index *)
        Num; k := tF0[t] + lov; AddImm(RAX, fOff[k]); t := fT[k]
      ELSIF (txt[p] = "-") OR (txt[p] >= "0") & (txt[p] <= "9") THEN
        Num; AddImm(RAX, lov * esz)
      ELSE
        Val(RCX, it, TRUE); IF tSize[it] < 8 THEN Sx(RCX, tSize[it]) END;
        B3(48H, 69H, 0C9H); D32(esz); Alu(01H, RAX, RCX, 1)
      END
    END
  END Gep;

  PROCEDURE GepC(r: INTEGER);   (* getelementptr inbounds (T, ptr @g, i32 0, i32 k) as an operand: into r *)
  BEGIN
    IF Eat("getelementptr") THEN END; IF Eat("inbounds") THEN END; Need("(");
    IF r # RAX THEN B(50H) END;        (* push rax *)
    Gep; Need(")");
    IF r # RAX THEN MovRR(r, RAX); B(58H) END
  END GepC;

  (* ---------------------------------------------------------------- phi: the values that flow along an edge *)

  PROCEDURE PhiCopy(from, to: INTEGER);
    VAR k, save, ty, v, n, l, vpos, e: INTEGER; dst: ARRAY 64 OF INTEGER; done: BOOLEAN;
  BEGIN
    save := p; n := 0; k := lPhi[to];
    WHILE k >= 0 DO
      p := phLine[k]; Sp; INC(p); ReadName; v := Val0(FALSE); dst[n] := v; INC(n);
      Need("="); Need("phi"); ty := TypeP(); done := FALSE;
      WHILE ~done & Eat("[") DO
        Sp; vpos := p; WHILE txt[p] # "," DO INC(p) END;
        Need(","); Sp; INC(p); ReadName; l := Lab(); Need("]");
        IF l = from THEN
          e := p; p := vpos;
          IF tK[ty] = KD THEN XVal(0); SseRR(66H, 7EH, 0, RAX, 1) ELSE Val(RAX, ty, FALSE) END;
          B(50H); done := TRUE; p := e
        END;
        IF Eat(",") THEN END
      END;
      IF ~done THEN B(50H) END;
      k := phNext[k]
    END;
    WHILE n > 0 DO DEC(n); B(58H); SetV(dst[n], RAX) END;
    p := save
  END PhiCopy;

  (* ---------------------------------------------------------------- one instruction *)

  PROCEDURE Pred(): INTEGER;   (* the icmp predicate at p -> setcc opcode *)
    VAR c: INTEGER;
  BEGIN
    c := 94H;
    IF Eat("eq") THEN c := 94H ELSIF Eat("ne") THEN c := 95H ELSIF Eat("slt") THEN c := 9CH ELSIF Eat("sge") THEN c := 9DH
    ELSIF Eat("sle") THEN c := 9EH ELSIF Eat("sgt") THEN c := 9FH ELSIF Eat("ult") THEN c := 92H ELSIF Eat("uge") THEN c := 93H
    ELSIF Eat("ule") THEN c := 96H ELSIF Eat("ugt") THEN c := 97H ELSE Err("icmp predicate")
    END
    RETURN c
  END Pred;

  PROCEDURE IsLit(): BOOLEAN;   (* a number literal at p (after spaces) *)
  BEGIN Sp RETURN (txt[p] = "-") OR (txt[p] >= "0") & (txt[p] <= "9")
  END IsLit;

  PROCEDURE Fits(): BOOLEAN;   (* the 64-bit (hiv, lov) is a sign-extended 32-bit value *)
  BEGIN RETURN (hiv = 0) & (lov >= 0) OR (hiv = -1) & (lov < 0)
  END Fits;

  PROCEDURE AluImm(ext, w, imm: INTEGER);   (* op rax, imm32: add 0 or 1 and 4 sub 5 xor 6 cmp 7 *)
  BEGIN Rex(w, 0, RAX, FALSE); B(81H); B(0C0H + ext * 8); D32(imm)
  END AluImm;

  PROCEDURE Log2(x: INTEGER): INTEGER;   (* k when x = 2^k (k >= 1), else -1 *)
    VAR k, y: INTEGER;
  BEGIN k := -1; IF x > 1 THEN y := x; k := 0; WHILE y MOD 2 = 0 DO y := y DIV 2; INC(k) END; IF y # 1 THEN k := -1 END END
    RETURN k
  END Log2;

  PROCEDURE Arith(op, dst: INTEGER);   (* 1 add 2 sub 3 mul 4 and 5 or 6 xor 7 shl 8 lshr 9 ashr 10 sdiv 11 srem 12 udiv 13 urem *)
    VAR ty, w, k, bits: INTEGER; sgn, lit: BOOLEAN;
  BEGIN
    WHILE Eat("nsw") OR Eat("nuw") OR Eat("exact") DO END;
    ty := TypeP(); sgn := (op = 9) OR (op = 10) OR (op = 11);
    Val(RAX, ty, sgn); Need(",");
    w := 0; IF tSize[ty] = 8 THEN w := 1 END;
    lit := IsLit();
    IF lit THEN Num; lit := Fits() OR (w = 0) END;
    IF lit & (op <= 7) & (op # 3) OR lit & (op = 3) THEN   (* with an immediate *)
      IF op = 1 THEN AluImm(0, w, lov) ELSIF op = 2 THEN AluImm(5, w, lov) ELSIF op = 4 THEN AluImm(4, w, lov)
      ELSIF op = 5 THEN AluImm(1, w, lov) ELSIF op = 6 THEN AluImm(6, w, lov)
      ELSIF op = 3 THEN Rex(w, RAX, RAX, FALSE); B2(69H, 0C0H); D32(lov)
      ELSE IF tSize[ty] >= 4 THEN Rex(w, 0, RAX, FALSE) ELSE Rex(1, 0, RAX, FALSE) END; B3(0C1H, 0E0H, lov MOD 64)
      END;
      SetV(dst, RAX)
    ELSIF lit & (op <= 9) THEN   (* lshr / ashr by a constant *)
      IF op = 8 THEN Zx(RAX, tSize[ty]) ELSE Sx(RAX, tSize[ty]) END;
      IF tSize[ty] >= 4 THEN Rex(w, 0, RAX, FALSE) ELSE Rex(1, 0, RAX, FALSE) END;
      IF op = 8 THEN B3(0C1H, 0E8H, lov MOD 64) ELSE B3(0C1H, 0F8H, lov MOD 64) END;
      SetV(dst, RAX)
    ELSIF lit & (op >= 10) & (tSize[ty] >= 4) & (Log2(lov) > 0) & ((w = 0) OR (hiv = 0)) THEN   (* by 2^k: shifts *)
      k := Log2(lov); bits := 32 + 32 * w;
      IF sgn THEN
        (* rcx := (x < 0) ? 2^k - 1 : 0; then x + rcx rounds toward zero, like idiv *)
        MovRR(RDX, RAX); IF w = 0 THEN Zx(RDX, 4) END;              (* rdx: x, for the remainder *)
        Rex(w, RAX, RCX, FALSE); B(89H); RR(RAX, RCX);           (* mov rcx, rax *)
        Rex(w, 0, RCX, FALSE); B3(0C1H, 0F9H, bits - 1);        (* sar rcx, bits-1 *)
        Rex(w, 0, RCX, FALSE); B3(0C1H, 0E9H, bits - k);        (* shr rcx, bits-k *)
        Alu(01H, RAX, RCX, w);                                    (* add rax, rcx *)
        IF op = 10 THEN Rex(w, 0, RAX, FALSE); B3(0C1H, 0F8H, k)   (* sar rax, k: the quotient *)
        ELSE AluImm(4, w, -lov); Alu(29H, RDX, RAX, w)           (* rdx := x - ((x + rcx) AND -2^k): the remainder *)
        END
      ELSE
        IF op = 12 THEN Rex(w, 0, RAX, FALSE); B3(0C1H, 0E8H, k) ELSE AluImm(4, w, lov - 1) END
      END;
      IF sgn & (op = 11) THEN SetV(dst, RDX) ELSE SetV(dst, RAX) END
    ELSE
      IF lit THEN MovImm(RCX, hiv, lov) ELSE Val(RCX, ty, sgn) END;
      IF op >= 10 THEN
        IF (tSize[ty] < 4) & sgn THEN Sx(RAX, tSize[ty]); Sx(RCX, tSize[ty]) END;
        IF sgn THEN IF w = 1 THEN B2(48H, 99H) ELSE B(99H) END ELSE Alu(31H, RDX, RDX, 0) END;
        Rex(w, 0, RCX, FALSE); IF sgn THEN B2(0F7H, 0F9H) ELSE B2(0F7H, 0F1H) END;
        IF (op = 10) OR (op = 12) THEN SetV(dst, RAX) ELSE SetV(dst, RDX) END
      ELSIF op = 3 THEN Rex(w, RAX, RCX, FALSE); B2(0FH, 0AFH); RR(RAX, RCX); SetV(dst, RAX)
      ELSIF op >= 7 THEN
        IF op = 8 THEN Zx(RAX, tSize[ty]) ELSIF op = 9 THEN Sx(RAX, tSize[ty]) END;
        IF tSize[ty] >= 4 THEN Rex(w, 0, RAX, FALSE) ELSE Rex(1, 0, RAX, FALSE) END;
        IF op = 7 THEN B2(0D3H, 0E0H) ELSIF op = 8 THEN B2(0D3H, 0E8H) ELSE B2(0D3H, 0F8H) END;
        SetV(dst, RAX)
      ELSE
        IF op = 1 THEN Alu(01H, RAX, RCX, w) ELSIF op = 2 THEN Alu(29H, RAX, RCX, w) ELSIF op = 4 THEN Alu(21H, RAX, RCX, w)
        ELSIF op = 5 THEN Alu(09H, RAX, RCX, w) ELSE Alu(31H, RAX, RCX, w) END;
        SetV(dst, RAX)
      END
    END
  END Arith;

  PROCEDURE FArith(op, dst: INTEGER);
    VAR ty: INTEGER;
  BEGIN ty := TypeP(); XVal(0); Need(","); XVal(1); SseRR(0F2H, op, 0, 1, 0); SetX(dst, 0)
  END FArith;

  PROCEDURE NextIsBr(v: INTEGER): BOOLEAN;   (* the next line is "br i1 %v, ..." *)
    VAR save, w: INTEGER; ok: BOOLEAN;
  BEGIN
    ok := FALSE; save := p;
    IF curLn + 1 < nln THEN
      p := lnS[curLn + 1];
      IF Eat("br") & Eat("i1") THEN Sp; IF txt[p] = "%" THEN INC(p); ReadName; w := Val0(FALSE); ok := w = v END END
    END;
    p := save
    RETURN ok
  END NextIsBr;

  PROCEDURE Icmp(dst: INTEGER);
    VAR c, ty, save, sz, k: INTEGER; sgn, lit: BOOLEAN;
  BEGIN
    c := Pred(); sgn := (c = 9CH) OR (c = 9DH) OR (c = 9EH) OR (c = 9FH);
    ty := TypeP(); Val(RAX, ty, sgn); Need(",");
    lit := (tK[ty] = KI) & (ty # T1) & IsLit();
    IF lit THEN   (* the constant, extended like the value: it must fit in a sign-extended imm32 *)
      save := p; Num; sz := tSize[ty];
      IF sz < 8 THEN
        IF sz = 4 THEN hiv := 0; IF sgn & (lov < 0) THEN hiv := -1 END
        ELSE k := ASR(lov, 0) MOD LSL(1, 8 * sz); IF sgn & (k >= LSL(1, 8 * sz - 1)) THEN k := k - LSL(1, 8 * sz) END;
          lov := k; hiv := 0; IF lov < 0 THEN hiv := -1 END
        END
      END;
      lit := Fits(); IF ~lit THEN p := save END
    END;
    IF ~lit THEN Val(RCX, ty, sgn) END;
    IF (tK[ty] = KI) & (tSize[ty] < 8) THEN
      IF sgn THEN Sx(RAX, tSize[ty]); IF ~lit THEN Sx(RCX, tSize[ty]) END
      ELSE Zx(RAX, tSize[ty]); IF ~lit THEN Zx(RCX, tSize[ty]) END
      END
    END;
    IF ty = T1 THEN B3(83H, 0E0H, 1); B3(83H, 0E1H, 1) END;
    IF lit THEN AluImm(7, 1, lov) ELSE Alu(39H, RAX, RCX, 1) END;
    IF (uses[dst] = 1) & NextIsBr(dst) THEN fuseV := dst; fuseCC := c   (* the br after it jumps on the flags *)
    ELSE B3(0FH, c, 0C0H); B3(0FH, 0B6H, 0C0H); SetV(dst, RAX)
    END
  END Icmp;

  PROCEDURE Fcmp(dst: INTEGER);
    VAR ty, k: INTEGER;
  BEGIN
    k := 0;
    IF Eat("oeq") THEN k := 1 ELSIF Eat("une") THEN k := 2 ELSIF Eat("ogt") THEN k := 3 ELSIF Eat("oge") THEN k := 4
    ELSIF Eat("olt") THEN k := 5 ELSIF Eat("ole") THEN k := 6 ELSE Err("fcmp predicate") END;
    ty := TypeP(); XVal(0); Need(","); XVal(1);
    IF k >= 5 THEN SseRR(66H, 2EH, 1, 0, 0); k := k - 2 ELSE SseRR(66H, 2EH, 0, 1, 0) END;
    IF k = 3 THEN B3(0FH, 97H, 0C0H) ELSIF k = 4 THEN B3(0FH, 93H, 0C0H)
    ELSIF k = 1 THEN B3(0FH, 94H, 0C0H); B3(0FH, 9BH, 0C1H); B2(20H, 0C8H)
    ELSE B3(0FH, 95H, 0C0H); B3(0FH, 9AH, 0C1H); B2(08H, 0C8H)
    END;
    B3(0FH, 0B6H, 0C0H); SetV(dst, RAX)
  END Fcmp;

  PROCEDURE Conv(op, dst: INTEGER);   (* 1 zext 2 sext 3 trunc 4 ptrtoint/inttoptr/bitcast *)
    VAR ty, t2: INTEGER;
  BEGIN
    ty := TypeP(); Val(RAX, ty, op = 2); Need("to"); t2 := TypeP();
    IF op = 1 THEN Zx(RAX, tSize[ty]); IF ty = T1 THEN B3(83H, 0E0H, 1) END
    ELSIF op = 2 THEN IF ty = T1 THEN B3(83H, 0E0H, 1); B3(48H, 0F7H, 0D8H) ELSE Sx(RAX, tSize[ty]) END
    ELSIF (op = 3) & (t2 = T1) THEN B3(83H, 0E0H, 1)
    END;
    SetV(dst, RAX)
  END Conv;

  PROCEDURE HexD(c: CHAR): INTEGER;
    VAR d: INTEGER;
  BEGIN IF c <= "9" THEN d := ORD(c) - 48 ELSIF c >= "a" THEN d := ORD(c) - 87 ELSE d := ORD(c) - 55 END
    RETURN d
  END HexD;

  PROCEDURE Hex2(at: INTEGER);   (* \XX at p *)
  BEGIN gd[at] := CHR(HexD(txt[p + 1]) * 16 + HexD(txt[p + 2])); p := p + 3
  END Hex2;

  (* the pointer at p, when it is an alloca (k = 1, a = its frame offset) or a global (k = 2, a = the symbol); else k = 0 *)
  PROCEDURE Direct(VAR k, a: INTEGER);
    VAR save, v: INTEGER;
  BEGIN
    Sp; save := p; k := 0;
    IF txt[p] = "%" THEN INC(p); ReadName; v := Val0(FALSE); IF (v >= 0) & vAgg[v] THEN k := 1; a := vOff[v] END
    ELSIF txt[p] = "@" THEN k := 2; a := GSym()
    END;
    IF k = 0 THEN p := save END
  END Direct;

  PROCEDURE Load(dst: INTEGER);
    VAR ty, t2, k, a: INTEGER;
  BEGIN
    IF Eat("volatile") THEN END;
    ty := TypeP(); Need(","); t2 := TypeP();
    IF (tK[ty] = KI) OR (tK[ty] = KP) OR (tK[ty] = KD) THEN Direct(k, a) ELSE k := 0 END;
    IF fKind[dst] # 0 THEN   (* folded into its only use *)
    ELSIF k = 1 THEN
      IF tK[ty] = KD THEN SseMem(0F2H, 10H, 0, RBP, a); SetX(dst, 0) ELSE Ld(RAX, RBP, a, tSize[ty], FALSE); SetV(dst, RAX) END
    ELSIF k = 2 THEN
      IF tK[ty] = KD THEN B(0F2H); B2(0FH, 10H); MemR(0, a); SetX(dst, 0) ELSE LdOp(RAX, 0, tSize[ty], FALSE); MemR(RAX, a); SetV(dst, RAX) END
    ELSE Val(RAX, TP, FALSE) END;
    IF k # 0 THEN
    ELSIF tK[ty] = KD THEN SseMem(0F2H, 10H, 0, RAX, 0); SetX(dst, 0)
    ELSIF (tK[ty] = KA) OR (tK[ty] = KS) THEN
      MovRR(RSI, RAX); Lea(RDI, RBP, vOff[dst]); MovI(RCX, tSize[ty]); B2(0F3H, 0A4H)
    ELSE Ld(RCX, RAX, 0, tSize[ty], FALSE); SetV(dst, RCX)
    END
  END Load;

  (* a string constant c"..." at p (for an aggregate store): a hidden global of n bytes *)
  PROCEDURE CStr(n: INTEGER): INTEGER;
    VAR s, i, d: INTEGER; d2: ARRAY 12 OF CHAR;
  BEGIN
    INC(agg); SetNm(".agg"); i := agg; d := 0; REPEAT d2[d] := CHR(48 + i MOD 10); i := i DIV 10; INC(d) UNTIL i = 0;
    WHILE d > 0 DO DEC(d); nm[nml] := d2[d]; INC(nml) END; nm[nml] := 0X;
    s := Sym(); sKind[s] := SINI; sD[s] := gn; sSize[s] := n; sAl[s] := 8; sR0[s] := ngr; sR1[s] := ngr;
    gOrd[ngo] := s; INC(ngo);
    FOR i := 0 TO n - 1 DO gd[gn + i] := 0X END;
    p := p + 2; i := 0;
    WHILE txt[p] # 22X DO
      IF txt[p] = "\" THEN Hex2(gn + i) ELSE gd[gn + i] := txt[p]; INC(p) END; INC(i)
    END;
    INC(p); gn := gn + n
    RETURN s
  END CStr;

  PROCEDURE Store;
    VAR ty, t2, vpos, s, ppos, k, a: INTEGER;
  BEGIN
    IF Eat("volatile") THEN END;
    ty := TypeP(); Sp; vpos := p;
    (* skip the value to reach the pointer *)
    IF txt[p] = "c" THEN p := p + 2; WHILE txt[p] # 22X DO INC(p) END; INC(p)
    ELSE WHILE txt[p] # "," DO INC(p) END
    END;
    Need(","); t2 := TypeP(); ppos := p;
    IF (tK[ty] = KI) OR (tK[ty] = KP) OR (tK[ty] = KD) THEN
      (* a simple value: the value first (it is often the last result, still in a register), then the address *)
      p := vpos; IF tK[ty] = KD THEN XVal(0) ELSE Val(RCX, ty, FALSE) END;
      p := ppos; Direct(k, a);
      IF k = 1 THEN IF tK[ty] = KD THEN SseMem(0F2H, 11H, 0, RBP, a) ELSE St(RCX, RBP, a, tSize[ty]) END
      ELSIF k = 2 THEN IF tK[ty] = KD THEN B(0F2H); B2(0FH, 11H); MemR(0, a) ELSE StOp(RCX, 0, tSize[ty]); MemR(RCX, a) END
      ELSE Val(RAX, TP, FALSE); IF tK[ty] = KD THEN SseMem(0F2H, 11H, 0, RAX, 0) ELSE St(RCX, RAX, 0, tSize[ty]) END
      END;
      ppos := p
    ELSE Val(RAX, TP, FALSE); ppos := p END;
    p := vpos;
    IF (tK[ty] = KI) OR (tK[ty] = KP) OR (tK[ty] = KD) THEN
    ELSIF (tK[ty] = KA) OR (tK[ty] = KS) THEN
      MovRR(RDI, RAX); MovI(RCX, tSize[ty]);
      IF Eat("zeroinitializer") OR Eat("undef") THEN Alu(31H, RAX, RAX, 0); B2(0F3H, 0AAH)
      ELSIF txt[p] = "c" THEN
        s := CStr(tSize[ty]); B3(48H, 8DH, 35H); Fix(s, FALSE); D32(0); B2(0F3H, 0A4H)   (* lea rsi, [rip + s] *)
      ELSE Val(RSI, TP, FALSE); B2(0F3H, 0A4H)
      END
    END;
    p := ppos
  END Store;

  PROCEDURE Select(dst: INTEGER);
    VAR ty: INTEGER;
  BEGIN
    ty := TypeP(); Val(RDX, T1, FALSE); Need(","); ty := TypeP(); Val(RAX, TP, FALSE); Need(","); ty := TypeP(); Val(RCX, TP, FALSE);
    B3(0F6H, 0C2H, 1); B2(48H, 0FH); B2(44H, 0C1H); SetV(dst, RAX)
  END Select;

  PROCEDURE NextIs(l: INTEGER): BOOLEAN;   (* the next line is the label l *)
    VAR save, i: INTEGER; ok: BOOLEAN;
  BEGIN
    ok := FALSE; save := p;
    IF curLn + 1 < nln THEN
      p := lnS[curLn + 1]; i := p; WHILE IdCh(txt[i]) OR (txt[i] = 22X) DO INC(i) END;
      IF txt[i] = ":" THEN ReadName; ok := Lab() = l END
    END;
    p := save
    RETURN ok
  END NextIs;

  PROCEDURE Br;
    VAR l, at, save, lt, lf: INTEGER;
  BEGIN
    Sp;
    IF Look("label") THEN
      IF Eat("label") THEN END; Sp; INC(p); ReadName; l := Lab(); PhiCopy(curLab, l);
      IF (lPhi[l] >= 0) OR ~NextIs(l) THEN B(0E9H); lfPos[nlf] := cn; lfLab[nlf] := l; INC(nlf); D32(0) END
    ELSE
      Need("i1"); Sp;
      IF fuseV >= 0 THEN   (* the flags of the icmp just before: jump to the else part when the condition is false *)
        INC(p); ReadName; B2(0FH, (fuseCC - 10H) - (fuseCC MOD 2) + (1 - fuseCC MOD 2)); fuseV := -1
      ELSE Val(RAX, T1, FALSE); B2(0A8H, 1); B2(0FH, 84H)
      END;
      save := p; Need(","); Need("label"); Sp; INC(p); ReadName; lt := Lab(); Need(","); Need("label"); Sp; INC(p); ReadName; lf := Lab();
      p := save;
      IF (lPhi[lt] < 0) & (lPhi[lf] < 0) THEN   (* no values to copy: jcc straight to the else label *)
        lfPos[nlf] := cn; lfLab[nlf] := lf; INC(nlf); D32(0);
        IF ~NextIs(lt) THEN B(0E9H); lfPos[nlf] := cn; lfLab[nlf] := lt; INC(nlf); D32(0) END;
        Need(","); Need("label"); Sp; INC(p); ReadName; Need(","); Need("label"); Sp; INC(p); ReadName
      ELSE
      at := cn; D32(0);
      Need(","); Need("label"); Sp; INC(p); ReadName; l := Lab(); PhiCopy(curLab, l);
      B(0E9H); lfPos[nlf] := cn; lfLab[nlf] := l; INC(nlf); D32(0);
      Put32(at, cn - (at + 4));
      Need(","); Need("label"); Sp; INC(p); ReadName; l := Lab(); PhiCopy(curLab, l);
      B(0E9H); lfPos[nlf] := cn; lfLab[nlf] := l; INC(nlf); D32(0)
      END
    END
  END Br;

  PROCEDURE Ret(rty: INTEGER);
    VAR ty: INTEGER;
  BEGIN
    IF ~Eat("void") THEN ty := TypeP(); IF tK[ty] = KD THEN XVal(0) ELSE Val(RAX, ty, FALSE) END END;
    B2(0C9H, 0C3H)
  END Ret;

  PROCEDURE SameNm(s: ARRAY OF CHAR): BOOLEAN;
    VAR i: INTEGER; ok: BOOLEAN;
  BEGIN i := 0; ok := TRUE; WHILE ok & (i < LEN(s)) & (s[i] # 0X) DO IF (i >= nml) OR (nm[i] # s[i]) THEN ok := FALSE END; INC(i) END
    RETURN ok & (i = nml)
  END SameNm;

  PROCEDURE Call(dst: INTEGER);
    VAR rty, s, cpos, n, k, ni, nx, ns, i, pad: INTEGER; var, direct: BOOLEAN;
      aT, aP: ARRAY 32 OF INTEGER; place: ARRAY 32 OF INTEGER;   (* place: 0..5 integer reg, 100+k xmm k, -1 stack *)
  BEGIN
    IF Eat("tail") THEN END;
    rty := TypeP(); var := FALSE;
    IF Eat("(") THEN WHILE ~Eat(")") DO IF Eat("...") THEN var := TRUE ELSE INC(p) END END END;
    Sp; cpos := p; direct := txt[p] = "@";
    IF direct THEN INC(p); ReadName ELSE INC(p); ReadName END;
    Need("(");
    n := 0;
    WHILE ~Eat(")") DO
      aT[n] := TypeP(); Sp; aP[n] := p; INC(n);
      (* skip the operand *)
      IF Look("getelementptr") THEN k := 0; REPEAT IF txt[p] = "(" THEN INC(k) ELSIF txt[p] = ")" THEN DEC(k) END; INC(p) UNTIL (k = 0) & (txt[p - 1] = ")")
      ELSE WHILE (txt[p] # ",") & (txt[p] # ")") DO INC(p) END
      END;
      IF Eat(",") THEN END
    END;
    IF direct & (nml > 5) & (nm[0] = "l") & (nm[1] = "l") & (nm[2] = "v") & (nm[3] = "m") & (nm[4] = ".") THEN
      (* the intrinsics *)
      IF SameNm("llvm.trap") THEN B2(0FH, 0BH)
      ELSIF (nml > 11) & (nm[5] = "m") & (nm[6] = "e") & (nm[7] = "m") & (nm[8] = "c") THEN
        p := aP[0]; Val(RDI, TP, FALSE); p := aP[1]; Val(RSI, TP, FALSE); p := aP[2]; Val(RCX, aT[2], FALSE); B2(0F3H, 0A4H)
      ELSIF SameNm("llvm.sqrt.f64") THEN p := aP[0]; XVal(0); SseRR(0F2H, 51H, 0, 0, 0); SetX(dst, 0)
      ELSIF SameNm("llvm.fabs.f64") THEN
        p := aP[0]; XVal(0); SseRR(66H, 7EH, 0, RAX, 1); B3(48H, 0D1H, 0E0H); B3(48H, 0D1H, 0E8H); SseRR(66H, 6EH, 0, RAX, 1); SetX(dst, 0)
      ELSIF SameNm("llvm.floor.f64") THEN p := aP[0]; XVal(0); B3(66H, 0FH, 3AH); B3(0BH, 0C0H, 09H); SetX(dst, 0)
      ELSIF SameNm("llvm.fshr.i32") THEN p := aP[0]; Val(RAX, T32, FALSE); p := aP[2]; Val(RCX, T32, FALSE); B2(0D3H, 0C8H); SetV(dst, RAX)
      ELSE   (* llvm.sin.f64 -> sin, from the runtime *)
        i := 5; k := 0; WHILE (i < nml) & (nm[i] # ".") DO nm[k] := nm[i]; INC(k); INC(i) END; nm[k] := 0X; nml := k;
        direct := TRUE; cpos := -1
      END;
      IF cpos >= 0 THEN p := cpos; WHILE txt[p] # 0AX DO INC(p) END; cpos := -2 END
    END;
    IF cpos # -2 THEN
      IF direct & (cpos >= 0) THEN p := cpos; s := GSym() ELSIF direct THEN s := Sym() END;
      ni := 0; nx := 0; ns := 0;
      FOR k := 0 TO n - 1 DO
        IF tK[aT[k]] = KD THEN IF nx < 8 THEN place[k] := 100 + nx; INC(nx) ELSE place[k] := -1; INC(ns) END
        ELSE IF ni < 6 THEN place[k] := ni; INC(ni) ELSE place[k] := -1; INC(ns) END
        END
      END;
      pad := 0; IF ns MOD 2 = 1 THEN pad := 8; B(48H); B3(83H, 0ECH, 8) END;
      FOR k := n - 1 TO 0 BY -1 DO
        IF place[k] = -1 THEN
          p := aP[k];
          IF tK[aT[k]] = KD THEN XVal(0); SseRR(66H, 7EH, 0, RAX, 1) ELSE Val(RAX, aT[k], FALSE) END;
          B(50H)
        END
      END;
      FOR k := 0 TO n - 1 DO
        p := aP[k];
        IF place[k] >= 100 THEN XVal(place[k] - 100) ELSIF place[k] >= 0 THEN Val(argr[place[k]], aT[k], FALSE) END
      END;
      IF var THEN B2(0B0H, nx) END;
      IF direct THEN B(0E8H); Fix(s, FALSE); D32(0)
      ELSE p := cpos; Val(R11, TP, FALSE); B3(41H, 0FFH, 0D3H)
      END;
      IF ns * 8 + pad > 0 THEN B3(48H, 81H, 0C4H); D32(ns * 8 + pad) END;
      IF dst >= 0 THEN
        IF tK[rty] = KD THEN SetX(dst, 0)
        ELSE IF rty = T1 THEN B3(0FH, 0B6H, 0C0H) END; SetV(dst, RAX)
        END
      END
    END
  END Call;

  PROCEDURE Instr(dst, rty: INTEGER);   (* the instruction at p (after "%x = " if any) *)
  BEGIN
    Sp; cv := cacheV; cr := cacheR; cacheV := -1; firstVal := TRUE; cacheAt := cn;
    IF Eat("alloca ") OR Eat("phi ") THEN
    ELSIF Eat("add ") THEN Arith(1, dst) ELSIF Eat("sub ") THEN Arith(2, dst) ELSIF Eat("mul ") THEN Arith(3, dst)
    ELSIF Eat("and ") THEN Arith(4, dst) ELSIF Eat("or ") THEN Arith(5, dst) ELSIF Eat("xor ") THEN Arith(6, dst)
    ELSIF Eat("shl ") THEN Arith(7, dst) ELSIF Eat("lshr ") THEN Arith(8, dst) ELSIF Eat("ashr ") THEN Arith(9, dst)
    ELSIF Eat("sdiv ") THEN Arith(10, dst) ELSIF Eat("srem ") THEN Arith(11, dst) ELSIF Eat("udiv ") THEN Arith(12, dst)
    ELSIF Eat("urem ") THEN Arith(13, dst)
    ELSIF Eat("fadd ") THEN FArith(58H, dst) ELSIF Eat("fsub ") THEN FArith(5CH, dst) ELSIF Eat("fmul ") THEN FArith(59H, dst)
    ELSIF Eat("fdiv ") THEN FArith(5EH, dst)
    ELSIF Eat("fneg ") THEN
      IF TypeP() = TD THEN END; XVal(0); SseRR(66H, 7EH, 0, RAX, 1); B2(48H, 0B9H); D32(0); D32(-2147483647 - 1); Alu(31H, RAX, RCX, 1); SetV(dst, RAX)
    ELSIF Eat("icmp ") THEN Icmp(dst) ELSIF Eat("fcmp ") THEN Fcmp(dst)
    ELSIF Eat("select ") THEN Select(dst)
    ELSIF Eat("zext ") THEN Conv(1, dst) ELSIF Eat("sext ") THEN Conv(2, dst) ELSIF Eat("trunc ") THEN Conv(3, dst)
    ELSIF Eat("ptrtoint ") OR Eat("inttoptr ") OR Eat("bitcast ") THEN Conv(4, dst)
    ELSIF Eat("sitofp ") THEN
      rty := TypeP(); Val(RAX, rty, TRUE); Sx(RAX, tSize[rty]); SseRR(0F2H, 2AH, 0, RAX, 1); SetX(dst, 0)
    ELSIF Eat("fptosi ") THEN
      rty := TypeP(); XVal(0); SseRR(0F2H, 2CH, RAX, 0, 1); SetV(dst, RAX)
    ELSIF Eat("load ") THEN Load(dst)
    ELSIF Eat("store ") THEN Store
    ELSIF Eat("getelementptr ") THEN Gep; SetV(dst, RAX)
    ELSIF Eat("br ") THEN Br
    ELSIF Eat("ret ") THEN Ret(rty)
    ELSIF Eat("unreachable") THEN B2(0FH, 0BH)
    ELSIF Eat("fence") THEN B3(0FH, 0AEH, 0F0H)
    ELSIF Eat("call ") OR Eat("tail call ") THEN Call(dst)
    ELSE Err("unknown instruction")
    END
  END Instr;

  (* ---------------------------------------------------------------- a function: define ... { ... } at p *)

  (* the line at q evaluates v first (its first operand, an integer or a pointer) *)
  PROCEDURE FirstIs(v, q: INTEGER): BOOLEAN;
    VAR ok: BOOLEAN; t, c: INTEGER;
  BEGIN
    p := q; ok := FALSE;
    IF txt[p] = "%" THEN WHILE txt[p] # "=" DO INC(p) END; INC(p) END;
    IF Eat("add ") OR Eat("sub ") OR Eat("mul ") OR Eat("and ") OR Eat("or ") OR Eat("xor ") OR Eat("shl ") OR Eat("lshr ")
      OR Eat("ashr ") OR Eat("sdiv ") OR Eat("srem ") OR Eat("udiv ") OR Eat("urem ") THEN
      WHILE Eat("nsw") OR Eat("nuw") OR Eat("exact") DO END; ok := TRUE
    ELSIF Eat("icmp ") THEN c := Pred(); ok := TRUE
    ELSIF Eat("zext ") OR Eat("sext ") OR Eat("trunc ") OR Eat("ptrtoint ") OR Eat("inttoptr ") OR Eat("bitcast ") THEN ok := TRUE
    ELSIF Eat("store ") THEN IF Eat("volatile") THEN END; ok := TRUE
    ELSIF Eat("load ") THEN IF Eat("volatile") THEN END; t := TypeP(); Need(","); ok := TRUE
    ELSIF Eat("getelementptr ") THEN IF Eat("inbounds") THEN END; t := TypeP(); Need(","); ok := TRUE
    ELSIF Eat("select ") OR Eat("br ") OR Eat("ret ") THEN ok := TRUE
    END;
    IF ok THEN
      t := TypeP(); ok := (tK[t] = KI) OR (tK[t] = KP);
      IF ok THEN Sp; ok := txt[p] = "%"; IF ok THEN INC(p); ReadName; ok := Val0(FALSE) = v END END
    END
    RETURN ok
  END FirstIs;

  PROCEDURE Slot(v, size, al: INTEGER);
  BEGIN frame := Al(frame + size, al); vOff[v] := -frame
  END Slot;

  PROCEDURE Func;
    VAR s, rty, i, k, v, ty, l, t0, line, e, start, ni, nx, stk: INTEGER; skip, isAgg, more: BOOLEAN;
      pT, pV: ARRAY 64 OF INTEGER; np2: INTEGER;
  BEGIN
    t0 := nt; fl0 := nfl;
    IF Eat("define") THEN END;
    WHILE Eat("internal") OR Eat("linkonce_odr") OR Eat("dso_local") OR Eat("private") DO END;
    rty := TypeP(); Sp; s := GSym();
    skip := sKind[s] # SREF;   (* linkonce_odr: the first one stays *)
    nv := 0; nl := 0; nlf := 0; nln := 0; nph := 0; vpn := 0; frame := 0;
    FOR i := 0 TO HV - 1 DO hv[i] := 0 END; FOR i := 0 TO HL - 1 DO hl[i] := 0 END;
    (* parameters *)
    Need("("); np2 := 0;
    WHILE ~Eat(")") DO
      ty := TypeP(); Sp; INC(p); ReadName; v := Val0(TRUE); Slot(v, 8, 8); pT[np2] := ty; pV[np2] := v; INC(np2);
      IF Eat(",") THEN END
    END;
    NextLine;
    (* the lines, up to "}" *)
    start := p;
    WHILE (p < tlen) & ~((txt[p] = "}") & ((p + 1 >= tlen) OR (txt[p + 1] = 0AX))) DO
      Sp; IF (txt[p] # 0AX) & (txt[p] # ";") THEN lnS[nln] := p; INC(nln) END; NextLine
    END;
    e := p; NextLine;
    IF ~skip THEN
      sKind[s] := SFUN; sC0[s] := cn; sF0[s] := nfx; fOrd[nfo] := s; INC(nfo);
      (* pass 1: places for the values, the labels and their phis *)
      SetNm("entry0"); curLab := Lab();
      FOR k := 0 TO nln - 1 DO
        p := lnS[k];
        IF txt[p] = "%" THEN
          INC(p); ReadName; v := Val0(TRUE); Need("=");
          IF Eat("alloca ") THEN ty := TypeP(); i := tSize[ty]; IF i < 8 THEN i := 8 END; vAgg[v] := TRUE; Slot(v, i, 8)
          ELSIF Eat("load ") THEN
            IF Eat("volatile") THEN END; Sp;
            IF (txt[p] = "[") OR (txt[p] = "{") THEN ty := TypeP(); vAgg[v] := TRUE; Slot(v, Al(tSize[ty], 8), 8) ELSE Slot(v, 8, 8) END
          ELSE
            Slot(v, 8, 8);
            IF Eat("phi ") THEN phLine[nph] := lnS[k]; phNext[nph] := -1; i := lPhi[curLab];
              IF i < 0 THEN lPhi[curLab] := nph ELSE WHILE phNext[i] >= 0 DO i := phNext[i] END; phNext[i] := nph END;
              INC(nph)
            END
          END
        ELSE   (* a label line "name:" ? *)
          i := p; WHILE IdCh(txt[i]) OR (txt[i] = 22X) DO INC(i) END;
          IF txt[i] = ":" THEN ReadName; curLab := Lab() END
        END;
        nt := t0; nfl := fl0
      END;
      frame := Al(frame, 16);
      (* how many times each value is used (an icmp used once can go straight into the br) *)
      FOR k := 0 TO nln - 1 DO dead[k] := FALSE END;
      REPEAT
        FOR i := 0 TO nv - 1 DO uses[i] := 0; fKind[i] := 0; defLn[i] := -1 END;
        FOR k := 0 TO nln - 1 DO
          IF ~dead[k] THEN
            p := lnS[k]; IF txt[p] = "%" THEN INC(p); ReadName; v := Val0(FALSE); IF v >= 0 THEN defLn[v] := k END; WHILE txt[p] # "=" DO INC(p) END END;
            WHILE txt[p] # 0AX DO
              IF txt[p] = "%" THEN INC(p); ReadName; v := Val0(FALSE); IF v >= 0 THEN INC(uses[v]); useLn[v] := k END
              ELSIF txt[p] = 22X THEN INC(p); WHILE txt[p] # 22X DO INC(p) END; INC(p)
              ELSE INC(p)
              END
            END
          END
        END;
        (* results nobody uses, of instructions without effects: dead (and then their operands may die too) *)
        more := FALSE;
        FOR v := 0 TO nv - 1 DO
          IF (uses[v] = 0) & (defLn[v] >= 0) & ~vAgg[v] THEN
            p := lnS[defLn[v]]; INC(p); ReadName; Need("="); Sp;
            IF Look("add ") OR Look("sub ") OR Look("mul ") OR Look("and ") OR Look("or ") OR Look("xor ") OR Look("shl ")
              OR Look("lshr ") OR Look("ashr ") OR Look("icmp ") OR Look("fcmp ") OR Look("select ") OR Look("zext ")
              OR Look("sext ") OR Look("trunc ") OR Look("getelementptr ") OR Look("load ") & ~Look("load volatile")
              OR Look("fadd ") OR Look("fsub ") OR Look("fmul ") OR Look("fdiv ") OR Look("sitofp ") OR Look("ptrtoint ") OR Look("phi ") THEN
              dead[defLn[v]] := TRUE; more := TRUE
            END
          END
        END
      UNTIL ~more;
      (* loads used once, soon, with no store or call in between: they are done at the use (no place, no copy) *)
      FOR v := 0 TO nv - 1 DO
        IF (uses[v] = 1) & (defLn[v] >= 0) & (useLn[v] > defLn[v]) & (useLn[v] - defLn[v] <= 8) THEN
          p := lnS[defLn[v]]; INC(p); ReadName; Need("=");
          IF Eat("load ") THEN
            IF Eat("volatile") THEN k := -1 ELSE k := 0 END;
            ty := TypeP();
            IF (k = 0) & ((tK[ty] = KI) OR (tK[ty] = KP) OR (tK[ty] = KD)) THEN
              Need(","); i := TypeP(); Direct(k, l);
              IF k # 0 THEN
                (* nothing in between may write memory *)
                FOR i := defLn[v] + 1 TO useLn[v] - 1 DO
                  p := lnS[i]; IF txt[p] = "%" THEN WHILE txt[p] # "=" DO INC(p) END; INC(p) END;
                  IF Eat("store") OR Eat("call") OR Eat("tail") THEN k := 0 END;
                  IF ~((txt[p - 1] # ":") & ~Eat("br")) THEN k := 0 END   (* a label or a branch in between: no *)
                END;
                IF k # 0 THEN fKind[v] := k; fA[v] := l; fSize[v] := tSize[ty] END
              END
            END
          END;
          nt := t0; nfl := fl0
        END
      END;
      (* a value used once, by the next line, as its first operand, comes straight from the register *)
      FOR v := 0 TO nv - 1 DO
        noSt[v] := FALSE;
        IF (uses[v] = 1) & (fKind[v] = 0) & (defLn[v] >= 0) & (useLn[v] = defLn[v] + 1) & ~vAgg[v] THEN
          p := lnS[defLn[v]]; INC(p); ReadName; Need("="); Sp;
          IF ~(Look("phi") OR Look("fadd") OR Look("fsub") OR Look("fmul") OR Look("fdiv") OR Look("fneg") OR Look("sitofp")
            OR Look("load double") OR Look("call double") OR Look("alloca") OR Look("load [") OR Look("load {")) THEN
            noSt[v] := FirstIs(v, lnS[useLn[v]])
          END;
          nt := t0; nfl := fl0
        END
      END;
      (* the prologue *)
      B(55H); B3(48H, 89H, 0E5H); B3(48H, 81H, 0ECH); D32(frame);
      IF stackTest THEN   (* cmp rsp, [Kern.limit]; ja +2; ud2: a procedure that calls itself without end is a trap, not a mess *)
        SetNm("Kern.limit"); i := Sym(); B3(48H, 3BH, 25H); Fix(i, FALSE); D32(0); B2(77H, 2); B2(0FH, 0BH)
      END;
      ni := 0; nx := 0; stk := 16;
      FOR k := 0 TO np2 - 1 DO
        IF tK[pT[k]] = KD THEN
          IF nx < 8 THEN SetX(pV[k], nx); INC(nx) ELSE Ld(RAX, RBP, stk, 8, FALSE); stk := stk + 8; SetV(pV[k], RAX) END
        ELSE
          IF ni < 6 THEN SetV(pV[k], argr[ni]); INC(ni) ELSE Ld(RAX, RBP, stk, 8, FALSE); stk := stk + 8; SetV(pV[k], RAX) END
        END
      END;
      (* pass 2: the code *)
      SetNm("entry0"); curLab := Lab(); lPos[curLab] := cn;
      cacheV := -1; fuseV := -1;
      FOR k := 0 TO nln - 1 DO
        p := lnS[k]; curLn := k;
        IF dead[k] THEN
        ELSIF txt[p] = "%" THEN INC(p); ReadName; v := Val0(FALSE); Need("="); Instr(v, rty)
        ELSE
          i := p; WHILE IdCh(txt[i]) OR (txt[i] = 22X) DO INC(i) END;
          IF txt[i] = ":" THEN ReadName; curLab := Lab(); lPos[curLab] := cn; cacheV := -1 ELSE Instr(-1, rty) END
        END;
        nt := t0; nfl := fl0
      END;
      (* the jumps to labels *)
      FOR k := 0 TO nlf - 1 DO
        IF lPos[lfLab[k]] < 0 THEN Err("jump to a missing label") ELSE Put32(lfPos[k], lPos[lfLab[k]] - (lfPos[k] + 4)) END
      END;
      sC1[s] := cn; sF1[s] := nfx;
      WHILE cn MOD 16 # 0 DO B(0CCH) END
    END;
    p := e; NextLine; nt := t0; nfl := fl0
  END Func;

  (* ---------------------------------------------------------------- a global: @x = ... at p *)

  PROCEDURE Const(ty, at: INTEGER);   (* a constant of type ty at p into gd[at...] *)
    VAR k, e, s, i: INTEGER;
  BEGIN
    Sp;
    IF Eat("zeroinitializer") OR Eat("null") OR Eat("undef") THEN
    ELSIF Look("c") & (txt[p + 1] = 22X) THEN
      p := p + 2; i := 0;
      WHILE txt[p] # 22X DO IF txt[p] = "\" THEN Hex2(at + i) ELSE gd[at + i] := txt[p]; INC(p) END; INC(i) END; INC(p)
    ELSIF Eat("[") THEN
      k := 0; WHILE ~Eat("]") DO e := TypeP(); Const(e, at + k * tSize[tElem[ty]]); INC(k); IF Eat(",") THEN END END
    ELSIF Eat("{") THEN
      k := 0; WHILE ~Eat("}") DO e := TypeP(); Const(e, at + fOff[tF0[ty] + k]); INC(k); IF Eat(",") THEN END END
    ELSIF txt[p] = "@" THEN s := GSym(); grOff[ngr] := at; grSym[ngr] := s; INC(ngr)
    ELSE
      IF Eat("true") THEN hiv := 0; lov := 1 ELSIF Eat("false") THEN hiv := 0; lov := 0 ELSE Num END;
      FOR i := 0 TO tSize[ty] - 1 DO
        IF i < 4 THEN gd[at + i] := CHR(ASR(lov, 8 * i) MOD 256) ELSE gd[at + i] := CHR(ASR(hiv, 8 * (i - 4)) MOD 256) END
      END
    END
  END Const;

  PROCEDURE Global;
    VAR s, ty, t0, i, f0: INTEGER; ext, zero: BOOLEAN;
  BEGIN
    t0 := nt; f0 := nfl; s := GSym(); Need("="); ext := FALSE;
    WHILE Eat("private") OR Eat("internal") OR Eat("linkonce_odr") OR Eat("unnamed_addr") OR Eat("dso_local") OR Eat("common") DO END;
    IF Eat("external") THEN ext := TRUE END;
    IF Eat("global") OR Eat("constant") THEN END;
    ty := TypeP();
    IF ~ext & (sKind[s] = SREF) THEN
      sSize[s] := tSize[ty]; sAl[s] := tAl[ty]; IF sAl[s] < 8 THEN sAl[s] := 8 END;
      sD[s] := gn; sR0[s] := ngr; Sp;
      IF Look("zeroinitializer") OR Look("null") THEN zero := TRUE
      ELSE
        IF gn + tSize[ty] > GD THEN Err("too much initialized data") ELSE
          FOR i := 0 TO tSize[ty] - 1 DO gd[gn + i] := 0X END;
          Const(ty, gn)
        END;
        zero := ngr = sR0[s]; i := 0; WHILE zero & (i < tSize[ty]) DO IF gd[gn + i] # 0X THEN zero := FALSE END; INC(i) END
      END;
      sR1[s] := ngr;
      IF zero THEN sKind[s] := SZER ELSE sKind[s] := SINI; gn := gn + tSize[ty] END;
      gOrd[ngo] := s; INC(ngo)
    END;
    NextLine; nt := t0; nfl := f0
  END Global;

  (* ---------------------------------------------------------------- a whole .ll file *)

  PROCEDURE ReadFile(name: ARRAY OF CHAR): BOOLEAN;
    VAR h, c: INTEGER;
  BEGIN
    h := File.Open(name); tlen := 0;
    IF h >= 0 THEN
      c := File.Read(h);
      WHILE (c >= 0) & (tlen < TXT - 2) DO txt[tlen] := CHR(c); INC(tlen); c := File.Read(h) END;
      File.Close(h)
    END;
    txt[tlen] := 0AX; txt[tlen + 1] := 0X
    RETURN h >= 0
  END ReadFile;

  PROCEDURE Whole;   (* the module whose .ll is in txt *)
    VAR i: INTEGER;
  BEGIN
    INC(fileNo); lpn := 0; FOR i := 0 TO 65535 DO lh[i] := 0 END;
    (* pass 0: the private and internal names of this file *)
    p := 0;
    WHILE p < tlen DO
      IF txt[p] = "@" THEN
        INC(p); ReadName; Sp; IF Eat("=") THEN IF Eat("private") OR Eat("internal") THEN AddLocal END END
      ELSIF Look("define internal") THEN
        p := p + 15; i := TypeP(); Sp; INC(p); ReadName; AddLocal
      END;
      NextLine
    END;
    p := 0;
    WHILE p < tlen DO
      IF txt[p] = "@" THEN Global
      ELSIF Look("define") THEN Func
      ELSE NextLine
      END
    END
  END Whole;

  PROCEDURE Source*(name: ARRAY OF CHAR);   (* a .ll file; or a .smb: a module whose code is in the runtime (Kern), only for the table *)
    VAR i, k: INTEGER;
  BEGIN
    IF ~ReadFile(name) THEN Out.String("llx: cannot read "); Out.String(name); Out.Ln; INC(errors)
    ELSE
      IF nmods < LEN(mods) THEN
        i := 0; k := 0; WHILE (i < LEN(name)) & (name[i] # 0X) & (name[i] # ".") & (k < 39) DO IF name[i] = "/" THEN k := 0 ELSE mods[nmods][k] := name[i]; INC(k) END; INC(i) END;
        mods[nmods][k] := 0X; INC(nmods)
      END;
      k := 0; WHILE (k < LEN(name)) & (name[k] # 0X) DO INC(k) END;
      IF (k < 4) OR (name[k - 3] # "s") THEN Whole END
    END
  END Source;

  PROCEDURE Text*(b: ARRAY OF CHAR; n: INTEGER);   (* the .ll is in memory *)
    VAR i: INTEGER;
  BEGIN
    IF n > TXT - 2 THEN Out.String("llx: the module is too large"); Out.Ln; INC(errors)
    ELSE FOR i := 0 TO n - 1 DO txt[i] := b[i] END; tlen := n; txt[tlen] := 0AX; txt[tlen + 1] := 0X; Whole
    END
  END Text;

  (* ---------------------------------------------------------------- the runtime: rt.bin + rt.sym *)

  PROCEDURE Runtime*(bin, sym: ARRAY OF CHAR): BOOLEAN;
    VAR h, c, a, s, i: INTEGER; ok: BOOLEAN;
  BEGIN
    ok := FALSE; h := File.Open(bin); rtn := 0; nimp := 0; rtDyn := 0; rtStdin := 0;
    IF h >= 0 THEN c := File.Read(h); WHILE c >= 0 DO rtb[rtn] := CHR(c); INC(rtn); c := File.Read(h) END; File.Close(h);
      IF ReadFile(sym) THEN
        ok := TRUE; p := 0;
        WHILE p < tlen - 1 DO
          a := 0; WHILE IdCh(txt[p]) DO a := a * 16 + HexD(txt[p]); INC(p) END; Sp;
          nml := 0; WHILE (txt[p] # 0AX) & (txt[p] # " ") DO nm[nml] := txt[p]; INC(nml); INC(p) END; nm[nml] := 0X;
          IF (nml > 5) & (nm[0] = "@") & (nm[1] = "i") & (nm[2] = "m") & (nm[3] = "p") & (nm[4] = ":") THEN
            (* a slot: the runtime jumps from here to the program's symbol *)
            FOR i := 5 TO nml DO nm[i - 5] := nm[i] END; nml := nml - 5;
            impA[nimp] := a; impS[nimp] := Sym(); INC(nimp)
          ELSIF nml > 0 THEN s := Sym(); sKind[s] := SRT; sAddr[s] := a
          END;
          NextLine
        END
      END
    END;
    IF ok THEN
      SetNm("_end"); rtEnd := sAddr[Sym()]; SetNm("_start"); rtStart := sAddr[Sym()];
      SetNm("rt_dyn"); s := Sym(); IF sKind[s] = SRT THEN rtDyn := sAddr[s] END;
      SetNm("stdin"); s := Sym(); IF ~fairy & (sKind[s] = SRT) THEN rtStdin := sAddr[s] END;
      SetNm("rt_fin"); rtFin := sAddr[Sym()]
    END
    RETURN ok
  END Runtime;

  (* ---------------------------------------------------------------- linking and the ELF *)

  PROCEDURE Mark;
    VAR n, s, k: INTEGER;
  BEGIN
    n := 0; IF table THEN FOR k := 0 TO nfo - 1 DO sLive[fOrd[k]] := TRUE; mst[n] := fOrd[k]; INC(n) END; FOR k := 0 TO ngo - 1 DO sLive[gOrd[k]] := TRUE; mst[n] := gOrd[k]; INC(n) END END;
    FOR k := 0 TO nimp - 1 DO s := impS[k]; IF ~sLive[s] THEN sLive[s] := TRUE; mst[n] := s; INC(n) END END;
    WHILE n > 0 DO
      DEC(n); s := mst[n];
      IF sKind[s] = SFUN THEN
        FOR k := sF0[s] TO sF1[s] - 1 DO IF ~sLive[fxSym[k]] THEN sLive[fxSym[k]] := TRUE; mst[n] := fxSym[k]; INC(n) END END
      ELSIF (sKind[s] = SINI) OR (sKind[s] = SZER) THEN
        FOR k := sR0[s] TO sR1[s] - 1 DO IF ~sLive[grSym[k]] THEN sLive[grSym[k]] := TRUE; mst[n] := grSym[k]; INC(n) END END
      END
    END
  END Mark;

  PROCEDURE W(h, b: INTEGER); BEGIN File.Write(h, b MOD 256) END W;
  PROCEDURE W32(h, x: INTEGER); BEGIN W(h, x); W(h, x DIV 256); W(h, x DIV 65536); W(h, x DIV 16777216) END W32;
  PROCEDURE W64(h, x: INTEGER); BEGIN W32(h, x); W32(h, 0) END W64;

  PROCEDURE RtPut(at, x: INTEGER);   (* 4 bytes into the runtime image *)
  BEGIN rtb[at - RTAT] := CHR(x MOD 256); rtb[at - RTAT + 1] := CHR(x DIV 256 MOD 256); rtb[at - RTAT + 2] := CHR(x DIV 65536 MOD 256); rtb[at - RTAT + 3] := CHR(x DIV 16777216 MOD 256)
  END RtPut;

  PROCEDURE PutD(at, x: INTEGER);   (* 8 bytes into gd: the address x, at 512 GB for a fairy *)
    VAR i: INTEGER;
  BEGIN FOR i := 0 TO 3 DO gd[at + i] := CHR(ASR(x, 8 * i) MOD 256); gd[at + 4 + i] := CHR(ASR(hiBase, 8 * i) MOD 256) END
  END PutD;

  PROCEDURE WName(h, s: INTEGER);   (* the name of symbol s, with its 0 *)
    VAR i: INTEGER;
  BEGIN FOR i := 0 TO sLen[s] - 1 DO W(h, ORD(np[sName[s] + i])) END; W(h, 0)
  END WName;

  PROCEDURE IsLocalName(s: INTEGER): BOOLEAN;   (* m3#... : the private names of a module *)
    VAR i: INTEGER; r: BOOLEAN;
  BEGIN r := FALSE; FOR i := 0 TO sLen[s] - 1 DO IF np[sName[s] + i] = "#" THEN r := TRUE END END
    RETURN r
  END IsLocalName;

  PROCEDURE Key*(b: ARRAY OF CHAR; n: INTEGER): INTEGER;   (* the key of an interface: another interface, another key *)
    VAR i, h: INTEGER;
  BEGIN h := n; FOR i := 0 TO n - 1 DO h := (h * 31 + ORD(b[i])) MOD 1000003 + i MOD 1021 * 1009 END
    RETURN h
  END Key;

  PROCEDURE Table(h: INTEGER);   (* at the end of OBERON.ELF: the modules with their keys, then kind, address from 512 GB and name of everything *)
    VAR i, k, s, n: INTEGER; f: ARRAY 48 OF CHAR;
  BEGIN
    W32(h, nmods);
    FOR i := 0 TO nmods - 1 DO
      k := 0; WHILE mods[i][k] # 0X DO f[k] := mods[i][k]; W(h, ORD(f[k])); INC(k) END; W(h, 0);
      f[k] := "."; f[k + 1] := "s"; f[k + 2] := "m"; f[k + 3] := "b"; f[k + 4] := 0X;
      IF ReadFile(f) THEN W32(h, Key(txt, tlen)) ELSE Out.String("llx: cannot read "); Out.String(f); Out.Ln; INC(errors); W32(h, 0) END
    END;
    n := 0; FOR s := 0 TO nsym - 1 DO IF (sLive[s] OR (sKind[s] = SRT)) & ~IsLocalName(s) THEN INC(n) END END;
    W32(h, n);
    FOR s := 0 TO nsym - 1 DO
      IF (sLive[s] OR (sKind[s] = SRT)) & ~IsLocalName(s) THEN
        IF (sKind[s] = SINI) OR (sKind[s] = SZER) THEN W(h, 2) ELSE W(h, 1) END; W32(h, sAddr[s]); WName(h, s)
      END
    END
  END Table;

  PROCEDURE Link*(out: ARRAY OF CHAR);
    VAR at, k, s, i, fileEnd, memEnd, h, t, pos, nf, ng, rela, nrel, a: INTEGER;
  BEGIN
    Mark;
    at := Al(rtEnd, 16); nf := 0; ng := 0; nrel := 0;
    FOR k := 0 TO nfo - 1 DO s := fOrd[k]; IF sLive[s] THEN at := Al(at, 16); sAddr[s] := at; at := at + sC1[s] - sC0[s]; INC(nf) END END;
    FOR k := 0 TO ngo - 1 DO
      s := gOrd[k]; IF sLive[s] & (sKind[s] = SINI) THEN at := Al(at, sAl[s]); sAddr[s] := at; at := at + sSize[s]; INC(ng); nrel := nrel + sR1[s] - sR0[s] END
    END;
    IF rtStdin # 0 THEN INC(nrel) END;   (* + stdin -> rt_fin, the runtime's own pointer *)
    IF fairy THEN nrel := 0 END;   (* a fairy is not moved: its pointers are written as they are *)
    rela := Al(at, 8); at := rela + 24 * nrel;   (* the R_X86_64_RELATIVE table: the pointers inside the globals *)
    fileEnd := at;
    FOR k := 0 TO ngo - 1 DO s := gOrd[k]; IF sLive[s] & (sKind[s] = SZER) THEN at := Al(at, sAl[s]); sAddr[s] := at; at := at + sSize[s]; INC(ng) END END;
    memEnd := at;
    FOR s := 0 TO nsym - 1 DO
      IF sLive[s] & (sKind[s] = SREF) THEN
        Out.String("llx: undefined: "); FOR i := 0 TO sLen[s] - 1 DO Out.Char(np[sName[s] + i]) END; Out.Ln; INC(errors)
      END
    END;
    IF errors = 0 THEN
      (* the code fixups: all rip-relative (call rel32, lea r, [rip + x]) *)
      FOR k := 0 TO nfo - 1 DO
        s := fOrd[k];
        IF sLive[s] THEN
          FOR i := sF0[s] TO sF1[s] - 1 DO pos := fxPos[i]; Put32(pos, sAddr[fxSym[i]] - (sAddr[s] + (pos - sC0[s]) + 4)) END
        END
      END;
      (* the runtime: its slots -> the program (main...); _DYNAMIC -> the table *)
      FOR k := 0 TO nimp - 1 DO RtPut(impA[k] + 1, sAddr[impS[k]] - (impA[k] + 5)) END;
      IF rtDyn # 0 THEN RtPut(rtDyn + 8, rela); RtPut(rtDyn + 12, 0); RtPut(rtDyn + 24, 24 * nrel); RtPut(rtDyn + 28, 0) END;
      IF fairy THEN   (* the pointers inside the globals: absolute, at 512 GB *)
        FOR k := 0 TO ngo - 1 DO
          s := gOrd[k]; IF sLive[s] & (sKind[s] = SINI) THEN FOR i := sR0[s] TO sR1[s] - 1 DO PutD(grOff[i], sAddr[grSym[i]]) END END
        END
      END;
      h := File.Create(out);
      IF h < 0 THEN Out.String("llx: cannot write "); Out.String(out); Out.Ln; INC(errors)
      ELSE
        (* the ELF header and one program header: everything in one RWX segment *)
        W(h, 7FH); W(h, ORD("E")); W(h, ORD("L")); W(h, ORD("F")); W(h, 2); W(h, 1); W(h, 1); FOR i := 7 TO 15 DO W(h, 0) END;
        IF fairy THEN W(h, 2) ELSE W(h, 3) END;   (* ET_EXEC at 512 GB / ET_DYN *)
        W(h, 0); W(h, 62); W(h, 0); W32(h, 1); W32(h, rtStart); W32(h, hiBase); W64(h, 64); W64(h, 0); W32(h, 0);
        W(h, 64); W(h, 0); W(h, 56); W(h, 0); W(h, 1); W(h, 0); W(h, 64); W(h, 0); W32(h, 0);
        W32(h, 1); W32(h, 7); W64(h, 0); W32(h, BASE); W32(h, hiBase); W32(h, BASE); W32(h, hiBase);
        W64(h, fileEnd - BASE); W64(h, memEnd - BASE); W64(h, 4096);
        pos := BASE + 120;
        WHILE pos < RTAT DO W(h, 0); INC(pos) END;
        FOR i := 0 TO rtn - 1 DO W(h, ORD(rtb[i])); INC(pos) END;
        FOR k := 0 TO nfo - 1 DO
          s := fOrd[k];
          IF sLive[s] THEN
            WHILE pos < sAddr[s] DO W(h, 0); INC(pos) END;
            FOR i := sC0[s] TO sC1[s] - 1 DO W(h, ORD(cb[i])); INC(pos) END
          END
        END;
        FOR k := 0 TO ngo - 1 DO
          s := gOrd[k];
          IF sLive[s] & (sKind[s] = SINI) THEN
            WHILE pos < sAddr[s] DO W(h, 0); INC(pos) END;
            FOR i := sD[s] TO sD[s] + sSize[s] - 1 DO W(h, ORD(gd[i])); INC(pos) END
          END
        END;
        WHILE pos < rela DO W(h, 0); INC(pos) END;
        IF ~fairy THEN FOR k := 0 TO ngo - 1 DO
          s := gOrd[k];
          IF sLive[s] & (sKind[s] = SINI) THEN
            FOR i := sR0[s] TO sR1[s] - 1 DO
              W64(h, sAddr[s] + grOff[i] - sD[s]); W64(h, 8); W64(h, sAddr[grSym[i]]); pos := pos + 24
            END
          END
        END END;
        IF rtStdin # 0 THEN W64(h, rtStdin); W64(h, 8); W64(h, rtFin); pos := pos + 24 END;
        IF table THEN Table(h); W32(h, pos); W32(h, 37424154H) END;   (* where the table starts, "TAB7" *)
        File.Close(h);
        IF ~table THEN h := File.Create("llx.map");   (* the address of every function: for profiles and debugging *)
        FOR k := 0 TO nfo - 1 DO
          s := fOrd[k];
          IF sLive[s] THEN
            t := sAddr[s]; FOR i := 7 TO 0 BY -1 DO a := ASR(t, 4 * i) MOD 16; IF a < 10 THEN W(h, 48 + a) ELSE W(h, 87 + a) END END; W(h, ORD(" "));
            FOR i := 0 TO sLen[s] - 1 DO W(h, ORD(np[sName[s] + i])) END; W(h, 0AH)
          END
        END;
        File.Close(h) END;
        Out.String(out); Out.String(": "); Out.Int(nf, 0); Out.String(" functions, "); Out.Int(ng, 0); Out.String(" globals, ");
        Out.Int(fileEnd - BASE, 0); Out.String(" bytes ("); Out.Int(memEnd - BASE, 0); Out.String(" in memory)"); Out.Ln
      END
    END
  END Link;

  (* ---------------------------------------------------------------- one module -> an object file *)

  PROCEDURE Starts(s: INTEGER; w: ARRAY OF CHAR): BOOLEAN;   (* does the name of symbol s begin with w? *)
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(w)) & (w[i] # 0X) & (i < sLen[s]) & (np[sName[s] + i] = w[i]) DO INC(i) END
    RETURN (i = LEN(w)) OR (w[i] = 0X)
  END Starts;

  PROCEDURE Outside(s: INTEGER): BOOLEAN;   (* the compiler's own helpers (oll.eshow ...) are in OBERON.ELF, once for all; the type descriptors are not *)
  BEGIN RETURN Starts(s, "oll.") & ~Starts(s, "oll.td.")
  END Outside;

  PROCEDURE Command(s: INTEGER; sym: ARRAY OF CHAR; n, dot: INTEGER): BOOLEAN;   (* "F name P 0 N" in the interface: exported, no parameters, no result *)
    VAR i, k: INTEGER; r: BOOLEAN; t: ARRAY 8 OF CHAR;
  BEGIN r := FALSE; i := 0; t := " P 0 N";
    WHILE ~r & (i < n) DO
      IF sym[i] = "F" THEN
        k := 0; WHILE (dot + k < sLen[s]) & (i + 2 + k < n) & (sym[i + 2 + k] = np[sName[s] + dot + k]) DO INC(k) END;
        IF dot + k = sLen[s] THEN i := i + 2 + k; k := 0; WHILE (k < 6) & (sym[i + k] = t[k]) DO INC(k) END; r := (k = 6) & (sym[i + 6] = 0AX) END
      END;
      WHILE (i < n) & (sym[i] # 0AX) DO INC(i) END; INC(i)
    END
    RETURN r
  END Command;

  (* the object file of the module that was read: name; its interface sym[0..symn); the names of the modules it imports with their keys come from ImportKey *)
  PROCEDURE Object*(out, name: ARRAY OF CHAR; sym: ARRAY OF CHAR; symn: INTEGER; ImportKey: PROCEDURE (n: ARRAY OF CHAR): INTEGER);
    VAR h, k, s, i, n, at, dot, code, data, all, nr, pos: INTEGER; pre, imp: ARRAY 48 OF CHAR;
  BEGIN
    i := 0; WHILE (name[i] # 0X) & (i < 40) DO pre[i] := name[i]; INC(i) END; pre[i] := "."; pre[i + 1] := 0X; dot := i + 1;
    (* what is in it: everything of the module, and what that needs *)
    n := 0;
    FOR k := 0 TO nfo - 1 DO s := fOrd[k]; IF Starts(s, pre) THEN sLive[s] := TRUE; mst[n] := s; INC(n) END END;
    FOR k := 0 TO ngo - 1 DO s := gOrd[k]; IF Starts(s, pre) THEN sLive[s] := TRUE; mst[n] := s; INC(n) END END;
    WHILE n > 0 DO
      DEC(n); s := mst[n];
      IF Outside(s) THEN
      ELSIF sKind[s] = SFUN THEN FOR k := sF0[s] TO sF1[s] - 1 DO i := fxSym[k]; IF ~sLive[i] THEN sLive[i] := TRUE; mst[n] := i; INC(n) END END
      ELSIF (sKind[s] = SINI) OR (sKind[s] = SZER) THEN FOR k := sR0[s] TO sR1[s] - 1 DO i := grSym[k]; IF ~sLive[i] THEN sLive[i] := TRUE; mst[n] := i; INC(n) END END
      END
    END;
    at := 0;
    FOR k := 0 TO nfo - 1 DO s := fOrd[k]; IF sLive[s] & ~Outside(s) THEN at := Al(at, 16); sAddr[s] := at; at := at + sC1[s] - sC0[s] END END; at := Al(at, 16); code := at;
    FOR k := 0 TO ngo - 1 DO s := gOrd[k]; IF sLive[s] & (sKind[s] = SINI) & ~Outside(s) THEN at := Al(at, sAl[s]); sAddr[s] := at; at := at + sSize[s] END END; at := Al(at, 16); data := at;
    FOR k := 0 TO ngo - 1 DO s := gOrd[k]; IF sLive[s] & (sKind[s] = SZER) & ~Outside(s) THEN at := Al(at, sAl[s]); sAddr[s] := at; at := at + sSize[s] END END; all := Al(at, 16);
    IF errors = 0 THEN
      h := File.Create(out);
      IF h < 0 THEN Out.String("cannot write "); Out.String(out); Out.Ln; INC(errors)
      ELSE
        W32(h, 374A424FH); W32(h, Key(sym, symn)); i := 0; WHILE name[i] # 0X DO W(h, ORD(name[i])); INC(i) END; W(h, 0);
        (* the imports: whose .init is called from outside *)
        n := 0; FOR s := 0 TO nsym - 1 DO IF sLive[s] & (sKind[s] = SREF) & (sLen[s] > 5) & (np[sName[s] + sLen[s] - 5] = ".") & (np[sName[s] + sLen[s] - 4] = "i") & (np[sName[s] + sLen[s] - 3] = "n") & (np[sName[s] + sLen[s] - 1] = "t") THEN INC(n) END END;
        W32(h, n);
        FOR s := 0 TO nsym - 1 DO
          IF sLive[s] & (sKind[s] = SREF) & (sLen[s] > 5) & (np[sName[s] + sLen[s] - 5] = ".") & (np[sName[s] + sLen[s] - 4] = "i") & (np[sName[s] + sLen[s] - 3] = "n") & (np[sName[s] + sLen[s] - 1] = "t") THEN
            FOR i := 0 TO sLen[s] - 6 DO imp[i] := np[sName[s] + i]; W(h, ORD(imp[i])) END; imp[sLen[s] - 5] := 0X; W(h, 0); W32(h, ImportKey(imp))
          END
        END;
        W32(h, symn); FOR i := 0 TO symn - 1 DO W(h, ORD(sym[i])) END;
        W32(h, code); W32(h, data - code); W32(h, all - data);
        (* the symbols: 0 from another module, 1 a procedure, 2 a variable, 3 a type descriptor, 4 a command *)
        n := 0; FOR s := 0 TO nsym - 1 DO IF sLive[s] THEN sAl[s] := n; INC(n) END END; W32(h, n);
        FOR s := 0 TO nsym - 1 DO
          IF sLive[s] THEN
            IF (sKind[s] = SREF) OR (sKind[s] = SRT) OR Outside(s) THEN W(h, 0); W32(h, 0)
            ELSE
              IF Starts(s, "oll.td.") THEN W(h, 3) ELSIF sKind[s] # SFUN THEN W(h, 2) ELSIF Starts(s, pre) & Command(s, sym, symn, dot) THEN W(h, 4) ELSE W(h, 1) END;
              W32(h, sAddr[s])
            END;
            WName(h, s)
          END
        END;
        (* the places to complete: in the code (rip-relative) and in the data (addresses) *)
        n := 0; nr := 0;
        FOR k := 0 TO nfo - 1 DO s := fOrd[k]; IF sLive[s] & ~Outside(s) THEN n := n + sF1[s] - sF0[s] END END; W32(h, n);
        FOR k := 0 TO nfo - 1 DO s := fOrd[k]; IF sLive[s] & ~Outside(s) THEN FOR i := sF0[s] TO sF1[s] - 1 DO W32(h, sAddr[s] + fxPos[i] - sC0[s]); W32(h, sAl[fxSym[i]]) END END END;
        FOR k := 0 TO ngo - 1 DO s := gOrd[k]; IF sLive[s] & (sKind[s] = SINI) & ~Outside(s) THEN nr := nr + sR1[s] - sR0[s] END END; W32(h, nr);
        FOR k := 0 TO ngo - 1 DO s := gOrd[k]; IF sLive[s] & (sKind[s] = SINI) & ~Outside(s) THEN FOR i := sR0[s] TO sR1[s] - 1 DO W32(h, sAddr[s] + grOff[i] - sD[s]); W32(h, sAl[grSym[i]]) END END END;
        pos := 0;
        FOR k := 0 TO nfo - 1 DO s := fOrd[k]; IF sLive[s] & ~Outside(s) THEN WHILE pos < sAddr[s] DO W(h, 0CCH); INC(pos) END; FOR i := sC0[s] TO sC1[s] - 1 DO W(h, ORD(cb[i])); INC(pos) END END END;
        WHILE pos < code DO W(h, 0CCH); INC(pos) END;
        FOR k := 0 TO ngo - 1 DO s := gOrd[k]; IF sLive[s] & (sKind[s] = SINI) & ~Outside(s) THEN
            WHILE pos < sAddr[s] DO W(h, 0); INC(pos) END; FOR i := 0 TO sSize[s] - 1 DO W(h, ORD(gd[sD[s] + i])); INC(pos) END
          END
        END;
        WHILE pos < data DO W(h, 0); INC(pos) END;
        File.Close(h)
      END
    END
  END Object;

  PROCEDURE Safe*; BEGIN stackTest := TRUE END Safe;   (* for object files *)

  PROCEDURE Reset*;   (* everything from zero: the next module or program *)
    VAR i: INTEGER;
  BEGIN
    gepc := GepC; cn := 0; gn := 0; npn := 0; nsym := 0; nfx := 0; ngr := 0; nfo := 0; ngo := 0; nfl := 0; fileNo := 0; nimp := 0; nmods := 0; errors := 0;
    fairy := FALSE; table := FALSE; stackTest := FALSE; hiBase := 0; FOR i := 0 TO HS - 1 DO hs[i] := 0 END;
    argr[0] := RDI; argr[1] := RSI; argr[2] := RDX; argr[3] := RCX; argr[4] := 8; argr[5] := 9;
    (* the primitive types, always at 0..7 *)
    nt := 0; i := NewT(KI, 1, 1); i := NewT(KI, 1, 1); i := NewT(KI, 2, 2); i := NewT(KI, 4, 4); i := NewT(KI, 8, 8);
    i := NewT(KD, 8, 8); i := NewT(KP, 8, 8); i := NewT(KV, 0, 1)
  END Reset;

  PROCEDURE Fairy*(withTable: BOOLEAN);   (* the program is a Toor7 fairy *)
  BEGIN fairy := TRUE; hiBase := 80H; table := withTable
  END Fairy;

  PROCEDURE Count*;   (* what was read, on the screen *)
  BEGIN Out.String("llx: "); Out.Int(nfo, 0); Out.String(" functions, "); Out.Int(ngo, 0); Out.String(" globals read"); Out.Ln
  END Count;

BEGIN Reset
END Llx2.
