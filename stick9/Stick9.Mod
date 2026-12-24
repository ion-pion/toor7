MODULE Stick9;  (* STICK 9 (24 dec 2026): pune Toor7 pe stickul USB si stie de Poarta (Toor7 Gate), incarcatorul nostru.
     De ce nu ajungea Stick 8: el scria meniul in ordinea lui Limine (prima intrare sus). Poarta arata intai ULTIMA intrare,
     deci meniul iesea cu susul in jos si pornea singur Toor7-77, care ingheata pe procesoare AMD. Mai taia si titlurile,
     pierdea restul din limine.conf si amesteca pe stick versiunile adaugate una dupa alta.
     Stick 9 lucreaza cu UN pachet o data (.pxp are deja in el versiunile de intoarcere):
     1. ALEGE PACHETUL: il desface si il verifica pana la capat; un pachet descarcat pe jumatate nu trece.
        Pe ecran se vede meniul exact cum il va arata Poarta pe laptop, cu aceleasi numere.
        Atingi un rand = acela porneste singur (default_entry in limine.conf). Ordinea nu se schimba.
     2. SCRIE PE STICK: toate fisierele, cu limine.conf-ul pachetului asa cum e.
     Merge si cu pachete vechi, care au Limine in loc de Poarta: atunci ordinea e cea a lui Limine.
     Fereastra: ecran-stick1.dex (cererea -2 alege fisiere, cererea -6 scrie pe stick), aceeasi ca la Stick 1, 7 si 8.
     Langa aplicatie: s9-lista.txt, s9-conf.bin, s9-1.bin ... (la pachetul urmator se scriu peste, nu se aduna).
     Pion & Claude, 24.12.2026 *)

  IMPORT Ceas, Ecran, Fisier, Grafica;

  CONST NM = 16;   (* intrari in meniu, cate are si Poarta *)
    NF = 512;      (* fisiere *)
    RAND = 42;     (* inaltimea unui rand din meniu *)
    ODIHNA = 0; ALEG = 1; SCRIU = 2; GATA = 3; RAU = 4; DESFAC = 5;

  VAR w, h, atingeri, stare, t0, nm, nf, prima, mari, potrivite, nv: INTEGER;   (* prima: intrarea care porneste singura; mari: KB *)
    poarta, areBoot: BOOLEAN;                                (* pachetul are Poarta (altfel Limine); are un incarcator *)
    titlu: ARRAY NM, 80 OF CHAR;                             (* in ordinea din limine.conf *)
    dest: ARRAY NF, 80 OF CHAR;                              (* unde sta pe stick fisierul s9-(i+1).bin *)
    pachet: ARRAY 64 OF CHAR; versiune: ARRAY 8 OF CHAR;     (* numele pachetului; "1f" *)
    mesaj, mesaj2: ARRAY 80 OF CHAR;
    fond, card, aur, alb, gri, verde, rosu: INTEGER;

  (* ---------- siruri mici ---------- *)

  PROCEDURE Pune(VAR d: ARRAY OF CHAR; s: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) & (i < LEN(d) - 1) DO d[i] := s[i]; INC(i) END; d[i] := 0X
  END Pune;

  PROCEDURE Adauga(VAR d: ARRAY OF CHAR; s: ARRAY OF CHAR);
    VAR i, j: INTEGER;
  BEGIN
    i := 0; WHILE (i < LEN(d) - 1) & (d[i] # 0X) DO INC(i) END;
    j := 0; WHILE (j < LEN(s)) & (s[j] # 0X) & (i < LEN(d) - 1) DO d[i] := s[j]; INC(i); INC(j) END; d[i] := 0X
  END Adauga;

  PROCEDURE AdaugaNr(VAR d: ARRAY OF CHAR; n: INTEGER);
    VAR c: ARRAY 12 OF CHAR; k, i: INTEGER; s: ARRAY 2 OF CHAR;
  BEGIN
    k := 0; REPEAT c[k] := CHR(ORD("0") + n MOD 10); n := n DIV 10; INC(k) UNTIL n = 0;
    s[1] := 0X; i := k;
    WHILE i > 0 DO DEC(i); s[0] := c[i]; Adauga(d, s) END
  END AdaugaNr;

  PROCEDURE Lung(s: ARRAY OF CHAR): INTEGER;
    VAR k: INTEGER;
  BEGIN k := 0; WHILE (k < LEN(s)) & (s[k] # 0X) DO INC(k) END; RETURN k
  END Lung;

  PROCEDURE Mare(c: CHAR): CHAR;
  BEGIN IF (c >= "a") & (c <= "z") THEN c := CHR(ORD(c) - 32) END; RETURN c
  END Mare;

  PROCEDURE Termina(s, coada: ARRAY OF CHAR): BOOLEAN;   (* s se termina cu coada (litere mari = mici)? *)
    VAR a, b: INTEGER; ok: BOOLEAN;
  BEGIN
    a := Lung(s); b := Lung(coada);
    ok := a >= b;
    WHILE ok & (b > 0) DO DEC(a); DEC(b); ok := Mare(s[a]) = Mare(coada[b]) END;
    RETURN ok
  END Termina;

  PROCEDURE La(s: ARRAY OF CHAR; p: INTEGER; cap: ARRAY OF CHAR): BOOLEAN;   (* la locul p din s incepe cap? *)
    VAR i, n: INTEGER;
  BEGIN i := 0; n := Lung(cap); WHILE (i < n) & (p + i < LEN(s)) & (s[p + i] = cap[i]) DO INC(i) END;
    RETURN i = n
  END La;

  PROCEDURE Numar(s: ARRAY OF CHAR; p: INTEGER): INTEGER;
    VAR n: INTEGER;
  BEGIN n := 0; WHILE (p < LEN(s)) & (s[p] = " ") DO INC(p) END;
    WHILE (p < LEN(s)) & (s[p] >= "0") & (s[p] <= "9") & (n < 100000000) DO n := n * 10 + ORD(s[p]) - ORD("0"); INC(p) END;
    RETURN n
  END Numar;

  PROCEDURE Ultimul(cale: ARRAY OF CHAR; VAR nume: ARRAY OF CHAR);   (* ce e dupa ultimul / *)
    VAR i, p, k: INTEGER;
  BEGIN p := 0; i := 0; WHILE (i < LEN(cale)) & (cale[i] # 0X) DO IF cale[i] = "/" THEN p := i + 1 END; INC(i) END;
    k := 0; WHILE (p < LEN(cale)) & (cale[p] # 0X) & (k < LEN(nume) - 1) DO nume[k] := cale[p]; INC(k); INC(p) END; nume[k] := 0X
  END Ultimul;

  (* ---------- fisiere ---------- *)

  PROCEDURE ScrieSir(f: INTEGER; s: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO Fisier.Scrie(f, ORD(s[i])); INC(i) END
  END ScrieSir;

  PROCEDURE CitesteRand(f: INTEGER; VAR s: ARRAY OF CHAR): BOOLEAN;   (* FALSE la sfarsit *)
    VAR c, i: INTEGER;
  BEGIN
    i := 0; c := Fisier.Citeste(f);
    WHILE (c >= 0) & (c # 10) DO IF (c # 13) & (i < LEN(s) - 1) THEN s[i] := CHR(c); INC(i) END; c := Fisier.Citeste(f) END;
    s[i] := 0X;
    RETURN (c >= 0) OR (i > 0)
  END CitesteRand;

  PROCEDURE Raspuns(VAR s: ARRAY OF CHAR): BOOLEAN;   (* a raspuns fereastra? *)
    VAR f: INTEGER; ok: BOOLEAN;
  BEGIN
    ok := FALSE; f := Fisier.Deschide("raspuns.txt");
    IF f >= 0 THEN ok := CitesteRand(f, s); Fisier.Gata(f); Fisier.Sterge("raspuns.txt") END;
    RETURN ok
  END Raspuns;

  PROCEDURE Local(i: INTEGER; VAR s: ARRAY OF CHAR);   (* s9-(i+1).bin *)
  BEGIN Pune(s, "s9-"); AdaugaNr(s, i + 1); Adauga(s, ".bin")
  END Local;

  (* ---------- meniul: limine.conf-ul pachetului ---------- *)

  PROCEDURE Loc(r: ARRAY OF CHAR): INTEGER;   (* primul semn care nu e spatiu *)
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (r[i] = " ") OR (r[i] = 9X) DO INC(i) END; RETURN i
  END Loc;

  PROCEDURE CitesteMeniul;   (* titlurile din s9-conf.bin si care porneste singura *)
    VAR f, i, k: INTEGER; r: ARRAY 256 OF CHAR; t: ARRAY 80 OF CHAR;
  BEGIN nm := 0; prima := -1;
    f := Fisier.Deschide("s9-conf.bin");
    IF f >= 0 THEN
      WHILE CitesteRand(f, r) DO i := Loc(r);
        IF (r[i] = "/") & (r[i + 1] # "/") & (nm < NM) THEN
          k := 0; INC(i); WHILE (r[i] # 0X) & (k < 79) DO t[k] := r[i]; INC(k); INC(i) END; t[k] := 0X; Pune(titlu[nm], t); INC(nm)
        ELSIF La(r, i, "default_entry:") THEN prima := Numar(r, i + 14) - 1
        END
      END;
      Fisier.Gata(f)
    END;
    IF (prima < 0) OR (prima >= nm) THEN IF poarta THEN prima := nm - 1 ELSE prima := 0 END END
  END CitesteMeniul;

  PROCEDURE Intrarea(k: INTEGER): INTEGER;   (* randul k de pe laptop -> intrarea din limine.conf: Poarta o arata intai pe ultima *)
  BEGIN IF poarta THEN k := nm - 1 - k END; RETURN k
  END Intrarea;

  PROCEDURE ConfFacut;   (* pachet vechi, fara limine.conf: cate o intrare pentru fiecare .elf din radacina *)
    VAR f, i, k: INTEGER; s: ARRAY 80 OF CHAR;
  BEGIN f := Fisier.Creeaza("s9-conf.bin");
    IF f >= 0 THEN ScrieSir(f, "timeout: 5"); Fisier.Scrie(f, 10);
      FOR i := 0 TO nf - 1 DO
        k := 0; WHILE (dest[i][k] # 0X) & (dest[i][k] # "/") DO INC(k) END;
        IF (dest[i][k] = 0X) & Termina(dest[i], ".elf") THEN Pune(s, dest[i]); s[k - 4] := 0X;
          Fisier.Scrie(f, 10); ScrieSir(f, "/"); ScrieSir(f, s); Fisier.Scrie(f, 10);
          ScrieSir(f, "    protocol: multiboot1"); Fisier.Scrie(f, 10); ScrieSir(f, "    path: boot():/"); ScrieSir(f, dest[i]); Fisier.Scrie(f, 10);
          IF La(s, 0, "Toor7") OR La(s, 0, "Tor7") THEN ScrieSir(f, "    cmdline: cubretea ora=+2") ELSE ScrieSir(f, "    cmdline: ora=+2 mouse=2 masura=1") END; Fisier.Scrie(f, 10)
        END
      END;
      Fisier.Gata(f)
    END
  END ConfFacut;

  PROCEDURE ScrieConf;   (* s9-limine.bin = limine.conf-ul pachetului, neatins, plus default_entry inaintea primei intrari *)
    VAR f, g, i: INTEGER; r: ARRAY 256 OF CHAR; s: ARRAY 12 OF CHAR; pus: BOOLEAN;
  BEGIN f := Fisier.Deschide("s9-conf.bin"); g := Fisier.Creeaza("s9-limine.bin"); pus := FALSE;
    IF (f >= 0) & (g >= 0) THEN
      WHILE CitesteRand(f, r) DO i := Loc(r);
        IF ~pus & (r[i] = "/") THEN pus := TRUE;
          s[0] := 0X; AdaugaNr(s, prima + 1); ScrieSir(g, "default_entry: "); ScrieSir(g, s); Fisier.Scrie(g, 10); Fisier.Scrie(g, 10)
        END;
        IF ~La(r, i, "default_entry:") THEN ScrieSir(g, r); Fisier.Scrie(g, 10) END
      END
    END;
    IF f >= 0 THEN Fisier.Gata(f) END; IF g >= 0 THEN Fisier.Gata(g) END
  END ScrieConf;

  (* ---------- lista ---------- *)

  PROCEDURE SalveazaLista;
    VAR f, i: INTEGER; s: ARRAY 16 OF CHAR;
  BEGIN
    f := Fisier.Creeaza("s9-lista.txt");
    IF f >= 0 THEN
      ScrieSir(f, "P|"); ScrieSir(f, pachet); Fisier.Scrie(f, 10);
      ScrieSir(f, "V|"); ScrieSir(f, versiune); Fisier.Scrie(f, 10);
      s[0] := 0X; AdaugaNr(s, mari); ScrieSir(f, "K|"); ScrieSir(f, s); Fisier.Scrie(f, 10);
      s[0] := 0X; AdaugaNr(s, prima + 1); ScrieSir(f, "D|"); ScrieSir(f, s); Fisier.Scrie(f, 10);
      FOR i := 0 TO nf - 1 DO ScrieSir(f, "F|"); ScrieSir(f, dest[i]); Fisier.Scrie(f, 10) END;
      Fisier.Gata(f)
    END
  END SalveazaLista;

  PROCEDURE CitesteLista;
    VAR f, i, d: INTEGER; r: ARRAY 160 OF CHAR; s: ARRAY 160 OF CHAR;
  BEGIN nm := 0; nf := 0; mari := 0; d := 0; pachet[0] := 0X; versiune[0] := 0X; areBoot := FALSE; poarta := FALSE;
    f := Fisier.Deschide("s9-lista.txt");
    IF f >= 0 THEN
      WHILE CitesteRand(f, r) DO
        i := 0; WHILE (i < 157) & (r[i] # 0X) & (r[i + 1] # 0X) DO s[i] := r[i + 2]; INC(i) END; s[i] := 0X;
        IF r[0] = "P" THEN Pune(pachet, s) ELSIF r[0] = "V" THEN Pune(versiune, s) ELSIF r[0] = "K" THEN mari := Numar(s, 0) ELSIF r[0] = "D" THEN d := Numar(s, 0)
        ELSIF (r[0] = "F") & (nf < NF) THEN Pune(dest[nf], s); IF Termina(s, "EFI/BOOT/BOOTX64.EFI") THEN areBoot := TRUE END; INC(nf)
        END
      END;
      Fisier.Gata(f); poarta := versiune[0] # 0X; CitesteMeniul;
      IF (d > 0) & (d <= nm) THEN prima := d - 1 END
    END
  END CitesteLista;

  (* ---------- pachetul ---------- *)

  PROCEDURE Cauta(c: INTEGER);   (* prin incarcator trec octetii unul cate unul; dupa "Toor7 Gate " vine versiunea *)
    VAR m: ARRAY 12 OF CHAR;
  BEGIN Pune(m, "Toor7 Gate ");
    IF potrivite = 11 THEN
      IF ((c >= 48) & (c <= 57) OR (nv > 0) & (c >= 97) & (c <= 122)) & (nv < 6) THEN versiune[nv] := CHR(c); INC(nv); versiune[nv] := 0X
      ELSIF nv > 0 THEN potrivite := 12   (* am gasit-o *)
      ELSE potrivite := 0
      END
    ELSIF potrivite < 11 THEN
      IF c = ORD(m[potrivite]) THEN INC(potrivite) ELSIF c = ORD("T") THEN potrivite := 1 ELSE potrivite := 0 END
    END
  END Cauta;

  PROCEDURE Pxp(cale: ARRAY OF CHAR): BOOLEAN;   (* desfac un .pxp: s9-1.bin ...; TRUE = e intreg *)
    VAR f, g, c, n, i, k, m, vechi, kb: INTEGER; r: ARRAY 160 OF CHAR; d: ARRAY 80 OF CHAR; loc: ARRAY 24 OF CHAR; ok, are, boot: BOOLEAN;
  BEGIN
    vechi := nf; nf := 0; nm := 0; kb := 0; ok := FALSE; are := FALSE; areBoot := FALSE; poarta := FALSE; versiune[0] := 0X; potrivite := 0; nv := 0;
    Fisier.Sterge("s9-lista.txt");
    f := Fisier.Deschide(cale); r[0] := 0X;
    IF f >= 0 THEN
      IF CitesteRand(f, r) & La(r, 0, "PXP1") THEN
        c := 0; ok := TRUE;
        WHILE ok & CitesteRand(f, r) & (r[0] = "F") & (r[1] = " ") DO
          n := Numar(r, 2); i := 2; WHILE (r[i] >= "0") & (r[i] <= "9") DO INC(i) END; WHILE r[i] = " " DO INC(i) END;
          k := 0; WHILE (r[i] # 0X) & (k < 79) DO d[k] := r[i]; INC(k); INC(i) END; d[k] := 0X;
          boot := Termina(d, "EFI/BOOT/BOOTX64.EFI");
          IF Termina(d, "limine.conf") & (k = 11) THEN Pune(loc, "s9-conf.bin"); are := TRUE
          ELSIF nf < NF THEN Local(nf, loc); Pune(dest[nf], d); INC(nf); IF boot THEN areBoot := TRUE END
          ELSE ok := FALSE
          END;
          IF ok THEN
            g := Fisier.Creeaza(loc); ok := g >= 0; m := 0; c := 0;
            WHILE ok & (m < n) DO c := Fisier.Citeste(f);
              IF c < 0 THEN ok := FALSE ELSE Fisier.Scrie(g, c); IF boot THEN Cauta(c) END; INC(m) END
            END;
            IF g >= 0 THEN Fisier.Gata(g) END; kb := kb + n DIV 1024
          END
        END;
        ok := ok & La(r, 0, "END") & (nf > 0)   (* fara END la capat, pachetul e rupt *)
      END;
      Fisier.Gata(f)
    END;
    FOR i := nf TO vechi - 1 DO Local(i, loc); Fisier.Sterge(loc) END;   (* ce ramasese de la un pachet mai mare *)
    IF ok THEN mari := kb; poarta := versiune[0] # 0X; IF ~are THEN ConfFacut END; CitesteMeniul; SalveazaLista
    ELSE nf := 0; nm := 0; areBoot := FALSE
    END;
    RETURN ok
  END Pxp;

  PROCEDURE Primite;   (* alese.txt: "intrare/NUME" pe rand; iau ultimul .pxp *)
    VAR f, k: INTEGER; r, p: ARRAY 160 OF CHAR;
  BEGIN
    p[0] := 0X; f := Fisier.Deschide("alese.txt");
    IF f >= 0 THEN WHILE CitesteRand(f, r) DO IF Termina(r, ".pxp") THEN Pune(p, r) END END; Fisier.Gata(f) END;
    stare := ODIHNA; mesaj2[0] := 0X;
    IF p[0] = 0X THEN stare := RAU; Pune(mesaj, "NU E UN PACHET"); Pune(mesaj2, "ALEGE UN FISIER .PXP (TOOR7-95.PXP)")
    ELSE
      Ultimul(p, pachet); k := Lung(pachet); IF k > 4 THEN pachet[k - 4] := 0X END;
      IF ~Pxp(p) THEN stare := RAU; Pune(mesaj, "PACHETUL E RUPT"); Pune(mesaj2, "NU S-A DESCARCAT INTREG. DESCARCA-L DIN NOU")
      ELSIF ~areBoot THEN stare := RAU; Pune(mesaj, "PACHETUL NU ARE POARTA"); Pune(mesaj2, "NU POATE PORNI UN LAPTOP")
      ELSE Pune(mesaj, "PACHETUL E INTREG"); Pune(mesaj2, "RANDUL GALBEN PORNESTE SINGUR DUPA 5 S. ATINGE ALTUL CA SA-L SCHIMBI")
      END;
      Fisier.Sterge(p)   (* copia facuta de fereastra; cel din Download ramane *)
    END
  END Primite;

  PROCEDURE PeStick;   (* cerere.txt, apoi cererea -6 catre fereastra *)
    VAR f, i: INTEGER; loc: ARRAY 24 OF CHAR;
  BEGIN
    ScrieConf;
    f := Fisier.Creeaza("cerere.txt");
    IF f >= 0 THEN
      FOR i := 0 TO nf - 1 DO Local(i, loc); ScrieSir(f, loc); ScrieSir(f, ">"); ScrieSir(f, dest[i]); Fisier.Scrie(f, 10) END;
      ScrieSir(f, "s9-limine.bin>limine.conf"); Fisier.Scrie(f, 10);
      Fisier.Gata(f)
    END;
    Fisier.Sterge("raspuns.txt");
    Ecran.Nota(-6, 0, 0);
    stare := SCRIU; t0 := Ceas.Ms(); Pune(mesaj, "ALEGE STICKUL (RADACINA)")
  END PeStick;

  (* ---------- ecranul ---------- *)

  PROCEDURE YLista(): INTEGER; BEGIN RETURN 236 END YLista;
  PROCEDURE YButon(k: INTEGER): INTEGER; VAR n: INTEGER; BEGIN n := nm; IF n < 8 THEN n := 8 END; RETURN YLista() + n * RAND + 18 + k * 84 END YButon;
  PROCEDURE Liber(): BOOLEAN; BEGIN RETURN (stare = ODIHNA) OR (stare = GATA) OR (stare = RAU) END Liber;
  PROCEDURE Bun(): BOOLEAN; BEGIN RETURN (nm > 0) & (nf > 0) & areBoot END Bun;

  PROCEDURE Buton(y: INTEGER; s: ARRAY OF CHAR; activ: BOOLEAN);
    VAR c: INTEGER;
  BEGIN
    IF activ THEN c := aur ELSE c := gri END;
    Grafica.Dreptunghi(24, y, w - 48, 70, card);
    Grafica.Dreptunghi(24, y, 8, 70, c);
    Grafica.Text(48, y + 21, s, 4, c)
  END Buton;

  PROCEDURE Scurt(y, x: INTEGER; s: ARRAY OF CHAR; c: INTEGER);   (* cat incape pe rand, cu .. la capat daca e mai lung *)
    VAR t: ARRAY 80 OF CHAR; k: INTEGER;
  BEGIN Pune(t, s); k := (w - 30 - x) DIV 14; IF k > 78 THEN k := 78 END;
    IF (k > 3) & (Lung(t) > k) THEN t[k - 2] := "."; t[k - 1] := "."; t[k] := 0X END;
    Grafica.Text(x, y, t, 2, c)
  END Scurt;

  PROCEDURE DouaRanduri(y: INTEGER; s: ARRAY OF CHAR; c: INTEGER);   (* un mesaj mai lung se rupe la un spatiu *)
    VAR a, b: ARRAY 80 OF CHAR; k, i, p: INTEGER;
  BEGIN k := (w - 48) DIV 14; IF k > 78 THEN k := 78 END; Pune(a, s); b[0] := 0X;
    IF Lung(a) > k THEN p := k; WHILE (p > 0) & (a[p] # " ") DO DEC(p) END;
      IF p > 0 THEN i := p + 1; WHILE a[i] # 0X DO b[i - p - 1] := a[i]; INC(i) END; b[i - p - 1] := 0X; a[p] := 0X END
    END;
    Grafica.Text(24, y, a, 2, c); Scurt(y + 28, 24, b, c)
  END DouaRanduri;

  PROCEDURE Deseneaza;
    VAR c, k, y: INTEGER; t: ARRAY 80 OF CHAR;
  BEGIN
    Ecran.Umple(fond);
    Grafica.Text(24, 30, "STICK 9", 6, aur);
    IF nf = 0 THEN Grafica.Text(24, 96, "ALEGE UN PACHET .PXP", 3, gri)
    ELSE
      Grafica.Text(24, 92, pachet, 3, alb);
      t[0] := 0X; AdaugaNr(t, nf); Adauga(t, " FISIERE, "); AdaugaNr(t, (mari + 512) DIV 1024); Adauga(t, " MB"); Grafica.Text(24, 130, t, 2, gri);
      IF poarta THEN Pune(t, "PORNESTE CU: TOOR7 GATE "); Adauga(t, versiune); c := verde
      ELSIF areBoot THEN Pune(t, "PORNESTE CU: LIMINE"); c := alb
      ELSE Pune(t, "FARA POARTA"); c := rosu
      END;
      Grafica.Text(24, 160, t, 2, c)
    END;
    Grafica.Text(24, YLista() - 32, "ASA ARATA MENIUL PE LAPTOP:", 2, gri);
    FOR k := 0 TO nm - 1 DO
      y := YLista() + k * RAND;
      Grafica.Dreptunghi(24, y, w - 48, RAND - 4, card);
      IF Intrarea(k) = prima THEN c := aur; Grafica.Dreptunghi(24, y, 6, RAND - 4, aur) ELSE c := alb END;
      t[0] := 0X; AdaugaNr(t, k + 1); Grafica.Text(40, y + 11, t, 2, c);
      Scurt(y + 11, 74, titlu[Intrarea(k)], c)
    END;
    Buton(YButon(0), "1. ALEGE PACHETUL", Liber());
    Buton(YButon(1), "2. SCRIE PE STICK", Liber() & Bun());
    IF stare = RAU THEN c := rosu ELSIF stare = GATA THEN c := verde ELSE c := alb END;
    IF stare = SCRIU THEN
      Pune(mesaj2, "DUPA CE ALEGI, NU SCOATE STICKUL: SCRIU "); AdaugaNr(mesaj2, (Ceas.Ms() - t0) DIV 1000); Adauga(mesaj2, " S")
    END;
    y := YButon(2);
    Grafica.Text(24, y, mesaj, 3, c);
    DouaRanduri(y + 38, mesaj2, gri);
    Ecran.Arata
  END Deseneaza;

  PROCEDURE Atinge(x, y: INTEGER);
    VAR k: INTEGER;
  BEGIN
    IF Liber() THEN
      k := (y - YLista()) DIV RAND;
      IF (y >= YLista()) & (k < nm) THEN
        prima := Intrarea(k); SalveazaLista; stare := ODIHNA; Pune(mesaj, "SINGUR PORNESTE: "); AdaugaNr(mesaj, k + 1); Pune(mesaj2, "SCRIE PE STICK CA SA RAMANA ASA")
      ELSIF (y >= YButon(0)) & (y < YButon(0) + 70) THEN
        Fisier.Sterge("raspuns.txt"); Ecran.Nota(-2, 1, 0);
        stare := ALEG; t0 := Ceas.Ms(); Pune(mesaj, "ALEGE PACHETUL"); Pune(mesaj2, "DIN DOWNLOAD: TOOR7-NUMAR.PXP")
      ELSIF (y >= YButon(1)) & (y < YButon(1) + 70) & Bun() THEN PeStick
      END
    END
  END Atinge;

  PROCEDURE Asculta;   (* astept fisierul sau scrierea *)
    VAR r: ARRAY 80 OF CHAR; n: INTEGER;
  BEGIN
    IF Raspuns(r) THEN
      IF La(r, 0, "OK") THEN
        IF stare = ALEG THEN stare := DESFAC; Pune(mesaj, "DESFAC PACHETUL..."); mesaj2[0] := 0X
        ELSE n := Numar(r, 2);
          IF (n = 0) OR (n = nf + 1) THEN stare := GATA; Pune(mesaj, "GATA: TOATE CELE "); AdaugaNr(mesaj, nf + 1); Pune(mesaj2, "SCRISE SI VERIFICATE. POTI SCOATE STICKUL")
          ELSE stare := RAU; Pune(mesaj, "NUMAI "); AdaugaNr(mesaj, n); Adauga(mesaj, " DIN "); AdaugaNr(mesaj, nf + 1); Pune(mesaj2, "SCRIE INCA O DATA PE STICK")
          END
        END
      ELSIF La(r, 0, "AN") THEN stare := ODIHNA; Pune(mesaj, "ANULAT"); mesaj2[0] := 0X
      ELSE stare := RAU; Pune(mesaj, "N-A MERS:"); Pune(mesaj2, r)
      END
    END
  END Asculta;

BEGIN
  IF Ecran.Deschide() THEN
    w := Ecran.Latime(); h := Ecran.Inaltime();
    fond := Grafica.RGB(20, 12, 36); card := Grafica.RGB(40, 26, 66); aur := Grafica.RGB(232, 176, 32);
    alb := Grafica.RGB(240, 236, 250); gri := Grafica.RGB(140, 128, 170); verde := Grafica.RGB(80, 210, 120);
    rosu := Grafica.RGB(240, 80, 80);
    Fisier.Sterge("raspuns.txt");
    CitesteLista;
    stare := ODIHNA; mesaj2[0] := 0X; IF nf = 0 THEN Pune(mesaj, "PASUL 1: ALEGE PACHETUL") ELSE Pune(mesaj, "PASUL 2: SCRIE PE STICK") END;
    atingeri := Ecran.Citeste(3);
    WHILE Ecran.Deschis() DO
      IF Ecran.Citeste(3) # atingeri THEN atingeri := Ecran.Citeste(3); Atinge(Ecran.Citeste(1), Ecran.Citeste(2)) END;
      IF (stare = ALEG) OR (stare = SCRIU) THEN Asculta END;
      Deseneaza;
      IF stare = DESFAC THEN Primite END;   (* dupa ce mesajul se vede *)
      Ceas.Asteapta(100)
    END
  END
END Stick9.
