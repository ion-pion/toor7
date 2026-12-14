MODULE Tastatura3;  (* TASTATURA 3 (14 dec 2026): Tastatura2 + Tab (9), Home (1122), End (1123), Delete (1112, nu mai e
     ca Backspace) - pentru terminal.
     TASTATURA 2 (14 dec 2026): Tastatura1 + Ctrl+litera = 1 .. 26 (Ctrl+C 3, Ctrl+D 4, Ctrl+L 12),
     pentru terminal.
     TASTATURA 1 (10 dec 2026): tastatura si mouse-ul PS/2, in Oberon (pana acum: intrare17,
     din runtime-ul metal17, compilat din C). Intreruperile (IRQ1, IRQ12) pun octetii in cozi (rk, rm) - asta
     ramane in runtime deocamdata; aici se citesc cozile si se completeaza "intrarea" (inbuf), ca inainte:
       [0] butonul stang, [1] x, [2] y, [3] clicuri, [15] ultima tasta, [16] cate taste
     Tastele: ASCII (cu Shift), Enter 1066, Backspace / Delete 1067, Esc 1111, sageti 1019 sus, 1020 jos,
     1021 stanga, 1022 dreapta (ca pe Android: 1000 + codul). Ctrl+Alt+Del: scrie fisierele pe stick si reporneste.
     Mouse-ul: pachete de 3 octeti; un pachet ramas neterminat 30 ms se arunca (resincronizare); miscarile mari
     se dubleaza (acceleratie simpla). Pion & Claude, 10.12.2026 *)

  IMPORT SYSTEM, Nucleu37, Nucleu38;

  VAR
    mic, mare: ARRAY 58 OF INTEGER;     (* codul de scanare (setul 1) -> ASCII, fara si cu Shift *)
    kr, mr: INTEGER;                    (* cat am citit din cozi *)
    e0, shift, ctrl, alt: BOOLEAN;
    mn, mx, my, mjos, tUltim: INTEGER;
    pk: ARRAY 3 OF INTEGER;
    inb: INTEGER;                       (* adresa intrarii (inbuf) *)
    coada: ARRAY 64 OF INTEGER; cs, cc: INTEGER;   (* toate tastele, pe rand, pentru nucleu (Urmatoarea) *)

  PROCEDURE In(k: INTEGER): INTEGER; BEGIN RETURN SYSTEM.GET32(inb + 4 * k) END In;
  PROCEDURE Pune(k, v: INTEGER); BEGIN SYSTEM.PUT32(inb + 4 * k, v) END Pune;

  PROCEDURE Tasta(cod: INTEGER);
  BEGIN Pune(15, cod); Pune(16, In(16) + 1);
    IF (cs + 1) MOD 64 # cc THEN coada[cs] := cod; cs := (cs + 1) MOD 64 END
  END Tasta;

  (* urmatoarea tasta din coada nucleului (-1 = niciuna); nu se pierde nimic daca vin mai multe deodata *)
  PROCEDURE Urmatoarea*(): INTEGER;
    VAR r: INTEGER;
  BEGIN r := -1; IF cc # cs THEN r := coada[cc]; cc := (cc + 1) MOD 64 END; RETURN r
  END Urmatoarea;

  (* octetii de la controler care n-au venit inca prin intrerupere (ca in intrare17) *)
  PROCEDURE Aduna;
    VAR i, st, b, f, w: INTEGER;
  BEGIN
    f := Nucleu38.Cli(); i := 0;
    WHILE i < 8 DO
      st := SYSTEM.IN8(64H);
      IF ~ODD(st) THEN i := 8
      ELSE
        b := SYSTEM.IN8(60H);
        IF ODD(st DIV 32) THEN   (* de la mouse *)
          w := SYSTEM.GET8(Nucleu37.AdrRmw());
          SYSTEM.PUT8(Nucleu37.AdrRm() + w, b); SYSTEM.PUT32(Nucleu38.AdrRmt() + w * 8, Nucleu38.Tsc());
          SYSTEM.PUT8(Nucleu37.AdrRmw(), (w + 1) MOD 256)
        ELSE
          w := SYSTEM.GET8(Nucleu37.AdrRkw());
          SYSTEM.PUT8(Nucleu37.AdrRk() + w, b); SYSTEM.PUT8(Nucleu37.AdrRkw(), (w + 1) MOD 256)
        END;
        INC(i)
      END
    END;
    Nucleu38.Flags(f)
  END Aduna;

  PROCEDURE Taste;
    VAR c, k, ch: INTEGER; x: BOOLEAN;
  BEGIN
    WHILE kr # SYSTEM.GET8(Nucleu37.AdrRkw()) DO
      c := SYSTEM.GET8(Nucleu37.AdrRk() + kr); kr := (kr + 1) MOD 256;
      IF c = 0E0H THEN e0 := TRUE
      ELSE
        k := c MOD 128; x := e0; e0 := FALSE;
        IF (k = 29) THEN ctrl := c < 128
        ELSIF (k = 56) THEN alt := c < 128
        ELSIF ~x & ((k = 42) OR (k = 54)) THEN shift := c < 128
        ELSIF c < 128 THEN   (* apasare; ridicarile nu conteaza *)
          IF (k = 83) & ctrl & alt THEN Nucleu38.Reporneste   (* Ctrl+Alt+Del *)
          ELSIF x THEN
            IF k = 72 THEN Tasta(1019) ELSIF k = 80 THEN Tasta(1020) ELSIF k = 75 THEN Tasta(1021)
            ELSIF k = 77 THEN Tasta(1022) ELSIF k = 28 THEN Tasta(1066) ELSIF k = 83 THEN Tasta(1112)
            ELSIF k = 71 THEN Tasta(1122) ELSIF k = 79 THEN Tasta(1123)
            END
          ELSIF k = 28 THEN Tasta(1066)
          ELSIF k = 14 THEN Tasta(1067)
          ELSIF k = 15 THEN Tasta(9)
          ELSIF k = 1 THEN Tasta(1111)
          ELSIF k <= 57 THEN
            IF shift THEN ch := mare[k] ELSE ch := mic[k] END;
            IF ctrl & (ch >= ORD("a")) & (ch <= ORD("z")) THEN Tasta(ch - 96)      (* Ctrl+A .. Ctrl+Z = 1 .. 26 *)
            ELSIF ctrl & (ch >= ORD("A")) & (ch <= ORD("Z")) THEN Tasta(ch - 64)
            ELSIF (ch >= 32) & (ch <= 126) THEN Tasta(ch)
            END
          END
        END
      END
    END
  END Taste;

  PROCEDURE Mouse;
    VAR b, t, dx, dy, k, lim, w: INTEGER;
  BEGIN
    lim := Nucleu38.TscMs() * 30;   (* 30 ms in batai de TSC (partea de jos, 32 de biti) *)
    w := SYSTEM.GET8(Nucleu37.AdrRmw());
    WHILE mr # w DO
      b := SYSTEM.GET8(Nucleu37.AdrRm() + mr); t := SYSTEM.GET32(Nucleu38.AdrRmt() + mr * 8);
      mr := (mr + 1) MOD 256;
      IF (mn > 0) & (lim > 0) & ((t - tUltim < 0) OR (t - tUltim > lim)) THEN mn := 0 END;   (* pachet vechi: il arunc *)
      tUltim := t;
      IF mn = 0 THEN
        IF b DIV 8 MOD 2 = 1 THEN IF (b DIV 64 = 0) THEN pk[0] := b; mn := 1 END END   (* primul octet: bitul 3, fara depasire *)
      ELSE
        pk[mn] := b; INC(mn);
        IF mn = 3 THEN
          mn := 0;
          dx := pk[1]; IF ODD(pk[0] DIV 16) THEN dx := dx - 256 END;
          dy := pk[2]; IF ODD(pk[0] DIV 32) THEN dy := dy - 256 END;
          k := Nucleu38.MouseK(); IF (ABS(dx) >= 7) OR (ABS(dy) >= 7) THEN k := k * 2 END;
          mx := mx + dx * k; my := my - dy * k;
          IF mx < 0 THEN mx := 0 END; IF my < 0 THEN my := 0 END;
          IF mx >= Nucleu37.Latime() THEN mx := Nucleu37.Latime() - 1 END;
          IF my >= Nucleu37.Inaltime() THEN my := Nucleu37.Inaltime() - 1 END;
          b := pk[0] MOD 2;
          IF (b = 1) & (mjos = 0) THEN Pune(3, In(3) + 1) END;   (* un clic nou *)
          mjos := b; Pune(0, b); Pune(1, mx); Pune(2, my)
        END
      END
    END
  END Mouse;

  (* chemata des (de sarcina "panouri"): ce a venit de la tastatura si mouse ajunge in intrare *)
  PROCEDURE Citeste*;
  BEGIN
    IF Nucleu38.Gata() THEN
      inb := Nucleu38.AdrInbuf();
      Aduna; Taste; Mouse
    END
  END Citeste;

  PROCEDURE Porneste*;   (* incepem de unde a ramas runtime-ul *)
  BEGIN
    inb := Nucleu38.AdrInbuf(); kr := Nucleu38.Rkr(); mr := Nucleu38.Rmr();
    mx := In(1); my := In(2); mjos := In(0)
  END Porneste;

BEGIN
    mic[1] := 27;
    mare[1] := 27;
    mic[2] := 49;
    mare[2] := 33;
    mic[3] := 50;
    mare[3] := 64;
    mic[4] := 51;
    mare[4] := 35;
    mic[5] := 52;
    mare[5] := 36;
    mic[6] := 53;
    mare[6] := 37;
    mic[7] := 54;
    mare[7] := 94;
    mic[8] := 55;
    mare[8] := 38;
    mic[9] := 56;
    mare[9] := 42;
    mic[10] := 57;
    mare[10] := 40;
    mic[11] := 48;
    mare[11] := 41;
    mic[12] := 45;
    mare[12] := 95;
    mic[13] := 61;
    mare[13] := 43;
    mic[14] := 8;
    mare[14] := 8;
    mic[15] := 9;
    mare[15] := 9;
    mic[16] := 113;
    mare[16] := 81;
    mic[17] := 119;
    mare[17] := 87;
    mic[18] := 101;
    mare[18] := 69;
    mic[19] := 114;
    mare[19] := 82;
    mic[20] := 116;
    mare[20] := 84;
    mic[21] := 121;
    mare[21] := 89;
    mic[22] := 117;
    mare[22] := 85;
    mic[23] := 105;
    mare[23] := 73;
    mic[24] := 111;
    mare[24] := 79;
    mic[25] := 112;
    mare[25] := 80;
    mic[26] := 91;
    mare[26] := 123;
    mic[27] := 93;
    mare[27] := 125;
    mic[28] := 10;
    mare[28] := 10;
    mic[30] := 97;
    mare[30] := 65;
    mic[31] := 115;
    mare[31] := 83;
    mic[32] := 100;
    mare[32] := 68;
    mic[33] := 102;
    mare[33] := 70;
    mic[34] := 103;
    mare[34] := 71;
    mic[35] := 104;
    mare[35] := 72;
    mic[36] := 106;
    mare[36] := 74;
    mic[37] := 107;
    mare[37] := 75;
    mic[38] := 108;
    mare[38] := 76;
    mic[39] := 59;
    mare[39] := 58;
    mic[40] := 39;
    mare[40] := 34;
    mic[41] := 96;
    mare[41] := 126;
    mic[43] := 92;
    mare[43] := 124;
    mic[44] := 122;
    mare[44] := 90;
    mic[45] := 120;
    mare[45] := 88;
    mic[46] := 99;
    mare[46] := 67;
    mic[47] := 118;
    mare[47] := 86;
    mic[48] := 98;
    mare[48] := 66;
    mic[49] := 110;
    mare[49] := 78;
    mic[50] := 109;
    mare[50] := 77;
    mic[51] := 44;
    mare[51] := 60;
    mic[52] := 46;
    mare[52] := 62;
    mic[53] := 47;
    mare[53] := 63;
    mic[55] := 42;
    mare[55] := 42;
    mic[57] := 32;
    mare[57] := 32
END Tastatura3.
