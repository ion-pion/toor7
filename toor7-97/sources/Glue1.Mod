MODULE Glue1;  (* GLUE 1 (15 dec 2026): English edition of Lipici7 - the kernel's small tasks, in Oberon:
       Panels  - about 60 times a second: input, "start=" from the command line (once), the panels (Panou2)
       Cube    - Cube (Cub3) on the serial port COM2: 9P messages come and go on 0x2F8
       Net     - once Cube is ready: the network (Retea14), which does not return while the card works
       WithNet - is "cubenet" (or the older "cubretea") on the command line?
     The assembly starts them (plan19_porneste). Pion & Claude, 11.12.2026 / 15.12.2026 *)

  IMPORT SYSTEM, Out, Sched1, Cube1, Net2, Panel1, Elf4, KStart, KGlue, Watch1;

  CONST COM2 = 2F8H; MSIZE = 8192;

  VAR
    started*: BOOLEAN;    (* the kernel has drawn its first frame (or 5 s have passed): Cube and start= may begin *)
    nob: INTEGER;         (* how many things Cube has after boot *)
    rx, tx: ARRAY MSIZE DIV 4 OF INTEGER;
    name: ARRAY 64 OF CHAR;

  PROCEDURE Contains(w: ARRAY OF CHAR): BOOLEAN;   (* does the command line contain w? *)
    VAR a, i, k: INTEGER; yes: BOOLEAN;
  BEGIN a := KStart.CmdLine(); yes := FALSE; i := 0;
    WHILE ~yes & (SYSTEM.GET8(a + i) # 0) DO
      k := 0; WHILE (k < LEN(w)) & (w[k] # 0X) & (SYSTEM.GET8(a + i + k) = ORD(w[k])) DO INC(k) END;
      yes := (k = LEN(w)) OR (w[k] = 0X); INC(i)
    END
    RETURN yes
  END Contains;

  PROCEDURE WithNet*(): BOOLEAN; BEGIN RETURN Contains("cubenet") OR Contains("cubretea") END WithNet;

  PROCEDURE StartFrom(w: ARRAY OF CHAR; VAR nr: INTEGER);   (* "w NAME.ELF" on the command line (at most 8 in all) *)
    VAR a, i, k, id: INTEGER;
  BEGIN a := KStart.CmdLine(); i := 0;
    WHILE (SYSTEM.GET8(a + i) # 0) & (nr < 8) DO
      k := 0; WHILE (k < LEN(w)) & (w[k] # 0X) & (SYSTEM.GET8(a + i + k) = ORD(w[k])) DO INC(k) END;
      IF (k = LEN(w)) OR (w[k] = 0X) THEN
        i := i + k; k := 0;
        WHILE (SYSTEM.GET8(a + i) # 0) & (SYSTEM.GET8(a + i) # ORD(" ")) & (k < 63) DO name[k] := CHR(SYSTEM.GET8(a + i)); INC(k); INC(i) END;
        name[k] := 0X;
        id := Elf4.Start(SYSTEM.ADR(name[0]), 10);
        Out.String("Glue1: start="); Out.String(name); Out.String(" -> "); Out.Int(id, 0); Out.Ln;
        INC(nr)
      ELSE INC(i)
      END
    END
  END StartFrom;

  PROCEDURE StartLine;   (* "start=NAME.ELF" (the old "porneste=" too) *)
    VAR nr: INTEGER;
  BEGIN nr := 0; StartFrom(" start=", nr); StartFrom("porneste=", nr)
  END StartLine;

  PROCEDURE Panels*;
  BEGIN
    WHILE TRUE DO
      Sched1.Sleep(15);
      KGlue.Input;                      (* the kernel reads keyboard and mouse by itself *)
      IF ~started & (KGlue.HasPix() OR (Sched1.Ticks() > 5000)) THEN started := TRUE; IF Contains(" hlt") THEN Sched1.Deep END; StartLine END;
      Panel1.Step                             (* F1..F8, swipe, the cells, the fairies' frames *)
    END
  END Panels;

  PROCEDURE Send(n: INTEGER);   (* Cube's answer on COM2 *)
    VAR i, t: INTEGER;
  BEGIN
    FOR i := 0 TO n - 1 DO
      t := 100000; WHILE ~ODD(SYSTEM.IN8(COM2 + 5) DIV 32) & (t > 0) DO DEC(t) END;
      SYSTEM.OUT8(COM2, SYSTEM.GET8(SYSTEM.ADR(tx[0]) + i))
    END
  END Send;

  PROCEDURE Len(): INTEGER;   (* the message size (the first 4 bytes, little end first) *)
    VAR a: INTEGER;
  BEGIN a := SYSTEM.ADR(rx[0])
    RETURN SYSTEM.GET8(a) + SYSTEM.GET8(a + 1) * 100H + SYSTEM.GET8(a + 2) * 10000H + SYSTEM.GET8(a + 3) * 1000000H
  END Len;

  PROCEDURE HasCom2(): BOOLEAN;   (* a missing port answers 0FFH, a real one never does in its line status register.
                                     Toor7-87: we only read; 86 also wrote into register 7, where the laptop may have something else *)
  BEGIN RETURN SYSTEM.IN8(COM2 + 5) MOD 256 # 0FFH
  END HasCom2;

  PROCEDURE Serial;   (* the Cube on COM2, does not return *)
    VAR n, m, r, i, a: INTEGER; got, done: BOOLEAN;
  BEGIN
    SYSTEM.OUT8(COM2 + 1, 0); SYSTEM.OUT8(COM2 + 3, 80H); SYSTEM.OUT8(COM2, 1); SYSTEM.OUT8(COM2 + 1, 0);   (* 115200, 8N1, FIFO *)
    SYSTEM.OUT8(COM2 + 3, 3); SYSTEM.OUT8(COM2 + 2, 0C7H); SYSTEM.OUT8(COM2 + 4, 3);
    Out.String("Cube1: the Cube (Styx in 3D, written in Oberon: Cube1.Mod) listens on COM2; "); Out.Int(nob, 0); Out.String(" things in the cube"); Out.Ln;
    n := 0; a := SYSTEM.ADR(rx[0]);
    WHILE TRUE DO
      got := FALSE; done := FALSE;
      WHILE ~done & ODD(SYSTEM.IN8(COM2 + 5)) DO
        IF n < MSIZE THEN SYSTEM.PUT8(a + n, SYSTEM.IN8(COM2)); INC(n) ELSE r := SYSTEM.IN8(COM2) END;
        got := TRUE;
        IF (n >= 4) & (Len() <= n) THEN done := TRUE END
      END;
      done := FALSE;
      IF n >= 4 THEN
        m := Len();
        IF (m < 7) OR (m > MSIZE) THEN n := 0; done := TRUE
        ELSIF n >= m THEN
          Sched1.Lock;
          r := Cube1.Message(0, a, SYSTEM.ADR(tx[0]));
          IF r > 0 THEN Send(r) END;
          Sched1.Unlock;
          FOR i := m TO n - 1 DO SYSTEM.PUT8(a + i - m, SYSTEM.GET8(a + i)) END;
          n := n - m; done := TRUE
        END
      END;
      IF ~done & ~got THEN Sched1.Sleep(1) END
    END
  END Serial;

  PROCEDURE Cube*;   (* Toor7-86: without the port the task ends; before, it read 0FFH forever and never slept *)
  BEGIN
    WHILE ~started DO Sched1.Sleep(50) END;
    Watch1.Cube(1); Sched1.Lock; Cube1.Start; nob := Cube1.Things(); Sched1.Unlock;
    Watch1.Cube(2);
    IF HasCom2() THEN Watch1.Cube(3); Serial
    ELSE Out.String("Cube1: no COM2 port here; "); Out.Int(nob, 0); Out.String(" things in the cube, over the network"); Out.Ln
    END;
    Watch1.Cube(4)
  END Cube;

  PROCEDURE Net*;
  BEGIN
    WHILE ~started OR (nob = 0) DO Sched1.Sleep(50) END;
    Watch1.Net(1); Net2.Run; Watch1.Net(9);
    Out.String("Glue1: the network stopped (no card)"); Out.Ln
  END Net;

BEGIN started := FALSE; nob := 0; Watch1.Show(Contains(" trace"))
END Glue1.
