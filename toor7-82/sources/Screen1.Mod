MODULE Screen1;  (* SCREEN 1 (15 dec 2026): English edition of Ecran1 - what open(".fb") does - starting the screen
     and the input - in Oberon.
     The first time: the graphics screen (KBase.Video), its "write-combining" memory, keyboard and mouse (Ps2a),
     the interrupts; then the clock (TSC) and the frame header (width, height). Returns 3 (the ".fb" descriptor)
     or -1 if there is no screen. Pion & Claude, 11.12.2026 / 15.12.2026 *)

  IMPORT SYSTEM, KBase, Ps2a;

  PROCEDURE Start*(): INTEGER;
    VAR r, h: INTEGER;
  BEGIN r := 3;
    IF SYSTEM.GET8(KBase.AdrActive()) = 0 THEN
      IF ~KBase.Video() THEN r := -1
      ELSE SYSTEM.PUT8(KBase.AdrActive(), 1); KBase.Wc;
        IF SYSTEM.GET8(KBase.AdrPs2()) = 0 THEN Ps2a.Start; KBase.Interrupts END;
        KBase.Calibrate;
        h := KBase.AdrFbhdr();
        SYSTEM.PUT32(h + 4, KBase.Width()); SYSTEM.PUT32(h + 8, KBase.Height());
        SYSTEM.PUT32(h + 12, 0); SYSTEM.PUT32(h + 16, 1); SYSTEM.PUT32(h + 20, 0)
      END
    END
    RETURN r
  END Start;

END Screen1.
