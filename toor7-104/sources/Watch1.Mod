MODULE Watch1;  (* WATCH 1 (22 dec 2026): the last thing the kernel did, written straight on the screen from the clock tick.
     For the real laptop, where there is no serial port: Toor7-86 froze there right after the first program started, with no
     message at all (sysret on AMD; found with this line, mended in Toor7-88). During the first 15 s, 200 times a second, the tick writes one line in the bottom right corner:
       T ms   K the task that runs   L the lock   C the step of the Cube   N the step of the network
       M turns of the kernel's loop   S the last system call
     (Toor7-89: only with "trace" on the command line, and while the kernel's own panel is shown.) If everything stops, a photo of that line says when and where. Pion & Claude *)

  IMPORT SYSTEM, Font1, KPixels, KStart;

  CONST LONG = 15000; Z = 2; LEN0 = 44;

  VAR
    call*: INTEGER;                      (* the last system call: written by sys21_entry (kernel.S) *)
    cube, net, turns: INTEGER; on: BOOLEAN;
    t: ARRAY 48 OF CHAR; n: INTEGER;

  PROCEDURE Cube*(s: INTEGER); BEGIN cube := s END Cube;
  PROCEDURE Net*(s: INTEGER); BEGIN net := s END Net;
  PROCEDURE Turn*; BEGIN INC(turns) END Turn;
  PROCEDURE Show*(yes: BOOLEAN); BEGIN on := yes END Show;

  PROCEDURE Add(c: CHAR; x: INTEGER);   (* " Cxxx" *)
    VAR d: ARRAY 12 OF CHAR; k: INTEGER;
  BEGIN
    IF n + 13 < LEN(t) THEN
      t[n] := " "; t[n + 1] := c; n := n + 2;
      IF x < 0 THEN t[n] := "-"; INC(n); x := -x END;
      k := 0; REPEAT d[k] := CHR(48 + x MOD 10); x := x DIV 10; INC(k) UNTIL (x = 0) OR (k = 10);
      WHILE k > 0 DO DEC(k); t[n] := d[k]; INC(n) END
    END
  END Add;

  PROCEDURE Beat*(ticks, task, lock: INTEGER);   (* from Sched1.Tick, interrupts off *)
    VAR i, r, k, v, c, x, y: INTEGER;
  BEGIN
    IF on & (ticks < LONG) & (ticks MOD 5 = 0) & KPixels.Screen() & (KStart.Shown() = 0) THEN
      n := 0; Add("T", ticks); Add("K", task); Add("L", lock); Add("C", cube); Add("N", net); Add("M", turns MOD 1000); Add("S", call);
      WHILE n < LEN0 DO t[n] := " "; INC(n) END;
      x := KPixels.Width() - LEN0 * 6 * Z - 8; y := KPixels.Height() - 11 * Z - 4;
      IF x > 0 THEN
        FOR i := 0 TO LEN0 - 1 DO
          FOR r := 0 TO 10 DO
            v := Font1.Row(t[i], r);
            FOR k := 0 TO 5 DO
              IF ODD(ASR(v, 5 - k)) THEN c := 0F0C448H ELSE c := 16042AH END;
              KPixels.Put(x, y + 2 * r, c); KPixels.Put(x + 1, y + 2 * r, c);
              KPixels.Put(x, y + 2 * r + 1, c); KPixels.Put(x + 1, y + 2 * r + 1, c);
              x := x + 2
            END;
            x := x - 12
          END;
          x := x + 12
        END
      END
    END
  END Beat;

END Watch1.
