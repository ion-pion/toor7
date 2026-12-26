MODULE Fat9;  (* Toor7-102 (25 dec 2026): whole disks. The free room of a large disk is counted little by little (Idle), and Room answers with what it has
     seen as soon as that is 2 GB; where the free clusters begin is kept in FSInfo, so that after a start nobody looks through what is full.
   FAT 9 (23 dec 2026, Toor7-91): Fat8, and also on the internal disk (Disk1), next to another system:
     - MountDisk looks through the partitions (GPT or MBR) for a FAT32 one with the folder TOOR7. From then on TOOR7 is the root:
       no path leads out of it, so the files of the other system (Fedora's boot files) cannot be reached, not even by mistake.
     - Nothing is written outside our partition. If the stick or the disk stops answering, we only read from then on.
     - The FAT is written once for a run of clusters, not once for each: Put writes many bytes at once (files over the network).
     - A file that did not fit or did not come to its end leaves nothing behind (Drop); closedOk says if Close did it all.
     - Names in UTF-8 (on the stick UTF-16, as everybody writes them); any number of similar long names (before: nine).
     - Dir / Next: a whole folder in one pass; Room: how much is free.
     - Toor7-92, for the shell: Append (writing goes on at the end of a file), Rename (another name, another folder), RemoveDir,
       Failed (did a written file fit?). A file that somebody writes at the end of is not deleted, renamed or replaced meanwhile.
   FAT 8 (15 dec 2026): English edition of Fat7 - files on the USB stick, from Oberon, on bare metal.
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

  IMPORT Out, Clock, SYSTEM, Disk1;

  CONST BIG = 300000;   (* 1.2 MB for the controller (below 512 KB) and the 16 file buffers (512 KB..1 MB), aligned to 64 KB *)
    NH = 16;   (* files open at once *)
    RUN = 8000H;   (* Block: at most 32 KB in one command, as much as the largest cluster *)

  VAR mem: ARRAY BIG OF INTEGER;
    bar, op, rt, db, csz, maxp, dcbaa, cmdr, evr, erst, inctx, outctx, ep0r, buf, m: INTEGER;
    ci, cc, ei, ec, e0i, e0c: INTEGER;
    evA, evS, evC: INTEGER;
    rin, rout, ii, ic, oi, oc, dciIn, dciOut, slotG, tag, cbw, csw: INTEGER;
    maxc, part, spc, nf, fsz, root, fat0, data, fsec, fcur, dirb, runb, ent, csize, fsinfo, next: INTEGER;
    hinted, cntAt, cntFree: INTEGER;   (* the hint in FSInfo; the counting: how many sectors of the FAT were seen, how many free clusters were in them *)
    gLba, gOff, gCl, gSz, gAt, gLba0, gOff0, gN, ntf: INTEGER;
    fsWritten, mounted*: BOOLEAN;
    onDisk*: BOOLEAN;      (* the internal disk, not the stick *)
    tired: BOOLEAN; patience: INTEGER;     (* Toor7-105: how many ms we wait for an answer. A cheap stick sometimes stops for some seconds while it writes: "from now on I only read" came too early *)
    err*: BOOLEAN;         (* something did not answer: from now on we only read *)
    closedOk*: BOOLEAN;    (* did the last Close (of a written file) go well? *)
    fatRoot, plen, fatb, dirAt, freeCl, gen: INTEGER; fdirty: BOOLEAN;
    lfn: ARRAY 768 OF CHAR; lu: ARRAY 272 OF INTEGER; lsum: INTEGER;   (* the long name: UTF-8, UTF-16, its checksum *)
    wCl, wE, wK, wGen: INTEGER; wPath: ARRAY 256 OF CHAR;              (* where Next is *)
    hDirty, hFail: ARRAY NH OF BOOLEAN;   (* hMod: 0 free, 1 read, 2 a new file, 3 written at its end: its entry is at hLba, hOff *)
    hLba, hOff: ARRAY NH OF INTEGER;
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

  PROCEDURE Event(): INTEGER;   (* the type of the next event, -1 if nothing comes in time *)
    VAR t, c, kind, t0: INTEGER;
  BEGIN
    kind := -1; t0 := Clock.Ms();
    WHILE (kind < 0) & (Clock.Ms() - t0 < patience) DO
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
    IF mounted & ~tired THEN patience := 20000 END;
    REPEAT t := Event() UNTIL (t = 32) OR (t < 0);
    patience := 2000; IF t < 0 THEN r := -1 ELSE r := Bits(evS, 24, 8) END; tired := (r # 1) & (r # 13)   (* once it failed, the next tries are short again *)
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

  PROCEDURE Bad(lba: INTEGER; writing: BOOLEAN);
  BEGIN
    IF ~err THEN
      err := TRUE;
      IF onDisk THEN Out.String("Fat9: the disk") ELSE Out.String("Fat9: the stick") END;
      IF writing THEN Out.String(" does not take sector ") ELSE Out.String(" does not give sector ") END;
      Out.Int(lba, 0); Out.String(": from now on I only read"); Out.Ln
    END
  END Bad;

  PROCEDURE Rd(lba, n, adr: INTEGER);
    VAR i: INTEGER; ok: BOOLEAN;
  BEGIN
    IF onDisk THEN ok := Disk1.Sectors(FALSE, lba, n, adr)
    ELSE i := 0; REPEAT ok := Sectors(FALSE, lba, n, adr) = 0; INC(i) UNTIL ok OR (i = 3) OR err
    END;
    IF ~ok THEN Zero(adr, n * 512); Bad(lba, FALSE) END
  END Rd;

  PROCEDURE Wr(lba, n, adr: INTEGER);   (* only inside our partition, and only while everything goes well *)
    VAR i: INTEGER; ok: BOOLEAN;
  BEGIN
    IF ~err THEN
      ok := (lba >= part) & (lba - part <= plen - n);
      IF ok THEN
        IF onDisk THEN ok := Disk1.Sectors(TRUE, lba, n, adr)
        ELSE i := 0; REPEAT ok := Sectors(TRUE, lba, n, adr) = 0; INC(i) UNTIL ok OR (i = 3)
        END
      END;
      IF ~ok THEN Bad(lba, TRUE) END
    END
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

  PROCEDURE FlushFat;   (* the changed piece of the FAT, in all its copies *)
    VAR k: INTEGER;
  BEGIN IF fdirty THEN FOR k := 0 TO nf - 1 DO Wr(fcur + k * fsz, 1, fatb) END; fdirty := FALSE END
  END FlushFat;

  PROCEDURE Piece(l: INTEGER);   (* sector l of the FAT comes into fatb *)
  BEGIN IF l # fcur THEN FlushFat; Rd(l, 1, fatb); fcur := l END
  END Piece;

  PROCEDURE Fat(c: INTEGER): INTEGER;
    VAR r: INTEGER;
  BEGIN r := 0FFFFFF8H;   (* a number that is not a cluster ends the chain *)
    IF (c >= 2) & (c < maxc) THEN Piece(fat0 + c DIV 128); r := SYSTEM.GET32(fatb + c MOD 128 * 4) MOD 10000000H END
    RETURN r
  END Fat;

  PROCEDURE PutFat(c, v: INTEGER);   (* it reaches the stick with FlushFat; the first time: FSInfo = "unknown" *)
    VAR a, old: INTEGER;
  BEGIN
    IF (c >= 2) & (c < maxc) THEN
      IF ~fsWritten THEN
        Rd(part + fsinfo, 1, fsec);
        IF ~err & (SYSTEM.GET32(fsec) = 41615252H) THEN SYSTEM.PUT32(fsec + 488, -1); SYSTEM.PUT32(fsec + 492, next); hinted := next; Wr(part + fsinfo, 1, fsec) END;
        fsWritten := TRUE
      END;
      Piece(fat0 + c DIV 128); a := fatb + c MOD 128 * 4; old := SYSTEM.GET32(a);
      IF freeCl >= 0 THEN
        IF (old MOD 10000000H = 0) & (v # 0) THEN DEC(freeCl) ELSIF (old MOD 10000000H # 0) & (v = 0) THEN INC(freeCl) END
      ELSIF c DIV 128 < cntAt THEN
        IF (old MOD 10000000H = 0) & (v # 0) THEN DEC(cntFree) ELSIF (old MOD 10000000H # 0) & (v = 0) THEN INC(cntFree) END
      END;
      SYSTEM.PUT32(a, ASR(old, 28) * 10000000H + v MOD 10000000H); fdirty := TRUE   (* the upper 4 bits stay as they were *)
    END
  END PutFat;

  PROCEDURE Hint;   (* where to look first after the next start; only a hint, every FAT driver looks for itself *)
  BEGIN
    IF fsWritten & ~err & (ABS(next - hinted) >= 256) THEN
      Rd(part + fsinfo, 1, fsec); IF ~err & (SYSTEM.GET32(fsec) = 41615252H) THEN SYSTEM.PUT32(fsec + 492, next); Wr(part + fsinfo, 1, fsec) END; hinted := next
    END
  END Hint;

  PROCEDURE FreeCluster(): INTEGER;
    VAR n, i, c, r: INTEGER;
  BEGIN
    n := maxc; r := 0; i := 0; IF (freeCl = 0) OR err THEN i := n END;
    WHILE (r = 0) & (i < n) DO
      c := next + i; IF c >= n THEN c := c - n + 3 END;
      IF (c >= 3) & (Fat(c) = 0) THEN r := c; next := c + 1 END;
      INC(i)
    END;
    IF (r = 0) & ~err THEN freeCl := 0 END   (* full: we do not look again until something is deleted *)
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
    WHILE (c >= 2) & (c < maxc) & ~err DO u := Fat(c); PutFat(c, 0); IF u = 0 THEN u := 0FFFFFF8H END; c := u END
  END FreeChain;

  PROCEDURE Lower(c: CHAR): CHAR;
  BEGIN IF (c >= "A") & (c <= "Z") THEN c := CHR(ORD(c) + 32) END; RETURN c
  END Lower;

  PROCEDURE LfnPos(VAR a: ARRAY OF CHAR; b: ARRAY OF CHAR): BOOLEAN;
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(a) - 1) & (i < LEN(b) - 1) & (a[i] # 0X) & (Lower(a[i]) = Lower(b[i])) DO INC(i) END
    RETURN Lower(a[i]) = Lower(b[i])
  END LfnPos;

  PROCEDURE LoadDir(c: INTEGER);   (* cluster c of a folder comes into dirb *)
  BEGIN IF dirAt # c THEN Rd(Lba(c), spc, dirb); dirAt := c; IF err THEN dirAt := -1 END END
  END LoadDir;

  PROCEDURE Changed;   (* a folder was written: what we remember about folders is old *)
  BEGIN dirAt := -1; INC(gen)
  END Changed;

  PROCEDURE LongName;   (* lu (UTF-16) -> lfn (UTF-8) *)
    VAR i, k, c, d: INTEGER;
  BEGIN i := 0; k := 0;
    WHILE (i < 260) & (lu[i] # 0) & (k < LEN(lfn) - 5) DO
      c := lu[i]; INC(i);
      IF (c >= 0D800H) & (c < 0DC00H) & (lu[i] >= 0DC00H) & (lu[i] < 0E000H) THEN c := (c - 0D800H) * 400H + lu[i] - 0DC00H + 10000H; INC(i) END;
      IF c < 80H THEN lfn[k] := CHR(c); INC(k)
      ELSE
        IF c < 800H THEN lfn[k] := CHR(0C0H + c DIV 40H); d := 1 ELSIF c < 10000H THEN lfn[k] := CHR(0E0H + c DIV 1000H); d := 2 ELSE lfn[k] := CHR(0F0H + c DIV 40000H); d := 3 END;
        INC(k);
        IF d = 3 THEN lfn[k] := CHR(80H + c DIV 1000H MOD 40H); INC(k) END;
        IF d >= 2 THEN lfn[k] := CHR(80H + c DIV 40H MOD 40H); INC(k) END;
        lfn[k] := CHR(80H + c MOD 40H); INC(k)
      END
    END;
    lfn[k] := 0X
  END LongName;

  PROCEDURE Units(s: ARRAY OF CHAR): INTEGER;   (* s (UTF-8) -> lu (UTF-16); how many, at most 255; a broken letter becomes "_" *)
    VAR i, n, c, d, j: INTEGER; ok: BOOLEAN;
  BEGIN i := 0; n := 0;
    WHILE (i < LEN(s)) & (s[i] # 0X) & (n < 254) DO
      c := ORD(s[i]); INC(i); d := 0;
      IF c >= 0F0H THEN c := c MOD 8; d := 3 ELSIF c >= 0E0H THEN c := c MOD 10H; d := 2 ELSIF c >= 0C0H THEN c := c MOD 20H; d := 1 ELSIF c >= 80H THEN c := ORD("_") END;
      ok := TRUE; j := 0;
      WHILE ok & (j < d) DO
        ok := (i < LEN(s)); IF ok THEN ok := (ORD(s[i]) >= 80H) & (ORD(s[i]) < 0C0H) END;
        IF ok THEN c := c * 40H + ORD(s[i]) MOD 40H; INC(i) END; INC(j)
      END;
      IF ~ok OR (c < 20H) OR (c >= 0D800H) & (c < 0E000H) OR (c >= 110000H) THEN c := ORD("_") END;
      IF c >= 10000H THEN c := c - 10000H; lu[n] := 0D800H + c DIV 400H; lu[n + 1] := 0DC00H + c MOD 400H; n := n + 2 ELSE lu[n] := c; INC(n) END
    END;
    lu[n] := 0
    RETURN n
  END Units;

  PROCEDURE Lfn(q: INTEGER): INTEGER;   (* the place of letter q (0..12) in a long-name entry *)
    VAR o: INTEGER;
  BEGIN IF q < 5 THEN o := 1 + 2 * q ELSIF q < 11 THEN o := 14 + 2 * (q - 5) ELSE o := 28 + 2 * (q - 11) END
    RETURN o
  END Lfn;

  PROCEDURE LongPart(x: INTEGER);   (* a long-name entry goes into lu *)
    VAR k, q, ch: INTEGER;
  BEGIN
    k := (SYSTEM.GET8(x) MOD 32 - 1) * 13;
    IF Bit(SYSTEM.GET8(x), 6) THEN lsum := SYSTEM.GET8(x + 13); IF (k >= 0) & (k + 13 < LEN(lu)) THEN lu[k + 13] := 0 END END;
    FOR q := 0 TO 12 DO
      ch := L16(x + Lfn(q));
      IF (k >= 0) & (k + q < 260) THEN IF ch = 0FFFFH THEN lu[k + q] := 0 ELSE lu[k + q] := ch END END
    END
  END LongPart;

  PROCEDURE Belongs(x: INTEGER): BOOLEAN;   (* does the long name belong to the short entry x? (the checksum) *)
    VAR s, i: INTEGER;
  BEGIN s := 0; FOR i := 0 TO 10 DO s := (s MOD 2 * 128 + s DIV 2 + SYSTEM.GET8(x + i)) MOD 256 END
    RETURN s = lsum
  END Belongs;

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
    VAR c, e, x, nl, l0, o0: INTEGER; hasLfn, done, found: BOOLEAN; sn: ARRAY 13 OF CHAR;
  BEGIN
    c := dir; hasLfn := FALSE; done := FALSE; found := FALSE; nl := 0; l0 := 0; o0 := 0;
    WHILE ~done & (c >= 2) & (c < maxc) DO
      LoadDir(c); e := 0;
      WHILE ~done & (e < csize DIV 32) DO
        x := dirb + e * 32;
        IF SYSTEM.GET8(x) = 0 THEN done := TRUE
        ELSIF SYSTEM.GET8(x) = 0E5H THEN hasLfn := FALSE; nl := 0
        ELSIF SYSTEM.GET8(x + 11) = 0FH THEN
          LongPart(x);
          IF Bit(SYSTEM.GET8(x), 6) THEN
            l0 := Lba(c) + e * 32 DIV 512; o0 := e * 32 MOD 512; nl := 0
          END;
          INC(nl); hasLfn := TRUE
        ELSIF Bit(SYSTEM.GET8(x + 11), 3) THEN hasLfn := FALSE; nl := 0
        ELSE
          ShortName(x, sn); hasLfn := hasLfn & Belongs(x); IF hasLfn THEN LongName END;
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

  PROCEDURE Plain(c: CHAR): BOOLEAN;   (* may c stand in a short name? *)
  BEGIN RETURN (c >= "0") & (c <= "9") OR (c >= "A") & (c <= "Z") OR (c >= "a") & (c <= "z") OR (c = "_") OR (c = "-") OR (c = "~")
      OR (c = "!") OR (c = "#") OR (c = "$") OR (c = "%") OR (c = "&") OR (c = "(") OR (c = ")") OR (c = "@") OR (c = "^") OR (c = "{") OR (c = "}") OR (c = 27X) OR (c = 60X)
  END Plain;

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
        IF ~Plain(c) THEN c := "_"; isLong := TRUE END;
        IF (c >= "a") & (c <= "z") THEN c := CHR(ORD(c) - 32); bm := TRUE ELSIF (c >= "A") & (c <= "Z") THEN bM := TRUE END;
        sn[p] := c; INC(p)
      END
    END;
    IF dot >= 0 THEN
      p := 8; i := dot + 1;
      WHILE (i < len) & (p < 11) DO
        c := n[i]; IF ~Plain(c) THEN c := "_"; isLong := TRUE END;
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

  PROCEDURE Place(dir, n: INTEGER; VAR lba0, off0: INTEGER): BOOLEAN;   (* n free entries in a row; may grow the directory *)
    VAR c, prev, free, e, b, nc: INTEGER; ok, done: BOOLEAN;
  BEGIN
    c := dir; prev := 0; free := 0; ok := FALSE; done := FALSE;
    WHILE ~done DO
      WHILE ~ok & (c >= 2) & (c < maxc) DO
        LoadDir(c); e := 0;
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
        IF nc = 0 THEN done := TRUE ELSE Zero(dirb, csize); Wr(Lba(nc), spc, dirb); dirAt := nc; c := nc END
      END
    END
    RETURN ok
  END Place;

  PROCEDURE PutEntry(VAR lba, off: INTEGER);   (* the entry in ent at lba/off, then onwards *)
    VAR i, s, c: INTEGER;
  BEGIN
    Rd(lba, 1, fsec); FOR i := 0 TO 7 DO SYSTEM.PUT32(fsec + off + i * 4, SYSTEM.GET32(ent + i * 4)) END; Wr(lba, 1, fsec); Changed;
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
      SYSTEM.PUT8(fsec + off, 0E5H); Wr(lba, 1, fsec); Changed;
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
    VAR sn: ARRAY 12 OF CHAR; t: ARRAY 13 OF CHAR; base: ARRAY 8 OF CHAR; isLong, ok: BOOLEAN; h, n, len, k, q, p, j, ch, s, lba, off, dt: INTEGER;
  BEGIN
    isLong := Short(name, sn); n := 0; h := 0;
    IF isLong THEN   (* NAME~1 .. NAME~4, then two letters, four digits made from the long name, and ~1 .. ~9 *)
      k := 1; ok := FALSE;
      FOR q := 0 TO Length(name) - 1 DO h := (h * 31 + ORD(name[q])) MOD 1000003 END;
      FOR q := 0 TO 7 DO base[q] := sn[q] END;
      WHILE ~ok & (k < 400) DO
        FOR q := 0 TO 7 DO sn[q] := base[q] END;
        IF k <= 4 THEN p := 0; WHILE (p < 6) & (sn[p] # " ") DO INC(p) END; sn[p] := "~"; sn[p + 1] := CHR(ORD("0") + k); FOR q := p + 2 TO 7 DO sn[q] := " " END
        ELSE
          IF sn[0] = " " THEN sn[0] := "_" END; IF sn[1] = " " THEN sn[1] := "_" END; j := (h + k DIV 9 * 7919) MOD 10000;
          sn[2] := CHR(ORD("0") + j DIV 1000); sn[3] := CHR(ORD("0") + j DIV 100 MOD 10); sn[4] := CHR(ORD("0") + j DIV 10 MOD 10); sn[5] := CHR(ORD("0") + j MOD 10);
          sn[6] := "~"; sn[7] := CHR(ORD("1") + k MOD 9)
        END;
        p := 0; q := 0; WHILE (q < 8) & (sn[q] # " ") DO t[p] := sn[q]; INC(p); INC(q) END;
        IF sn[8] # " " THEN t[p] := "."; INC(p); q := 8; WHILE (q < 11) & (sn[q] # " ") DO t[p] := sn[q]; INC(p); INC(q) END END;
        t[p] := 0X; ok := ~Find(dir, t, FALSE); IF ~ok THEN INC(k) END
      END;
      len := Units(name); n := (len + 12) DIV 13
    END;
    ok := Place(dir, n + 1, lba, off);
    IF ok THEN
      s := Checksum(sn);
      FOR k := n TO 1 BY -1 DO
        Zero(ent, 32);
        IF k = n THEN SYSTEM.PUT8(ent, k + 40H) ELSE SYSTEM.PUT8(ent, k) END;
        SYSTEM.PUT8(ent + 11, 0FH); SYSTEM.PUT8(ent + 13, s);
        FOR q := 0 TO 12 DO
          j := (k - 1) * 13 + q;
          IF j < len THEN ch := lu[j] ELSIF j = len THEN ch := 0 ELSE ch := 0FFFFH END;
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
    RETURN ok & ~err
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
        IF (gCl < 2) OR (gCl >= maxc) OR (gSz < 0) THEN hDir[h] := 0 END;   (* (a file above 2 GB does not open) *)
        IF hDir[h] > 0 THEN Rd(Lba(gCl), spc, Hb(h)) END;
        r := h
      END
    END
    RETURN r
  END Open;

  PROCEDURE Follow(h: INTEGER): BOOLEAN;   (* the next cluster of file h; a chain that breaks ends the file here *)
    VAR c: INTEGER;
  BEGIN c := Fat(hCl[h]);
    IF (c >= 2) & (c < maxc) THEN hCl[h] := c ELSE c := 0; hDir[h] := hPos[h] END
    RETURN c # 0
  END Follow;

  PROCEDURE Read*(h: INTEGER): INTEGER;   (* the next byte, -1 at the end *)
    VAR o, r: INTEGER;
  BEGIN
    r := -1;
    IF (h >= 0) & (h < NH) & (hMod[h] = 1) & (hPos[h] < hDir[h]) THEN
      o := hPos[h] MOD csize;
      IF (o = 0) & (hPos[h] > 0) & Follow(h) THEN Rd(Lba(hCl[h]), spc, Hb(h)) END;
      IF hPos[h] < hDir[h] THEN INC(hPos[h]); r := SYSTEM.GET8(Hb(h) + o) END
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
        IF (o = 0) & (hPos[h] > 0) THEN IF ~Follow(h) THEN n := got END END;
        IF got = n THEN   (* the chain broke *) IF stale THEN Move(Hb(h), runb + k - csize, csize); stale := FALSE END; k := 0
        ELSIF (o = 0) & (n - got >= csize) THEN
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
        hFirst[h] := 0; hCl[h] := 0; hPos[h] := 0; hDirty[h] := FALSE; hFail[h] := FALSE; r := h
      END
    END
    RETURN r
  END Create;

  PROCEDURE Held(lba, off: INTEGER): BOOLEAN;   (* does somebody write at the end of the file with this entry? *)
    VAR h: INTEGER; r: BOOLEAN;
  BEGIN r := FALSE; FOR h := 0 TO NH - 1 DO IF (hMod[h] = 3) & (hLba[h] = lba) & (hOff[h] = off) THEN r := TRUE END END
    RETURN r
  END Held;

  PROCEDURE Append*(path: ARRAY OF CHAR): INTEGER;   (* to write at the end of a file (a new one, if there is none); -1 if it fails *)
    VAR d, h, r, c, i, k: INTEGER; n: ARRAY 256 OF CHAR;
  BEGIN
    r := -1;
    IF mounted & ~err & Parent(path, d, n) THEN
      IF ~Find(d, n, FALSE) THEN r := Create(path)
      ELSIF ~Bit(gAt, 4) & (gSz >= 0) & ~Held(gLba, gOff) THEN
        h := 0; WHILE (h < NH) & (hMod[h] # 0) DO INC(h) END;
        IF h < NH THEN
          hDir[h] := d; i := 0; WHILE n[i] # 0X DO hName[h][i] := n[i]; INC(i) END; hName[h][i] := 0X;
          hLba[h] := gLba; hOff[h] := gOff; hFirst[h] := 0; hCl[h] := 0; hPos[h] := gSz; hDirty[h] := FALSE; hFail[h] := FALSE; c := gCl; k := 0;
          IF gSz > 0 THEN   (* the last cluster that has something in it, into the buffer *)
            hFirst[h] := c; i := (gSz - 1) DIV csize; WHILE (k < i) & (c >= 2) & (c < maxc) DO c := Fat(c); INC(k) END;
            IF (c >= 2) & (c < maxc) THEN hCl[h] := c; Rd(Lba(c), spc, Hb(h)) ELSE k := -1 END
          END;
          IF (k >= 0) & ~err THEN hMod[h] := 3; r := h END
        END
      END
    END
    RETURN r
  END Append;

  PROCEDURE Spill(h: INTEGER);   (* the file's own buffer onto the stick *)
  BEGIN IF hDirty[h] & (hCl[h] # 0) THEN Wr(Lba(hCl[h]), spc, Hb(h)) END; hDirty[h] := FALSE
  END Spill;

  PROCEDURE Grow(h: INTEGER): BOOLEAN;   (* one more cluster for file h *)
    VAR c: INTEGER;
  BEGIN
    c := 0; IF hPos[h] < 7FF00000H THEN c := NewCluster(hCl[h]) END;   (* files up to 2 GB *)
    IF c = 0 THEN hFail[h] := TRUE ELSE IF hFirst[h] = 0 THEN hFirst[h] := c END; hCl[h] := c END
    RETURN c # 0
  END Grow;

  PROCEDURE Write*(h, b: INTEGER);
    VAR o: INTEGER;
  BEGIN
    IF (h >= 0) & (h < NH) & (hMod[h] >= 2) & ~hFail[h] THEN
      o := hPos[h] MOD csize;
      IF o = 0 THEN Spill(h); IF Grow(h) THEN Zero(Hb(h), csize) END END;
      IF ~hFail[h] THEN SYSTEM.PUT8(Hb(h) + o, b); hDirty[h] := TRUE; INC(hPos[h]) END
    END
  END Write;

  PROCEDURE Put*(h, adr, n: INTEGER): BOOLEAN;   (* n bytes from adr; whole clusters that sit one after another go in one command *)
    VAR o, k, first, last: INTEGER;
  BEGIN
    IF (h < 0) OR (h >= NH) THEN n := -1 ELSIF hMod[h] < 2 THEN n := -1 END;
    WHILE (n > 0) & ~hFail[h] & ~err DO
      o := hPos[h] MOD csize;
      IF (o = 0) & (n >= csize) THEN
        Spill(h);
        IF Grow(h) THEN
          first := hCl[h]; last := first; k := csize;
          WHILE (k + csize <= RUN) & (k + csize <= n) & (hCl[h] = last) & ~hFail[h] DO
            IF Grow(h) THEN IF hCl[h] = last + 1 THEN last := hCl[h]; k := k + csize END END
          END;
          Move(runb, adr, k); Wr(Lba(first), k DIV 512, runb); hPos[h] := hPos[h] + k; adr := adr + k; n := n - k;
          IF ~hFail[h] & (hCl[h] # last) THEN   (* the last one taken is elsewhere: it gets the next cluster of bytes *)
            Move(runb, adr, csize); Wr(Lba(hCl[h]), spc, runb); hPos[h] := hPos[h] + csize; adr := adr + csize; n := n - csize
          END
        END
      ELSE
        IF o = 0 THEN Spill(h); IF Grow(h) THEN Zero(Hb(h), csize) END END;
        IF ~hFail[h] THEN
          k := csize - o; IF k > n THEN k := n END;
          Move(Hb(h) + o, adr, k); hDirty[h] := TRUE; hPos[h] := hPos[h] + k; adr := adr + k; n := n - k
        END
      END
    END
    RETURN n = 0
  END Put;

  PROCEDURE Failed*(h: INTEGER): BOOLEAN;   (* no room, or the stick does not answer: the last bytes written to h are not there *)
  BEGIN RETURN err OR (h < 0) OR (h >= NH) OR hFail[h]
  END Failed;

  PROCEDURE SetEntry(lba, off, cl, sz: INTEGER);   (* the entry there: another first cluster, another size, the time of now *)
    VAR t: INTEGER;
  BEGIN
    Rd(lba, 1, fsec);
    SYSTEM.PUT8(fsec + off + 20, cl DIV 65536 MOD 256); SYSTEM.PUT8(fsec + off + 21, cl DIV 1000000H MOD 256);
    SYSTEM.PUT8(fsec + off + 26, cl MOD 256); SYSTEM.PUT8(fsec + off + 27, cl DIV 256 MOD 256); SYSTEM.PUT32(fsec + off + 28, sz);
    t := Date(); SYSTEM.PUT8(fsec + off + 18, t MOD 256); SYSTEM.PUT8(fsec + off + 19, t DIV 256); SYSTEM.PUT8(fsec + off + 24, t MOD 256); SYSTEM.PUT8(fsec + off + 25, t DIV 256);
    t := Time(); SYSTEM.PUT8(fsec + off + 22, t MOD 256); SYSTEM.PUT8(fsec + off + 23, t DIV 256);
    IF ~err THEN Wr(lba, 1, fsec) END; Changed
  END SetEntry;

  PROCEDURE CloseEnd(h: INTEGER): BOOLEAN;   (* it grew: first the data and the FAT, then the size in its entry *)
    VAR old: INTEGER;
  BEGIN
    Spill(h); FlushFat; old := 0;
    IF ~err THEN
      Rd(hLba[h], 1, fsec); old := L16(fsec + hOff[h] + 20) * 65536 + L16(fsec + hOff[h] + 26);
      SetEntry(hLba[h], hOff[h], hFirst[h], hPos[h]); IF old # hFirst[h] THEN FreeChain(old) END   (* (an empty file that had a cluster) *)
    END;
    FlushFat
    RETURN ~hFail[h] & ~err
  END CloseEnd;

  PROCEDURE Drop*(h: INTEGER);   (* a written file that is not wanted after all: nothing of it stays *)
  BEGIN
    IF (h >= 0) & (h < NH) & (hMod[h] # 0) THEN
      IF hMod[h] = 2 THEN FreeChain(hFirst[h]); FlushFat ELSIF hMod[h] = 3 THEN closedOk := CloseEnd(h) END; hMod[h] := 0
    END
  END Drop;

  PROCEDURE Close*(h: INTEGER);
    VAR old: INTEGER; ok: BOOLEAN;
  BEGIN
    IF (h >= 0) & (h < NH) & (hMod[h] # 0) THEN
      IF hMod[h] = 2 THEN
        Spill(h); FlushFat; ok := ~hFail[h] & ~err; old := 0;
        IF ok & Find(hDir[h], hName[h], FALSE) THEN
          IF Bit(gAt, 4) OR Held(gLba, gOff) THEN ok := FALSE ELSE old := gCl; DeleteEntries; FreeChain(old) END
        END;
        IF ok THEN ok := Entry0(hDir[h], hName[h], hFirst[h], hPos[h], 20H) END;
        IF ~ok THEN FreeChain(hFirst[h]) END;
        FlushFat; Hint; IF onDisk THEN ok := Disk1.Flush() & ok END;
        closedOk := ok & ~err;
        IF ~closedOk THEN Out.String("Fat9: could not write "); Out.String(hName[h]); Out.Ln END
      ELSIF hMod[h] = 3 THEN
        ok := CloseEnd(h); Hint; IF onDisk THEN ok := Disk1.Flush() & ok END; closedOk := ok & ~err;
        IF ~closedOk THEN Out.String("Fat9: could not write to the end of "); Out.String(hName[h]); Out.Ln END
      END;
      hMod[h] := 0
    END
  END Close;

  PROCEDURE Delete*(path: ARRAY OF CHAR): BOOLEAN;
    VAR d, old: INTEGER; n: ARRAY 256 OF CHAR; ok: BOOLEAN;
  BEGIN
    ok := mounted & Parent(path, d, n) & Find(d, n, FALSE) & ~Bit(gAt, 4) & ~Held(gLba, gOff);
    IF ok THEN old := gCl; DeleteEntries; FreeChain(old); FlushFat; IF onDisk THEN ok := Disk1.Flush() END END
    RETURN ok & ~err
  END Delete;

  PROCEDURE MakeDir*(path: ARRAY OF CHAR): BOOLEAN;
    VAR d, c, p: INTEGER; n: ARRAY 256 OF CHAR; ok: BOOLEAN; t: ARRAY 12 OF CHAR; q: INTEGER;
  BEGIN
    ok := mounted & Parent(path, d, n);
    IF ok & Find(d, n, FALSE) THEN ok := Bit(gAt, 4)
    ELSIF ok THEN
      c := NewCluster(0); ok := c # 0;
      IF ok THEN
        Zero(dirb, csize); dirAt := -1;
        t := ".          "; FOR q := 0 TO 10 DO SYSTEM.PUT8(dirb + q, ORD(t[q])) END;
        SYSTEM.PUT8(dirb + 11, 10H); SYSTEM.PUT8(dirb + 26, c MOD 256); SYSTEM.PUT8(dirb + 27, c DIV 256 MOD 256);
        SYSTEM.PUT8(dirb + 20, c DIV 65536 MOD 256); SYSTEM.PUT8(dirb + 21, c DIV 1000000H MOD 256);
        t := "..         "; FOR q := 0 TO 10 DO SYSTEM.PUT8(dirb + 32 + q, ORD(t[q])) END;
        SYSTEM.PUT8(dirb + 43, 10H); IF d = fatRoot THEN p := 0 ELSE p := d END;
        SYSTEM.PUT8(dirb + 58, p MOD 256); SYSTEM.PUT8(dirb + 59, p DIV 256 MOD 256);
        SYSTEM.PUT8(dirb + 52, p DIV 65536 MOD 256); SYSTEM.PUT8(dirb + 53, p DIV 1000000H MOD 256);
        Wr(Lba(c), spc, dirb); Changed; FlushFat;   (* the FAT first: a break here leaves no name that leads to a free cluster *)
        ok := Entry0(d, n, c, 0, 10H); IF ~ok THEN FreeChain(c) END; FlushFat; IF onDisk THEN ok := Disk1.Flush() & ok END
      END
    END
    RETURN ok
  END MakeDir;

  PROCEDURE Under(c, top: INTEGER): BOOLEAN;   (* is folder c the folder top, or somewhere in it? (goes up through "..", as far as our root) *)
    VAR r: BOOLEAN; k: INTEGER;
  BEGIN r := FALSE; k := 0;
    WHILE ~r & (c >= 2) & (c < maxc) & (c # root) & ~err DO
      r := (c = top) OR (k = 200); INC(k);   (* (200 folders deep: something is wrong, we say yes and nothing moves) *)
      IF ~r THEN Rd(Lba(c), 1, fsec); c := L16(fsec + 32 + 20) * 65536 + L16(fsec + 32 + 26) END
    END
    RETURN r OR err
  END Under;

  PROCEDURE DotName(n: ARRAY OF CHAR): BOOLEAN;   (* "." and "..": the folder itself and the one above are not names *)
  BEGIN RETURN (n[0] = ".") & ((n[1] = 0X) OR (n[1] = ".") & (n[2] = 0X))
  END DotName;

  (* another name, another folder: the data stays where it is; a file that has the new name already is replaced.
     The order: first the new entry is there, then the old one goes, then what was replaced is freed - a break in between loses nothing *)
  PROCEDURE Rename*(old, new: ARRAY OF CHAR): BOOLEAN;
    VAR d1, d2, cl, sz, at, l, o, l0, o0, k0, x: INTEGER; n1, n2: ARRAY 256 OF CHAR; ok, over: BOOLEAN;
  BEGIN
    ok := mounted & ~err & Parent(old, d1, n1) & ~DotName(n1) & Find(d1, n1, FALSE) & ~Held(gLba, gOff);
    IF ok THEN
      cl := gCl; sz := gSz; at := gAt; l := gLba; o := gOff; l0 := gLba0; o0 := gOff0; k0 := gN;
      ok := Parent(new, d2, n2) & ~DotName(n2); x := 0; over := FALSE;
      IF ok & Bit(at, 4) THEN ok := (cl >= 2) & ~Under(d2, cl) END;   (* a folder does not go inside itself *)
      IF ok & Find(d2, n2, FALSE) & ((gLba # l) OR (gOff # o)) THEN   (* (the same entry: only big and small letters change) *)
        IF Bit(gAt, 4) OR Bit(at, 4) OR Held(gLba, gOff) THEN ok := FALSE ELSE over := TRUE; x := gCl; SetEntry(gLba, gOff, cl, sz) END
      END;
      IF ok & ~over THEN ok := Entry0(d2, n2, cl, sz, at) END;
      IF ok & ~err THEN
        FlushFat; gLba0 := l0; gOff0 := o0; gN := k0; DeleteEntries; IF over THEN FreeChain(x) END;
        IF Bit(at, 4) & (d1 # d2) THEN   (* its ".." is another one now *)
          IF d2 = fatRoot THEN x := 0 ELSE x := d2 END;
          Rd(Lba(cl), 1, fsec);
          SYSTEM.PUT8(fsec + 32 + 20, x DIV 65536 MOD 256); SYSTEM.PUT8(fsec + 32 + 21, x DIV 1000000H MOD 256);
          SYSTEM.PUT8(fsec + 32 + 26, x MOD 256); SYSTEM.PUT8(fsec + 32 + 27, x DIV 256 MOD 256);
          IF ~err THEN Wr(Lba(cl), 1, fsec) END; Changed
        END
      END;
      FlushFat; IF onDisk THEN ok := Disk1.Flush() & ok END
    END
    RETURN ok & ~err
  END Rename;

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

  PROCEDURE Dir*(path: ARRAY OF CHAR): BOOLEAN;   (* Next goes through this folder from the start *)
    VAR i: INTEGER; ok: BOOLEAN;
  BEGIN
    ok := DirCluster(path, wCl); wE := 0; wK := 0; wGen := gen;
    i := 0; WHILE (i < 255) & (i < LEN(path)) & (path[i] # 0X) DO wPath[i] := path[i]; INC(i) END; wPath[i] := 0X;
    IF ~ok THEN wCl := 0; wGen := gen - 1 END
    RETURN ok
  END Dir;

  PROCEDURE Next*(VAR name: ARRAY OF CHAR; VAR sz, isDir: INTEGER): BOOLEAN;   (* the next name (without . and ..); FALSE = no more *)
    VAR x, i, f: INTEGER; hasLfn, found, ext: BOOLEAN; sn: ARRAY 13 OF CHAR;
  BEGIN found := FALSE; hasLfn := FALSE;
    WHILE ~found & (wCl >= 2) & (wCl < maxc) DO
      LoadDir(wCl);
      WHILE ~found & (wE < csize DIV 32) DO
        x := dirb + wE * 32; INC(wE);
        IF SYSTEM.GET8(x) = 0 THEN wCl := 0; wE := csize
        ELSIF SYSTEM.GET8(x) = 0E5H THEN hasLfn := FALSE
        ELSIF SYSTEM.GET8(x + 11) = 0FH THEN LongPart(x); hasLfn := TRUE
        ELSIF Bit(SYSTEM.GET8(x + 11), 3) THEN hasLfn := FALSE
        ELSE
          ShortName(x, sn);
          IF sn[0] # "." THEN
            hasLfn := hasLfn & Belongs(x); i := 0;
            IF hasLfn THEN LongName; WHILE (i < LEN(name) - 1) & (lfn[i] # 0X) DO name[i] := lfn[i]; INC(i) END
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
            found := TRUE; INC(wK)
          END;
          hasLfn := FALSE
        END
      END;
      IF ~found & (wCl # 0) THEN wCl := Fat(wCl); wE := 0 END
    END
    RETURN found
  END Next;

  (* the k-th name in the directory, with its size and kind; FALSE = no more. Asked one after another, each costs one step *)
  PROCEDURE Entry*(path: ARRAY OF CHAR; k: INTEGER; VAR name: ARRAY OF CHAR; VAR sz, isDir: INTEGER): BOOLEAN;
    VAR i: INTEGER; ok: BOOLEAN;
  BEGIN
    i := 0; WHILE (i < 255) & (i < LEN(path) - 1) & (path[i] # 0X) & (path[i] = wPath[i]) DO INC(i) END;
    ok := mounted & (path[i] = wPath[i]) & (wGen = gen) & (wK = k) & (k > 0);
    IF ~ok THEN ok := Dir(path); i := 0; WHILE ok & (i < k) DO ok := Next(name, sz, isDir); INC(i) END END;
    IF ok THEN ok := Next(name, sz, isDir) END
    RETURN ok
  END Entry;

  PROCEDURE RemoveDir*(path: ARRAY OF CHAR): BOOLEAN;   (* only an empty folder, in which nobody is writing a file *)
    VAR d, c, sz, ds, h: INTEGER; n: ARRAY 256 OF CHAR; ok: BOOLEAN;
  BEGIN
    ok := mounted & ~err & DirCluster(path, c) & (c # root) & ~Entry(path, 0, n, sz, ds) & Parent(path, d, n) & ~DotName(n) & Find(d, n, FALSE) & Bit(gAt, 4) & (gCl = c);
    FOR h := 0 TO NH - 1 DO IF (hMod[h] >= 2) & (hDir[h] = c) THEN ok := FALSE END END;
    IF ok & ~err THEN DeleteEntries; FreeChain(c); wCl := 0; FlushFat; IF onDisk THEN ok := Disk1.Flush() END END
    RETURN ok & ~err
  END RemoveDir;

  PROCEDURE CountMore;   (* 64 sectors of the FAT *)
    VAR k, i, c, max: INTEGER;
  BEGIN
    FlushFat; k := fsz - cntAt; IF k > 64 THEN k := 64 END; Rd(fat0 + cntAt, k, runb); c := cntAt * 128; max := maxc;
    FOR i := 0 TO k * 128 - 1 DO IF (c + i >= 2) & (c + i < max) THEN IF SYSTEM.GET32(runb + i * 4) MOD 10000000H = 0 THEN INC(cntFree) END END END;
    cntAt := cntAt + k; IF err THEN freeCl := 0 ELSIF (cntAt >= fsz) OR (cntAt * 128 >= max) THEN freeCl := cntFree END
  END CountMore;

  PROCEDURE Kb(c: INTEGER): INTEGER;   (* clusters -> KB *)
    VAR l: INTEGER;
  BEGIN IF csize >= 1024 THEN l := c * (csize DIV 1024) ELSE l := c DIV 2 END
    RETURN l
  END Kb;

  PROCEDURE Room*(): INTEGER;   (* how much is free, in KB; counted once, then kept. On a large disk that is still being counted: at least so much *)
    VAR l: INTEGER;
  BEGIN l := 0;
    IF mounted THEN
      WHILE (freeCl < 0) & (Kb(cntFree) < 2097152) DO CountMore END;
      IF freeCl >= 0 THEN l := Kb(freeCl) ELSE l := Kb(cntFree) END
    END
    RETURN l
  END Room;

  PROCEDURE Idle*;   (* now and then, when nothing else is to be done *)
  BEGIN IF mounted & ~err & (freeCl < 0) THEN CountMore; IF onDisk & (freeCl < 0) THEN CountMore END END
  END Idle;

  PROCEDURE Seek*(h, p: INTEGER): INTEGER;   (* a file opened for reading: go to p; p < 0: only tell where it is *)
    VAR r, c, cc, i, d: INTEGER;
  BEGIN r := -1;
    IF (h >= 0) & (h < NH) & (hMod[h] # 0) THEN
      IF (hMod[h] = 1) & (p >= 0) THEN
        IF p > hDir[h] THEN p := hDir[h] END;
        IF hDir[h] > 0 THEN
          c := p DIV csize; IF (p > 0) & (p MOD csize = 0) THEN DEC(c) END;
          cc := 0; IF hPos[h] > 0 THEN cc := (hPos[h] - 1) DIV csize END;
          IF c # cc THEN
            hCl[h] := hFirst[h]; i := 0;
            WHILE i < c DO
              d := Fat(hCl[h]); INC(i); IF (d >= 2) & (d < maxc) THEN hCl[h] := d ELSE hDir[h] := i * csize; p := hDir[h]; i := c END   (* the chain breaks here *)
            END;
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
    IF (h >= 0) & (h < NH) THEN IF hMod[h] = 1 THEN r := hDir[h] ELSIF hMod[h] >= 2 THEN r := hPos[h] END END
    RETURN r
  END Size;

  PROCEDURE Memory;   (* the work memory, aligned to 64 KB, and the pieces of it that the files use *)
  BEGIN
    m := (SYSTEM.ADR(mem[0]) + 65535) DIV 65536 * 65536;
    fsec := m + 0C000H; ent := m + 0D000H; dirb := m + 40000H; runb := m + 50000H; fatb := m + 58000H
  END Memory;

  PROCEDURE FatAt(p, max: INTEGER): BOOLEAN;   (* a FAT32 that starts at sector p and has at most max sectors? *)
    VAR ok: BOOLEAN; h, tot: INTEGER;
  BEGIN
    part := p; plen := 0; fcur := -1; fdirty := FALSE; next := 3; fsWritten := FALSE; dirAt := -1; freeCl := -1; INC(gen); maxc := 0;
    Rd(p, 1, fsec);
    ok := ~err & (SYSTEM.GET8(fsec + 510) = 55H) & (SYSTEM.GET8(fsec + 511) = 0AAH) & (SYSTEM.GET8(fsec + 82) = ORD("F")) & (SYSTEM.GET8(fsec + 83) = ORD("A")) & (L16(fsec + 11) = 512);
    IF ok THEN
      spc := SYSTEM.GET8(fsec + 13); nf := SYSTEM.GET8(fsec + 16); tot := SYSTEM.GET32(fsec + 32);
      fsz := SYSTEM.GET32(fsec + 36); fatRoot := SYSTEM.GET32(fsec + 44); fsinfo := L16(fsec + 48);
      fat0 := p + L16(fsec + 14); data := fat0 + nf * fsz; csize := spc * 512;
      ok := (spc > 0) & (spc <= 64) & (nf >= 1) & (nf <= 2) & (fsz > 0) & (tot > data - p) & (tot <= max) & (fsinfo > 0) & (fsinfo < 32);
      IF ok THEN
        plen := tot; maxc := (tot - (data - p)) DIV spc + 2; IF maxc > fsz * 128 THEN maxc := fsz * 128 END;
        ok := (fatRoot >= 2) & (fatRoot < maxc)
      END;
      IF ok THEN Rd(p + fsinfo, 1, fsec); IF SYSTEM.GET32(fsec) = 41615252H THEN h := SYSTEM.GET32(fsec + 492); IF (h >= 3) & (h < maxc) THEN next := h END END END
    END;
    hinted := next; cntAt := 0; cntFree := 0;
    root := fatRoot; FOR h := 0 TO NH - 1 DO hMod[h] := 0 END
    RETURN ok
  END FatAt;

  PROCEDURE FatMount(): BOOLEAN;   (* on the stick: the first partition, or no partitions at all *)
    VAR ok: BOOLEAN; p: INTEGER;
  BEGIN
    err := FALSE; Rd(0, 1, fsec); p := 0;
    IF (SYSTEM.GET8(fsec + 82) # ORD("F")) OR (SYSTEM.GET8(fsec + 83) # ORD("A")) THEN p := SYSTEM.GET32(fsec + 1C6H) END;
    ok := FatAt(p, 7FFFFFFFH - p);
    Say("FAT32: partition at "); SayNr(part); Say(", cluster of "); SayNr(csize); Say(" bytes");
    IF ~ok THEN Say(" - NOT FAT32") END; SayLn
    RETURN ok
  END FatMount;

  (* ---------- the internal disk ---------- *)

  PROCEDURE Toor7Here(p, max: INTEGER): BOOLEAN;   (* the partition at p is ours if it has the folder TOOR7 with PIXIPOGO in it *)
    VAR ok: BOOLEAN; r: INTEGER;
  BEGIN
    ok := FatAt(p, max);
    IF ok THEN ok := Find(fatRoot, "TOOR7", FALSE) & Bit(gAt, 4) END;
    IF ok THEN r := gCl; ok := Find(r, "PIXIPOGO", FALSE) & Bit(gAt, 4) END;
    IF ok THEN root := r; Disk1.Fence(part, plen);
      Say("disk: TOOR7 is in the partition at sector "); SayNr(part); Say(", "); SayNr(plen DIV 2048); Say(" MB, cluster of "); SayNr(csize); Say(" bytes"); SayLn
    END
    RETURN ok
  END Toor7Here;

  PROCEDURE Partitions(show: BOOLEAN): BOOLEAN;   (* of the disk in use; show: only tell about them. TRUE = one of them has TOOR7 *)
    VAR i, e, num, sz, first, last, base: INTEGER; ok, gpt: BOOLEAN;
  BEGIN
    ok := FALSE; base := m + 5A000H;   (* the table in its own memory: FatAt uses fsec *)
    IF Disk1.Sectors(FALSE, 0, 1, base) THEN
      gpt := SYSTEM.GET8(base + 1C2H) = 0EEH;
      IF gpt THEN gpt := Disk1.Sectors(FALSE, 1, 1, base) END;
      IF gpt THEN gpt := (SYSTEM.GET32(base) = 20494645H) & (SYSTEM.GET32(base + 4) = 54524150H) END;   (* "EFI PART" *)
      IF gpt THEN
        e := SYSTEM.GET32(base + 72); num := SYSTEM.GET32(base + 80); sz := SYSTEM.GET32(base + 84); IF num > 128 THEN num := 128 END;
        IF (sz # 128) OR (e < 2) THEN num := 0 END;
        i := 0;
        WHILE ~ok & (i < num) DO
          IF Disk1.Sectors(FALSE, e + i DIV 4, 1, base) THEN
            first := base + i MOD 4 * 128;
            IF (SYSTEM.GET32(first) # 0) & (SYSTEM.GET32(first + 36) = 0) & (SYSTEM.GET32(first + 44) = 0) & (SYSTEM.GET32(first + 32) > 0) & (SYSTEM.GET32(first + 40) > 0) THEN
              last := SYSTEM.GET32(first + 40); first := SYSTEM.GET32(first + 32);
              IF last > first THEN
                IF show THEN Out.String("  partition "); Out.Int(i + 1, 0); Out.String(": from sector "); Out.Int(first, 0); Out.String(", "); Out.Int((last - first + 1) DIV 2048, 0); Out.String(" MB"); Out.Ln
                ELSE err := FALSE; ok := Toor7Here(first, last - first + 1)
                END
              END
            END
          END;
          INC(i)
        END
      ELSIF Disk1.Sectors(FALSE, 0, 1, base) & (SYSTEM.GET8(base + 510) = 55H) THEN
        i := 0;
        WHILE ~ok & (i < 4) DO
          first := L16(base + 1BEH + i * 16 + 8) + L16(base + 1BEH + i * 16 + 10) * 65536; last := L16(base + 1BEH + i * 16 + 12) + L16(base + 1BEH + i * 16 + 14) * 65536;
          IF (first > 0) & (last > 0) THEN
            IF show THEN Out.String("  partition "); Out.Int(i + 1, 0); Out.String(": from sector "); Out.Int(first, 0); Out.String(", "); Out.Int(last DIV 2048, 0); Out.String(" MB"); Out.Ln
            ELSE err := FALSE; ok := Toor7Here(first, last)
            END
          END;
          INC(i)
        END
      END
    END
    RETURN ok
  END Partitions;

  PROCEDURE SayDisk(k: INTEGER);
  BEGIN Out.String("disk "); Out.Int(k, 0); Out.String(": "); Out.String(Disk1.model[k]); Out.String(", "); Out.Int(Disk1.size[k] DIV 2048, 0); Out.String(" MB"); Out.Ln
  END SayDisk;

  PROCEDURE NoDisk;
  BEGIN
    IF Disk1.found = 0 THEN Out.String("no AHCI disk controller"); IF Disk1.other # 0 THEN Out.String(" (there is one of class "); Hex(Disk1.other, 4); Out.String(", not known yet)") END
    ELSE Out.String("the disk controller has no disk that answers")
    END;
    Out.Ln
  END NoDisk;

  PROCEDURE MountDisk*(): BOOLEAN;   (* the folder TOOR7 of the internal disk becomes our root *)
    VAR k: INTEGER;
  BEGIN
    mounted := FALSE; Memory; Disk1.Start(m + 5C000H); onDisk := TRUE; k := 0;
    IF Disk1.n = 0 THEN NoDisk END;
    WHILE ~mounted & (k < Disk1.n) DO
      Disk1.Use(k); IF verbose THEN SayDisk(k) END;
      err := FALSE; mounted := Partitions(FALSE); INC(k)
    END;
    IF ~mounted THEN onDisk := FALSE; err := FALSE; Say("disk: no partition with the folder TOOR7"); SayLn END
    RETURN mounted
  END MountDisk;

  PROCEDURE DiskAt*(k: INTEGER; VAR name: ARRAY OF CHAR): INTEGER;   (* Toor7-102: disk k inside the laptop: its name, how many MB; -1 none, -3 none, but there is an NVMe one, -4 they are in RAID mode *)
    VAR r, i: INTEGER;
  BEGIN r := -1; name[0] := 0X;
    IF onDisk THEN IF k = 0 THEN k := Disk1.cur ELSE k := Disk1.ND END ELSIF k = 0 THEN IF m = 0 THEN Memory END; Disk1.Start(m + 5C000H) END;
    IF (k >= 0) & (k < Disk1.n) THEN r := Disk1.size[k] DIV 2048; i := 0; WHILE (i < LEN(name) - 1) & (Disk1.model[k][i] # 0X) DO name[i] := Disk1.model[k][i]; INC(i) END; name[i] := 0X
    ELSIF (k = 0) & (Disk1.other = 0108H) THEN r := -3 ELSIF (k = 0) & (Disk1.other = 0104H) THEN r := -4 END;
    IF ~onDisk THEN Disk1.Use(-1) END
    RETURN r
  END DiskAt;

  PROCEDURE Disks*;   (* the word "disk": which disks and partitions there are. Reads only *)
    VAR k: INTEGER; b: BOOLEAN;
  BEGIN
    IF onDisk THEN Out.String("Toor7 runs from the disk (the folder TOOR7), "); Out.Int(Room() DIV 1024, 0); Out.String(" MB free"); Out.Ln
    ELSE
      IF m = 0 THEN Memory END; Disk1.Start(m + 5C000H); IF Disk1.n = 0 THEN NoDisk END;
      FOR k := 0 TO Disk1.n - 1 DO Disk1.Use(k); SayDisk(k); b := Partitions(TRUE) END;
      Disk1.Use(-1);
      IF mounted THEN Out.String("Toor7 runs from the stick, "); Out.Int(Room() DIV 1024, 0); Out.String(" MB free"); Out.Ln END
    END
  END Disks;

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
    Memory;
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
    mounted := FALSE; onDisk := FALSE; err := FALSE; found := FALSE; b := 0;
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
  patience := 2000; tired := FALSE; mounted := FALSE; onDisk := FALSE; err := FALSE; closedOk := TRUE; m := 0; gen := 0; wGen := -1; wPath[0] := 0X; freeCl := -1; verbose := TRUE
END Fat9.
