MODULE Fat7;  (* FAT 7 (14 dec 2026): Fat6 + Info (marime, e dosar?), Element (al k-lea nume dintr-un dosar),
     Pozitie (sari intr-un fisier deschis pentru citit), Marime - pentru programele Linux (stat, getdents, lseek).
     FAT 6 (11 dec 2026): Fat5 cu ora reala (CMOS) pe fisierele scrise, nu doar data.
     FAT 5 (10 dec 2026): Fat4 cu 16 fisiere deschise deodata (in loc de 4), pentru Fisiere1.
     FAT 4 (10 dec 2026): Fat2 neschimbat, pus in nucleul Tor7 (metal33): runtime-ul cheama
     Fat3.Monteaza / Deschide / ... si nucleul le trimite aici (Fat3 e al lui Pixipogo, pe telefon).
     FAT 2 (30 nov 2026): fisiere pe stickul USB, din Oberon, pe metal (OLLX11 + metal9).
     Biblioteca: Monteaza, Deschide/Citeste, Creeaza/Scrie, Inchide, FaDosar, Sterge, Lista.
     Cai cu "/" (dosare), nume lungi (citite si scrise), fisiere pe oricati clusteri, rescriere fara clusteri pierduti.
     Pentru laptopul adevarat: preia controlerul de la BIOS, porneste porturile, cauta stickul printre toate
     dispozitivele USB, il pregateste (INQUIRY, TEST UNIT READY). Prototipul C (fat.c) a fost verificat pe o
     imagine FAT32 cu un cititor FAT independent. Pion & Claude, 30.11.2026 *)

  IMPORT Out, Ceas, SYSTEM;

  CONST Mare = 300000;   (* ~550 KB pentru controler si fisiere (DMA), aliniat la 64 KB *)
    NH = 16;   (* fisiere deschise deodata *)

  VAR mem: ARRAY Mare OF INTEGER;
    bar, op, rt, db, csz, maxp, dcbaa, cmdr, evr, erst, inctx, outctx, ep0r, buf, m: INTEGER;
    ci, cc, ei, ec, e0i, e0c: INTEGER;
    evA, evS, evC: INTEGER;
    rin, rout, ii, ic, oi, oc, dciIn, dciOut, slotG, tag, cbw, csw: INTEGER;
    maxc, part, spc, nf, fsz, root, fat0, data, fsec, fcur, dirb, ent, csize, fsinfo, urm: INTEGER;
    gLba, gOff, gCl, gSz, gAt, gLba0, gOff0, gN, ntf: INTEGER;
    scrisFs, montat*: BOOLEAN;
    lfn: ARRAY 256 OF CHAR;
    hDir, hPrim, hCl, hPoz, hMod: ARRAY NH OF INTEGER;
    hNume: ARRAY NH OF ARRAY 256 OF CHAR;
    vorbeste*: BOOLEAN;   (* mesaje pe ecran/serial la montare *)

  PROCEDURE Spune(s: ARRAY OF CHAR);
  BEGIN IF vorbeste THEN Out.String(s) END
  END Spune;

  PROCEDURE SpuneNr(n: INTEGER);
  BEGIN IF vorbeste THEN Out.Int(n, 0) END
  END SpuneNr;

  PROCEDURE SpuneLn;
  BEGIN IF vorbeste THEN Out.Ln END
  END SpuneLn;

  PROCEDURE Bit(x, k: INTEGER): BOOLEAN;
  BEGIN RETURN ODD(ASR(x, k))
  END Bit;

  PROCEDURE Bits(x, lo, n: INTEGER): INTEGER;   (* n biti de la bitul lo *)
  BEGIN RETURN ASR(x, lo) MOD LSL(1, n)
  END Bits;

  PROCEDURE Si(x, m: INTEGER): INTEGER;   (* x AND m *)
    VAR r, k: INTEGER;
  BEGIN r := 0; FOR k := 0 TO 31 DO IF Bit(x, k) & Bit(m, k) THEN r := r + LSL(1, k) END END; RETURN r
  END Si;

  PROCEDURE Pune1(x, k: INTEGER): INTEGER;   (* bitul k pe 1 *)
  BEGIN IF ~Bit(x, k) THEN x := x + LSL(1, k) END; RETURN x
  END Pune1;

  PROCEDURE Pune0(x, k: INTEGER): INTEGER;   (* bitul k pe 0 *)
  BEGIN IF Bit(x, k) THEN x := x - LSL(1, k) END; RETURN x
  END Pune0;

  PROCEDURE R(a: INTEGER): INTEGER;
  BEGIN RETURN SYSTEM.GET32(a)
  END R;

  PROCEDURE W(a, v: INTEGER);
  BEGIN SYSTEM.PUT32(a, v)
  END W;

  PROCEDURE Hex(x, cifre: INTEGER);
    VAR d: ARRAY 8 OF CHAR; i, v: INTEGER;
  BEGIN
    FOR i := 7 TO 0 BY -1 DO
      v := x MOD 16; x := ASR(x, 4);
      IF v < 10 THEN d[i] := CHR(ORD("0") + v) ELSE d[i] := CHR(ORD("A") + v - 10) END
    END;
    FOR i := 8 - cifre TO 7 DO Out.Char(d[i]) END
  END Hex;

  (* ---------- PCI ---------- *)

  PROCEDURE Pci(b, s, f, reg: INTEGER): INTEGER;
  BEGIN
    SYSTEM.OUT32(0CF8H, LSL(1, 31) + b * 65536 + s * 2048 + f * 256 + reg)
    RETURN SYSTEM.IN32(0CFCH)
  END Pci;

  PROCEDURE PciScrie(b, s, f, reg, v: INTEGER);
  BEGIN
    SYSTEM.OUT32(0CF8H, LSL(1, 31) + b * 65536 + s * 2048 + f * 256 + reg);
    SYSTEM.OUT32(0CFCH, v)
  END PciScrie;

  (* ---------- cozile ---------- *)

  PROCEDURE Trb(ring: INTEGER; VAR i, c: INTEGER; a, b, s, ctl: INTEGER);   (* un TRB in coada; la capat, legatura inapoi *)
    VAR t: INTEGER;
  BEGIN
    t := ring + i * 16; W(t, a); W(t + 4, b); W(t + 8, s); W(t + 12, ctl + c); INC(i);
    IF i = 63 THEN
      t := ring + 63 * 16; W(t, ring); W(t + 4, 0); W(t + 8, 0); W(t + 12, 6 * 1024 + 2 + c);
      i := 0; c := 1 - c
    END
  END Trb;

  PROCEDURE Eveniment(): INTEGER;   (* tipul urmatorului eveniment, -1 daca nu vine nimic in 2 secunde *)
    VAR t, c, tip, t0: INTEGER;
  BEGIN
    tip := -1; t0 := Ceas.Ms();
    WHILE (tip < 0) & (Ceas.Ms() - t0 < 2000) DO
      t := evr + ei * 16; c := R(t + 12);
      IF Bits(c, 0, 1) = ec THEN
        evA := R(t); evS := R(t + 8); evC := c; tip := Bits(c, 10, 6);
        INC(ei); IF ei = 64 THEN ei := 0; ec := 1 - ec END;
        W(rt + 38H, evr + ei * 16 + 8); W(rt + 3CH, 0)
      END
    END
    RETURN tip
  END Eveniment;

  PROCEDURE Comanda(a, b, s, ctl: INTEGER): INTEGER;   (* codul de terminare (1 = bine), -1 fara raspuns *)
    VAR t, r: INTEGER;
  BEGIN
    Trb(cmdr, ci, cc, a, b, s, ctl); W(db, 0);
    REPEAT t := Eveniment() UNTIL (t = 33) OR (t < 0);
    IF t < 0 THEN r := -1 ELSE r := Bits(evS, 24, 8) END
    RETURN r
  END Comanda;

  PROCEDURE Descriptor(slot, val, idx, len: INTEGER): INTEGER;   (* GET_DESCRIPTOR pe EP0, in buf *)
    VAR t, r: INTEGER;
  BEGIN
    Trb(ep0r, e0i, e0c, 80H + 6 * 256 + val * 65536, idx + len * 65536, 8, 2 * 1024 + 64 + 3 * 65536);
    Trb(ep0r, e0i, e0c, buf, 0, len, 3 * 1024 + 65536);
    Trb(ep0r, e0i, e0c, 0, 0, 0, 4 * 1024 + 32);
    W(db + slot * 4, 1);
    REPEAT t := Eveniment() UNTIL (t = 32) OR (t < 0);
    IF t < 0 THEN r := -1 ELSE r := Bits(evS, 24, 8) END
    RETURN r
  END Descriptor;

  PROCEDURE Seteaza(slot, rq, val: INTEGER): INTEGER;   (* cerere de control fara date *)
    VAR t, r: INTEGER;
  BEGIN
    Trb(ep0r, e0i, e0c, rq * 256 + val * 65536, 0, 8, 2 * 1024 + 64);
    Trb(ep0r, e0i, e0c, 0, 0, 0, 4 * 1024 + 32 + 65536);
    W(db + slot * 4, 1);
    REPEAT t := Eveniment() UNTIL (t = 32) OR (t < 0);
    IF t < 0 THEN r := -1 ELSE r := Bits(evS, 24, 8) END
    RETURN r
  END Seteaza;

  PROCEDURE Zero(a, n: INTEGER);   (* n octeti (multiplu de 4) *)
    VAR i: INTEGER;
  BEGIN i := 0; WHILE i < n DO W(a + i, 0); i := i + 4 END
  END Zero;

  PROCEDURE Bulk(intrare: BOOLEAN; adr, len: INTEGER): INTEGER;
    VAR t, r: INTEGER;
  BEGIN
    IF intrare THEN Trb(rin, ii, ic, adr, 0, len, 1024 + 32 + 4); W(db + slotG * 4, dciIn)
    ELSE Trb(rout, oi, oc, adr, 0, len, 1024 + 32 + 4); W(db + slotG * 4, dciOut)
    END;
    REPEAT t := Eveniment() UNTIL (t = 32) OR (t < 0);
    IF t < 0 THEN r := -1 ELSE r := Bits(evS, 24, 8) END
    RETURN r
  END Bulk;


  (* SCSI prin Bulk-Only: n = lungimea comenzii (6 sau 10), cb0..cb9 in cmd, date la adr *)
  PROCEDURE Scsi(VAR cmd: ARRAY OF INTEGER; n, adr, len: INTEGER; intrare: BOOLEAN): INTEGER;
    VAR r, i: INTEGER;
  BEGIN
    Zero(cbw, 32); W(cbw, 43425355H); W(cbw + 4, tag); INC(tag); W(cbw + 8, len);
    IF intrare THEN SYSTEM.PUT8(cbw + 12, 80H) END;
    SYSTEM.PUT8(cbw + 14, n);
    FOR i := 0 TO n - 1 DO SYSTEM.PUT8(cbw + 15 + i, cmd[i]) END;
    r := Bulk(FALSE, cbw, 31);
    IF (r = 1) & (len > 0) THEN r := Bulk(intrare, adr, len); IF r = 13 THEN r := 1 END END;   (* 13 = scurt: e bine *)
    IF r = 1 THEN r := Bulk(TRUE, csw, 13) END;
    IF (r = 1) & (R(csw) = 53425355H) THEN r := SYSTEM.GET8(csw + 12) ELSE r := -1 END
    RETURN r
  END Scsi;

  PROCEDURE Sectoare(scrie: BOOLEAN; lba, n, adr: INTEGER): INTEGER;   (* n sectoare de 512 *)
    VAR c: ARRAY 10 OF INTEGER; i: INTEGER;
  BEGIN
    FOR i := 0 TO 9 DO c[i] := 0 END;
    IF scrie THEN c[0] := 2AH ELSE c[0] := 28H END;
    c[2] := Bits(lba, 24, 8); c[3] := Bits(lba, 16, 8); c[4] := Bits(lba, 8, 8); c[5] := Bits(lba, 0, 8);
    c[7] := n DIV 256; c[8] := n MOD 256
    RETURN Scsi(c, 10, adr, n * 512, ~scrie)
  END Sectoare;

  PROCEDURE Rd(lba, n, adr: INTEGER);
    VAR r: INTEGER;
  BEGIN r := Sectoare(FALSE, lba, n, adr)
  END Rd;

  PROCEDURE Wr(lba, n, adr: INTEGER);
    VAR r: INTEGER;
  BEGIN r := Sectoare(TRUE, lba, n, adr)
  END Wr;

  PROCEDURE Pregateste(): BOOLEAN;   (* INQUIRY, apoi TEST UNIT READY pana e gata (cu REQUEST SENSE intre) *)
    VAR c: ARRAY 10 OF INTEGER; i, r, k: INTEGER;
  BEGIN
    FOR i := 0 TO 9 DO c[i] := 0 END;
    c[0] := 12H; c[4] := 36; r := Scsi(c, 6, buf, 36, TRUE);
    IF vorbeste & (r = 0) THEN
      Out.String("stick: "); FOR i := 8 TO 35 DO Out.Char(CHR(SYSTEM.GET8(buf + i))) END; Out.Ln
    END;
    k := 0;
    REPEAT
      FOR i := 0 TO 9 DO c[i] := 0 END;
      r := Scsi(c, 6, buf, 0, FALSE);
      IF r # 0 THEN c[0] := 3; c[4] := 18; i := Scsi(c, 6, buf, 18, TRUE); Ceas.Asteapta(100) END;
      INC(k)
    UNTIL (r = 0) OR (k = 30)
    RETURN r = 0
  END Pregateste;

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

  PROCEDURE PuneFat(c, v: INTEGER);   (* in toate copiile FAT; prima oara: FSInfo = "nu se stie" *)
    VAR k, l: INTEGER;
  BEGIN
    FOR k := 0 TO nf - 1 DO
      l := fat0 + k * fsz + c * 4 DIV 512; Rd(l, 1, fsec); SYSTEM.PUT32(fsec + c * 4 MOD 512, v); Wr(l, 1, fsec)
    END;
    fcur := -1;
    IF ~scrisFs THEN
      Rd(part + fsinfo, 1, fsec); SYSTEM.PUT32(fsec + 488, -1); SYSTEM.PUT32(fsec + 492, -1); Wr(part + fsinfo, 1, fsec);
      scrisFs := TRUE; fcur := -1
    END
  END PuneFat;

  PROCEDURE Liber(): INTEGER;
    VAR n, i, c, r: INTEGER;
  BEGIN
    n := maxc; r := 0; i := 0;
    WHILE (r = 0) & (i < n) DO
      c := urm + i; IF c >= n THEN c := c - n + 3 END;
      IF (c >= 3) & (Fat(c) = 0) THEN r := c; urm := c + 1 END;
      INC(i)
    END
    RETURN r
  END Liber;

  PROCEDURE Nou(prec: INTEGER): INTEGER;   (* cluster nou, legat dupa prec (0 = primul) *)
    VAR c: INTEGER;
  BEGIN
    c := Liber();
    IF c # 0 THEN PuneFat(c, 0FFFFFFFH); IF prec # 0 THEN PuneFat(prec, c) END END
    RETURN c
  END Nou;

  PROCEDURE Elibereaza(c: INTEGER);
    VAR u: INTEGER;
  BEGIN
    WHILE (c >= 2) & (c < 0FFFFFF8H) DO u := Fat(c); PuneFat(c, 0); c := u END
  END Elibereaza;

  PROCEDURE Mic(c: CHAR): CHAR;
  BEGIN IF (c >= "A") & (c <= "Z") THEN c := CHR(ORD(c) + 32) END; RETURN c
  END Mic;

  PROCEDURE La(VAR a: ARRAY OF CHAR; b: ARRAY OF CHAR): BOOLEAN;
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (a[i] # 0X) & (Mic(a[i]) = Mic(b[i])) DO INC(i) END
    RETURN Mic(a[i]) = Mic(b[i])
  END La;

  PROCEDURE Lfn(q: INTEGER): INTEGER;   (* locul literei q (0..12) intr-o intrare de nume lung *)
    VAR o: INTEGER;
  BEGIN IF q < 5 THEN o := 1 + 2 * q ELSIF q < 11 THEN o := 14 + 2 * (q - 5) ELSE o := 28 + 2 * (q - 11) END
    RETURN o
  END Lfn;

  PROCEDURE NumeScurt(x: INTEGER; VAR sn: ARRAY OF CHAR);
    VAR p, q: INTEGER;
  BEGIN
    p := 0; q := 0;
    WHILE (q < 8) & (SYSTEM.GET8(x + q) # 20H) DO sn[p] := CHR(SYSTEM.GET8(x + q)); INC(p); INC(q) END;
    IF SYSTEM.GET8(x + 8) # 20H THEN
      sn[p] := "."; INC(p); q := 8;
      WHILE (q < 11) & (SYSTEM.GET8(x + q) # 20H) DO sn[p] := CHR(SYSTEM.GET8(x + q)); INC(p); INC(q) END
    END;
    sn[p] := 0X
  END NumeScurt;

  (* cauta nume in dosarul dir; la gasire: gLba/gOff (intrarea), gCl, gSz, gAt, si gLba0/gOff0/gN (cu numele lung) *)
  PROCEDURE Cauta(dir: INTEGER; nume: ARRAY OF CHAR; afis: BOOLEAN): BOOLEAN;
    VAR c, e, x, k, q, ch, nl, l0, o0: INTEGER; areL, gata, gasit: BOOLEAN; sn: ARRAY 13 OF CHAR;
  BEGIN
    c := dir; areL := FALSE; gata := FALSE; gasit := FALSE; nl := 0; l0 := 0; o0 := 0;
    WHILE ~gata & (c >= 2) & (c < 0FFFFFF8H) DO
      Rd(Lba(c), spc, dirb); e := 0;
      WHILE ~gata & (e < csize DIV 32) DO
        x := dirb + e * 32;
        IF SYSTEM.GET8(x) = 0 THEN gata := TRUE
        ELSIF SYSTEM.GET8(x) = 0E5H THEN areL := FALSE; nl := 0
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
          INC(nl); areL := TRUE
        ELSIF Bit(SYSTEM.GET8(x + 11), 3) THEN areL := FALSE; nl := 0
        ELSE
          NumeScurt(x, sn);
          IF afis THEN
            Out.String("  "); IF areL THEN Out.String(lfn) ELSE Out.String(sn) END;
            IF Bit(SYSTEM.GET8(x + 11), 4) THEN Out.Char("/") ELSE Out.String("  "); Out.Int(SYSTEM.GET32(x + 28), 0) END;
            Out.Ln
          ELSIF (areL & La(lfn, nume)) OR La(sn, nume) THEN
            gLba := Lba(c) + e * 32 DIV 512; gOff := e * 32 MOD 512;
            gCl := L16(x + 20) * 65536 + L16(x + 26); gSz := SYSTEM.GET32(x + 28); gAt := SYSTEM.GET8(x + 11);
            IF areL THEN gLba0 := l0; gOff0 := o0; gN := nl + 1 ELSE gLba0 := gLba; gOff0 := gOff; gN := 1 END;
            gasit := TRUE; gata := TRUE
          END;
          areL := FALSE; nl := 0
        END;
        INC(e)
      END;
      IF ~gata THEN c := Fat(c) END
    END
    RETURN gasit
  END Cauta;

  PROCEDURE Parinte(cale: ARRAY OF CHAR; VAR dir: INTEGER; VAR nume: ARRAY OF CHAR): BOOLEAN;   (* "A/B/c.txt" -> dosarul B si "c.txt" *)
    VAR i, k: INTEGER; ok, gata: BOOLEAN; p: ARRAY 256 OF CHAR;
  BEGIN
    dir := root; i := 0; ok := TRUE; gata := FALSE;
    WHILE ok & ~gata DO
      k := 0;
      WHILE (i < LEN(cale)) & (cale[i] # 0X) & (cale[i] # "/") DO IF k < 255 THEN p[k] := cale[i]; INC(k) END; INC(i) END;
      p[k] := 0X;
      IF (i >= LEN(cale)) OR (cale[i] = 0X) THEN
        gata := TRUE; ok := k > 0; k := 0; WHILE p[k] # 0X DO nume[k] := p[k]; INC(k) END; nume[k] := 0X
      ELSE
        INC(i);
        IF k > 0 THEN
          ok := Cauta(dir, p, FALSE) & Bit(gAt, 4);
          IF ok THEN IF gCl # 0 THEN dir := gCl ELSE dir := root END END
        END
      END
    END
    RETURN ok
  END Parinte;

  PROCEDURE Lungime(s: ARRAY OF CHAR): INTEGER;
    VAR n: INTEGER;
  BEGIN n := 0; WHILE (n < LEN(s)) & (s[n] # 0X) DO INC(n) END
    RETURN n
  END Lungime;

  (* numele scurt 8.3 in sn (litere mari, spatii); TRUE daca trebuie si nume lung; ntf = steagurile de litere mici *)
  PROCEDURE Scurt(n: ARRAY OF CHAR; VAR sn: ARRAY OF CHAR): BOOLEAN;
    VAR i, p, dot, len, bl: INTEGER; lung, bm, bM, em, eM: BOOLEAN; c: CHAR;
  BEGIN
    FOR i := 0 TO 10 DO sn[i] := " " END;
    len := Lungime(n); dot := -1; lung := FALSE; bm := FALSE; bM := FALSE; em := FALSE; eM := FALSE;
    FOR i := len - 1 TO 0 BY -1 DO IF (dot < 0) & (n[i] = ".") THEN dot := i END END;
    IF dot < 0 THEN bl := len ELSE bl := dot END;
    IF (bl > 8) OR (bl = 0) OR (dot >= 0) & (len - dot - 1 > 3) THEN lung := TRUE END;
    p := 0;
    FOR i := 0 TO bl - 1 DO
      c := n[i];
      IF (c = ".") OR (c = " ") THEN lung := TRUE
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
    IF bm & bM OR em & eM THEN lung := TRUE END;
    ntf := 0; IF bm THEN ntf := 8 END; IF em THEN ntf := ntf + 16 END
    RETURN lung
  END Scurt;

  PROCEDURE Suma(VAR sn: ARRAY OF CHAR): INTEGER;
    VAR s, i: INTEGER;
  BEGIN s := 0; FOR i := 0 TO 10 DO s := (s MOD 2 * 128 + s DIV 2 + ORD(sn[i])) MOD 256 END
    RETURN s
  END Suma;

  PROCEDURE Loc(dir, n: INTEGER; VAR lba0, off0: INTEGER): BOOLEAN;   (* n intrari libere la rand; poate lungi dosarul *)
    VAR c, prev, liber, e, b, nc: INTEGER; ok, gata: BOOLEAN;
  BEGIN
    c := dir; prev := 0; liber := 0; ok := FALSE; gata := FALSE;
    WHILE ~gata DO
      WHILE ~ok & (c >= 2) & (c < 0FFFFFF8H) DO
        Rd(Lba(c), spc, dirb); e := 0;
        WHILE ~ok & (e < csize DIV 32) DO
          b := SYSTEM.GET8(dirb + e * 32);
          IF (b = 0) OR (b = 0E5H) THEN
            IF liber = 0 THEN lba0 := Lba(c) + e * 32 DIV 512; off0 := e * 32 MOD 512 END;
            INC(liber); IF liber = n THEN ok := TRUE END
          ELSE liber := 0
          END;
          INC(e)
        END;
        IF ~ok THEN prev := c; c := Fat(c) END
      END;
      IF ok THEN gata := TRUE
      ELSE
        nc := Nou(prev);
        IF nc = 0 THEN gata := TRUE ELSE Zero(dirb, csize); Wr(Lba(nc), spc, dirb); c := nc END
      END
    END
    RETURN ok
  END Loc;

  PROCEDURE PuneIntrare(VAR lba, off: INTEGER);   (* intrarea din ent la lba/off, apoi mai departe *)
    VAR i, s, c: INTEGER;
  BEGIN
    Rd(lba, 1, fsec); FOR i := 0 TO 7 DO SYSTEM.PUT32(fsec + off + i * 4, SYSTEM.GET32(ent + i * 4)) END; Wr(lba, 1, fsec); fcur := -1;
    off := off + 32;
    IF off = 512 THEN
      off := 0; INC(lba); s := lba - data;
      IF s MOD spc = 0 THEN c := Fat(s DIV spc + 1); lba := Lba(c) END
    END
  END PuneIntrare;

  PROCEDURE StergeIntrari;   (* intrarea gasita de Cauta, cu tot cu numele lung *)
    VAR lba, off, k: INTEGER;
  BEGIN
    lba := gLba0; off := gOff0;
    FOR k := 1 TO gN DO
      Rd(lba, 1, fsec);
      SYSTEM.PUT8(fsec + off, 0E5H); Wr(lba, 1, fsec); fcur := -1;
      off := off + 32;
      IF off = 512 THEN off := 0; INC(lba); IF (lba - data) MOD spc = 0 THEN lba := Lba(Fat((lba - data) DIV spc + 1)) END END
    END
  END StergeIntrari;

  PROCEDURE Data(): INTEGER;   (* data de azi in formatul FAT, din ceasul placii (CMOS) *)
    VAR z, l, a: INTEGER;
  BEGIN
    SYSTEM.OUT8(70H, 7); z := SYSTEM.IN8(71H); SYSTEM.OUT8(70H, 8); l := SYSTEM.IN8(71H); SYSTEM.OUT8(70H, 9); a := SYSTEM.IN8(71H);
    z := z DIV 16 * 10 + z MOD 16; l := l DIV 16 * 10 + l MOD 16; a := a DIV 16 * 10 + a MOD 16;
    IF (l < 1) OR (l > 12) OR (z < 1) THEN a := 26; l := 11; z := 30 END
    RETURN (a + 20) * 512 + l * 32 + z
  END Data;

  PROCEDURE Ora(): INTEGER;   (* ora in formatul FAT (ore, minute, secunde / 2), din CMOS *)
    VAR h, m, sc: INTEGER;
  BEGIN
    SYSTEM.OUT8(70H, 4); h := SYSTEM.IN8(71H); SYSTEM.OUT8(70H, 2); m := SYSTEM.IN8(71H); SYSTEM.OUT8(70H, 0); sc := SYSTEM.IN8(71H);
    h := h MOD 128; h := h DIV 16 * 10 + h MOD 16; m := m DIV 16 * 10 + m MOD 16; sc := sc DIV 16 * 10 + sc MOD 16;
    IF (h > 23) OR (m > 59) OR (sc > 59) THEN h := 0; m := 0; sc := 0 END
    RETURN h * 2048 + m * 32 + sc DIV 2
  END Ora;

  PROCEDURE Intrare(dir: INTEGER; nume: ARRAY OF CHAR; cl, sz, at: INTEGER): BOOLEAN;
    VAR sn: ARRAY 12 OF CHAR; t: ARRAY 13 OF CHAR; lung, ok: BOOLEAN; n, len, k, q, p, j, ch, s, lba, off, dt: INTEGER;
  BEGIN
    lung := Scurt(nume, sn); n := 0; len := Lungime(nume);
    IF lung THEN
      k := 1; ok := FALSE;
      WHILE ~ok & (k < 10) DO
        sn[6] := "~"; sn[7] := CHR(ORD("0") + k);
        p := 0; q := 0; WHILE (q < 8) & (sn[q] # " ") DO t[p] := sn[q]; INC(p); INC(q) END;
        IF sn[8] # " " THEN t[p] := "."; INC(p); q := 8; WHILE (q < 11) & (sn[q] # " ") DO t[p] := sn[q]; INC(p); INC(q) END END;
        t[p] := 0X; ok := ~Cauta(dir, t, FALSE); IF ~ok THEN INC(k) END
      END;
      n := (len + 12) DIV 13
    END;
    ok := Loc(dir, n + 1, lba, off);
    IF ok THEN
      s := Suma(sn);
      FOR k := n TO 1 BY -1 DO
        Zero(ent, 32);
        IF k = n THEN SYSTEM.PUT8(ent, k + 40H) ELSE SYSTEM.PUT8(ent, k) END;
        SYSTEM.PUT8(ent + 11, 0FH); SYSTEM.PUT8(ent + 13, s);
        FOR q := 0 TO 12 DO
          j := (k - 1) * 13 + q;
          IF j < len THEN ch := ORD(nume[j]) ELSIF j = len THEN ch := 0 ELSE ch := 0FFFFH END;
          SYSTEM.PUT8(ent + Lfn(q), ch MOD 256); SYSTEM.PUT8(ent + Lfn(q) + 1, ch DIV 256)
        END;
        PuneIntrare(lba, off)
      END;
      Zero(ent, 32);
      FOR q := 0 TO 10 DO SYSTEM.PUT8(ent + q, ORD(sn[q])) END;
      SYSTEM.PUT8(ent + 11, at); IF ~lung THEN SYSTEM.PUT8(ent + 12, ntf) END;
      dt := Data();
      SYSTEM.PUT8(ent + 16, dt MOD 256); SYSTEM.PUT8(ent + 17, dt DIV 256);
      SYSTEM.PUT8(ent + 18, dt MOD 256); SYSTEM.PUT8(ent + 19, dt DIV 256);
      SYSTEM.PUT8(ent + 24, dt MOD 256); SYSTEM.PUT8(ent + 25, dt DIV 256);
      dt := Ora();
      SYSTEM.PUT8(ent + 14, dt MOD 256); SYSTEM.PUT8(ent + 15, dt DIV 256);
      SYSTEM.PUT8(ent + 22, dt MOD 256); SYSTEM.PUT8(ent + 23, dt DIV 256);
      SYSTEM.PUT8(ent + 20, cl DIV 65536 MOD 256); SYSTEM.PUT8(ent + 21, cl DIV 1000000H MOD 256);
      SYSTEM.PUT8(ent + 26, cl MOD 256); SYSTEM.PUT8(ent + 27, cl DIV 256 MOD 256);
      SYSTEM.PUT32(ent + 28, sz);
      PuneIntrare(lba, off)
    END
    RETURN ok
  END Intrare;

  (* ---------- fisierele, pentru programe ---------- *)

  PROCEDURE Hb(h: INTEGER): INTEGER;   (* bufferul fisierului h (un cluster, max 32 KB) *)
  BEGIN RETURN m + 48000H + h * 8000H
  END Hb;

  PROCEDURE Deschide*(cale: ARRAY OF CHAR): INTEGER;   (* pentru citit; -1 daca nu exista *)
    VAR d, h, r: INTEGER; n: ARRAY 256 OF CHAR;
  BEGIN
    r := -1;
    IF montat & Parinte(cale, d, n) & Cauta(d, n, FALSE) & ~Bit(gAt, 4) THEN
      h := 0; WHILE (h < NH) & (hMod[h] # 0) DO INC(h) END;
      IF h < NH THEN
        hMod[h] := 1; hPrim[h] := gCl; hCl[h] := gCl; hDir[h] := gSz; hPoz[h] := 0;
        IF gCl # 0 THEN Rd(Lba(gCl), spc, Hb(h)) END;
        r := h
      END
    END
    RETURN r
  END Deschide;

  PROCEDURE Citeste*(h: INTEGER): INTEGER;   (* urmatorul octet, -1 la sfarsit *)
    VAR o, r: INTEGER;
  BEGIN
    r := -1;
    IF (h >= 0) & (h < NH) & (hMod[h] = 1) & (hPoz[h] < hDir[h]) THEN
      o := hPoz[h] MOD csize;
      IF (o = 0) & (hPoz[h] > 0) THEN hCl[h] := Fat(hCl[h]); Rd(Lba(hCl[h]), spc, Hb(h)) END;
      INC(hPoz[h]); r := SYSTEM.GET8(Hb(h) + o)
    END
    RETURN r
  END Citeste;

  PROCEDURE Creeaza*(cale: ARRAY OF CHAR): INTEGER;   (* fisier nou (inlocuieste la Inchide ce exista); -1 daca nu merge *)
    VAR d, h, r, i: INTEGER; n: ARRAY 256 OF CHAR;
  BEGIN
    r := -1;
    IF montat & Parinte(cale, d, n) THEN
      h := 0; WHILE (h < NH) & (hMod[h] # 0) DO INC(h) END;
      IF h < NH THEN
        hMod[h] := 2; hDir[h] := d; i := 0; WHILE n[i] # 0X DO hNume[h][i] := n[i]; INC(i) END; hNume[h][i] := 0X;
        hPrim[h] := 0; hCl[h] := 0; hPoz[h] := 0; r := h
      END
    END
    RETURN r
  END Creeaza;

  PROCEDURE Scrie*(h, b: INTEGER);
    VAR o, c: INTEGER;
  BEGIN
    IF (h >= 0) & (h < NH) & (hMod[h] = 2) THEN
      o := hPoz[h] MOD csize; c := 1;
      IF o = 0 THEN
        IF hCl[h] # 0 THEN Wr(Lba(hCl[h]), spc, Hb(h)) END;
        c := Nou(hCl[h]);
        IF c # 0 THEN IF hPrim[h] = 0 THEN hPrim[h] := c END; hCl[h] := c; Zero(Hb(h), csize) END
      END;
      IF c # 0 THEN SYSTEM.PUT8(Hb(h) + o, b); INC(hPoz[h]) END
    END
  END Scrie;

  PROCEDURE Inchide*(h: INTEGER);
    VAR vechi: INTEGER; ok: BOOLEAN;
  BEGIN
    IF (h >= 0) & (h < NH) & (hMod[h] # 0) THEN
      IF hMod[h] = 2 THEN
        IF hCl[h] # 0 THEN Wr(Lba(hCl[h]), spc, Hb(h)) END;
        IF Cauta(hDir[h], hNume[h], FALSE) & ~Bit(gAt, 4) THEN vechi := gCl; StergeIntrari; Elibereaza(vechi) END;
        ok := Intrare(hDir[h], hNume[h], hPrim[h], hPoz[h], 20H)
      END;
      hMod[h] := 0
    END
  END Inchide;

  PROCEDURE Sterge*(cale: ARRAY OF CHAR): BOOLEAN;
    VAR d, vechi: INTEGER; n: ARRAY 256 OF CHAR; ok: BOOLEAN;
  BEGIN
    ok := montat & Parinte(cale, d, n) & Cauta(d, n, FALSE) & ~Bit(gAt, 4);
    IF ok THEN vechi := gCl; StergeIntrari; Elibereaza(vechi) END
    RETURN ok
  END Sterge;

  PROCEDURE FaDosar*(cale: ARRAY OF CHAR): BOOLEAN;
    VAR d, c, p: INTEGER; n: ARRAY 256 OF CHAR; ok: BOOLEAN; t: ARRAY 12 OF CHAR; q: INTEGER;
  BEGIN
    ok := montat & Parinte(cale, d, n);
    IF ok & Cauta(d, n, FALSE) THEN ok := Bit(gAt, 4)
    ELSIF ok THEN
      c := Nou(0); ok := c # 0;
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
        ok := Intrare(d, n, c, 0, 10H)
      END
    END
    RETURN ok
  END FaDosar;

  PROCEDURE Lista*(cale: ARRAY OF CHAR);   (* afiseaza dosarul ("" = radacina) *)
    VAR d: INTEGER; n: ARRAY 256 OF CHAR; ok: BOOLEAN;
  BEGIN
    IF montat THEN
      IF (cale[0] = 0X) THEN ok := Cauta(root, "", TRUE)
      ELSIF Parinte(cale, d, n) & Cauta(d, n, FALSE) & Bit(gAt, 4) THEN d := gCl; IF d = 0 THEN d := root END; ok := Cauta(d, "", TRUE)
      END
    END
  END Lista;

  (* ---------- FAT 7: informatii, dosare, pozitie ---------- *)

  PROCEDURE Dosarul(cale: ARRAY OF CHAR; VAR d: INTEGER): BOOLEAN;   (* clusterul dosarului; "" = radacina *)
    VAR n: ARRAY 256 OF CHAR; ok: BOOLEAN;
  BEGIN ok := montat;
    IF ok THEN
      IF cale[0] = 0X THEN d := root
      ELSE ok := Parinte(cale, d, n) & Cauta(d, n, FALSE) & Bit(gAt, 4); IF ok THEN d := gCl; IF d = 0 THEN d := root END END
      END
    END
    RETURN ok
  END Dosarul;

  PROCEDURE Info*(cale: ARRAY OF CHAR; VAR sz, dosar: INTEGER): BOOLEAN;   (* exista? marimea; dosar = 1 daca e dosar *)
    VAR d: INTEGER; n: ARRAY 256 OF CHAR; ok: BOOLEAN;
  BEGIN ok := montat; sz := 0; dosar := 0;
    IF ok THEN
      IF cale[0] = 0X THEN dosar := 1
      ELSE ok := Parinte(cale, d, n) & Cauta(d, n, FALSE);
        IF ok THEN sz := gSz; IF Bit(gAt, 4) THEN dosar := 1; sz := 0 END END
      END
    END
    RETURN ok
  END Info;

  (* al k-lea nume din dosar (fara . si ..), cu marimea si felul; FALSE = nu mai sunt *)
  PROCEDURE Element*(cale: ARRAY OF CHAR; k: INTEGER; VAR nume: ARRAY OF CHAR; VAR sz, dosar: INTEGER): BOOLEAN;
    VAR c, e, x, j, q, ch, i, f: INTEGER; areL, gata, gasit, ext: BOOLEAN; sn: ARRAY 13 OF CHAR;
  BEGIN gasit := FALSE;
    IF Dosarul(cale, c) THEN
      areL := FALSE; gata := FALSE;
      WHILE ~gata & (c >= 2) & (c < 0FFFFFF8H) DO
        Rd(Lba(c), spc, dirb); e := 0;
        WHILE ~gata & (e < csize DIV 32) DO
          x := dirb + e * 32;
          IF SYSTEM.GET8(x) = 0 THEN gata := TRUE
          ELSIF SYSTEM.GET8(x) = 0E5H THEN areL := FALSE
          ELSIF SYSTEM.GET8(x + 11) = 0FH THEN
            j := (SYSTEM.GET8(x) MOD 32 - 1) * 13;
            FOR q := 0 TO 12 DO
              ch := L16(x + Lfn(q));
              IF (j >= 0) & (j + q < 255) THEN IF (ch = 0FFFFH) OR (ch = 0) THEN lfn[j + q] := 0X ELSE lfn[j + q] := CHR(ch MOD 256) END END
            END;
            IF Bit(SYSTEM.GET8(x), 6) & (j >= 0) & (j + 13 < 256) THEN lfn[j + 13] := 0X END;
            areL := TRUE
          ELSIF Bit(SYSTEM.GET8(x + 11), 3) THEN areL := FALSE
          ELSE
            NumeScurt(x, sn);
            IF sn[0] # "." THEN
              IF k = 0 THEN
                i := 0;
                IF areL THEN WHILE (i < LEN(nume) - 1) & (lfn[i] # 0X) DO nume[i] := lfn[i]; INC(i) END
                ELSE
                  f := SYSTEM.GET8(x + 12); ext := FALSE;
                  WHILE (i < LEN(nume) - 1) & (sn[i] # 0X) DO
                    IF sn[i] = "." THEN ext := TRUE END;
                    IF (sn[i] >= "A") & (sn[i] <= "Z") & (~ext & Bit(f, 3) OR ext & Bit(f, 4)) THEN nume[i] := CHR(ORD(sn[i]) + 32)
                    ELSE nume[i] := sn[i] END;
                    INC(i)
                  END
                END;
                nume[i] := 0X;
                sz := SYSTEM.GET32(x + 28); dosar := 0; IF Bit(SYSTEM.GET8(x + 11), 4) THEN dosar := 1; sz := 0 END;
                gasit := TRUE; gata := TRUE
              ELSE DEC(k)
              END
            END;
            areL := FALSE
          END;
          INC(e)
        END;
        IF ~gata THEN c := Fat(c) END
      END
    END
    RETURN gasit
  END Element;

  PROCEDURE Pozitie*(h, p: INTEGER): INTEGER;   (* fisier deschis pentru citit: mergi la p; p < 0: doar spune unde e *)
    VAR r, c, cc, i: INTEGER;
  BEGIN r := -1;
    IF (h >= 0) & (h < NH) & (hMod[h] # 0) THEN
      IF (hMod[h] = 1) & (p >= 0) THEN
        IF p > hDir[h] THEN p := hDir[h] END;
        IF hPrim[h] # 0 THEN
          c := p DIV csize; IF (p > 0) & (p MOD csize = 0) THEN DEC(c) END;
          cc := 0; IF hPoz[h] > 0 THEN cc := (hPoz[h] - 1) DIV csize END;
          IF c # cc THEN
            hCl[h] := hPrim[h]; i := 0; WHILE i < c DO hCl[h] := Fat(hCl[h]); INC(i) END;
            Rd(Lba(hCl[h]), spc, Hb(h))
          END
        END;
        hPoz[h] := p
      END;
      r := hPoz[h]
    END
    RETURN r
  END Pozitie;

  PROCEDURE Marime*(h: INTEGER): INTEGER;   (* marimea fisierului deschis (scris: cat s-a scris) *)
    VAR r: INTEGER;
  BEGIN r := -1;
    IF (h >= 0) & (h < NH) THEN IF hMod[h] = 1 THEN r := hDir[h] ELSIF hMod[h] = 2 THEN r := hPoz[h] END END
    RETURN r
  END Marime;

  PROCEDURE FatMonteaza(): BOOLEAN;
    VAR ok: BOOLEAN; h: INTEGER;
  BEGIN
    fsec := m + 0C000H; ent := m + 0D000H; dirb := m + 40000H; fcur := -1; urm := 3; scrisFs := FALSE;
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
    Spune("FAT32: partitia la "); SpuneNr(part); Spune(", cluster de "); SpuneNr(csize); Spune(" octeti");
    IF ~ok THEN Spune(" - NU e FAT32") END; SpuneLn;
    FOR h := 0 TO NH - 1 DO hMod[h] := 0 END
    RETURN ok
  END FatMonteaza;

  (* ---------- USB: controlerul si stickul ---------- *)

  PROCEDURE Porneste(b, s, f: INTEGER): BOOLEAN;
    VAR cl, hcs1, hcs2, hcc, sp, i, t0, x, p, ps: INTEGER; ok: BOOLEAN;
  BEGIN
    bar := Si(Pci(b, s, f, 10H), -16);
    IF (Si(Pci(b, s, f, 10H), 6) = 4) & (Pci(b, s, f, 14H) # 0) THEN   (* Fat4: BAR de 64 de biti, peste 4 GB: *)
      bar := -400000H + Si(Pci(b, s, f, 10H), 1FFFF0H)                (* nucleul (metal10) il arata la 0FFC00000H *)
    END;
    PciScrie(b, s, f, 4, Pune1(Pune1(Pci(b, s, f, 4), 1), 2));
    cl := Bits(R(bar), 0, 8); op := bar + cl;
    hcs1 := R(bar + 4); hcs2 := R(bar + 8); hcc := R(bar + 10H);
    db := bar + Si(R(bar + 14H), -4); rt := bar + Si(R(bar + 18H), -32);
    maxp := Bits(hcs1, 24, 8); IF Bit(hcc, 2) THEN csz := 64 ELSE csz := 32 END;
    sp := Bits(hcs2, 27, 5) + Bits(hcs2, 21, 5) * 32;
    (* preluarea de la BIOS (USB Legacy Support) *)
    x := bar + Bits(hcc, 16, 16) * 4;
    IF x # bar THEN
      i := 0;
      WHILE (i < 32) & (Bits(R(x), 0, 8) # 1) & (Bits(R(x), 8, 8) # 0) DO x := x + Bits(R(x), 8, 8) * 4; INC(i) END;
      IF Bits(R(x), 0, 8) = 1 THEN
        W(x, Pune1(R(x), 24)); t0 := Ceas.Ms();
        WHILE Bit(R(x), 16) & (Ceas.Ms() - t0 < 1000) DO END;
        W(x + 4, LSL(7, 29));   (* fara SMI, sterge starile *)
        Spune("BIOS a predat controlerul USB"); SpuneLn
      END
    END;
    Spune("xHCI: "); SpuneNr(maxp); Spune(" porturi, scratchpad "); SpuneNr(sp); SpuneLn;
    W(op, Pune0(R(op), 0)); t0 := Ceas.Ms(); WHILE ~Bit(R(op + 4), 0) & (Ceas.Ms() - t0 < 1000) DO END;
    W(op, Pune1(R(op), 1)); t0 := Ceas.Ms(); WHILE Bit(R(op), 1) & (Ceas.Ms() - t0 < 1000) DO END;
    t0 := Ceas.Ms(); WHILE Bit(R(op + 4), 11) & (Ceas.Ms() - t0 < 1000) DO END;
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
      W(op, Pune1(R(op), 0)); t0 := Ceas.Ms(); WHILE Bit(R(op + 4), 0) & (Ceas.Ms() - t0 < 1000) DO END;
      ok := ~Bit(R(op + 4), 0);
      FOR p := 1 TO maxp DO   (* curent pe porturi *)
        ps := R(op + 400H + 10H * (p - 1)); IF ~Bit(ps, 9) THEN W(op + 400H + 10H * (p - 1), Si(ps, 0E00C3E0H) + 200H) END
      END
    END
    RETURN ok
  END Porneste;

  PROCEDURE Stocare(slot, port, viteza: INTEGER): BOOLEAN;   (* e stick? daca da, il configureaza *)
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
      r := Seteaza(slot, 9, cfg);
      dciIn := ein * 2 + 1; dciOut := eout * 2; IF dciIn > dciOut THEN mx := dciIn ELSE mx := dciOut END;
      Zero(inctx, 1000H); Zero(rin, 1000H); Zero(rout, 1000H); ii := 0; ic := 1; oi := 0; oc := 1;
      W(inctx + 4, 1 + LSL(1, dciIn) + LSL(1, dciOut));
      sc := inctx + csz; W(sc, mx * LSL(1, 27) + viteza * LSL(1, 20)); W(sc + 4, port * 65536);
      e := inctx + (dciIn + 1) * csz; W(e + 4, 3 * 2 + 6 * 8 + mpin * 65536); W(e + 8, rin + 1); W(e + 16, 3072);
      e := inctx + (dciOut + 1) * csz; W(e + 4, 3 * 2 + 2 * 8 + mpout * 65536); W(e + 8, rout + 1); W(e + 16, 3072);
      r := Comanda(inctx, 0, 0, 12 * 1024 + slot * LSL(1, 24));
      ok := r = 1
    END
    RETURN ok
  END Stocare;

  PROCEDURE Dispozitiv(port, k: INTEGER): BOOLEAN;   (* adresa pentru dispozitivul din port; TRUE daca e stick *)
    VAR pa, s, viteza, slot, r, mps, sc, e0, t0: INTEGER; ok: BOOLEAN;
  BEGIN
    ok := FALSE;
    pa := op + 400H + 10H * (port - 1); s := R(pa);
    IF ~Bit(s, 1) THEN
      W(pa, Si(s, 0E00C3E0H) + 10H);
      t0 := Ceas.Ms(); WHILE ~Bit(R(pa), 21) & (Ceas.Ms() - t0 < 1000) DO END;
      W(pa, Si(R(pa), 0E00C3E0H) + LSL(1, 21)); Ceas.Asteapta(20)
    END;
    s := R(pa); viteza := Bits(s, 10, 4);
    IF Bit(s, 1) THEN
      r := Comanda(0, 0, 0, 9 * 1024); slot := Bits(evC, 24, 8);
      IF r = 1 THEN
        outctx := m + 68000H + k * 2000H; ep0r := outctx + 1000H; Zero(outctx, 2000H); e0i := 0; e0c := 1;
        IF viteza = 4 THEN mps := 512 ELSIF viteza = 3 THEN mps := 64 ELSE mps := 8 END;
        Zero(inctx, 1000H); sc := inctx + csz; e0 := inctx + 2 * csz;
        W(inctx + 4, 3); W(sc, LSL(1, 27) + viteza * LSL(1, 20)); W(sc + 4, port * 65536);
        W(e0 + 4, 3 * 2 + 4 * 8 + mps * 65536); W(e0 + 8, ep0r + 1); W(e0 + 12, 0); W(e0 + 16, 8);
        W(dcbaa + slot * 8, outctx); W(dcbaa + slot * 8 + 4, 0);
        r := Comanda(inctx, 0, 0, 11 * 1024 + slot * LSL(1, 24));
        IF r = 1 THEN
          r := Descriptor(slot, 100H, 0, 18);
          Spune("port "); SpuneNr(port); Spune(": USB "); SpuneNr(SYSTEM.GET8(buf + 3)); Spune(", clasa "); SpuneNr(SYSTEM.GET8(buf + 4));
          IF r = 1 THEN ok := Stocare(slot, port, viteza) END;
          IF ok THEN Spune(" - stick") END; SpuneLn
        END
      END
    END
    RETURN ok
  END Dispozitiv;

  PROCEDURE Monteaza*(): BOOLEAN;   (* gaseste stickul si FAT32-ul de pe el *)
    VAR b, s, f, p, k: INTEGER; gasit: BOOLEAN;
  BEGIN
    montat := FALSE; gasit := FALSE; b := 0;
    WHILE ~montat & (b < 8) DO
      s := 0;
      WHILE ~montat & (s < 32) DO
        f := 0;
        WHILE ~montat & (f < 8) DO
          IF (Pci(b, s, f, 0) MOD 65536 # 0FFFFH) & (Pci(b, s, f, 8) DIV 256 MOD 1000000H = 0C0330H) THEN
            gasit := TRUE;
            IF Porneste(b, s, f) THEN
              Ceas.Asteapta(500); k := 0; p := 1;
              WHILE ~montat & (p <= maxp) & (k < 8) DO
                IF Bit(R(op + 400H + 10H * (p - 1)), 0) THEN
                  IF Dispozitiv(p, k) & Pregateste() THEN montat := FatMonteaza() END;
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
    IF ~gasit THEN Spune("fara controler USB xHCI"); SpuneLn
    ELSIF ~montat THEN Spune("n-am gasit un stick FAT32"); SpuneLn
    END
    RETURN montat
  END Monteaza;

BEGIN
  montat := FALSE; vorbeste := TRUE
END Fat7.
