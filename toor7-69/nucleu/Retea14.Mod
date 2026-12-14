MODULE Retea14;  (* RETEA 14 (14 dec 2026): Retea13 cu Actualizare4.
     RETEA 13 (14 dec 2026): si celule care doar afla adresa unui nume ("nume:0"): DNS-ul pentru programele
     Linux (puntea8 + Dns7). Apelul 13 primeste: 6 ip(c, loc) -> 4 octeti cand numele e aflat; 7 disponibil(c) -> cati octeti
     asteapta in celula (-1 = inchisa), pentru poll.
   RETEA 12 (14 dec 2026): reteaua in cub. Pion: "nu vreau ca la linux. Noi avem cubul tridimensional".
     Zanele nu primesc socluri: o legatura spre lume e o CELULA a cubului, pe stratul z = 5 (49 de celule).
     Celula e aleasa dupa numele adresei (djb2 al lui "nume:port" MOD 49, apoi urmatoarea libera), asa ca acelasi loc
     din lume cade mereu in aceeasi celula. Zana lucreaza doar cu numarul celulei c = y * 7 + x (apelul 13, Plasa7):
       0 deschide("nume:port") -> c    1 stare(c)    2 trimite(c, date)    3 primeste(c, loc)    4 inchide(c)    5 motiv(c)
     Nucleul face singur tot drumul: numele prin DNS (serverul primit prin DHCP), ARP pana la router, TCP care cheama el
     (SYN cu MSS, fereastra = cat loc mai e in celula), apoi datele curg prin celula. Legaturile se vad in /api/cub (fel 3).
   RETEA 11 (11 dec 2026): Retea10 + parola la actualizari (antetul X-Parola, verificat de Actualizare3).
     RETEA 10 (11 dec 2026): ca Retea9, pentru Toor7 (Actualizare3, Cub3).
     RETEA 9 (11 dec 2026): ca Retea8, plus actualizarile prin browser (Actualizare3):
       GET /actualizare (pagina cu "alege fisierul" + Trimite, buna pe telefon), GET /actualizare/stare (jurnalul),
       GET /actualizare/reporneste, PUT /actualizare/NUME (corpul fisierului; ex: curl -T CUB3D.ELF http://IP/actualizare/CUB3D.ELF).
       Corpul unui PUT nu mai trece prin tamponul de 16 KB al legaturii: merge direct intr-un bloc de marimea lui.
     RETEA 8 (10 dec 2026): ca Retea7, pentru Tor7 (cu Cub3).
     RETEA 7 (10 dec 2026): reteaua lui Cub, scrisa in Oberon, pentru metal31.
     Pleaca de la Retea6 (placa Realtek prin porturi IO pe laptop, e1000 in QEMU) si de la net30.c, care a murit:
       placa (e1000 / Realtek 8101/8168), ARP, DHCP, ping,
       TCP pe 564 (Styx/9P: fiecare legatura are fid-urile ei in Cub3, pe canalul 1 + legatura),
       masinile din colturi (Tversion "Cub-colt K NUME", mesajele 200 lista, 210 cerere, 211 bucata),
       browserul pe portul 80:  /  /api/cub  /f/X,Y,Z/NUME.
     Nucleul porneste sarcina "retea" doar daca linia Limine contine "cubretea" si cheama Ruleaza.
     De la nucleu ii trebuie doar Nucleu31 (ceasul, somnul, lacatul, pagina) si memoria din Nucleu30.
     Pion & Claude, 10.12.2026 *)

  IMPORT SYSTEM, Out, Fisier, Cub3, Nucleu30, Nucleu31, Actualizare4;

  CONST
    NR = 32;          (* descriptori pe fiecare sens *)
    PORT = 564;       (* Styx *)
    LEG = 26;         (* legaturi TCP deodata: 0..9 ascultate (564, 80), 10..25 ale zanelor *)
    CL0 = 10; ZL = 5; CLIENT = 7;
    CNUME = 1; CARP = 2; CSYN = 3; CLEG = 4; CINCH = 5; CESU = 6; CGATA = 7;   (* CGATA: numele aflat, celula fara TCP *)
    BUF = 16384;      (* intrare / iesire pe legatura *)
    MSIZE = 8192;     (* cel mai mare mesaj 9P *)
    CERERI = 32;
    ZANE = 64;
    LIBER = 0; SYN = 1; LEGAT = 2;

  VAR
    mem: ARRAY 42000 OF INTEGER;      (* descriptori si tampoane pentru placa, pachetele, raspunsurile lui Cub *)
    lb: ARRAY LEG * 8192 OF INTEGER;  (* intrarea si iesirea fiecarei legaturi *)
    lh: ARRAY LEG * 4 OF INTEGER;     (* IP (4) si MAC (6) al celui de dincolo, pe legatura *)
    eu: ARRAY 16 OF INTEGER;          (* mac 0, ip 8, router 12, masca 16, oferta 20, server 24, pseudo-antet 32 *)
    arp: ARRAY 8 * 4 OF INTEGER; narp: INTEGER;
    m, rxr, txr, rxb, txb, ie, pk, r30, cm: INTEGER;
    tip, bar, io, rxi, txi, ipid, xid, faza, dt: INTEGER;
    areIp: BOOLEAN;
    st, port, lport, una, nxt, rcv, nin, nout, tt, colt, mare, nmare, pmare, fin: ARRAY LEG OF INTEGER;
    cf, cc, ctag: ARRAY CERERI OF INTEGER;   (* cererile catre masini: folosita, cine a citit, tag *)
    acum: INTEGER;                           (* legatura care vorbeste acum cu Cub (-1 = alta) *)
    hb, hn, hc: INTEGER;                     (* raspunsul browserului, in constructie *)
    nm: ARRAY 64 OF CHAR;
    sb: ARRAY 160 OF CHAR;
    text: ARRAY 2112 OF CHAR;
    dd: ARRAY 8 OF INTEGER;
    adresa*: ARRAY 20 OF CHAR;               (* IP-ul primit prin DHCP, ca text ("" pana atunci) *)
    cA, cN, cAm: ARRAY LEG OF INTEGER;       (* corpul unui PUT: bloc, cat trebuie, cat a venit *)
    cNume: ARRAY LEG OF ARRAY 64 OF CHAR;
    (* legaturile zanelor, celulele stratului z = 5 *)
    cst, cel, czana, ct, cn, c0, cfer: ARRAY LEG OF INTEGER;
    chost: ARRAY LEG OF ARRAY 64 OF CHAR;
    cwhy: ARRAY LEG OF ARRAY 48 OF CHAR;
    celLeg: ARRAY 49 OF INTEGER;
    portNou: INTEGER; placaOk, stiuPlaca, gataCel: BOOLEAN;
    hop: ARRAY 2 OF INTEGER;

  (* ---------- unelte ---------- *)
  PROCEDURE Bit(x, k: INTEGER): BOOLEAN;
  BEGIN RETURN ODD(ASR(x, k))
  END Bit;

  PROCEDURE Si(x, y: INTEGER): INTEGER;   (* x AND y *)
    VAR r, k: INTEGER;
  BEGIN r := 0; FOR k := 0 TO 31 DO IF Bit(x, k) & Bit(y, k) THEN r := r + LSL(1, k) END END; RETURN r
  END Si;

  PROCEDURE Pune1(x, k: INTEGER): INTEGER;
  BEGIN IF ~Bit(x, k) THEN x := x + LSL(1, k) END; RETURN x
  END Pune1;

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

  PROCEDURE G16(a: INTEGER): INTEGER;   (* octetul mare primul, ca in retea *)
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

  PROCEDURE GL(a, k: INTEGER): INTEGER;   (* k octeti, cel mai mic primul (ca in 9P) *)
    VAR v, i: INTEGER;
  BEGIN v := 0; FOR i := k - 1 TO 0 BY -1 DO v := LSL(v, 8) + G(a + i) END; RETURN v
  END GL;

  PROCEDURE PL(a, v, k: INTEGER);
    VAR i: INTEGER;
  BEGIN FOR i := 0 TO k - 1 DO P(a + i, v); v := ASR(v, 8) END
  END PL;

  PROCEDURE Copy(d, s, n: INTEGER);   (* inainte: merge si cand d < s se suprapun *)
    VAR i: INTEGER;
  BEGIN FOR i := 0 TO n - 1 DO SYSTEM.PUT8(d + i, SYSTEM.GET8(s + i)) END
  END Copy;

  PROCEDURE Zero(d, n: INTEGER);
    VAR i: INTEGER;
  BEGIN FOR i := 0 TO n - 1 DO SYSTEM.PUT8(d + i, 0) END
  END Zero;

  PROCEDURE Egal(a, b, n: INTEGER): BOOLEAN;
    VAR i: INTEGER; e: BOOLEAN;
  BEGIN e := TRUE; FOR i := 0 TO n - 1 DO IF G(a + i) # G(b + i) THEN e := FALSE END END; RETURN e
  END Egal;

  PROCEDURE Lung(s: ARRAY OF CHAR): INTEGER;
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO INC(i) END; RETURN i
  END Lung;

  PROCEDURE LungM(a: INTEGER): INTEGER;   (* sir C din memorie *)
    VAR i: INTEGER;
  BEGIN i := 0; WHILE G(a + i) # 0 DO INC(i) END; RETURN i
  END LungM;

  PROCEDURE EgalS(a, b: ARRAY OF CHAR): BOOLEAN;
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(a)) & (i < LEN(b)) & (a[i] # 0X) & (a[i] = b[i]) DO INC(i) END
    RETURN ((i = LEN(a)) OR (a[i] = 0X)) & ((i = LEN(b)) OR (b[i] = 0X))
  END EgalS;

  PROCEDURE Ms(): INTEGER;
  BEGIN RETURN Nucleu31.Ms()
  END Ms;

  PROCEDURE Asteapta(ms: INTEGER);
    VAR t: INTEGER;
  BEGIN t := Ms(); WHILE Ms() - t < ms DO Nucleu31.Dormi(1) END
  END Asteapta;

  PROCEDURE Aloca(n: INTEGER): INTEGER;
    VAR a: INTEGER;
  BEGIN Nucleu31.Lacat; a := Nucleu30.Aloca(n); Nucleu31.Deschide; RETURN a
  END Aloca;

  PROCEDURE Elib(a: INTEGER);
  BEGIN IF a # 0 THEN Nucleu31.Lacat; Nucleu30.Elibereaza(a); Nucleu31.Deschide END
  END Elib;

  (* ---------- scris pe ecran / serial ---------- *)
  PROCEDURE N(x: INTEGER);
  BEGIN Out.Int(x, 0)
  END N;

  PROCEDURE Hex(x, cifre: INTEGER);
    VAR d: ARRAY 8 OF CHAR; i, v: INTEGER;
  BEGIN
    FOR i := 7 TO 0 BY -1 DO
      v := x MOD 16; x := ASR(x, 4);
      IF v < 10 THEN d[i] := CHR(ORD("0") + v) ELSE d[i] := CHR(ORD("a") + v - 10) END
    END;
    FOR i := 8 - cifre TO 7 DO Out.Char(d[i]) END
  END Hex;

  PROCEDURE IpText(a: INTEGER);   (* adresa <- a.b.c.d *)
    VAR i, k, v: INTEGER; t: ARRAY 4 OF CHAR;
  BEGIN k := 0;
    FOR i := 0 TO 3 DO
      v := G(a + i);
      IF v >= 100 THEN adresa[k] := CHR(ORD("0") + v DIV 100); INC(k) END;
      IF v >= 10 THEN adresa[k] := CHR(ORD("0") + v DIV 10 MOD 10); INC(k) END;
      adresa[k] := CHR(ORD("0") + v MOD 10); INC(k);
      IF i < 3 THEN adresa[k] := "."; INC(k) END
    END;
    adresa[k] := 0X; t[0] := 0X
  END IpText;

  PROCEDURE ArataIp(a: INTEGER);
  BEGIN N(G(a)); Out.Char("."); N(G(a + 1)); Out.Char("."); N(G(a + 2)); Out.Char("."); N(G(a + 3))
  END ArataIp;

  PROCEDURE MAC(): INTEGER; BEGIN RETURN SYSTEM.ADR(eu[0]) END MAC;
  PROCEDURE IP(): INTEGER; BEGIN RETURN SYSTEM.ADR(eu[0]) + 8 END IP;
  PROCEDURE DNS(): INTEGER; BEGIN RETURN SYSTEM.ADR(eu[0]) + 52 END DNS;
  PROCEDURE LIP(L: INTEGER): INTEGER; BEGIN RETURN SYSTEM.ADR(lh[0]) + L * 16 END LIP;
  PROCEDURE LMAC(L: INTEGER): INTEGER; BEGIN RETURN SYSTEM.ADR(lh[0]) + L * 16 + 4 END LMAC;
  PROCEDURE LIN(L: INTEGER): INTEGER; BEGIN RETURN SYSTEM.ADR(lb[0]) + L * 2 * BUF END LIN;
  PROCEDURE LOUT(L: INTEGER): INTEGER; BEGIN RETURN SYSTEM.ADR(lb[0]) + L * 2 * BUF + BUF END LOUT;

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

  (* ---------- Intel e1000 (QEMU) ---------- *)
  PROCEDURE EInit;
    VAR i, d, lo, hi, t0: INTEGER;
  BEGIN
    W(bar, Pune1(R(bar), 26)); Asteapta(10);
    t0 := Ms(); WHILE Bit(R(bar), 26) & (Ms() - t0 < 500) DO Nucleu31.Dormi(1) END;
    W(bar, Pune1(Pune1(R(bar), 6), 5));   (* SLU, ASDE *)
    lo := R(bar + 5400H); hi := R(bar + 5404H);
    FOR i := 0 TO 3 DO P(MAC() + i, ASR(lo, 8 * i)) END; P(MAC() + 4, hi); P(MAC() + 5, ASR(hi, 8));
    FOR i := 0 TO 127 DO W(bar + 5200H + i * 4, 0) END;
    FOR i := 0 TO NR - 1 DO d := rxr + i * 16; W(d, rxb + i * 2048); W(d + 4, 0); W(d + 8, 0); W(d + 12, 0) END;
    W(bar + 2800H, rxr); W(bar + 2804H, 0); W(bar + 2808H, NR * 16); W(bar + 2810H, 0); W(bar + 2818H, NR - 1);
    W(bar + 100H, 2 + 8000H + 4000000H);   (* EN, BAM, SECRC, 2048 *)
    FOR i := 0 TO NR - 1 DO d := txr + i * 16; W(d, txb + i * 2048); W(d + 4, 0); W(d + 8, 0); W(d + 12, 1) END;
    W(bar + 3800H, txr); W(bar + 3804H, 0); W(bar + 3808H, NR * 16); W(bar + 3810H, 0); W(bar + 3818H, 0);
    W(bar + 410H, 10 + 10 * 1024 + 10 * 100000H);
    W(bar + 400H, 2 + 8 + 15 * 16 + 64 * 4096);
    rxi := 0; txi := 0
  END EInit;

  PROCEDURE ETrimite(n: INTEGER);
    VAR d, i: INTEGER;
  BEGIN
    d := txr + txi * 16;
    i := 0; WHILE (i < 100000) & ~Bit(G(d + 12), 0) DO INC(i) END;   (* descriptorul e iar al nostru *)
    Copy(txb + txi * 2048, ie, n);
    W(d + 8, n + 0B000000H); W(d + 12, 0); txi := (txi + 1) MOD NR; W(bar + 3818H, txi)
  END ETrimite;

  PROCEDURE EPrimeste(): INTEGER;
    VAR d, n: INTEGER;
  BEGIN
    d := rxr + rxi * 16; n := 0;
    IF Bit(G(d + 12), 0) THEN
      n := R(d + 8) MOD 10000H; IF n > 1600 THEN n := 1600 END; Copy(pk, rxb + rxi * 2048, n);
      W(d + 12, 0); W(bar + 2818H, rxi); rxi := (rxi + 1) MOD NR
    END;
    RETURN n
  END EPrimeste;

  (* ---------- Realtek 8101/8168/8169 (laptopul), prin porturi IO ---------- *)
  PROCEDURE RCap(i: INTEGER): INTEGER;   (* al placii, ultimul?, 2047 octeti *)
    VAR v: INTEGER;
  BEGIN v := LSL(1, 31) + 2047; IF i = NR - 1 THEN v := v + LSL(1, 30) END; RETURN v
  END RCap;

  PROCEDURE RInit;
    VAR i, d, t0: INTEGER;
  BEGIN
    SYSTEM.OUT8(io + 37H, 10H); t0 := Ms();
    WHILE Bit(SYSTEM.IN8(io + 37H), 4) & (Ms() - t0 < 500) DO Nucleu31.Dormi(1) END;
    FOR i := 0 TO 5 DO P(MAC() + i, SYSTEM.IN8(io + i)) END;
    SYSTEM.OUT8(io + 50H, 0C0H);   (* deblocare configuratie *)
    SYSTEM.OUT16(io + 0E0H, Pune1(Pune1(SYSTEM.IN16(io + 0E0H), 3), 5));
    SYSTEM.OUT16(io + 0DAH, 1536);
    SYSTEM.OUT8(io + 0ECH, 3BH);
    FOR i := 0 TO NR - 1 DO d := rxr + i * 16; W(d, RCap(i)); W(d + 4, 0); W(d + 8, rxb + i * 2048); W(d + 12, 0) END;
    FOR i := 0 TO NR - 1 DO d := txr + i * 16; IF i = NR - 1 THEN W(d, LSL(1, 30)) ELSE W(d, 0) END; W(d + 4, 0); W(d + 8, txb + i * 2048); W(d + 12, 0) END;
    SYSTEM.OUT32(io + 20H, txr); SYSTEM.OUT32(io + 24H, 0); SYSTEM.OUT32(io + 0E4H, rxr); SYSTEM.OUT32(io + 0E8H, 0);
    SYSTEM.OUT8(io + 37H, 0CH);   (* RE, TE *)
    SYSTEM.OUT32(io + 40H, 3000000H + 700H);
    SYSTEM.OUT32(io + 44H, 0E000H + 700H + 0FH);
    SYSTEM.OUT32(io + 8, -1); SYSTEM.OUT32(io + 0CH, -1);
    SYSTEM.OUT16(io + 3CH, 0); SYSTEM.OUT16(io + 3EH, 0FFFFH);   (* fara intreruperi *)
    SYSTEM.OUT8(io + 50H, 0);
    rxi := 0; txi := 0
  END RInit;

  PROCEDURE RTrimite(n: INTEGER);
    VAR d, v, i: INTEGER;
  BEGIN
    d := txr + txi * 16;
    i := 0; WHILE (i < 100000) & Bit(R(d), 31) DO INC(i) END;
    Copy(txb + txi * 2048, ie, n);
    v := LSL(1, 31) + LSL(1, 29) + LSL(1, 28) + n; IF txi = NR - 1 THEN v := v + LSL(1, 30) END;
    W(d, v); txi := (txi + 1) MOD NR;
    SYSTEM.OUT8(io + 38H, 40H)
  END RTrimite;

  PROCEDURE RPrimeste(): INTEGER;
    VAR d, o, n: INTEGER;
  BEGIN
    d := rxr + rxi * 16; o := R(d); n := 0;
    IF ~Bit(o, 31) THEN
      n := o MOD 4000H - 4; IF n < 0 THEN n := 0 END; IF n > 1600 THEN n := 1600 END;
      Copy(pk, rxb + rxi * 2048, n);
      W(d, RCap(rxi)); rxi := (rxi + 1) MOD NR
    END;
    RETURN n
  END RPrimeste;

  PROCEDURE Trimite(n: INTEGER);
  BEGIN
    IF n < 60 THEN Zero(ie + n, 60 - n); n := 60 END;
    IF tip = 1 THEN ETrimite(n) ELSE RTrimite(n) END
  END Trimite;

  PROCEDURE Primeste(): INTEGER;
    VAR n: INTEGER;
  BEGIN IF tip = 1 THEN n := EPrimeste() ELSE n := RPrimeste() END; RETURN n
  END Primeste;

  PROCEDURE Placa(): BOOLEAN;
    VAR b, s, f, b0, s0, f0, v, id, cp, pm, k: INTEGER; bun: BOOLEAN;
  BEGIN
    b0 := -1; s0 := 0; f0 := 0; id := 0;
    FOR b := 0 TO 15 DO FOR s := 0 TO 31 DO FOR f := 0 TO 7 DO
      IF b0 < 0 THEN
        v := Pci(b, s, f, 0);
        IF (v MOD 10000H # 0FFFFH) & (ASR(Pci(b, s, f, 8), 16) MOD 10000H = 200H) THEN id := v; b0 := b; s0 := s; f0 := f END
      END
    END END END;
    bun := b0 >= 0;
    IF ~bun THEN Out.String("Retea14: n-am gasit placa de retea prin cablu"); Out.Ln
    ELSE
      cp := Pci(b0, s0, f0, 34H) MOD 256; k := 0;   (* trezire in D0, daca dormea *)
      WHILE (cp # 0) & (k < 20) DO
        v := Pci(b0, s0, f0, cp);
        IF v MOD 256 = 1 THEN
          pm := Pci(b0, s0, f0, cp + 4);
          IF pm MOD 4 # 0 THEN PciScrie(b0, s0, f0, cp + 4, pm - pm MOD 4); Asteapta(50) END
        END;
        cp := ASR(v, 8) MOD 256; INC(k)
      END;
      PciScrie(b0, s0, f0, 4, Pune1(Pune1(Pune1(Pci(b0, s0, f0, 4), 0), 1), 2));   (* IO, memorie, DMA *)
      m := (SYSTEM.ADR(mem[0]) + 4095) DIV 4096 * 4096;
      rxr := m; txr := m + 1000H; rxb := m + 2000H; txb := m + 12000H;
      ie := m + 22000H; pk := m + 22800H; r30 := m + 23000H; cm := m + 25000H;
      Zero(m, 25400H);
      v := Pci(b0, s0, f0, 10H);
      IF id MOD 10000H = 8086H THEN tip := 1; bar := Si(v, -16); EInit
      ELSIF (id MOD 10000H = 10ECH) & (ASR(id, 16) MOD 10000H # 8139H) & Bit(v, 0) THEN tip := 2; io := Si(v, -4); RInit
      ELSE bun := FALSE
      END;
      Out.String("Retea14: placa "); Hex(id MOD 10000H, 4); Out.Char(":"); Hex(ASR(id, 16) MOD 10000H, 4);
      IF ~bun THEN Out.String(" - nu o stiu inca")
      ELSE
        IF tip = 1 THEN Out.String(" (e1000)") ELSE Out.String(" (Realtek)") END;
        Out.String(", MAC "); FOR k := 0 TO 5 DO Hex(G(MAC() + k), 2); IF k < 5 THEN Out.Char(":") END END
      END;
      Out.Ln
    END
    RETURN bun
  END Placa;

  (* ---------- Ethernet, ARP, IPv4 ---------- *)
  PROCEDURE ArpTine(ip, mac: INTEGER);
    VAR i, k: INTEGER;
  BEGIN k := -1;
    FOR i := 0 TO narp - 1 DO IF Egal(SYSTEM.ADR(arp[0]) + i * 16, ip, 4) THEN k := i END END;
    IF k < 0 THEN IF narp < 8 THEN k := narp; INC(narp) ELSE k := 7 END END;
    Copy(SYSTEM.ADR(arp[0]) + k * 16, ip, 4); Copy(SYSTEM.ADR(arp[0]) + k * 16 + 4, mac, 6)
  END ArpTine;

  PROCEDURE Suma(a, n, s: INTEGER): INTEGER;   (* suma internetului, impaturita, fara complement *)
    VAR i: INTEGER;
  BEGIN
    i := 0; WHILE i + 1 < n DO s := s + G16(a + i); i := i + 2 END;
    IF ODD(n) THEN s := s + G(a + n - 1) * 256 END;
    WHILE s >= 10000H DO s := s MOD 10000H + s DIV 10000H END;
    RETURN s
  END Suma;

  PROCEDURE Eth(dst, t: INTEGER);
  BEGIN Copy(ie, dst, 6); Copy(ie + 6, MAC(), 6); P16(ie + 12, t)
  END Eth;

  PROCEDURE IpTrimite(dmac, dip, pr, lung: INTEGER);   (* datele sunt deja la ie + 34 *)
    VAR h: INTEGER;
  BEGIN
    Eth(dmac, 800H); h := ie + 14;
    P(h, 45H); P(h + 1, 0); P16(h + 2, 20 + lung); P16(h + 4, ipid); INC(ipid); P16(h + 6, 4000H);
    P(h + 8, 64); P(h + 9, pr); P16(h + 10, 0); Copy(h + 12, IP(), 4); Copy(h + 16, dip, 4);
    P16(h + 10, 65535 - Suma(h, 20, 0));
    Trimite(14 + 20 + lung)
  END IpTrimite;

  PROCEDURE Arp;
    VAR a, r: INTEGER;
  BEGIN a := pk + 14;
    IF (G16(a + 6) = 1) & areIp & Egal(a + 24, IP(), 4) THEN   (* cineva intreaba de noi *)
      ArpTine(a + 14, a + 8);
      Eth(a + 8, 806H); r := ie + 14;
      P16(r, 1); P16(r + 2, 800H); P(r + 4, 6); P(r + 5, 4); P16(r + 6, 2);
      Copy(r + 8, MAC(), 6); Copy(r + 14, IP(), 4); Copy(r + 18, a + 8, 6); Copy(r + 24, a + 14, 4);
      Trimite(42)
    ELSIF G16(a + 6) = 2 THEN ArpTine(a + 14, a + 8)
    END
  END Arp;

  (* ---------- DHCP ---------- *)
  PROCEDURE DhcpTrimite(fel: INTEGER);   (* 1 discover, 3 request *)
    VAR u, d, h, k, i: INTEGER;
  BEGIN
    u := ie + 34; d := u + 8; Zero(d, 300);
    P(d, 1); P(d + 1, 1); P(d + 2, 6); P32(d + 4, xid); P16(d + 10, 8000H);
    Copy(d + 28, MAC(), 6);
    P32(d + 236, 63825363H);
    k := 240;
    P(d + k, 53); P(d + k + 1, 1); P(d + k + 2, fel); k := k + 3;
    IF fel = 3 THEN
      P(d + k, 50); P(d + k + 1, 4); Copy(d + k + 2, IP() + 12, 4); k := k + 6;   (* oferta: eu+20 *)
      P(d + k, 54); P(d + k + 1, 4); Copy(d + k + 2, IP() + 16, 4); k := k + 6    (* server: eu+24 *)
    END;
    P(d + k, 55); P(d + k + 1, 3); P(d + k + 2, 1); P(d + k + 3, 3); P(d + k + 4, 6); P(d + k + 5, 255);
    P16(u, 68); P16(u + 2, 67); P16(u + 4, 8 + 300); P16(u + 6, 0);
    FOR i := 0 TO 5 DO P(ie + i, 255) END; Copy(ie + 6, MAC(), 6); P16(ie + 12, 800H);
    h := ie + 14;
    P(h, 45H); P(h + 1, 0); P16(h + 2, 20 + 8 + 300); P16(h + 4, ipid); INC(ipid); P16(h + 6, 0);
    P(h + 8, 64); P(h + 9, 17); P16(h + 10, 0); Zero(h + 12, 4); FOR i := 16 TO 19 DO P(h + i, 255) END;
    P16(h + 10, 65535 - Suma(h, 20, 0));
    Trimite(14 + 20 + 8 + 300)
  END DhcpTrimite;

  PROCEDURE DhcpPrimit(d, n: INTEGER);
    VAR fel, k, o, l: INTEGER; srv, gw, mk, dn: ARRAY 4 OF INTEGER;
  BEGIN
    IF (n >= 240) & (G32(d + 4) = xid) & (G(d) = 2) THEN
      fel := 0; FOR k := 0 TO 3 DO srv[k] := 0; gw[k] := 0; mk[k] := 255; dn[k] := 0 END; mk[3] := 0;
      k := 240;
      WHILE (k + 1 < n) & (G(d + k) # 255) DO
        o := G(d + k); l := G(d + k + 1);
        IF o = 0 THEN INC(k)
        ELSE
          IF o = 53 THEN fel := G(d + k + 2) END;
          IF (o = 54) & (l = 4) THEN FOR o := 0 TO 3 DO srv[o] := G(d + k + 2 + o) END END;
          IF (o = 3) & (l >= 4) THEN FOR o := 0 TO 3 DO gw[o] := G(d + k + 2 + o) END END;
          IF (o = 1) & (l = 4) THEN FOR o := 0 TO 3 DO mk[o] := G(d + k + 2 + o) END END;
          IF (o = 6) & (l >= 4) THEN FOR o := 0 TO 3 DO dn[o] := G(d + k + 2 + o) END END;
          k := k + 2 + l
        END
      END;
      IF (fel = 2) & (faza = 1) THEN
        Copy(IP() + 12, d + 16, 4); FOR k := 0 TO 3 DO P(IP() + 16 + k, srv[k]) END;
        faza := 2; DhcpTrimite(3); dt := Ms()
      ELSIF (fel = 5) & (faza = 2) THEN
        Copy(IP(), d + 16, 4);
        FOR k := 0 TO 3 DO P(IP() + 4 + k, gw[k]); P(IP() + 8 + k, mk[k]); P(DNS() + k, dn[k]) END;
        IF dn[0] = 0 THEN Copy(DNS(), IP() + 4, 4) END;   (* fara server de nume: intrebam routerul *)
        areIp := TRUE; faza := 3;
        Out.String("Retea14: Cub pe retea: "); ArataIp(IP()); Out.String(" port "); N(PORT);
        Out.String("  (Linux: mount -t 9p -o trans=tcp,port=564,version=9p2000 "); ArataIp(IP()); Out.String(" /mnt/cub)"); Out.Ln;
        Out.String("Retea14: Cub in browser: http://"); ArataIp(IP()); Out.String("/"); Out.Ln;
        Out.String("Retea14: actualizari: http://"); ArataIp(IP()); Out.String("/actualizare"); Out.Ln;
        Out.String("Retea14: numele le intreb la "); ArataIp(DNS()); Out.String("; legaturile zanelor stau pe stratul z = 5 al cubului"); Out.Ln;
        IpText(IP())
      END
    END
  END DhcpPrimit;

  (* ---------- TCP: ascultare pe 564 si 80; legaturile zanelor cheama ele ---------- *)
  PROCEDURE Fer(L: INTEGER): INTEGER;   (* fereastra anuntata: pentru o zana, cat loc mai e in celula ei *)
    VAR w: INTEGER;
  BEGIN
    IF L >= CL0 THEN w := BUF - nin[L]; cfer[L] := w ELSE w := 8192 END
    RETURN w
  END Fer;

  PROCEDURE Segment(L, fl, seq, date, n: INTEGER);
    VAR t, ps, s: INTEGER;
  BEGIN
    t := ie + 34;
    P16(t, lport[L]); P16(t + 2, port[L]); P32(t + 4, seq); P32(t + 8, rcv[L]);
    P(t + 12, 50H); P(t + 13, fl); P16(t + 14, Fer(L)); P16(t + 16, 0); P16(t + 18, 0);
    IF n > 0 THEN Copy(t + 20, date, n) END;
    ps := SYSTEM.ADR(eu[0]) + 32;
    Copy(ps, IP(), 4); Copy(ps + 4, LIP(L), 4); P(ps + 8, 0); P(ps + 9, 6); P16(ps + 10, 20 + n);
    s := Suma(ps, 12, 0); s := Suma(t, 20 + n, s);
    P16(t + 16, 65535 - s);
    IpTrimite(LMAC(L), LIP(L), 6, 20 + n)
  END Segment;

  PROCEDURE TrimiteDela(L, o: INTEGER);   (* trimite iesirea de la o incolo *)
    VAR k: INTEGER;
  BEGIN
    WHILE o < nout[L] DO
      k := nout[L] - o; IF k > 1400 THEN k := 1400 END;
      Segment(L, 18H, una[L] + o, LOUT(L) + o, k); o := o + 1400
    END;
    nxt[L] := una[L] + nout[L]; tt[L] := Ms()
  END TrimiteDela;

  PROCEDURE TrimiteTot(L: INTEGER);   (* (re)trimite tot ce n-a fost confirmat *)
  BEGIN TrimiteDela(L, 0)
  END TrimiteTot;

  PROCEDURE Pompa(L: INTEGER);   (* muta din raspunsul mare in fereastra de trimis *)
    VAR k: INTEGER;
  BEGIN
    IF mare[L] # 0 THEN
      k := nmare[L] - pmare[L]; IF k > BUF - nout[L] THEN k := BUF - nout[L] END;
      IF k > 0 THEN
        Copy(LOUT(L) + nout[L], mare[L] + pmare[L], k); nout[L] := nout[L] + k; pmare[L] := pmare[L] + k;
        TrimiteDela(L, nxt[L] - una[L])
      END;
      IF (pmare[L] >= nmare[L]) & (nout[L] = 0) & (fin[L] = 0) THEN   (* tot a ajuns: inchidem noi *)
        Elib(mare[L]); mare[L] := 0;
        Segment(L, 11H, nxt[L], 0, 0); INC(nxt[L]); fin[L] := 1
      END
    END
  END Pompa;

  PROCEDURE AdaugaOut(L, a, n: INTEGER);
  BEGIN IF nout[L] + n <= BUF THEN Copy(LOUT(L) + nout[L], a, n); nout[L] := nout[L] + n END
  END AdaugaOut;

  (* ---------- legaturile zanelor: celulele stratului z = 5 ---------- *)
  PROCEDURE Pregateste;
    VAR i: INTEGER;
  BEGIN
    IF ~gataCel THEN
      FOR i := 0 TO 48 DO celLeg[i] := -1 END;
      FOR i := 0 TO LEG - 1 DO cst[i] := 0; cel[i] := -1 END;
      portNou := Ms() MOD 9000; gataCel := TRUE
    END
  END Pregateste;

  PROCEDURE ArpCauta(ip: INTEGER): INTEGER;   (* locul lui ip in tabelul ARP, -1 *)
    VAR i, k: INTEGER;
  BEGIN k := -1; FOR i := 0 TO narp - 1 DO IF Egal(SYSTEM.ADR(arp[0]) + i * 16, ip, 4) THEN k := i END END
    RETURN k
  END ArpCauta;

  PROCEDURE ArpCere(ip: INTEGER);   (* "cine are ip?" catre toti *)
    VAR i, r: INTEGER;
  BEGIN
    FOR i := 0 TO 5 DO P(ie + i, 255) END; Copy(ie + 6, MAC(), 6); P16(ie + 12, 806H); r := ie + 14;
    P16(r, 1); P16(r + 2, 800H); P(r + 4, 6); P(r + 5, 4); P16(r + 6, 1);
    Copy(r + 8, MAC(), 6); Copy(r + 14, IP(), 4); Zero(r + 18, 6); Copy(r + 24, ip, 4);
    Trimite(42)
  END ArpCere;

  PROCEDURE Hop(dip: INTEGER): INTEGER;   (* pe unde trece: dip daca e in reteaua noastra, altfel routerul *)
    VAR k: INTEGER; acasa: BOOLEAN;
  BEGIN
    acasa := TRUE;
    FOR k := 0 TO 3 DO IF Si(G(dip + k), G(IP() + 8 + k)) # Si(G(IP() + k), G(IP() + 8 + k)) THEN acasa := FALSE END END;
    IF acasa THEN Copy(SYSTEM.ADR(hop[0]), dip, 4) ELSE Copy(SYSTEM.ADR(hop[0]), IP() + 4, 4) END
    RETURN SYSTEM.ADR(hop[0])
  END Hop;

  PROCEDURE NumeLeg(L: INTEGER);   (* nm := "nume:port" *)
    VAR i, j, p: INTEGER; d: ARRAY 8 OF CHAR;
  BEGIN
    i := 0; WHILE (i < 50) & (chost[L][i] # 0X) DO nm[i] := chost[L][i]; INC(i) END;
    nm[i] := ":"; INC(i); p := port[L]; j := 0;
    REPEAT d[j] := CHR(ORD("0") + p MOD 10); p := p DIV 10; INC(j) UNTIL p = 0;
    WHILE j > 0 DO DEC(j); nm[i] := d[j]; INC(i) END; nm[i] := 0X
  END NumeLeg;

  PROCEDURE Spune(L: INTEGER; s: ARRAY OF CHAR);
  BEGIN
    NumeLeg(L);
    Out.String("Retea14: celula "); N(cel[L] MOD 7); Out.Char(","); N(cel[L] DIV 7); Out.Char(","); N(ZL);
    Out.String(" ("); Out.String(nm); Out.String("): "); Out.String(s); Out.Ln
  END Spune;

  PROCEDURE Esec(L: INTEGER; s: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN
    cst[L] := CESU; i := 0; WHILE (i < 47) & (i < LEN(s)) & (s[i] # 0X) DO cwhy[L][i] := s[i]; INC(i) END; cwhy[L][i] := 0X;
    Spune(L, s)
  END Esec;

  PROCEDURE StareL(L: INTEGER): INTEGER;   (* 1 se leaga, 2 legata (sau mai are date), 3 inchisa, 4 esuata *)
    VAR r: INTEGER;
  BEGIN
    IF cst[L] = CLEG THEN r := 2
    ELSIF cst[L] = CINCH THEN IF nin[L] > 0 THEN r := 2 ELSE r := 3 END
    ELSIF cst[L] = CESU THEN r := 4
    ELSIF cst[L] = CGATA THEN r := 5
    ELSE r := 1
    END
    RETURN r
  END StareL;

  PROCEDURE ClientDe(ip, sp, dp: INTEGER): INTEGER;
    VAR i, L: INTEGER;
  BEGIN L := -1;
    FOR i := CL0 TO LEG - 1 DO
      IF (st[i] = CLIENT) & (lport[i] = dp) & (port[i] = sp) & Egal(LIP(i), ip, 4) THEN L := i END
    END
    RETURN L
  END ClientDe;

  PROCEDURE SegSyn(L: INTEGER);   (* SYN cu MSS 1460 *)
    VAR t, ps, s: INTEGER;
  BEGIN
    t := ie + 34;
    P16(t, lport[L]); P16(t + 2, port[L]); P32(t + 4, una[L]); P32(t + 8, 0);
    P(t + 12, 60H); P(t + 13, 02H); P16(t + 14, Fer(L)); P16(t + 16, 0); P16(t + 18, 0);
    P(t + 20, 2); P(t + 21, 4); P16(t + 22, 1460);
    ps := SYSTEM.ADR(eu[0]) + 32;
    Copy(ps, IP(), 4); Copy(ps + 4, LIP(L), 4); P(ps + 8, 0); P(ps + 9, 6); P16(ps + 10, 24);
    s := Suma(ps, 12, 0); s := Suma(t, 24, s);
    P16(t + 16, 65535 - s);
    IpTrimite(LMAC(L), LIP(L), 6, 24)
  END SegSyn;

  PROCEDURE DnsCere(L: INTEGER): BOOLEAN;   (* intrebarea "A" pentru chost[L]; FALSE = inca nu stim MAC-ul *)
    VAR u, d, k, j, lp, h, m: INTEGER; ok: BOOLEAN;
  BEGIN
    h := Hop(DNS()); m := ArpCauta(h); ok := m >= 0;
    IF ~ok THEN ArpCere(h)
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
      IpTrimite(SYSTEM.ADR(arp[0]) + m * 16 + 4, DNS(), 17, 8 + k)
    END
    RETURN ok
  END DnsCere;

  PROCEDURE PesteNume(d, k, n: INTEGER): INTEGER;   (* sare peste un nume DNS de la d + k *)
  BEGIN
    WHILE (k < n) & (G(d + k) # 0) & (G(d + k) < 0C0H) DO k := k + 1 + G(d + k) END;
    IF (k < n) & (G(d + k) >= 0C0H) THEN k := k + 2 ELSE k := k + 1 END
    RETURN k
  END PesteNume;

  PROCEDURE DnsPrimit(p, np: INTEGER);
    VAR L, d, n, k, an, tip, rl, i: INTEGER; gasit: BOOLEAN;
  BEGIN
    L := G16(p + 2) - 5300; d := p + 8; n := np - 8;
    IF (L >= CL0) & (L < LEG) & (n >= 12) THEN
      IF (st[L] = CLIENT) & (cst[L] = CNUME) & (G16(d) = 4000 + L) THEN
        an := G16(d + 6); gasit := FALSE;
        IF G(d + 3) MOD 16 = 0 THEN
          k := PesteNume(d, 12, n) + 4; i := 0;
          WHILE ~gasit & (i < an) & (k + 10 <= n) DO
            k := PesteNume(d, k, n); tip := G16(d + k); rl := G16(d + k + 8);
            IF (tip = 1) & (rl = 4) & (k + 14 <= n) THEN Copy(LIP(L), d + k + 10, 4); gasit := TRUE END;
            k := k + 10 + rl; INC(i)
          END
        END;
        IF gasit THEN
          NumeLeg(L); Out.String("Retea14: "); Out.String(nm); Out.String(" e la "); ArataIp(LIP(L)); Out.Ln;
          IF port[L] = 0 THEN cst[L] := CGATA ELSE cst[L] := CARP END; ct[L] := 0; cn[L] := 0
        ELSE Esec(L, "nu gasesc numele (DNS)")
        END
      END
    END
  END DnsPrimit;

  PROCEDURE CTcp(L, seq, ack, fl, date, nd: INTEGER);   (* un segment pentru celula unei zane *)
    VAR conf, k: INTEGER;
  BEGIN
    IF Bit(fl, 2) THEN   (* RST *)
      IF cst[L] = CSYN THEN Esec(L, "serverul a refuzat legatura")
      ELSIF cst[L] = CLEG THEN cst[L] := CINCH; Spune(L, "serverul a taiat legatura")
      END
    ELSIF cst[L] = CSYN THEN
      IF Bit(fl, 1) & Bit(fl, 4) & (ack = una[L] + 1) THEN
        rcv[L] := seq + 1; una[L] := ack; nxt[L] := una[L]; cst[L] := CLEG; tt[L] := Ms();
        Segment(L, 10H, nxt[L], 0, 0);
        IF nout[L] > 0 THEN TrimiteTot(L) END;
        Spune(L, "legata")
      END
    ELSIF (cst[L] = CLEG) OR (cst[L] = CINCH) THEN
      IF Bit(fl, 4) THEN
        conf := ack - una[L];
        IF (conf > 0) & (conf <= nout[L]) THEN
          Copy(LOUT(L), LOUT(L) + conf, nout[L] - conf); nout[L] := nout[L] - conf; una[L] := ack
        END
      END;
      IF nd > 0 THEN
        IF seq = rcv[L] THEN
          k := nd; IF k > BUF - nin[L] THEN k := BUF - nin[L] END;
          IF k > 0 THEN Copy(LIN(L) + nin[L], date, k); nin[L] := nin[L] + k; rcv[L] := rcv[L] + k END
        END;
        Segment(L, 10H, nxt[L], 0, 0)
      END;
      IF Bit(fl, 0) & (seq + nd = rcv[L]) & (cst[L] = CLEG) THEN
        rcv[L] := rcv[L] + 1; Segment(L, 10H, nxt[L], 0, 0); cst[L] := CINCH
      END
    END
  END CTcp;

  PROCEDURE CPas(L: INTEGER);   (* un pas al legaturii L, din bucla retelei *)
    VAR now, h, m: INTEGER;
  BEGIN
    now := Ms();
    IF cst[L] = CNUME THEN
      IF ~areIp THEN IF now - c0[L] > 20000 THEN Esec(L, "fara adresa IP (DHCP)") END
      ELSIF now - ct[L] > 1500 THEN
        IF cn[L] >= 5 THEN Esec(L, "serverul de nume nu raspunde")
        ELSIF DnsCere(L) THEN ct[L] := now; INC(cn[L])
        ELSE ct[L] := now - 1300
        END
      END
    ELSIF cst[L] = CARP THEN
      h := Hop(LIP(L)); m := ArpCauta(h);
      IF m >= 0 THEN
        Copy(LMAC(L), SYSTEM.ADR(arp[0]) + m * 16 + 4, 6);
        cst[L] := CSYN; ct[L] := 0; cn[L] := 0; una[L] := now * 7919 + L * 1000 + 1; nxt[L] := una[L] + 1
      ELSIF now - ct[L] > 500 THEN
        IF cn[L] >= 8 THEN Esec(L, "routerul nu raspunde (ARP)") ELSE ArpCere(h); ct[L] := now; INC(cn[L]) END
      END
    ELSIF cst[L] = CSYN THEN
      IF now - ct[L] > 1000 THEN
        IF cn[L] >= 10 THEN Esec(L, "serverul nu raspunde") ELSE SegSyn(L); ct[L] := now; INC(cn[L]) END
      END
    ELSIF (cst[L] = CLEG) OR (cst[L] = CINCH) THEN
      IF nxt[L] - una[L] < nout[L] THEN TrimiteDela(L, nxt[L] - una[L])
      ELSIF (nout[L] > 0) & (now - tt[L] > 500) THEN TrimiteTot(L)
      END;
      IF (cst[L] = CLEG) & (cfer[L] < BUF DIV 2) & (BUF - nin[L] >= BUF DIV 2) THEN Segment(L, 10H, nxt[L], 0, 0) END
    END
  END CPas;

  (* ---------- ce cheama zanele (apelul 13, prin Apel3); adresele sunt in nucleu ---------- *)
  PROCEDURE CelulaLui(c, zana: INTEGER): INTEGER;   (* legatura din celula c, daca e a zanei *)
    VAR L: INTEGER;
  BEGIN
    L := -1; Pregateste;
    IF (c >= 0) & (c < 49) THEN L := celLeg[c]; IF (L >= 0) & (czana[L] # zana) THEN L := -1 END END
    RETURN L
  END CelulaLui;

  PROCEDURE LDeschide*(a, n, zana: INTEGER): INTEGER;   (* "nume:port" (n octeti la a) -> celula, -1 *)
    VAR L, i, j, c, h, p, v, d: INTEGER; nr: BOOLEAN;
  BEGIN
    Nucleu31.Lacat; Pregateste; c := -1;
    L := -1; FOR i := LEG - 1 TO CL0 BY -1 DO IF st[i] = LIBER THEN L := i END END;
    IF (L >= 0) & (placaOk OR ~stiuPlaca) & (n > 0) THEN   (* placa inca nu e gata: legatura asteapta *)
      i := 0; j := 0; h := 5381;
      WHILE (i < n) & (G(a + i) # 0) & (G(a + i) # ORD(":")) & (j < 63) DO chost[L][j] := CHR(G(a + i)); INC(j); INC(i) END;
      chost[L][j] := 0X; p := 80;
      IF (i < n) & (G(a + i) = ORD(":")) THEN
        INC(i); p := 0; WHILE (i < n) & (G(a + i) >= ORD("0")) & (G(a + i) <= ORD("9")) DO p := p * 10 + G(a + i) - ORD("0"); INC(i) END
      END;
      IF (j > 0) & (p >= 0) & (p < 65536) THEN   (* port 0: doar numele *)
        port[L] := p; NumeLeg(L);
        i := 0; WHILE nm[i] # 0X DO h := (h * 33 + ORD(nm[i])) MOD 1000000007; INC(i) END;
        c := h MOD 49; i := 0; WHILE (i < 49) & (celLeg[c] >= 0) DO c := (c + 1) MOD 49; INC(i) END;
        IF i = 49 THEN c := -1
        ELSE
          celLeg[c] := L; cel[L] := c; czana[L] := zana; st[L] := CLIENT;
          lport[L] := 49152 + portNou MOD 16000; INC(portNou);
          nin[L] := 0; nout[L] := 0; mare[L] := 0; fin[L] := 0; colt[L] := 0; cA[L] := 0;
          ct[L] := 0; cn[L] := 0; c0[L] := Ms(); cfer[L] := BUF; cwhy[L][0] := 0X; tt[L] := Ms();
          nr := TRUE; v := 0; d := 0; i := 0;   (* "a.b.c.d": fara DNS *)
          WHILE chost[L][i] # 0X DO
            IF chost[L][i] = "." THEN IF d < 4 THEN P(LIP(L) + d, v) END; INC(d); v := 0
            ELSIF (chost[L][i] >= "0") & (chost[L][i] <= "9") THEN v := v * 10 + ORD(chost[L][i]) - ORD("0")
            ELSE nr := FALSE
            END;
            INC(i)
          END;
          IF nr & (d = 3) THEN P(LIP(L) + 3, v); IF p = 0 THEN cst[L] := CGATA ELSE cst[L] := CARP END ELSE cst[L] := CNUME END;
          Spune(L, "o zana a deschis-o")
        END
      END
    END;
    Nucleu31.Deschide
    RETURN c
  END LDeschide;

  PROCEDURE LStare*(c, zana: INTEGER): INTEGER;
    VAR L, r: INTEGER;
  BEGIN Nucleu31.Lacat; L := CelulaLui(c, zana); IF L < 0 THEN r := 0 ELSE r := StareL(L) END; Nucleu31.Deschide
    RETURN r
  END LStare;

  PROCEDURE LTrimite*(c, a, n, zana: INTEGER): INTEGER;   (* intra in celula; pleaca din bucla retelei *)
    VAR L, k: INTEGER;
  BEGIN
    Nucleu31.Lacat; L := CelulaLui(c, zana); k := -1;
    IF (L >= 0) & (cst[L] >= CNUME) & (cst[L] <= CLEG) THEN
      k := n; IF k > BUF - nout[L] THEN k := BUF - nout[L] END; IF k < 0 THEN k := 0 END;
      IF k > 0 THEN Copy(LOUT(L) + nout[L], a, k); nout[L] := nout[L] + k END
    END;
    Nucleu31.Deschide
    RETURN k
  END LTrimite;

  PROCEDURE LPrimeste*(c, a, cap, zana: INTEGER): INTEGER;   (* ce a venit in celula, cel mult cap *)
    VAR L, k: INTEGER;
  BEGIN
    Nucleu31.Lacat; L := CelulaLui(c, zana); k := -1;
    IF L >= 0 THEN
      k := nin[L]; IF k > cap THEN k := cap END;
      IF k > 0 THEN Copy(a, LIN(L), k); Copy(LIN(L), LIN(L) + k, nin[L] - k); nin[L] := nin[L] - k END
    END;
    Nucleu31.Deschide
    RETURN k
  END LPrimeste;

  PROCEDURE Elibereaza(L: INTEGER);
  BEGIN
    IF (cst[L] = CLEG) OR (cst[L] = CINCH) THEN Segment(L, 11H, nxt[L], 0, 0) END;   (* FIN *)
    IF cel[L] >= 0 THEN celLeg[cel[L]] := -1 END;
    cel[L] := -1; cst[L] := 0; st[L] := LIBER; nin[L] := 0; nout[L] := 0
  END Elibereaza;

  PROCEDURE LInchide*(c, zana: INTEGER);
    VAR L: INTEGER;
  BEGIN Nucleu31.Lacat; L := CelulaLui(c, zana); IF L >= 0 THEN Elibereaza(L) END; Nucleu31.Deschide
  END LInchide;

  PROCEDURE LIp*(c, a, zana: INTEGER): INTEGER;   (* adresa aflata (4 octeti la a): 4; 0 inca nu; -1 esuat *)
    VAR L, r: INTEGER;
  BEGIN
    Nucleu31.Lacat; L := CelulaLui(c, zana); r := -1;
    IF L >= 0 THEN
      IF (cst[L] = CGATA) OR (cst[L] >= CARP) & (cst[L] <= CINCH) THEN Copy(a, LIP(L), 4); r := 4
      ELSIF cst[L] = CNUME THEN r := 0
      END
    END;
    Nucleu31.Deschide
    RETURN r
  END LIp;

  PROCEDURE LDisponibil*(c, zana: INTEGER): INTEGER;   (* octetii care asteapta in celula; -1 = inchisa / esuata *)
    VAR L, r: INTEGER;
  BEGIN
    Nucleu31.Lacat; L := CelulaLui(c, zana); r := -1;
    IF L >= 0 THEN
      r := nin[L];
      IF (r = 0) & ((cst[L] = CINCH) OR (cst[L] = CESU)) THEN r := -1 END
    END;
    Nucleu31.Deschide
    RETURN r
  END LDisponibil;

  PROCEDURE LMotiv*(c, a, cap, zana: INTEGER): INTEGER;   (* de ce a esuat (sir C) *)
    VAR L, i: INTEGER;
  BEGIN
    Nucleu31.Lacat; L := CelulaLui(c, zana); i := 0;
    IF (L >= 0) & (cap > 0) THEN
      WHILE (i < cap - 1) & (cwhy[L][i] # 0X) DO P(a + i, ORD(cwhy[L][i])); INC(i) END
    END;
    IF cap > 0 THEN P(a + i, 0) END;
    Nucleu31.Deschide
    RETURN i
  END LMotiv;

  PROCEDURE LUitaZana*(zana: INTEGER);   (* zana s-a terminat: celulele ei se elibereaza *)
    VAR L: INTEGER;
  BEGIN
    Nucleu31.Lacat; Pregateste;
    FOR L := CL0 TO LEG - 1 DO IF (st[L] = CLIENT) & (czana[L] = zana) THEN Elibereaza(L) END END;
    Nucleu31.Deschide
  END LUitaZana;

  (* ---------- masinile din colturi (colt.py) ---------- *)
  PROCEDURE Numeste(k: INTEGER; s: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) & (i < 47) DO nm[i] := s[i]; INC(i) END; nm[i] := 0X;
    Cub3.Numeste(k, SYSTEM.ADR(nm))
  END Numeste;

  PROCEDURE Pleaca(L: INTEGER);   (* cheamata cu lacatul pus *)
    VAR k, i: INTEGER;
  BEGIN
    IF colt[L] # 0 THEN
      k := colt[L]; Cub3.StergeColt(k); Numeste(k, "");
      FOR i := 0 TO CERERI - 1 DO IF (cf[i] # 0) & (cc[i] = L) THEN cf[i] := 0 END END;
      Out.String("Retea14: masina din coltul "); N(k); Out.String(" a plecat"); Out.Ln;
      colt[L] := 0
    END
  END Pleaca;

  (* Cub (prin Nucleu30.Cere) vrea o bucata dintr-un fisier al masinii din coltul c *)
  PROCEDURE Cere*(c, adrNume, off, n, tag: INTEGER): INTEGER;
    VAR M, i, k, l, r: INTEGER;
  BEGIN
    M := -1; FOR i := 0 TO LEG - 1 DO IF (st[i] = LEGAT) & (colt[i] = c) THEN M := i END END;
    k := -1; IF (M >= 0) & (acum >= 0) THEN FOR i := CERERI - 1 TO 0 BY -1 DO IF cf[i] = 0 THEN k := i END END END;
    IF k < 0 THEN r := 0
    ELSE
      cf[k] := 1; cc[k] := acum; ctag[k] := tag;
      l := LungM(adrNume); IF l > 80 THEN l := 80 END;
      i := 4; P(cm + i, 210); P(cm + i + 1, k); P(cm + i + 2, 0); P(cm + i + 3, l); P(cm + i + 4, 0); i := i + 5;
      Copy(cm + i, adrNume, l); i := i + l;
      PL(cm + i, off, 4); PL(cm + i + 4, 0, 4); i := i + 8;
      PL(cm + i, n, 4); i := i + 4;
      PL(cm, i, 4);
      AdaugaOut(M, cm, i); TrimiteTot(M); r := 1
    END
    RETURN r
  END Cere;

  PROCEDURE DeLaMasina(L, rx, mm: INTEGER);
    VAR k, p, marime, l, j, c, C, cnt, h: INTEGER;
  BEGIN k := colt[L];
    IF G(rx + 4) = 200 THEN   (* lista de fisiere: [nou] apoi (marime, nume)... *)
      p := 7; IF ODD(G(rx + p)) THEN Cub3.StergeColt(k) END; INC(p);
      WHILE p + 10 <= mm DO
        marime := GL(rx + p, 4); p := p + 8;
        l := GL(rx + p, 2); p := p + 2;
        IF p + l > mm THEN p := mm
        ELSE
          j := 0; WHILE (j < l) & (j < 47) DO nm[j] := CHR(G(rx + p + j)); INC(j) END; nm[j] := 0X;
          p := p + l;
          Cub3.AdaugaColt(k, SYSTEM.ADR(nm), marime)
        END
      END
    ELSIF G(rx + 4) = 211 THEN   (* bucata ceruta: o dam celui care a citit *)
      c := GL(rx + 5, 2);
      IF (c >= 0) & (c < CERERI) & (cf[c] # 0) THEN
        cf[c] := 0; C := cc[c];
        IF st[C] = LEGAT THEN
          cnt := GL(rx + 7, 4); IF (cnt < 0) OR (cnt > mm - 11) THEN cnt := mm - 11 END;
          h := cm + 128;
          PL(h, 11 + cnt, 4); P(h + 4, 117); PL(h + 5, ctag[c], 2); PL(h + 7, cnt, 4);
          AdaugaOut(C, h, 11); AdaugaOut(C, rx + 11, cnt);
          TrimiteTot(C)
        END
      END
    END
  END DeLaMasina;

  (* Tversion "Cub-colt K NUME": o masina vrea un colt *)
  PROCEDURE EMasina(L, rx, mm: INTEGER): BOOLEAN;
    VAR l, v, i, j, k, c, p, r: INTEGER; w, s: ARRAY 32 OF CHAR; da: BOOLEAN;
  BEGIN da := FALSE;
    IF (G(rx + 4) = 100) & (mm >= 13) THEN
      l := GL(rx + 11, 2); v := rx + 13; w := "Cub-colt ";
      i := 0; WHILE (w[i] # 0X) & (i < l) & (G(v + i) = ORD(w[i])) DO INC(i) END;
      IF w[i] = 0X THEN
        da := TRUE;
        IF (i < l) & (G(v + i) >= ORD("1")) & (G(v + i) <= ORD("7")) THEN k := G(v + i) - ORD("0") ELSE k := 0 END;
        i := i + 2; j := 0;
        WHILE (i < l) & (j < 31) DO s[j] := CHR(G(v + i)); INC(j); INC(i) END; s[j] := 0X;
        IF j = 0 THEN s := "masina" END;
        IF (k # 0) & (Cub3.Ocupat(k) # 0) THEN k := 0 END;   (* ocupat: primul colt liber *)
        c := 1; WHILE (k = 0) & (c <= 7) DO IF Cub3.Ocupat(c) = 0 THEN k := c END; INC(c) END;
        r := cm + 160; p := 4;
        P(r + p, 101); P(r + p + 1, G(rx + 5)); P(r + p + 2, G(rx + 6)); Copy(r + p + 3, rx + 7, 4); p := p + 7;
        IF k = 0 THEN w := "Cub-plin"
        ELSE
          colt[L] := k; Numeste(k, s);
          w := "Cub-colt 0"; w[9] := CHR(ORD("0") + k);
          Out.String("Retea14: masina "); Out.Char(22X); Out.String(s); Out.Char(22X); Out.String(" a intrat in coltul "); N(k);
          Out.String(" ("); N(k MOD 2 * 6); Out.Char(","); N(k DIV 2 MOD 2 * 6); Out.Char(","); N(k DIV 4 MOD 2 * 6); Out.Char(")"); Out.Ln
        END;
        l := Lung(w); PL(r + p, l, 2); p := p + 2;
        FOR j := 0 TO l - 1 DO P(r + p + j, ORD(w[j])) END; p := p + l;
        PL(r, p, 4);
        AdaugaOut(L, r, p)
      END
    END
    RETURN da
  END EMasina;

  (* ---------- browserul (HTTP pe portul 80) ---------- *)
  PROCEDURE Hp(a, n: INTEGER);   (* n octeti de la a, la sfarsitul raspunsului *)
    VAR nc, nb: INTEGER;
  BEGIN
    IF hn + n > hc THEN
      IF hc = 0 THEN nc := 16384 ELSE nc := hc * 2 END; WHILE nc < hn + n DO nc := nc * 2 END;
      nb := Aloca(nc);
      IF nb # 0 THEN IF hb # 0 THEN Copy(nb, hb, hn); Elib(hb) END; hb := nb; hc := nc END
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

  PROCEDURE Hj(a: INTEGER);   (* sir JSON din memorie *)
    VAR c: INTEGER;
  BEGIN Hc(22X); c := G(a);
    WHILE c # 0 DO
      IF (c = 22H) OR (c = 5CH) THEN Hc(5CX) END;
      IF c >= 32 THEN Hc(CHR(c)) END;
      INC(a); c := G(a)
    END;
    Hc(22X)
  END Hj;

  PROCEDURE Uita;   (* raspunsul in constructie nu mai e al nostru *)
  BEGIN hb := 0; hn := 0; hc := 0
  END Uita;

  PROCEDURE Raspuns(L, cod: INTEGER; t: ARRAY OF CHAR; corp, n: INTEGER);
  BEGIN
    Uita;
    IF cod = 200 THEN Hs("HTTP/1.0 200 OK") ELSE Hs("HTTP/1.0 404 Not Found") END;
    Hc(0DX); Hc(0AX); Hs("Content-Type: "); Hs(t); Hc(0DX); Hc(0AX);
    Hs("Content-Length: "); Hn(n); Hc(0DX); Hc(0AX);
    Hs("Connection: close"); Hc(0DX); Hc(0AX);
    Hs("Access-Control-Allow-Origin: *"); Hc(0DX); Hc(0AX);
    Hs("Cache-Control: no-store"); Hc(0DX); Hc(0AX); Hc(0DX); Hc(0AX);
    Hp(corp, n);
    mare[L] := hb; nmare[L] := hn; pmare[L] := 0;
    Uita
  END Raspuns;

  PROCEDURE RaspunsS(L, cod: INTEGER; s: ARRAY OF CHAR);   (* un text scurt *)
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) & (i < LEN(sb) - 2) DO sb[i] := s[i]; INC(i) END;
    sb[i] := 0AX; Raspuns(L, cod, "text/plain; charset=utf-8", SYSTEM.ADR(sb[0]), i + 1)
  END RaspunsS;

  PROCEDURE Cifra(c: INTEGER): INTEGER;   (* hexa *)
    VAR r: INTEGER;
  BEGIN r := -1;
    IF (c >= ORD("0")) & (c <= ORD("9")) THEN r := c - ORD("0")
    ELSIF (c >= ORD("a")) & (c <= ORD("f")) THEN r := c - ORD("a") + 10
    ELSIF (c >= ORD("A")) & (c <= ORD("F")) THEN r := c - ORD("A") + 10
    END
    RETURN r
  END Cifra;

  PROCEDURE Cop(s: ARRAY OF CHAR; VAR d: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) & (i < LEN(d) - 1) DO d[i] := s[i]; INC(i) END; d[i] := 0X
  END Cop;

  PROCEDURE Tip(s: ARRAY OF CHAR; VAR t: ARRAY OF CHAR);   (* felul continutului, dupa extensie *)
    VAR k, p, i: INTEGER; x: ARRAY 8 OF CHAR;
  BEGIN
    k := Lung(s); p := k; WHILE (p > 0) & (s[p - 1] # ".") DO DEC(p) END;
    i := 0; WHILE (p + i < k) & (i < 7) DO
      IF (s[p + i] >= "A") & (s[p + i] <= "Z") THEN x[i] := CHR(ORD(s[p + i]) + 32) ELSE x[i] := s[p + i] END; INC(i)
    END; x[i] := 0X;
    Cop("application/octet-stream", t);
    IF p = 0 THEN Cop("text/plain; charset=utf-8", t)
    ELSIF EgalS(x, "png") THEN Cop("image/png", t)
    ELSIF EgalS(x, "jpg") OR EgalS(x, "jpeg") THEN Cop("image/jpeg", t)
    ELSIF EgalS(x, "gif") THEN Cop("image/gif", t)
    ELSIF EgalS(x, "html") OR EgalS(x, "htm") THEN Cop("text/html; charset=utf-8", t)
    ELSIF EgalS(x, "txt") OR EgalS(x, "md") OR EgalS(x, "c") OR EgalS(x, "mod") OR EgalS(x, "log") OR EgalS(x, "conf")
      OR EgalS(x, "s") OR EgalS(x, "py") THEN Cop("text/plain; charset=utf-8", t)
    END
  END Tip;

  PROCEDURE ApiCub(L: INTEGER);   (* tot ce e in cub, in JSON: [x, y, z, fel, nume, marime, colt] *)
    VAR j, tot, corp, n: INTEGER; prim: BOOLEAN; a: INTEGER;
  BEGIN
    Uita;
    Hs("{"); Hc(22X); Hs("masina"); Hc(22X); Hs(":"); Hc(22X); Hs("Toor7"); Hc(22X); Hs(",");
    Hc(22X); Hs("cub"); Hc(22X); Hs(":"); Hc(22X); Hs("Oberon (Cub3.Mod)"); Hc(22X); Hs(",");
    Hc(22X); Hs("retea"); Hc(22X); Hs(":"); Hc(22X); Hs("Oberon (Retea14.Mod)"); Hc(22X); Hs(",");
    Hc(22X); Hs("obiecte"); Hc(22X); Hs(":[");
    prim := TRUE; tot := Cub3.Lucruri(); a := SYSTEM.ADR(dd[0]);
    FOR j := 0 TO tot - 1 DO
      IF Cub3.Lucrul(j, SYSTEM.ADR(nm), a) THEN
        IF ~prim THEN Hs(",") END; prim := FALSE;
        Hs("["); Hn(dd[0]); Hs(","); Hn(dd[1]); Hs(","); Hn(dd[2]); Hs(","); Hn(dd[3]); Hs(",");
        Hj(SYSTEM.ADR(nm)); Hs(","); Hn(dd[4]); Hs(","); Hn(dd[5]); Hs("]")
      END
    END;
    FOR j := 2 TO ZANE - 1 DO
      IF Cub3.ZanaLoc(j, SYSTEM.ADR(nm), a) THEN
        IF ~prim THEN Hs(",") END; prim := FALSE;
        Hs("["); Hn(dd[0]); Hs(","); Hn(dd[1]); Hs(","); Hn(dd[2]); Hs(",2,"); Hj(SYSTEM.ADR(nm)); Hs(",0,0]")
      END
    END;
    FOR j := CL0 TO LEG - 1 DO   (* legaturile zanelor: fel 3, marimea = ce asteapta in celula, coltul = starea *)
      IF st[j] = CLIENT THEN
        IF ~prim THEN Hs(",") END; prim := FALSE;
        NumeLeg(j);
        Hs("["); Hn(cel[j] MOD 7); Hs(","); Hn(cel[j] DIV 7); Hs(","); Hn(ZL); Hs(",3,"); Hj(SYSTEM.ADR(nm)); Hs(","); Hn(nin[j]); Hs(","); Hn(StareL(j)); Hs("]")
      END
    END;
    Hs("]}"); Hc(0AX);
    corp := hb; n := hn; Uita;
    Raspuns(L, 200, "application/json", corp, n);
    Elib(corp)
  END ApiCub;

  PROCEDURE FisierDePeStick(L: INTEGER);   (* nm = numele fisierului *)
    VAR f, c, corp, n: INTEGER; t: ARRAY 40 OF CHAR;
  BEGIN
    Uita;
    f := Fisier.Deschide(nm);
    IF f >= 0 THEN
      c := Fisier.Citeste(f);
      WHILE c >= 0 DO Hc(CHR(c)); c := Fisier.Citeste(f) END;
      Fisier.Gata(f)
    END;
    corp := hb; n := hn; Uita;
    Tip(nm, t);
    Raspuns(L, 200, t, corp, n);
    Elib(corp)
  END FisierDePeStick;

  (* ---------- actualizarile ---------- *)
  PROCEDURE Inceput(s, p: ARRAY OF CHAR): BOOLEAN;
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(p)) & (p[i] # 0X) & (s[i] = p[i]) DO INC(i) END
    RETURN (i = LEN(p)) OR (p[i] = 0X)
  END Inceput;

  PROCEDURE Mica(c: INTEGER): INTEGER;
  BEGIN IF (c >= ORD("A")) & (c <= ORD("Z")) THEN c := c + 32 END; RETURN c
  END Mica;

  PROCEDURE i2s(VAR d: ARRAY OF CHAR; s: ARRAY OF CHAR);   (* adauga s la d *)
    VAR i, k: INTEGER;
  BEGIN k := 0; WHILE d[k] # 0X DO INC(k) END;
    i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) & (k < LEN(d) - 1) DO d[k] := s[i]; INC(k); INC(i) END; d[k] := 0X
  END i2s;

  PROCEDURE Num(v: INTEGER; VAR d: ARRAY OF CHAR);
    VAR t: ARRAY 12 OF CHAR; k, j: INTEGER;
  BEGIN k := 0; REPEAT t[k] := CHR(ORD("0") + v MOD 10); v := v DIV 10; INC(k) UNTIL v = 0;
    j := 0; WHILE k > 0 DO DEC(k); d[j] := t[k]; INC(j) END; d[j] := 0X
  END Num;

  PROCEDURE PaginaActualizari(L: INTEGER);
    VAR corp, n: INTEGER;
  BEGIN
    Uita;
    Hs("<!doctype html><meta charset=utf-8><meta name=viewport content='width=device-width,initial-scale=1'>");
    Hs("<title>Toor7 - actualizari</title><style>body{font-family:sans-serif;background:#120c24;color:#e0dcf0;margin:16px}");
    Hs("button,input{font-size:18px;margin:8px 4px 8px 0}pre{background:#000;color:#9ad;padding:8px;white-space:pre-wrap;font-size:13px}");
    Hs("h2{color:#f0c040}</style><h2>Toor7 - actualizari</h2>");
    Hs("<p>Alege una sau mai multe zane (programe .ELF) sau un nucleu (Toor7-NN.elf) si apasa Trimite. ");
    Hs("Nucleul isi da seama singur ce e; cea veche ramane pe stick (PIXIPOGO/VECHI, Toor7-vechi.elf).</p>");
    Hs("Parola (de pe ecranul nucleului, F1): <input id=p size=10 inputmode=numeric><br>");
    Hs("<input type=file id=f multiple><br><button onclick='t()'>Trimite</button><button onclick='r()'>Reporneste</button>");
    Hs("<p id=s></p><pre id=j></pre><script>");
    Hs("function s(x){document.getElementById('s').textContent=x}");
    Hs("function P(){var v=document.getElementById('p').value;try{localStorage.setItem('toor7p',v)}catch(e){}return {'X-Parola':v}}");
    Hs("try{document.getElementById('p').value=localStorage.getItem('toor7p')||''}catch(e){}");
    Hs("function l(){fetch('/actualizare/stare').then(function(x){return x.text()}).then(function(x){document.getElementById('j').textContent=x})}");
    Hs("function t(){var F=document.getElementById('f').files,i=0;function u(){if(i>=F.length){l();return}var f=F[i++];");
    Hs("s('trimit '+f.name+' ('+f.size+' octeti)...');fetch('/actualizare/'+encodeURIComponent(f.name),{method:'PUT',body:f,headers:P()})");
    Hs(".then(function(x){return x.text()}).then(function(x){s(x);l();u()}).catch(function(e){s('nu a mers: '+e)})}u()}");
    Hs("function r(){if(confirm('Repornesc nucleul?'))fetch('/actualizare/reporneste',{headers:P()}).then(function(x){return x.text()}).then(s)}");
    Hs("setInterval(l,2000);l()</script>");
    corp := hb; n := hn; Uita;
    Raspuns(L, 200, "text/html; charset=utf-8", corp, n);
    Elib(corp)
  END PaginaActualizari;

  PROCEDURE StareActualizari(L: INTEGER);
    VAR corp, n, k, a: INTEGER;
  BEGIN
    Uita;
    k := Actualizare4.njur - 16; IF k < 0 THEN k := 0 END;
    IF Actualizare4.njur = 0 THEN Hs("(nicio actualizare de la pornire)"); Hc(0AX) END;
    WHILE k < Actualizare4.njur DO a := Actualizare4.Rand(k); IF a # 0 THEN Hp(a, LungM(a)); Hc(0AX) END; INC(k) END;
    IF Actualizare4.Ocupat() THEN Hs("... lucrez"); Hc(0AX) END;
    corp := hb; n := hn; Uita;
    Raspuns(L, 200, "text/plain; charset=utf-8", corp, n);
    Elib(corp)
  END StareActualizari;

  PROCEDURE CorpGata(L: INTEGER);   (* tot fisierul a venit *)
    VAR n: INTEGER; t: ARRAY 120 OF CHAR;
  BEGIN
    n := cN[L];
    IF Actualizare4.PrimitRetea(SYSTEM.ADR(cNume[L]), cA[L], n) THEN
      t := "primit "; Cop(cNume[L], sb); i2s(t, sb); Cop(" (", sb); i2s(t, sb); Num(n, sb); i2s(t, sb);
      Cop(" octeti); se instaleaza - jurnalul e mai jos / pe F1", sb); i2s(t, sb);
      RaspunsS(L, 200, t)
    ELSE Elib(cA[L]); RaspunsS(L, 404, "coada actualizarilor e plina; mai incearca o data")
    END;
    cA[L] := 0
  END CorpGata;

  PROCEDURE Lung2(r, n: INTEGER; s: ARRAY OF CHAR): INTEGER;   (* valoarea antetului s (fara majuscule), -1 daca lipseste *)
    VAR i, j, v: INTEGER; ok: BOOLEAN;
  BEGIN v := -1; i := 0;
    WHILE (v < 0) & (i < n) DO
      IF (i = 0) OR (G(r + i - 1) = 10) THEN
        j := 0; ok := TRUE;
        WHILE ok & (j < LEN(s)) & (s[j] # 0X) DO
          IF (i + j >= n) OR (Mica(G(r + i + j)) # ORD(s[j])) THEN ok := FALSE END; INC(j)
        END;
        IF ok THEN
          i := i + j; WHILE (i < n) & (G(r + i) = ORD(" ")) DO INC(i) END;
          v := 0; WHILE (i < n) & (G(r + i) >= ORD("0")) & (G(r + i) <= ORD("9")) & (v < 100000000) DO v := v * 10 + G(r + i) - ORD("0"); INC(i) END
        END
      END;
      INC(i)
    END
    RETURN v
  END Lung2;

  PROCEDURE Antet(r, n: INTEGER; s: ARRAY OF CHAR; VAR v: ARRAY OF CHAR);   (* valoarea antetului s (fara majuscule), "" daca lipseste *)
    VAR i, j, k: INTEGER; ok: BOOLEAN;
  BEGIN v[0] := 0X; i := 0;
    WHILE (v[0] = 0X) & (i < n) DO
      IF (i = 0) OR (G(r + i - 1) = 10) THEN
        j := 0; ok := TRUE;
        WHILE ok & (j < LEN(s)) & (s[j] # 0X) DO
          IF (i + j >= n) OR (Mica(G(r + i + j)) # ORD(s[j])) THEN ok := FALSE END; INC(j)
        END;
        IF ok THEN
          i := i + j; WHILE (i < n) & (G(r + i) = ORD(" ")) DO INC(i) END;
          k := 0; WHILE (i < n) & (G(r + i) > 32) & (k < LEN(v) - 1) DO v[k] := CHR(G(r + i)); INC(k); INC(i) END; v[k] := 0X;
          IF k = 0 THEN v[0] := " "; v[1] := 0X END   (* antet gol: nu-l mai cautam *)
        END
      END;
      INC(i)
    END
  END Antet;

  PROCEDURE ParolaBuna(L: INTEGER): BOOLEAN;
    VAR v: ARRAY 32 OF CHAR;
  BEGIN Antet(LIN(L), nin[L], "x-parola:", v)
    RETURN Actualizare4.Verifica(SYSTEM.ADR(v[0]))
  END ParolaBuna;

  PROCEDURE Put(L: INTEGER; cale: ARRAY OF CHAR);   (* PUT /actualizare/NUME: incepe corpul *)
    VAR r, i, he, n, k: INTEGER;
  BEGIN
    r := LIN(L); he := -1;
    FOR i := 3 TO nin[L] - 1 DO
      IF (he < 0) & (G(r + i - 3) = 13) & (G(r + i - 2) = 10) & (G(r + i - 1) = 13) & (G(r + i) = 10) THEN he := i + 1 END
    END;
    n := Lung2(r, he, "content-length:");
    k := 0; WHILE (k < 63) & (cale[13 + k] # 0X) DO cNume[L][k] := cale[13 + k]; INC(k) END; cNume[L][k] := 0X;
    IF (k = 0) OR (n <= 0) OR (n > 64000000) THEN RaspunsS(L, 404, "trimite: PUT /actualizare/NUME cu Content-Length (max 64 MB)")
    ELSIF ~ParolaBuna(L) THEN RaspunsS(L, 404, "parola gresita - o vezi pe ecranul nucleului (F1) si in PIXIPOGO/PAROLA.TXT")
    ELSE
      cA[L] := Aloca(n);
      IF cA[L] = 0 THEN RaspunsS(L, 404, "nu am memorie pentru fisierul asta")
      ELSE
        cN[L] := n; k := nin[L] - he; IF k > n THEN k := n END;
        Copy(cA[L], r + he, k); cAm[L] := k;
        IF cAm[L] = n THEN CorpGata(L) END
      END
    END
  END Put;

  PROCEDURE Http(L: INTEGER);
    VAR r, i, k, ce: INTEGER; cale: ARRAY 160 OF CHAR; put: BOOLEAN;
  BEGIN
    r := LIN(L);
    put := (G(r) = ORD("P")) & (G(r + 1) = ORD("U")) & (G(r + 2) = ORD("T")) & (G(r + 3) = ORD(" "));
    IF ~put & ~((G(r) = ORD("G")) & (G(r + 1) = ORD("E")) & (G(r + 2) = ORD("T")) & (G(r + 3) = ORD(" "))) THEN RaspunsS(L, 404, "doar GET si PUT")
    ELSE
      k := 0; i := 4;
      WHILE (i < nin[L]) & (G(r + i) # ORD(" ")) & (k < 159) DO   (* calea, cu %XX decodat *)
        IF (G(r + i) = ORD("%")) & (i + 2 < nin[L]) & (Cifra(G(r + i + 1)) >= 0) & (Cifra(G(r + i + 2)) >= 0) THEN
          cale[k] := CHR(Cifra(G(r + i + 1)) * 16 + Cifra(G(r + i + 2))); i := i + 2
        ELSE cale[k] := CHR(G(r + i))
        END;
        INC(k); INC(i)
      END;
      cale[k] := 0X;
      IF put THEN
        IF (k > 13) & Inceput(cale, "/actualizare/") THEN Put(L, cale) ELSE RaspunsS(L, 404, "PUT doar pe /actualizare/NUME") END
      ELSIF EgalS(cale, "/actualizare") OR EgalS(cale, "/actualizare/") THEN PaginaActualizari(L)
      ELSIF EgalS(cale, "/actualizare/stare") THEN StareActualizari(L)
      ELSIF EgalS(cale, "/actualizare/reporneste") THEN
        IF ParolaBuna(L) THEN Actualizare4.CereRepornire; RaspunsS(L, 200, "repornesc nucleul acum")
        ELSE RaspunsS(L, 404, "parola gresita - o vezi pe ecranul nucleului (F1)")
        END
      ELSIF EgalS(cale, "/") OR EgalS(cale, "/index.html") THEN
        Raspuns(L, 200, "text/html; charset=utf-8", Nucleu31.Pagina(), Nucleu31.PaginaLung())
      ELSIF EgalS(cale, "/api/cub") THEN ApiCub(L)
      ELSIF (k > 9) & (cale[0] = "/") & (cale[1] = "f") & (cale[2] = "/") & (cale[3] >= "0") & (cale[3] <= "6")
        & (cale[4] = ",") & (cale[6] = ",") & (cale[8] = "/") THEN
        i := 0; WHILE (i < 63) & (cale[9 + i] # 0X) DO nm[i] := cale[9 + i]; INC(i) END; nm[i] := 0X;
        ce := Cub3.Ce(ORD(cale[3]) - ORD("0"), ORD(cale[5]) - ORD("0"), ORD(cale[7]) - ORD("0"), SYSTEM.ADR(nm), SYSTEM.ADR(text));
        IF ce = 0 THEN RaspunsS(L, 404, "nu e nimic cu numele asta in celula")
        ELSIF ce = 3 THEN RaspunsS(L, 404, "fisierul e pe alta masina (din coltul ei); il citesti prin Cub (colt.py / mount)")
        ELSIF ce = 2 THEN Raspuns(L, 200, "text/plain; charset=utf-8", SYSTEM.ADR(text) + 4, R(SYSTEM.ADR(text)))
        ELSE FisierDePeStick(L)
        END
      ELSE RaspunsS(L, 404, "nu exista")
      END
    END
  END Http;

  (* ---------- un segment TCP ---------- *)
  PROCEDURE Scoate(L, mm: INTEGER);   (* scoate primii mm octeti din intrarea legaturii *)
  BEGIN Copy(LIN(L), LIN(L) + mm, nin[L] - mm); nin[L] := nin[L] - mm
  END Scoate;

  PROCEDURE Liber(L: INTEGER);
  BEGIN Elib(mare[L]); mare[L] := 0; st[L] := LIBER; Elib(cA[L]); cA[L] := 0
  END Liber;

  PROCEDURE Tcp(ip, mac, t, n: INTEGER);
    VAR sp, dp, seq, ack, hl, fl, date, nd, L, i, conf, k, mm, r: INTEGER; gata: BOOLEAN;
  BEGIN
    sp := G16(t); dp := G16(t + 2); seq := G32(t + 4); ack := G32(t + 8);
    hl := G(t + 12) DIV 16 * 4; fl := G(t + 13);
    L := ClientDe(ip, sp, dp);
    IF L >= 0 THEN IF (hl >= 20) & (hl <= n) THEN CTcp(L, seq, ack, fl, t + hl, n - hl) END
    ELSIF ((dp = PORT) OR (dp = 80)) & (hl >= 20) & (hl <= n) THEN
      date := t + hl; nd := n - hl;
      L := -1;
      FOR i := 0 TO LEG - 1 DO
        IF (st[i] # LIBER) & Egal(LIP(i), ip, 4) & (port[i] = sp) & (lport[i] = dp) THEN L := i END
      END;
      IF Bit(fl, 2) THEN   (* RST *)
        IF L >= 0 THEN Nucleu31.Lacat; Cub3.Uita(1 + L); Pleaca(L); Nucleu31.Deschide; Liber(L) END
      ELSIF L < 0 THEN
        IF Bit(fl, 1) THEN   (* SYN pentru o legatura noua *)
          FOR i := CL0 - 1 TO 0 BY -1 DO IF st[i] = LIBER THEN L := i END END;
          IF (L < 0) & (dp = 80) THEN   (* plin: lasam cel mai vechi browser *)
            FOR i := 0 TO LEG - 1 DO IF (lport[i] = 80) & ((L < 0) OR (tt[i] - tt[L] < 0)) THEN L := i END END
          END;
          IF L >= 0 THEN
            Elib(mare[L]); mare[L] := 0; nmare[L] := 0; pmare[L] := 0; fin[L] := 0; nin[L] := 0; nout[L] := 0; colt[L] := 0;
            Elib(cA[L]); cA[L] := 0;
            Copy(LIP(L), ip, 4); Copy(LMAC(L), mac, 6); port[L] := sp; lport[L] := dp;
            rcv[L] := seq + 1; una[L] := Ms() * 7919 + 1; nxt[L] := una[L];
            st[L] := SYN; tt[L] := Ms();
            Segment(L, 12H, una[L], 0, 0);   (* SYN+ACK *)
            INC(una[L]); nxt[L] := una[L]
          END
        END
      ELSE
        IF Bit(fl, 4) THEN   (* ACK: ce a ajuns dincolo *)
          IF st[L] = SYN THEN st[L] := LEGAT END;
          conf := ack - una[L];
          IF (conf > 0) & (conf <= nout[L]) THEN
            Copy(LOUT(L), LOUT(L) + conf, nout[L] - conf); nout[L] := nout[L] - conf; una[L] := ack
          END;
          IF lport[L] = 80 THEN
            IF (fin[L] # 0) & (ack = nxt[L]) & (nout[L] = 0) THEN st[L] := LIBER; L := -1   (* FIN-ul nostru a ajuns *)
            ELSE Pompa(L)
            END
          END
        END;
        IF L < 0 THEN (* gata *)
        ELSIF (lport[L] = 80) & (cA[L] # 0) THEN   (* corpul unui PUT, direct in blocul lui *)
          IF (nd > 0) & (seq = rcv[L]) THEN
            k := nd; IF k > cN[L] - cAm[L] THEN k := cN[L] - cAm[L] END;
            Copy(cA[L] + cAm[L], date, k); cAm[L] := cAm[L] + k; rcv[L] := rcv[L] + nd; tt[L] := Ms();
            IF cAm[L] >= cN[L] THEN Nucleu31.Lacat; CorpGata(L); Nucleu31.Deschide; nin[L] := 0; Pompa(L)
            ELSE Segment(L, 10H, nxt[L], 0, 0)
            END
          ELSIF nd > 0 THEN Segment(L, 10H, nxt[L], 0, 0)
          END;
          IF Bit(fl, 0) THEN rcv[L] := seq + nd + 1; Segment(L, 10H, nxt[L], 0, 0) END
        ELSIF lport[L] = 80 THEN   (* browserul *)
          IF (nd > 0) & (seq = rcv[L]) THEN
            k := nd; IF nin[L] + k > BUF THEN k := BUF - nin[L] END;
            Copy(LIN(L) + nin[L], date, k); nin[L] := nin[L] + k; rcv[L] := rcv[L] + nd;
            gata := FALSE; r := LIN(L);
            FOR i := 3 TO nin[L] - 1 DO
              IF (G(r + i - 3) = 13) & (G(r + i - 2) = 10) & (G(r + i - 1) = 13) & (G(r + i) = 10) THEN gata := TRUE END
            END;
            IF gata & (mare[L] = 0) & (fin[L] = 0) THEN
              Nucleu31.Lacat; Http(L); Nucleu31.Deschide; nin[L] := 0;
              IF cA[L] # 0 THEN Segment(L, 10H, nxt[L], 0, 0) ELSE Pompa(L) END
            ELSE Segment(L, 10H, nxt[L], 0, 0)
            END
          ELSIF nd > 0 THEN Segment(L, 10H, nxt[L], 0, 0)
          END;
          IF Bit(fl, 0) THEN
            rcv[L] := seq + nd + 1; Segment(L, 10H, nxt[L], 0, 0);
            IF fin[L] # 0 THEN st[L] := LIBER END
          END
        ELSE   (* Styx, pe 564 *)
          IF nd > 0 THEN
            IF (seq = rcv[L]) & (nin[L] + nd <= BUF) THEN
              Copy(LIN(L) + nin[L], date, nd); nin[L] := nin[L] + nd; rcv[L] := rcv[L] + nd;
              gata := FALSE;
              WHILE ~gata & (nin[L] >= 4) DO
                mm := GL(LIN(L), 4);
                IF (mm < 7) OR (mm > MSIZE) THEN nin[L] := 0
                ELSIF nin[L] < mm THEN gata := TRUE   (* mesaj neterminat: asteptam restul *)
                ELSE
                  Nucleu31.Lacat;
                  IF colt[L] # 0 THEN DeLaMasina(L, LIN(L), mm)   (* o masina din colt *)
                  ELSIF ~EMasina(L, LIN(L), mm) THEN
                    acum := L;   (* fiecare legatura cu fid-urile ei: canalul 1 + L *)
                    r := Cub3.Mesaj(1 + L, LIN(L), r30);
                    IF r > 0 THEN AdaugaOut(L, r30, r) END;
                    acum := -1
                  END;
                  Nucleu31.Deschide;
                  Scoate(L, mm)
                END
              END
            END;
            IF nout[L] > 0 THEN TrimiteTot(L) ELSE Segment(L, 10H, nxt[L], 0, 0) END   (* sau doar ACK *)
          END;
          IF Bit(fl, 0) THEN   (* FIN: ne luam ramas bun *)
            rcv[L] := seq + nd + 1;
            Segment(L, 11H, nxt[L], 0, 0);
            Nucleu31.Lacat; Cub3.Uita(1 + L); Pleaca(L); Nucleu31.Deschide;
            st[L] := LIBER
          END
        END
      END
    END
  END Tcp;

  (* ---------- un pachet ---------- *)
  PROCEDURE Pachet(n: INTEGER);
    VAR et, h, hl, tot, pr, p, np: INTEGER;
  BEGIN
    IF n >= 14 THEN
      et := G16(pk + 12);
      IF (et = 806H) & (n >= 42) THEN Arp
      ELSIF (et = 800H) & (n >= 34) THEN
        h := pk + 14; hl := G(h) MOD 16 * 4; tot := G16(h + 2); pr := G(h + 9);
        IF tot > n - 14 THEN tot := n - 14 END;
        p := h + hl; np := tot - hl;
        IF np < 0 THEN (* stricat *)
        ELSIF (pr = 17) & (np >= 8) & (G16(p + 2) = 68) THEN DhcpPrimit(p + 8, np - 8)
        ELSIF areIp & Egal(h + 16, IP(), 4) THEN
          ArpTine(h + 12, pk + 6);
          IF (pr = 1) & (np >= 8) & (G(p) = 8) THEN   (* ping: raspundem *)
            Copy(ie + 34, p, np); P(ie + 34, 0); P16(ie + 36, 0);
            P16(ie + 36, 65535 - Suma(ie + 34, np, 0));
            IpTrimite(pk + 6, h + 12, 1, np)
          ELSIF (pr = 6) & (np >= 20) THEN Tcp(h + 12, pk + 6, p, np)
          ELSIF (pr = 17) & (np >= 8) & (G16(p) = 53) THEN DnsPrimit(p, np)
          END
        END
      END
    END
  END Pachet;

  (* ---------- sarcina retelei (o cheama nucleul, nu se mai intoarce cat merge placa) ---------- *)
  PROCEDURE Ruleaza*;
    VAR n, k, i: INTEGER;
  BEGIN
    acum := -1; Pregateste;
    IF ~Placa() THEN   (* fara placa: celulele cerute deja esueaza, cele noi nu se mai dau *)
      Nucleu31.Lacat; stiuPlaca := TRUE;
      FOR i := CL0 TO LEG - 1 DO IF st[i] = CLIENT THEN Esec(i, "nicio placa de retea") END END;
      Nucleu31.Deschide
    ELSE
      placaOk := TRUE; stiuPlaca := TRUE;
      ipid := 1; xid := 7C0B0000H; faza := 1; DhcpTrimite(1); dt := Ms();
      WHILE TRUE DO
        k := 0; n := Primeste();
        WHILE n > 0 DO Nucleu31.Lacat; Pachet(n); Nucleu31.Deschide; INC(k); IF k < 64 THEN n := Primeste() ELSE n := 0 END END;
        Nucleu31.Lacat;
        IF (faza < 3) & (Ms() - dt > 3000) THEN   (* fara raspuns: incercam iar *)
          faza := 1; INC(xid); DhcpTrimite(1); dt := Ms()
        END;
        FOR i := 0 TO CL0 - 1 DO   (* retrimitem ce n-a fost confirmat *)
          IF (st[i] = LEGAT) & (nout[i] > 0) & (Ms() - tt[i] > 400) THEN TrimiteTot(i) END
        END;
        FOR i := 0 TO CL0 - 1 DO   (* un browser tacut de 20 s: il lasam *)
          IF (st[i] # LIBER) & (lport[i] = 80) & (Ms() - tt[i] > 20000) THEN Liber(i) END
        END;
        FOR i := CL0 TO LEG - 1 DO IF st[i] = CLIENT THEN CPas(i) END END;   (* legaturile zanelor *)
        Nucleu31.Deschide;
        IF k = 0 THEN Nucleu31.Dormi(1) END
      END
    END
  END Ruleaza;

END Retea14.
