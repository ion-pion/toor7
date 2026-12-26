MODULE Net2;  (* NET 2 (23 dec 2026, Toor7-91): Net1, and the laptop is a file server for the house:
       GET /files              the page (made for a phone): send, open, listen, save, delete
       GET /files/list         {"free":MB,"files":[["MUSIC","name",bytes], ...]}
       GET /files/MUSIC/NAME   the file, straight from the disk, of any size; "Range" is understood (a song can be moved in)
       PUT /files/NAME         a new file, straight onto the disk, into the folder of its kind (Share1); or /files/MUSIC/NAME
       DELETE /files/MUSIC/NAME      GET /files/check: is the password right?
       PUT and DELETE want the password, as /update does. Reading does not: it is the shared folder of the house.
       The files are also in the cube (/api/cub, /f/X,Y,Z/NAME), so Toor7 on the phone and on Fedora can BRING them.
     Only addresses of the house are answered (10.x, 172.16-31.x, 192.168.x, 169.254.x, 100.64-127.x), never one from the internet.
     It stays on: the address from the router is asked for again before its time runs out; a browser that went away is dropped.
     The name: "toor7" is told to the router, and toor7.local is answered (mDNS), so nobody has to know the number.
     The other side's window is respected, three equal answers send the lost piece again. GET /api/origin (see Share1).
   NET 1 (15 dec 2026): English edition of Retea14 - the network of the Toor7 kernel, written in Oberon.
     The card (Intel e1000 in QEMU, Realtek 8101/8168/8169 through IO ports on the laptop), ARP, DHCP, ping,
     TCP on 564 (Styx/9P: every connection has its own fids in Cube1, on channel 1 + connection),
     the corner machines (Tversion "Cube-corner K NAME", or the Romanian "Cub-colt K NAME" that colt.py sends;
       messages 200 list, 210 request, 211 piece),
     the browser on port 80:  /  /api/cub  /f/X,Y,Z/NAME.
     The network in the cube. Pion: "I don't want it like Linux. We have the three-dimensional cube".
       Fairies get no sockets: a link to the world is a CELL of the cube, on layer z = 5 (49 cells).
       The cell is chosen from the address name (djb2 of "name:port" MOD 49, then the next free one), so the same place
       in the world always falls into the same cell. The fairy works only with the cell number c = y * 7 + x (call 13):
         0 open("name:port") -> c    1 state(c)    2 send(c, data)    3 receive(c, loc)    4 close(c)    5 reason(c)
         6 ip(c, loc) -> 4 bytes once a "name:0" cell has resolved its name (DNS for Linux programs)
         7 available(c) -> how many bytes wait in the cell (-1 = closed), for poll.
       The kernel does the whole way itself: the name through DNS (the server given by DHCP), ARP to the router, TCP that it
       calls (SYN with MSS, window = how much room is left in the cell), then the data flows through the cell.
       The links show in /api/cub (kind 3).
     Updates through the browser (Update1), with the password (header X-Password, or the older X-Parola):
       GET /update (the page with "choose file" + Send, good on a phone), GET /update/status (the log),
       GET /update/reboot, PUT /update/NAME (the file as body; e.g. curl -T CUB3D.ELF http://IP/update/CUB3D.ELF).
       The old Romanian paths /actualizare... still work. The body of a PUT does not go through the 16 KB connection
       buffer: it goes straight into a block of its size.
     The terminal in the browser: GET /terminal (the page), /terminal/text?from=N (the new lines + the prompt),
       /terminal/write?LINE, /terminal/ctrlc, /terminal/ctrld; all need the password (the one shown on F1).
       The line reaches the kernel or the Oberon through Remote1, as if typed on the keyboard; a word M.P on the page is a command (touch it).
     The kernel starts the "net" task only if the command line contains "cubenet" (or the older "cubretea"), and calls Run.
     From the kernel it needs only Nucleu31 (the clock, sleep, the lock, the page) and the memory from Nucleu30.
     History: Retea7 10.12.2026 (replaced net30.c) .. Retea14 15.12.2026.
     Pion & Claude, 10.12.2026 / 15.12.2026 *)

  IMPORT SYSTEM, Out, File, Cube1, KCube, KNet, Update1, Log1, KConsole, Remote1, Watch1, Files2, Share1, KLink;

  CONST
    NR = 32;          (* descriptors in each direction *)
    PORT = 564;       (* Styx *)
    LINKS = 26;         (* TCP connections at once: 0..9 listening (564, 80), 10..25 the fairies' links *)
    CL0 = 10; ZL = 5; CLIENT = 7;
    CNAME = 1; CARP = 2; CSYN = 3; CLINK = 4; CCLOSE = 5; CFAIL = 6; CDONE = 7;   (* CDONE: the name resolved, a cell without TCP *)
    BUF = 16384;      (* output per connection *)
    IB = 36864;       (* Toor7-100: input per connection; at most 25 packets on the way, the ring of the card has 32 *)
    MSIZE = 8192;     (* the largest 9P message *)
    REQS = 32;
    FAIRIES = 64;
    FREE = 0; SYN = 1; LINKED = 2;
    PIECE = 32768;    (* a file that comes goes onto the disk in pieces of this size *)

  VAR
    mem: ARRAY 42000 OF INTEGER;      (* descriptors and buffers for the card, the packets, the Cube's answers *)
    lb: ARRAY LINKS * 13312 OF INTEGER;  (* the input and output of every connection *)
    lh: ARRAY LINKS * 4 OF INTEGER;     (* IP (4) and MAC (6) of the other side, per connection *)
    me: ARRAY 16 OF INTEGER;          (* mac 0, ip 8, router 12, mask 16, offer 20, server 24, pseudo-header 32 *)
    arp: ARRAY 8 * 4 OF INTEGER; narp: INTEGER;
    lastLine: INTEGER;                (* the number of the last line that came from the phone (Terminal) *)
    m, rxr, txr, rxb, txb, ie, pk, r30, cm: INTEGER;
    ctype, bar, io, rxi, txi, ipid, xid, phase, dt: INTEGER;
    hasIp: BOOLEAN;
    st, port, lport, una, nxt, rcv, nin, nout, tt, corner, big, nbig, pbig, fin: ARRAY LINKS OF INTEGER;
    cf, cc, ctag: ARRAY REQS OF INTEGER;   (* the requests to machines: used, who read, tag *)
    current: INTEGER;                           (* the connection talking to the Cube now (-1 = another) *)
    hb, hn, hc: INTEGER;                     (* the browser's answer, being built *)
    nm: ARRAY 64 OF CHAR;
    sb: ARRAY 160 OF CHAR;
    text: ARRAY 2112 OF CHAR;
    dd: ARRAY 8 OF INTEGER;
    address*: ARRAY 20 OF CHAR;               (* the IP received through DHCP, as text ("" until then) *)
    cA, cN, cAm: ARRAY LINKS OF INTEGER;       (* the body of a PUT: block, how much is needed, how much came *)
    cName: ARRAY LINKS OF ARRAY 64 OF CHAR;
    (* the fairies' links, the cells of layer z = 5 *)
    cst, cell, cfairy, ct, cn, c0, cfer: ARRAY LINKS OF INTEGER;
    chost: ARRAY LINKS OF ARRAY 64 OF CHAR;
    cwhy: ARRAY LINKS OF ARRAY 48 OF CHAR;
    cellLink: ARRAY 49 OF INTEGER;
    newPort: INTEGER; cardOk, cardKnown, cellDone: BOOLEAN;
    hop: ARRAY 2 OF INTEGER;
    (* files that come and go (Toor7-91) *)
    sH, sN: ARRAY LINKS OF INTEGER;            (* a file being sent: its handle, how many bytes are left *)
    uH, uB: ARRAY LINKS OF INTEGER;            (* a file being received: its handle, how much waits in the block cA *)
    pw, ta, dup: ARRAY LINKS OF INTEGER;       (* the window of the other side, when we last heard it, equal answers in a row *)
    uK: ARRAY LINKS OF INTEGER; uName: ARRAY LINKS OF ARRAY 200 OF CHAR;   (* its folder and its name *)
    nshare*: INTEGER;                          (* how many files came since the start *)
    ttl: INTEGER;                              (* how many routers a packet may pass: 64; 255 for the answers of toor7.local *)
    lease, tLease: INTEGER;                    (* the address from the router: for how long (ms), since when *)
    told: INTEGER;                             (* how many times we said our name *)
    house: BOOLEAN;                            (* the answer is about the files of the house *)

  (* ---------- tools ---------- *)
  PROCEDURE Bit(x, k: INTEGER): BOOLEAN;
  BEGIN RETURN ODD(ASR(x, k))
  END Bit;

  PROCEDURE And(x, y: INTEGER): INTEGER;   (* x AND y *)
    VAR r, k: INTEGER;
  BEGIN r := 0; FOR k := 0 TO 31 DO IF Bit(x, k) & Bit(y, k) THEN r := r + LSL(1, k) END END; RETURN r
  END And;

  PROCEDURE Put1(x, k: INTEGER): INTEGER;
  BEGIN IF ~Bit(x, k) THEN x := x + LSL(1, k) END; RETURN x
  END Put1;

  PROCEDURE R(a: INTEGER): INTEGER;
  BEGIN RETURN SYSTEM.GET32(a)
  END R;

  PROCEDURE W(a, v: INTEGER);
  BEGIN SYSTEM.PUT32(a, v)
  END W;

  PROCEDURE G(a: INTEGER): INTEGER;
  BEGIN RETURN SYSTEM.GET8(a)
  END G;

  PROCEDURE P(a, v: INTEGER);
  BEGIN SYSTEM.PUT8(a, v MOD 256)
  END P;

  PROCEDURE G16(a: INTEGER): INTEGER;   (* most significant byte first, as on the network *)
  BEGIN RETURN G(a) * 256 + G(a + 1)
  END G16;

  PROCEDURE P16(a, v: INTEGER);
  BEGIN P(a, ASR(v, 8)); P(a + 1, v)
  END P16;

  PROCEDURE G32(a: INTEGER): INTEGER;
  BEGIN RETURN LSL(G(a), 24) + LSL(G(a + 1), 16) + LSL(G(a + 2), 8) + G(a + 3)
  END G32;

  PROCEDURE P32(a, v: INTEGER);
  BEGIN P(a, ASR(v, 24)); P(a + 1, ASR(v, 16)); P(a + 2, ASR(v, 8)); P(a + 3, v)
  END P32;

  PROCEDURE GL(a, k: INTEGER): INTEGER;   (* k bytes, least significant first (as in 9P) *)
    VAR v, i: INTEGER;
  BEGIN v := 0; FOR i := k - 1 TO 0 BY -1 DO v := LSL(v, 8) + G(a + i) END; RETURN v
  END GL;

  PROCEDURE PL(a, v, k: INTEGER);
    VAR i: INTEGER;
  BEGIN FOR i := 0 TO k - 1 DO P(a + i, v); v := ASR(v, 8) END
  END PL;

  PROCEDURE Copy(d, s, n: INTEGER);   (* forwards: works also when d < s overlap *)
    VAR i: INTEGER;
  BEGIN FOR i := 0 TO n - 1 DO SYSTEM.PUT8(d + i, SYSTEM.GET8(s + i)) END
  END Copy;

  PROCEDURE Zero(d, n: INTEGER);
    VAR i: INTEGER;
  BEGIN FOR i := 0 TO n - 1 DO SYSTEM.PUT8(d + i, 0) END
  END Zero;

  PROCEDURE Same(a, b, n: INTEGER): BOOLEAN;
    VAR i: INTEGER; e: BOOLEAN;
  BEGIN e := TRUE; FOR i := 0 TO n - 1 DO IF G(a + i) # G(b + i) THEN e := FALSE END END; RETURN e
  END Same;

  PROCEDURE Len(s: ARRAY OF CHAR): INTEGER;
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO INC(i) END; RETURN i
  END Len;

  PROCEDURE LenM(a: INTEGER): INTEGER;   (* a C string from memory *)
    VAR i: INTEGER;
  BEGIN i := 0; WHILE G(a + i) # 0 DO INC(i) END; RETURN i
  END LenM;

  PROCEDURE SameS(a, b: ARRAY OF CHAR): BOOLEAN;
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(a)) & (i < LEN(b)) & (a[i] # 0X) & (a[i] = b[i]) DO INC(i) END
    RETURN ((i = LEN(a)) OR (a[i] = 0X)) & ((i = LEN(b)) OR (b[i] = 0X))
  END SameS;

  PROCEDURE Ms(): INTEGER;
  BEGIN RETURN KNet.Ms()
  END Ms;

  PROCEDURE Wait(ms: INTEGER);
    VAR t: INTEGER;
  BEGIN t := Ms(); WHILE Ms() - t < ms DO KNet.Sleep(1) END
  END Wait;

  PROCEDURE Alloc(n: INTEGER): INTEGER;
    VAR a: INTEGER;
  BEGIN KNet.Lock; a := KCube.Alloc(n); KNet.Unlock; RETURN a
  END Alloc;

  PROCEDURE Free(a: INTEGER);
  BEGIN IF a # 0 THEN KNet.Lock; KCube.Free(a); KNet.Unlock END
  END Free;

  (* ---------- writing to the screen / serial ---------- *)
  PROCEDURE N(x: INTEGER);
  BEGIN Out.Int(x, 0)
  END N;

  PROCEDURE Hex(x, digits: INTEGER);
    VAR d: ARRAY 8 OF CHAR; i, v: INTEGER;
  BEGIN
    FOR i := 7 TO 0 BY -1 DO
      v := x MOD 16; x := ASR(x, 4);
      IF v < 10 THEN d[i] := CHR(ORD("0") + v) ELSE d[i] := CHR(ORD("a") + v - 10) END
    END;
    FOR i := 8 - digits TO 7 DO Out.Char(d[i]) END
  END Hex;

  PROCEDURE IpText(a: INTEGER);   (* address <- a.b.c.d *)
    VAR i, k, v: INTEGER; t: ARRAY 4 OF CHAR;
  BEGIN k := 0;
    FOR i := 0 TO 3 DO
      v := G(a + i);
      IF v >= 100 THEN address[k] := CHR(ORD("0") + v DIV 100); INC(k) END;
      IF v >= 10 THEN address[k] := CHR(ORD("0") + v DIV 10 MOD 10); INC(k) END;
      address[k] := CHR(ORD("0") + v MOD 10); INC(k);
      IF i < 3 THEN address[k] := "."; INC(k) END
    END;
    address[k] := 0X; t[0] := 0X
  END IpText;

  PROCEDURE ShowIp(a: INTEGER);
  BEGIN N(G(a)); Out.Char("."); N(G(a + 1)); Out.Char("."); N(G(a + 2)); Out.Char("."); N(G(a + 3))
  END ShowIp;

  PROCEDURE MAC(): INTEGER; BEGIN RETURN SYSTEM.ADR(me[0]) END MAC;
  PROCEDURE IP(): INTEGER; BEGIN RETURN SYSTEM.ADR(me[0]) + 8 END IP;
  PROCEDURE DNS(): INTEGER; BEGIN RETURN SYSTEM.ADR(me[0]) + 52 END DNS;
  PROCEDURE LIP(L: INTEGER): INTEGER; BEGIN RETURN SYSTEM.ADR(lh[0]) + L * 16 END LIP;
  PROCEDURE LMAC(L: INTEGER): INTEGER; BEGIN RETURN SYSTEM.ADR(lh[0]) + L * 16 + 4 END LMAC;
  PROCEDURE LIN(L: INTEGER): INTEGER; BEGIN RETURN SYSTEM.ADR(lb[0]) + L * (IB + BUF) END LIN;
  PROCEDURE LOUT(L: INTEGER): INTEGER; BEGIN RETURN SYSTEM.ADR(lb[0]) + L * (IB + BUF) + IB END LOUT;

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

  (* ---------- Intel e1000 (QEMU) ---------- *)
  PROCEDURE EInit;
    VAR i, d, lo, hi, t0: INTEGER;
  BEGIN
    W(bar, Put1(R(bar), 26)); Wait(10);
    t0 := Ms(); WHILE Bit(R(bar), 26) & (Ms() - t0 < 500) DO KNet.Sleep(1) END;
    W(bar, Put1(Put1(R(bar), 6), 5));   (* SLU, ASDE *)
    lo := R(bar + 5400H); hi := R(bar + 5404H);
    FOR i := 0 TO 3 DO P(MAC() + i, ASR(lo, 8 * i)) END; P(MAC() + 4, hi); P(MAC() + 5, ASR(hi, 8));
    FOR i := 0 TO 127 DO W(bar + 5200H + i * 4, 0) END;
    FOR i := 0 TO NR - 1 DO d := rxr + i * 16; W(d, rxb + i * 2048); W(d + 4, 0); W(d + 8, 0); W(d + 12, 0) END;
    W(bar + 2800H, rxr); W(bar + 2804H, 0); W(bar + 2808H, NR * 16); W(bar + 2810H, 0); W(bar + 2818H, NR - 1);
    W(bar + 100H, 2 + 16 + 8000H + 4000000H);   (* EN, MPE (the questions for toor7.local come to a group), BAM, SECRC, 2048 *)
    FOR i := 0 TO NR - 1 DO d := txr + i * 16; W(d, txb + i * 2048); W(d + 4, 0); W(d + 8, 0); W(d + 12, 1) END;
    W(bar + 3800H, txr); W(bar + 3804H, 0); W(bar + 3808H, NR * 16); W(bar + 3810H, 0); W(bar + 3818H, 0);
    W(bar + 410H, 10 + 10 * 1024 + 10 * 100000H);
    W(bar + 400H, 2 + 8 + 15 * 16 + 64 * 4096);
    rxi := 0; txi := 0
  END EInit;

  PROCEDURE ESend(n: INTEGER);
    VAR d, i: INTEGER;
  BEGIN
    d := txr + txi * 16;
    i := 0; WHILE (i < 100000) & ~Bit(G(d + 12), 0) DO INC(i) END;   (* the descriptor is ours again *)
    Copy(txb + txi * 2048, ie, n);
    W(d + 8, n + 0B000000H); W(d + 12, 0); txi := (txi + 1) MOD NR; W(bar + 3818H, txi)
  END ESend;

  PROCEDURE EReceive(): INTEGER;
    VAR d, n: INTEGER;
  BEGIN
    d := rxr + rxi * 16; n := 0;
    IF Bit(G(d + 12), 0) THEN
      n := R(d + 8) MOD 10000H; IF n > 1600 THEN n := 1600 END; Copy(pk, rxb + rxi * 2048, n);
      W(d + 12, 0); W(bar + 2818H, rxi); rxi := (rxi + 1) MOD NR
    END;
    RETURN n
  END EReceive;

  (* ---------- Realtek 8101/8168/8169 (the laptop), through IO ports ---------- *)
  PROCEDURE RCap(i: INTEGER): INTEGER;   (* owned by the card, last?, 2047 bytes *)
    VAR v: INTEGER;
  BEGIN v := LSL(1, 31) + 2047; IF i = NR - 1 THEN v := v + LSL(1, 30) END; RETURN v
  END RCap;

  PROCEDURE RInit;
    VAR i, d, t0: INTEGER;
  BEGIN
    SYSTEM.OUT8(io + 37H, 10H); t0 := Ms();
    WHILE Bit(SYSTEM.IN8(io + 37H), 4) & (Ms() - t0 < 500) DO KNet.Sleep(1) END;
    FOR i := 0 TO 5 DO P(MAC() + i, SYSTEM.IN8(io + i)) END;
    SYSTEM.OUT8(io + 50H, 0C0H);   (* unlock the configuration *)
    SYSTEM.OUT16(io + 0E0H, Put1(Put1(SYSTEM.IN16(io + 0E0H), 3), 5));
    SYSTEM.OUT16(io + 0DAH, 1536);
    SYSTEM.OUT8(io + 0ECH, 3BH);
    FOR i := 0 TO NR - 1 DO d := rxr + i * 16; W(d, RCap(i)); W(d + 4, 0); W(d + 8, rxb + i * 2048); W(d + 12, 0) END;
    FOR i := 0 TO NR - 1 DO d := txr + i * 16; IF i = NR - 1 THEN W(d, LSL(1, 30)) ELSE W(d, 0) END; W(d + 4, 0); W(d + 8, txb + i * 2048); W(d + 12, 0) END;
    SYSTEM.OUT32(io + 20H, txr); SYSTEM.OUT32(io + 24H, 0); SYSTEM.OUT32(io + 0E4H, rxr); SYSTEM.OUT32(io + 0E8H, 0);
    SYSTEM.OUT8(io + 37H, 0CH);   (* RE, TE *)
    SYSTEM.OUT32(io + 40H, 3000000H + 700H);
    SYSTEM.OUT32(io + 44H, 0E000H + 700H + 0FH);
    SYSTEM.OUT32(io + 8, -1); SYSTEM.OUT32(io + 0CH, -1);
    SYSTEM.OUT16(io + 3CH, 0); SYSTEM.OUT16(io + 3EH, 0FFFFH);   (* no interrupts *)
    SYSTEM.OUT8(io + 50H, 0);
    rxi := 0; txi := 0
  END RInit;

  PROCEDURE RSend(n: INTEGER);
    VAR d, v, i: INTEGER;
  BEGIN
    d := txr + txi * 16;
    i := 0; WHILE (i < 100000) & Bit(R(d), 31) DO INC(i) END;
    Copy(txb + txi * 2048, ie, n);
    v := LSL(1, 31) + LSL(1, 29) + LSL(1, 28) + n; IF txi = NR - 1 THEN v := v + LSL(1, 30) END;
    W(d, v); txi := (txi + 1) MOD NR;
    SYSTEM.OUT8(io + 38H, 40H)
  END RSend;

  PROCEDURE RReceive(): INTEGER;
    VAR d, o, n: INTEGER;
  BEGIN
    d := rxr + rxi * 16; o := R(d); n := 0;
    IF ~Bit(o, 31) THEN
      n := o MOD 4000H - 4; IF n < 0 THEN n := 0 END; IF n > 1600 THEN n := 1600 END;
      Copy(pk, rxb + rxi * 2048, n);
      W(d, RCap(rxi)); rxi := (rxi + 1) MOD NR
    END;
    RETURN n
  END RReceive;

  PROCEDURE Send(n: INTEGER);
  BEGIN
    IF n < 60 THEN Zero(ie + n, 60 - n); n := 60 END;
    IF ctype = 1 THEN ESend(n) ELSE RSend(n) END
  END Send;

  PROCEDURE Receive(): INTEGER;
    VAR n: INTEGER;
  BEGIN IF ctype = 1 THEN n := EReceive() ELSE n := RReceive() END; RETURN n
  END Receive;

  PROCEDURE Card(): BOOLEAN;
    VAR b, s, f, b0, s0, f0, v, id, cp, pm, k: INTEGER; good: BOOLEAN;
  BEGIN
    b0 := -1; s0 := 0; f0 := 0; id := 0;
    FOR b := 0 TO 15 DO FOR s := 0 TO 31 DO FOR f := 0 TO 7 DO
      IF b0 < 0 THEN
        v := Pci(b, s, f, 0);
        IF (v MOD 10000H # 0FFFFH) & (ASR(Pci(b, s, f, 8), 16) MOD 10000H = 200H) THEN id := v; b0 := b; s0 := s; f0 := f END
      END
    END END END;
    good := b0 >= 0; Watch1.Net(2);
    IF ~good THEN Out.String("Net2: no wired network card found"); Out.Ln
    ELSE
      cp := Pci(b0, s0, f0, 34H) MOD 256; k := 0;   (* wake to D0, if it slept *)
      WHILE (cp # 0) & (k < 20) DO
        v := Pci(b0, s0, f0, cp);
        IF v MOD 256 = 1 THEN
          pm := Pci(b0, s0, f0, cp + 4);
          IF pm MOD 4 # 0 THEN PciWrite(b0, s0, f0, cp + 4, pm - pm MOD 4); Wait(50) END
        END;
        cp := ASR(v, 8) MOD 256; INC(k)
      END;
      Watch1.Net(3);
      PciWrite(b0, s0, f0, 4, Put1(Put1(Put1(Pci(b0, s0, f0, 4), 0), 1), 2));   (* IO, memory, DMA *)
      m := (SYSTEM.ADR(mem[0]) + 4095) DIV 4096 * 4096;
      rxr := m; txr := m + 1000H; rxb := m + 2000H; txb := m + 12000H;
      ie := m + 22000H; pk := m + 22800H; r30 := m + 23000H; cm := m + 25000H;
      Zero(m, 25400H);
      v := Pci(b0, s0, f0, 10H);
      IF id MOD 10000H = 8086H THEN ctype := 1; bar := And(v, -16); EInit
      ELSIF (id MOD 10000H = 10ECH) & (ASR(id, 16) MOD 10000H # 8139H) & Bit(v, 0) THEN ctype := 2; io := And(v, -4); RInit
      ELSE good := FALSE
      END;
      Watch1.Net(4);
      Out.String("Net2: card "); Hex(id MOD 10000H, 4); Out.Char(":"); Hex(ASR(id, 16) MOD 10000H, 4);
      IF ~good THEN Out.String(" - not known yet")
      ELSE
        IF ctype = 1 THEN Out.String(" (e1000)") ELSE Out.String(" (Realtek)") END;
        Out.String(", MAC "); FOR k := 0 TO 5 DO Hex(G(MAC() + k), 2); IF k < 5 THEN Out.Char(":") END END
      END;
      Out.Ln
    END
    RETURN good
  END Card;

  (* ---------- Ethernet, ARP, IPv4 ---------- *)
  PROCEDURE ArpKeep(ip, mac: INTEGER);
    VAR i, k: INTEGER;
  BEGIN k := -1;
    FOR i := 0 TO narp - 1 DO IF Same(SYSTEM.ADR(arp[0]) + i * 16, ip, 4) THEN k := i END END;
    IF k < 0 THEN IF narp < 8 THEN k := narp; INC(narp) ELSE k := 7 END END;
    Copy(SYSTEM.ADR(arp[0]) + k * 16, ip, 4); Copy(SYSTEM.ADR(arp[0]) + k * 16 + 4, mac, 6)
  END ArpKeep;

  PROCEDURE Sum(a, n, s: INTEGER): INTEGER;   (* the internet checksum, folded, without the complement *)
    VAR i: INTEGER;
  BEGIN
    i := 0; WHILE i + 1 < n DO s := s + G16(a + i); i := i + 2 END;
    IF ODD(n) THEN s := s + G(a + n - 1) * 256 END;
    WHILE s >= 10000H DO s := s MOD 10000H + s DIV 10000H END;
    RETURN s
  END Sum;

  PROCEDURE Eth(dst, t: INTEGER);
  BEGIN Copy(ie, dst, 6); Copy(ie + 6, MAC(), 6); P16(ie + 12, t)
  END Eth;

  PROCEDURE IpSend(dmac, dip, pr, len: INTEGER);   (* the data is already at ie + 34 *)
    VAR h: INTEGER;
  BEGIN
    Eth(dmac, 800H); h := ie + 14;
    P(h, 45H); P(h + 1, 0); P16(h + 2, 20 + len); P16(h + 4, ipid); INC(ipid); P16(h + 6, 4000H);
    P(h + 8, ttl); P(h + 9, pr); P16(h + 10, 0); Copy(h + 12, IP(), 4); Copy(h + 16, dip, 4);
    P16(h + 10, 65535 - Sum(h, 20, 0));
    Send(14 + 20 + len)
  END IpSend;

  PROCEDURE Arp;
    VAR a, r: INTEGER;
  BEGIN a := pk + 14;
    IF (G16(a + 6) = 1) & hasIp & Same(a + 24, IP(), 4) THEN   (* someone asks for us *)
      ArpKeep(a + 14, a + 8);
      Eth(a + 8, 806H); r := ie + 14;
      P16(r, 1); P16(r + 2, 800H); P(r + 4, 6); P(r + 5, 4); P16(r + 6, 2);
      Copy(r + 8, MAC(), 6); Copy(r + 14, IP(), 4); Copy(r + 18, a + 8, 6); Copy(r + 24, a + 14, 4);
      Send(42)
    ELSIF G16(a + 6) = 2 THEN ArpKeep(a + 14, a + 8)
    END
  END Arp;

  (* ---------- DHCP ---------- *)
  PROCEDURE DhcpSend(kind: INTEGER);   (* 1 discover, 3 request, 5 = request again the address we have *)
    VAR u, d, h, k, i: INTEGER;
  BEGIN
    u := ie + 34; d := u + 8; Zero(d, 300);
    P(d, 1); P(d + 1, 1); P(d + 2, 6); P32(d + 4, xid); P16(d + 10, 8000H);
    Copy(d + 28, MAC(), 6);
    P32(d + 236, 63825363H);
    k := 240;
    IF kind = 5 THEN Copy(d + 12, IP(), 4); P(d + k, 53); P(d + k + 1, 1); P(d + k + 2, 3) ELSE P(d + k, 53); P(d + k + 1, 1); P(d + k + 2, kind) END; k := k + 3;
    IF kind = 3 THEN
      P(d + k, 50); P(d + k + 1, 4); Copy(d + k + 2, IP() + 12, 4); k := k + 6;   (* offer: me+20 *)
      P(d + k, 54); P(d + k + 1, 4); Copy(d + k + 2, IP() + 16, 4); k := k + 6    (* server: me+24 *)
    END;
    P(d + k, 12); P(d + k + 1, 5); P(d + k + 2, ORD("t")); P(d + k + 3, ORD("o")); P(d + k + 4, ORD("o")); P(d + k + 5, ORD("r")); P(d + k + 6, ORD("7")); k := k + 7;   (* our name *)
    P(d + k, 55); P(d + k + 1, 4); P(d + k + 2, 1); P(d + k + 3, 3); P(d + k + 4, 6); P(d + k + 5, 51); P(d + k + 6, 255);
    P16(u, 68); P16(u + 2, 67); P16(u + 4, 8 + 300); P16(u + 6, 0);
    FOR i := 0 TO 5 DO P(ie + i, 255) END; Copy(ie + 6, MAC(), 6); P16(ie + 12, 800H);
    h := ie + 14;
    P(h, 45H); P(h + 1, 0); P16(h + 2, 20 + 8 + 300); P16(h + 4, ipid); INC(ipid); P16(h + 6, 0);
    P(h + 8, 64); P(h + 9, 17); P16(h + 10, 0); IF kind = 5 THEN Copy(h + 12, IP(), 4) ELSE Zero(h + 12, 4) END; FOR i := 16 TO 19 DO P(h + i, 255) END;
    P16(h + 10, 65535 - Sum(h, 20, 0));
    Send(14 + 20 + 8 + 300)
  END DhcpSend;

  PROCEDURE Lease(secs: INTEGER);   (* we have the address from now on, for secs seconds; "for ever" and long times count as 12 hours *)
  BEGIN IF (secs < 0) OR (secs > 43200) THEN secs := 43200 ELSIF secs < 120 THEN secs := 120 END; lease := secs * 1000; tLease := Ms()
  END Lease;

  PROCEDURE DhcpGot(d, n: INTEGER);
    VAR kind, k, o, l, secs: INTEGER; srv, gw, mk, dn: ARRAY 4 OF INTEGER;
  BEGIN
    IF (n >= 240) & (G32(d + 4) = xid) & (G(d) = 2) THEN
      kind := 0; secs := 86400; FOR k := 0 TO 3 DO srv[k] := 0; gw[k] := 0; mk[k] := 255; dn[k] := 0 END; mk[3] := 0;
      k := 240;
      WHILE (k + 1 < n) & (G(d + k) # 255) DO
        o := G(d + k); l := G(d + k + 1);
        IF o = 0 THEN INC(k)
        ELSE
          IF o = 53 THEN kind := G(d + k + 2) END;
          IF (o = 54) & (l = 4) THEN FOR o := 0 TO 3 DO srv[o] := G(d + k + 2 + o) END END;
          IF (o = 51) & (l = 4) THEN secs := G32(d + k + 2) END;
          IF (o = 3) & (l >= 4) THEN FOR o := 0 TO 3 DO gw[o] := G(d + k + 2 + o) END END;
          IF (o = 1) & (l = 4) THEN FOR o := 0 TO 3 DO mk[o] := G(d + k + 2 + o) END END;
          IF (o = 6) & (l >= 4) THEN FOR o := 0 TO 3 DO dn[o] := G(d + k + 2 + o) END END;
          k := k + 2 + l
        END
      END;
      IF (kind = 2) & (phase = 1) THEN
        Copy(IP() + 12, d + 16, 4); FOR k := 0 TO 3 DO P(IP() + 16 + k, srv[k]) END;
        phase := 2; DhcpSend(3); dt := Ms()
      ELSIF (kind = 5) & (phase = 4) & Same(IP(), d + 16, 4) THEN phase := 3; Lease(secs)   (* the same address, for a new while *)
      ELSIF (kind = 6) & ((phase = 4) OR (phase = 2)) THEN phase := 1; INC(xid); DhcpSend(1); dt := Ms()   (* the router says no: from the start *)
      ELSIF (kind = 5) & ((phase = 2) OR (phase = 4)) THEN
        Copy(IP(), d + 16, 4);
        FOR k := 0 TO 3 DO P(IP() + 4 + k, gw[k]); P(IP() + 8 + k, mk[k]); P(DNS() + k, dn[k]) END;
        IF dn[0] = 0 THEN Copy(DNS(), IP() + 4, 4) END;   (* no name server: we ask the router *)
        hasIp := TRUE; phase := 3; Lease(secs);
        Out.String("Net2: Cube on the network: "); ShowIp(IP()); Out.String(" port "); N(PORT);
        Out.String("  (Linux: mount -t 9p -o trans=tcp,port=564,version=9p2000 "); ShowIp(IP()); Out.String(" /mnt/cub)"); Out.Ln;
        Out.String("Net2: Cube in the browser: http://"); ShowIp(IP()); Out.String("/"); Out.Ln;
        Out.String("Net2: FILES of the house: http://"); ShowIp(IP()); Out.String("/files  (or http://toor7.local/files)"); Out.Ln;
        Out.String("Net2: updates: http://"); ShowIp(IP()); Out.String("/update"); Out.Ln;
        Out.String("Net2: terminal (from the phone): http://"); ShowIp(IP()); Out.String("/terminal"); Out.Ln;
        Out.String("Net2: names are asked at "); ShowIp(DNS()); Out.String("; fairy connections live on layer z = 5 of the cube"); Out.Ln;
        IpText(IP())
      END
    END
  END DhcpGot;

  (* ---------- TCP: listening on 564 and 80; the fairies' links call out ---------- *)
  PROCEDURE Window(L: INTEGER): INTEGER;   (* the advertised window: for a fairy, how much room is left in its cell *)
    VAR w: INTEGER;
  BEGIN
    IF L >= CL0 THEN w := IB - nin[L]; cfer[L] := w ELSE w := 8192 END
    RETURN w
  END Window;

  PROCEDURE Segment(L, fl, seq, data, n: INTEGER);
    VAR t, ps, s: INTEGER;
  BEGIN
    t := ie + 34;
    P16(t, lport[L]); P16(t + 2, port[L]); P32(t + 4, seq); P32(t + 8, rcv[L]);
    P(t + 12, 50H); P(t + 13, fl); P16(t + 14, Window(L)); P16(t + 16, 0); P16(t + 18, 0);
    IF n > 0 THEN Copy(t + 20, data, n) END;
    ps := SYSTEM.ADR(me[0]) + 32;
    Copy(ps, IP(), 4); Copy(ps + 4, LIP(L), 4); P(ps + 8, 0); P(ps + 9, 6); P16(ps + 10, 20 + n);
    s := Sum(ps, 12, 0); s := Sum(t, 20 + n, s);
    P16(t + 16, 65535 - s);
    IpSend(LMAC(L), LIP(L), 6, 20 + n)
  END Segment;

  PROCEDURE SendFrom(L, o: INTEGER);   (* sends the output from o on, as much as the other side has room for; at least one piece, to ask *)
    VAR k: INTEGER; first: BOOLEAN;
  BEGIN first := TRUE;
    WHILE (o < nout[L]) & (first OR (o < pw[L])) DO
      k := nout[L] - o; IF k > 1400 THEN k := 1400 END;
      Segment(L, 18H, una[L] + o, LOUT(L) + o, k); o := o + k; first := FALSE
    END;
    IF una[L] + o - nxt[L] > 0 THEN nxt[L] := una[L] + o END; tt[L] := Ms()
  END SendFrom;

  PROCEDURE SendAll(L: INTEGER);   (* (re)sends everything not acknowledged *)
  BEGIN SendFrom(L, 0)
  END SendAll;

  PROCEDURE Pump(L: INTEGER);   (* moves from the big answer, then from the file, into the send window *)
    VAR k: INTEGER;
  BEGIN
    IF big[L] # 0 THEN
      k := nbig[L] - pbig[L]; IF k > BUF - nout[L] THEN k := BUF - nout[L] END;
      IF k > 0 THEN Copy(LOUT(L) + nout[L], big[L] + pbig[L], k); nout[L] := nout[L] + k; pbig[L] := pbig[L] + k END;
      IF (pbig[L] >= nbig[L]) & (sN[L] > 0) & (BUF - nout[L] >= 4096) THEN
        k := sN[L]; IF k > BUF - nout[L] THEN k := BUF - nout[L] END;
        k := Files2.Block(sH[L], LOUT(L) + nout[L], k);
        IF k <= 0 THEN sN[L] := 0 ELSE nout[L] := nout[L] + k; sN[L] := sN[L] - k END   (* (the file broke off: the other side sees that bytes are missing) *)
      END;
      k := nxt[L] - una[L]; IF (k < nout[L]) & ((k < pw[L]) OR (k = 0)) THEN SendFrom(L, k) END;
      IF (pbig[L] >= nbig[L]) & (sN[L] = 0) & (nout[L] = 0) & (fin[L] = 0) THEN   (* everything arrived: we close *)
        Free(big[L]); big[L] := 0; IF sH[L] # 0 THEN Files2.Close(sH[L]); sH[L] := 0 END;
        Segment(L, 11H, nxt[L], 0, 0); INC(nxt[L]); fin[L] := 1
      END
    END
  END Pump;

  PROCEDURE AddOut(L, a, n: INTEGER);
  BEGIN IF nout[L] + n <= BUF THEN Copy(LOUT(L) + nout[L], a, n); nout[L] := nout[L] + n END
  END AddOut;

  (* ---------- the fairies' links: the cells of layer z = 5 ---------- *)
  PROCEDURE Prepare;
    VAR i: INTEGER;
  BEGIN
    IF ~cellDone THEN
      FOR i := 0 TO 48 DO cellLink[i] := -1 END;
      FOR i := 0 TO LINKS - 1 DO cst[i] := 0; cell[i] := -1; sH[i] := 0; sN[i] := 0; uH[i] := 0; pw[i] := BUF END;
      newPort := Ms() MOD 9000; cellDone := TRUE
    END
  END Prepare;

  PROCEDURE ArpFind(ip: INTEGER): INTEGER;   (* the slot of ip in the ARP table, -1 *)
    VAR i, k: INTEGER;
  BEGIN k := -1; FOR i := 0 TO narp - 1 DO IF Same(SYSTEM.ADR(arp[0]) + i * 16, ip, 4) THEN k := i END END
    RETURN k
  END ArpFind;

  PROCEDURE ArpAsk(ip: INTEGER);   (* "who has ip?" to everyone *)
    VAR i, r: INTEGER;
  BEGIN
    FOR i := 0 TO 5 DO P(ie + i, 255) END; Copy(ie + 6, MAC(), 6); P16(ie + 12, 806H); r := ie + 14;
    P16(r, 1); P16(r + 2, 800H); P(r + 4, 6); P(r + 5, 4); P16(r + 6, 1);
    Copy(r + 8, MAC(), 6); Copy(r + 14, IP(), 4); Zero(r + 18, 6); Copy(r + 24, ip, 4);
    Send(42)
  END ArpAsk;

  PROCEDURE Hop(dip: INTEGER): INTEGER;   (* where it goes through: dip if it is on our network, otherwise the router *)
    VAR k: INTEGER; home: BOOLEAN;
  BEGIN
    home := TRUE;
    FOR k := 0 TO 3 DO IF And(G(dip + k), G(IP() + 8 + k)) # And(G(IP() + k), G(IP() + 8 + k)) THEN home := FALSE END END;
    IF home THEN Copy(SYSTEM.ADR(hop[0]), dip, 4) ELSE Copy(SYSTEM.ADR(hop[0]), IP() + 4, 4) END
    RETURN SYSTEM.ADR(hop[0])
  END Hop;

  PROCEDURE LinkName(L: INTEGER);   (* nm := "name:port" *)
    VAR i, j, p: INTEGER; d: ARRAY 8 OF CHAR;
  BEGIN
    i := 0; WHILE (i < 50) & (chost[L][i] # 0X) DO nm[i] := chost[L][i]; INC(i) END;
    nm[i] := ":"; INC(i); p := port[L]; j := 0;
    REPEAT d[j] := CHR(ORD("0") + p MOD 10); p := p DIV 10; INC(j) UNTIL p = 0;
    WHILE j > 0 DO DEC(j); nm[i] := d[j]; INC(i) END; nm[i] := 0X
  END LinkName;

  PROCEDURE Say(L: INTEGER; s: ARRAY OF CHAR);
  BEGIN
    LinkName(L);
    Out.String("Net2: cell "); N(cell[L] MOD 7); Out.Char(","); N(cell[L] DIV 7); Out.Char(","); N(ZL);
    Out.String(" ("); Out.String(nm); Out.String("): "); Out.String(s); Out.Ln
  END Say;

  PROCEDURE Fail(L: INTEGER; s: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN
    cst[L] := CFAIL; i := 0; WHILE (i < 47) & (i < LEN(s)) & (s[i] # 0X) DO cwhy[L][i] := s[i]; INC(i) END; cwhy[L][i] := 0X;
    Say(L, s)
  END Fail;

  PROCEDURE LState(L: INTEGER): INTEGER;   (* 1 connecting, 2 connected (or still has data), 3 closed, 4 failed *)
    VAR r: INTEGER;
  BEGIN
    IF cst[L] = CLINK THEN r := 2
    ELSIF cst[L] = CCLOSE THEN IF nin[L] > 0 THEN r := 2 ELSE r := 3 END
    ELSIF cst[L] = CFAIL THEN r := 4
    ELSIF cst[L] = CDONE THEN r := 5
    ELSE r := 1
    END
    RETURN r
  END LState;

  PROCEDURE ClientOf(ip, sp, dp: INTEGER): INTEGER;
    VAR i, L: INTEGER;
  BEGIN L := -1;
    FOR i := CL0 TO LINKS - 1 DO
      IF (st[i] = CLIENT) & (lport[i] = dp) & (port[i] = sp) & Same(LIP(i), ip, 4) THEN L := i END
    END
    RETURN L
  END ClientOf;

  PROCEDURE SegSyn(L: INTEGER);   (* SYN with MSS 1460 *)
    VAR t, ps, s: INTEGER;
  BEGIN
    t := ie + 34;
    P16(t, lport[L]); P16(t + 2, port[L]); P32(t + 4, una[L]); P32(t + 8, 0);
    P(t + 12, 60H); P(t + 13, 02H); P16(t + 14, Window(L)); P16(t + 16, 0); P16(t + 18, 0);
    P(t + 20, 2); P(t + 21, 4); P16(t + 22, 1460);
    ps := SYSTEM.ADR(me[0]) + 32;
    Copy(ps, IP(), 4); Copy(ps + 4, LIP(L), 4); P(ps + 8, 0); P(ps + 9, 6); P16(ps + 10, 24);
    s := Sum(ps, 12, 0); s := Sum(t, 24, s);
    P16(t + 16, 65535 - s);
    IpSend(LMAC(L), LIP(L), 6, 24)
  END SegSyn;

  PROCEDURE DnsAsk(L: INTEGER): BOOLEAN;   (* the "A" question for chost[L]; FALSE = we do not know the MAC yet *)
    VAR u, d, k, j, lp, h, m: INTEGER; ok: BOOLEAN;
  BEGIN
    h := Hop(DNS()); m := ArpFind(h); ok := m >= 0;
    IF ~ok THEN ArpAsk(h)
    ELSE
      u := ie + 34; d := u + 8;
      P16(d, 4000 + L); P16(d + 2, 100H); P16(d + 4, 1); P16(d + 6, 0); P16(d + 8, 0); P16(d + 10, 0);
      k := 12; j := 0;
      WHILE chost[L][j] # 0X DO
        lp := k; INC(k);
        WHILE (chost[L][j] # 0X) & (chost[L][j] # ".") DO P(d + k, ORD(chost[L][j])); INC(k); INC(j) END;
        P(d + lp, k - lp - 1);
        IF chost[L][j] = "." THEN INC(j) END
      END;
      P(d + k, 0); INC(k); P16(d + k, 1); P16(d + k + 2, 1); k := k + 4;
      P16(u, 5300 + L); P16(u + 2, 53); P16(u + 4, 8 + k); P16(u + 6, 0);
      IpSend(SYSTEM.ADR(arp[0]) + m * 16 + 4, DNS(), 17, 8 + k)
    END
    RETURN ok
  END DnsAsk;

  PROCEDURE SkipName(d, k, n: INTEGER): INTEGER;   (* skips a DNS name from d + k *)
  BEGIN
    WHILE (k < n) & (G(d + k) # 0) & (G(d + k) < 0C0H) DO k := k + 1 + G(d + k) END;
    IF (k < n) & (G(d + k) >= 0C0H) THEN k := k + 2 ELSE k := k + 1 END
    RETURN k
  END SkipName;

  PROCEDURE DnsGot(p, np: INTEGER);
    VAR L, d, n, k, an, ctype, rl, i: INTEGER; found: BOOLEAN;
  BEGIN
    L := G16(p + 2) - 5300; d := p + 8; n := np - 8;
    IF (L >= CL0) & (L < LINKS) & (n >= 12) THEN
      IF (st[L] = CLIENT) & (cst[L] = CNAME) & (G16(d) = 4000 + L) THEN
        an := G16(d + 6); found := FALSE;
        IF G(d + 3) MOD 16 = 0 THEN
          k := SkipName(d, 12, n) + 4; i := 0;
          WHILE ~found & (i < an) & (k + 10 <= n) DO
            k := SkipName(d, k, n); ctype := G16(d + k); rl := G16(d + k + 8);
            IF (ctype = 1) & (rl = 4) & (k + 14 <= n) THEN Copy(LIP(L), d + k + 10, 4); found := TRUE END;
            k := k + 10 + rl; INC(i)
          END
        END;
        IF found THEN
          LinkName(L); Out.String("Net2: "); Out.String(nm); Out.String(" is at "); ShowIp(LIP(L)); Out.Ln;
          IF port[L] = 0 THEN cst[L] := CDONE ELSE cst[L] := CARP END; ct[L] := 0; cn[L] := 0
        ELSE Fail(L, "name not found (DNS)")
        END
      END
    END
  END DnsGot;

  PROCEDURE CTcp(L, seq, ack, fl, data, nd: INTEGER);   (* a segment for a fairy's cell *)
    VAR conf, k: INTEGER;
  BEGIN
    IF Bit(fl, 2) THEN   (* RST *)
      IF cst[L] = CSYN THEN Fail(L, "the server refused the connection")
      ELSIF cst[L] = CLINK THEN cst[L] := CCLOSE; Say(L, "the server cut the connection")
      END
    ELSIF cst[L] = CSYN THEN
      IF Bit(fl, 1) & Bit(fl, 4) & (ack = una[L] + 1) THEN
        rcv[L] := seq + 1; una[L] := ack; nxt[L] := una[L]; cst[L] := CLINK; tt[L] := Ms();
        Segment(L, 10H, nxt[L], 0, 0);
        IF nout[L] > 0 THEN SendAll(L) END;
        Say(L, "connected")
      END
    ELSIF (cst[L] = CLINK) OR (cst[L] = CCLOSE) THEN
      IF Bit(fl, 4) THEN
        conf := ack - una[L];
        IF (conf > 0) & (conf <= nout[L]) THEN
          Copy(LOUT(L), LOUT(L) + conf, nout[L] - conf); nout[L] := nout[L] - conf; una[L] := ack
        END
      END;
      IF nd > 0 THEN
        IF seq = rcv[L] THEN
          k := nd; IF k > IB - nin[L] THEN k := IB - nin[L] END;
          IF k > 0 THEN Copy(LIN(L) + nin[L], data, k); nin[L] := nin[L] + k; rcv[L] := rcv[L] + k END
        END;
        Segment(L, 10H, nxt[L], 0, 0)
      END;
      IF Bit(fl, 0) & (seq + nd = rcv[L]) & (cst[L] = CLINK) THEN
        rcv[L] := rcv[L] + 1; Segment(L, 10H, nxt[L], 0, 0); cst[L] := CCLOSE
      END
    END
  END CTcp;

  PROCEDURE CPas(L: INTEGER);   (* one step of link L, from the network loop *)
    VAR now, h, m: INTEGER;
  BEGIN
    now := Ms();
    IF cst[L] = CNAME THEN
      IF ~hasIp THEN IF now - c0[L] > 20000 THEN Fail(L, "no IP address (DHCP)") END
      ELSIF now - ct[L] > 1500 THEN
        IF cn[L] >= 5 THEN Fail(L, "the name server does not answer")
        ELSIF DnsAsk(L) THEN ct[L] := now; INC(cn[L])
        ELSE ct[L] := now - 1300
        END
      END
    ELSIF cst[L] = CARP THEN
      h := Hop(LIP(L)); m := ArpFind(h);
      IF m >= 0 THEN
        Copy(LMAC(L), SYSTEM.ADR(arp[0]) + m * 16 + 4, 6);
        cst[L] := CSYN; ct[L] := 0; cn[L] := 0; una[L] := now * 7919 + L * 1000 + 1; nxt[L] := una[L] + 1
      ELSIF now - ct[L] > 500 THEN
        IF cn[L] >= 8 THEN Fail(L, "the router does not answer (ARP)") ELSE ArpAsk(h); ct[L] := now; INC(cn[L]) END
      END
    ELSIF cst[L] = CSYN THEN
      IF now - ct[L] > 1000 THEN
        IF cn[L] >= 10 THEN Fail(L, "the server does not answer") ELSE SegSyn(L); ct[L] := now; INC(cn[L]) END
      END
    ELSIF (cst[L] = CLINK) OR (cst[L] = CCLOSE) THEN
      IF nxt[L] - una[L] < nout[L] THEN SendFrom(L, nxt[L] - una[L])
      ELSIF (nout[L] > 0) & (now - tt[L] > 500) THEN SendAll(L)
      END;
      IF (cst[L] = CLINK) & (cfer[L] < IB DIV 2) & (IB - nin[L] >= IB DIV 2) THEN Segment(L, 10H, nxt[L], 0, 0) END
    END
  END CPas;

  (* ---------- what the fairies call (call 13, through Call1); the addresses are in the kernel ---------- *)
  PROCEDURE CellOf(c, fairy: INTEGER): INTEGER;   (* the link in cell c, if it belongs to the fairy *)
    VAR L: INTEGER;
  BEGIN
    L := -1; Prepare;
    IF (c >= 0) & (c < 49) THEN L := cellLink[c]; IF (L >= 0) & (cfairy[L] # fairy) THEN L := -1 END END
    RETURN L
  END CellOf;

  PROCEDURE COpen*(a, n, fairy: INTEGER): INTEGER;   (* "name:port" (n bytes at a) -> the cell, -1 *)
    VAR L, i, j, c, h, p, v, d: INTEGER; nr: BOOLEAN;
  BEGIN
    KNet.Lock; Prepare; c := -1;
    L := -1; FOR i := LINKS - 1 TO CL0 BY -1 DO IF st[i] = FREE THEN L := i END END;
    IF (L >= 0) & (cardOk OR ~cardKnown) & (n > 0) THEN   (* the card is not ready yet: the link waits *)
      i := 0; j := 0; h := 5381;
      WHILE (i < n) & (G(a + i) # 0) & (G(a + i) # ORD(":")) & (j < 63) DO chost[L][j] := CHR(G(a + i)); INC(j); INC(i) END;
      chost[L][j] := 0X; p := 80;
      IF (i < n) & (G(a + i) = ORD(":")) THEN
        INC(i); p := 0; WHILE (i < n) & (G(a + i) >= ORD("0")) & (G(a + i) <= ORD("9")) DO p := p * 10 + G(a + i) - ORD("0"); INC(i) END
      END;
      IF (j > 0) & (p >= 0) & (p < 65536) THEN   (* port 0: only the name *)
        port[L] := p; LinkName(L);
        i := 0; WHILE nm[i] # 0X DO h := (h * 33 + ORD(nm[i])) MOD 1000000007; INC(i) END;
        c := h MOD 49; i := 0; WHILE (i < 49) & (cellLink[c] >= 0) DO c := (c + 1) MOD 49; INC(i) END;
        IF i = 49 THEN c := -1
        ELSE
          cellLink[c] := L; cell[L] := c; cfairy[L] := fairy; st[L] := CLIENT;
          lport[L] := 49152 + newPort MOD 16000; INC(newPort);
          nin[L] := 0; nout[L] := 0; big[L] := 0; fin[L] := 0; corner[L] := 0; cA[L] := 0; pw[L] := BUF;
          ct[L] := 0; cn[L] := 0; c0[L] := Ms(); cfer[L] := IB; cwhy[L][0] := 0X; tt[L] := Ms();
          nr := TRUE; v := 0; d := 0; i := 0;   (* "a.b.c.d": no DNS *)
          WHILE chost[L][i] # 0X DO
            IF chost[L][i] = "." THEN IF d < 4 THEN P(LIP(L) + d, v) END; INC(d); v := 0
            ELSIF (chost[L][i] >= "0") & (chost[L][i] <= "9") THEN v := v * 10 + ORD(chost[L][i]) - ORD("0")
            ELSE nr := FALSE
            END;
            INC(i)
          END;
          IF nr & (d = 3) THEN P(LIP(L) + 3, v); IF p = 0 THEN cst[L] := CDONE ELSE cst[L] := CARP END ELSE cst[L] := CNAME END;
          Say(L, "a fairy opened it")
        END
      END
    END;
    KNet.Unlock
    RETURN c
  END COpen;

  PROCEDURE CState*(c, fairy: INTEGER): INTEGER;
    VAR L, r: INTEGER;
  BEGIN KNet.Lock; L := CellOf(c, fairy); IF L < 0 THEN r := 0 ELSE r := LState(L) END; KNet.Unlock
    RETURN r
  END CState;

  PROCEDURE CSend*(c, a, n, fairy: INTEGER): INTEGER;   (* goes into the cell; leaves from the network loop *)
    VAR L, k: INTEGER;
  BEGIN
    KNet.Lock; L := CellOf(c, fairy); k := -1;
    IF (L >= 0) & (cst[L] >= CNAME) & (cst[L] <= CLINK) THEN
      k := n; IF k > BUF - nout[L] THEN k := BUF - nout[L] END; IF k < 0 THEN k := 0 END;
      IF k > 0 THEN Copy(LOUT(L) + nout[L], a, k); nout[L] := nout[L] + k END
    END;
    KNet.Unlock
    RETURN k
  END CSend;

  PROCEDURE CReceive*(c, a, cap, fairy: INTEGER): INTEGER;   (* what came into the cell, at most cap *)
    VAR L, k: INTEGER;
  BEGIN
    KNet.Lock; L := CellOf(c, fairy); k := -1;
    IF L >= 0 THEN
      k := nin[L]; IF k > cap THEN k := cap END;
      IF k > 0 THEN Copy(a, LIN(L), k); Copy(LIN(L), LIN(L) + k, nin[L] - k); nin[L] := nin[L] - k END
    END;
    KNet.Unlock
    RETURN k
  END CReceive;

  PROCEDURE FreeLink(L: INTEGER);
  BEGIN
    IF (cst[L] = CLINK) OR (cst[L] = CCLOSE) THEN Segment(L, 11H, nxt[L], 0, 0) END;   (* FIN *)
    IF cell[L] >= 0 THEN cellLink[cell[L]] := -1 END;
    cell[L] := -1; cst[L] := 0; st[L] := FREE; nin[L] := 0; nout[L] := 0
  END FreeLink;

  PROCEDURE CClose*(c, fairy: INTEGER);
    VAR L: INTEGER;
  BEGIN KNet.Lock; L := CellOf(c, fairy); IF L >= 0 THEN FreeLink(L) END; KNet.Unlock
  END CClose;

  PROCEDURE CIp*(c, a, fairy: INTEGER): INTEGER;   (* the resolved address (4 bytes at a): 4; 0 not yet; -1 failed *)
    VAR L, r: INTEGER;
  BEGIN
    KNet.Lock; L := CellOf(c, fairy); r := -1;
    IF L >= 0 THEN
      IF (cst[L] = CDONE) OR (cst[L] >= CARP) & (cst[L] <= CCLOSE) THEN Copy(a, LIP(L), 4); r := 4
      ELSIF cst[L] = CNAME THEN r := 0
      END
    END;
    KNet.Unlock
    RETURN r
  END CIp;

  PROCEDURE CAvailable*(c, fairy: INTEGER): INTEGER;   (* the bytes waiting in the cell; -1 = closed / failed *)
    VAR L, r: INTEGER;
  BEGIN
    KNet.Lock; L := CellOf(c, fairy); r := -1;
    IF L >= 0 THEN
      r := nin[L];
      IF (r = 0) & ((cst[L] = CCLOSE) OR (cst[L] = CFAIL)) THEN r := -1 END
    END;
    KNet.Unlock
    RETURN r
  END CAvailable;

  PROCEDURE CReason*(c, a, cap, fairy: INTEGER): INTEGER;   (* why it failed (C string) *)
    VAR L, i: INTEGER;
  BEGIN
    KNet.Lock; L := CellOf(c, fairy); i := 0;
    IF (L >= 0) & (cap > 0) THEN
      WHILE (i < cap - 1) & (cwhy[L][i] # 0X) DO P(a + i, ORD(cwhy[L][i])); INC(i) END
    END;
    IF cap > 0 THEN P(a + i, 0) END;
    KNet.Unlock
    RETURN i
  END CReason;

  PROCEDURE CForgetFairy*(fairy: INTEGER);   (* the fairy ended: its cells are freed *)
    VAR L: INTEGER;
  BEGIN
    KNet.Lock; Prepare;
    FOR L := CL0 TO LINKS - 1 DO IF (st[L] = CLIENT) & (cfairy[L] = fairy) THEN FreeLink(L) END END;
    KNet.Unlock
  END CForgetFairy;

  (* ---------- the corner machines (colt.py) ---------- *)
  PROCEDURE NameCorner(k: INTEGER; s: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) & (i < 47) DO nm[i] := s[i]; INC(i) END; nm[i] := 0X;
    Cube1.SetName(k, SYSTEM.ADR(nm))
  END NameCorner;

  PROCEDURE Leave(L: INTEGER);   (* called with the lock held *)
    VAR k, i: INTEGER;
  BEGIN
    IF corner[L] # 0 THEN
      k := corner[L]; Cube1.ClearCorner(k); NameCorner(k, "");
      FOR i := 0 TO REQS - 1 DO IF (cf[i] # 0) & (cc[i] = L) THEN cf[i] := 0 END END;
      Out.String("Net2: the machine in corner "); N(k); Out.String(" left"); Out.Ln;
      corner[L] := 0
    END
  END Leave;

  (* the Cube (through KCube.Request) wants a piece of a file of the machine in corner c *)
  PROCEDURE Request*(c, nameAdr, off, n, tag: INTEGER): INTEGER;
    VAR M, i, k, l, r: INTEGER;
  BEGIN
    M := -1; FOR i := 0 TO LINKS - 1 DO IF (st[i] = LINKED) & (corner[i] = c) THEN M := i END END;
    k := -1; IF (M >= 0) & (current >= 0) THEN FOR i := REQS - 1 TO 0 BY -1 DO IF cf[i] = 0 THEN k := i END END END;
    IF k < 0 THEN r := 0
    ELSE
      cf[k] := 1; cc[k] := current; ctag[k] := tag;
      l := LenM(nameAdr); IF l > 80 THEN l := 80 END;
      i := 4; P(cm + i, 210); P(cm + i + 1, k); P(cm + i + 2, 0); P(cm + i + 3, l); P(cm + i + 4, 0); i := i + 5;
      Copy(cm + i, nameAdr, l); i := i + l;
      PL(cm + i, off, 4); PL(cm + i + 4, 0, 4); i := i + 8;
      PL(cm + i, n, 4); i := i + 4;
      PL(cm, i, 4);
      AddOut(M, cm, i); SendAll(M); r := 1
    END
    RETURN r
  END Request;

  PROCEDURE FromMachine(L, rx, mm: INTEGER);
    VAR k, p, size, l, j, c, C, cnt, h: INTEGER;
  BEGIN k := corner[L];
    IF G(rx + 4) = 200 THEN   (* the list of files: [new] then (size, name)... *)
      p := 7; IF ODD(G(rx + p)) THEN Cube1.ClearCorner(k) END; INC(p);
      WHILE p + 10 <= mm DO
        size := GL(rx + p, 4); p := p + 8;
        l := GL(rx + p, 2); p := p + 2;
        IF p + l > mm THEN p := mm
        ELSE
          j := 0; WHILE (j < l) & (j < 47) DO nm[j] := CHR(G(rx + p + j)); INC(j) END; nm[j] := 0X;
          p := p + l;
          Cube1.AddCorner(k, SYSTEM.ADR(nm), size)
        END
      END
    ELSIF G(rx + 4) = 211 THEN   (* the requested piece: we give it to the one who read *)
      c := GL(rx + 5, 2);
      IF (c >= 0) & (c < REQS) & (cf[c] # 0) THEN
        cf[c] := 0; C := cc[c];
        IF st[C] = LINKED THEN
          cnt := GL(rx + 7, 4); IF (cnt < 0) OR (cnt > mm - 11) THEN cnt := mm - 11 END;
          h := cm + 128;
          PL(h, 11 + cnt, 4); P(h + 4, 117); PL(h + 5, ctag[c], 2); PL(h + 7, cnt, 4);
          AddOut(C, h, 11); AddOut(C, rx + 11, cnt);
          SendAll(C)
        END
      END
    END
  END FromMachine;

  (* Tversion "Cube-corner K NAME": a machine wants a corner *)
  PROCEDURE IsMachine(L, rx, mm: INTEGER): BOOLEAN;
    VAR l, v, i, j, k, c, p, r: INTEGER; w, s: ARRAY 32 OF CHAR; yes: BOOLEAN;
  BEGIN yes := FALSE;
    IF (G(rx + 4) = 100) & (mm >= 13) THEN
      l := GL(rx + 11, 2); v := rx + 13; w := "Cube-corner ";
      i := 0; WHILE (w[i] # 0X) & (i < l) & (G(v + i) = ORD(w[i])) DO INC(i) END;
      IF w[i] # 0X THEN w := "Cub-colt "; i := 0; WHILE (w[i] # 0X) & (i < l) & (G(v + i) = ORD(w[i])) DO INC(i) END END;   (* the Romanian name, as colt.py sends it *)
      IF w[i] = 0X THEN
        yes := TRUE;
        IF (i < l) & (G(v + i) >= ORD("1")) & (G(v + i) <= ORD("7")) THEN k := G(v + i) - ORD("0") ELSE k := 0 END;
        i := i + 2; j := 0;
        WHILE (i < l) & (j < 31) DO s[j] := CHR(G(v + i)); INC(j); INC(i) END; s[j] := 0X;
        IF j = 0 THEN s := "machine" END;
        IF (k # 0) & (Cube1.Used(k) # 0) THEN k := 0 END;   (* taken: the first free corner *)
        c := 1; WHILE (k = 0) & (c <= 7) DO IF Cube1.Used(c) = 0 THEN k := c END; INC(c) END;
        r := cm + 160; p := 4;
        P(r + p, 101); P(r + p + 1, G(rx + 5)); P(r + p + 2, G(rx + 6)); Copy(r + p + 3, rx + 7, 4); p := p + 7;
        IF k = 0 THEN w := "Cub-plin"
        ELSE
          corner[L] := k; NameCorner(k, s);
          w := "Cub-colt 0"; w[9] := CHR(ORD("0") + k);
          Out.String("Net2: machine "); Out.Char(22X); Out.String(s); Out.Char(22X); Out.String(" entered corner "); N(k);
          Out.String(" ("); N(k MOD 2 * 6); Out.Char(","); N(k DIV 2 MOD 2 * 6); Out.Char(","); N(k DIV 4 MOD 2 * 6); Out.Char(")"); Out.Ln
        END;
        l := Len(w); PL(r + p, l, 2); p := p + 2;
        FOR j := 0 TO l - 1 DO P(r + p + j, ORD(w[j])) END; p := p + l;
        PL(r, p, 4);
        AddOut(L, r, p)
      END
    END
    RETURN yes
  END IsMachine;

  (* ---------- the browser (HTTP on port 80) ---------- *)
  PROCEDURE Hp(a, n: INTEGER);   (* n bytes from a, at the end of the answer *)
    VAR nc, nb: INTEGER;
  BEGIN
    IF hn + n > hc THEN
      IF hc = 0 THEN nc := 16384 ELSE nc := hc * 2 END; WHILE nc < hn + n DO nc := nc * 2 END;
      nb := Alloc(nc);
      IF nb # 0 THEN IF hb # 0 THEN Copy(nb, hb, hn); Free(hb) END; hb := nb; hc := nc END
    END;
    IF hn + n <= hc THEN Copy(hb + hn, a, n); hn := hn + n END
  END Hp;

  PROCEDURE Hc(c: CHAR);
    VAR b: ARRAY 4 OF CHAR;
  BEGIN b[0] := c; Hp(SYSTEM.ADR(b[0]), 1)
  END Hc;

  PROCEDURE Hs(s: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO Hc(s[i]); INC(i) END
  END Hs;

  PROCEDURE Hn(v: INTEGER);
    VAR t: ARRAY 12 OF CHAR; k: INTEGER;
  BEGIN IF v < 0 THEN Hc("-"); v := -v END;
    k := 0; REPEAT t[k] := CHR(ORD("0") + v MOD 10); v := v DIV 10; INC(k) UNTIL v = 0;
    WHILE k > 0 DO DEC(k); Hc(t[k]) END
  END Hn;

  PROCEDURE Hj(a: INTEGER);   (* a JSON string from memory *)
    VAR c: INTEGER;
  BEGIN Hc(22X); c := G(a);
    WHILE c # 0 DO
      IF (c = 22H) OR (c = 5CH) THEN Hc(5CX) END;
      IF c >= 32 THEN Hc(CHR(c)) END;
      INC(a); c := G(a)
    END;
    Hc(22X)
  END Hj;

  PROCEDURE Detach;   (* the answer being built is no longer ours *)
  BEGIN hb := 0; hn := 0; hc := 0
  END Detach;

  PROCEDURE Crlf;
  BEGIN Hc(0DX); Hc(0AX)
  END Crlf;

  PROCEDURE Reply(L, code: INTEGER; t: ARRAY OF CHAR; body, n: INTEGER);
  BEGIN
    Detach;
    IF code = 200 THEN Hs("HTTP/1.0 200 OK") ELSE Hs("HTTP/1.0 404 Not Found") END;
    Crlf; Hs("Content-Type: "); Hs(t); Crlf;
    Hs("Content-Length: "); Hn(n); Crlf;
    Hs("Connection: close"); Crlf;
    IF ~house THEN Hs("Access-Control-Allow-Origin: *"); Crlf END;   (* the files are not for the pages of other sites *)
    Hs("Cache-Control: no-store"); Crlf; Crlf;
    Hp(body, n);
    big[L] := hb; nbig[L] := hn; pbig[L] := 0;
    Detach
  END Reply;

  PROCEDURE ReplyS(L, code: INTEGER; s: ARRAY OF CHAR);   (* a short text *)
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) & (i < LEN(sb) - 2) DO sb[i] := s[i]; INC(i) END;
    sb[i] := 0AX; Reply(L, code, "text/plain; charset=utf-8", SYSTEM.ADR(sb[0]), i + 1)
  END ReplyS;

  PROCEDURE HexDigit(c: INTEGER): INTEGER;   (* hex *)
    VAR r: INTEGER;
  BEGIN r := -1;
    IF (c >= ORD("0")) & (c <= ORD("9")) THEN r := c - ORD("0")
    ELSIF (c >= ORD("a")) & (c <= ORD("f")) THEN r := c - ORD("a") + 10
    ELSIF (c >= ORD("A")) & (c <= ORD("F")) THEN r := c - ORD("A") + 10
    END
    RETURN r
  END HexDigit;

  PROCEDURE Cop(s: ARRAY OF CHAR; VAR d: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) & (i < LEN(d) - 1) DO d[i] := s[i]; INC(i) END; d[i] := 0X
  END Cop;

  PROCEDURE ContentType(s: ARRAY OF CHAR; VAR t: ARRAY OF CHAR);   (* the content type, from the extension *)
    VAR k, p, i: INTEGER; x: ARRAY 8 OF CHAR;
  BEGIN
    k := Len(s); p := k; WHILE (p > 0) & (s[p - 1] # ".") DO DEC(p) END;
    i := 0; WHILE (p + i < k) & (i < 7) DO
      IF (s[p + i] >= "A") & (s[p + i] <= "Z") THEN x[i] := CHR(ORD(s[p + i]) + 32) ELSE x[i] := s[p + i] END; INC(i)
    END; x[i] := 0X;
    Cop("application/octet-stream", t);
    IF p = 0 THEN Cop("text/plain; charset=utf-8", t)
    ELSIF SameS(x, "png") THEN Cop("image/png", t)
    ELSIF SameS(x, "jpg") OR SameS(x, "jpeg") THEN Cop("image/jpeg", t)
    ELSIF SameS(x, "gif") THEN Cop("image/gif", t)
    ELSIF SameS(x, "webp") THEN Cop("image/webp", t)
    ELSIF SameS(x, "mp3") THEN Cop("audio/mpeg", t)
    ELSIF SameS(x, "wav") THEN Cop("audio/wav", t)
    ELSIF SameS(x, "ogg") THEN Cop("audio/ogg", t)
    ELSIF SameS(x, "m4a") THEN Cop("audio/mp4", t)
    ELSIF SameS(x, "flac") THEN Cop("audio/flac", t)
    ELSIF SameS(x, "mp4") THEN Cop("video/mp4", t)
    ELSIF SameS(x, "pdf") THEN Cop("application/pdf", t)
    ELSIF SameS(x, "html") OR SameS(x, "htm") THEN Cop("text/html; charset=utf-8", t)
    ELSIF SameS(x, "txt") OR SameS(x, "md") OR SameS(x, "c") OR SameS(x, "mod") OR SameS(x, "log") OR SameS(x, "conf")
      OR SameS(x, "s") OR SameS(x, "py") THEN Cop("text/plain; charset=utf-8", t)
    END
  END ContentType;

  PROCEDURE ApiCube(L: INTEGER);   (* everything in the cube, in JSON: [x, y, z, kind, name, size, corner] *)
    VAR j, all, body, n, x, y, z, size, ds: INTEGER; first: BOOLEAN; a: INTEGER; fn: ARRAY 260 OF CHAR;
  BEGIN
    Detach;
    Hs("{"); Hc(22X); Hs("machine"); Hc(22X); Hs(":"); Hc(22X); Hs("Toor7"); Hc(22X); Hs(",");
    Hc(22X); Hs("cube"); Hc(22X); Hs(":"); Hc(22X); Hs("Oberon (Cube1.Mod)"); Hc(22X); Hs(",");
    Hc(22X); Hs("net"); Hc(22X); Hs(":"); Hc(22X); Hs("Oberon (Net2.Mod)"); Hc(22X); Hs(",");
    Hc(22X); Hs("objects"); Hc(22X); Hs(":[");
    first := TRUE; all := Cube1.Things(); a := SYSTEM.ADR(dd[0]);
    FOR j := 0 TO all - 1 DO
      IF Cube1.ThingAt(j, SYSTEM.ADR(nm), a) THEN
        IF ~first THEN Hs(",") END; first := FALSE;
        Hs("["); Hn(dd[0]); Hs(","); Hn(dd[1]); Hs(","); Hn(dd[2]); Hs(","); Hn(dd[3]); Hs(",");
        Hj(SYSTEM.ADR(nm)); Hs(","); Hn(dd[4]); Hs(","); Hn(dd[5]); Hs("]")
      END
    END;
    FOR j := 2 TO FAIRIES - 1 DO
      IF Cube1.FairyPlace(j, SYSTEM.ADR(nm), a) THEN
        IF ~first THEN Hs(",") END; first := FALSE;
        Hs("["); Hn(dd[0]); Hs(","); Hn(dd[1]); Hs(","); Hn(dd[2]); Hs(",2,"); Hj(SYSTEM.ADR(nm)); Hs(",0,0]")
      END
    END;
    FOR j := CL0 TO LINKS - 1 DO   (* the fairies' links: kind 3, size = what waits in the cell, corner = the state *)
      IF st[j] = CLIENT THEN
        IF ~first THEN Hs(",") END; first := FALSE;
        LinkName(j);
        Hs("["); Hn(cell[j] MOD 7); Hs(","); Hn(cell[j] DIV 7); Hs(","); Hn(ZL); Hs(",3,"); Hj(SYSTEM.ADR(nm)); Hs(","); Hn(nin[j]); Hs(","); Hn(LState(j)); Hs("]")
      END
    END;
    FOR j := 0 TO Share1.NF - 1 DO   (* the files of the house, in the cells where Cube1 would put them *)
      IF Files2.Dir(Share1.dir[j]) THEN
        WHILE (all < 640) & Files2.Next(fn, size, ds) DO
          IF ds = 0 THEN
            INC(all); Cube1.Place(fn, size, x, y, z);
            IF ~first THEN Hs(",") END; first := FALSE;
            Hs("["); Hn(x); Hs(","); Hn(y); Hs(","); Hn(z); Hs(",0,"); Hj(SYSTEM.ADR(fn[0])); Hs(","); Hn(size); Hs(",0]")
          END
        END
      END
    END;
    Hs("]}"); Hc(0AX);
    body := hb; n := hn; Detach;
    Reply(L, 200, "application/json", body, n);
    Free(body)
  END ApiCube;

  PROCEDURE ApiOrigin(L: INTEGER);   (* the same words as the phone and Fedora say; origin 0 = none yet *)
    VAR body, n: INTEGER; q: CHAR;
  BEGIN Detach; q := 22X;
    Hs("{"); Hc(q); Hs("origin"); Hc(q); Hs(":"); Hn(Share1.utc);
    IF Share1.utc # 0 THEN
      Hs(","); Hc(q); Hs("now"); Hc(q); Hs(":"); Hn(Share1.Now()); Hs(","); Hc(q); Hs("id"); Hc(q); Hs(":"); Hn(Share1.id);
      Hs(","); Hc(q); Hs("from"); Hc(q); Hs(":"); Hj(SYSTEM.ADR(Share1.from[0]))
    END;
    Hs("}"); Hc(0AX); body := hb; n := hn; Detach;
    Reply(L, 200, "application/json", body, n); Free(body)
  END ApiOrigin;

  PROCEDURE StickFile(L: INTEGER);   (* nm = the file name *)
    VAR f, c, body, n: INTEGER; t: ARRAY 40 OF CHAR;
  BEGIN
    Detach;
    f := File.Open(nm);
    IF f >= 0 THEN
      c := File.Read(f);
      WHILE c >= 0 DO Hc(CHR(c)); c := File.Read(f) END;
      File.Close(f)
    END;
    body := hb; n := hn; Detach;
    ContentType(nm, t);
    Reply(L, 200, t, body, n);
    Free(body)
  END StickFile;

  (* ---------- the updates ---------- *)
  PROCEDURE Starts(s, p: ARRAY OF CHAR): BOOLEAN;
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(p)) & (p[i] # 0X) & (s[i] = p[i]) DO INC(i) END
    RETURN (i = LEN(p)) OR (p[i] = 0X)
  END Starts;

  PROCEDURE Lower(c: INTEGER): INTEGER;
  BEGIN IF (c >= ORD("A")) & (c <= ORD("Z")) THEN c := c + 32 END; RETURN c
  END Lower;

  PROCEDURE i2s(VAR d: ARRAY OF CHAR; s: ARRAY OF CHAR);   (* appends s to d *)
    VAR i, k: INTEGER;
  BEGIN k := 0; WHILE d[k] # 0X DO INC(k) END;
    i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) & (k < LEN(d) - 1) DO d[k] := s[i]; INC(k); INC(i) END; d[k] := 0X
  END i2s;

  PROCEDURE Num(v: INTEGER; VAR d: ARRAY OF CHAR);
    VAR t: ARRAY 12 OF CHAR; k, j: INTEGER;
  BEGIN k := 0; REPEAT t[k] := CHR(ORD("0") + v MOD 10); v := v DIV 10; INC(k) UNTIL v = 0;
    j := 0; WHILE k > 0 DO DEC(k); d[j] := t[k]; INC(j) END; d[j] := 0X
  END Num;

  PROCEDURE UpdatePage(L: INTEGER);
    VAR body, n: INTEGER;
  BEGIN
    Detach;
    Hs("<!doctype html><meta charset=utf-8><meta name=viewport content='width=device-width,initial-scale=1'>");
    Hs("<title>Toor7 - updates</title><style>body{font-family:sans-serif;background:#16042a;color:#c9a75d;margin:16px}");
    Hs("button,input,::file-selector-button{font-size:18px;margin:8px 4px 8px 0;background:#341656;color:#f0c448;border:1px solid #5a2c8e;border-radius:6px;padding:6px 10px}");
    Hs("pre{background:#100220;color:#c9a75d;padding:8px;white-space:pre-wrap;font-size:13px}");
    Hs("h2{color:#f0c448}</style><h2>Toor7 - updates</h2>");
    Hs("<p>Choose one or more fairies (.ELF programs) or a kernel (Toor7-NN.elf) and press Send. ");
    Hs("The kernel works out what it is; the old one stays on the stick (PIXIPOGO/OLD, Toor7-old.elf).</p>");
    Hs("Password (from the kernel screen, F1): <input id=p size=10 inputmode=numeric><br>");
    Hs("<input type=file id=f multiple><br><button onclick='t()'>Send</button><button onclick='r()'>Reboot</button>");
    Hs("<p id=s></p><pre id=j></pre><script>");
    Hs("function s(x){document.getElementById('s').textContent=x}");
    Hs("function P(){var v=document.getElementById('p').value;try{localStorage.setItem('toor7p',v)}catch(e){}return {'X-Password':v}}");
    Hs("try{document.getElementById('p').value=localStorage.getItem('toor7p')||''}catch(e){}");
    Hs("function l(){fetch('/update/status').then(function(x){return x.text()}).then(function(x){document.getElementById('j').textContent=x})}");
    Hs("function t(){var F=document.getElementById('f').files,i=0;function u(){if(i>=F.length){l();return}var f=F[i++];");
    Hs("s('sending '+f.name+' ('+f.size+' bytes)...');fetch('/update/'+encodeURIComponent(f.name),{method:'PUT',body:f,headers:P()})");
    Hs(".then(function(x){return x.text()}).then(function(x){s(x);l();u()}).catch(function(e){s('it did not work: '+e)})}u()}");
    Hs("function r(){if(confirm('Reboot the kernel?'))fetch('/update/reboot',{headers:P()}).then(function(x){return x.text()}).then(s)}");
    Hs("setInterval(l,2000);l()</script>");
    body := hb; n := hn; Detach;
    Reply(L, 200, "text/html; charset=utf-8", body, n);
    Free(body)
  END UpdatePage;

  PROCEDURE UpdateStatus(L: INTEGER);
    VAR body, n, k, a: INTEGER;
  BEGIN
    Detach;
    k := Update1.nlog - 16; IF k < 0 THEN k := 0 END;
    IF Update1.nlog = 0 THEN Hs("(no updates since boot)"); Hc(0AX) END;
    WHILE k < Update1.nlog DO a := Update1.Line(k); IF a # 0 THEN Hp(a, LenM(a)); Hc(0AX) END; INC(k) END;
    IF Update1.Busy() THEN Hs("... working"); Hc(0AX) END;
    body := hb; n := hn; Detach;
    Reply(L, 200, "text/plain; charset=utf-8", body, n);
    Free(body)
  END UpdateStatus;

  PROCEDURE BodyDone(L: INTEGER);   (* the whole file came *)
    VAR n: INTEGER; t: ARRAY 120 OF CHAR;
  BEGIN
    n := cN[L];
    IF Update1.FromNet(SYSTEM.ADR(cName[L]), cA[L], n) THEN
      t := "received "; Cop(cName[L], sb); i2s(t, sb); Cop(" (", sb); i2s(t, sb); Num(n, sb); i2s(t, sb);
      Cop(" bytes); installing - the log is below / on F1", sb); i2s(t, sb);
      ReplyS(L, 200, t)
    ELSE Free(cA[L]); ReplyS(L, 404, "the update queue is full; try again")
    END;
    cA[L] := 0
  END BodyDone;

  PROCEDURE HeaderLen(r, n: INTEGER; s: ARRAY OF CHAR): INTEGER;   (* the value of header s (ignoring case), -1 if missing *)
    VAR i, j, v: INTEGER; ok: BOOLEAN;
  BEGIN v := -1; i := 0;
    WHILE (v < 0) & (i < n) DO
      IF (i = 0) OR (G(r + i - 1) = 10) THEN
        j := 0; ok := TRUE;
        WHILE ok & (j < LEN(s)) & (s[j] # 0X) DO
          IF (i + j >= n) OR (Lower(G(r + i + j)) # ORD(s[j])) THEN ok := FALSE END; INC(j)
        END;
        IF ok THEN
          i := i + j; WHILE (i < n) & (G(r + i) = ORD(" ")) DO INC(i) END;
          v := 0; WHILE (i < n) & (G(r + i) >= ORD("0")) & (G(r + i) <= ORD("9")) DO IF v < 214748364 THEN v := v * 10 + G(r + i) - ORD("0") ELSE v := 7FFFFFFFH END; INC(i) END
        END
      END;
      INC(i)
    END
    RETURN v
  END HeaderLen;

  PROCEDURE Header(r, n: INTEGER; s: ARRAY OF CHAR; VAR v: ARRAY OF CHAR);   (* the value of header s (ignoring case), "" if missing *)
    VAR i, j, k: INTEGER; ok: BOOLEAN;
  BEGIN v[0] := 0X; i := 0;
    WHILE (v[0] = 0X) & (i < n) DO
      IF (i = 0) OR (G(r + i - 1) = 10) THEN
        j := 0; ok := TRUE;
        WHILE ok & (j < LEN(s)) & (s[j] # 0X) DO
          IF (i + j >= n) OR (Lower(G(r + i + j)) # ORD(s[j])) THEN ok := FALSE END; INC(j)
        END;
        IF ok THEN
          i := i + j; WHILE (i < n) & (G(r + i) = ORD(" ")) DO INC(i) END;
          k := 0; WHILE (i < n) & (G(r + i) > 32) & (k < LEN(v) - 1) DO v[k] := CHR(G(r + i)); INC(k); INC(i) END; v[k] := 0X;
          IF k = 0 THEN v[0] := " "; v[1] := 0X END   (* empty header: we stop looking for it *)
        END
      END;
      INC(i)
    END
  END Header;

  PROCEDURE PasswordOk(L: INTEGER): BOOLEAN;
    VAR v: ARRAY 32 OF CHAR;
  BEGIN Header(LIN(L), nin[L], "x-password:", v);
    IF (v[0] = 0X) OR (v[0] = " ") THEN Header(LIN(L), nin[L], "x-parola:", v) END   (* the Romanian header, still understood *)
    RETURN Update1.Check(SYSTEM.ADR(v[0]))
  END PasswordOk;

  (* ---------- the terminal in the browser (Remote1) ---------- *)

  PROCEDURE TerminalPage(L: INTEGER);
    VAR body, n: INTEGER;
  BEGIN
    Detach;
    Hs("<!doctype html><meta charset=utf-8><meta name=viewport content='width=device-width,initial-scale=1'>");
    Hs("<title>Toor7 - terminal</title><style>body{font-family:monospace;background:#16042a;color:#c9a75d;margin:8px}");
    Hs("h3{color:#f0c448;margin:4px 0}#o{white-space:pre-wrap;font-size:13px;height:62vh;overflow-y:auto;background:#100220;padding:6px}");
    Hs("#r{display:flex;align-items:center;margin-top:6px}#pr{color:#f0c448;white-space:pre}#c{flex:1;font:16px monospace;background:#100220;color:#f0c448;border:1px solid #4a2478;padding:6px}");
    Hs(".w{color:#f0c448;border-bottom:1px dotted #8a6a3a}button,input{font-size:16px;margin:4px 4px 0 0;background:#341656;color:#f0c448;border:1px solid #5a2c8e;border-radius:6px;padding:5px 9px}.m{color:#8c78a8;font-size:12px}</style>");
    Hs("<h3>TOOR7 terminal</h3><div class=m>password (from F1): <input id=p size=8 inputmode=numeric> <span id=s></span></div>");
    Hs("<div id=o></div><div id=r><span id=pr>&gt; </span><input id=c autocapitalize=off autocomplete=off autocorrect=off spellcheck=false></div>");
    Hs("<button id=b1>Ctrl+C</button><button id=b2>Ctrl+D</button><button id=b3>clear</button><button id=b4>help</button><button id=b5>System.Tool</button><script>");
    Hs("var o=document.getElementById('o'),c=document.getElementById('c'),p=document.getElementById('p'),N=0,H=[],hi=0,I=Date.now()%1e9;");
    Hs("try{p.value=localStorage.getItem('toor7p')||''}catch(e){}");
    Hs("function P(){try{localStorage.setItem('toor7p',p.value)}catch(e){}return {'X-Password':p.value}}");
    Hs("function s(x){document.getElementById('s').textContent=x}");
    Hs("function t(){var F=N;fetch('/terminal/text?from='+F,{headers:P()}).then(function(x){return x.text()}).then(function(x){");
    Hs("var L=x.split('\n');if(L[0]=='password'){s('wrong password');return}s('');var n=parseInt(L[0]);if(isNaN(n)||F!=N)return;");
    Hs("document.getElementById('pr').textContent=L[1]||'> ';var a=L.slice(2).join('\n');");
    Hs("if(a.length){var j=o.scrollTop+o.clientHeight>=o.scrollHeight-8;A(a);if(j)o.scrollTop=o.scrollHeight}N=n}).catch(function(e){s('no connection')})}");
    Hs("function d(x){fetch('/terminal/write?~'+(++I)+'~'+encodeURIComponent(x),{headers:P()}).then(function(y){return y.text()}).then(function(y){if(y!='ok')s(y);setTimeout(t,150)})}");
    Hs("function A(a){a.split('\n').forEach(function(l){var e=document.createElement('div'),r=/[A-Za-z][A-Za-z0-9]*\.[A-Z][A-Za-z0-9]*/g,m,q=0;");
    Hs("function T(x){e.appendChild(document.createTextNode(x))}while(m=r.exec(l)){T(l.slice(q,m.index));(function(w,z){var u=document.createElement('span');u.className='w';u.textContent=w;");
    Hs("u.onclick=function(){d(/\.(Mod|Tool|Text)$/.test(w)?'System.Open '+w:z.split('   ')[0])};e.appendChild(u)})(m[0],l.slice(m.index));q=m.index+m[0].length}T(l.slice(q)||(l?'':' '));o.appendChild(e)})}");
    Hs("function k(x){fetch('/terminal/'+x,{headers:P()}).then(function(){setTimeout(t,150)})}");
    Hs("c.addEventListener('keydown',function(e){if(e.key=='Enter'){var v=c.value;if(v)H.push(v);hi=H.length;c.value='';d(v)}");
    Hs("else if(e.key=='ArrowUp'&&hi>0){c.value=H[--hi];e.preventDefault()}else if(e.key=='ArrowDown'&&hi<H.length){hi++;c.value=H[hi]||''}});");
    Hs("function B(i,f){document.getElementById(i).onclick=f}B('b1',function(){k('ctrlc')});B('b2',function(){k('ctrld')});");
    Hs("B('b3',function(){o.textContent=''});B('b4',function(){d('help')});B('b5',function(){d('System.Open System.Tool')});");
    Hs("setInterval(t,800);t();c.focus()</script>");
    body := hb; n := hn; Detach;
    Reply(L, 200, "text/html; charset=utf-8", body, n);
    Free(body)
  END TerminalPage;

  PROCEDURE NoClock(VAR s: ARRAY OF CHAR);   (* removes "[Sched1 clock: ...]" from the line *)
    VAR i, j, k: INTEGER; c: ARRAY 12 OF CHAR;
  BEGIN
    c := "[Sched1 clo"; i := 0; k := -1;
    WHILE (k < 0) & (i < LEN(s) - 11) & (s[i] # 0X) DO
      j := 0; WHILE (j < 11) & (s[i + j] = c[j]) DO INC(j) END;
      IF j = 11 THEN k := i END; INC(i)
    END;
    IF k >= 0 THEN
      j := k; WHILE (s[j] # 0X) & (s[j] # "]") DO INC(j) END;
      IF s[j] = "]" THEN INC(j) END;
      WHILE s[j] # 0X DO s[k] := s[j]; INC(k); INC(j) END; s[k] := 0X
    END
  END NoClock;

  PROCEDURE TerminalText(L, from: INTEGER);   (* "next\nprompt\nthe lines from 'from'" *)
    VAR body, n, k, ms, i: INTEGER; rj: ARRAY 104 OF CHAR;
  BEGIN
    Detach;
    k := Log1.Lines(); IF from < k - Log1.Keep THEN from := k - Log1.Keep END; IF (from < 0) OR (from > k) THEN from := 0 END;
    IF k > from + 200 THEN k := from + 200 END;   (* the rest at the next question *)
    Hn(k); Hc(0AX);
    IF KConsole.Waits() & (KLink.Taker() < 0) THEN
      i := KConsole.Prompt(SYSTEM.ADR(rj[0]), 100); IF (i < 0) OR (i > 100) THEN i := 0 END; rj[i] := 0X;
      IF rj[0] = 0X THEN Hs("$ ") ELSE Hs(rj) END
    ELSE Hs("> ")
    END;
    Hc(0AX);
    WHILE from < k DO
      IF Log1.Line(from, rj, ms) THEN NoClock(rj); IF rj[0] # 0X THEN Hs(rj); Hc(0AX) END END;
      INC(from)
    END;
    body := hb; n := hn; Detach;
    Reply(L, 200, "text/plain; charset=utf-8", body, n);
    Free(body)
  END TerminalText;

  PROCEDURE Terminal(L: INTEGER; path: ARRAY OF CHAR);   (* /terminal... *)
    VAR i, k, from: INTEGER; rj: ARRAY 400 OF CHAR;
  BEGIN
    IF SameS(path, "/terminal") OR SameS(path, "/terminal/") THEN TerminalPage(L)
    ELSIF ~PasswordOk(L) THEN ReplyS(L, 200, "password")
    ELSIF Starts(path, "/terminal/text") THEN
      i := 0; from := 0;
      WHILE (path[i] # 0X) & (path[i] # "=") DO INC(i) END;
      IF path[i] = "=" THEN INC(i); WHILE (path[i] >= "0") & (path[i] <= "9") DO from := from * 10 + ORD(path[i]) - ORD("0"); INC(i) END END;
      TerminalText(L, from)
    ELSIF Starts(path, "/terminal/write?") OR Starts(path, "/terminal/scrie?") THEN
      from := 16; k := 0;   (* ~number~line: a browser may send the same request twice; the second one is not a second command *)
      IF path[16] = "~" THEN INC(from); WHILE (path[from] >= "0") & (path[from] <= "9") DO k := k * 10 + ORD(path[from]) - 48; INC(from) END; IF path[from] = "~" THEN INC(from) END END;
      i := 0; WHILE (i < 399) & (path[from + i] # 0X) DO rj[i] := path[from + i]; INC(i) END; rj[i] := 0X;
      IF (k # 0) & (k = lastLine) THEN ReplyS(L, 200, "ok")
      ELSIF path[from + i] # 0X THEN ReplyS(L, 200, "the line is too long (399 letters at most); nothing was done")
      ELSIF Remote1.Give(rj, 1) THEN lastLine := k; ReplyS(L, 200, "ok") ELSE ReplyS(L, 200, "busy, send it again") END
    ELSIF SameS(path, "/terminal/ctrlc") THEN IF Remote1.Give("", 2) THEN END; ReplyS(L, 200, "ok")
    ELSIF SameS(path, "/terminal/ctrld") THEN IF Remote1.Give("", 3) THEN END; ReplyS(L, 200, "ok")
    ELSE ReplyS(L, 404, "does not exist")
    END
  END Terminal;

  PROCEDURE Put(L: INTEGER; path: ARRAY OF CHAR);   (* PUT /actualizare/NAME: the body starts *)
    VAR r, i, he, n, k: INTEGER;
  BEGIN
    r := LIN(L); he := -1;
    FOR i := 3 TO nin[L] - 1 DO
      IF (he < 0) & (G(r + i - 3) = 13) & (G(r + i - 2) = 10) & (G(r + i - 1) = 13) & (G(r + i) = 10) THEN he := i + 1 END
    END;
    n := HeaderLen(r, he, "content-length:");
    k := 0; WHILE (k < 63) & (path[13 + k] # 0X) DO cName[L][k] := path[13 + k]; INC(k) END; cName[L][k] := 0X;
    IF (k = 0) OR (n <= 0) OR (n > 64000000) THEN ReplyS(L, 404, "send: PUT /update/NAME with Content-Length (max 64 MB)")
    ELSIF ~PasswordOk(L) THEN ReplyS(L, 404, "wrong password - see the kernel screen (F1) and PIXIPOGO/PASSWORD.TXT")
    ELSE
      cA[L] := Alloc(n);
      IF cA[L] = 0 THEN ReplyS(L, 404, "no memory for this file")
      ELSE
        cN[L] := n; k := nin[L] - he; IF k > n THEN k := n END;
        Copy(cA[L], r + he, k); cAm[L] := k;
        IF cAm[L] = n THEN BodyDone(L) END
      END
    END
  END Put;

  (* ---------- the files of the house ---------- *)

  PROCEDURE FilesPage(L: INTEGER);   (* files1.html, in the kernel *)
  BEGIN Reply(L, 200, "text/html; charset=utf-8", KNet.Files(), KNet.FilesLen())
  END FilesPage;

  PROCEDURE FilesList(L: INTEGER);
    VAR body, n, k, size, ds: INTEGER; first: BOOLEAN; fn: ARRAY 760 OF CHAR; q: CHAR;
  BEGIN
    Detach; q := 22X; first := TRUE;
    Hs("{"); Hc(q); Hs("free"); Hc(q); Hs(":"); Hn(Share1.Free()); Hs(","); Hc(q); Hs("where"); Hc(q); Hs(":"); Hc(q);
    IF Files2.OnDisk() THEN Hs("the laptop's disk") ELSIF Files2.OnStick() THEN Hs("the Toor7 stick") ELSE Hs("memory only: no stick, no disk") END;
    Hc(q); Hs(","); Hc(q); Hs("files"); Hc(q); Hs(":[");
    FOR k := 0 TO Share1.NF - 1 DO
      IF Files2.Dir(Share1.dir[k]) THEN
        WHILE Files2.Next(fn, size, ds) DO
          IF ds = 0 THEN
            IF ~first THEN Hs(",") END; first := FALSE;
            Hs("["); Hc(q); Hs(Share1.dir[k]); Hc(q); Hs(","); Hj(SYSTEM.ADR(fn[0])); Hs(","); Hn(size); Hs("]")
          END
        END
      END
    END;
    Hs("]}"); Hc(0AX); body := hb; n := hn; Detach;
    Reply(L, 200, "application/json", body, n); Free(body)
  END FilesList;

  PROCEDURE SendFile(L, h: INTEGER; name: ARRAY OF CHAR);   (* the open file h goes out, a piece at a time; "Range: bytes=a-b" *)
    VAR all, a, b, k, i: INTEGER; t: ARRAY 40 OF CHAR; v: ARRAY 48 OF CHAR; part: BOOLEAN;
  BEGIN
    all := Files2.Size(h); a := 0; b := all - 1; part := FALSE;
    Header(LIN(L), nin[L], "range:", v);
    IF (v[0] = "b") & (v[5] = "=") & (v[6] >= "0") & (v[6] <= "9") & (all > 0) THEN
      i := 6; a := 0; WHILE (v[i] >= "0") & (v[i] <= "9") DO IF a < 200000000 THEN a := a * 10 + ORD(v[i]) - ORD("0") ELSE a := 7FFFFFFFH END; INC(i) END;
      IF (v[i] = "-") & (v[i + 1] >= "0") & (v[i + 1] <= "9") THEN
        INC(i); k := 0; WHILE (v[i] >= "0") & (v[i] <= "9") DO IF k < 200000000 THEN k := k * 10 + ORD(v[i]) - ORD("0") ELSE k := 7FFFFFFFH END; INC(i) END;
        IF k < b THEN b := k END
      END;
      part := (a <= b); IF ~part THEN a := 0; b := all - 1 END
    END;
    ContentType(name, t); Detach;
    IF part THEN Hs("HTTP/1.0 206 Partial Content") ELSE Hs("HTTP/1.0 200 OK") END; Crlf;
    Hs("Content-Type: "); Hs(t); Crlf; Hs("Content-Length: "); Hn(b - a + 1); Crlf;
    IF part THEN Hs("Content-Range: bytes "); Hn(a); Hs("-"); Hn(b); Hs("/"); Hn(all); Crlf END;
    Hs("Accept-Ranges: bytes"); Crlf; Hs("Connection: close"); Crlf; Hs("X-Content-Type-Options: nosniff"); Crlf;
    Hs("Content-Security-Policy: sandbox"); Crlf;   (* a page somebody sent here is shown, but it cannot act as ours *)
    Crlf;
    big[L] := hb; nbig[L] := hn; pbig[L] := 0; Detach;
    IF a > 0 THEN k := Files2.Position(h, a) END;
    sH[L] := h; sN[L] := b - a + 1
  END SendFile;

  PROCEDURE UpFail(L: INTEGER; s: ARRAY OF CHAR);   (* the file that was coming is given up *)
  BEGIN
    IF uH[L] # 0 THEN Files2.Drop(uH[L]); uH[L] := 0 END; Free(cA[L]); cA[L] := 0;
    house := TRUE; ReplyS(L, 404, s); house := FALSE
  END UpFail;

  PROCEDURE UpDone(L: INTEGER);   (* all its bytes came *)
    VAR ok: BOOLEAN; t: ARRAY 120 OF CHAR;
  BEGIN
    ok := TRUE; IF uB[L] > 0 THEN ok := Files2.Put(uH[L], cA[L], uB[L]) END;
    IF ok THEN ok := Files2.End(uH[L]); uH[L] := 0 END;
    IF ok THEN
      Free(cA[L]); cA[L] := 0; INC(nshare);
      t := "saved in "; Cop(Share1.dir[uK[L]], sb); i2s(t, sb); Cop(" (", sb); i2s(t, sb); Num(cN[L], sb); i2s(t, sb); Cop(" bytes)", sb); i2s(t, sb);
      Out.String("Net2: a file came from "); ShowIp(LIP(L)); Out.String(": "); Out.String(Share1.dir[uK[L]]); Out.String("/"); Out.String(uName[L]); Out.String(", "); N(cN[L]); Out.String(" bytes"); Out.Ln;
      house := TRUE; ReplyS(L, 200, t); house := FALSE
    ELSE UpFail(L, "it could not be written: no room left, or the disk does not answer")
    END
  END UpDone;

  PROCEDURE UpMore(L, a, n: INTEGER);   (* n more bytes of the file, at address a *)
    VAR k: INTEGER;
  BEGIN
    WHILE (n > 0) & (uH[L] # 0) DO
      k := PIECE - uB[L]; IF k > n THEN k := n END;
      Copy(cA[L] + uB[L], a, k); uB[L] := uB[L] + k; cAm[L] := cAm[L] + k; a := a + k; n := n - k;
      IF uB[L] = PIECE THEN uB[L] := 0; IF ~Files2.Put(uH[L], cA[L], PIECE) THEN UpFail(L, "it could not be written: no room left, or the disk does not answer") END END
    END;
    IF (uH[L] # 0) & (cAm[L] >= cN[L]) THEN UpDone(L) END
  END UpMore;

  PROCEDURE UpStart(L: INTEGER; name: ARRAY OF CHAR);   (* PUT /files/NAME or /files/MUSIC/NAME: the body starts *)
    VAR r, i, he, n, k, at: INTEGER;
  BEGIN
    r := LIN(L); he := -1;
    FOR i := 3 TO nin[L] - 1 DO IF (he < 0) & (G(r + i - 3) = 13) & (G(r + i - 2) = 10) & (G(r + i - 1) = 13) & (G(r + i) = 10) THEN he := i + 1 END END;
    n := HeaderLen(r, he, "content-length:"); k := Share1.Folder(name, at);
    i := 0; WHILE (i < 199) & (name[at + i] # 0X) DO uName[L][i] := name[at + i]; INC(i) END; uName[L][i] := 0X;
    IF ~PasswordOk(L) THEN ReplyS(L, 404, "wrong password")
    ELSIF (n < 0) OR (n = 7FFFFFFFH) THEN ReplyS(L, 404, "a file up to 2 GB, with its Content-Length")
    ELSIF name[at + i] # 0X THEN ReplyS(L, 404, "this name is too long")
    ELSIF ~Share1.Clean(uName[L]) THEN ReplyS(L, 404, "a file needs a name")
    ELSIF ~Files2.OnStick() THEN ReplyS(L, 404, "there is no disk and no stick to keep it on")
    ELSIF ~Share1.Fits(n) THEN ReplyS(L, 404, "there is no room for it any more")
    ELSE
      IF k < 0 THEN k := Share1.Kind(uName[L]) END; uK[L] := k;
      uH[L] := Share1.New(k, uName[L], 0); cA[L] := Alloc(PIECE);
      IF (uH[L] = 0) OR (cA[L] = 0) THEN UpFail(L, "it cannot be written here")
      ELSE cN[L] := n; cAm[L] := 0; uB[L] := 0; k := nin[L] - he; IF k > n THEN k := n END; UpMore(L, r + he, k); IF n = 0 THEN (* UpMore made it *) END
      END
    END
  END UpStart;

  PROCEDURE FilesGet(L: INTEGER; path: ARRAY OF CHAR);   (* GET /files... *)
    VAR nm: ARRAY 330 OF CHAR; i, k, at, h: INTEGER;
  BEGIN
    IF (path[6] = 0X) OR (path[7] = 0X) THEN FilesPage(L)
    ELSE
      i := 0; WHILE (i < 329) & (path[7 + i] # 0X) DO nm[i] := path[7 + i]; INC(i) END; nm[i] := 0X;
      IF SameS(nm, "list") THEN FilesList(L)
      ELSIF SameS(nm, "check") THEN IF PasswordOk(L) THEN ReplyS(L, 200, "ok") ELSE ReplyS(L, 200, "wrong password") END
      ELSE
        k := Share1.Folder(nm, at); h := 0; IF k >= 0 THEN h := Share1.Open(k, nm, at) END;
        IF h = 0 THEN ReplyS(L, 404, "there is no such file") ELSE SendFile(L, h, nm) END
      END
    END
  END FilesGet;

  PROCEDURE FilesDelete(L: INTEGER; path: ARRAY OF CHAR);
    VAR nm: ARRAY 330 OF CHAR; i, k, at: INTEGER;
  BEGIN
    i := 0; WHILE (i < 329) & (path[7 + i] # 0X) DO nm[i] := path[7 + i]; INC(i) END; nm[i] := 0X; k := Share1.Folder(nm, at);
    IF ~PasswordOk(L) THEN ReplyS(L, 404, "wrong password")
    ELSIF k < 0 THEN ReplyS(L, 404, "there is no such file")
    ELSIF Share1.Delete(k, nm, at) THEN ReplyS(L, 200, "deleted")
    ELSE ReplyS(L, 404, "it could not be deleted")
    END
  END FilesDelete;

  PROCEDURE Http(L: INTEGER);
    VAR r, i, k, ce, h: INTEGER; path: ARRAY 420 OF CHAR; put, del: BOOLEAN;
  BEGIN
    r := LIN(L);
    put := (G(r) = ORD("P")) & (G(r + 1) = ORD("U")) & (G(r + 2) = ORD("T")) & (G(r + 3) = ORD(" "));
    del := (G(r) = ORD("D")) & (G(r + 1) = ORD("E")) & (G(r + 2) = ORD("L")) & (G(r + 6) = ORD(" "));
    IF ~put & ~del & ~((G(r) = ORD("G")) & (G(r + 1) = ORD("E")) & (G(r + 2) = ORD("T")) & (G(r + 3) = ORD(" "))) THEN ReplyS(L, 404, "only GET, PUT and DELETE")
    ELSE
      k := 0; i := 4; IF del THEN i := 7 END;
      WHILE (i < nin[L]) & (G(r + i) # ORD(" ")) & (k < 419) DO   (* the path, with %XX decoded *)
        IF (G(r + i) = ORD("%")) & (i + 2 < nin[L]) & (HexDigit(G(r + i + 1)) >= 0) & (HexDigit(G(r + i + 2)) >= 0) THEN
          path[k] := CHR(HexDigit(G(r + i + 1)) * 16 + HexDigit(G(r + i + 2))); i := i + 2
        ELSE path[k] := CHR(G(r + i))
        END;
        INC(k); INC(i)
      END;
      path[k] := 0X;
      house := Starts(path, "/files") & ((path[6] = 0X) OR (path[6] = "/") OR (path[6] = "?"));
      IF house THEN
        IF path[6] = "?" THEN path[6] := 0X END;
        IF put THEN IF k > 7 THEN i := 0; REPEAT path[i] := path[i + 7]; INC(i) UNTIL path[i - 1] = 0X; UpStart(L, path) ELSE ReplyS(L, 404, "PUT /files/NAME") END
        ELSIF del THEN IF k > 7 THEN FilesDelete(L, path) ELSE ReplyS(L, 404, "DELETE /files/FOLDER/NAME") END
        ELSE FilesGet(L, path)
        END;
        house := FALSE
      ELSIF del THEN ReplyS(L, 404, "DELETE only on /files")
      ELSIF put THEN
        IF (k > 8) & Starts(path, "/update/") THEN   (* the English path: same as /actualizare/NAME *)
          i := 0; WHILE path[8 + i] # 0X DO INC(i) END; IF i > 140 THEN i := 140 END;
          path[13 + i] := 0X; WHILE i > 0 DO DEC(i); path[13 + i] := path[8 + i] END;   (* the name moves where Put looks for it *)
          Put(L, path)
        ELSIF (k > 13) & Starts(path, "/actualizare/") THEN Put(L, path) ELSE ReplyS(L, 404, "PUT only on /update/NAME") END
      ELSIF SameS(path, "/actualizare") OR SameS(path, "/actualizare/") OR SameS(path, "/update") OR SameS(path, "/update/") THEN UpdatePage(L)
      ELSIF SameS(path, "/actualizare/stare") OR SameS(path, "/update/status") THEN UpdateStatus(L)
      ELSIF SameS(path, "/actualizare/reporneste") OR SameS(path, "/update/reboot") THEN
        IF PasswordOk(L) THEN Update1.AskReboot; ReplyS(L, 200, "rebooting the kernel now")
        ELSE ReplyS(L, 404, "wrong password - see the kernel screen (F1)")
        END
      ELSIF SameS(path, "/") OR SameS(path, "/index.html") THEN
        Reply(L, 200, "text/html; charset=utf-8", KNet.Page(), KNet.PageLen())
      ELSIF SameS(path, "/api/cub") THEN ApiCube(L)
      ELSIF SameS(path, "/api/origin") THEN ApiOrigin(L)
      ELSIF Starts(path, "/terminal") THEN Terminal(L, path)
      ELSIF (k > 9) & (path[0] = "/") & (path[1] = "f") & (path[2] = "/") & (path[3] >= "0") & (path[3] <= "6")
        & (path[4] = ",") & (path[6] = ",") & (path[8] = "/") THEN
        i := 0; WHILE (i < 63) & (path[9 + i] # 0X) DO nm[i] := path[9 + i]; INC(i) END; nm[i] := 0X; h := 0;
        ce := Cube1.What(ORD(path[3]) - ORD("0"), ORD(path[5]) - ORD("0"), ORD(path[7]) - ORD("0"), SYSTEM.ADR(nm), SYSTEM.ADR(text));
        IF ce = 0 THEN   (* not one of the cube's own: a file of the house? *)
          i := 0; REPEAT path[i] := path[i + 9]; INC(i) UNTIL path[i - 1] = 0X;
          h := Share1.FromCube(path);
          IF h # 0 THEN SendFile(L, h, path) ELSE ReplyS(L, 404, "nothing with this name in the cell") END
        ELSIF ce = 3 THEN ReplyS(L, 404, "the file is on another machine (in its corner); read it through Cube (colt.py / mount)")
        ELSIF ce = 2 THEN Reply(L, 200, "text/plain; charset=utf-8", SYSTEM.ADR(text) + 4, R(SYSTEM.ADR(text)))
        ELSE StickFile(L)
        END
      ELSE ReplyS(L, 404, "does not exist")
      END
    END
  END Http;

  (* ---------- a TCP segment ---------- *)
  PROCEDURE Drop(L, mm: INTEGER);   (* removes the first mm bytes from the connection input *)
  BEGIN Copy(LIN(L), LIN(L) + mm, nin[L] - mm); nin[L] := nin[L] - mm
  END Drop;

  PROCEDURE Loose(L: INTEGER);   (* what the connection held: memory, the file it was sending, the half of a file it was receiving *)
  BEGIN
    Free(big[L]); big[L] := 0; nbig[L] := 0; pbig[L] := 0; Free(cA[L]); cA[L] := 0; sN[L] := 0;
    IF sH[L] # 0 THEN Files2.Close(sH[L]); sH[L] := 0 END;
    IF uH[L] # 0 THEN Files2.Drop(uH[L]); uH[L] := 0 END
  END Loose;

  PROCEDURE IsFree(L: INTEGER);
  BEGIN Loose(L); st[L] := FREE
  END IsFree;

  PROCEDURE Near(ip: INTEGER): BOOLEAN;   (* an address of a house, not of the internet *)
    VAR a, b: INTEGER;
  BEGIN a := G(ip); b := G(ip + 1)
    RETURN (a = 10) OR (a = 172) & (b >= 16) & (b < 32) OR (a = 192) & (b = 168) OR (a = 169) & (b = 254) OR (a = 100) & (b >= 64) & (b < 128)
  END Near;

  PROCEDURE Tcp(ip, mac, t, n: INTEGER);
    VAR sp, dp, seq, ack, hl, fl, data, nd, L, i, conf, k, mm, r: INTEGER; done: BOOLEAN;
  BEGIN
    sp := G16(t); dp := G16(t + 2); seq := G32(t + 4); ack := G32(t + 8);
    hl := G(t + 12) DIV 16 * 4; fl := G(t + 13);
    L := ClientOf(ip, sp, dp);
    IF L >= 0 THEN IF (hl >= 20) & (hl <= n) THEN CTcp(L, seq, ack, fl, t + hl, n - hl) END
    ELSIF ((dp = PORT) OR (dp = 80)) & (hl >= 20) & (hl <= n) THEN
      data := t + hl; nd := n - hl;
      L := -1;
      FOR i := 0 TO LINKS - 1 DO
        IF (st[i] # FREE) & Same(LIP(i), ip, 4) & (port[i] = sp) & (lport[i] = dp) THEN L := i END
      END;
      IF Bit(fl, 2) THEN   (* RST *)
        IF L >= 0 THEN KNet.Lock; Cube1.Forget(1 + L); Leave(L); KNet.Unlock; IsFree(L) END
      ELSIF L < 0 THEN
        IF Bit(fl, 1) & Near(ip) THEN   (* SYN for a new connection *)
          FOR i := CL0 - 1 TO 0 BY -1 DO IF st[i] = FREE THEN L := i END END;
          IF (L < 0) & (dp = 80) THEN   (* full: we drop the oldest browser *)
            FOR i := 0 TO LINKS - 1 DO IF (lport[i] = 80) & ((L < 0) OR (tt[i] - tt[L] < 0)) THEN L := i END END
          END;
          IF L >= 0 THEN
            Loose(L); fin[L] := 0; pw[L] := G16(t + 14); ta[L] := Ms(); dup[L] := 0; nin[L] := 0; nout[L] := 0; corner[L] := 0;
            Copy(LIP(L), ip, 4); Copy(LMAC(L), mac, 6); port[L] := sp; lport[L] := dp;
            rcv[L] := seq + 1; una[L] := Ms() * 7919 + 1; nxt[L] := una[L];
            st[L] := SYN; tt[L] := Ms();
            Segment(L, 12H, una[L], 0, 0);   (* SYN+ACK *)
            INC(una[L]); nxt[L] := una[L]
          END
        END
      ELSE
        ta[L] := Ms();
        IF Bit(fl, 4) THEN   (* ACK: what reached the other side *)
          IF st[L] = SYN THEN st[L] := LINKED END;
          conf := ack - una[L];
          IF (conf = 0) & (nd = 0) & (nout[L] > 0) & (G16(t + 14) = pw[L]) & (pw[L] > 0) & (fin[L] = 0) THEN   (* the same answer again: a piece got lost on the way *)
            INC(dup[L]); IF dup[L] = 3 THEN SendAll(L); dup[L] := -30 END
          ELSIF conf > 0 THEN dup[L] := 0
          END;
          pw[L] := G16(t + 14);
          IF (conf > 0) & (conf <= nout[L]) THEN
            Copy(LOUT(L), LOUT(L) + conf, nout[L] - conf); nout[L] := nout[L] - conf; una[L] := ack
          END;
          IF lport[L] = 80 THEN
            IF (fin[L] # 0) & (ack = nxt[L]) & (nout[L] = 0) THEN st[L] := FREE; L := -1   (* our FIN arrived *)
            ELSE Pump(L)
            END
          END
        END;
        IF L < 0 THEN (* done *)
        ELSIF (lport[L] = 80) & (uH[L] # 0) THEN   (* a file of the house comes: onto the disk, then we say we have it *)
          IF (nd > 0) & (seq = rcv[L]) THEN
            k := nd; IF k > cN[L] - cAm[L] THEN k := cN[L] - cAm[L] END;
            rcv[L] := rcv[L] + nd; tt[L] := Ms();
            KNet.Lock; UpMore(L, data, k); KNet.Unlock;
            IF uH[L] = 0 THEN nin[L] := 0; Pump(L) ELSE Segment(L, 10H, nxt[L], 0, 0) END
          ELSIF nd > 0 THEN Segment(L, 10H, nxt[L], 0, 0)
          END;
          IF Bit(fl, 0) THEN   (* it left in the middle *)
            rcv[L] := seq + nd + 1; Segment(L, 11H, nxt[L], 0, 0); IsFree(L)
          END
        ELSIF (lport[L] = 80) & (cA[L] # 0) THEN   (* the body of a PUT, straight into its block *)
          IF (nd > 0) & (seq = rcv[L]) THEN
            k := nd; IF k > cN[L] - cAm[L] THEN k := cN[L] - cAm[L] END;
            Copy(cA[L] + cAm[L], data, k); cAm[L] := cAm[L] + k; rcv[L] := rcv[L] + nd; tt[L] := Ms();
            IF cAm[L] >= cN[L] THEN KNet.Lock; BodyDone(L); KNet.Unlock; nin[L] := 0; Pump(L)
            ELSE Segment(L, 10H, nxt[L], 0, 0)
            END
          ELSIF nd > 0 THEN Segment(L, 10H, nxt[L], 0, 0)
          END;
          IF Bit(fl, 0) THEN rcv[L] := seq + nd + 1; Segment(L, 10H, nxt[L], 0, 0) END
        ELSIF lport[L] = 80 THEN   (* the browser *)
          IF (nd > 0) & (seq = rcv[L]) THEN
            k := nd; IF nin[L] + k > BUF THEN k := BUF - nin[L] END;
            Copy(LIN(L) + nin[L], data, k); nin[L] := nin[L] + k; rcv[L] := rcv[L] + nd;
            done := FALSE; r := LIN(L);
            FOR i := 3 TO nin[L] - 1 DO
              IF (G(r + i - 3) = 13) & (G(r + i - 2) = 10) & (G(r + i - 1) = 13) & (G(r + i) = 10) THEN done := TRUE END
            END;
            IF done & (big[L] = 0) & (fin[L] = 0) THEN
              KNet.Lock; Http(L); KNet.Unlock; nin[L] := 0;
              IF cA[L] # 0 THEN Segment(L, 10H, nxt[L], 0, 0) ELSE Pump(L) END
            ELSE Segment(L, 10H, nxt[L], 0, 0)
            END
          ELSIF nd > 0 THEN Segment(L, 10H, nxt[L], 0, 0)
          END;
          IF Bit(fl, 0) THEN
            rcv[L] := seq + nd + 1; Segment(L, 10H, nxt[L], 0, 0);
            IF fin[L] # 0 THEN st[L] := FREE END
          END
        ELSE   (* Styx, on 564 *)
          IF nd > 0 THEN
            IF (seq = rcv[L]) & (nin[L] + nd <= BUF) THEN
              Copy(LIN(L) + nin[L], data, nd); nin[L] := nin[L] + nd; rcv[L] := rcv[L] + nd;
              done := FALSE;
              WHILE ~done & (nin[L] >= 4) DO
                mm := GL(LIN(L), 4);
                IF (mm < 7) OR (mm > MSIZE) THEN nin[L] := 0
                ELSIF nin[L] < mm THEN done := TRUE   (* unfinished message: we wait for the rest *)
                ELSE
                  KNet.Lock;
                  IF corner[L] # 0 THEN FromMachine(L, LIN(L), mm)   (* a corner machine *)
                  ELSIF ~IsMachine(L, LIN(L), mm) THEN
                    current := L;   (* every connection with its fids: channel 1 + L *)
                    r := Cube1.Message(1 + L, LIN(L), r30);
                    IF r > 0 THEN AddOut(L, r30, r) END;
                    current := -1
                  END;
                  KNet.Unlock;
                  Drop(L, mm)
                END
              END
            END;
            IF nout[L] > 0 THEN SendAll(L) ELSE Segment(L, 10H, nxt[L], 0, 0) END   (* or only ACK *)
          END;
          IF Bit(fl, 0) THEN   (* FIN: we say goodbye *)
            rcv[L] := seq + nd + 1;
            Segment(L, 11H, nxt[L], 0, 0);
            KNet.Lock; Cube1.Forget(1 + L); Leave(L); KNet.Unlock;
            st[L] := FREE
          END
        END
      END
    END
  END Tcp;

  (* ---------- the name toor7.local (mDNS, RFC 6762): who asks the whole house gets our address ---------- *)
  PROCEDURE PutName(a: INTEGER): INTEGER;   (* 5 toor7 5 local 0 *)
    VAR i: INTEGER; w: ARRAY 14 OF CHAR;
  BEGIN w := " toor7 local"; FOR i := 0 TO 11 DO P(a + i, ORD(w[i])) END; P(a, 5); P(a + 6, 5); P(a + 12, 0)
    RETURN 13
  END PutName;

  PROCEDURE IsName(a, n: INTEGER): BOOLEAN;   (* the name asked at a (n bytes left) is ours? *)
    VAR i: INTEGER; w: ARRAY 14 OF CHAR; ok: BOOLEAN;
  BEGIN w := " toor7 local"; ok := n >= 13; IF ok THEN ok := (G(a) = 5) & (G(a + 6) = 5) & (G(a + 12) = 0) END; i := 1;
    WHILE ok & (i < 12) DO IF i # 6 THEN ok := Lower(G(a + i)) = ORD(w[i]) END; INC(i) END
    RETURN ok
  END IsName;

  PROCEDURE SayName(ip, mac, to, ident: INTEGER; v4, v6: BOOLEAN);   (* the answer to ip:to (5353 = to the whole house); v6: "I have no IPv6" *)
    VAR u, d, k, i: INTEGER; all: BOOLEAN; group: ARRAY 2 OF INTEGER; gm: ARRAY 2 OF INTEGER;
  BEGIN
    all := to = 5353; u := ie + 34; d := u + 8;
    P16(d, 0); IF ~all THEN P16(d, ident) END; P16(d + 2, 8400H); P16(d + 4, 0); P16(d + 6, 0); P16(d + 8, 0); P16(d + 10, 0); k := 12;
    IF ~all THEN P16(d + 4, 1); k := k + PutName(d + k); IF v4 THEN P16(d + k, 1) ELSE P16(d + k, 28) END; P16(d + k + 2, 1); k := k + 4 END;
    IF v4 THEN
      k := k + PutName(d + k); P16(d + k, 1); IF all THEN P16(d + k + 2, 8001H) ELSE P16(d + k + 2, 1) END; P32(d + k + 4, 120); P16(d + k + 8, 4);
      Copy(d + k + 10, IP(), 4); k := k + 14; P16(d + 6, G16(d + 6) + 1)
    END;
    IF v6 & all THEN   (* NSEC: this name has only an IPv4 address *)
      k := k + PutName(d + k); P16(d + k, 47); P16(d + k + 2, 8001H); P32(d + k + 4, 120); P16(d + k + 8, 16); k := k + 10;
      k := k + PutName(d + k); P(d + k, 0); P(d + k + 1, 1); P(d + k + 2, 40H); k := k + 3; P16(d + 6, G16(d + 6) + 1)
    END;
    P16(u, 5353); P16(u + 2, to); P16(u + 4, 8 + k); P16(u + 6, 0); ttl := 255;
    IF all THEN
      i := SYSTEM.ADR(group[0]); P(i, 224); P(i + 1, 0); P(i + 2, 0); P(i + 3, 251);
      k := SYSTEM.ADR(gm[0]); P(k, 1); P(k + 1, 0); P(k + 2, 5EH); P(k + 3, 0); P(k + 4, 0); P(k + 5, 0FBH);
      IpSend(k, i, 17, G16(u + 4))
    ELSE IpSend(mac, ip, 17, G16(u + 4))
    END;
    ttl := 64
  END SayName;

  PROCEDURE NameAsked(ip, mac, p, np: INTEGER);   (* a question to the whole house *)
    VAR d, n, k, q, t: INTEGER; v4, v6: BOOLEAN;
  BEGIN d := p + 8; n := G16(p + 4) - 8; IF n > np - 8 THEN n := np - 8 END; v4 := FALSE; v6 := FALSE;
    IF (n >= 12) & (G(d + 2) < 128) & Near(ip) THEN
      k := 12; q := G16(d + 4); IF q > 20 THEN q := 20 END;
      WHILE (q > 0) & (k + 5 <= n) DO
        IF IsName(d + k, n - k) THEN t := G16(d + k + 13); IF (t = 1) OR (t = 255) THEN v4 := TRUE ELSIF t = 28 THEN v6 := TRUE END END;
        k := SkipName(d, k, n) + 4; DEC(q)
      END;
      IF v4 OR v6 THEN SayName(ip, mac, G16(p), G16(d), v4, v6) END
    END
  END NameAsked;

  (* ---------- a packet ---------- *)
  PROCEDURE Packet(n: INTEGER);
    VAR et, h, hl, all, pr, p, np: INTEGER;
  BEGIN
    IF n >= 14 THEN
      et := G16(pk + 12);
      IF (et = 806H) & (n >= 42) THEN Arp
      ELSIF (et = 800H) & (n >= 34) THEN
        h := pk + 14; hl := G(h) MOD 16 * 4; all := G16(h + 2); pr := G(h + 9);
        IF all > n - 14 THEN all := n - 14 END;
        p := h + hl; np := all - hl;
        IF np < 0 THEN (* broken *)
        ELSIF (pr = 17) & (np >= 8) & (G16(p + 2) = 68) THEN DhcpGot(p + 8, np - 8)
        ELSIF hasIp & (pr = 17) & (np >= 20) & (G16(p + 2) = 5353) & (G(h + 16) = 224) & (G(h + 19) = 251) THEN NameAsked(h + 12, pk + 6, p, np)
        ELSIF hasIp & Same(h + 16, IP(), 4) THEN
          ArpKeep(h + 12, pk + 6);
          IF (pr = 1) & (np >= 8) & (G(p) = 8) THEN   (* ping: we answer *)
            Copy(ie + 34, p, np); P(ie + 34, 0); P16(ie + 36, 0);
            P16(ie + 36, 65535 - Sum(ie + 34, np, 0));
            IpSend(pk + 6, h + 12, 1, np)
          ELSIF (pr = 6) & (np >= 20) THEN Tcp(h + 12, pk + 6, p, np)
          ELSIF (pr = 17) & (np >= 8) & (G16(p) = 53) THEN DnsGot(p, np)
          END
        END
      END
    END
  END Packet;

  (* ---------- the network task (called by the kernel, does not return while the card works) ---------- *)
  PROCEDURE Run*;
    VAR n, k, i: INTEGER;
  BEGIN
    current := -1; ttl := 64; Prepare;
    IF ~Card() THEN   (* no card: the cells already asked for fail, new ones are not given *)
      KNet.Lock; cardKnown := TRUE;
      FOR i := CL0 TO LINKS - 1 DO IF st[i] = CLIENT THEN Fail(i, "no network card") END END;
      KNet.Unlock
    ELSE
      cardOk := TRUE; cardKnown := TRUE;
      Watch1.Net(5);
      KNet.Lock; Share1.Origin; KNet.Unlock;
      ttl := 64; told := 0; ipid := 1; xid := 7C0B0000H + Ms() MOD 4096; phase := 1; DhcpSend(1); dt := Ms();
      Watch1.Net(6);
      WHILE TRUE DO
        k := 0; n := Receive();
        WHILE n > 0 DO KNet.Lock; Packet(n); KNet.Unlock; INC(k); IF k < 64 THEN n := Receive() ELSE n := 0 END END;
        KNet.Lock;
        IF hasIp & (told < 2) & (Ms() - tLease > 1000 * (told + 1)) THEN INC(told); SayName(0, 0, 5353, 0, TRUE, FALSE) END;   (* "toor7.local is here", twice *)
        IF (phase < 3) & (Ms() - dt > 3000) THEN   (* no answer: we try again *)
          phase := 1; INC(xid); DhcpSend(1); dt := Ms()
        END;
        FOR i := 0 TO CL0 - 1 DO   (* we resend what was not acknowledged *)
          IF (st[i] = LINKED) & (nout[i] > 0) & (Ms() - tt[i] > 400) THEN SendAll(i) END
        END;
        FOR i := 0 TO CL0 - 1 DO   (* a browser silent for 30 s: we drop it *)
          IF (st[i] # FREE) & (lport[i] = 80) & (Ms() - ta[i] > 30000) THEN IsFree(i) END
        END;
        IF (phase = 3) & (Ms() - tLease > lease DIV 2) THEN phase := 4; INC(xid); DhcpSend(5); dt := Ms()   (* half of its time is gone: the address, please, for a new while *)
        ELSIF phase = 4 THEN
          IF Ms() - tLease > lease THEN phase := 1; INC(xid); DhcpSend(1); dt := Ms() ELSIF Ms() - dt > 20000 THEN DhcpSend(5); dt := Ms() END
        END;
        FOR i := CL0 TO LINKS - 1 DO IF st[i] = CLIENT THEN CPas(i) END END;   (* the fairies' links *)
        KNet.Unlock;
        IF k = 0 THEN KNet.Sleep(1) END
      END
    END
  END Run;

END Net2.
