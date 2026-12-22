MODULE Fat8;  (* FAT 8 (15 dec 2026): English edition of Fat7 - files on the USB stick, from Oberon, on bare metal.
     Library: Mount, Open/Read, Create/Write, Close, MakeDir, Delete, List;
       Info (size, is it a directory?), Entry (the k-th name in a directory), Seek (jump in a file opened for reading),
       Size - for the Linux programs (stat, getdents, lseek). 16 files open at once.
     Paths with "/" (directories), long names (read and written), files on any number of clusters, rewriting without lost clusters,
       the real time (CMOS) on the files written.
     For the real laptop: takes the controller over from the BIOS, powers the ports, looks for the stick among all
       the USB devices, prepares it (INQUIRY, TEST UNIT READY). The C prototype (fat.c) was checked on a
       FAT32 image with an independent FAT reader.
     History: Fat2 30.11.2026 (OLLX11 + metal9), Fat4 in the Tor7 kernel (metal33) .. Fat7 14.12.2026.
     Pion & Claude, 30.11.2026 / 15.12.2026 *)

  IMPORT Out, Clock, SYSTEM;

  CONST BIG = 300000;   (* 1.2 MB for the controller (below 512 KB) and the 16 file buffers (512 KB..1 MB), aligned to 64 KB *)
    NH = 16;   (* files open at once *)
    RUN = 8000H;   (* Block: at most 32 KB in one command, as much as the largest cluster *)

  VAR mem: ARRAY BIG OF INTEGER;
    bar, op, rt, db, csz, maxp, dcbaa, cmdr, evr, erst, inctx, outctx, ep0r, buf, m: INTEGER;
    ci, cc, ei, ec, e0i, e0c: INTEGER;
    evA, evS, evC: INTEGER;
    rin, rout, ii, ic, oi, oc, dciIn, dciOut, slotG, tag, cbw, csw: INTEGER;
    maxc, part, spc, nf, fsz, root, fat0, data, fsec, fcur, dirb, runb, ent, csize, fsinfo, next: INTEGER;
    gLba, gOff, gCl, gSz, gAt, gLba0, gOff0, gN, ntf: INTEGER;
    fsWritten, mounted*: BOOLEAN;
    lfn: ARRAY 256 OF CHAR;
    hDir, hFirst, hCl, hPos, hMod: ARRAY NH OF INTEGER;
    hName: ARRAY NH OF ARRAY 256 OF CHAR;
    verbose*: BOOLEAN;   (* messages on the screen/serial while mounting *)

  PROCEDURE Say(s: ARRAY OF CHAR);
  BEGIN IF verbose THEN Out.String(s) END
  END Say;

  PROCEDURE SayNr(n: INTEGER);
  BEGIN IF verbose THEN Out.Int(n, 0) END
  END SayNr;

  PROCEDURE SayLn;
  BEGIN IF verbose THEN Out.Ln END
  END SayLn;

  PROCEDURE Bit(x, k: INTEGER): BOOLEAN;
  BEGIN RETURN ODD(ASR(x, k))
  END Bit;

  PROCEDURE Bits(x, lo, n: INTEGER): INTEGER;   (* n bits from bit lo *)
  BEGIN RETURN ASR(x, lo) MOD LSL(1, n)
  END Bits;

  PROCEDURE And(x, m: INTEGER): INTEGER;   (* x AND m *)
    VAR r, k: INTEGER;
  BEGIN r := 0; FOR k := 0 TO 31 DO IF Bit(x, k) & Bit(m, k) THEN r := r + LSL(1, k) END END; RETURN r
  END And;

  PROCEDURE Set1(x, k: INTEGER): INTEGER;   (* bit k set to 1 *)
  BEGIN IF ~Bit(x, k) THEN x := x + LSL(1, k) END; RETURN x
  END Set1;

  PROCEDURE Set0(x, k: INTEGER): INTEGER;   (* bit k set to 0 *)
  BEGIN IF Bit(x, k) THEN x := x - LSL(1, k) END; RETURN x
  END Set0;

  PROCEDURE R(a: INTEGER): INTEGER;
  BEGIN RETURN SYSTEM.GET32(a)
  END R;

  PROCEDURE W(a, v: INTEGER);
  BEGIN SYSTEM.PUT32(a, v)
  END W;

  PROCEDURE Hex(x, digits: INTEGER);
    VAR d: ARRAY 8 OF CHAR; i, v: INTEGER;
  BEGIN
    FOR i := 7 TO 0 BY -1 DO
      v := x MOD 16; x := ASR(x, 4);
      IF v < 10 THEN d[i] := CHR(ORD("0") + v) ELSE d[i] := CHR(ORD("A") + v - 10) END
    END;
    FOR i := 8 - digits TO 7 DO Out.Char(d[i]) END
  END Hex;

  (* ---------- PCI ---------- *)

  PROCEDURE Pci(b, s, f, reg: INTEGER): INTEGER;
  BEGIN
    SYSTEM.OUT32(0CF8H, LSL(1, 31) + b * 65536 + s * 2048 + f * 256 + reg)
    RETURN SYSTEM.IN32(0CFCH)
  END Pci;

  PROCEDURE PciWrite(b, s, f, reg, v: INTEGER);
  BEGIN
    SYSTEM.OUT32(0CF8H, LSL(1, 31) + b * 65536 + s * 2048 + f * 256 + reg);
    SYSTEM.OUT32(0CFCH, v)
  END PciWrite;

  (* ---------- the rings ---------- *)

  PROCEDURE Trb(ring: INTEGER; VAR i, c: INTEGER; a, b, s, ctl: INTEGER);   (* a TRB in the ring; at the end, the link back *)
    VAR t: INTEGER;
  BEGIN
    t := ring + i * 16; W(t, a); W(t + 4, b); W(t + 8, s); W(t + 12, ctl + c); INC(i);
    IF i = 63 THEN
      t := ring + 63 * 16; W(t, ring); W(t + 4, 0); W(t + 8, 0); W(t + 12, 6 * 1024 + 2 + c);
      i := 0; c := 1 - c
    END
  END Trb;

  PROCEDURE Event(): INTEGER;   (* the type of the next event, -1 if nothing comes in 2 seconds *)
    VAR t, c, kind, t0: INTEGER;
  BEGIN
    kind := -1; t0 := Clock.Ms();
    WHILE (kind < 0) & (Clock.Ms() - t0 < 2000) DO
      t := evr + ei * 16; c := R(t + 12);
      IF Bits(c, 0, 1) = ec THEN
        evA := R(t); evS := R(t + 8); evC := c; kind := Bits(c, 10, 6);
        INC(ei); IF ei = 64 THEN ei := 0; ec := 1 - ec END;
        W(rt + 38H, evr + ei * 16 + 8); W(rt + 3CH, 0)
      END
    END
    RETURN kind
  END Event;

  PROCEDURE Command(a, b, s, ctl: INTEGER): INTEGER;   (* the completion code (1 = success), -1 no answer *)
    VAR t, r: INTEGER;
  BEGIN
    Trb(cmdr, ci, cc, a, b, s, ctl); W(db, 0);
    REPEAT t := Event() UNTIL (t = 33) OR (t < 0);
    IF t < 0 THEN r := -1 ELSE r := Bits(evS, 24, 8) END
    RETURN r
  END Command;

  PROCEDURE Descriptor(slot, val, idx, len: INTEGER): INTEGER;   (* GET_DESCRIPTOR on EP0, into buf *)
    VAR t, r: INTEGER;
  BEGIN
    Trb(ep0r, e0i, e0c, 80H + 6 * 256 + val * 65536, idx + len * 65536, 8, 2 * 1024 + 64 + 3 * 65536);
    Trb(ep0r, e0i, e0c, buf, 0, len, 3 * 1024 + 65536);
    Trb(ep0r, e0i, e0c, 0, 0, 0, 4 * 1024 + 32);
    W(db + slot * 4, 1);
    REPEAT t := Event() UNTIL (t = 32) OR (t < 0);
    IF t < 0 THEN r := -1 ELSE r := Bits(evS, 24, 8) END
    RETURN r
  END Descriptor;

  PROCEDURE SetConfig(slot, rq, val: INTEGER): INTEGER;   (* a control request without data *)
    VAR t, r: INTEGER;
  BEGIN
    Trb(ep0r, e0i, e0c, rq * 256 + val * 65536, 0, 8, 2 * 1024 + 64);
    Trb(ep0r, e0i, e0c, 0, 0, 0, 4 * 1024 + 32 + 65536);
    W(db + slot * 4, 1);
    REPEAT t := Event() UNTIL (t = 32) OR (t < 0);
    IF t < 0 THEN r := -1 ELSE r := Bits(evS, 24, 8) END
    RETURN r
  END SetConfig;

  PROCEDURE Zero(a, n: INTEGER);   (* n bytes (a multiple of 4) *)
    VAR i: INTEGER;
  BEGIN i := 0; WHILE i < n DO W(a + i, 0); i := i + 4 END
  END Zero;

  PROCEDURE Bulk(toHost: BOOLEAN; adr, len: INTEGER): INTEGER;
    VAR t, r: INTEGER;
  BEGIN
    IF toHost THEN Trb(rin, ii, ic, adr, 0, len, 1024 + 32 + 4); W(db + slotG * 4, dciIn)
    ELSE Trb(rout, oi, oc, adr, 0, len, 1024 + 32 + 4); W(db + slotG * 4, dciOut)
    END;
    REPEAT t := Event() UNTIL (t = 32) OR (t < 0);
    IF t < 0 THEN r := -1 ELSE r := Bits(evS, 24, 8) END
    RETURN r
  END Bulk;


  (* SCSI over Bulk-Only: n = the command length (6 or 10), cb0..cb9 in cmd, data at adr *)
  PROCEDURE Scsi(VAR cmd: ARRAY OF INTEGER; n, adr, len: INTEGER; toHost: BOOLEAN): INTEGER;
    VAR r, i: INTEGER;
  BEGIN
    Zero(cbw, 32); W(cbw, 43425355H); W(cbw + 4, tag); INC(tag); W(cbw + 8, len);
    IF toHost THEN SYSTEM.PUT8(cbw + 12, 80H) END;
    SYSTEM.PUT8(cbw + 14, n);
    FOR i := 0 TO n - 1 DO SYSTEM.PUT8(cbw + 15 + i, cmd[i]) END;
    r := Bulk(FALSE, cbw, 31);
    IF (r = 1) & (len > 0) THEN r := Bulk(toHost, adr, len); IF r = 13 THEN r := 1 END END;   (* 13 = short: that is fine *)
    IF r = 1 THEN r := Bulk(TRUE, csw, 13) END;
    IF (r = 1) & (R(csw) = 53425355H) THEN r := SYSTEM.GET8(csw + 12) ELSE r := -1 END
    RETURN r
  END Scsi;

  PROCEDURE Sectors(writing: BOOLEAN; lba, n, adr: INTEGER): INTEGER;   (* n sectors of 512 *)
    VAR c: ARRAY 10 OF INTEGER; i: INTEGER;
  BEGIN
    FOR i := 0 TO 9 DO c[i] := 0 END;
    IF writing THEN c[0] := 2AH ELSE c[0] := 28H END;
    c[2] := Bits(lba, 24, 8); c[3] := Bits(lba, 16, 8); c[4] := Bits(lba, 8, 8); c[5] := Bits(lba, 0, 8);
    c[7] := n DIV 256; c[8] := n MOD 256
    RETURN Scsi(c, 10, adr, n * 512, ~writing)
  END Sectors;

  PROCEDURE Rd(lba, n, adr: INTEGER);
    VAR r: INTEGER;
  BEGIN r := Sectors(FALSE, lba, n, adr)
  END Rd;

  PROCEDURE Wr(lba, n, adr: INTEGER);
    VAR r: INTEGER;
  BEGIN r := Sectors(TRUE, lba, n, adr)
  END Wr;

  PROCEDURE Prepare(): BOOLEAN;   (* INQUIRY, then TEST UNIT READY until ready (with REQUEST SENSE in between) *)
    VAR c: ARRAY 10 OF INTEGER; i, r, k: INTEGER;
  BEGIN
    FOR i := 0 TO 9 DO c[i] := 0 END;
    c[0] := 12H; c[4] := 36; r := Scsi(c, 6, buf, 36, TRUE);
    IF verbose & (r = 0) THEN
      Out.String("stick: "); FOR i := 8 TO 35 DO Out.Char(CHR(SYSTEM.GET8(buf + i))) END; Out.Ln
    END;
    k := 0;
    REPEAT
      FOR i := 0 TO 9 DO c[i] := 0 END;
      r := Scsi(c, 6, buf, 0, FALSE);
      IF r # 0 THEN c[0] := 3; c[4] := 18; i := Scsi(c, 6, buf, 18, TRUE); Clock.Wait(100) END;
      INC(k)
    UNTIL (r = 0) OR (k = 30)
    RETURN r = 0
  END Prepare;

  (* ---------- FAT32 ---------- *)

  PROCEDURE L16(a: INTEGER): INTEGER;
  BEGIN RETURN SYSTEM.GET8(a) + SYSTEM.GET8(a + 1) * 256
  END L16;

  PROCEDURE Lba(c: INTEGER): INTEGER;
  BEGIN RETURN data + (c - 2) * spc
  END Lba;

  PROCEDURE Fat(c: INTEGER): INTEGER;
    VAR l: INTEGER;
  BEGIN
    l := fat0 + c * 4 DIV 512;
    IF l # fcur THEN Rd(l, 1, fsec); fcur := l END
    RETURN SYSTEM.GET32(fsec + c * 4 MOD 512) MOD 10000000H
  END Fat;

  PROCEDURE PutFat(c, v: INTEGER);   (* in all the FAT copies; the first time: FSInfo = "unknown" *)
    VAR k, l: INTEGER;
  BEGIN
    FOR k := 0 TO nf - 1 DO
      l := fat0 + k * fsz + c * 4 DIV 512; Rd(l, 1, fsec); SYSTEM.PUT32(fsec + c * 4 MOD 512, v); Wr(l, 1, fsec)
    END;
    fcur := -1;
    IF ~fsWritten THEN
      Rd(part + fsinfo, 1, fsec); SYSTEM.PUT32(fsec + 488, -1); SYSTEM.PUT32(fsec + 492, -1); Wr(part + fsinfo, 1, fsec);
      fsWritten := TRUE; fcur := -1
    END
  END PutFat;

  PROCEDURE FreeCluster(): INTEGER;
    VAR n, i, c, r: INTEGER;
  BEGIN
    n := maxc; r := 0; i := 0;
    WHILE (r = 0) & (i < n) DO
      c := next + i; IF c >= n THEN c := c - n + 3 END;
      IF (c >= 3) & (Fat(c) = 0) THEN r := c; next := c + 1 END;
      INC(i)
    END
    RETURN r
  END FreeCluster;

  PROCEDURE NewCluster(after: INTEGER): INTEGER;   (* a new cluster, linked after the cluster "after" (0 = the first) *)
    VAR c: INTEGER;
  BEGIN
    c := FreeCluster();
    IF c # 0 THEN PutFat(c, 0FFFFFFFH); IF after # 0 THEN PutFat(after, c) END END
    RETURN c
  END NewCluster;

  PROCEDURE FreeChain(c: INTEGER);
    VAR u: INTEGER;
  BEGIN
    WHILE (c >= 2) & (c < 0FFFFFF8H) DO u := Fat(c); PutFat(c, 0); c := u END
  END FreeChain;

  PROCEDURE Lower(c: CHAR): CHAR;
  BEGIN IF (c >= "A") & (c <= "Z") THEN c := CHR(ORD(c) + 32) END; RETURN c
  END Lower;

  PROCEDURE LfnPos(VAR a: ARRAY OF CHAR; b: ARRAY OF CHAR): BOOLEAN;
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (a[i] # 0X) & (Lower(a[i]) = Lower(b[i])) DO INC(i) END
    RETURN Lower(a[i]) = Lower(b[i])
  END LfnPos;

  PROCEDURE Lfn(q: INTEGER): INTEGER;   (* the place of letter q (0..12) in a long-name entry *)
    VAR o: INTEGER;
  BEGIN IF q < 5 THEN o := 1 + 2 * q ELSIF q < 11 THEN o := 14 + 2 * (q - 5) ELSE o := 28 + 2 * (q - 11) END
    RETURN o
  END Lfn;

  PROCEDURE ShortName(x: INTEGER; VAR sn: ARRAY OF CHAR);
    VAR p, q: INTEGER;
  BEGIN
    p := 0; q := 0;
    WHILE (q < 8) & (SYSTEM.GET8(x + q) # 20H) DO sn[p] := CHR(SYSTEM.GET8(x + q)); INC(p); INC(q) END;
    IF SYSTEM.GET8(x + 8) # 20H THEN
      sn[p] := "."; INC(p); q := 8;
      WHILE (q < 11) & (SYSTEM.GET8(x + q) # 20H) DO sn[p] := CHR(SYSTEM.GET8(x + q)); INC(p); INC(q) END
    END;
    sn[p] := 0X
  END ShortName;

  (* looks for name in directory dir; when found: gLba/gOff (the entry), gCl, gSz, gAt, and gLba0/gOff0/gN (with the long name) *)
  PROCEDURE Find(dir: INTEGER; name: ARRAY OF CHAR; show: BOOLEAN): BOOLEAN;
    VAR c, e, x, k, q, ch, nl, l0, o0: INTEGER; hasLfn, done, found: BOOLEAN; sn: ARRAY 13 OF CHAR;
  BEGIN
    c := dir; hasLfn := FALSE; done := FALSE; found := FALSE; nl := 0; l0 := 0; o0 := 0;
    WHILE ~done & (c >= 2) & (c < 0FFFFFF8H) DO
      Rd(Lba(c), spc, dirb); e := 0;
      WHILE ~done & (e < csize DIV 32) DO
        x := dirb + e * 32;
        IF SYSTEM.GET8(x) = 0 THEN done := TRUE
        ELSIF SYSTEM.GET8(x) = 0E5H THEN hasLfn := FALSE; nl := 0
        ELSIF SYSTEM.GET8(x + 11) = 0FH THEN
          k := (SYSTEM.GET8(x) MOD 32 - 1) * 13;
          FOR q := 0 TO 12 DO
            ch := L16(x + Lfn(q));
            IF (k >= 0) & (k + q < 255) THEN IF (ch = 0FFFFH) OR (ch = 0) THEN lfn[k + q] := 0X ELSE lfn[k + q] := CHR(ch MOD 256) END END
          END;
          IF Bit(SYSTEM.GET8(x), 6) THEN
            IF (k >= 0) & (k + 13 < 256) THEN lfn[k + 13] := 0X END;
            l0 := Lba(c) + e * 32 DIV 512; o0 := e * 32 MOD 512; nl := 0
          END;
          INC(nl); hasLfn := TRUE
        ELSIF Bit(SYSTEM.GET8(x + 11), 3) THEN hasLfn := FALSE; nl := 0
        ELSE
          ShortName(x, sn);
          IF show THEN
            Out.String("  "); IF hasLfn THEN Out.String(lfn) ELSE Out.String(sn) END;
            IF Bit(SYSTEM.GET8(x + 11), 4) THEN Out.Char("/") ELSE Out.String("  "); Out.Int(SYSTEM.GET32(x + 28), 0) END;
            Out.Ln
          ELSIF (hasLfn & LfnPos(lfn, name)) OR LfnPos(sn, name) THEN
            gLba := Lba(c) + e * 32 DIV 512; gOff := e * 32 MOD 512;
            gCl := L16(x + 20) * 65536 + L16(x + 26); gSz := SYSTEM.GET32(x + 28); gAt := SYSTEM.GET8(x + 11);
            IF hasLfn THEN gLba0 := l0; gOff0 := o0; gN := nl + 1 ELSE gLba0 := gLba; gOff0 := gOff; gN := 1 END;
            found := TRUE; done := TRUE
          END;
          hasLfn := FALSE; nl := 0
        END;
        INC(e)
      END;
      IF ~done THEN c := Fat(c) END
    END
    RETURN found
  END Find;

  PROCEDURE Parent(path: ARRAY OF CHAR; VAR dir: INTEGER; VAR name: ARRAY OF CHAR): BOOLEAN;   (* "A/B/c.txt" -> directory B and "c.txt" *)
    VAR i, k: INTEGER; ok, done: BOOLEAN; p: ARRAY 256 OF CHAR;
  BEGIN
    dir := root; i := 0; ok := TRUE; done := FALSE;
    WHILE ok & ~done DO
      k := 0;
      WHILE (i < LEN(path)) & (path[i] # 0X) & (path[i] # "/") DO IF k < 255 THEN p[k] := path[i]; INC(k) END; INC(i) END;
      p[k] := 0X;
      IF (i >= LEN(path)) OR (path[i] = 0X) THEN
        done := TRUE; ok := k > 0; k := 0; WHILE p[k] # 0X DO name[k] := p[k]; INC(k) END; name[k] := 0X
      ELSE
        INC(i);
        IF k > 0 THEN
          ok := Find(dir, p, FALSE) & Bit(gAt, 4);
          IF ok THEN IF gCl # 0 THEN dir := gCl ELSE dir := root END END
        END
      END
    END
    RETURN ok
  END Parent;

  PROCEDURE Length(s: ARRAY OF CHAR): INTEGER;
    VAR n: INTEGER;
  BEGIN n := 0; WHILE (n < LEN(s)) & (s[n] # 0X) DO INC(n) END
    RETURN n
  END Length;

  (* the 8.3 short name in sn (upper case, spaces); TRUE if a long name is needed too; ntf = the lower-case flags *)
  PROCEDURE Short(n: ARRAY OF CHAR; VAR sn: ARRAY OF CHAR): BOOLEAN;
    VAR i, p, dot, len, bl: INTEGER; isLong, bm, bM, em, eM: BOOLEAN; c: CHAR;
  BEGIN
    FOR i := 0 TO 10 DO sn[i] := " " END;
    len := Length(n); dot := -1; isLong := FALSE; bm := FALSE; bM := FALSE; em := FALSE; eM := FALSE;
    FOR i := len - 1 TO 0 BY -1 DO IF (dot < 0) & (n[i] = ".") THEN dot := i END END;
    IF dot < 0 THEN bl := len ELSE bl := dot END;
    IF (bl > 8) OR (bl = 0) OR (dot >= 0) & (len - dot - 1 > 3) THEN isLong := TRUE END;
    p := 0;
    FOR i := 0 TO bl - 1 DO
      c := n[i];
      IF (c = ".") OR (c = " ") THEN isLong := TRUE
      ELSIF p < 8 THEN
        IF (c >= "a") & (c <= "z") THEN c := CHR(ORD(c) - 32); bm := TRUE ELSIF (c >= "A") & (c <= "Z") THEN bM := TRUE END;
        sn[p] := c; INC(p)
      END
    END;
    IF dot >= 0 THEN
      p := 8; i := dot + 1;
      WHILE (i < len) & (p < 11) DO
        c := n[i];
        IF (c >= "a") & (c <= "z") THEN c := CHR(ORD(c) - 32); em := TRUE ELSIF (c >= "A") & (c <= "Z") THEN eM := TRUE END;
        sn[p] := c; INC(p); INC(i)
      END
    END;
    IF bm & bM OR em & eM THEN isLong := TRUE END;
    ntf := 0; IF bm THEN ntf := 8 END; IF em THEN ntf := ntf + 16 END
    RETURN isLong
  END Short;

  PROCEDURE Checksum(VAR sn: ARRAY OF CHAR): INTEGER;
    VAR s, i: INTEGER;
  BEGIN s := 0; FOR i := 0 TO 10 DO s := (s MOD 2 * 128 + s DIV 2 + ORD(sn[i])) MOD 256 END
    RETURN s
  END Checksum;

  PROCEDURE Room(dir, n: INTEGER; VAR lba0, off0: INTEGER): BOOLEAN;   (* n free entries in a row; may grow the directory *)
    VAR c, prev, free, e, b, nc: INTEGER; ok, done: BOOLEAN;
  BEGIN
    c := dir; prev := 0; free := 0; ok := FALSE; done := FALSE;
    WHILE ~done DO
      WHILE ~ok & (c >= 2) & (c < 0FFFFFF8H) DO
        Rd(Lba(c), spc, dirb); e := 0;
        WHILE ~ok & (e < csize DIV 32) DO
          b := SYSTEM.GET8(dirb + e * 32);
          IF (b = 0) OR (b = 0E5H) THEN
            IF free = 0 THEN lba0 := Lba(c) + e * 32 DIV 512; off0 := e * 32 MOD 512 END;
            INC(free); IF free = n THEN ok := TRUE END
          ELSE free := 0
          END;
          INC(e)
        END;
        IF ~ok THEN prev := c; c := Fat(c) END
      END;
      IF ok THEN done := TRUE
      ELSE
        nc := NewCluster(prev);
        IF nc = 0 THEN done := TRUE ELSE Zero(dirb, csize); Wr(Lba(nc), spc, dirb); c := nc END
      END
    END
    RETURN ok
  END Room;

  PROCEDURE PutEntry(VAR lba, off: INTEGER);   (* the entry in ent at lba/off, then onwards *)
    VAR i, s, c: INTEGER;
  BEGIN
    Rd(lba, 1, fsec); FOR i := 0 TO 7 DO SYSTEM.PUT32(fsec + off + i * 4, SYSTEM.GET32(ent + i * 4)) END; Wr(lba, 1, fsec); fcur := -1;
    off := off + 32;
    IF off = 512 THEN
      off := 0; INC(lba); s := lba - data;
      IF s MOD spc = 0 THEN c := Fat(s DIV spc + 1); lba := Lba(c) END
    END
  END PutEntry;

  PROCEDURE DeleteEntries;   (* the entry found by Find, together with the long name *)
    VAR lba, off, k: INTEGER;
  BEGIN
    lba := gLba0; off := gOff0;
    FOR k := 1 TO gN DO
      Rd(lba, 1, fsec);
      SYSTEM.PUT8(fsec + off, 0E5H); Wr(lba, 1, fsec); fcur := -1;
      off := off + 32;
      IF off = 512 THEN off := 0; INC(lba); IF (lba - data) MOD spc = 0 THEN lba := Lba(Fat((lba - data) DIV spc + 1)) END END
    END
  END DeleteEntries;

  PROCEDURE Date(): INTEGER;   (* today's date in FAT format, from the board clock (CMOS) *)
    VAR z, l, a: INTEGER;
  BEGIN
    SYSTEM.OUT8(70H, 7); z := SYSTEM.IN8(71H); SYSTEM.OUT8(70H, 8); l := SYSTEM.IN8(71H); SYSTEM.OUT8(70H, 9); a := SYSTEM.IN8(71H);
    z := z DIV 16 * 10 + z MOD 16; l := l DIV 16 * 10 + l MOD 16; a := a DIV 16 * 10 + a MOD 16;
    IF (l < 1) OR (l > 12) OR (z < 1) THEN a := 26; l := 11; z := 30 END
    RETURN (a + 20) * 512 + l * 32 + z
  END Date;

  PROCEDURE Time(): INTEGER;   (* the time in FAT format (hours, minutes, seconds / 2), from CMOS *)
    VAR h, m, sc: INTEGER;
  BEGIN
    SYSTEM.OUT8(70H, 4); h := SYSTEM.IN8(71H); SYSTEM.OUT8(70H, 2); m := SYSTEM.IN8(71H); SYSTEM.OUT8(70H, 0); sc := SYSTEM.IN8(71H);
    h := h MOD 128; h := h DIV 16 * 10 + h MOD 16; m := m DIV 16 * 10 + m MOD 16; sc := sc DIV 16 * 10 + sc MOD 16;
    IF (h > 23) OR (m > 59) OR (sc > 59) THEN h := 0; m := 0; sc := 0 END
    RETURN h * 2048 + m * 32 + sc DIV 2
  END Time;

  PROCEDURE Entry0(dir: INTEGER; name: ARRAY OF CHAR; cl, sz, at: INTEGER): BOOLEAN;
    VAR sn: ARRAY 12 OF CHAR; t: ARRAY 13 OF CHAR; isLong, ok: BOOLEAN; n, len, k, q, p, j, ch, s, lba, off, dt: INTEGER;
  BEGIN
    isLong := Short(name, sn); n := 0; len := Length(name);
    IF isLong THEN
      k := 1; ok := FALSE;
      WHILE ~ok & (k < 10) DO
        sn[6] := "~"; sn[7] := CHR(ORD("0") + k);
        p := 0; q := 0; WHILE (q < 8) & (sn[q] # " ") DO t[p] := sn[q]; INC(p); INC(q) END;
        IF sn[8] # " " THEN t[p] := "."; INC(p); q := 8; WHILE (q < 11) & (sn[q] # " ") DO t[p] := sn[q]; INC(p); INC(q) END END;
        t[p] := 0X; ok := ~Find(dir, t, FALSE); IF ~ok THEN INC(k) END
      END;
      n := (len + 12) DIV 13
    END;
    ok := Room(dir, n + 1, lba, off);
    IF ok THEN
      s := Checksum(sn);
      FOR k := n TO 1 BY -1 DO
        Zero(ent, 32);
        IF k = n THEN SYSTEM.PUT8(ent, k + 40H) ELSE SYSTEM.PUT8(ent, k) END;
        SYSTEM.PUT8(ent + 11, 0FH); SYSTEM.PUT8(ent + 13, s);
        FOR q := 0 TO 12 DO
          j := (k - 1) * 13 + q;
          IF j < len THEN ch := ORD(name[j]) ELSIF j = len THEN ch := 0 ELSE ch := 0FFFFH END;
          SYSTEM.PUT8(ent + Lfn(q), ch MOD 256); SYSTEM.PUT8(ent + Lfn(q) + 1, ch DIV 256)
        END;
        PutEntry(lba, off)
      END;
      Zero(ent, 32);
      FOR q := 0 TO 10 DO SYSTEM.PUT8(ent + q, ORD(sn[q])) END;
      SYSTEM.PUT8(ent + 11, at); IF ~isLong THEN SYSTEM.PUT8(ent + 12, ntf) END;
      dt := Date();
      SYSTEM.PUT8(ent + 16, dt MOD 256); SYSTEM.PUT8(ent + 17, dt DIV 256);
      SYSTEM.PUT8(ent + 18, dt MOD 256); SYSTEM.PUT8(ent + 19, dt DIV 256);
      SYSTEM.PUT8(ent + 24, dt MOD 256); SYSTEM.PUT8(ent + 25, dt DIV 256);
      dt := Time();
      SYSTEM.PUT8(ent + 14, dt MOD 256); SYSTEM.PUT8(ent + 15, dt DIV 256);
      SYSTEM.PUT8(ent + 22, dt MOD 256); SYSTEM.PUT8(ent + 23, dt DIV 256);
      SYSTEM.PUT8(ent + 20, cl DIV 65536 MOD 256); SYSTEM.PUT8(ent + 21, cl DIV 1000000H MOD 256);
      SYSTEM.PUT8(ent + 26, cl MOD 256); SYSTEM.PUT8(ent + 27, cl DIV 256 MOD 256);
      SYSTEM.PUT32(ent + 28, sz);
      PutEntry(lba, off)
    END
    RETURN ok
  END Entry0;

  (* ---------- the files, for programs ---------- *)

  PROCEDURE Hb(h: INTEGER): INTEGER;   (* the buffer of file h (one cluster, max 32 KB), from m + 512 KB *)
  BEGIN RETURN m + 80000H + h * 8000H   (* 15.12.2026: was m + 48000H, so files 4.. lay on the device contexts
     (outctx = m + 68000H...): the controller wrote its ring pointers into the 5th open file (Pixipogo's build found it) *)
  END Hb;

  PROCEDURE Open*(path: ARRAY OF CHAR): INTEGER;   (* for reading; -1 if it does not exist *)
    VAR d, h, r: INTEGER; n: ARRAY 256 OF CHAR;
  BEGIN
    r := -1;
    IF mounted & Parent(path, d, n) & Find(d, n, FALSE) & ~Bit(gAt, 4) THEN
      h := 0; WHILE (h < NH) & (hMod[h] # 0) DO INC(h) END;
      IF h < NH THEN
        hMod[h] := 1; hFirst[h] := gCl; hCl[h] := gCl; hDir[h] := gSz; hPos[h] := 0;
        IF gCl # 0 THEN Rd(Lba(gCl), spc, Hb(h)) END;
        r := h
      END
    END
    RETURN r
  END Open;

  PROCEDURE Read*(h: INTEGER): INTEGER;   (* the next byte, -1 at the end *)
    VAR o, r: INTEGER;
  BEGIN
    r := -1;
    IF (h >= 0) & (h < NH) & (hMod[h] = 1) & (hPos[h] < hDir[h]) THEN
      o := hPos[h] MOD csize;
      IF (o = 0) & (hPos[h] > 0) THEN hCl[h] := Fat(hCl[h]); Rd(Lba(hCl[h]), spc, Hb(h)) END;
      INC(hPos[h]); r := SYSTEM.GET8(Hb(h) + o)
    END
    RETURN r
  END Read;

  PROCEDURE Move(d, s, n: INTEGER);   (* n bytes, by words and then the rest *)
    VAR i: INTEGER;
  BEGIN i := 0;
    WHILE i + 4 <= n DO W(d + i, R(s + i)); i := i + 4 END;
    WHILE i < n DO SYSTEM.PUT8(d + i, SYSTEM.GET8(s + i)); INC(i) END
  END Move;

  (* Toor7-86: up to n bytes from where the file is, straight to address adr; returns how many came (0 at the end).
     Whole clusters that sit one after another on the stick come in one command, through runb; the pieces at the ends go
     through the file's own buffer. At the end that buffer holds the last cluster read, as Read and Seek expect. *)
  PROCEDURE Block*(h, adr, n: INTEGER): INTEGER;
    VAR got, o, k, c: INTEGER; stale: BOOLEAN;
  BEGIN got := 0;
    IF (h >= 0) & (h < NH) & (hMod[h] = 1) THEN
      IF n > hDir[h] - hPos[h] THEN n := hDir[h] - hPos[h] END;
      stale := FALSE; k := 0;
      WHILE got < n DO
        o := hPos[h] MOD csize;
        IF (o = 0) & (hPos[h] > 0) THEN hCl[h] := Fat(hCl[h]) END;
        IF (o = 0) & (n - got >= csize) THEN
          c := hCl[h]; k := csize;
          WHILE (k + csize <= RUN) & (got + k + csize <= n) & (Fat(hCl[h]) = hCl[h] + 1) DO INC(hCl[h]); k := k + csize END;
          Rd(Lba(c), k DIV 512, runb); Move(adr + got, runb, k); stale := TRUE
        ELSE
          IF (o = 0) & (hPos[h] > 0) THEN Rd(Lba(hCl[h]), spc, Hb(h)); stale := FALSE END;
          k := csize - o; IF k > n - got THEN k := n - got END;
          Move(adr + got, Hb(h) + o, k)
        END;
        hPos[h] := hPos[h] + k; got := got + k
      END;
      IF stale THEN Move(Hb(h), runb + k - csize, csize) END
    END
    RETURN got
  END Block;

  PROCEDURE Create*(path: ARRAY OF CHAR): INTEGER;   (* a new file (replaces what exists at Close); -1 if it fails *)
    VAR d, h, r, i: INTEGER; n: ARRAY 256 OF CHAR;
  BEGIN
    r := -1;
    IF mounted & Parent(path, d, n) THEN
      h := 0; WHILE (h < NH) & (hMod[h] # 0) DO INC(h) END;
      IF h < NH THEN
        hMod[h] := 2; hDir[h] := d; i := 0; WHILE n[i] # 0X DO hName[h][i] := n[i]; INC(i) END; hName[h][i] := 0X;
        hFirst[h] := 0; hCl[h] := 0; hPos[h] := 0; r := h
      END
    END
    RETURN r
  END Create;

  PROCEDURE Write*(h, b: INTEGER);
    VAR o, c: INTEGER;
  BEGIN
    IF (h >= 0) & (h < NH) & (hMod[h] = 2) THEN
      o := hPos[h] MOD csize; c := 1;
      IF o = 0 THEN
        IF hCl[h] # 0 THEN Wr(Lba(hCl[h]), spc, Hb(h)) END;
        c := NewCluster(hCl[h]);
        IF c # 0 THEN IF hFirst[h] = 0 THEN hFirst[h] := c END; hCl[h] := c; Zero(Hb(h), csize) END
      END;
      IF c # 0 THEN SYSTEM.PUT8(Hb(h) + o, b); INC(hPos[h]) END
    END
  END Write;

  PROCEDURE Close*(h: INTEGER);
    VAR old: INTEGER; ok: BOOLEAN;
  BEGIN
    IF (h >= 0) & (h < NH) & (hMod[h] # 0) THEN
      IF hMod[h] = 2 THEN
        IF hCl[h] # 0 THEN Wr(Lba(hCl[h]), spc, Hb(h)) END;
        IF Find(hDir[h], hName[h], FALSE) & ~Bit(gAt, 4) THEN old := gCl; DeleteEntries; FreeChain(old) END;
        ok := Entry0(hDir[h], hName[h], hFirst[h], hPos[h], 20H)
      END;
      hMod[h] := 0
    END
  END Close;

  PROCEDURE Delete*(path: ARRAY OF CHAR): BOOLEAN;
    VAR d, old: INTEGER; n: ARRAY 256 OF CHAR; ok: BOOLEAN;
  BEGIN
    ok := mounted & Parent(path, d, n) & Find(d, n, FALSE) & ~Bit(gAt, 4);
    IF ok THEN old := gCl; DeleteEntries; FreeChain(old) END
    RETURN ok
  END Delete;

  PROCEDURE MakeDir*(path: ARRAY OF CHAR): BOOLEAN;
    VAR d, c, p: INTEGER; n: ARRAY 256 OF CHAR; ok: BOOLEAN; t: ARRAY 12 OF CHAR; q: INTEGER;
  BEGIN
    ok := mounted & Parent(path, d, n);
    IF ok & Find(d, n, FALSE) THEN ok := Bit(gAt, 4)
    ELSIF ok THEN
      c := NewCluster(0); ok := c # 0;
      IF ok THEN
        Zero(dirb, csize);
        t := ".          "; FOR q := 0 TO 10 DO SYSTEM.PUT8(dirb + q, ORD(t[q])) END;
        SYSTEM.PUT8(dirb + 11, 10H); SYSTEM.PUT8(dirb + 26, c MOD 256); SYSTEM.PUT8(dirb + 27, c DIV 256 MOD 256);
        SYSTEM.PUT8(dirb + 20, c DIV 65536 MOD 256); SYSTEM.PUT8(dirb + 21, c DIV 1000000H MOD 256);
        t := "..         "; FOR q := 0 TO 10 DO SYSTEM.PUT8(dirb + 32 + q, ORD(t[q])) END;
        SYSTEM.PUT8(dirb + 43, 10H); IF d = root THEN p := 0 ELSE p := d END;
        SYSTEM.PUT8(dirb + 58, p MOD 256); SYSTEM.PUT8(dirb + 59, p DIV 256 MOD 256);
        SYSTEM.PUT8(dirb + 52, p DIV 65536 MOD 256); SYSTEM.PUT8(dirb + 53, p DIV 1000000H MOD 256);
        Wr(Lba(c), spc, dirb);
        ok := Entry0(d, n, c, 0, 10H)
      END
    END
    RETURN ok
  END MakeDir;

  PROCEDURE List*(path: ARRAY OF CHAR);   (* lists the directory ("" = the root) *)
    VAR d: INTEGER; n: ARRAY 256 OF CHAR; ok: BOOLEAN;
  BEGIN
    IF mounted THEN
      IF (path[0] = 0X) THEN ok := Find(root, "", TRUE)
      ELSIF Parent(path, d, n) & Find(d, n, FALSE) & Bit(gAt, 4) THEN d := gCl; IF d = 0 THEN d := root END; ok := Find(d, "", TRUE)
      END
    END
  END List;

  (* ---------- info, directories, position ---------- *)

  PROCEDURE DirCluster(path: ARRAY OF CHAR; VAR d: INTEGER): BOOLEAN;   (* the cluster of the directory; "" = the root *)
    VAR n: ARRAY 256 OF CHAR; ok: BOOLEAN;
  BEGIN ok := mounted;
    IF ok THEN
      IF path[0] = 0X THEN d := root
      ELSE ok := Parent(path, d, n) & Find(d, n, FALSE) & Bit(gAt, 4); IF ok THEN d := gCl; IF d = 0 THEN d := root END END
      END
    END
    RETURN ok
  END DirCluster;

  PROCEDURE Info*(path: ARRAY OF CHAR; VAR sz, isDir: INTEGER): BOOLEAN;   (* does it exist? the size; dir = 1 if it is a directory *)
    VAR d: INTEGER; n: ARRAY 256 OF CHAR; ok: BOOLEAN;
  BEGIN ok := mounted; sz := 0; isDir := 0;
    IF ok THEN
      IF path[0] = 0X THEN isDir := 1
      ELSE ok := Parent(path, d, n) & Find(d, n, FALSE);
        IF ok THEN sz := gSz; IF Bit(gAt, 4) THEN isDir := 1; sz := 0 END END
      END
    END
    RETURN ok
  END Info;

  (* the k-th name in the directory (without . and ..), with its size and kind; FALSE = no more *)
  PROCEDURE Entry*(path: ARRAY OF CHAR; k: INTEGER; VAR name: ARRAY OF CHAR; VAR sz, isDir: INTEGER): BOOLEAN;
    VAR c, e, x, j, q, ch, i, f: INTEGER; hasLfn, done, found, ext: BOOLEAN; sn: ARRAY 13 OF CHAR;
  BEGIN found := FALSE;
    IF DirCluster(path, c) THEN
      hasLfn := FALSE; done := FALSE;
      WHILE ~done & (c >= 2) & (c < 0FFFFFF8H) DO
        Rd(Lba(c), spc, dirb); e := 0;
        WHILE ~done & (e < csize DIV 32) DO
          x := dirb + e * 32;
          IF SYSTEM.GET8(x) = 0 THEN done := TRUE
          ELSIF SYSTEM.GET8(x) = 0E5H THEN hasLfn := FALSE
          ELSIF SYSTEM.GET8(x + 11) = 0FH THEN
            j := (SYSTEM.GET8(x) MOD 32 - 1) * 13;
            FOR q := 0 TO 12 DO
              ch := L16(x + Lfn(q));
              IF (j >= 0) & (j + q < 255) THEN IF (ch = 0FFFFH) OR (ch = 0) THEN lfn[j + q] := 0X ELSE lfn[j + q] := CHR(ch MOD 256) END END
            END;
            IF Bit(SYSTEM.GET8(x), 6) & (j >= 0) & (j + 13 < 256) THEN lfn[j + 13] := 0X END;
            hasLfn := TRUE
          ELSIF Bit(SYSTEM.GET8(x + 11), 3) THEN hasLfn := FALSE
          ELSE
            ShortName(x, sn);
            IF sn[0] # "." THEN
              IF k = 0 THEN
                i := 0;
                IF hasLfn THEN WHILE (i < LEN(name) - 1) & (lfn[i] # 0X) DO name[i] := lfn[i]; INC(i) END
                ELSE
                  f := SYSTEM.GET8(x + 12); ext := FALSE;
                  WHILE (i < LEN(name) - 1) & (sn[i] # 0X) DO
                    IF sn[i] = "." THEN ext := TRUE END;
                    IF (sn[i] >= "A") & (sn[i] <= "Z") & (~ext & Bit(f, 3) OR ext & Bit(f, 4)) THEN name[i] := CHR(ORD(sn[i]) + 32)
                    ELSE name[i] := sn[i] END;
                    INC(i)
                  END
                END;
                name[i] := 0X;
                sz := SYSTEM.GET32(x + 28); isDir := 0; IF Bit(SYSTEM.GET8(x + 11), 4) THEN isDir := 1; sz := 0 END;
                found := TRUE; done := TRUE
              ELSE DEC(k)
              END
            END;
            hasLfn := FALSE
          END;
          INC(e)
        END;
        IF ~done THEN c := Fat(c) END
      END
    END
    RETURN found
  END Entry;

  PROCEDURE Seek*(h, p: INTEGER): INTEGER;   (* a file opened for reading: go to p; p < 0: only tell where it is *)
    VAR r, c, cc, i: INTEGER;
  BEGIN r := -1;
    IF (h >= 0) & (h < NH) & (hMod[h] # 0) THEN
      IF (hMod[h] = 1) & (p >= 0) THEN
        IF p > hDir[h] THEN p := hDir[h] END;
        IF hFirst[h] # 0 THEN
          c := p DIV csize; IF (p > 0) & (p MOD csize = 0) THEN DEC(c) END;
          cc := 0; IF hPos[h] > 0 THEN cc := (hPos[h] - 1) DIV csize END;
          IF c # cc THEN
            hCl[h] := hFirst[h]; i := 0; WHILE i < c DO hCl[h] := Fat(hCl[h]); INC(i) END;
            Rd(Lba(hCl[h]), spc, Hb(h))
          END
        END;
        hPos[h] := p
      END;
      r := hPos[h]
    END
    RETURN r
  END Seek;

  PROCEDURE Size*(h: INTEGER): INTEGER;   (* the size of the open file (written: how much was written) *)
    VAR r: INTEGER;
  BEGIN r := -1;
    IF (h >= 0) & (h < NH) THEN IF hMod[h] = 1 THEN r := hDir[h] ELSIF hMod[h] = 2 THEN r := hPos[h] END END
    RETURN r
  END Size;

  PROCEDURE FatMount(): BOOLEAN;
    VAR ok: BOOLEAN; h: INTEGER;
  BEGIN
    fsec := m + 0C000H; ent := m + 0D000H; dirb := m + 40000H; runb := m + 50000H; fcur := -1; next := 3; fsWritten := FALSE;
    Rd(0, 1, fsec);
    IF (SYSTEM.GET8(fsec + 82) = ORD("F")) & (SYSTEM.GET8(fsec + 83) = ORD("A")) THEN part := 0
    ELSE part := SYSTEM.GET32(fsec + 1C6H)
    END;
    Rd(part, 1, fsec); fcur := -1;
    spc := SYSTEM.GET8(fsec + 13); nf := SYSTEM.GET8(fsec + 16);
    fsz := SYSTEM.GET32(fsec + 36); root := SYSTEM.GET32(fsec + 44); fsinfo := L16(fsec + 48);
    fat0 := part + L16(fsec + 14); data := fat0 + nf * fsz; csize := spc * 512;
    IF spc > 0 THEN maxc := (SYSTEM.GET32(fsec + 20H) - (data - part)) DIV spc + 2 ELSE maxc := 0 END;
    IF maxc > fsz * 128 THEN maxc := fsz * 128 END;
    ok := (spc > 0) & (spc <= 64) & (fsz > 0) & (SYSTEM.GET8(fsec + 510) = 55H) & (SYSTEM.GET8(fsec + 82) = ORD("F"));
    Say("FAT32: partition at "); SayNr(part); Say(", cluster of "); SayNr(csize); Say(" bytes");
    IF ~ok THEN Say(" - NOT FAT32") END; SayLn;
    FOR h := 0 TO NH - 1 DO hMod[h] := 0 END
    RETURN ok
  END FatMount;

  (* ---------- USB: the controller and the stick ---------- *)

  PROCEDURE Start(b, s, f: INTEGER): BOOLEAN;
    VAR cl, hcs1, hcs2, hcc, sp, i, t0, x, p, ps: INTEGER; ok: BOOLEAN;
  BEGIN
    bar := And(Pci(b, s, f, 10H), -16);
    IF (And(Pci(b, s, f, 10H), 6) = 4) & (Pci(b, s, f, 14H) # 0) THEN   (* a 64-bit BAR, above 4 GB: *)
      bar := -400000H + And(Pci(b, s, f, 10H), 1FFFF0H)                (* the kernel maps it at 0FFC00000H *)
    END;
    PciWrite(b, s, f, 4, Set1(Set1(Pci(b, s, f, 4), 1), 2));
    cl := Bits(R(bar), 0, 8); op := bar + cl;
    hcs1 := R(bar + 4); hcs2 := R(bar + 8); hcc := R(bar + 10H);
    db := bar + And(R(bar + 14H), -4); rt := bar + And(R(bar + 18H), -32);
    maxp := Bits(hcs1, 24, 8); IF Bit(hcc, 2) THEN csz := 64 ELSE csz := 32 END;
    sp := Bits(hcs2, 27, 5) + Bits(hcs2, 21, 5) * 32;
    (* the handover from the BIOS (USB Legacy Support) *)
    x := bar + Bits(hcc, 16, 16) * 4;
    IF x # bar THEN
      i := 0;
      WHILE (i < 32) & (Bits(R(x), 0, 8) # 1) & (Bits(R(x), 8, 8) # 0) DO x := x + Bits(R(x), 8, 8) * 4; INC(i) END;
      IF Bits(R(x), 0, 8) = 1 THEN
        W(x, Set1(R(x), 24)); t0 := Clock.Ms();
        WHILE Bit(R(x), 16) & (Clock.Ms() - t0 < 1000) DO END;
        W(x + 4, LSL(7, 29));   (* no SMI, clear the states *)
        Say("the BIOS handed over the USB controller"); SayLn
      END
    END;
    Say("xHCI: "); SayNr(maxp); Say(" ports, scratchpad "); SayNr(sp); SayLn;
    W(op, Set0(R(op), 0)); t0 := Clock.Ms(); WHILE ~Bit(R(op + 4), 0) & (Clock.Ms() - t0 < 1000) DO END;
    W(op, Set1(R(op), 1)); t0 := Clock.Ms(); WHILE Bit(R(op), 1) & (Clock.Ms() - t0 < 1000) DO END;
    t0 := Clock.Ms(); WHILE Bit(R(op + 4), 11) & (Clock.Ms() - t0 < 1000) DO END;
    m := (SYSTEM.ADR(mem[0]) + 65535) DIV 65536 * 65536;
    FOR i := 0 TO 0E000H DIV 4 - 1 DO W(m + i * 4, 0) END;
    dcbaa := m; cmdr := m + 1000H; evr := m + 2000H; erst := m + 3000H; inctx := m + 4000H; buf := m + 7000H;
    rin := m + 9000H; rout := m + 0A000H; cbw := m + 0B000H; csw := m + 0B800H;
    ii := 0; ic := 1; oi := 0; oc := 1; tag := 1;
    ok := sp <= 47;
    IF ok THEN
      IF sp > 0 THEN FOR i := 0 TO sp - 1 DO W(m + 8000H + i * 8, m + 10000H + i * 4096); W(m + 8004H + i * 8, 0) END; W(dcbaa, m + 8000H) END;
      W(op + 38H, Bits(hcs1, 0, 8)); W(op + 30H, dcbaa); W(op + 34H, 0);
      W(op + 18H, cmdr + 1); W(op + 1CH, 0);
      W(erst, evr); W(erst + 4, 0); W(erst + 8, 64);
      W(rt + 28H, 1); W(rt + 38H, evr); W(rt + 3CH, 0); W(rt + 30H, erst); W(rt + 34H, 0);
      ci := 0; cc := 1; ei := 0; ec := 1;
      W(op, Set1(R(op), 0)); t0 := Clock.Ms(); WHILE Bit(R(op + 4), 0) & (Clock.Ms() - t0 < 1000) DO END;
      ok := ~Bit(R(op + 4), 0);
      FOR p := 1 TO maxp DO   (* power on the ports *)
        ps := R(op + 400H + 10H * (p - 1)); IF ~Bit(ps, 9) THEN W(op + 400H + 10H * (p - 1), And(ps, 0E00C3E0H) + 200H) END
      END
    END
    RETURN ok
  END Start;

  PROCEDURE Storage(slot, port, speed: INTEGER): BOOLEAN;   (* is it a stick? if so, configures it *)
    VAR tot, i, cfg, ein, eout, mpin, mpout, mx, sc, e, r: INTEGER; ok: BOOLEAN;
  BEGIN
    r := Descriptor(slot, 200H, 0, 9); tot := L16(buf + 2); IF tot > 255 THEN tot := 255 END;
    r := Descriptor(slot, 200H, 0, tot); cfg := SYSTEM.GET8(buf + 5);
    ein := 0; eout := 0; mpin := 0; mpout := 0; ok := FALSE; i := 0;
    WHILE (r = 1) & (i < tot) & (SYSTEM.GET8(buf + i) > 0) DO
      IF SYSTEM.GET8(buf + i + 1) = 4 THEN ok := (SYSTEM.GET8(buf + i + 5) = 8) & (SYSTEM.GET8(buf + i + 7) = 50H) END;
      IF ok & (SYSTEM.GET8(buf + i + 1) = 5) & (Bits(SYSTEM.GET8(buf + i + 3), 0, 2) = 2) THEN
        e := SYSTEM.GET8(buf + i + 2);
        IF e >= 80H THEN IF ein = 0 THEN ein := e MOD 16; mpin := L16(buf + i + 4) END
        ELSIF eout = 0 THEN eout := e MOD 16; mpout := L16(buf + i + 4)
        END
      END;
      i := i + SYSTEM.GET8(buf + i)
    END;
    ok := (ein # 0) & (eout # 0);
    IF ok THEN
      slotG := slot;
      r := SetConfig(slot, 9, cfg);
      dciIn := ein * 2 + 1; dciOut := eout * 2; IF dciIn > dciOut THEN mx := dciIn ELSE mx := dciOut END;
      Zero(inctx, 1000H); Zero(rin, 1000H); Zero(rout, 1000H); ii := 0; ic := 1; oi := 0; oc := 1;
      W(inctx + 4, 1 + LSL(1, dciIn) + LSL(1, dciOut));
      sc := inctx + csz; W(sc, mx * LSL(1, 27) + speed * LSL(1, 20)); W(sc + 4, port * 65536);
      e := inctx + (dciIn + 1) * csz; W(e + 4, 3 * 2 + 6 * 8 + mpin * 65536); W(e + 8, rin + 1); W(e + 16, 3072);
      e := inctx + (dciOut + 1) * csz; W(e + 4, 3 * 2 + 2 * 8 + mpout * 65536); W(e + 8, rout + 1); W(e + 16, 3072);
      r := Command(inctx, 0, 0, 12 * 1024 + slot * LSL(1, 24));
      ok := r = 1
    END
    RETURN ok
  END Storage;

  PROCEDURE Device(port, k: INTEGER): BOOLEAN;   (* an address for the device in the port; TRUE if it is a stick *)
    VAR pa, s, speed, slot, r, mps, sc, e0, t0: INTEGER; ok: BOOLEAN;
  BEGIN
    ok := FALSE;
    pa := op + 400H + 10H * (port - 1); s := R(pa);
    IF ~Bit(s, 1) THEN
      W(pa, And(s, 0E00C3E0H) + 10H);
      t0 := Clock.Ms(); WHILE ~Bit(R(pa), 21) & (Clock.Ms() - t0 < 1000) DO END;
      W(pa, And(R(pa), 0E00C3E0H) + LSL(1, 21)); Clock.Wait(20)
    END;
    s := R(pa); speed := Bits(s, 10, 4);
    IF Bit(s, 1) THEN
      r := Command(0, 0, 0, 9 * 1024); slot := Bits(evC, 24, 8);
      IF r = 1 THEN
        outctx := m + 68000H + k * 2000H; ep0r := outctx + 1000H; Zero(outctx, 2000H); e0i := 0; e0c := 1;
        IF speed = 4 THEN mps := 512 ELSIF speed = 3 THEN mps := 64 ELSE mps := 8 END;
        Zero(inctx, 1000H); sc := inctx + csz; e0 := inctx + 2 * csz;
        W(inctx + 4, 3); W(sc, LSL(1, 27) + speed * LSL(1, 20)); W(sc + 4, port * 65536);
        W(e0 + 4, 3 * 2 + 4 * 8 + mps * 65536); W(e0 + 8, ep0r + 1); W(e0 + 12, 0); W(e0 + 16, 8);
        W(dcbaa + slot * 8, outctx); W(dcbaa + slot * 8 + 4, 0);
        r := Command(inctx, 0, 0, 11 * 1024 + slot * LSL(1, 24));
        IF r = 1 THEN
          r := Descriptor(slot, 100H, 0, 18);
          Say("port "); SayNr(port); Say(": USB "); SayNr(SYSTEM.GET8(buf + 3)); Say(", class "); SayNr(SYSTEM.GET8(buf + 4));
          IF r = 1 THEN ok := Storage(slot, port, speed) END;
          IF ok THEN Say(" - stick") END; SayLn
        END
      END
    END
    RETURN ok
  END Device;

  PROCEDURE Mount*(): BOOLEAN;   (* finds the stick and the FAT32 on it *)
    VAR b, s, f, p, k: INTEGER; found: BOOLEAN;
  BEGIN
    mounted := FALSE; found := FALSE; b := 0;
    WHILE ~mounted & (b < 8) DO
      s := 0;
      WHILE ~mounted & (s < 32) DO
        f := 0;
        WHILE ~mounted & (f < 8) DO
          IF (Pci(b, s, f, 0) MOD 65536 # 0FFFFH) & (Pci(b, s, f, 8) DIV 256 MOD 1000000H = 0C0330H) THEN
            found := TRUE;
            IF Start(b, s, f) THEN
              Clock.Wait(500); k := 0; p := 1;
              WHILE ~mounted & (p <= maxp) & (k < 8) DO
                IF Bit(R(op + 400H + 10H * (p - 1)), 0) THEN
                  IF Device(p, k) & Prepare() THEN mounted := FatMount() END;
                  INC(k)
                END;
                INC(p)
              END
            END
          END;
          INC(f)
        END;
        INC(s)
      END;
      INC(b)
    END;
    IF ~found THEN Say("no xHCI USB controller"); SayLn
    ELSIF ~mounted THEN Say("no FAT32 stick found"); SayLn
    END
    RETURN mounted
  END Mount;

BEGIN
  mounted := FALSE; verbose := TRUE
END Fat8.
