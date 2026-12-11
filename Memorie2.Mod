MODULE Memorie2;  (* MEMORIE 2 (10 dec 2026): ca Memorie1, plus Zona: zona de memorie o gasim singuri, din harta
     data de incarcator (multiboot), nu mai intrebam runtime-ul (malloc17 a disparut).
     MEMORIE 1 (10 dec 2026): memoria nucleului Tor7 (malloc / free / calloc / realloc), in Oberon.
     Pana acum, malloc din runtime-ul metal17 (C) doar inainta un indicator, iar free nu facea nimic: un program
     pornit din nou (32 MB) lua de fiecare data memorie noua. Acum memoria se si elibereaza.
     Memoria e impartita in bucati de 64 de octeti ("granule"), numerotate de la 0 (inceputul zonei libere).
     Aici se tine doar evidenta: ce bucati sunt luate si cat de lungi - lista blocurilor, in ordinea adreselor,
     cu blocurile libere vecine unite. Adresele adevarate (pana la 4 GB) le face C-ul: baza + 64 * granula.
     Pion & Claude, 10.12.2026 *)

  IMPORT SYSTEM;

  CONST NB = 16384;   (* blocuri (luate + libere) *)

  VAR
    st, ln: ARRAY NB OF INTEGER;   (* inceputul si lungimea fiecarui bloc, in granule *)
    luat: ARRAY NB OF BOOLEAN;
    nb: INTEGER;                   (* cate blocuri *)
    folosite*, total*: INTEGER;    (* granule luate / in total *)
    zPagina*, zPagini*: INTEGER;   (* zona gasita de Zona *)

  PROCEDURE Porneste*(granule: INTEGER);
  BEGIN nb := 1; st[0] := 0; ln[0] := granule; luat[0] := FALSE; folosite := 0; total := granule
  END Porneste;

  PROCEDURE Muta(de, cu: INTEGER);   (* blocurile de la "de" incolo se muta cu "cu" locuri (+1 sau -1) *)
    VAR i: INTEGER;
  BEGIN
    IF cu > 0 THEN FOR i := nb - 1 TO de BY -1 DO st[i + 1] := st[i]; ln[i + 1] := ln[i]; luat[i + 1] := luat[i] END
    ELSE FOR i := de TO nb - 1 DO st[i - 1] := st[i]; ln[i - 1] := ln[i]; luat[i - 1] := luat[i] END
    END;
    nb := nb + cu
  END Muta;

  (* n granule; intoarce prima granula, -1 daca nu e loc (primul bloc liber destul de mare) *)
  PROCEDURE Aloca*(n: INTEGER): INTEGER;
    VAR i, r: INTEGER;
  BEGIN r := -1; i := 0;
    IF n <= 0 THEN n := 1 END;
    WHILE (r < 0) & (i < nb) DO
      IF ~luat[i] & (ln[i] >= n) THEN
        IF (ln[i] > n) & (nb < NB) THEN   (* restul ramane liber, imediat dupa *)
          Muta(i + 1, 1); st[i + 1] := st[i] + n; ln[i + 1] := ln[i] - n; luat[i + 1] := FALSE; ln[i] := n
        END;
        luat[i] := TRUE; r := st[i]; folosite := folosite + ln[i]
      END;
      INC(i)
    END
    RETURN r
  END Aloca;

  PROCEDURE Cauta(g: INTEGER): INTEGER;   (* blocul care incepe la granula g, -1 = nu e *)
    VAR a, b, m, r: INTEGER;
  BEGIN a := 0; b := nb - 1; r := -1;
    WHILE (r < 0) & (a <= b) DO
      m := (a + b) DIV 2;
      IF st[m] = g THEN r := m ELSIF st[m] < g THEN a := m + 1 ELSE b := m - 1 END
    END
    RETURN r
  END Cauta;

  PROCEDURE Elibereaza*(g: INTEGER);
    VAR i: INTEGER;
  BEGIN
    i := Cauta(g);
    IF (i >= 0) & luat[i] THEN
      luat[i] := FALSE; folosite := folosite - ln[i];
      IF (i + 1 < nb) & ~luat[i + 1] THEN ln[i] := ln[i] + ln[i + 1]; Muta(i + 2, -1) END;   (* cu cel de dupa *)
      IF (i > 0) & ~luat[i - 1] THEN ln[i - 1] := ln[i - 1] + ln[i]; Muta(i + 1, -1) END     (* cu cel dinainte *)
    END
  END Elibereaza;

  PROCEDURE Marime*(g: INTEGER): INTEGER;   (* cate granule are blocul luat de la g (0 = nu e) *)
    VAR i, r: INTEGER;
  BEGIN i := Cauta(g); r := 0; IF (i >= 0) & luat[i] THEN r := ln[i] END; RETURN r
  END Marime;

  (* harta memoriei de la incarcator (multiboot 1, la adresa mb): cea mai mare zona libera, de la pagina "de"
     (sfarsitul nucleului) pana la 4 GB. Rezultatul in zPagina, zPagini (pagini de 4 KB). *)
  PROCEDURE Pag(lo, hi: INTEGER): INTEGER;   (* adresa de 64 de biti -> pagina; peste 4 GB -> 100000H *)
    VAR r: INTEGER;
  BEGIN IF hi # 0 THEN r := 100000H ELSE r := ASR(lo, 12) MOD 100000H END; RETURN r
  END Pag;

  PROCEDURE Zona*(mb, de: INTEGER);
    VAR fl, a, sf, s, f, n: INTEGER;
  BEGIN
    zPagina := 0; zPagini := 0;
    IF mb # 0 THEN
      fl := SYSTEM.GET32(mb);
      IF ODD(fl DIV 64) THEN   (* bitul 6: harta memoriei *)
        a := SYSTEM.GET32(mb + 48); sf := a + SYSTEM.GET32(mb + 44);
        WHILE a < sf DO
          IF SYSTEM.GET32(a + 20) = 1 THEN   (* memorie libera *)
            s := Pag(SYSTEM.GET32(a + 4), SYSTEM.GET32(a + 8));
            IF SYSTEM.GET32(a + 4) MOD 1000H # 0 THEN INC(s) END;   (* incepe la o pagina intreaga *)
            f := Pag(SYSTEM.GET32(a + 4), SYSTEM.GET32(a + 8)) + Pag(SYSTEM.GET32(a + 12), SYSTEM.GET32(a + 16));
            IF f > 100000H THEN f := 100000H END;
            IF s < de THEN s := de END;
            n := f - s;
            IF (s < 100000H) & (n > zPagini) THEN zPagina := s; zPagini := n END
          END;
          a := a + SYSTEM.GET32(a) + 4
        END
      END
    END
  END Zona;

  PROCEDURE Blocuri*(): INTEGER; BEGIN RETURN nb END Blocuri;

END Memorie2.
