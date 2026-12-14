MODULE Actualizare4;  (* ACTUALIZARE 4 (14 dec 2026): Actualizare3 peste Fat7 / Fisiere3.
     ACTUALIZARE 3 (11 dec 2026): Actualizare2 + parola: prin retea se primesc actualizari doar cu
       parola din PIXIPOGO/PAROLA.TXT (o face nucleul la prima pornire, 6 cifre, si o arata pe F1; o poti schimba
       scriind alta in fisier). Dupa o parola gresita, 2 s nu se mai primeste nimic. Comenzile de pe F1 nu cer parola.
     O zana actualizata revine in aceeasi celula (tot / jumatate / sfert), prin Panou2.Fel. Fat6, Fisiere2.
     ACTUALIZARE 2 (11 dec 2026): ca Actualizare1, cu numele nou: Toor7 (rot/root intors).
     /Toor7.elf, /Toor7-vechi.elf de la Toor7-45 se muta singure in /Toor7.elf, /Toor7-vechi.elf.
     ACTUALIZARE 1 (11 dec 2026): zanele (programele) si nucleul se schimba fara sa scoti stickul.
     De unde vin: prin retea (pagina http://IP/actualizare din telefon sau PUT /actualizare/NUME), sau puse de mana
       pe stick in PIXIPOGO/NOU/ si instalate cu "actualizeaza NUME".
     Ce se intampla cu un fisier primit (intai scris in PIXIPOGO/NOU/NUME si citit inapoi):
       - zana (ELF64 x86-64): cea veche merge in PIXIPOGO/VECHI/NUME, cea noua in PIXIPOGO/NUME, iar sarcinile care o
         rulau sunt oprite si pornite din nou (primul program il reporneste Toor7). "inapoi NUME" o pune pe cea veche.
       - nucleu (ELF cu antet multiboot): /Toor7.elf merge in /Toor7-vechi.elf, cel nou in /Toor7.elf, iar limine.conf
         e scris din nou: "Toor7 (actualizat)" implicit, "Toor7 (dinainte)" si intrarile vechi ale stickului dupa el
         (originalul ramane in limine-inainte.conf). Se vede la repornire.
     Proba nucleului nou: la prima pornire (toor7=nou pe linie + PIXIPOGO/NUCLEU.NOU) el muta implicitul pe "dinainte";
       daca merge 60 s, il muta inapoi pe el (confirmat). Daca se blocheaza dupa ce a vazut stickul, Ctrl+Alt+Del /
       resetul porneste cel dinainte, care pune nucleul vechi la loc. Daca se blocheaza foarte devreme, alegi
       "Toor7 (dinainte)" din meniul Limine (5 s).
     Pion & Claude, 11.12.2026 *)

  IMPORT SYSTEM, Out, Fat7, Plan3, Fisiere3, Panou2, Nucleu30, Nucleu33, Nucleu35, Nucleu38;

  CONST
    NQ = 8;            (* lucrari in asteptare *)
    NJ = 16;           (* randuri tinute pentru pagina *)
    BUC = 4096;        (* octeti scrisi pe stick intr-o bucata (cu lacatul pus) *)
    PROBA = 60000;     (* ms pana nucleul nou e confirmat *)
    RETEA = 1; DINNOU = 2; INAPOI = 3;

  VAR
    qFel, qA, qN: ARRAY NQ OF INTEGER; qNume: ARRAY NQ OF ARRAY 64 OF CHAR; nq: INTEGER;
    jur: ARRAY NJ OF ARRAY 120 OF CHAR; njur*: INTEGER;
    ln: ARRAY 120 OF CHAR; nl: INTEGER;
    probez, repornire, initOprit: BOOLEAN; tProba, tRepornire, fel: INTEGER;
    linie: ARRAY 200 OF CHAR;
    cA, cN: INTEGER;   (* ultimul fisier citit *)
    parola*: ARRAY 24 OF CHAR; tGresit: INTEGER;

  (* ---------- texte ---------- *)
  PROCEDURE L0; BEGIN nl := 0; ln[0] := 0X END L0;
  PROCEDURE LS(s: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) & (nl < LEN(ln) - 1) DO ln[nl] := s[i]; INC(nl); INC(i) END; ln[nl] := 0X
  END LS;
  PROCEDURE LN(v: INTEGER);
    VAR t: ARRAY 12 OF CHAR; k: INTEGER;
  BEGIN IF v < 0 THEN LS("-"); v := -v END;
    k := 0; REPEAT t[k] := CHR(ORD("0") + v MOD 10); v := v DIV 10; INC(k) UNTIL v = 0;
    WHILE (k > 0) & (nl < LEN(ln) - 1) DO DEC(k); ln[nl] := t[k]; INC(nl) END; ln[nl] := 0X
  END LN;
  PROCEDURE Noteaza;   (* pe serial si in jurnalul nucleului (Out -> Text1), si pentru pagina *)
    VAR i: INTEGER;
  BEGIN Out.String("Actualizare: "); Out.String(ln); Out.Ln;
    i := 0; WHILE (i < LEN(ln)) & (ln[i] # 0X) DO jur[njur MOD NJ][i] := ln[i]; INC(i) END; jur[njur MOD NJ][i] := 0X;
    INC(njur)
  END Noteaza;
  PROCEDURE Spune(s: ARRAY OF CHAR); BEGIN L0; LS(s); Noteaza END Spune;

  PROCEDURE Rand*(k: INTEGER): INTEGER;   (* adresa randului k din jurnal (sir C), 0 daca a iesit din fereastra *)
    VAR r: INTEGER;
  BEGIN IF (k >= 0) & (k < njur) & (njur - k <= NJ) THEN r := SYSTEM.ADR(jur[k MOD NJ][0]) ELSE r := 0 END
    RETURN r
  END Rand;

  PROCEDURE Cop(s: ARRAY OF CHAR; VAR d: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) & (i < LEN(d) - 1) DO d[i] := s[i]; INC(i) END; d[i] := 0X
  END Cop;
  PROCEDURE Ad(VAR d: ARRAY OF CHAR; s: ARRAY OF CHAR);
    VAR i, k: INTEGER;
  BEGIN k := 0; WHILE d[k] # 0X DO INC(k) END;
    i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) & (k < LEN(d) - 1) DO d[k] := s[i]; INC(k); INC(i) END; d[k] := 0X
  END Ad;
  PROCEDURE AdC(VAR d: ARRAY OF CHAR; c: CHAR);
    VAR k: INTEGER;
  BEGIN k := 0; WHILE d[k] # 0X DO INC(k) END; IF k < LEN(d) - 1 THEN d[k] := c; d[k + 1] := 0X END
  END AdC;
  PROCEDURE CopM(a: INTEGER; VAR d: ARRAY OF CHAR);   (* sir C din memorie *)
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(d) - 1) & (SYSTEM.GET8(a + i) # 0) DO d[i] := CHR(SYSTEM.GET8(a + i)); INC(i) END; d[i] := 0X
  END CopM;
  PROCEDURE Mic(c: CHAR): CHAR;
  BEGIN IF (c >= "A") & (c <= "Z") THEN c := CHR(ORD(c) + 32) END; RETURN c
  END Mic;
  PROCEDURE Egal(a, b: ARRAY OF CHAR): BOOLEAN;   (* fara majuscule *)
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(a) - 1) & (a[i] # 0X) & (Mic(a[i]) = Mic(b[i])) DO INC(i) END
    RETURN Mic(a[i]) = Mic(b[i])
  END Egal;
  PROCEDURE NumeBun(s: ARRAY OF CHAR): BOOLEAN;   (* fara dosare, fara ".." *)
    VAR i: INTEGER; ok: BOOLEAN;
  BEGIN ok := (s[0] # 0X) & (s[0] # "."); i := 0;
    WHILE (i < LEN(s)) & (s[i] # 0X) DO IF (s[i] = "/") OR (s[i] = 5CX) OR (s[i] < " ") THEN ok := FALSE END; INC(i) END
    RETURN ok
  END NumeBun;

  (* ---------- fisierele de pe stick (Fat7, cu lacatul pus pe bucati: celelalte sarcini merg intre ele) ---------- *)
  PROCEDURE Exista(cale: ARRAY OF CHAR): BOOLEAN;
    VAR h: INTEGER;
  BEGIN Plan3.Lacat; h := Fat7.Deschide(cale); IF h >= 0 THEN Fat7.Inchide(h) END; Plan3.Deschide
    RETURN h >= 0
  END Exista;

  PROCEDURE Citeste(cale: ARRAY OF CHAR): BOOLEAN;   (* tot fisierul in memorie: cA, cN (cA de eliberat) *)
    VAR h, n, i, c: INTEGER; ok: BOOLEAN;
  BEGIN cA := 0; cN := 0; ok := FALSE;
    Plan3.Lacat; h := Fat7.Deschide(cale); Plan3.Deschide;
    IF h >= 0 THEN
      n := 0; c := 0;
      WHILE c >= 0 DO Plan3.Lacat; i := 0; WHILE (i < BUC) & (c >= 0) DO c := Fat7.Citeste(h); IF c >= 0 THEN INC(n) END; INC(i) END; Plan3.Deschide END;
      Plan3.Lacat; Fat7.Inchide(h); h := Fat7.Deschide(cale); Plan3.Deschide;
      cA := Nucleu30.Aloca(n + 1);
      IF (cA # 0) & (h >= 0) THEN
        i := 0;
        WHILE i < n DO
          Plan3.Lacat; c := 0; WHILE (c < BUC) & (i < n) DO SYSTEM.PUT8(cA + i, Fat7.Citeste(h)); INC(i); INC(c) END; Plan3.Deschide
        END;
        cN := n; ok := TRUE
      END;
      IF h >= 0 THEN Plan3.Lacat; Fat7.Inchide(h); Plan3.Deschide END
    END
    RETURN ok
  END Citeste;

  PROCEDURE Scrie(cale: ARRAY OF CHAR; a, n: INTEGER): BOOLEAN;   (* scrie, apoi citeste inapoi si compara *)
    VAR h, i, c: INTEGER; ok: BOOLEAN;
  BEGIN
    Plan3.Lacat; h := Fat7.Creeaza(cale); Plan3.Deschide;
    ok := h >= 0;
    IF ok THEN
      i := 0;
      WHILE i < n DO Plan3.Lacat; c := 0; WHILE (c < BUC) & (i < n) DO Fat7.Scrie(h, SYSTEM.GET8(a + i)); INC(i); INC(c) END; Plan3.Deschide END;
      Plan3.Lacat; Fat7.Inchide(h); Plan3.Deschide;
      Plan3.Lacat; h := Fat7.Deschide(cale); Plan3.Deschide;
      ok := h >= 0; i := 0;
      WHILE ok & (i < n) DO
        Plan3.Lacat; c := 0; WHILE ok & (c < BUC) & (i < n) DO ok := Fat7.Citeste(h) = SYSTEM.GET8(a + i); INC(i); INC(c) END; Plan3.Deschide
      END;
      IF ok THEN Plan3.Lacat; ok := Fat7.Citeste(h) = -1; Plan3.Deschide END;
      IF h >= 0 THEN Plan3.Lacat; Fat7.Inchide(h); Plan3.Deschide END
    END
    RETURN ok
  END Scrie;

  PROCEDURE Copiaza(de, la: ARRAY OF CHAR): BOOLEAN;
    VAR ok: BOOLEAN;
  BEGIN ok := Citeste(de);
    IF ok THEN ok := Scrie(la, cA, cN); Nucleu30.Elibereaza(cA); cA := 0 END
    RETURN ok
  END Copiaza;

  PROCEDURE Sterge(cale: ARRAY OF CHAR);
    VAR ok: BOOLEAN;
  BEGIN Plan3.Lacat; ok := Fat7.Sterge(cale); Plan3.Deschide
  END Sterge;

  PROCEDURE Dosare;
    VAR ok: BOOLEAN;
  BEGIN Plan3.Lacat; ok := Fat7.FaDosar("PIXIPOGO"); ok := Fat7.FaDosar("PIXIPOGO/NOU"); ok := Fat7.FaDosar("PIXIPOGO/VECHI"); Plan3.Deschide
  END Dosare;

  (* ---------- ce fel de fisier ---------- *)
  PROCEDURE Elf(a, n: INTEGER): BOOLEAN;   (* ELF64, x86-64 *)
  BEGIN RETURN (n > 64) & (SYSTEM.GET8(a) = 7FH) & (SYSTEM.GET8(a + 1) = ORD("E")) & (SYSTEM.GET8(a + 2) = ORD("L"))
      & (SYSTEM.GET8(a + 3) = ORD("F")) & (SYSTEM.GET8(a + 4) = 2) & (SYSTEM.GET8(a + 18) = 3EH) & (SYSTEM.GET8(a + 19) = 0)
  END Elf;

  PROCEDURE Lo(a: INTEGER): INTEGER; BEGIN RETURN SYSTEM.GET8(a) + SYSTEM.GET8(a + 1) * 100H END Lo;

  PROCEDURE Nucleu(a, n: INTEGER): BOOLEAN;   (* antet multiboot 1 in primii 8 KB: magic + flags + suma = 0 *)
    VAR i, lo, hi: INTEGER; da: BOOLEAN;
  BEGIN da := FALSE; i := 0;
    WHILE ~da & (i + 12 <= n) & (i < 8192) DO
      IF (SYSTEM.GET8(a + i) = 02H) & (SYSTEM.GET8(a + i + 1) = 0B0H) & (SYSTEM.GET8(a + i + 2) = 0ADH) & (SYSTEM.GET8(a + i + 3) = 1BH) THEN
        lo := Lo(a + i) + Lo(a + i + 4) + Lo(a + i + 8);   (* suma pe 32 de biti, pe jumatati *)
        hi := Lo(a + i + 2) + Lo(a + i + 6) + Lo(a + i + 10) + lo DIV 10000H;
        da := (lo MOD 10000H = 0) & (hi MOD 10000H = 0)
      END;
      i := i + 4
    END
    RETURN da
  END Nucleu;

  (* ---------- limine.conf ---------- *)
  PROCEDURE Cuvintele;   (* linia de pornire, fara "tor7=..." *)
    VAR a, i, k, j: INTEGER; w: ARRAY 64 OF CHAR;
  BEGIN a := Nucleu33.Linie(); linie[0] := 0X; fel := 0; i := 0;
    WHILE (i < 190) & (SYSTEM.GET8(a + i) # 0) DO
      WHILE SYSTEM.GET8(a + i) = ORD(" ") DO INC(i) END;
      k := 0; WHILE (SYSTEM.GET8(a + i) # 0) & (SYSTEM.GET8(a + i) # ORD(" ")) DO IF k < 63 THEN w[k] := CHR(SYSTEM.GET8(a + i)); INC(k) END; INC(i) END;
      w[k] := 0X;
      IF Egal(w, "toor7=nou") OR Egal(w, "tor7=nou") THEN fel := 1
      ELSIF Egal(w, "toor7=vechi") OR Egal(w, "tor7=vechi") THEN fel := 2
      ELSIF k > 0 THEN j := 0; WHILE linie[j] # 0X DO INC(j) END; IF j > 0 THEN Ad(linie, " ") END; Ad(linie, w)
      END
    END
  END Cuvintele;

  PROCEDURE Conf(implicitNou: BOOLEAN): BOOLEAN;
    VAR b, n, i, k, d, s: INTEGER; areNou, areVechi, ok, al: BOOLEAN; t: ARRAY 2600 OF CHAR;
  BEGIN
    al := FALSE;   (* limine.conf e al nostru? daca nu (stick nou / scris de Stick1), il pastram ca "inainte" *)
    IF Citeste("limine.conf") THEN
      al := (cN > 20) & (SYSTEM.GET8(cA) = ORD("#")) & (SYSTEM.GET8(cA + 2) = ORD("T")) & (SYSTEM.GET8(cA + 3) = ORD("O"))
        & (((SYSTEM.GET8(cA + 4) = ORD("R")) & (SYSTEM.GET8(cA + 5) = ORD("7"))) OR ((SYSTEM.GET8(cA + 4) = ORD("O")) & (SYSTEM.GET8(cA + 5) = ORD("R"))));   (* "# TOR7:" sau "# TOOR7:" *)
      Nucleu30.Elibereaza(cA); cA := 0
    END;
    IF ~al OR ~Exista("limine-inainte.conf") THEN
      IF Copiaza("limine.conf", "limine-inainte.conf") THEN Spune("limine.conf de pe stick e pastrat in limine-inainte.conf") END
    END;
    areNou := Exista("Toor7.elf"); areVechi := Exista("Toor7-vechi.elf");
    IF implicitNou & areNou THEN d := 1 ELSIF areNou THEN d := 2 ELSE d := 1 END;
    t := "# TOOR7: ACTUALIZARI (scris de nucleu; cel de dinainte e in limine-inainte.conf)"; AdC(t, 0AX);
    Ad(t, "timeout: 5"); AdC(t, 0AX); Ad(t, "default_entry: "); k := 0; WHILE t[k] # 0X DO INC(k) END; t[k] := CHR(ORD("0") + d); t[k + 1] := 0X; AdC(t, 0AX);
    IF areNou THEN
      AdC(t, 0AX); Ad(t, "/Toor7 (actualizat)"); AdC(t, 0AX); Ad(t, "    protocol: multiboot1"); AdC(t, 0AX);
      Ad(t, "    path: boot():/Toor7.elf"); AdC(t, 0AX); Ad(t, "    cmdline: "); Ad(t, linie); Ad(t, " toor7=nou"); AdC(t, 0AX)
    END;
    IF areVechi THEN
      AdC(t, 0AX); Ad(t, "/Toor7 (dinainte)"); AdC(t, 0AX); Ad(t, "    protocol: multiboot1"); AdC(t, 0AX);
      Ad(t, "    path: boot():/Toor7-vechi.elf"); AdC(t, 0AX); Ad(t, "    cmdline: "); Ad(t, linie); Ad(t, " toor7=vechi"); AdC(t, 0AX)
    END;
    k := 0; WHILE t[k] # 0X DO INC(k) END;
    n := 0; b := 0;
    IF Citeste("limine-inainte.conf") THEN b := cA; n := cN END;
    i := 0; s := -1;   (* intrarile vechi: de la primul rand care incepe cu "/" *)
    WHILE (s < 0) & (i < n) DO
      IF (SYSTEM.GET8(b + i) = ORD("/")) & ((i = 0) OR (SYSTEM.GET8(b + i - 1) = 10)) THEN s := i END; INC(i)
    END;
    IF s >= 0 THEN
      t[k] := 0AX; INC(k);
      WHILE (s < n) & (k < LEN(t) - 1) DO t[k] := CHR(SYSTEM.GET8(b + s)); INC(k); INC(s) END
    END;
    t[k] := 0X;
    IF b # 0 THEN Nucleu30.Elibereaza(b); cA := 0 END;
    ok := Scrie("limine.conf", SYSTEM.ADR(t[0]), k);
    L0; LS("limine.conf: implicit intrarea "); LN(d);
    IF areNou & (d = 1) THEN LS(" (Toor7 actualizat)") ELSIF areVechi & (d = 2) THEN LS(" (Toor7 dinainte)") ELSE LS(" (prima intrare veche a stickului)") END;
    IF ~ok THEN LS(" - N-AM PUTUT SCRIE!") END;
    Noteaza
    RETURN ok
  END Conf;

  (* ---------- instalarea ---------- *)
  PROCEDURE Reporneste(nume: ARRAY OF CHAR; idInit: INTEGER);   (* sarcinile care ruleaza zana "nume" *)
    VAR id, k, i, r, f: INTEGER; pn, p: ARRAY 80 OF CHAR;
  BEGIN
    FOR id := 1 TO 63 DO
      IF Nucleu35.Program(id) & Plan3.Traieste(id) & (Plan3.Nume(id) # 0) THEN
        CopM(Plan3.Nume(id), pn);
        k := 0; WHILE (pn[k] # 0X) & (pn[k] # "@") DO p[k] := pn[k]; INC(k) END; p[k] := 0X;
        IF Egal(p, nume) THEN
          f := Panou2.Fel(id);
          IF (pn[k] = 0X) & (f = 1) THEN Ad(pn, "@jumatate") ELSIF (pn[k] = 0X) & (f = 2) THEN Ad(pn, "@sfert") ELSIF pn[k] = 0X THEN Ad(pn, "@tot") END;
          IF Plan3.Opreste(id) THEN
            L0; LS("am oprit sarcina "); LN(id); LS(" ("); LS(pn); LS(")");
            IF id = idInit THEN initOprit := TRUE; LS("; o porneste iar nucleul")
            ELSE
              i := 0; WHILE i < 200 DO Plan3.Curata; Plan3.Dormi(5); i := i + 5 END;
              r := Nucleu33.Porneste(SYSTEM.ADR(pn), 10);
              IF r >= 0 THEN LS(", pornita iar ca sarcina "); LN(r) ELSE LS(", n-a pornit iar ("); LN(r); LS(")") END
            END;
            Noteaza
          END
        END
      END
    END
  END Reporneste;

  PROCEDURE PuneZana(nume: ARRAY OF CHAR; a, n, idInit: INTEGER);
    VAR c, v: ARRAY 100 OF CHAR;
  BEGIN
    c := "PIXIPOGO/"; Ad(c, nume); v := "PIXIPOGO/VECHI/"; Ad(v, nume);
    IF Exista(c) THEN
      IF Copiaza(c, v) THEN L0; LS("cea veche e in "); LS(v); Noteaza ELSE Spune("n-am putut pastra cea veche - nu schimb nimic"); n := -1 END
    END;
    IF n >= 0 THEN
      IF Scrie(c, a, n) THEN
        L0; LS(nume); LS(": instalata ("); LN(n); LS(" octeti, verificata)"); Noteaza;
        Reporneste(nume, idInit)
      ELSE Spune("scrierea zanei pe stick n-a iesit bine; repet sau scrie 'inapoi NUME'")
      END
    END
  END PuneZana;

  PROCEDURE PuneNucleu(a, n: INTEGER);
    VAR ok: BOOLEAN; m: ARRAY 4 OF CHAR;
  BEGIN ok := TRUE;
    IF Exista("Toor7.elf") THEN
      ok := Copiaza("Toor7.elf", "Toor7-vechi.elf");
      IF ok THEN Spune("/Toor7.elf de dinainte -> /Toor7-vechi.elf") ELSE Spune("n-am putut pastra nucleul de dinainte - nu schimb nimic") END
    END;
    IF ok THEN
      IF Scrie("Toor7.elf", a, n) THEN
        L0; LS("nucleul nou e /Toor7.elf ("); LN(n); LS(" octeti, verificat)"); Noteaza;
        m := "1"; ok := Scrie("PIXIPOGO/NUCLEU.NOU", SYSTEM.ADR(m[0]), 1);
        IF Conf(TRUE) THEN Spune("reporneste ('reporneste' sau butonul din pagina) ca sa-l incerci") END
      ELSE Spune("scrierea nucleului n-a iesit bine; limine.conf ramane cum era")
      END
    END
  END PuneNucleu;

  PROCEDURE Instaleaza(nume: ARRAY OF CHAR; a, n, idInit: INTEGER);
  BEGIN
    IF Nucleu(a, n) & Elf(a, n) THEN L0; LS(nume); LS(": e un nucleu (multiboot)"); Noteaza; PuneNucleu(a, n)
    ELSIF Elf(a, n) THEN PuneZana(nume, a, n, idInit)
    ELSE L0; LS(nume); LS(": nu e ELF64 x86-64 - nu-l instalez (a ramas in PIXIPOGO/NOU/)"); Noteaza
    END
  END Instaleaza;

  PROCEDURE Inapoi(nume: ARRAY OF CHAR; idInit: INTEGER);
    VAR c, v: ARRAY 100 OF CHAR; a, n: INTEGER;
  BEGIN
    IF Egal(nume, "nucleu") THEN   (* schimba intre ele /Toor7.elf si /Toor7-vechi.elf *)
      IF Citeste("Toor7-vechi.elf") THEN
        a := cA; n := cN;
        IF Copiaza("Toor7.elf", "Toor7-vechi.elf") & Scrie("Toor7.elf", a, n) THEN
          Spune("nucleul de dinainte e iar /Toor7.elf (celalalt e in /Toor7-vechi.elf)");
          IF Conf(TRUE) THEN Spune("reporneste ca sa-l folosesti") END
        ELSE Spune("schimbul nucleelor n-a mers")
        END;
        Nucleu30.Elibereaza(a)
      ELSE Spune("nu exista /Toor7-vechi.elf")
      END
    ELSE
      c := "PIXIPOGO/"; Ad(c, nume); v := "PIXIPOGO/VECHI/"; Ad(v, nume);
      IF Citeste(v) THEN
        a := cA; n := cN;
        IF Scrie(c, a, n) THEN L0; LS(nume); LS(": e iar cea veche"); Noteaza; Reporneste(nume, idInit)
        ELSE Spune("n-am putut pune cea veche")
        END;
        Nucleu30.Elibereaza(a)
      ELSE L0; LS("nu exista "); LS(v); Noteaza
      END
    END
  END Inapoi;

  (* ---------- ce cheama ceilalti ---------- *)
  PROCEDURE Stick(): BOOLEAN;
    VAR r: BOOLEAN;
  BEGIN Plan3.Lacat; r := Fisiere3.PeStick(); Plan3.Deschide; RETURN r
  END Stick;

  PROCEDURE Pune*(fel, adrNume, a, n: INTEGER): BOOLEAN;   (* o lucrare noua (fel RETEA: a/n sunt ale noastre de acum) *)
    VAR ok: BOOLEAN;
  BEGIN Plan3.Lacat;
    ok := nq < NQ;
    IF ok THEN qFel[nq] := fel; qA[nq] := a; qN[nq] := n; CopM(adrNume, qNume[nq]); INC(nq) END;
    Plan3.Deschide
    RETURN ok
  END Pune;

  PROCEDURE PrimitRetea*(adrNume, a, n: INTEGER): BOOLEAN; BEGIN RETURN Pune(RETEA, adrNume, a, n) END PrimitRetea;
  PROCEDURE DinNou*(adrNume: INTEGER): BOOLEAN; BEGIN RETURN Pune(DINNOU, adrNume, 0, 0) END DinNou;
  PROCEDURE PuneInapoi*(adrNume: INTEGER): BOOLEAN; BEGIN RETURN Pune(INAPOI, adrNume, 0, 0) END PuneInapoi;
  PROCEDURE CereRepornire*; BEGIN repornire := TRUE; tRepornire := Plan3.Batai() END CereRepornire;
  PROCEDURE Ocupat*(): BOOLEAN; BEGIN RETURN nq > 0 END Ocupat;

  PROCEDURE InitOprit*(): BOOLEAN;   (* primul program a fost oprit pentru actualizare (o data) *)
    VAR r: BOOLEAN;
  BEGIN r := initOprit; initOprit := FALSE; RETURN r
  END InitOprit;

  PROCEDURE Lista*;   (* ce e in NOU si VECHI, pe jurnal *)
  BEGIN
    Out.String("Actualizare: PIXIPOGO/NOU:"); Out.Ln; Plan3.Lacat; Fat7.Lista("PIXIPOGO/NOU"); Plan3.Deschide;
    Out.String("Actualizare: PIXIPOGO/VECHI:"); Out.Ln; Plan3.Lacat; Fat7.Lista("PIXIPOGO/VECHI"); Plan3.Deschide;
    IF Exista("Toor7.elf") THEN Spune("/Toor7.elf exista (nucleul actualizat)") END;
    IF Exista("Toor7-vechi.elf") THEN Spune("/Toor7-vechi.elf exista (nucleul de dinainte)") END;
    IF probez THEN Spune("nucleul acesta e in proba (se confirma dupa 60 s)") END
  END Lista;

  PROCEDURE Parola;   (* PIXIPOGO/PAROLA.TXT: primul cuvant; daca lipseste, o facem *)
    VAR i, k, x: INTEGER; t: ARRAY 160 OF CHAR;
  BEGIN parola[0] := 0X;
    IF Citeste("PIXIPOGO/PAROLA.TXT") THEN
      i := 0; WHILE (i < cN) & (SYSTEM.GET8(cA + i) <= 32) DO INC(i) END;
      k := 0; WHILE (i < cN) & (SYSTEM.GET8(cA + i) > 32) & (k < LEN(parola) - 1) DO parola[k] := CHR(SYSTEM.GET8(cA + i)); INC(k); INC(i) END;
      parola[k] := 0X; Nucleu30.Elibereaza(cA); cA := 0
    END;
    IF parola[0] = 0X THEN
      x := Nucleu38.Tsc() DIV 16 MOD 1000000; IF x < 0 THEN x := -x END;
      x := (x * 7919 + Plan3.Batai() * 31) MOD 1000000; IF x < 0 THEN x := -x END;
      FOR k := 5 TO 0 BY -1 DO parola[k] := CHR(ORD("0") + x MOD 10); x := x DIV 10 END; parola[6] := 0X;
      t := ""; Ad(t, parola); AdC(t, 0DX); AdC(t, 0AX);
      Ad(t, "# parola pentru http://IP/actualizare - o poti schimba (primul cuvant din fisier)"); AdC(t, 0DX); AdC(t, 0AX);
      k := 0; WHILE t[k] # 0X DO INC(k) END;
      IF Scrie("PIXIPOGO/PAROLA.TXT", SYSTEM.ADR(t[0]), k) THEN Spune("am facut o parola noua pentru actualizari, in PIXIPOGO/PAROLA.TXT") END
    END;
    L0; LS("parola pentru actualizari prin retea: "); LS(parola); Noteaza
  END Parola;

  PROCEDURE Verifica*(adr: INTEGER): BOOLEAN;   (* parola trimisa (sir C) e buna? *)
    VAR i: INTEGER; ok: BOOLEAN;
  BEGIN
    ok := (parola[0] # 0X) & (Plan3.Batai() - tGresit > 2000);
    IF ok THEN
      i := 0; WHILE (parola[i] # 0X) & (SYSTEM.GET8(adr + i) = ORD(parola[i])) DO INC(i) END;
      ok := (parola[i] = 0X) & (SYSTEM.GET8(adr + i) = 0);
      IF ~ok THEN tGresit := Plan3.Batai(); Spune("cineva a trimis o parola gresita") END
    END
    RETURN ok
  END Verifica;

  PROCEDURE Porneste*;   (* o data, dupa ce nucleul a vazut stickul *)
  BEGIN
    Cuvintele;
    IF Stick() THEN
      Dosare; Parola;
      IF Exista("Tor7.elf") & ~Exista("Toor7.elf") THEN   (* de la Tor7-45: numele vechi *)
        IF Copiaza("Tor7.elf", "Toor7.elf") THEN Sterge("Tor7.elf"); Spune("am mutat /Tor7.elf -> /Toor7.elf") END;
        IF Exista("Tor7-vechi.elf") & Copiaza("Tor7-vechi.elf", "Toor7-vechi.elf") THEN Sterge("Tor7-vechi.elf"); Spune("am mutat /Tor7-vechi.elf -> /Toor7-vechi.elf") END;
        IF ~Exista("PIXIPOGO/NUCLEU.NOU") & Conf(TRUE) THEN END
      END;
      IF Exista("PIXIPOGO/NUCLEU.NOU") THEN
        IF fel = 1 THEN
          Spune("prima pornire a nucleului nou: implicit trece pe cel dinainte pana se confirma (60 s)");
          IF Conf(FALSE) THEN probez := TRUE; tProba := Plan3.Batai() END
        ELSE
          Spune("nucleul nou n-a ajuns la confirmare; a pornit cel dinainte");
          IF (fel = 2) & Exista("Toor7-vechi.elf") THEN
            IF Copiaza("Toor7-vechi.elf", "Toor7.elf") THEN Spune("am pus nucleul de dinainte inapoi in /Toor7.elf") END
          ELSIF fel = 0 THEN Sterge("Toor7.elf"); Spune("am scos /Toor7.elf (nu era bun)")
          END;
          Sterge("PIXIPOGO/NUCLEU.NOU");
          IF Conf(TRUE) THEN END
        END
      END
    END
  END Porneste;

  PROCEDURE Lucreaza*(idInit: INTEGER);   (* din bucla nucleului (Toor7), nu din retea *)
    VAR fl, a, n, i: INTEGER; nume, c: ARRAY 100 OF CHAR;
  BEGIN
    IF probez & (Plan3.Batai() - tProba > PROBA) THEN
      probez := FALSE;
      Sterge("PIXIPOGO/NUCLEU.NOU");
      IF Conf(TRUE) THEN Spune("nucleul nou merge de 60 s: confirmat, ramane implicit") END
    END;
    IF repornire & ~(nq > 0) & (Plan3.Batai() - tRepornire > 1000) THEN Spune("repornesc..."); Nucleu38.Reporneste END;
    IF nq > 0 THEN
      fl := qFel[0]; a := qA[0]; n := qN[0]; Cop(qNume[0], nume);
      Plan3.Lacat; FOR i := 1 TO nq - 1 DO qFel[i - 1] := qFel[i]; qA[i - 1] := qA[i]; qN[i - 1] := qN[i]; qNume[i - 1] := qNume[i] END; DEC(nq); Plan3.Deschide;
      IF ~Stick() THEN Spune("nu e stick: n-am unde pune actualizarea")
      ELSIF ~NumeBun(nume) THEN L0; LS("nume nepotrivit: '"); LS(nume); LS("'"); Noteaza
      ELSIF fl = RETEA THEN
        Dosare; c := "PIXIPOGO/NOU/"; Ad(c, nume);
        L0; LS("am primit "); LS(nume); LS(" ("); LN(n); LS(" octeti) prin retea"); Noteaza;
        IF Scrie(c, a, n) THEN Instaleaza(nume, a, n, idInit); Sterge(c)
        ELSE Spune("n-am putut scrie in PIXIPOGO/NOU/ (stick plin?)")
        END
      ELSIF fl = DINNOU THEN
        c := "PIXIPOGO/NOU/"; Ad(c, nume);
        IF Citeste(c) THEN a := cA; n := cN; Instaleaza(nume, a, n, idInit); Sterge(c)
        ELSE L0; LS("nu gasesc "); LS(c); Noteaza
        END
      ELSIF fl = INAPOI THEN Inapoi(nume, idInit); a := 0
      END;
      IF a # 0 THEN Nucleu30.Elibereaza(a) END
    END
  END Lucreaza;

BEGIN
  nq := 0; njur := 0; parola[0] := 0X; tGresit := -100000; probez := FALSE; repornire := FALSE; initOprit := FALSE; fel := 0; cA := 0
END Actualizare4.
