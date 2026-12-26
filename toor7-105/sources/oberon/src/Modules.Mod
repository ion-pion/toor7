MODULE Modules;  (* MODULES (23 Dec 2026, Toor7-93): the kernel of the Oberon - it loads modules into the running system and ties them together.
     A module is one object file, Name.Obj (made by Compiler, see Obj7). It is loaded when somebody first needs it, once, and it stays:
     a command, M.P, is an exported procedure without parameters of a loaded module, not a program that starts and ends.
     The modules live in THE CUBE: 7 x 7 x 7 = 343 cells, one module in a cell (Pion: "the cube is not linear, and it needs modularity").
     The cell comes from the name; if it is taken, one step along the diagonal (1, 1, 1) - the cube is a torus, so the steps reach all cells.
     The key of an interface is checked: a module compiled against another version of what it imports is not loaded.
     OBERON.ELF is only this, with Kern and Maths1; the rest (Texts, Viewers, Oberon, System, Edit, Compiler ...) comes from object files.
     The names of what is in OBERON.ELF itself are at the end of the file (LLX -o).
     Pion & Claude, 23.12.2026 *)

  IMPORT SYSTEM, Out, File, Kern, Maths1;

  CONST
    N* = 343;            (* the cells *)
    CORE* = 343;         (* "in OBERON.ELF itself" *)
    SIZE = 201326592;     (* 192 MB for the modules, their variables included *)
    MI = 40;             (* modules imported by one module *)
    MS = 6000;           (* symbols in one object file *)
    MT = 600;            (* type descriptors, in all *)
    (* what went wrong *)
    ok* = 0; missing* = 1; notObj* = 2; badKey* = 3; full* = 4; undefined* = 5; circle* = 6; trapped* = 7;

  TYPE Name* = ARRAY 48 OF CHAR;

  VAR
    mem: ARRAY SIZE OF CHAR; top: INTEGER;   (* the modules from below; files being read from above (from top) *)
    memAt: INTEGER;                           (* where mem is, from 512 GB *)
    name*: ARRAY N OF Name;                   (* "" = a free cell *)
    key, base, len, code*, data, all*, syms, nsyms: ARRAY N OF INTEGER;   (* base: in mem; code, data, all: the ends of code, data, variables; syms: where its symbols are *)
    clients*, nimp*, atEnd: ARRAY N OF INTEGER; imp*: ARRAY N, MI OF INTEGER; state: ARRAY N OF INTEGER;   (* state 1: being loaded, 2: ready *)
    order*: ARRAY N OF INTEGER; loaded*: INTEGER;                          (* the cells in the order of loading *)
    coreAt, coreSyms, nCore, nCoreMods: INTEGER; first: INTEGER;
    td: ARRAY MT, 64 OF CHAR; tdName: ARRAY MT, 80 OF CHAR; ntd: INTEGER;  (* the type descriptors stay for ever: records may outlive a module *)
    trapLine: INTEGER; where: ARRAY 80 OF CHAR;   (* a body that stopped: where *)
    adr: ARRAY MS OF INTEGER;                 (* the symbols of the file being tied *)
    kept*, again: BOOLEAN;                    (* kept: the modules come from KEEP/, the set that worked (System.Keep) *)
    res*: INTEGER; resName*, resBy*: ARRAY 80 OF CHAR;   (* the last error: which module (or symbol), needed by whom *)
    k: INTEGER;

  PROCEDURE G4(p: INTEGER): INTEGER;
  BEGIN RETURN ORD(mem[p]) + ORD(mem[p + 1]) * 256 + ORD(mem[p + 2]) * 65536 + ORD(mem[p + 3]) * 1000000H
  END G4;

  PROCEDURE P4(p, x: INTEGER);
  BEGIN mem[p] := CHR(x MOD 256); mem[p + 1] := CHR(x DIV 256 MOD 256); mem[p + 2] := CHR(x DIV 65536 MOD 256); mem[p + 3] := CHR(x DIV 1000000H MOD 256)
  END P4;

  PROCEDURE Skip(p: INTEGER): INTEGER;   (* after the name at p *)
  BEGIN WHILE mem[p] # 0X DO INC(p) END; RETURN p + 1
  END Skip;

  PROCEDURE Is(p: INTEGER; s: ARRAY OF CHAR): BOOLEAN;   (* the name at p is s *)
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) & (mem[p + i] = s[i]) DO INC(i) END
    RETURN (mem[p + i] = 0X) & ((i = LEN(s)) OR (s[i] = 0X))
  END Is;

  PROCEDURE Take(p: INTEGER; VAR s: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (mem[p + i] # 0X) & (i < LEN(s) - 1) DO s[i] := mem[p + i]; INC(i) END; s[i] := 0X
  END Take;

  PROCEDURE Same*(a, b: ARRAY OF CHAR): BOOLEAN;
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(a)) & (i < LEN(b)) & (a[i] # 0X) & (a[i] = b[i]) DO INC(i) END
    RETURN ((i = LEN(a)) OR (a[i] = 0X)) & ((i = LEN(b)) OR (b[i] = 0X))
  END Same;

  PROCEDURE Copy(a: ARRAY OF CHAR; VAR b: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(a)) & (a[i] # 0X) & (i < LEN(b) - 1) DO b[i] := a[i]; INC(i) END; b[i] := 0X
  END Copy;

  PROCEDURE Error(r: INTEGER; what, by: ARRAY OF CHAR);
  BEGIN IF res = ok THEN res := r; Copy(what, resName); Copy(by, resBy) END
  END Error;

  (* ---------- the cube ---------- *)

  PROCEDURE Home*(n: ARRAY OF CHAR): INTEGER;   (* the cell a name wants: x + 7 y + 49 z *)
    VAR i, h: INTEGER;
  BEGIN h := 0; i := 0; WHILE (i < LEN(n)) & (n[i] # 0X) DO h := (h * 31 + ORD(n[i])) MOD 1000003; INC(i) END
    RETURN h MOD N
  END Home;

  PROCEDURE Find*(n: ARRAY OF CHAR): INTEGER;   (* the cell of a loaded module, CORE, or -1 *)
    VAR c, i, r, p: INTEGER;
  BEGIN r := -1; c := Home(n); i := 0;
    WHILE (r < 0) & (i < N) DO IF Same(name[c], n) THEN r := c END; c := (c + 57) MOD N; INC(i) END;   (* 57 = 1 + 7 + 49: one step on x, y and z *)
    IF r < 0 THEN p := coreAt + 4; FOR i := 1 TO nCoreMods DO IF Is(p, n) THEN r := CORE END; p := Skip(p) + 4 END END
    RETURN r
  END Find;

  PROCEDURE CoreKey(n: ARRAY OF CHAR): INTEGER;
    VAR i, p, r: INTEGER;
  BEGIN r := 0; p := coreAt + 4; FOR i := 1 TO nCoreMods DO IF Is(p, n) THEN r := G4(Skip(p)) END; p := Skip(p) + 4 END
    RETURN r
  END CoreKey;

  (* ---------- names ---------- *)

  PROCEDURE CoreSym(p: INTEGER): INTEGER;   (* the address of the symbol whose name is at p, 0 = not in OBERON.ELF *)
    VAR q, i, r, j: INTEGER;
  BEGIN r := 0; q := coreSyms; i := 0;
    WHILE (r = 0) & (i < nCore) DO
      j := 0; WHILE (mem[q + 5 + j] = mem[p + j]) & (mem[p + j] # 0X) DO INC(j) END;
      IF mem[q + 5 + j] = mem[p + j] THEN r := G4(q + 1) END;
      q := Skip(q + 5 + j); INC(i)
    END
    RETURN r
  END CoreSym;

  PROCEDURE SymOf(c, p: INTEGER): INTEGER;   (* the same, in the module of cell c *)
    VAR q, i, r, j: INTEGER;
  BEGIN r := 0; q := syms[c]; i := 0;
    WHILE (r = 0) & (i < nsyms[c]) DO
      j := 0; WHILE (mem[q + 5 + j] = mem[p + j]) & (mem[p + j] # 0X) DO INC(j) END;
      IF (mem[q + 5 + j] = mem[p + j]) & (mem[q] # 0X) THEN r := memAt + base[c] + G4(q + 1) END;
      q := Skip(q + 5 + j); INC(i)
    END
    RETURN r
  END SymOf;

  PROCEDURE Descriptor(p: INTEGER; make: BOOLEAN; VAR new: BOOLEAN): INTEGER;   (* the type descriptor named at p *)
    VAR i, r: INTEGER; s: ARRAY 80 OF CHAR;
  BEGIN Take(p, s); r := 0; new := FALSE; i := 0;
    WHILE (r = 0) & (i < ntd) DO IF Same(tdName[i], s) THEN r := SYSTEM.ADR(td[i]) END; INC(i) END;
    IF (r = 0) & make & (ntd < MT) THEN tdName[ntd] := s; r := SYSTEM.ADR(td[ntd]); INC(ntd); new := TRUE END
    RETURN r
  END Descriptor;

  PROCEDURE Resolve(p: INTEGER): INTEGER;
    VAR i, dot, c, r: INTEGER; m: Name; x: BOOLEAN;
  BEGIN r := 0; dot := -1; i := 0; WHILE mem[p + i] # 0X DO IF (mem[p + i] = ".") & (dot < 0) THEN dot := i END; INC(i) END;
    IF (mem[p] = "o") & (mem[p + 1] = "l") & (mem[p + 2] = "l") & (mem[p + 3] = ".") & (mem[p + 4] = "t") & (mem[p + 5] = "d") & (mem[p + 6] = ".") THEN r := Descriptor(p, FALSE, x)
    ELSIF (dot > 0) & (dot < 47) THEN
      FOR i := 0 TO dot - 1 DO m[i] := mem[p + i] END; m[dot] := 0X; c := Find(m);
      IF (c >= 0) & (c < N) THEN r := SymOf(c, p) END
    END;
    IF r = 0 THEN r := CoreSym(p) END
    RETURN r
  END Resolve;

  (* ---------- loading ---------- *)

  PROCEDURE Room(n: INTEGER): INTEGER;   (* n bytes in mem that no module has, -1 = no *)
    VAR at, i, c: INTEGER; again: BOOLEAN;
  BEGIN at := first;
    REPEAT again := FALSE;
      FOR i := 0 TO loaded - 1 DO c := order[i]; IF (at < base[c] + len[c]) & (base[c] < at + n) THEN at := (base[c] + len[c] + 15) DIV 16 * 16; again := TRUE END END
    UNTIL ~again;
    IF at + n > top - 1024 THEN at := -1 END
    RETURN at
  END Room;

  PROCEDURE ReadAll(f: ARRAY OF CHAR; n: INTEGER): INTEGER;   (* the file, below top; where it is, -1 *)
    VAR h, i, x, at: INTEGER;
  BEGIN at := -1; h := File.Open(f);
    IF h >= 0 THEN
      at := (top - n - 16) DIV 16 * 16; i := 0; x := File.Read(h);
      WHILE (x >= 0) & (i < n) DO mem[at + i] := CHR(x); INC(i); x := File.Read(h) END; File.Close(h);
      IF i # n THEN at := -1 ELSE FOR i := n TO n + 7 DO mem[at + i] := 0X END END
    END
    RETURN at
  END ReadAll;

  PROCEDURE AtEnd*(p: Kern.Proc);   (* a module says what must be done before it is taken out: from its body, Modules.AtEnd(Finish) *)
    VAR i, c, a: INTEGER;
  BEGIN a := Kern.Adr(p); FOR i := 0 TO loaded - 1 DO c := order[i]; IF (a >= memAt + base[c]) & (a < memAt + base[c] + code[c]) THEN atEnd[c] := a END END
  END AtEnd;

  PROCEDURE Unload(c: INTEGER);
    VAR i, j: INTEGER;
  BEGIN
    IF atEnd[c] # 0 THEN i := atEnd[c]; atEnd[c] := 0; i := Kern.CallAt(i) END;
    FOR i := 0 TO nimp[c] - 1 DO IF imp[c, i] < N THEN DEC(clients[imp[c, i]]) END END;
    j := 0; FOR i := 0 TO loaded - 1 DO IF order[i] # c THEN order[j] := order[i]; INC(j) END END; loaded := j;
    name[c][0] := 0X; state[c] := 0; nsyms[c] := 0; len[c] := 0; nimp[c] := 0
  END Unload;

  PROCEDURE Tie(c, p, by: INTEGER);   (* the module of cell c gets its memory from the file at p (after the interface) *)
    VAR nc, nd, nv, ns, nf, nr, q, sy, i, a, b, x, at, need: INTEGER; new: ARRAY 64 OF INTEGER; newFrom: ARRAY 64 OF INTEGER; nnew: INTEGER; isNew: BOOLEAN; s: ARRAY 80 OF CHAR;
  BEGIN
    nc := G4(p); nd := G4(p + 4); nv := G4(p + 8); ns := G4(p + 12); sy := p + 16; nnew := 0;
    q := sy; FOR i := 1 TO ns DO q := Skip(q + 5) END; need := nc + nd + nv + (q - sy);
    a := Room(need);
    IF (a < 0) OR (ns > MS) THEN Error(full, name[c], "")
    ELSE
      base[c] := a; len[c] := need; code[c] := nc; data[c] := nc + nd; all[c] := nc + nd + nv; syms[c] := a + all[c]; nsyms[c] := ns;
      FOR i := 0 TO q - sy - 1 DO mem[syms[c] + i] := mem[sy + i] END;
      x := sy;
      FOR i := 0 TO ns - 1 DO
        IF mem[x] = 0X THEN adr[i] := Resolve(x + 5); IF adr[i] = 0 THEN Take(x + 5, s); Error(undefined, s, name[c]) END
        ELSIF mem[x] = 3X THEN
          adr[i] := Descriptor(x + 5, TRUE, isNew);
          IF (adr[i] = 0) OR isNew & (nnew = 64) THEN Error(full, name[c], "") ELSIF isNew THEN new[nnew] := ntd - 1; newFrom[nnew] := a + G4(x + 1); INC(nnew) END
        ELSE adr[i] := memAt + a + G4(x + 1)
        END;
        x := Skip(x + 5)
      END;
      IF res = ok THEN
        nf := G4(q); b := q + 4; nr := G4(b + 8 * nf); at := b + 8 * nf + 4 + 8 * nr;
        FOR i := 0 TO nc + nd - 1 DO mem[a + i] := mem[at + i] END;
        FOR i := nc + nd TO nc + nd + nv - 1 DO mem[a + i] := 0X END;
        FOR i := 0 TO nf - 1 DO x := G4(b + 8 * i); P4(a + x, adr[G4(b + 8 * i + 4)] - (memAt + a + x + 4)) END;
        b := b + 8 * nf + 4;
        FOR i := 0 TO nr - 1 DO x := a + G4(b + 8 * i); P4(x, adr[G4(b + 8 * i + 4)]); P4(x + 4, 80H) END;
        FOR i := 0 TO nnew - 1 DO FOR x := 0 TO 63 DO td[new[i]][x] := mem[newFrom[i] + x] END END
      ELSE ntd := ntd - nnew; len[c] := 0; nsyms[c] := 0
      END
    END
  END Tie;

  PROCEDURE SymNamed(c: INTEGER; p: ARRAY OF CHAR; cmd: BOOLEAN): INTEGER;   (* the address of c.p; cmd: only if it is a command *)
    VAR q, i, r, k, n: INTEGER;
  BEGIN r := 0; q := syms[c]; n := 0; WHILE name[c][n] # 0X DO INC(n) END;
    FOR i := 1 TO nsyms[c] DO
      k := 0; WHILE (k < n) & (mem[q + 5 + k] = name[c][k]) DO INC(k) END;
      IF (k = n) & (mem[q + 5 + n] = ".") & Is(q + 6 + n, p) & (cmd & (mem[q] = 4X) OR ~cmd & (mem[q] # 0X)) THEN r := memAt + base[c] + G4(q + 1) END;
      q := Skip(q + 5)
    END
    RETURN r
  END SymNamed;

  PROCEDURE Where*(a: INTEGER; VAR s: ARRAY OF CHAR): INTEGER;   (* the name of the procedure at address a (Module.Procedure), and how far into it; -1 = not in a module *)
    VAR i, c, q, best, b, k: INTEGER;
  BEGIN s[0] := 0X; best := -1; b := -1;
    FOR i := 0 TO loaded - 1 DO
      c := order[i];
      IF (a >= memAt + base[c]) & (a < memAt + base[c] + code[c]) THEN
        q := syms[c];
        FOR k := 1 TO nsyms[c] DO
          IF ((mem[q] = 1X) OR (mem[q] = 4X)) & (G4(q + 1) <= a - memAt - base[c]) & (G4(q + 1) > best) THEN best := G4(q + 1); b := a - memAt - base[c] - best; Take(q + 5, s) END;
          q := Skip(q + 5)
        END
      END
    END;
    IF (b < 0) & (a >= 1000H) & (a < memAt) THEN
      q := coreSyms;
      FOR k := 1 TO nCore DO
        IF (mem[q] = 1X) & (G4(q + 1) <= a) & (G4(q + 1) > best) THEN best := G4(q + 1); b := a - best; Take(q + 5, s) END; q := Skip(q + 5)
      END
    END
    RETURN b
  END Where;

  PROCEDURE File1(d, n: ARRAY OF CHAR; VAR f: ARRAY OF CHAR);   (* d + n + ".Obj" *)
    VAR i, k: INTEGER;
  BEGIN k := 0; WHILE (k < LEN(d)) & (d[k] # 0X) DO f[k] := d[k]; INC(k) END;
    i := 0; WHILE (i < LEN(n)) & (n[i] # 0X) & (i < 47) DO f[k] := n[i]; INC(i); INC(k) END; f[k] := "."; f[k + 1] := "O"; f[k + 2] := "b"; f[k + 3] := "j"; f[k + 4] := 0X
  END File1;

  PROCEDURE Load(n, by: ARRAY OF CHAR): INTEGER;   (* the module n, from its file, with what it imports; its cell, or -1 *)
    VAR f: ARRAY 64 OF CHAR; i, size, p, q, c, ni, m, k, old, d, t: INTEGER; x: Name;
  BEGIN
    c := Find(n);
    IF (c >= 0) & (c < N) THEN IF state[c] = 1 THEN Error(circle, n, by); c := -1 END
    ELSIF c < 0 THEN
      size := -1; IF kept THEN File1("KEEP/", n, f); size := Kern.Info(f) END;
      IF size < 0 THEN File1("", n, f); size := Kern.Info(f) END; old := top;
      IF (size < 0) OR ODD(size) THEN Error(missing, n, by)
      ELSIF size DIV 2 > top - 65536 THEN Error(full, n, by)
      ELSE
        p := ReadAll(f, size DIV 2);
        IF p < 0 THEN Error(missing, n, by)
        ELSIF (G4(p) # 374A424FH) OR ~Is(p + 8, n) THEN Error(notObj, n, by)
        ELSE
          top := p;
          (* its cell *)
          c := Home(n); i := 0; WHILE (i < N) & (name[c][0] # 0X) DO c := (c + 57) MOD N; INC(i) END;
          IF i = N THEN Error(full, n, by); c := -1
          ELSE
            Copy(n, name[c]); state[c] := 1; atEnd[c] := 0; clients[c] := 0; nimp[c] := 0; nsyms[c] := 0; len[c] := 0; key[c] := G4(p + 4);
            q := Skip(p + 8); ni := G4(q); q := q + 4; i := 0;
            WHILE (i < ni) & (res = ok) DO
              Take(q, x); q := Skip(q); k := G4(q); q := q + 4; INC(i);
              m := Load(x, n);
              IF res = ok THEN
                IF m = CORE THEN IF CoreKey(x) # k THEN Error(badKey, x, n) END ELSIF key[m] # k THEN Error(badKey, x, n) END;
                IF nimp[c] = MI THEN Error(full, n, by) ELSE imp[c, nimp[c]] := m; INC(nimp[c]); IF m < N THEN INC(clients[m]) END END
              END
            END;
            IF res = ok THEN Tie(c, q + 4 + G4(q), 0) END;
            IF res = ok THEN
              order[loaded] := c; INC(loaded); state[c] := 2;
              d := SymNamed(c, "init", FALSE); t := Kern.CallAt(d);
              IF t # 0 THEN trapLine := Kern.Trap(4) DIV 8; k := Where(Kern.Trap(0), where); Error(trapped, n, where) END
            END;
            IF res # ok THEN Unload(c); c := -1 END
          END
        END
      END;
      top := old
    END
    RETURN c
  END Load;

  PROCEDURE This*(n: ARRAY OF CHAR): INTEGER;   (* the module n, loaded now if it was not; its cell, CORE, or -1 (res, resName, resBy say why) *)
  BEGIN res := ok; resName[0] := 0X; resBy[0] := 0X
    RETURN Load(n, "")
  END This;

  PROCEDURE Command*(c: INTEGER; p: ARRAY OF CHAR): INTEGER;   (* the address of command p of the module in cell c, 0 = there is none *)
    VAR r: INTEGER;
  BEGIN r := 0; IF (c >= 0) & (c < N) THEN r := SymNamed(c, p, TRUE) END
    RETURN r
  END Command;

  PROCEDURE Free*(n: ARRAY OF CHAR): INTEGER;   (* takes module n out: 0 done, 1 it is not loaded, 2 others need it, 3 it is part of OBERON.ELF, 4 it runs now *)
    VAR c, r: INTEGER;
  BEGIN c := Find(n);
    IF c < 0 THEN r := 1 ELSIF c = CORE THEN r := 3 ELSIF clients[c] > 0 THEN r := 2 ELSIF Kern.Runs(memAt + base[c], memAt + base[c] + code[c]) THEN r := 4 ELSE Unload(c); r := 0 END
    RETURN r
  END Free;

  PROCEDURE Range*(c: INTEGER; VAR from, to: INTEGER);   (* where the module is, with its variables *)
  BEGIN from := memAt + base[c]; to := from + all[c]
  END Range;

  PROCEDURE Collect*(): INTEGER;   (* the records that no variable leads to are freed; how many bytes *)
    VAR i, c: INTEGER;
  BEGIN
    Kern.Mark(1000H, memAt); Kern.Mark(memAt + SIZE, Kern.Heap());
    FOR i := 0 TO loaded - 1 DO c := order[i]; Kern.Mark(memAt + base[c] + code[c], memAt + base[c] + all[c]) END; Kern.MarkStack
    RETURN Kern.Sweep()
  END Collect;

  PROCEDURE Full; VAR n: INTEGER; BEGIN n := Collect() END Full;   (* NEW found no room *)

  (* ---------- where am I: for traps, and for ShowCommands ---------- *)

  PROCEDURE Symbol*(c, i: INTEGER; VAR n: ARRAY OF CHAR; VAR kind, at: INTEGER): BOOLEAN;   (* symbol i of the module in cell c, without the name of the module *)
    VAR q, k: INTEGER; r: BOOLEAN;
  BEGIN r := (i >= 0) & (i < nsyms[c]);
    IF r THEN
      q := syms[c]; k := 0; WHILE k < i DO q := Skip(q + 5); INC(k) END;
      kind := ORD(mem[q]); at := G4(q + 1); k := 0; WHILE (name[c][k] # 0X) & (mem[q + 5 + k] = name[c][k]) DO INC(k) END;
      IF (name[c][k] = 0X) & (mem[q + 5 + k] = ".") THEN Take(q + 6 + k, n) ELSE Take(q + 5, n); IF kind # 0 THEN kind := 9 END END
    END
    RETURN r
  END Symbol;

  (* ---------- the start ---------- *)

  PROCEDURE ReadCore(): BOOLEAN;   (* the table at the end of OBERON.ELF -> coreAt; is the file the program that runs? *)
    VAR n, p, i, q: INTEGER; good: BOOLEAN;
  BEGIN
    n := Kern.Info("OBERON.ELF"); good := (n > 0) & ~ODD(n) & (n DIV 2 < SIZE DIV 4);
    IF good THEN
      n := n DIV 2; p := ReadAll("OBERON.ELF", n); good := p >= 0;
      IF good THEN good := (G4(p + n - 4) = 37424154H) & (G4(p + n - 8) > 0) & (G4(p + n - 8) < n) END;
      IF good THEN i := 1000H; WHILE good & (i < 2400H) DO good := G4(p + i) = Kern.Get(i); i := i + 4 END END;   (* the code of the runtime *)
      IF good THEN
        coreAt := 0; q := p + G4(p + n - 8); FOR i := 0 TO p + n - 8 - q - 1 DO mem[i] := mem[q + i] END;
        first := (p + n - 8 - q + 31) DIV 16 * 16;   (* the modules begin after it *)
        nCoreMods := G4(0); i := 4; FOR n := 1 TO nCoreMods DO i := Skip(i) + 4 END; nCore := G4(i); coreSyms := i + 4
      END
    END
    RETURN good
  END ReadCore;

  PROCEDURE Say*;   (* the last error, with Out *)
  BEGIN
    IF res = missing THEN Out.String(resName); Out.String(".Obj is not on the stick")
    ELSIF res = notObj THEN Out.String(resName); Out.String(".Obj is not a module of this system")
    ELSIF res = badKey THEN Out.String(resBy); Out.String(" was compiled against another "); Out.String(resName); Out.String(": compile it again")
    ELSIF res = full THEN Out.String("no more room for "); Out.String(resName)
    ELSIF res = undefined THEN Out.String(resName); Out.String(" is nowhere")
    ELSIF res = circle THEN Out.String(resName); Out.String(" imports itself, through "); Out.String(resBy)
    ELSIF res = trapped THEN Out.String(resName); Out.String(" was stopped in its body, in "); Out.String(resBy); IF trapLine > 0 THEN Out.String(", line "); Out.Int(trapLine, 0) END
    END;
    IF (resBy[0] # 0X) & ((res = missing) OR (res = undefined)) THEN Out.String(" (needed by "); Out.String(resBy); Out.String(")") END;
    IF res # ok THEN Out.Ln END
  END Say;

  PROCEDURE Again*; BEGIN again := TRUE END Again;   (* when Oberon.Loop ends, everything is loaded once more, from the files *)

  PROCEDURE Empty;   (* no module in the cube, nothing in the memory *)
    VAR i: INTEGER;
  BEGIN
    FOR i := loaded - 1 TO 0 BY -1 DO IF atEnd[order[i]] # 0 THEN k := Kern.CallAt(atEnd[order[i]]); atEnd[order[i]] := 0 END END;
    loaded := 0; ntd := 0; FOR i := 0 TO N - 1 DO name[i][0] := 0X; state[i] := 0; nsyms[i] := 0; len[i] := 0; nimp[i] := 0; clients[i] := 0 END;
    Kern.SetSink(NIL); Kern.SetCollector(Full); Kern.Arm(FALSE); Kern.Mark(1000H, memAt); i := Kern.Sweep()
  END Empty;

  PROCEDURE System1(): INTEGER;   (* the first modules; the cell of Oberon, -1 = it does not go *)
    VAR c: INTEGER;
  BEGIN c := This("Oberon"); IF res = ok THEN k := This("System") END;   (* they import the rest: Texts, Viewers ...; System opens the first texts *)
    IF res # ok THEN Kern.SetSink(NIL); Out.String("Oberon: "); Say; c := -1 END
    RETURN c
  END System1;

  PROCEDURE Start;
    VAR c, a: INTEGER;
  BEGIN
    top := SIZE; memAt := SYSTEM.ADR(mem); loaded := 0; ntd := 0; res := ok; kept := FALSE;
    IF ~ReadCore() THEN Out.String("Oberon: OBERON.ELF on the stick is not the program that runs (or it has no table)"); Out.Ln
    ELSE
      REPEAT
        again := FALSE; Empty; c := System1();
        IF (c < 0) & ~kept & (Kern.Info("KEEP/System.Obj") >= 0) THEN Out.String("Oberon: I take the modules set aside in KEEP/"); Out.Ln; kept := TRUE; Empty; c := System1() END;
        IF c >= 0 THEN
          a := Command(c, "Loop"); IF a = 0 THEN Out.String("Oberon: Oberon.Loop is missing"); Out.Ln END;
          WHILE a # 0 DO k := Kern.CallAt(a); IF k = 0 THEN a := 0 END END   (* Loop ends by itself only at System.Quit and System.Restart; after a trap it goes on *)
        END; kept := FALSE
      UNTIL ~again
    END
  END Start;

BEGIN Start
END Modules.
