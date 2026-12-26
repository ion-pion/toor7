MODULE Twin1;  (* TWIN 1 (26 Dec 2026, Toor7-103): the second processor of the computer.
     Until now Toor7 used one, whatever the computer had. Films need more: so a program may give a piece of its work to the second processor and go on with
     the rest itself (Avc2: one reads the film, the other makes the pictures). It works in the memory of that program, in ring 3, with a stack of its own;
     it may not call the system: any call means "done". Toor7 itself, its tasks and its interrupts stay on the first one.
     It is called only when a program asks for it the first time (call 14, 15), not at the start: a computer where this does not go still starts.
     The tables of the board (ACPI, "APIC") say which numbers the processors have; twin1.s wakes the first one that is not ours.
     Pion & Claude, 26.12.2026 *)

  IMPORT SYSTEM, Out, Sched1, KRuntime, KTwin;

  VAR tried, told: BOOLEAN; id*, count*: INTEGER;   (* the number of the second one; how many the board has *)

  PROCEDURE G(a: INTEGER): INTEGER; BEGIN RETURN SYSTEM.GET32(a) END G;
  PROCEDURE B(a: INTEGER): INTEGER; BEGIN RETURN SYSTEM.GET8(a) END B;

  PROCEDURE Good(t: INTEGER): BOOLEAN;   (* a table with a length that can be *)
  BEGIN RETURN (t # 0) & (G(t + 4) >= 36) & (G(t + 4) < 4000000)
  END Good;

  PROCEDURE Find(me: INTEGER);   (* the list of the processors: id, count *)
    VAR r, root, step, i, t, e: INTEGER;
  BEGIN
    id := -1; count := 0; r := KRuntime.Acpi();
    IF r = 0 THEN i := 0E0000H; WHILE (r = 0) & (i < 100000H) DO IF (G(i) = 20445352H) & (G(i + 4) = 20525450H) THEN r := i END; i := i + 16 END END;   (* another loader: where it was on the old boards *)
    IF r # 0 THEN IF (G(r) # 20445352H) OR (G(r + 4) # 20525450H) THEN r := 0 END END;   (* "RSD PTR " *)
    IF r # 0 THEN
      root := G(r + 16); step := 4; IF (B(r + 15) >= 2) & (G(r + 24) # 0) & (G(r + 28) = 0) THEN root := G(r + 24); step := 8 END;
      IF Good(root) THEN
        i := root + 36;
        WHILE i + step <= root + G(root + 4) DO
          t := G(i); IF step = 8 THEN IF G(i + 4) # 0 THEN t := 0 END END; i := i + step;
          IF Good(t) THEN IF (G(t) = 43495041H) & (count = 0) THEN   (* "APIC" *)
            e := t + G(t + 4); t := t + 44;
            WHILE t + 2 <= e DO
              IF (B(t) = 0) & (B(t + 1) >= 8) THEN IF ODD(B(t + 4)) THEN INC(count); IF (B(t + 3) # me) & (id < 0) THEN id := B(t + 3) END END   (* a processor that may be used *)
              ELSIF (B(t) = 9) & (B(t + 1) >= 16) THEN IF ODD(B(t + 8)) THEN INC(count); IF (G(t + 4) # me) & (id < 0) THEN id := G(t + 4) END END
              END;
              IF B(t + 1) < 2 THEN t := e ELSE t := t + B(t + 1) END
            END
          END END
        END
      END
    END
  END Find;

  PROCEDURE Awake*(): BOOLEAN;   (* is there a second one that answers? the first time: wakes it *)
    VAR me, ok: INTEGER;
  BEGIN
    IF ~tried THEN
      tried := TRUE; me := KTwin.Me(); IF me >= 0 THEN Find(me) ELSE id := -1 END;
      IF id >= 0 THEN
        Sched1.Lock; ok := KTwin.Wake(id); Sched1.Unlock;
        Out.String("Twin1: "); Out.Int(count, 0); Out.String(" processors; number "); Out.Int(id, 0); IF ok = 1 THEN Out.String(" is awake") ELSE Out.String(" does not answer") END; Out.Ln
      ELSE Out.String("Twin1: no second processor (this one is number "); Out.Int(me, 0); Out.String(", in the list "); Out.Int(count, 0); Out.String(")"); Out.Ln
      END
    END
    RETURN KTwin.State() >= 2
  END Awake;

  PROCEDURE Go*(task, entry, stack: INTEGER): INTEGER;   (* a piece of work for a program; 1 = it goes, 0 = there is no second processor, or it is taken *)
    VAR r: INTEGER;
  BEGIN r := 0;
    IF Awake() THEN
      Sched1.Lock;
      IF (KTwin.State() = 3) & ~Sched1.Alive(KTwin.Task()) THEN r := KTwin.Drop(); r := 0 END;
      IF (KTwin.State() = 2) OR (KTwin.State() = 4) THEN KTwin.Run(task, entry, stack); told := FALSE; r := 1 END;
      Sched1.Unlock
    END
    RETURN r
  END Go;

  PROCEDURE Fell*(VAR vec, err, rip, at: INTEGER); BEGIN vec := KTwin.Fault(0); err := KTwin.Fault(1); rip := KTwin.Fault(2); at := KTwin.Fault(3) END Fell;

  PROCEDURE Tell;   (* the work fell: a line for F1 *)
    VAR v, e, r, a: INTEGER;
  BEGIN told := TRUE; Fell(v, e, r, a);
    Out.String("Twin1: the work of task "); Out.Int(KTwin.Task(), 0); Out.String(" on the second processor fell: exception "); Out.Int(v, 0); Out.String(", code "); Out.Int(e, 0); Out.String(", at "); Out.Int(r, 0); Out.String(", address "); Out.Int(a, 0); Out.Ln
  END Tell;

  PROCEDURE State*(task: INTEGER): INTEGER;   (* 0 there is none (or it works for somebody else), 1 it rests, 2 it works, 3 the work fell *)
    VAR s, r: INTEGER;
  BEGIN s := KTwin.State(); r := 0;
    IF s = 2 THEN r := 1 ELSIF KTwin.Task() = task THEN IF s = 3 THEN r := 2 ELSIF s = 4 THEN r := 3; IF ~told THEN Tell END END ELSIF s = 4 THEN r := 1 END
    RETURN r
  END State;

  PROCEDURE Stop*(task: INTEGER);   (* the work of this task ends, wherever it is *)
    VAR r: INTEGER;
  BEGIN IF KTwin.Task() = task THEN Sched1.Lock; r := KTwin.Drop(); Sched1.Unlock END
  END Stop;


BEGIN tried := FALSE; told := TRUE; id := -1; count := 0
END Twin1.
