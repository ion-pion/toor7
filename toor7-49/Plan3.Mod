MODULE Plan3;  (* PLAN 3 (10 dec 2026): ca Plan2, plus Opreste* (linia de comanda a nucleului: opreste ID).
     PLAN 2 (10 dec 2026): ca Plan1, plus Curata* (o poate chema si nucleul, nu doar idle).
     PLAN 1 (10 dec 2026): planificatorul nucleului, scris in Oberon, pentru metal32.
     Pana acum era plan19 (C). Aici e tabelul sarcinilor si tot ce tine de el:
       ceasul (PIT la 1000 Hz pe IRQ0): Ceas e chemata direct din tim19 (assembly), cu stiva sarcinii
         care a fost intrerupta, si intoarce stiva sarcinii care continua (round-robin cu cuanta);
       Cedeaza, Dormi, Iesire, lacatul simplu (Lacat / Deschide), sarcinile noi (stiva si cadrul lor),
       sarcina "idle" (curata sarcinile terminate, apoi hlt) si "ceas" (o linie pe serial la 10 s).
     Assembly-ul (tim19, sys21) salveaza registrele; Nucleu32 da ce nu se poate scrie in Oberon:
     cli/sti/hlt/int 32 si schimbarea spatiului de memorie (CR3 si TSS.rsp0) pentru programele de inel 3.
     Stivele de kernel vin din memoria de sub 2 GB (Nucleu30.Aloca), ca adresele sa incapa in INTEGER.
     Pion & Claude, 10.12.2026 *)

  IMPORT SYSTEM, Out, Nucleu30, Nucleu32;

  CONST
    MAX = 64;
    LIBER* = 0; GATA* = 1; DOARME* = 2; STERS* = 3; NOU = 4;
    STIVA = 65536;

  VAR
    stare, rsp, trezire, cuanta, ramas, comutari, varf, stiva, nume: ARRAY MAX OF INTEGER;
    curenta, batai, nuComuta, comutariTot, adrNirq: INTEGER;
    cedare, activ: BOOLEAN;

  (* ---------- ce intreaba restul nucleului ---------- *)
  PROCEDURE Curenta*(): INTEGER; BEGIN RETURN curenta END Curenta;
  PROCEDURE Batai*(): INTEGER; BEGIN RETURN batai END Batai;   (* ms de la pornire *)
  PROCEDURE Activ*(): BOOLEAN; BEGIN RETURN activ END Activ;
  PROCEDURE Blocat*(): BOOLEAN; BEGIN RETURN nuComuta > 0 END Blocat;
  PROCEDURE ComutariTot*(): INTEGER; BEGIN RETURN comutariTot END ComutariTot;

  PROCEDURE Bun(id: INTEGER): BOOLEAN;
  BEGIN RETURN (id >= 0) & (id < MAX)
  END Bun;

  PROCEDURE Stare*(id: INTEGER): INTEGER;
    VAR r: INTEGER;
  BEGIN IF Bun(id) THEN r := stare[id] ELSE r := LIBER END; RETURN r
  END Stare;

  PROCEDURE Traieste*(id: INTEGER): BOOLEAN;
  BEGIN RETURN Bun(id) & ((stare[id] = GATA) OR (stare[id] = DOARME))
  END Traieste;

  PROCEDURE Nume*(id: INTEGER): INTEGER;   (* adresa numelui (sir C), 0 = fara nume *)
    VAR r: INTEGER;
  BEGIN IF Bun(id) THEN r := nume[id] ELSE r := 0 END; RETURN r
  END Nume;

  PROCEDURE Numeste*(id, adrNume: INTEGER);
  BEGIN IF Bun(id) THEN nume[id] := adrNume END
  END Numeste;

  PROCEDURE Comutari*(id: INTEGER): INTEGER;
    VAR r: INTEGER;
  BEGIN IF Bun(id) THEN r := comutari[id] ELSE r := 0 END; RETURN r
  END Comutari;

  PROCEDURE Varf*(id: INTEGER): INTEGER;   (* varful stivei de kernel (TSS.rsp0 pentru inelul 3) *)
  BEGIN RETURN varf[id]
  END Varf;

  PROCEDURE Cadru*(id: INTEGER): INTEGER;   (* unde e cadrul salvat al sarcinii (fxsave, apoi registrele) *)
  BEGIN RETURN rsp[id]
  END Cadru;

  (* ---------- lacatul simplu (un singur procesor): cat e pus, ceasul nu comuta ---------- *)
  PROCEDURE Lacat*;
  BEGIN INC(nuComuta)
  END Lacat;

  PROCEDURE Deschide*;
  BEGIN DEC(nuComuta)
  END Deschide;

  (* ---------- alegerea urmatoarei sarcini ---------- *)
  PROCEDURE Alege(): INTEGER;
    VAR i, j, r: INTEGER;
  BEGIN r := 1; i := 1;
    WHILE (r = 1) & (i <= MAX) DO
      j := (curenta + i) MOD MAX;
      IF j # 1 THEN   (* idle doar daca nu e nimic altceva *)
        IF (stare[j] = DOARME) & (trezire[j] - batai <= 0) THEN stare[j] := GATA END;
        IF stare[j] = GATA THEN r := j END
      END;
      INC(i)
    END
    RETURN r
  END Alege;

  (* chemata din tim19 (assembly), cu intreruperile oprite: sp = stiva sarcinii curente;
     intoarce stiva sarcinii care continua *)
  PROCEDURE Ceas*(sp: INTEGER): INTEGER;
    VAR voluntar: BOOLEAN; n, r: INTEGER;
  BEGIN
    voluntar := cedare; cedare := FALSE; r := sp;
    IF ~voluntar THEN
      INC(batai); IF adrNirq # 0 THEN SYSTEM.PUT32(adrNirq, SYSTEM.GET32(adrNirq) + 1) END;
      SYSTEM.OUT8(20H, 20H)   (* sfarsitul intreruperii, pentru PIC *)
    END;
    IF activ & (voluntar OR (nuComuta = 0)) THEN
      DEC(ramas[curenta]);
      IF voluntar OR (stare[curenta] # GATA) OR (ramas[curenta] <= 0) THEN
        rsp[curenta] := sp;
        n := Alege();
        IF n = curenta THEN ramas[n] := cuanta[n]
        ELSE
          curenta := n;
          Nucleu32.Spatiu(n, varf[n]);   (* CR3-ul programului (sau al nucleului) si TSS.rsp0 *)
          ramas[n] := cuanta[n]; INC(comutari[n]); INC(comutariTot);
          r := rsp[n]
        END
      END
    END
    RETURN r
  END Ceas;

  PROCEDURE Cedeaza*;
    VAR f: INTEGER;
  BEGIN
    IF activ THEN f := Nucleu32.Cli(); cedare := TRUE; Nucleu32.Int32; Nucleu32.Flags(f) END
  END Cedeaza;

  PROCEDURE Dormi*(ms: INTEGER);
    VAR f: INTEGER;
  BEGIN
    IF activ THEN
      f := Nucleu32.Cli();
      trezire[curenta] := batai + ms; stare[curenta] := DOARME;
      cedare := TRUE; Nucleu32.Int32; Nucleu32.Flags(f)
    END
  END Dormi;

  PROCEDURE Iesire*;   (* sarcina curenta s-a terminat; nu se mai intoarce *)
    VAR f: INTEGER;
  BEGIN
    f := Nucleu32.Cli();
    stare[curenta] := STERS; cedare := TRUE; Nucleu32.Int32;
    WHILE TRUE DO Nucleu32.Hlt END
  END Iesire;

  (* ---------- o sarcina noua ----------
     Face stiva (64 KB) si cadrul de pornire: 512 octeti pentru fxrstor (FPU/SSE curate), apoi
     r15..rax = 0, apoi rip, cs, rflags (IF pornit), rsp, ss - ce scoate tim19 cu iretq.
     loc = locul dorit (1 = idle) sau -1 = primul liber de la 2. Sarcina ramane NOUA pana la Porneste:
     intre timp nucleul ii pune rip-ul, stiva de inel 3, registrele (adrese de 64 de biti). *)
  PROCEDURE PuneQ(a, v: INTEGER);   (* 64 de biti, partea de sus 0 *)
  BEGIN SYSTEM.PUT32(a, v); SYSTEM.PUT32(a + 4, 0)
  END PuneQ;

  PROCEDURE Noua*(loc, cs, ss, adrNume, c: INTEGER): INTEGER;
    VAR id, i, st, v, p: INTEGER;
  BEGIN
    Lacat;
    id := -1;
    IF loc >= 0 THEN IF (loc < MAX) & (stare[loc] = LIBER) THEN id := loc END
    ELSE i := 2; WHILE (id < 0) & (i < MAX) DO IF stare[i] = LIBER THEN id := i END; INC(i) END
    END;
    IF id >= 0 THEN
      st := Nucleu30.Aloca(STIVA);
      IF st = 0 THEN id := -1
      ELSE
        v := (st + STIVA) DIV 16 * 16;   (* varful, aliniat la 16 *)
        p := v - 160 - 512;              (* 20 de cuvinte de 8 octeti: registrele si cadrul iretq *)
        FOR i := 0 TO 512 + 160 - 4 BY 4 DO SYSTEM.PUT32(p + i, 0) END;
        SYSTEM.PUT32(p, 037FH);          (* FCW implicit *)
        SYSTEM.PUT32(p + 24, 1F80H);     (* MXCSR implicit *)
        PuneQ(p + 512 + 15 * 8 + 8, cs);       (* rip la +632 il pune nucleul *)
        PuneQ(p + 512 + 15 * 8 + 16, 202H);    (* rflags: IF pornit *)
        PuneQ(p + 512 + 15 * 8 + 24, v);       (* rsp (pentru sarcinile de kernel) *)
        PuneQ(p + 512 + 15 * 8 + 32, ss);
        stiva[id] := st; varf[id] := v; rsp[id] := p; nume[id] := adrNume;
        IF c > 0 THEN cuanta[id] := c ELSE cuanta[id] := 10 END;
        ramas[id] := cuanta[id]; comutari[id] := 0; trezire[id] := 0;
        stare[id] := NOU
      END
    END;
    Deschide
    RETURN id
  END Noua;

  PROCEDURE Porneste*(id: INTEGER);   (* cadrul e gata: sarcina poate primi procesorul *)
  BEGIN IF Bun(id) & (stare[id] = NOU) THEN stare[id] := GATA END
  END Porneste;

  PROCEDURE Renunta*(id: INTEGER);   (* sarcina NOUA nu mai porneste *)
  BEGIN
    IF Bun(id) & (stare[id] = NOU) THEN
      Lacat; Nucleu30.Elibereaza(stiva[id]); stiva[id] := 0; stare[id] := LIBER; Deschide
    END
  END Renunta;

  (* ---------- curatenia: sarcinile terminate (memoria, stiva, fisierele) ---------- *)
  PROCEDURE Curata*;
    VAR i: INTEGER;
  BEGIN
    FOR i := 2 TO MAX - 1 DO
      IF (stare[i] = STERS) & (i # curenta) THEN
        Lacat;
        Nucleu30.Elibereaza(stiva[i]); stiva[i] := 0;
        Nucleu32.Curata(i);   (* memoria programului, fisierele lui, fid-urile din Cub *)
        stare[i] := LIBER;
        Deschide
      END
    END
  END Curata;

  (* o sarcina care nu ruleaza acum e oprita; curatenia (Curata) ii elibereaza memoria *)
  PROCEDURE Opreste*(id: INTEGER): BOOLEAN;
    VAR ok: BOOLEAN;
  BEGIN
    Lacat;
    ok := (id >= 2) & (id < MAX) & (id # curenta) & ((stare[id] = GATA) OR (stare[id] = DOARME));
    IF ok THEN stare[id] := STERS END;
    Deschide
    RETURN ok
  END Opreste;

  (* ---------- idle: curata, apoi asteapta urmatoarea intrerupere ---------- *)
  PROCEDURE Idle*;
  BEGIN
    WHILE TRUE DO Curata; Nucleu32.Hlt END
  END Idle;

  (* ---------- ceasul de fundal: o linie pe serial la 10 s ---------- *)
  PROCEDURE CeasDeFundal*;
    VAR i, vii: INTEGER;
  BEGIN
    WHILE TRUE DO
      Dormi(10000);
      vii := 0; FOR i := 0 TO MAX - 1 DO IF Traieste(i) THEN INC(vii) END END;
      Lacat;
      Out.String("[Plan3 ceas: "); Out.Int(batai DIV 1000, 0); Out.String(" s, ");
      Out.Int(comutariTot, 0); Out.String(" comutari, "); Out.Int(vii, 0); Out.String(" sarcini]"); Out.Ln;
      Deschide
    END
  END CeasDeFundal;

  (* ---------- pornirea: sarcina 0 e cea care ruleaza acum (main / Pixipogo) ---------- *)
  PROCEDURE PornesteCeasul*(adrNume0, nirq: INTEGER);
  BEGIN
    adrNirq := nirq;
    stare[0] := GATA; nume[0] := adrNume0; cuanta[0] := 10; ramas[0] := 10; curenta := 0;
    SYSTEM.OUT8(43H, 34H);                  (* PIT canal 0, modul 2 *)
    SYSTEM.OUT8(40H, 1193 MOD 256);         (* 1193182 / 1193 = ~1000 Hz *)
    SYSTEM.OUT8(40H, 1193 DIV 256);
    activ := TRUE;
    SYSTEM.OUT8(21H, SYSTEM.IN8(21H) DIV 2 * 2)   (* deschid IRQ0 *)
  END PornesteCeasul;

  PROCEDURE OpresteCeasul*;
  BEGIN SYSTEM.OUT8(21H, SYSTEM.IN8(21H) DIV 2 * 2 + 1); activ := FALSE
  END OpresteCeasul;

END Plan3.
