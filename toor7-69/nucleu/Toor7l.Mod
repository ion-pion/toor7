MODULE Toor7l;  (* TOOR7 l (14 dec 2026): randul se poate edita: sageti stanga/dreapta, Home, End, Delete (cursorul
       se vede unde e); Tab completeaza numele de fisiere din dosarul curent (/PIXIPOGO) sau din calea scrisa - un singur
       nume: il scrie tot; mai multe: partea comuna, iar la al doilea Tab le arata. Tastatura3.
      TOOR7 k (14 dec 2026): terminalul mai bun - prompt-ul programului e pe acelasi rand cu ce scrii
       (Nucleu45.Prompt), istoric cu sagetile sus/jos (16 randuri), Ctrl+C opreste programele pornite de shell
       (Nucleu45.Intrerupe; la prompt: rand nou), Ctrl+D la rand gol = sfarsit, Ctrl+L curata ecranul. Tastatura2.
      TOOR7 j (14 dec 2026): CONSOLA pentru programele Linux. Daca primul program e Linux (un shell),
       ramanem pe panoul nucleului (F1) si el devine terminal: jurnalul fara secunde, randul de jos e ce scrii; cand
       programul asteapta tastatura (puntea12), Enter ii da randul (Nucleu44.Da) in loc sa-l execute nucleul.
       Literele din Litere2 (cu | si $).
      TOOR7 i (14 dec 2026): Toor7h cu Fisiere3 / Fat7 (dosare, marimi, pozitie pentru programele Linux).
     TOOR7 h (14 dec 2026): Toor7g cu Retea13.
     TOOR7 g (14 dec 2026): Toor7c cu Retea13 (legaturile zanelor stau in celulele stratului z = 5).
     TOOR7 c (11 dec 2026): Toor7b pe nucleul fara C (lipici49.s + Lipici1).
     TOOR7 b (11 dec 2026): Toor7 cu Actualizare3 (parola), Fisiere2; pe F1 se vede adresa paginii de
       actualizari si parola.
     TOOR7 (11 dec 2026): Tor7j cu numele scris cu doi O - Toor = root (radacina) intors.
     TOR7 j (11 dec 2026): ca Tor7i, cu actualizarile (Actualizare3): zanele si nucleul se schimba prin retea
       (http://IP/actualizare) sau din PIXIPOGO/NOU/; comenzi noi: actualizari, actualizeaza NUME, inapoi NUME|nucleu, reporneste.
     TOR7 i (11 dec 2026): ca Tor7h; ceasul, ecranul si tastatura pornesc din Ecran1/Ps2a + assembly (metal44).
     TOR7 g (10 dec 2026): ca Tor7f, plus memoria folosita pe F1 (Memorie2).
     TOR7 f (10 dec 2026): ca Tor7e, cu fisierele din Fisiere2 (direct pe stick, prin Fat5).
     TOR7 e (10 dec 2026): ca Tor7d, dar jurnalul de pe F1 e tot textul nucleului (Text1): mesajele
     retelei, ale lui Cub, ale programelor (apelul scrie), erorile - nu doar ce noteaza Tor7.
     TOR7 d (10 dec 2026): ca Tor7c, dar tastele vin din coada lui Tastatura1 (nu se mai pierd).
     TOR7 c (10 dec 2026): ca Tor7b, plus linia de comanda pe ecranul nucleului (F1):
       ajutor, porneste NUME.ELF[@tot|@jumatate|@sfert], opreste ID, init, arata N, sterge.
     TOR7 b (10 dec 2026): ca Tor7, plus curatenia sarcinilor terminate facuta de nucleu.
     TOR7 (10 dec 2026): nucleul. Asta e "main"-ul lui metal33: nu mai e Pixipogo legat inauntru,
     ci nucleul insusi. Porneste singur, tine minte ce se intampla si porneste primul program de pe stick
     (init=NUME.ELF pe linia Limine; altfel INIT.ELF), in inelul 3, pe un panou intreg. Daca programul cade
     sau se termina, il porneste iar (de cel mult 5 ori). Ce pui peste nucleu se hotaraste pe stick.
     Panoul 0 (F1) e ecranul nucleului: sarcinile, jurnalul. F2... sunt programele.
     Sub el: Plan3 (planificatorul), Cub2 (Cub), Retea8 (reteaua), Fat4 (stickul), toate in Oberon;
     Nucleu33 da restul (incarcatorul ELF si panourile, inca in C).
     Pion & Claude, 10.12.2026 *)

  IMPORT SYSTEM, Out, Ceas, Ecran, Litere2, Plan3, Fisiere3, Memorie2, Tastatura3, Text1, Nucleu33, Nucleu35, Nucleu38, Actualizare4, Retea14, Nucleu45;

  CONST
    MAXR = 5;            (* de cate ori se porneste din nou primul program *)
    NJ = 14;             (* randuri in jurnal *)
    FUNDAL = 120C24H; TITLU = 0F0C040H; TEXT = 0E0DCF0H; STERS = 8C84A8H; BUN = 60D090H; RAU = 0F06060H;

  VAR
    primul, numeInit: ARRAY 64 OF CHAR;
    id, porniri, tPornit, tMort, ultimaStare: INTEGER;
    aratat, renunt: BOOLEAN;
    jurnal: ARRAY NJ OF ARRAY 96 OF CHAR; nj: INTEGER;
    rand: ARRAY 96 OF CHAR; nr: INTEGER;
    W, H, tDesen: INTEGER;
    ecran: BOOLEAN;
    cmd: ARRAY 80 OF CHAR; nc, k0, tTasta: INTEGER;   (* linia de comanda *)
    murdar: BOOLEAN;
    terminal: BOOLEAN;   (* primul program e Linux: panoul nucleului e consola lui *)
    ist: ARRAY 16, 80 OF CHAR; ni, ip: INTEGER;   (* istoricul randurilor scrise; ip = cel aratat *)
    pr: ARRAY 128 OF CHAR;   (* prompt-ul programului *)
    cp: INTEGER;   (* cursorul in cmd *)
    tabAnt: BOOLEAN;   (* tasta de dinainte a fost Tab *)
    sterse, vInainte: INTEGER;   (* jurnalul se arata de la randul acesta (sterge) *)

  (* ---------- un rand de text ---------- *)
  PROCEDURE R0; BEGIN nr := 0; rand[0] := 0X END R0;

  PROCEDURE RS(s: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) & (nr < LEN(rand) - 1) DO rand[nr] := s[i]; INC(nr); INC(i) END; rand[nr] := 0X
  END RS;

  PROCEDURE RN(v: INTEGER);
    VAR t: ARRAY 12 OF CHAR; k: INTEGER;
  BEGIN IF v < 0 THEN RS("-"); v := -v END;
    k := 0; REPEAT t[k] := CHR(ORD("0") + v MOD 10); v := v DIV 10; INC(k) UNTIL v = 0;
    WHILE (k > 0) & (nr < LEN(rand) - 1) DO DEC(k); rand[nr] := t[k]; INC(nr) END; rand[nr] := 0X
  END RN;

  PROCEDURE RM(a: INTEGER);   (* un sir C din memoria nucleului *)
    VAR c: INTEGER;
  BEGIN
    IF a # 0 THEN c := SYSTEM.GET8(a);
      WHILE (c # 0) & (nr < LEN(rand) - 1) DO rand[nr] := CHR(c); INC(nr); INC(a); c := SYSTEM.GET8(a) END;
      rand[nr] := 0X
    END
  END RM;

  PROCEDURE RLa(col: INTEGER);   (* spatii pana la coloana col *)
  BEGIN WHILE nr < col DO RS(" ") END
  END RLa;

  (* ---------- jurnalul: pe ecranul nucleului si pe serial ---------- *)
  PROCEDURE Noteaza;   (* randul curent: pe serial si in jurnal (prin Text1) *)
  BEGIN Out.String("Toor7: "); Out.String(rand); Out.Ln; murdar := TRUE
  END Noteaza;

  (* ---------- linia de pornire: init=NUME.ELF ---------- *)
  PROCEDURE CitesteLinia;
    VAR a, i, c: INTEGER; w: ARRAY 6 OF CHAR; gasit: BOOLEAN;
  BEGIN
    primul := "INIT.ELF"; w := "init=";
    a := Nucleu33.Linie(); gasit := FALSE;
    IF a # 0 THEN
      c := SYSTEM.GET8(a);
      WHILE (c # 0) & ~gasit DO
        i := 0; WHILE (i < 5) & (SYSTEM.GET8(a + i) = ORD(w[i])) DO INC(i) END;
        IF i = 5 THEN
          gasit := TRUE; a := a + 5; i := 0; c := SYSTEM.GET8(a);
          WHILE (c > 32) & (i < 50) DO primul[i] := CHR(c); INC(i); INC(a); c := SYSTEM.GET8(a) END;
          primul[i] := 0X
        ELSE INC(a); c := SYSTEM.GET8(a)
        END
      END
    END
  END CitesteLinia;

  PROCEDURE ArePanou(s: ARRAY OF CHAR): BOOLEAN;   (* are deja @tot / @jumatate / @sfert? *)
    VAR i: INTEGER; r: BOOLEAN;
  BEGIN r := FALSE; i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO IF s[i] = "@" THEN r := TRUE END; INC(i) END
    RETURN r
  END ArePanou;

  PROCEDURE Copiaza(s: ARRAY OF CHAR; VAR d: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) & (i < LEN(d) - 1) DO d[i] := s[i]; INC(i) END; d[i] := 0X
  END Copiaza;

  (* ---------- primul program ---------- *)
  PROCEDURE PornesteInit;
  BEGIN
    R0; RS(primul); IF ~ArePanou(primul) THEN RS("@tot") END; Copiaza(rand, numeInit);
    id := Nucleu33.Porneste(SYSTEM.ADR(numeInit), 10); INC(porniri);
    R0;
    IF id >= 0 THEN RS("am pornit "); RS(primul); RS(" (sarcina "); RN(id); RS(", inelul 3)");
      tPornit := Plan3.Batai(); aratat := FALSE
    ELSIF id = -1 THEN RS("nu gasesc "); RS(primul); RS(" pe stick - pune-l acolo (sau init=ALT.ELF)"); renunt := TRUE
    ELSIF id = -2 THEN RS(primul); RS(" nu e un program ELF64 x86-64"); renunt := TRUE
    ELSE RS(primul); RS(": nu incape in memorie / prea multe sarcini ("); RN(id); RS(")")
    END;
    Noteaza
  END PornesteInit;

  PROCEDURE Pazeste;   (* primul program traieste? *)
    VAR acum: INTEGER;
  BEGIN acum := Plan3.Batai();
    IF (id >= 0) & ~terminal & Nucleu45.Linux(id) THEN terminal := TRUE; aratat := TRUE; murdar := TRUE END;
    IF id >= 0 THEN
      IF ~Plan3.Traieste(id) THEN
        R0; RS(primul); RS(" s-a oprit (a cazut sau s-a terminat; vezi serialul)"); Noteaza;
        id := -1; tMort := acum; Nucleu33.Arata(0)
      ELSIF ~aratat & (acum - tPornit > 2500) & (acum - tTasta > 10000) THEN   (* dupa ce a pornit, il aratam pe ecran *)
        aratat := TRUE; Nucleu33.Arata(Nucleu33.Panou(id))
      END
    ELSIF ~renunt & (acum - tMort > 2000) THEN
      IF porniri < MAXR THEN PornesteInit
      ELSE R0; RS("l-am pornit de "); RN(porniri); RS(" ori; il las oprit"); Noteaza; renunt := TRUE
      END
    END
  END Pazeste;


  (* ---------- linia de comanda ---------- *)
  PROCEDURE Cuvant(VAR p: INTEGER; VAR w: ARRAY OF CHAR);   (* urmatorul cuvant din cmd, de la p *)
    VAR i: INTEGER;
  BEGIN
    WHILE (p < nc) & (cmd[p] = " ") DO INC(p) END;
    i := 0; WHILE (p < nc) & (cmd[p] # " ") & (i < LEN(w) - 1) DO w[i] := cmd[p]; INC(i); INC(p) END; w[i] := 0X
  END Cuvant;

  PROCEDURE Numar(w: ARRAY OF CHAR): INTEGER;   (* -1 daca nu e numar *)
    VAR i, v: INTEGER;
  BEGIN i := 0; v := 0;
    IF w[0] = 0X THEN v := -1 END;
    WHILE (v >= 0) & (i < LEN(w)) & (w[i] # 0X) DO
      IF (w[i] >= "0") & (w[i] <= "9") THEN v := v * 10 + ORD(w[i]) - ORD("0") ELSE v := -1 END; INC(i)
    END
    RETURN v
  END Numar;

  PROCEDURE Egal(a, b: ARRAY OF CHAR): BOOLEAN;
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(a)) & (i < LEN(b)) & (a[i] # 0X) & (a[i] = b[i]) DO INC(i) END
    RETURN ((i = LEN(a)) OR (a[i] = 0X)) & ((i = LEN(b)) OR (b[i] = 0X))
  END Egal;

  PROCEDURE Executa;
    VAR p, k, r: INTEGER; w, a: ARRAY 64 OF CHAR; nume: ARRAY 64 OF CHAR;
  BEGIN
    p := 0; Cuvant(p, w); Cuvant(p, a);
    R0; RS("> "); RS(cmd); Noteaza;
    IF w[0] = 0X THEN (* nimic *)
    ELSIF Egal(w, "ajutor") OR Egal(w, "?") THEN
      R0; RS("porneste NUME.ELF[@tot|@jumatate|@sfert]  - un program de pe stick"); Noteaza;
      R0; RS("opreste ID  - opreste programul ID   |   init  - porneste iar primul program"); Noteaza;
      R0; RS("arata N  - panoul N (0 = nucleul)   |   sterge  - jurnalul de la zero"); Noteaza;
      R0; RS("actualizari  - ce e in PIXIPOGO/NOU si VECHI   |   actualizeaza NUME  - din PIXIPOGO/NOU/"); Noteaza;
      R0; RS("inapoi NUME  - zana veche   |   inapoi nucleu   |   reporneste   |   din telefon: http://IP/actualizare"); Noteaza
    ELSIF Egal(w, "porneste") THEN
      IF a[0] = 0X THEN R0; RS("porneste ce? (ex: porneste CUB3D.ELF@tot)"); Noteaza
      ELSE
        R0; RS(a); IF ~ArePanou(a) THEN RS("@tot") END; Copiaza(rand, nume);
        k := Nucleu33.Porneste(SYSTEM.ADR(nume), 10);
        R0;
        IF k >= 0 THEN RS("am pornit "); RS(a); RS(" (sarcina "); RN(k); RS(")")
        ELSIF k = -1 THEN RS("nu gasesc "); RS(a); RS(" pe stick")
        ELSIF k = -2 THEN RS(a); RS(" nu e un program ELF64 x86-64")
        ELSE RS(a); RS(": nu incape ("); RN(k); RS(")")
        END;
        Noteaza
      END
    ELSIF Egal(w, "opreste") THEN
      k := Numar(a); R0;
      IF k < 0 THEN RS("opreste ce? (ID-ul din lista de sarcini)")
      ELSIF ~Nucleu35.Program(k) THEN RS("sarcina "); RN(k); RS(" nu e un program (sau nu exista); nucleul nu se opreste")
      ELSIF Plan3.Opreste(k) THEN
        RS("am oprit sarcina "); RN(k);
        IF k = id THEN renunt := TRUE; id := -1; RS(" (primul program: nu-l mai pornesc; 'init' il porneste iar)") END
      ELSE RS("n-am putut opri sarcina "); RN(k)
      END;
      Noteaza
    ELSIF Egal(w, "init") THEN
      IF (id >= 0) & Plan3.Traieste(id) THEN R0; RS(primul); RS(" merge deja (sarcina "); RN(id); RS(")"); Noteaza
      ELSE renunt := FALSE; porniri := 0; PornesteInit
      END
    ELSIF Egal(w, "arata") THEN
      k := Numar(a);
      IF (k < 0) OR (k > Nucleu35.Panouri()) THEN R0; RS("panourile: 0 .. "); RN(Nucleu35.Panouri()); Noteaza
      ELSE Nucleu33.Arata(k)
      END
    ELSIF Egal(w, "sterge") THEN sterse := Text1.Randuri()
    ELSIF Egal(w, "actualizari") THEN Actualizare4.Lista
    ELSIF Egal(w, "actualizeaza") THEN
      R0;
      IF a[0] = 0X THEN RS("actualizeaza ce? (un fisier pus in PIXIPOGO/NOU/)")
      ELSIF Actualizare4.DinNou(SYSTEM.ADR(a)) THEN RS("instalez "); RS(a); RS(" din PIXIPOGO/NOU/ ...")
      ELSE RS("prea multe lucrari in asteptare")
      END;
      Noteaza
    ELSIF Egal(w, "inapoi") THEN
      R0;
      IF a[0] = 0X THEN RS("inapoi ce? (NUME.ELF sau nucleu)")
      ELSIF Actualizare4.PuneInapoi(SYSTEM.ADR(a)) THEN RS("pun inapoi "); RS(a); RS(" ...")
      ELSE RS("prea multe lucrari in asteptare")
      END;
      Noteaza
    ELSIF Egal(w, "reporneste") THEN R0; RS("repornesc..."); Noteaza; Actualizare4.CereRepornire
    ELSE R0; RS("nu stiu '"); RS(w); RS("' - scrie ajutor"); Noteaza
    END;
    r := 0; nc := 0; cmd[0] := 0X; murdar := TRUE
  END Executa;

  PROCEDURE Tine;   (* randul scris intra in istoric *)
    VAR i: INTEGER;
  BEGIN
    IF nc > 0 THEN
      IF ni = 16 THEN FOR i := 0 TO 14 DO ist[i] := ist[i + 1] END; DEC(ni) END;
      ist[ni] := cmd; INC(ni)
    END;
    ip := ni
  END Tine;

  PROCEDURE DinIstoric(k: INTEGER);
    VAR i: INTEGER;
  BEGIN
    IF (k >= 0) & (k <= ni) THEN
      ip := k; IF k = ni THEN cmd[0] := 0X ELSE cmd := ist[k] END;
      i := 0; WHILE cmd[i] # 0X DO INC(i) END; nc := i
    END
  END DinIstoric;

  PROCEDURE Pune1(c: CHAR);   (* litera c la cursor *)
    VAR i: INTEGER;
  BEGIN
    IF nc < LEN(cmd) - 1 THEN
      i := nc; WHILE i > cp DO cmd[i] := cmd[i - 1]; DEC(i) END;
      cmd[cp] := c; INC(cp); INC(nc); cmd[nc] := 0X
    END
  END Pune1;

  PROCEDURE Scoate(p: INTEGER);   (* litera de la p *)
    VAR i: INTEGER;
  BEGIN
    IF (p >= 0) & (p < nc) THEN
      FOR i := p TO nc - 1 DO cmd[i] := cmd[i + 1] END; DEC(nc); IF cp > p THEN DEC(cp) END
    END
  END Scoate;

  PROCEDURE Mic(c: CHAR): CHAR;
  BEGIN IF (c >= "A") & (c <= "Z") THEN c := CHR(ORD(c) + 32) END
    RETURN c
  END Mic;

  PROCEDURE Completeaza(arata: BOOLEAN);   (* Tab: numele de fisier de la cursor *)
    VAR ws, sl, i, j, n, k, cate, comun, sz, ds, dz: INTEGER; d, pref, nume, prim: ARRAY 100 OF CHAR; ok: BOOLEAN;
  BEGIN
    ws := cp; WHILE (ws > 0) & (cmd[ws - 1] # " ") & (cmd[ws - 1] # "|") & (cmd[ws - 1] # ">") & (cmd[ws - 1] # "<") & (cmd[ws - 1] # ";") DO DEC(ws) END;
    sl := -1; FOR i := ws TO cp - 1 DO IF cmd[i] = "/" THEN sl := i END END;
    n := 0;   (* dosarul, ca pentru Fisiere3 (de la radacina, fara / la inceput) *)
    IF (sl >= 0) & (cmd[ws] = "/") THEN i := ws + 1
    ELSE d := "PIXIPOGO"; n := 8; i := ws; IF sl >= 0 THEN d[n] := "/"; INC(n) END
    END;
    WHILE (i < sl) & (n < 98) DO d[n] := cmd[i]; INC(n); INC(i) END;
    IF (n > 0) & (d[n - 1] = "/") THEN DEC(n) END;
    d[n] := 0X;
    j := 0; FOR i := sl + 1 TO cp - 1 DO IF j < 98 THEN pref[j] := cmd[i]; INC(j) END END; pref[j] := 0X;
    IF sl < 0 THEN j := 0; FOR i := ws TO cp - 1 DO IF j < 98 THEN pref[j] := cmd[i]; INC(j) END END; pref[j] := 0X END;
    cate := 0; comun := 0; k := 0; dz := 0;
    IF arata THEN Out.String(cmd); Out.Ln END;   (* al doilea Tab: randul, apoi numele, ca in bash *)
    Plan3.Lacat;
    WHILE Fisiere3.ElementS(d, k, nume, sz, ds) DO
      i := 0; WHILE (pref[i] # 0X) & (Mic(nume[i]) = Mic(pref[i])) DO INC(i) END;
      IF pref[i] = 0X THEN   (* se potriveste *)
        IF cate = 0 THEN prim := nume; i := 0; WHILE prim[i] # 0X DO INC(i) END; comun := i; dz := ds
        ELSE i := 0; WHILE (i < comun) & (Mic(nume[i]) = Mic(prim[i])) DO INC(i) END; comun := i
        END;
        IF arata THEN Out.String(nume); IF ds = 1 THEN Out.String("/") END; Out.String("  ") END;
        INC(cate)
      END;
      INC(k)
    END;
    Plan3.Deschide;
    IF arata & (cate > 0) THEN Out.Ln END;
    IF cate > 0 THEN   (* inlocuim ce era scris cu numele adevarat (literele mari/mici ale lui), pana unde e comun *)
      i := 0; WHILE pref[i] # 0X DO INC(i) END;
      WHILE i > 0 DO Scoate(cp - 1); DEC(i) END;
      FOR i := 0 TO comun - 1 DO Pune1(prim[i]) END;
      IF cate = 1 THEN IF dz = 1 THEN Pune1("/") ELSE Pune1(" ") END END
    END
  END Completeaza;

  PROCEDURE Taste;   (* tastele vin doar cand se vede panoul nucleului *)
    VAR k: INTEGER;
  BEGIN
    k := Tastatura3.Urmatoarea();
    WHILE k >= 0 DO
      tTasta := Plan3.Batai(); murdar := TRUE;
      IF k = 9 THEN Completeaza(tabAnt)
      ELSIF ((k = 1066) OR (k = 10) OR (k = 13)) & Nucleu45.Asteapta() THEN   (* randul e al programului Linux *)
        Tine; Nucleu45.Da(SYSTEM.ADR(cmd[0]), nc); Out.String(cmd); Out.Ln; nc := 0; cmd[0] := 0X
      ELSIF (k = 1066) OR (k = 10) OR (k = 13) THEN Tine; Executa   (* Enter: 1000 + codul Android 66 *)
      ELSIF k = 3 THEN   (* Ctrl+C *)
        Out.String(cmd); Out.String("^C"); Out.Ln; nc := 0; cmd[0] := 0X; ip := ni;
        IF (Nucleu45.Intrerupe() = 0) & Nucleu45.Asteapta() THEN Nucleu45.Da(SYSTEM.ADR(cmd[0]), 0) END
      ELSIF (k = 4) & (nc = 0) & Nucleu45.Asteapta() THEN Nucleu45.Da(0, -1)   (* Ctrl+D *)
      ELSIF k = 12 THEN sterse := Text1.Randuri()   (* Ctrl+L *)
      ELSIF k = 1019 THEN DinIstoric(ip - 1)
      ELSIF k = 1020 THEN DinIstoric(ip + 1)
      ELSIF (k = 1067) OR (k = 8) THEN Scoate(cp - 1)   (* Backspace *)
      ELSIF k = 1112 THEN Scoate(cp)   (* Delete *)
      ELSIF k = 1021 THEN IF cp > 0 THEN DEC(cp) END
      ELSIF k = 1022 THEN IF cp < nc THEN INC(cp) END
      ELSIF k = 1122 THEN cp := 0
      ELSIF k = 1123 THEN cp := nc
      ELSIF k = 1111 THEN nc := 0; cmd[0] := 0X   (* Esc: linia de la zero *)
      ELSIF (k >= 32) & (k < 127) THEN Pune1(CHR(k))
      END;
      IF ~((k >= 32) & (k < 127) OR (k = 9) OR (k = 8) OR (k >= 1021) & (k <= 1022) OR (k = 1067) OR (k = 1112) OR (k = 1122) OR (k = 1123)) THEN cp := nc END;
      IF cp > nc THEN cp := nc END;
      tabAnt := k = 9;
      k := Tastatura3.Urmatoarea()
    END
  END Taste;

  (* ---------- ecranul nucleului (panoul 0) ---------- *)
  PROCEDURE NumeStare(s: INTEGER);
  BEGIN
    IF s = Plan3.GATA THEN RS("lucreaza") ELSIF s = Plan3.DOARME THEN RS("doarme")
    ELSIF s = Plan3.STERS THEN RS("terminata") ELSE RS("-")
    END
  END NumeStare;

  PROCEDURE Prefix(s, p: ARRAY OF CHAR): BOOLEAN;
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(p)) & (p[i] # 0X) & (i < LEN(s)) & (s[i] = p[i]) DO INC(i) END
    RETURN (i = LEN(p)) OR (p[i] = 0X)
  END Prefix;

  PROCEDURE Ceasul(s: ARRAY OF CHAR): BOOLEAN;   (* linia de la 10 s a planificatorului: nu o aratam *)
  BEGIN RETURN Prefix(s, "[Plan")
  END Ceasul;

  PROCEDURE FaraCeas(VAR s: ARRAY OF CHAR);   (* scoate "[Plan3 ceas: ...]" ajuns in mijlocul unui rand al terminalului *)
    VAR i, j, k: INTEGER; p: ARRAY 13 OF CHAR;
  BEGIN p := "[Plan3 ceas:"; i := 0;
    WHILE s[i] # 0X DO
      k := 0; WHILE (k < 12) & (s[i + k] = p[k]) DO INC(k) END;
      IF k = 12 THEN
        j := i; WHILE (s[j] # 0X) & (s[j] # "]") DO INC(j) END; IF s[j] = "]" THEN INC(j) END;
        k := 0; WHILE s[j + k] # 0X DO s[i + k] := s[j + k]; INC(k) END; s[i + k] := 0X
      ELSE INC(i)
      END
    END
  END FaraCeas;

  PROCEDURE Taiat(VAR s: ARRAY OF CHAR): BOOLEAN;   (* randul se termina cu "[Plan3 ceas: ...]" (scos aici) *)
    VAR i, n: INTEGER; r: BOOLEAN;
  BEGIN n := 0; WHILE s[n] # 0X DO INC(n) END;
    FaraCeas(s); i := 0; WHILE s[i] # 0X DO INC(i) END;
    r := (i < n) & (i > 0) & (s[i - 1] = " ")
    RETURN r
  END Taiat;

  PROCEDURE Deseneaza;
    VAR y, i, k, z, n, ms: INTEGER; rj: ARRAY 100 OF CHAR; lipit: BOOLEAN;
  BEGIN
    Ecran.Umple(FUNDAL);
    IF H >= 1000 THEN z := 2 ELSE z := 1 END;
    Litere2.Scrie(40, 30, "TOOR7", TITLU, 6);
    Litere2.Scrie(40 + Litere2.Latime("TOOR7 ", 6), 30 + 6 * 11 - 3 * 11, "nucleul", TEXT, 3);
    R0; RS("assembly + Oberon   |   pornit de "); RN(Plan3.Batai() DIV 1000); RS(" s   |   ");
    RN(Plan3.ComutariTot()); RS(" comutari   |   memorie: ");
    RN(Memorie2.folosite DIV 16384); RS(" MB din "); RN(Memorie2.total DIV 16384); RS(" MB");
    Litere2.Scrie(40, 110, rand, STERS, z);
    R0;
    IF Retea14.adresa[0] # 0X THEN RS("actualizari: http://"); RS(Retea14.adresa); RS("/actualizare") ELSE RS("actualizari: fara retea (doar din PIXIPOGO/NOU)") END;
    IF Actualizare4.parola[0] # 0X THEN RS("   |   parola: "); RS(Actualizare4.parola) END;
    Litere2.Scrie(40, 110 + 14 * z, rand, BUN, z);
    y := 110 + 25 * z + 24;
    IF ~terminal THEN
    Litere2.Scrie(40, y, "sarcini", TITLU, z); y := y + 14 * z;
    k := 0;
    FOR i := 0 TO 63 DO
      IF (Plan3.Stare(i) # 0) & (y < H DIV 2 + 40) THEN
        R0; RN(i); RLa(4); RM(Plan3.Nume(i)); RLa(24); NumeStare(Plan3.Stare(i)); RLa(36);
        RN(Plan3.Comutari(i)); RS(" comutari");
        IF i = id THEN RS("   <- primul program") END;
        IF (i = id) & Plan3.Traieste(i) THEN Litere2.Scrie(40, y, rand, BUN, z) ELSE Litere2.Scrie(40, y, rand, TEXT, z) END;
        y := y + 14 * z; INC(k)
      END
    END;
    y := y + 20;
    Litere2.Scrie(40, y, "jurnal", TITLU, z); y := y + 14 * z
    ELSE Litere2.Scrie(40, y, "terminal", TITLU, z); y := y + 14 * z
    END;
    k := (H - 40 - 30 * z - 20 - y) DIV (14 * z);   (* cate randuri incap *)
    i := Text1.Randuri() - 1; n := 0;
    WHILE (i >= 0) & (n < k) & (i >= Text1.Randuri() - 48) DO   (* de jos in sus: cele mai noi *)
      IF Text1.Rand(i, rj, ms) & ~Ceasul(rj) & (i >= sterse) THEN INC(n) END; DEC(i)
    END;
    INC(i); lipit := FALSE;
    WHILE i < Text1.Randuri() DO
      IF Text1.Rand(i, rj, ms) & ~Ceasul(rj) & (i >= sterse) THEN
        IF terminal & Taiat(rj) THEN   (* prompt-ul rupt de linia ceasului: il lipim de randul urmator *)
          IF ~lipit THEN R0; lipit := TRUE END; RS(rj)
        ELSE
          IF ~lipit THEN R0 END; lipit := FALSE;
          IF ~terminal THEN RS("["); RN(ms DIV 1000); RS(" s] ") ELSE FaraCeas(rj) END; RS(rj);
          IF terminal OR Prefix(rj, "Toor7: ") THEN Litere2.Scrie(40, y, rand, TEXT, z) ELSE Litere2.Scrie(40, y, rand, STERS, z) END;
          y := y + 14 * z
        END
      END;
      INC(i)
    END;
    R0;
    IF terminal & Nucleu45.Asteapta() THEN
      i := Nucleu45.Prompt(SYSTEM.ADR(pr[0]), 120); IF (i < 0) OR (i > 120) THEN i := 0 END; pr[i] := 0X; FaraCeas(pr);
      IF pr[0] = 0X THEN RS("$ ") ELSE RS(pr) END
    ELSE RS("> ")
    END;
    i := nr;   (* unde incepe cmd in rand *)
    RS(cmd);
    Litere2.Scrie(40, H - 30 - 30 * z, rand, BUN, 2 * z);
    IF ODD(Plan3.Batai() DIV 500) THEN Litere2.Scrie(40 + (i + cp) * 14 * z, H - 30 - 30 * z + 2 * z, "_", BUN, 2 * z) END;
    R0; RS("F1 nucleul   F2... programele   scrie 'ajutor' + Enter");
    Litere2.Scrie(40, H - 30, rand, STERS, 1);
    Ecran.Arata
  END Deseneaza;

BEGIN
  nj := 0; id := -1; terminal := FALSE; ni := 0; ip := 0; cp := 0; tabAnt := FALSE; tDesen := -100000; nc := 0; cmd[0] := 0X; tTasta := -100000; murdar := TRUE; porniri := 0; renunt := FALSE; tMort := -100000;
  R0; RS("Toor7 nucleul 1p - assembly + Oberon"); Noteaza;
  ecran := Ecran.Deschide();
  IF ecran THEN W := Ecran.Latime(); H := Ecran.Inaltime(); k0 := Ecran.Citeste(16) END;
  CitesteLinia;
  R0; RS("primul program: "); RS(primul); Noteaza;
  Ceas.Asteapta(300);
  Actualizare4.Porneste;
  WHILE TRUE DO
    Plan3.Curata;   (* sarcinile terminate: nu asteptam dupa idle *)
    Pazeste;
    Actualizare4.Lucreaza(id);
    IF Actualizare4.InitOprit() THEN porniri := 0; renunt := FALSE END;   (* zana noua: o pornim iar *)
    IF ecran & (Nucleu33.Vazut() = 0) THEN
      IF vInainte # 0 THEN WHILE Tastatura3.Urmatoarea() >= 0 DO END END;   (* abia am revenit pe F1: tastele vechi nu sunt ale nucleului *)
      Taste;
      IF murdar OR (Plan3.Batai() - tDesen >= 500) THEN Deseneaza; tDesen := Plan3.Batai(); murdar := FALSE END
    ELSE WHILE Tastatura3.Urmatoarea() >= 0 DO END   (* tastele altor panouri nu sunt ale nucleului *)
    END;
    vInainte := Nucleu33.Vazut();
    Ceas.Asteapta(20)
  END
END Toor7l.
