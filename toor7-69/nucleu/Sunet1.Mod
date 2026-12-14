MODULE Sunet1;  (* SUNET 1 (14 dec 2026): sunetul lui Toor7, in Oberon - driver HD Audio (Intel HDA, ca pe laptopul
     ASUS si in QEMU: -device intel-hda -device hda-output) si un sintetizator de 16 voci.
     Zanele canta cum cantau pe telefon: Ecran.Nota(hz, ms, volum) pune nota in coada din .in (in[64] scrie,
     in[65] citeste, 32 de note [hz, ms, vol] de la in[66]); sarcina "sunet" a nucleului le ia de la toate zanele vii.
     Nucleul canta si el: Sunet1.Nota(hz, ms, vol) (de ex. la pornire).
     Iesirea: 48 kHz, 16 biti, stereo; tamponul e un inel de 8 bucati de 768 de cadre (16 ms fiecare).
     Pion & Claude, 14.12.2026 *)

  IMPORT SYSTEM, Out, Plan3, Nucleu30, Nucleu31, Nucleu41;

  CONST
    NV = 16;               (* voci *)
    JUM = 768;             (* cadre intr-o bucata *)
    NS = 8;                (* bucati in inel: 8 x 16 ms = 128 ms *)
    RATA = 48000;
    TAB = 1024;            (* sinusul *)

  VAR
    bar, sd, cod, afg, dac, pin: INTEGER;   (* registrele, descriptorul de iesire, codecul, nodurile *)
    corb, rirb, bdl, buf, rp: INTEGER;
    mergeS: BOOLEAN;
    sinus: ARRAY TAB OF INTEGER;            (* -32767 .. 32767 *)
    vf, vfaza, vpas, vramas, vtot, vvol, vint: ARRAY NV OF INTEGER;   (* vint: cadre pana incepe *)   (* faza in 1/65536 de tabel *)
    jumUmpluta: INTEGER;                    (* ultima jumatate scrisa *)
    vizitat: ARRAY 256 OF BOOLEAN;
    note: INTEGER;                          (* cate note s-au cantat *)

  (* ---------- registre ---------- *)
  PROCEDURE R32(o: INTEGER): INTEGER; BEGIN RETURN SYSTEM.GET32(bar + o) END R32;
  PROCEDURE W32(o, v: INTEGER); BEGIN SYSTEM.PUT32(bar + o, v) END W32;
  PROCEDURE R16(o: INTEGER): INTEGER; BEGIN RETURN SYSTEM.GET16(bar + o) END R16;
  PROCEDURE W16(o, v: INTEGER); BEGIN SYSTEM.PUT16(bar + o, v) END W16;
  PROCEDURE R8(o: INTEGER): INTEGER; BEGIN RETURN SYSTEM.GET8(bar + o) END R8;
  PROCEDURE W8(o, v: INTEGER); BEGIN SYSTEM.PUT8(bar + o, v) END W8;

  PROCEDURE Merge*(): BOOLEAN; BEGIN RETURN mergeS END Merge;
  PROCEDURE Note*(): INTEGER; BEGIN RETURN note END Note;

  PROCEDURE Pci(b, s, f, reg: INTEGER): INTEGER;
  BEGIN SYSTEM.OUT32(0CF8H, LSL(1, 31) + b * 65536 + s * 2048 + f * 256 + reg)
    RETURN SYSTEM.IN32(0CFCH)
  END Pci;

  PROCEDURE PciScrie(b, s, f, reg, v: INTEGER);
  BEGIN SYSTEM.OUT32(0CF8H, LSL(1, 31) + b * 65536 + s * 2048 + f * 256 + reg); SYSTEM.OUT32(0CFCH, v)
  END PciScrie;

  PROCEDURE Asteapta(ms: INTEGER);
    VAR t: INTEGER;
  BEGIN t := Nucleu31.Ms(); WHILE Nucleu31.Ms() - t < ms DO Nucleu31.Dormi(1) END
  END Asteapta;

  PROCEDURE Aliniat(n: INTEGER): INTEGER;   (* memorie zero, aliniata la 128 de octeti *)
    VAR a, i: INTEGER;
  BEGIN
    Nucleu31.Lacat; a := Nucleu30.Aloca(n + 128); Nucleu31.Deschide;
    IF a # 0 THEN a := (a + 127) DIV 128 * 128; FOR i := 0 TO n - 1 BY 4 DO SYSTEM.PUT32(a + i, 0) END END
    RETURN a
  END Aliniat;

  (* ---------- comenzi catre codec: CORB / RIRB ---------- *)
  PROCEDURE Cmd(nid, verb: INTEGER): INTEGER;   (* verb de 20 de biti; raspunsul sau -1 *)
    VAR wp, t, w, r: INTEGER;
  BEGIN
    wp := (R16(48H) + 1) MOD 256;
    SYSTEM.PUT32(corb + wp * 4, cod * 10000000H + nid * 100000H + verb);
    W16(48H, wp);
    t := Nucleu31.Ms(); r := -1;
    REPEAT w := R16(58H) MOD 256 UNTIL (w # rp) OR (Nucleu31.Ms() - t > 50);
    IF w # rp THEN rp := (rp + 1) MOD 256; r := SYSTEM.GET32(rirb + rp * 8) END;
    W8(5DH, 5)   (* RIRBSTS: sterg "raspuns venit" (altfel unele placi, si QEMU, se opresc) *)
    RETURN r
  END Cmd;

  PROCEDURE Fa(nid, verb: INTEGER);   (* o comanda al carei raspuns nu ne trebuie *)
    VAR x: INTEGER;
  BEGIN x := Cmd(nid, verb)
  END Fa;

  PROCEDURE Param(nid, p: INTEGER): INTEGER; BEGIN RETURN Cmd(nid, 0F0000H + p) END Param;
  PROCEDURE Tip(nid: INTEGER): INTEGER; BEGIN RETURN Param(nid, 9) DIV 100000H MOD 16 END Tip;

  PROCEDURE Legatura(nid, k: INTEGER): INTEGER;   (* al k-lea nod din lista de legaturi *)
    VAR l, v: INTEGER;
  BEGIN
    l := Param(nid, 0EH);
    IF ODD(l DIV 128) THEN v := Cmd(nid, 0F0200H + k DIV 2 * 2) DIV LSL(1, 16 * (k MOD 2)) MOD 65536 MOD 32768
    ELSE v := Cmd(nid, 0F0200H + k DIV 4 * 4) DIV LSL(1, 8 * (k MOD 4)) MOD 256 MOD 128
    END
    RETURN v
  END Legatura;

  PROCEDURE Deschide(nid: INTEGER);   (* amplificatoarele care exista: fara mut, castigul de 0 dB *)
    VAR c, g, w: INTEGER;
  BEGIN
    Fa(nid, 70500H);   (* D0 *)
    w := Param(nid, 9);
    IF ODD(w DIV 4) THEN   (* are amplificator de iesire *)
      IF ODD(w DIV 8) THEN c := Param(nid, 12H) ELSE c := Param(afg, 12H) END;
      g := c MOD 128; IF g = 0 THEN g := c DIV 256 MOD 128 END;
      Fa(nid, 3B000H + g)   (* iesire, stanga + dreapta *)
    END;
    IF ODD(w DIV 2) THEN   (* are amplificator de intrare *)
      IF ODD(w DIV 8) THEN c := Param(nid, 0DH) ELSE c := Param(afg, 0DH) END;
      g := c MOD 128;
      Fa(nid, 37000H + g)    (* intrarea 0, stanga + dreapta *)
    END
  END Deschide;

  PROCEDURE Drum(nid, adanc: INTEGER): BOOLEAN;   (* de la nid in jos pana la un convertor de iesire (DAC) *)
    VAR n, k, c, t: INTEGER; ok: BOOLEAN;
  BEGIN ok := FALSE;
    IF (nid > 0) & (nid < 256) & ~vizitat[nid] & (adanc < 6) THEN
      vizitat[nid] := TRUE; t := Tip(nid);
      IF t = 0 THEN dac := nid; Deschide(nid); ok := TRUE
      ELSIF (t = 2) OR (t = 3) OR (t = 4) THEN
        n := Param(nid, 0EH) MOD 128; k := 0;
        WHILE ~ok & (k < n) DO
          c := Legatura(nid, k);
          IF Drum(c, adanc + 1) THEN ok := TRUE; Fa(nid, 70100H + k); Deschide(nid) END;
          INC(k)
        END
      END
    END
    RETURN ok
  END Drum;

  PROCEDURE Hexa(x: INTEGER);
    VAR i, d: INTEGER;
  BEGIN FOR i := 7 TO 0 BY -1 DO d := x DIV LSL(1, i * 4) MOD 16; IF d < 10 THEN Out.Char(CHR(48 + d)) ELSE Out.Char(CHR(55 + d)) END END
  END Hexa;

  PROCEDURE Codec(): BOOLEAN;   (* gaseste AFG, un pin de iesire si drumul lui pana la un DAC *)
    VAR s, n, i, nid, fel, cfg, dev, sp: INTEGER; ok: BOOLEAN;
  BEGIN
    afg := 0; s := Param(0, 4);
    n := s MOD 256; s := s DIV 65536 MOD 256;
    FOR i := s TO s + n - 1 DO IF Param(i, 5) MOD 256 = 1 THEN afg := i END END;
    ok := FALSE;
    IF afg # 0 THEN
      Fa(afg, 70500H); Asteapta(10);
      s := Param(afg, 4); n := s MOD 256; s := s DIV 65536 MOD 256;
      (* intai difuzorul, apoi castile, apoi linia *)
      FOR fel := 0 TO 2 DO
        IF fel = 0 THEN sp := 1 ELSIF fel = 1 THEN sp := 2 ELSE sp := 0 END;
        FOR nid := s TO s + n - 1 DO
          IF ~ok & (Tip(nid) = 4) & ODD(Param(nid, 0CH) DIV 16) THEN
            cfg := Cmd(nid, 0F1C00H); dev := cfg DIV 100000H MOD 16;
            IF (cfg DIV 40000000H MOD 4 # 1) & (dev = sp) THEN
              FOR i := 0 TO 255 DO vizitat[i] := FALSE END;
              IF Drum(nid, 0) THEN
                ok := TRUE; pin := nid;
                IF sp = 2 THEN Fa(nid, 707C0H) ELSE Fa(nid, 70740H) END;   (* iesirea pornita (+ amplificatorul de casti) *)
                Fa(nid, 70C02H)                       (* EAPD *)
              END
            END
          END
        END
      END
    END
    RETURN ok
  END Codec;

  (* ---------- sinteza ---------- *)
  PROCEDURE Sinus;
    VAR i, k: INTEGER; x, t, s, x2: REAL;
  BEGIN
    FOR i := 0 TO TAB - 1 DO
      x := FLT(i) * 6.28318530717958647 / FLT(TAB);
      IF x > 3.14159265358979 THEN x := x - 6.28318530717958647 END;
      x2 := x * x; t := x; s := x;
      FOR k := 1 TO 10 DO t := -t * x2 / FLT((2 * k) * (2 * k + 1)); s := s + t END;
      sinus[i] := FLOOR(s * 32000.0)
    END
  END Sinus;

  PROCEDURE NotaDupa*(hz, ms, vol, dupa: INTEGER);   (* incepe peste dupa ms *)
    VAR i, k: INTEGER;
  BEGIN
    IF (hz > 15) & (hz < 20000) & (ms > 0) THEN
      IF vol < 0 THEN vol := 0 ELSIF vol > 100 THEN vol := 100 END;
      k := 0; FOR i := 1 TO NV - 1 DO IF vramas[i] + vint[i] < vramas[k] + vint[k] THEN k := i END END;   (* vocea cea mai libera *)
      vf[k] := hz; vfaza[k] := 0; vpas[k] := hz * 1398 + hz * 13 DIV 100;   (* hz * TAB * 65536 / RATA *)
      IF dupa < 0 THEN dupa := 0 END; vint[k] := dupa * (RATA DIV 1000);
      vtot[k] := ms * (RATA DIV 1000); vramas[k] := vtot[k]; vvol[k] := vol;
      INC(note)
    END
  END NotaDupa;

  PROCEDURE Nota*(hz, ms, vol: INTEGER);
  BEGIN NotaDupa(hz, ms, vol, 0)
  END Nota;

  PROCEDURE Umple(j: INTEGER);   (* jumatatea j a tamponului *)
    VAR f, v, s, a, e, adr, faza: INTEGER;
  BEGIN
    adr := buf + j * JUM * 4;
    FOR f := 0 TO JUM - 1 DO
      s := 0;
      FOR v := 0 TO NV - 1 DO
        IF vint[v] > 0 THEN DEC(vint[v])
        ELSIF vramas[v] > 0 THEN
          e := vtot[v] - vramas[v];                  (* atac 5 ms, apoi scade liniar, ultimele 20 ms la zero *)
          IF e < 240 THEN a := e * 256 DIV 240 ELSE a := 256 END;
          IF vramas[v] < 960 THEN a := a * vramas[v] DIV 960 END;
          a := a * (vtot[v] * 2 - e) DIV (vtot[v] * 2);
          faza := vfaza[v];
          s := s + sinus[faza DIV 65536 MOD TAB] * a DIV 256 * vvol[v] DIV 400;
          vfaza[v] := (faza + vpas[v]) MOD (TAB * 65536);
          DEC(vramas[v])
        END
      END;
      IF s > 32767 THEN s := 32767 ELSIF s < -32767 THEN s := -32767 END;
      IF s < 0 THEN s := s + 65536 END;
      SYSTEM.PUT32(adr + f * 4, s * 65537)   (* stanga = dreapta *)
    END
  END Umple;

  PROCEDURE DinZane;   (* notele puse de zane cu Ecran.Nota *)
    VAR id, a, w, r, q: INTEGER;
  BEGIN
    FOR id := 0 TO 63 DO
      IF Plan3.Traieste(id) THEN
        a := Nucleu41.InZana(id);
        IF a # 0 THEN
          w := SYSTEM.GET32(a + 256); r := SYSTEM.GET32(a + 260);
          IF (w - r > 32) OR (w - r < 0) THEN r := w END;
          WHILE r # w DO
            q := a + (66 + r MOD 32 * 3) * 4;
            Nota(SYSTEM.GET32(q), SYSTEM.GET32(q + 4), SYSTEM.GET32(q + 8));
            INC(r)
          END;
          SYSTEM.PUT32(a + 260, r)
        END
      END
    END
  END DinZane;

  (* ---------- pornirea ---------- *)
  PROCEDURE Placa(): BOOLEAN;
    VAR b, s, f, id, cls, t, gcap, iss: INTEGER; ok: BOOLEAN;
  BEGIN
    ok := FALSE; bar := 0;
    FOR b := 0 TO 7 DO FOR s := 0 TO 31 DO FOR f := 0 TO 7 DO
      id := Pci(b, s, f, 0);
      IF (bar = 0) & (id # -1) & (id MOD 65536 # 0FFFFH) THEN
        cls := Pci(b, s, f, 8) DIV 256;   (* clasa, subclasa, interfata *)
        IF cls DIV 256 = 0403H THEN
          bar := Pci(b, s, f, 10H); bar := bar - bar MOD 16;
          PciScrie(b, s, f, 4, Pci(b, s, f, 4) MOD 65536 DIV 8 * 8 + 6);   (* memorie + bus master, fara INTx *)
          Out.String("Sunet1: placa HD Audio "); Out.Int(id MOD 65536, 0); Out.String(":"); Out.Int(id DIV 65536 MOD 65536, 0);
          Out.Ln
        END
      END
    END END END;
    IF bar # 0 THEN
      W32(8, 0); t := Nucleu31.Ms(); WHILE ODD(R32(8)) & (Nucleu31.Ms() - t < 100) DO END;   (* reset *)
      W32(8, 1); t := Nucleu31.Ms(); WHILE ~ODD(R32(8)) & (Nucleu31.Ms() - t < 100) DO END;
      Asteapta(5);
      s := R16(0EH); cod := 0; WHILE (cod < 15) & ~ODD(s DIV LSL(1, cod)) DO INC(cod) END;
      IF cod < 15 THEN
        (* CORB: 256 de comenzi, RIRB: 256 de raspunsuri *)
        corb := Aliniat(1024); rirb := Aliniat(2048);
        W8(4CH, 0); W8(5CH, 0);
        W32(40H, corb); W32(44H, 0); W8(4EH, 2);
        W16(4AH, 8000H); Asteapta(1); W16(4AH, 0); W16(48H, 0);
        W32(50H, rirb); W32(54H, 0); W8(5EH, 2); W16(58H, 8000H); W16(5AH, 255); rp := 0;
        W8(4CH, 2); W8(5CH, 2);
        IF Codec() THEN
          gcap := R16(0); iss := gcap DIV 256 MOD 16; sd := 80H + iss * 20H;   (* primul descriptor de iesire *)
          bdl := Aliniat(NS * 16); buf := Aliniat(NS * JUM * 4);
          FOR f := 0 TO NS - 1 DO
            SYSTEM.PUT32(bdl + f * 16, buf + f * JUM * 4); SYSTEM.PUT32(bdl + f * 16 + 4, 0);
            SYSTEM.PUT32(bdl + f * 16 + 8, JUM * 4); SYSTEM.PUT32(bdl + f * 16 + 12, 0)
          END;
          W8(sd, 1); Asteapta(1); W8(sd, 0); Asteapta(1);   (* reset la descriptor *)
          W32(sd + 18H, bdl); W32(sd + 1CH, 0);
          W32(sd + 8, NS * JUM * 4); W16(sd + 0CH, NS - 1); W16(sd + 12H, 11H);   (* 48 kHz, 16 biti, 2 canale *)
          W8(sd + 2, 10H);   (* fluxul 1 *)
          Fa(dac, 20000H + 11H); Fa(dac, 70610H);   (* acelasi format; fluxul 1, canalul 0 *)
          FOR f := 0 TO NS - 1 DO Umple(f) END; jumUmpluta := 0;   (* urmatoarea bucata de scris *)
          W8(sd, 2);   (* RUN *)
          ok := TRUE;
          Out.String("Sunet1: codec "); Out.Int(cod, 0); Out.String(", pin "); Out.Int(pin, 0);
          Out.String(" <- DAC "); Out.Int(dac, 0); Out.String(", 48 kHz stereo"); Out.Ln
        ELSE Out.String("Sunet1: n-am gasit drumul spre difuzor"); Out.Ln
        END
      ELSE Out.String("Sunet1: niciun codec"); Out.Ln
      END
    ELSE Out.String("Sunet1: nicio placa HD Audio"); Out.Ln
    END
    RETURN ok
  END Placa;

  PROCEDURE Ruleaza*;   (* sarcina "sunet" a nucleului *)
    VAR poz, j, t0, k: INTEGER;
  BEGIN
    Sinus;
    mergeS := Placa();
    IF mergeS THEN   (* Do Mi Sol Do: Toor7 a pornit (dupa ce trec incarcarile de la pornire, care opresc sarcinile) *)
      t0 := Nucleu31.Ms(); WHILE Nucleu31.Ms() - t0 < 2500 DO DinZane; poz := R32(sd + 4); j := poz DIV (JUM * 4) MOD NS;
        WHILE jumUmpluta # j DO Umple(jumUmpluta); jumUmpluta := (jumUmpluta + 1) MOD NS END; Nucleu31.Dormi(5) END;
      NotaDupa(523, 180, 60, 0); NotaDupa(659, 180, 60, 150); NotaDupa(784, 180, 60, 300); NotaDupa(1047, 500, 60, 450)
    END;
    WHILE mergeS DO
      DinZane;
      poz := R32(sd + 4);   (* unde canta placa *)
      j := poz DIV (JUM * 4) MOD NS;   (* bucata care se canta acum; le scriu pe cele dinaintea ei *)
      WHILE jumUmpluta # j DO Umple(jumUmpluta); jumUmpluta := (jumUmpluta + 1) MOD NS END;
      Nucleu31.Dormi(5)
    END;
    Plan3.Iesire
  END Ruleaza;

BEGIN mergeS := FALSE; note := 0
END Sunet1.
