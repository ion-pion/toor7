MODULE Elf3;  (* ELF 3 (14 dec 2026): pentru execve (puntea11): Argumente(adr, n, argc, envc) pune argv si env pe care
     le primeste urmatorul program Linux pornit (in loc de nume + NUME.ARG). Mediul implicit are acum si
     PATH=/PIXIPOGO si HOME=/PIXIPOGO (un shell gaseste programele de pe stick). Pana la 78 de siruri, ~1180 de octeti.
     Un program Linux primeste 64 MB pentru brk + mmap (era 256 MB): un shell cu o teava de 4 programe incape si in 1 GB.
   ELF 2 (14 dec 2026): si programe LINUX. Un ELF static-pie de Linux (x86-64, ET_DYN, fara interpretor:
     musl-gcc -static-pie, Rust/Zig/Go static-pie) se incarca la 512 GB ca orice zana, primeste stiva de pornire a lui
     Linux (argc, argv - numele si cuvintele din NUME.ARG, daca exista -, env, auxv: AT_PHDR AT_PHENT AT_PHNUM AT_PAGESZ AT_ENTRY AT_RANDOM) si e marcat "vorbeste Linux":
     apelurile lui de sistem le traduce puntea7 (assembly) in apelurile Toor7 (fisiere, ecran, timp, celulele de retea).
     Programul se reaseaza singur (static-pie), nu trebuie sa stie de Toor7.
   ELF 1, Toor7-55 (14 dec 2026): memoria programului dupa cat ii trebuie - segmentele + 32 MB de heap +
     1 MB de stiva, rotunjit la 2 MB, intre 32 MB si 768 MB (Pixipogo are ~190 MB de tablouri). Inainte: mereu 32 MB.
   ELF 1 (10 dec 2026): incarcatorul de programe al nucleului Tor7, in Oberon (pana acum: sarcina22_fisier, C).
     Citeste NUME.ELF de pe stick, verifica: ELF64, x86-64, executabil, legat la 512 GB (0x8000000000), segmentele
     incap in cei 32 MB ai programului (ultimul MB e stiva); copiaza segmentele PT_LOAD si porneste programul in inelul 3.
     Porneste("NUME.ELF@tot" / "@jumatate" / "@sfert", cuanta) -> id-ul sarcinii, sau:
       -1 nu exista fisierul, -2 nu e ELF bun, -3 segment in afara memoriei, -4 fara memorie / sarcini.
     Adresele de 64 de biti nu intra in INTEGER: lucram cu deplasari fata de 512 GB (partea de sus trebuie sa fie 80H).
     Pion & Claude, 10.12.2026 *)

  IMPORT SYSTEM, Fisier, Plan3, Nucleu30, Nucleu36, Nucleu43;

  CONST
    MARIME = 2000000H;   (* 32 MB, cel putin *)
    MAXIM = 30000000H;   (* 768 MB, cel mult (sub 513 GB, unde e ecranul zanei) *)
    HEAP = 2000000H;     (* 32 MB de heap peste segmente *)
    HEAPL = 4000000H;    (* 64 MB pentru un program Linux *)
    STIVA = 100000H;     (* 1 MB *)
    SUS = 80H;           (* 0x8000000000 = 80H * 2^32 *)

  VAR nume: ARRAY 64 OF ARRAY 64 OF CHAR;   (* numele sarcinilor pornite de aici (fara @...) *)
    aB: ARRAY 1700 OF CHAR; aL, aC: INTEGER;   (* argumentele de la execve: siruri cu 0 la capat, primele aC sunt argv *)

  PROCEDURE Argumente*(adr, n, argc: INTEGER);   (* adr in nucleu; le foloseste urmatorul program Linux pornit *)
    VAR i: INTEGER;
  BEGIN
    IF n > LEN(aB) THEN n := LEN(aB) END;
    FOR i := 0 TO n - 1 DO aB[i] := CHR(SYSTEM.GET8(adr + i)) END;
    aL := n; aC := argc
  END Argumente;

  PROCEDURE PuneSir(VAR st: ARRAY OF CHAR; VAR sp: INTEGER; s: ARRAY OF CHAR): INTEGER;   (* locul sirului *)
    VAR i, r: INTEGER;
  BEGIN r := sp; i := 0; WHILE s[i] # 0X DO st[sp] := s[i]; INC(sp); INC(i) END; st[sp] := 0X; INC(sp)
    RETURN r
  END PuneSir;

  PROCEDURE G(a: INTEGER): INTEGER;
  BEGIN RETURN SYSTEM.GET8(a)
  END G;

  PROCEDURE GL(a, k: INTEGER): INTEGER;   (* k octeti, cel mai mic primul *)
    VAR v, i: INTEGER;
  BEGIN v := 0; FOR i := k - 1 TO 0 BY -1 DO v := LSL(v, 8) + G(a + i) END; RETURN v
  END GL;

  (* un numar de 64 de biti care trebuie sa fie mic (partea de sus 0, partea de jos 0 .. 2^31) *)
  PROCEDURE Mic(a: INTEGER; VAR v: INTEGER): BOOLEAN;
  BEGIN v := GL(a, 4); RETURN (GL(a + 4, 4) = 0) & (v >= 0)
  END Mic;

  (* o adresa din program: 512 GB + v, cu v in [0, MARIME] *)
  PROCEDURE Adresa(a: INTEGER; VAR v: INTEGER): BOOLEAN;
  BEGIN v := GL(a, 4); RETURN (GL(a + 4, 4) = SUS) & (v >= 0) & (v <= MARIME)
  END Adresa;

  (* tot fisierul, in memoria de sub 2 GB; n = lungimea. Intai il numar, apoi il citesc (fara bucati dublate).
     Intoarce adresa, 0 daca nu e memorie (n = -1) sau nu exista fisierul (n = -2). *)
  PROCEDURE Citeste(nm: ARRAY OF CHAR; VAR n: INTEGER): INTEGER;
    VAR f, c, b, k: INTEGER;
  BEGIN
    n := 0; b := 0;
    Plan3.Lacat;
    f := Fisier.Deschide(nm);
    IF f >= 0 THEN
      WHILE Fisier.Citeste(f) >= 0 DO INC(n) END;
      Fisier.Gata(f);
      b := Nucleu30.Aloca(n + 16);
      IF b # 0 THEN
        f := Fisier.Deschide(nm); k := 0;
        IF f >= 0 THEN
          c := Fisier.Citeste(f);
          WHILE (c >= 0) & (k < n) DO SYSTEM.PUT8(b + k, c); INC(k); c := Fisier.Citeste(f) END;
          Fisier.Gata(f)
        END;
        n := k
      ELSE n := -1
      END
    ELSE n := -2
    END;
    Plan3.Deschide
    RETURN b
  END Citeste;

  PROCEDURE Adr(a: INTEGER; VAR v: INTEGER; linux: BOOLEAN): BOOLEAN;   (* Linux static-pie: adrese de la 0 *)
    VAR r: BOOLEAN;
  BEGIN IF linux THEN r := Mic(a, v) & (v <= MAXIM) ELSE r := Adresa(a, v) END
    RETURN r
  END Adr;

  PROCEDURE P64(a, v: INTEGER);   (* un cuvant de 64 de biti mic (< 2^31) *)
  BEGIN SYSTEM.PUT32(a, v); SYSTEM.PUT32(a + 4, 0)
  END P64;

  PROCEDURE PA(a, v: INTEGER);   (* o adresa din program: 512 GB + v *)
  BEGIN SYSTEM.PUT32(a, v); SYSTEM.PUT32(a + 4, SUS)
  END PA;

  PROCEDURE StivaLinux(s, mar, intrare, phAdr, nph: INTEGER; nm: ARRAY OF CHAR): INTEGER;   (* stiva de pornire; intoarce locul ei *)
    CONST S0 = 768; S1 = 1950;   (* sirurile; sub S0: argc, argv, envp, auxv *)
    VAR t, k, i, c, x, na, ne, sp, f, j, q, m: INTEGER; st: ARRAY 4096 OF CHAR; an: ARRAY 64 OF CHAR; arg: ARRAY 80 OF INTEGER; cuv: BOOLEAN;
  BEGIN
    t := mar - 8192; k := SYSTEM.ADR(st[0]);
    FOR i := 0 TO 4095 DO st[i] := 0X END;
    sp := S0; na := 0; ne := 0;
    IF aC > 0 THEN   (* execve: argv, apoi env *)
      q := 0; m := 0;
      WHILE (q < aL) & (na + ne < 78) DO
        i := q; WHILE (i < aL) & (aB[i] # 0X) DO INC(i) END;
        IF sp + i - q + 1 <= S1 THEN
          arg[na + ne] := sp; j := q; WHILE j < i DO st[sp] := aB[j]; INC(sp); INC(j) END; st[sp] := 0X; INC(sp);
          IF m < aC THEN INC(na) ELSE INC(ne) END;
          q := i + 1
        ELSIF m < aC THEN q := aL   (* un argument nu mai incape: ne oprim *)
        ELSE q := i + 1             (* o variabila de mediu nu mai incape: o sarim *)
        END;
        INC(m)
      END;
      aC := 0
    ELSE   (* argv[0] = numele, apoi cuvintele din NUME.ARG *)
      arg[0] := PuneSir(st, sp, nm); na := 1;
      i := 0; WHILE (nm[i] # 0X) & (i < 59) DO an[i] := nm[i]; INC(i) END; an[i] := 0X;
      IF (i > 4) & (an[i - 4] = ".") THEN an[i - 3] := "A"; an[i - 2] := "R"; an[i - 1] := "G" END;
      f := Fisier.Deschide(an);
      IF f >= 0 THEN
        cuv := FALSE; c := Fisier.Citeste(f);
        WHILE (c >= 0) & (sp < S1 - 2) DO
          IF c > 32 THEN
            IF ~cuv & (na < 40) THEN arg[na] := sp; INC(na); cuv := TRUE END;
            IF cuv THEN st[sp] := CHR(c); INC(sp) END
          ELSIF cuv THEN st[sp] := 0X; INC(sp); cuv := FALSE
          END;
          c := Fisier.Citeste(f)
        END;
        IF cuv THEN st[sp] := 0X; INC(sp) END;
        Fisier.Gata(f)
      END;
      arg[na] := PuneSir(st, sp, "TOOR7=1"); arg[na + 1] := PuneSir(st, sp, "PATH=/PIXIPOGO"); arg[na + 2] := PuneSir(st, sp, "HOME=/PIXIPOGO");
      ne := 3
    END;
    P64(k, na); FOR j := 0 TO na - 1 DO PA(k + 8 + 8 * j, t + arg[j]) END; P64(k + 8 + 8 * na, 0);
    x := k + 16 + 8 * na;
    FOR j := 0 TO ne - 1 DO PA(x + 8 * j, t + arg[na + j]) END; P64(x + 8 * ne, 0);
    x := x + 8 * ne + 8;
    P64(x, 3); PA(x + 8, phAdr); P64(x + 16, 4); P64(x + 24, 56); P64(x + 32, 5); P64(x + 40, nph);
    P64(x + 48, 6); P64(x + 56, 4096); P64(x + 64, 9); PA(x + 72, intrare); P64(x + 80, 25); PA(x + 88, t + 2048);
    P64(x + 96, 0); P64(x + 104, 0);   (* AT_NULL *)
    x := Plan3.Curenta() * 7919 + intrare;   (* AT_RANDOM: 16 octeti (canarul lui musl) *)
    FOR i := 0 TO 15 DO x := (x * 1103515245 + 12345) MOD 2147483647; IF x < 0 THEN x := -x END; st[2048 + i] := CHR(x MOD 256) END;
    Nucleu36.InSpatiu(s, t, k, 4096)   (* de la t + 3072: ciorna puntii *)
    RETURN t
  END StivaLinux;

  PROCEDURE Incarca(nm: ARRAY OF CHAR; adrNume, cuanta: INTEGER): INTEGER;
    VAR b, n, r, intrare, ph, nph, mph, i, p, off, va, fs, ms, sf, s, mar, phAdr, t: INTEGER; bun, linux: BOOLEAN;
  BEGIN
    b := Citeste(nm, n);
    IF n = -2 THEN r := -1
    ELSIF b = 0 THEN r := -4
    ELSE
      linux := (n >= 64) & (GL(b + 16, 2) = 3);   (* ET_DYN: static-pie de Linux *)
      r := -2; bun := (n >= 64) & (G(b) = 7FH) & (G(b + 1) = ORD("E")) & (G(b + 2) = ORD("L")) & (G(b + 3) = ORD("F")) & (G(b + 4) = 2)
        & ((GL(b + 16, 2) = 2) OR linux) & (GL(b + 18, 2) = 62) & Adr(b + 24, intrare, linux) & Mic(b + 32, ph);
      IF bun THEN
        mph := GL(b + 54, 2); nph := GL(b + 56, 2);
        bun := (mph >= 56) & (ph + nph * mph <= n)
      END;
      IF bun THEN   (* intai verific tot *)
        r := -3; sf := 0; i := 0; phAdr := -1;
        WHILE bun & (i < nph) DO
          p := b + ph + i * mph;
          IF GL(p, 4) = 1 THEN   (* PT_LOAD *)
            bun := Mic(p + 8, off) & Adr(p + 16, va, linux) & Mic(p + 32, fs) & Mic(p + 40, ms)
              & (fs <= ms) & (off + fs <= n) & (va + ms <= MAXIM - HEAPL - STIVA);
            IF bun & (va + ms > sf) THEN sf := va + ms END;
            IF bun & (phAdr < 0) & (off <= ph) & (ph < off + fs) THEN phAdr := va + ph - off END
          ELSIF GL(p, 4) = 3 THEN bun := FALSE   (* PT_INTERP: are nevoie de ld.so, nu e static *)
          END;
          INC(i)
        END;
        IF linux & (phAdr < 0) THEN bun := FALSE END;
        bun := bun & (intrare < sf)
      END;
      IF bun THEN
        IF linux THEN mar := (sf + HEAPL + STIVA + 1FFFFFH) DIV 200000H * 200000H   (* programele Linux: 256 MB de brk + mmap *)
        ELSE mar := (sf + HEAP + STIVA + 1FFFFFH) DIV 200000H * 200000H
        END;
        IF mar < MARIME THEN mar := MARIME END;
        r := -4; s := Nucleu36.Spatiu(mar);
        IF s >= 0 THEN
          FOR i := 0 TO nph - 1 DO
            p := b + ph + i * mph;
            IF GL(p, 4) = 1 THEN
              off := GL(p + 8, 4); va := GL(p + 16, 4); fs := GL(p + 32, 4);
              Nucleu36.InSpatiu(s, va, b + off, fs)   (* restul (bss) e deja 0 *)
            END
          END;
          IF linux THEN
            t := StivaLinux(s, mar, intrare, phAdr, nph, nm);
            r := Nucleu43.Creeaza2(s, intrare, t, adrNume, cuanta);
            IF r >= 0 THEN Nucleu43.Linux(r, (sf + 4095) DIV 4096 * 4096, mar - STIVA) END
          ELSE
            r := Nucleu36.Creeaza(s, intrare, (sf + 4095) DIV 4096 * 4096, adrNume, cuanta);
            IF r >= 0 THEN Nucleu43.Linux(r, -1, 0) END   (* o zana Toor7 (poate pe locul unui program Linux vechi) *)
          END;
          IF r < 0 THEN Nucleu36.Elibereaza(s); r := -4 END
        END
      END;
      Plan3.Lacat; Nucleu30.Elibereaza(b); Plan3.Deschide
    END
    RETURN r
  END Incarca;

  (* "NUME.ELF@tot" -> zana pe un panou intreg (sau @jumatate, @sfert) *)
  PROCEDURE Porneste*(adrNume, cuanta: INTEGER): INTEGER;
    VAR nm: ARRAY 64 OF CHAR; i, c, fel, id, j: INTEGER;
  BEGIN
    i := 0; c := G(adrNume);
    WHILE (c # 0) & (c # ORD("@")) & (i < 63) DO nm[i] := CHR(c); INC(i); c := G(adrNume + i) END; nm[i] := 0X;
    fel := 0;
    IF c = ORD("@") THEN
      c := G(adrNume + i + 1);
      IF c = ORD("j") THEN fel := 1 ELSIF c = ORD("s") THEN fel := 2 END
    END;
    Plan3.Lacat;   (* zana nu porneste pana nu stie ce celula vrea *)
    id := Incarca(nm, adrNume, cuanta);
    IF (id >= 0) & (id < 64) THEN
      FOR j := 0 TO 63 DO nume[id][j] := nm[j] END;
      Plan3.Numeste(id, SYSTEM.ADR(nume[id]));
      Nucleu36.Fel(id, fel)
    END;
    Plan3.Deschide
    RETURN id
  END Porneste;

END Elf3.
