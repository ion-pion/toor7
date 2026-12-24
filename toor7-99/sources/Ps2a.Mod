MODULE Ps2a;  (* Ps2a (11 dec 2026, English 15 dec 2026): starting the keyboard controller (8042) and the PS/2 mouse,
     in Oberon. The steps:
       turn off the keyboard (ADH) and the mouse (A7H), drain what is left; read the configuration (20H) and write it
       back (60H) with interrupts on for both and translation to set 1; turn on the keyboard (AEH) and the mouse (A8H);
       keyboard: F4H (enable reporting); mouse (through D4H): F6H (defaults), F4H (enable reporting).
     The pointer starts in the middle of the screen. Pion & Claude, 11.12.2026 *)

  IMPORT SYSTEM, Out, KBase;

  VAR cfg0*, cfg1*: INTEGER;

  PROCEDURE Ready;   (* wait until the controller's input buffer is empty *)
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < 99999) & ODD(SYSTEM.IN8(64H) DIV 2) DO INC(i) END
  END Ready;

  PROCEDURE Command(c: INTEGER); BEGIN Ready; SYSTEM.OUT8(64H, c) END Command;
  PROCEDURE Data(v: INTEGER); BEGIN Ready; SYSTEM.OUT8(60H, v) END Data;

  PROCEDURE Answer(tries: INTEGER): INTEGER;   (* one byte from the controller, -1 if none comes *)
    VAR r: INTEGER;
  BEGIN r := -1;
    WHILE (r < 0) & (tries > 0) DO IF ODD(SYSTEM.IN8(64H)) THEN r := SYSTEM.IN8(60H) ELSE DEC(tries) END END
    RETURN r
  END Answer;

  PROCEDURE Drain;
    VAR i: INTEGER;
        x: INTEGER;
  BEGIN i := 64; WHILE (i > 0) & ODD(SYSTEM.IN8(64H)) DO x := SYSTEM.IN8(60H); DEC(i) END
  END Drain;

  PROCEDURE Hex(x: INTEGER);
    VAR c: ARRAY 3 OF CHAR; d: INTEGER;
  BEGIN
    IF x < 0 THEN Out.String("-1")
    ELSE d := x DIV 16 MOD 16; IF d < 10 THEN c[0] := CHR(48 + d) ELSE c[0] := CHR(87 + d) END;
      d := x MOD 16; IF d < 10 THEN c[1] := CHR(48 + d) ELSE c[1] := CHR(87 + d) END; c[2] := 0X; Out.String(c)
    END
  END Hex;

  PROCEDURE Start*;
    VAR c, r, inb: INTEGER;
  BEGIN
    SYSTEM.PUT8(KBase.AdrPs2(), 1);
    KBase.Cli;
    Command(0ADH); Command(0A7H); Drain;
    Command(20H); r := Answer(200000);
    IF r < 0 THEN cfg0 := -1; c := 47H
    ELSE cfg0 := r;   (* keep bits 2, 3, 7; turn on 0, 1 (interrupts), 6 (translation); 4, 5 low (clocks on) *)
      c := r DIV 128 * 128 + r DIV 4 MOD 4 * 4 + 43H
    END;
    Command(60H); Data(c); cfg1 := c;
    Command(0AEH); Command(0A8H);
    Data(0F4H); r := Answer(200000);   (* keyboard: enable reporting *)
    inb := KBase.AdrInbuf();
    SYSTEM.PUT32(inb + 4, KBase.Width() DIV 2); SYSTEM.PUT32(inb + 8, KBase.Height() DIV 2);
    Command(0D4H); Data(0F6H); r := Answer(100000);   (* mouse: defaults *)
    Command(0D4H); Data(0F4H); r := Answer(100000);   (* mouse: enable reporting *)
    Drain;
    Out.String("Ps2a: 8042 config "); Hex(cfg0); Out.String(" -> "); Hex(cfg1); Out.Ln
  END Start;

END Ps2a.
