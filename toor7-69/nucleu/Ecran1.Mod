MODULE Ecran1;  (* Ecran 1 (11 dec 2026): ce face open(".fb") - pornirea ecranului si a intrarii - in Oberon.
     Prima data: ecranul grafic (Nucleu39.Video), memoria lui "write-combining", tastatura si mouse-ul (Ps2a),
     intreruperile; apoi ceasul (TSC) si antetul cadrului (latimea, inaltimea). Intoarce 3 (descriptorul ".fb")
     sau -1 daca nu exista ecran. Pion & Claude, 11.12.2026 *)

  IMPORT SYSTEM, Nucleu39, Ps2a;

  PROCEDURE Porneste*(): INTEGER;
    VAR r, h: INTEGER;
  BEGIN r := 3;
    IF SYSTEM.GET8(Nucleu39.AdrActiv()) = 0 THEN
      IF ~Nucleu39.Video() THEN r := -1
      ELSE SYSTEM.PUT8(Nucleu39.AdrActiv(), 1); Nucleu39.Wc;
        IF SYSTEM.GET8(Nucleu39.AdrPs2()) = 0 THEN Ps2a.Porneste; Nucleu39.Intreruperi END;
        Nucleu39.Calibreaza;
        h := Nucleu39.AdrFbhdr();
        SYSTEM.PUT32(h + 4, Nucleu39.Latime()); SYSTEM.PUT32(h + 8, Nucleu39.Inaltime());
        SYSTEM.PUT32(h + 12, 0); SYSTEM.PUT32(h + 16, 1); SYSTEM.PUT32(h + 20, 0)
      END
    END
    RETURN r
  END Porneste;

END Ecran1.
