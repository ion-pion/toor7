MODULE Call1;  (* CALL 1 (15 dec 2026): English edition of Apel7 - the system calls of the Toor7 kernel, in Oberon.
     The entry (syscall) is in assembly; a small piece splits the arguments: those that fall
     in the program's memory (512 GB ...) come as offsets, with their bit set in m; the rest come as numbers.
       0 exit(code)             1 write(h, buf, n)      2 read(h, buf, n)       3 open(name, mode)
       4 close(h)               5 time()                6 sleep(ms)             7 draw(x, y, w, h, color)
       8 key()                  9 start(name)          10 alive(id)            11 screen(kind)
      12 cube(message, len, answer, cap)
      13 net(kind, c, loc, n): kind 0 open("name:port", n) -> c   1 state(c)   2 send(c, loc, n)
          3 receive(c, loc, n)   4 close(c)   5 reason(c, loc, n)   6 ip(c, loc): the address found by a cell
          "name:0" (4 bytes)   7 available(c): how many bytes wait in the cell (-1 = closed), for poll.
          c = a cell of layer z = 5 (y * 7 + x): the network as cells of the cube.
      14 dir(kind, ...) - files for Linux programs: 0 info(path) -> size * 2 + (1 if directory), -1 = does not exist
          1 entry(path, k, buf, cap) -> the k-th name in the directory in buf; size * 2 + dir; -1 = done; -2 = does not fit
          2 position(h, p) -> moves the open file to p (p < 0: only tells where it is)   3 size(h)
          4 new directory(path)   5 delete(path) (file)   6 open(path, mode) - like 3, but with a Linux path
          7 start(path): a Linux program with argv/env given before (Elf4.Args) - execve.
     Paths are as in Linux: "/" is the root of the stick, the current directory is /PIXIPOGO; "." and ".." work.
     h: 0 keyboard, 1 and 2 screen/serial, 3.. files opened by the program (on the stick, through File).
     Files made by the kernel, not on the stick: clock.txt (any path),
       "year month day hour minute second weekday(0 = Monday)", from the board clock (CMOS) + the time zone (ora=+H:MM).
       Pixipogo reads it every 500 ms, as on the phone; Nora (Http11.SetNow) checks certificate dates with it.
     Give(h, task): the open file h passes to another program (dup2 + exec).
     History: Apel1 10.12.2026 (replaced sys21_c, C) .. Apel7 14.12.2026.
     Pion & Claude, 10.12.2026 / 15.12.2026 *)

  IMPORT SYSTEM, Out, File, Files1, Sched1, Cube1, Elf4, KSpace, Net1, KZone;

  CONST
    FIS = 32;      (* files opened by programs, in the whole system *)
    PIECE = 4096;    (* the piece copied at once *)
    MSIZE = 8192;

  VAR
    fh, fs: ARRAY FIS OF INTEGER;   (* the File handle and the task that opened it; fh < 0 = free *)
    buf: ARRAY PIECE OF CHAR;
    msg, rsp: ARRAY MSIZE OF CHAR;
    pb: ARRAY 16384 OF CHAR;   (* the data of a network cell, on its way *)
    ready: BOOLEAN;
    virt: ARRAY FIS OF BOOLEAN;   (* a file made by the kernel *)
    lx: ARRAY FIS OF BOOLEAN;   (* opened by a Linux program: the handle belongs directly to Files1 (it can seek, it has a size) *)
    junk: INTEGER;
    vb: ARRAY FIS, 64 OF CHAR; vp, vn: ARRAY FIS OF INTEGER;

  PROCEDURE Init;
    VAR i: INTEGER;
  BEGIN IF ~ready THEN FOR i := 0 TO FIS - 1 DO fh[i] := -1; fs[i] := -1; virt[i] := FALSE; lx[i] := FALSE END; ready := TRUE END
  END Init;

  (* argument k (0..4) is a valid piece of the current program: [a, a + n) *)
  PROCEDURE Valid(m, k, a, n: INTEGER): BOOLEAN;
  BEGIN RETURN ODD(ASR(m, k)) & (a >= 0) & (n >= 0) & (a + n <= KSpace.Size(Sched1.Current()))
  END Valid;

  PROCEDURE Own(h: INTEGER): INTEGER;   (* file h of the current program -> its slot, -1 if it is not its own *)
    VAR r: INTEGER;
  BEGIN r := -1;
    IF (h >= 3) & (h < 3 + FIS) & (fh[h - 3] >= 0) & (fs[h - 3] = Sched1.Current()) THEN r := h - 3 END
    RETURN r
  END Own;

  (* the files of a task that ended (the kernel calls it too, when cleaning up) *)
  PROCEDURE CloseAll*(id: INTEGER);
    VAR i: INTEGER;
  BEGIN
    Init;
    Sched1.Lock;
    FOR i := 0 TO FIS - 1 DO IF (fh[i] >= 0) & (fs[i] = id) THEN IF lx[i] THEN Files1.Close(fh[i]) ELSIF ~virt[i] THEN File.Close(fh[i]) END; virt[i] := FALSE; lx[i] := FALSE; fh[i] := -1; fs[i] := -1 END END;
    Sched1.Unlock;
    Net1.CForgetFairy(id)
  END CloseAll;

  PROCEDURE CName(m, k, a: INTEGER; VAR s: ARRAY OF CHAR): BOOLEAN;   (* a C string from the program *)
    VAR n, i: INTEGER; ok: BOOLEAN;
  BEGIN
    n := KSpace.Size(Sched1.Current()) - a; IF n > LEN(s) THEN n := LEN(s) END;
    ok := Valid(m, k, a, 1) & (n > 0);
    IF ok THEN
      KSpace.FromProgram(SYSTEM.ADR(s[0]), a, n);
      i := 0; WHILE (i < n) & (s[i] # 0X) DO INC(i) END;
      ok := (i > 0) & (i < n) & (i < LEN(s))
    END
    RETURN ok
  END CName;

  PROCEDURE DoExit(code: INTEGER);
    VAR c, a: INTEGER;
  BEGIN
    c := Sched1.Current(); a := Sched1.Name(c);
    IF code # 0 THEN   (* only when it is not 0 - a shell starts many programs *)
      Sched1.Lock;
      Out.Ln; Out.String("Call1: program '");
      IF a # 0 THEN WHILE SYSTEM.GET8(a) # 0 DO Out.Char(CHR(SYSTEM.GET8(a))); INC(a) END ELSE Out.String("?") END;
      Out.String("' ended with code "); Out.Int(code, 0); Out.Ln;
      Sched1.Unlock
    END;
    CloseAll(c);
    Sched1.Exit
  END DoExit;

  PROCEDURE DoWrite(m, h, a, n: INTEGER): INTEGER;
    VAR f, o, k, i, r: INTEGER;
  BEGIN
    r := -1; f := -1; IF (h # 1) & (h # 2) THEN f := Own(h) END;
    IF Valid(m, 1, a, n) & ((h = 1) OR (h = 2) OR (f >= 0)) THEN
      Sched1.Lock;
      o := 0;
      WHILE o < n DO
        k := n - o; IF k > PIECE THEN k := PIECE END;
        KSpace.FromProgram(SYSTEM.ADR(buf[0]), a + o, k);
        IF f < 0 THEN FOR i := 0 TO k - 1 DO Out.Char(buf[i]) END
        ELSIF lx[f] THEN FOR i := 0 TO k - 1 DO junk := Files1.Write(fh[f], ORD(buf[i])) END
        ELSIF ~virt[f] THEN FOR i := 0 TO k - 1 DO File.Write(fh[f], ORD(buf[i])) END
        END;
        o := o + k
      END;
      IF f < 0 THEN Out.Flush END;
      Sched1.Unlock;
      r := n
    END
    RETURN r
  END DoWrite;

  PROCEDURE DoRead(m, h, a, n: INTEGER): INTEGER;
    VAR f, o, k, c, t: INTEGER; finish: BOOLEAN;
  BEGIN
    o := -1;
    IF Valid(m, 1, a, n) THEN
      IF h = 0 THEN   (* keyboard: the codes that are waiting, without waiting *)
        o := 0; t := KSpace.Key();
        WHILE (t >= 0) & (o < n) & (o < PIECE) DO buf[o] := CHR(t MOD 256); INC(o); IF o < n THEN t := KSpace.Key() END END;
        IF o > 0 THEN KSpace.ToProgram(a, SYSTEM.ADR(buf[0]), o) END
      ELSE
        f := Own(h);
        IF (f >= 0) & virt[f] THEN
          o := 0; WHILE (o < n) & (vp[f] < vn[f]) DO buf[o] := vb[f][vp[f]]; INC(o); INC(vp[f]) END;
          IF o > 0 THEN KSpace.ToProgram(a, SYSTEM.ADR(buf[0]), o) END
        ELSIF f >= 0 THEN
          Sched1.Lock;
          o := 0; finish := FALSE;
          WHILE ~finish & (o < n) DO
            k := 0;
            WHILE ~finish & (k < PIECE) & (o + k < n) DO
              IF lx[f] THEN c := Files1.Read(fh[f]) ELSE c := File.Read(fh[f]) END;
              IF c < 0 THEN finish := TRUE ELSE buf[k] := CHR(c); INC(k) END
            END;
            IF k > 0 THEN KSpace.ToProgram(a + o, SYSTEM.ADR(buf[0]), k) END;
            o := o + k
          END;
          Sched1.Unlock
        END
      END
    END
    RETURN o
  END DoRead;

  (* ---------- the board clock (CMOS) ---------- *)
  PROCEDURE Cmos(r: INTEGER): INTEGER;
  BEGIN SYSTEM.OUT8(70H, r); RETURN SYSTEM.IN8(71H) MOD 256
  END Cmos;

  PROCEDURE Days(a, l, z: INTEGER): INTEGER;   (* days since 1 Jan 1970 *)
    VAR y, era, yoe, doy, doe, m: INTEGER;
  BEGIN
    y := a; m := l; IF m <= 2 THEN DEC(y) END;
    era := y DIV 400; yoe := y - era * 400;
    IF m > 2 THEN m := m - 3 ELSE m := m + 9 END;
    doy := (153 * m + 2) DIV 5 + z - 1; doe := yoe * 365 + yoe DIV 4 - yoe DIV 100 + doy
    RETURN era * 146097 + doe - 719468
  END Days;

  PROCEDURE Date(days: INTEGER; VAR a, l, z: INTEGER);
    VAR era, doe, yoe, doy, mp: INTEGER;
  BEGIN
    days := days + 719468; era := days DIV 146097; doe := days - era * 146097;
    yoe := (doe - doe DIV 1460 + doe DIV 36524 - doe DIV 146096) DIV 365;
    a := yoe + era * 400; doy := doe - (365 * yoe + yoe DIV 4 - yoe DIV 100);
    mp := (5 * doy + 2) DIV 153; z := doy - (153 * mp + 2) DIV 5 + 1;
    IF mp < 10 THEN l := mp + 3 ELSE l := mp - 9 END; IF l <= 2 THEN INC(a) END
  END Date;

  PROCEDURE Clock(VAR s: ARRAY OF CHAR): INTEGER;   (* "year month day hour min sec wd\n" in s; the length *)
    VAR sec, mi, h, z, l, a, sec2, b, k, days, total, i: INTEGER; v: ARRAY 7 OF INTEGER; d: ARRAY 12 OF CHAR; bcd, pm: BOOLEAN;
  BEGIN
    k := 0; WHILE (k < 100000) & ODD(Cmos(0AH) DIV 128) DO INC(k) END;   (* not in the middle of an update *)
    REPEAT
      sec := Cmos(0); mi := Cmos(2); h := Cmos(4); z := Cmos(7); l := Cmos(8); a := Cmos(9); sec2 := Cmos(0)
    UNTIL sec = sec2;
    b := Cmos(0BH); bcd := ~ODD(b DIV 4); pm := ODD(h DIV 128); h := h MOD 128;
    IF bcd THEN
      sec := sec DIV 16 * 10 + sec MOD 16; mi := mi DIV 16 * 10 + mi MOD 16; h := h DIV 16 * 10 + h MOD 16;
      z := z DIV 16 * 10 + z MOD 16; l := l DIV 16 * 10 + l MOD 16; a := a DIV 16 * 10 + a MOD 16
    END;
    IF ~ODD(b DIV 2) THEN h := h MOD 12; IF pm THEN h := h + 12 END END;   (* 12-hour clock *)
    a := a + 2000;
    IF (l < 1) OR (l > 12) OR (z < 1) OR (z > 31) OR (h > 23) OR (mi > 59) THEN a := 0 END;
    IF a > 0 THEN
      days := Days(a, l, z); total := h * 60 + mi + KZone.TimeZone();
      days := days + total DIV 1440; total := total MOD 1440;   (* DIV/MOD round down for negatives too *)
      Date(days, a, l, z); h := total DIV 60; mi := total MOD 60
    ELSE days := 0
    END;
    v[0] := a; v[1] := l; v[2] := z; v[3] := h; v[4] := mi; v[5] := sec; v[6] := (days + 3) MOD 7;
    i := 0;
    FOR k := 0 TO 6 DO
      b := 0; REPEAT d[b] := CHR(ORD("0") + v[k] MOD 10); v[k] := v[k] DIV 10; INC(b) UNTIL v[k] = 0;
      WHILE b > 0 DO DEC(b); s[i] := d[b]; INC(i) END;
      IF k < 6 THEN s[i] := " " ELSE s[i] := 0AX END; INC(i)
    END
    RETURN i
  END Clock;

  PROCEDURE Epoch*(): INTEGER;   (* seconds since 1 Jan 1970, from CMOS (no time zone), for the bridge; 0 = unknown *)
    VAR sec, mi, h, z, l, a, sec2, b, k, r: INTEGER; pm: BOOLEAN;
  BEGIN
    k := 0; WHILE (k < 100000) & ODD(Cmos(0AH) DIV 128) DO INC(k) END;
    REPEAT sec := Cmos(0); mi := Cmos(2); h := Cmos(4); z := Cmos(7); l := Cmos(8); a := Cmos(9); sec2 := Cmos(0) UNTIL sec = sec2;
    b := Cmos(0BH); pm := ODD(h DIV 128); h := h MOD 128;
    IF ~ODD(b DIV 4) THEN
      sec := sec DIV 16 * 10 + sec MOD 16; mi := mi DIV 16 * 10 + mi MOD 16; h := h DIV 16 * 10 + h MOD 16;
      z := z DIV 16 * 10 + z MOD 16; l := l DIV 16 * 10 + l MOD 16; a := a DIV 16 * 10 + a MOD 16
    END;
    IF ~ODD(b DIV 2) THEN h := h MOD 12; IF pm THEN h := h + 12 END END;
    IF (l < 1) OR (l > 12) OR (z < 1) OR (z > 31) OR (h > 23) THEN r := 0
    ELSE r := Days(a + 2000, l, z) * 86400 + h * 3600 + mi * 60 + sec
    END
    RETURN r
  END Epoch;

  PROCEDURE IsClock(VAR s: ARRAY OF CHAR): BOOLEAN;   (* the name ends with clock.txt (lower or upper case) *)
    VAR n, i: INTEGER; p: ARRAY 10 OF CHAR; ok: BOOLEAN; c: CHAR;
  BEGIN
    p := "clock.txt"; n := 0; WHILE (n < LEN(s)) & (s[n] # 0X) DO INC(n) END;
    ok := n >= 9; i := 0;
    WHILE ok & (i < 9) DO
      c := s[n - 9 + i]; IF (c >= "A") & (c <= "Z") THEN c := CHR(ORD(c) + 32) END;
      IF c # p[i] THEN ok := FALSE END; INC(i)
    END;
    IF ok & (n > 9) THEN ok := s[n - 10] = "/" END
    RETURN ok
  END IsClock;

  PROCEDURE DoOpen(m, a, mod: INTEGER): INTEGER;
    VAR s: ARRAY 256 OF CHAR; i, r, h: INTEGER;
  BEGIN
    r := -1;
    IF CName(m, 0, a, s) THEN
      Sched1.Lock;
      i := 0; WHILE (i < FIS) & (fh[i] >= 0) DO INC(i) END;
      IF i < FIS THEN
        IF (mod = 0) & IsClock(s) THEN
          vn[i] := Clock(vb[i]); vp[i] := 0; virt[i] := TRUE; lx[i] := FALSE; fh[i] := 1000000; fs[i] := Sched1.Current(); r := 3 + i
        ELSE
          IF mod # 0 THEN h := File.Create(s) ELSE h := File.Open(s) END;
          IF h >= 0 THEN virt[i] := FALSE; lx[i] := FALSE; fh[i] := h; fs[i] := Sched1.Current(); r := 3 + i END
        END
      END;
      Sched1.Unlock
    END
    RETURN r
  END DoOpen;

  PROCEDURE DoClose(h: INTEGER): INTEGER;
    VAR f, r: INTEGER;
  BEGIN
    r := -1; f := Own(h);
    IF f >= 0 THEN Sched1.Lock; IF lx[f] THEN Files1.Close(fh[f]) ELSIF ~virt[f] THEN File.Close(fh[f]) END; virt[f] := FALSE; lx[f] := FALSE; fh[f] := -1; fs[f] := -1; Sched1.Unlock; r := 0 END
    RETURN r
  END DoClose;

  PROCEDURE StartProgram(m, a: INTEGER): INTEGER;
    VAR s: ARRAY 64 OF CHAR; r: INTEGER;
  BEGIN r := -1;
    IF CName(m, 0, a, s) THEN r := Elf4.Start(SYSTEM.ADR(s[0]), 10) END
    RETURN r
  END StartProgram;

  PROCEDURE Cube(m, a, n, b, cap: INTEGER): INTEGER;   (* a Styx message from the fairy; the answer goes into the program *)
    VAR r, v: INTEGER;
  BEGIN
    r := -1;
    IF Valid(m, 0, a, n) & Valid(m, 2, b, cap) & (n >= 7) & (n <= MSIZE) THEN
      Sched1.Lock;
      KSpace.FromProgram(SYSTEM.ADR(msg[0]), a, n);
      v := ORD(msg[0]) + ORD(msg[1]) * 256 + ORD(msg[2]) * 65536 + ORD(msg[3]) * 1000000H;
      IF v = n THEN
        r := Cube1.Message(16 + Sched1.Current(), SYSTEM.ADR(msg[0]), SYSTEM.ADR(rsp[0]));
        IF (r < 0) OR (r > cap) THEN r := -1 ELSIF r > 0 THEN KSpace.ToProgram(b, SYSTEM.ADR(rsp[0]), r) END
      END;
      Sched1.Unlock
    END
    RETURN r
  END Cube;

  PROCEDURE Net(m, kind, c, a, n: INTEGER): INTEGER;   (* call 13: the fairy's network cells *)
    VAR r, z: INTEGER;
  BEGIN
    r := -1; z := Sched1.Current(); IF n > LEN(pb) THEN n := LEN(pb) END;
    IF kind = 0 THEN
      IF Valid(m, 2, a, n) & (n > 0) & (n <= 200) THEN KSpace.FromProgram(SYSTEM.ADR(pb[0]), a, n); r := Net1.COpen(SYSTEM.ADR(pb[0]), n, z) END
    ELSIF kind = 1 THEN r := Net1.CState(c, z)
    ELSIF kind = 2 THEN
      IF Valid(m, 2, a, n) THEN
        IF n > 0 THEN KSpace.FromProgram(SYSTEM.ADR(pb[0]), a, n) END; r := Net1.CSend(c, SYSTEM.ADR(pb[0]), n, z)
      END
    ELSIF kind = 3 THEN
      IF Valid(m, 2, a, n) THEN
        r := Net1.CReceive(c, SYSTEM.ADR(pb[0]), n, z); IF r > 0 THEN KSpace.ToProgram(a, SYSTEM.ADR(pb[0]), r) END
      END
    ELSIF kind = 4 THEN Net1.CClose(c, z); r := 0
    ELSIF kind = 6 THEN
      IF Valid(m, 2, a, 4) THEN r := Net1.CIp(c, SYSTEM.ADR(pb[0]), z); IF r = 4 THEN KSpace.ToProgram(a, SYSTEM.ADR(pb[0]), 4) END END
    ELSIF kind = 7 THEN r := Net1.CAvailable(c, z)
    ELSIF kind = 5 THEN
      IF Valid(m, 2, a, n) & (n > 0) THEN r := Net1.CReason(c, SYSTEM.ADR(pb[0]), n, z); KSpace.ToProgram(a, SYSTEM.ADR(pb[0]), r + 1) END
    END
    RETURN r
  END Net;

  (* ---------- the files of Linux programs ---------- *)

  PROCEDURE Put(VAR s: ARRAY OF CHAR; VAR n, ad: INTEGER; VAR pos: ARRAY OF INTEGER; g: ARRAY OF CHAR; VAR ok: BOOLEAN);
    VAR q: INTEGER;
  BEGIN
    IF ad < LEN(pos) THEN
      pos[ad] := n; INC(ad);
      IF n > 1 THEN s[n] := "/"; INC(n) END;
      q := 0; WHILE (g[q] # 0X) & (n < LEN(s) - 1) DO s[n] := g[q]; INC(n); INC(q) END
    ELSE ok := FALSE
    END
  END Put;

  PROCEDURE Path(m, k, a: INTEGER; VAR s: ARRAY OF CHAR): BOOLEAN;   (* Linux path -> ":A/B" (from the root of the stick) *)
    VAR r, g: ARRAY 256 OF CHAR; i, j, n, ad: INTEGER; ok: BOOLEAN; pos: ARRAY 32 OF INTEGER;
  BEGIN
    ok := CName(m, k, a, r);
    IF ok THEN
      s[0] := ":"; n := 1; ad := 0;
      IF r[0] # "/" THEN Put(s, n, ad, pos, "PIXIPOGO", ok) END;
      i := 0;
      WHILE ok & (r[i] # 0X) DO
        WHILE r[i] = "/" DO INC(i) END;
        j := 0; WHILE (r[i] # 0X) & (r[i] # "/") DO IF j < 255 THEN g[j] := r[i]; INC(j) END; INC(i) END;
        g[j] := 0X;
        IF (j = 0) OR (j = 1) & (g[0] = ".") THEN
        ELSIF (j = 2) & (g[0] = ".") & (g[1] = ".") THEN IF ad > 0 THEN DEC(ad); n := pos[ad] END
        ELSE Put(s, n, ad, pos, g, ok)
        END
      END;
      s[n] := 0X; ok := ok & (n < LEN(s) - 1)
    END
    RETURN ok
  END Path;

  PROCEDURE OpenS(VAR s: ARRAY OF CHAR; mod: INTEGER): INTEGER;   (* s = ":A/B" *)
    VAR i, r, h: INTEGER;
  BEGIN
    r := -1;
    Sched1.Lock;
    i := 0; WHILE (i < FIS) & (fh[i] >= 0) DO INC(i) END;
    IF i < FIS THEN
      IF (mod = 0) & IsClock(s) THEN
        vn[i] := Clock(vb[i]); vp[i] := 0; virt[i] := TRUE; lx[i] := FALSE; fh[i] := 1000000; fs[i] := Sched1.Current(); r := 3 + i
      ELSE
        h := Files1.Open(SYSTEM.ADR(s[0]), mod # 0);   (* directly, so that it can seek and has a size *)
        IF h > 0 THEN virt[i] := FALSE; lx[i] := TRUE; fh[i] := h; fs[i] := Sched1.Current(); r := 3 + i END
      END
    END;
    Sched1.Unlock
    RETURN r
  END OpenS;

  PROCEDURE Dir(m, kind, a, b, c, d: INTEGER): INTEGER;
    VAR s: ARRAY 256 OF CHAR; t, e: ARRAY 256 OF CHAR; r, sz, ds, f, i: INTEGER;
  BEGIN r := -1;
    IF (kind = 2) OR (kind = 3) THEN
      f := Own(a);
      IF f >= 0 THEN
        Sched1.Lock;
        IF virt[f] THEN
          IF kind = 3 THEN r := vn[f] ELSE IF b >= 0 THEN IF b > vn[f] THEN b := vn[f] END; vp[f] := b END; r := vp[f] END
        ELSIF kind = 3 THEN r := Files1.Size(fh[f])
        ELSE r := Files1.Position(fh[f], b)
        END;
        Sched1.Unlock
      END
    ELSIF Path(m, 1, a, s) THEN
      IF kind = 6 THEN r := OpenS(s, b)
      ELSIF kind = 7 THEN r := Elf4.Start(SYSTEM.ADR(s[0]), 10)
      ELSE
        i := 0; WHILE s[i + 1] # 0X DO t[i] := s[i + 1]; INC(i) END; t[i] := 0X;
        Sched1.Lock;
        IF kind = 0 THEN IF Files1.InfoS(t, sz, ds) THEN r := sz * 2 + ds END
        ELSIF kind = 1 THEN
          IF Files1.EntryS(t, b, e, sz, ds) THEN
            i := 0; WHILE e[i] # 0X DO INC(i) END;
            IF Valid(m, 3, c, i + 1) & (i + 1 <= d) THEN KSpace.ToProgram(c, SYSTEM.ADR(e[0]), i + 1); r := sz * 2 + ds ELSE r := -2 END
          END
        ELSIF kind = 4 THEN IF Files1.MakeDirS(t) THEN r := 0 END
        ELSIF kind = 5 THEN IF Files1.DeleteS(t) THEN r := 0 END
        END;
        Sched1.Unlock
      END
    END
    RETURN r
  END Dir;

  PROCEDURE Give*(h, to: INTEGER);   (* file h (3..) of the current program passes to task "to" *)
  BEGIN IF (h >= 3) & (h < 3 + FIS) & (fh[h - 3] >= 0) THEN fs[h - 3] := to END
  END Give;

  (* called from assembly with interrupts enabled: the program can be interrupted and can sleep *)
  PROCEDURE Call*(nr, a1, a2, a3, a4, a5, m: INTEGER): INTEGER;
    VAR r: INTEGER;
  BEGIN
    Init; r := -1;
    IF nr = 0 THEN DoExit(a1)
    ELSIF nr = 1 THEN r := DoWrite(m, a1, a2, a3)
    ELSIF nr = 2 THEN r := DoRead(m, a1, a2, a3)
    ELSIF nr = 3 THEN r := DoOpen(m, a1, a2)
    ELSIF nr = 4 THEN r := DoClose(a1)
    ELSIF nr = 5 THEN r := Sched1.Ticks()
    ELSIF nr = 6 THEN Sched1.Sleep(a1); r := 0
    ELSIF nr = 7 THEN KSpace.Rect(a1, a2, a3, a4, a5); r := 0
    ELSIF nr = 8 THEN r := KSpace.Key()
    ELSIF nr = 9 THEN r := StartProgram(m, a1)
    ELSIF nr = 10 THEN IF Sched1.Alive(a1) THEN r := 1 ELSE r := 0 END
    ELSIF nr = 11 THEN r := KSpace.Screen(a1)
    ELSIF nr = 12 THEN r := Cube(m, a1, a2, a3, a4)
    ELSIF nr = 13 THEN r := Net(m, a1, a2, a3, a4)
    ELSIF nr = 14 THEN r := Dir(m, a1, a2, a3, a4, a5)
    END
    RETURN r
  END Call;

END Call1.
