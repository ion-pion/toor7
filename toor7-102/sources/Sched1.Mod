MODULE Sched1;  (* SCHED 1 (15 dec 2026): English edition of Plan3 - the kernel scheduler, written in Oberon.
     Here is the task table and everything that belongs to it:
       the clock (PIT at 1000 Hz on IRQ0): Tick is called straight from tim19 (assembly), with the stack of the task
         that was interrupted, and returns the stack of the task that goes on (round-robin with a quantum);
       Yield, Sleep, Exit, the simple lock (Lock / Unlock), new tasks (their stack and frame),
       the "idle" task (cleans up finished tasks, then hlt) and "clock" (a line on the serial port every 10 s);
       Stop (the kernel command line: stop ID).
     The assembly (tim19, sys21) saves the registers; Nucleu32 gives what cannot be written in Oberon:
     cli/sti/hlt/int 32 and switching the address space (CR3 and TSS.rsp0) for the ring 3 programs.
     Kernel stacks come from memory below 2 GB (KCube.Alloc), so the addresses fit in an INTEGER.
     Pion & Claude, 10.12.2026 / 15.12.2026 *)

  IMPORT SYSTEM, Out, KCube, KSched, Watch1;

  CONST
    MAX = 64;
    FREE* = 0; READY* = 1; SLEEPING* = 2; GONE* = 3; NEW = 4;
    STACK = 65536;

  VAR
    state, rsp, wake, quantum, left, switches, top, stack, name: ARRAY MAX OF INTEGER;
    current, ticks, noSwitch, switchesAll, adrNirq: INTEGER;
    yielding, active: BOOLEAN;
    deep*: BOOLEAN;   (* idle may halt the processor (see Idle) *)

  (* ---------- what the rest of the kernel asks ---------- *)
  PROCEDURE Current*(): INTEGER; BEGIN RETURN current END Current;
  PROCEDURE Ticks*(): INTEGER; BEGIN RETURN ticks END Ticks;   (* ms since boot *)
  PROCEDURE Active*(): BOOLEAN; BEGIN RETURN active END Active;
  PROCEDURE Locked*(): BOOLEAN; BEGIN RETURN noSwitch > 0 END Locked;
  PROCEDURE SwitchesAll*(): INTEGER; BEGIN RETURN switchesAll END SwitchesAll;

  PROCEDURE Valid(id: INTEGER): BOOLEAN;
  BEGIN RETURN (id >= 0) & (id < MAX)
  END Valid;

  PROCEDURE State*(id: INTEGER): INTEGER;
    VAR r: INTEGER;
  BEGIN IF Valid(id) THEN r := state[id] ELSE r := FREE END; RETURN r
  END State;

  PROCEDURE Alive*(id: INTEGER): BOOLEAN;
  BEGIN RETURN Valid(id) & ((state[id] = READY) OR (state[id] = SLEEPING))
  END Alive;

  PROCEDURE Name*(id: INTEGER): INTEGER;   (* address of the name (C string), 0 = no name *)
    VAR r: INTEGER;
  BEGIN IF Valid(id) THEN r := name[id] ELSE r := 0 END; RETURN r
  END Name;

  PROCEDURE SetName*(id, adrName: INTEGER);
  BEGIN IF Valid(id) THEN name[id] := adrName END
  END SetName;

  PROCEDURE Switches*(id: INTEGER): INTEGER;
    VAR r: INTEGER;
  BEGIN IF Valid(id) THEN r := switches[id] ELSE r := 0 END; RETURN r
  END Switches;

  PROCEDURE Top*(id: INTEGER): INTEGER;   (* top of the kernel stack (TSS.rsp0 for ring 3) *)
  BEGIN RETURN top[id]
  END Top;

  PROCEDURE Frame*(id: INTEGER): INTEGER;   (* where the task's saved frame is (fxsave, then the registers) *)
  BEGIN RETURN rsp[id]
  END Frame;

  (* ---------- the simple lock (one processor): while it is held, the clock does not switch ---------- *)
  PROCEDURE Lock*;
  BEGIN INC(noSwitch)
  END Lock;

  PROCEDURE Unlock*;
  BEGIN DEC(noSwitch)
  END Unlock;

  (* ---------- choosing the next task ---------- *)
  PROCEDURE Pick(): INTEGER;
    VAR i, j, r: INTEGER;
  BEGIN r := 1; i := 1;
    WHILE (r = 1) & (i <= MAX) DO
      j := (current + i) MOD MAX;
      IF j # 1 THEN   (* idle only if there is nothing else *)
        IF (state[j] = SLEEPING) & (wake[j] - ticks <= 0) THEN state[j] := READY END;
        IF state[j] = READY THEN r := j END
      END;
      INC(i)
    END
    RETURN r
  END Pick;

  (* called from tim19 (assembly), with interrupts off: sp = the current task's stack;
     returns the stack of the task that goes on *)
  PROCEDURE Tick*(sp: INTEGER): INTEGER;
    VAR voluntary: BOOLEAN; n, r: INTEGER;
  BEGIN
    voluntary := yielding; yielding := FALSE; r := sp;
    IF ~voluntary THEN
      INC(ticks); IF adrNirq # 0 THEN SYSTEM.PUT32(adrNirq, SYSTEM.GET32(adrNirq) + 1) END;
      SYSTEM.OUT8(20H, 20H);   (* end of interrupt, for the PIC *)
      Watch1.Beat(ticks, current, noSwitch)
    END;
    IF active & (voluntary OR (noSwitch = 0)) THEN
      DEC(left[current]);
      IF voluntary OR (state[current] # READY) OR (left[current] <= 0) THEN
        rsp[current] := sp;
        n := Pick();
        IF n = current THEN left[n] := quantum[n]
        ELSE
          current := n;
          KSched.Space(n, top[n]);   (* the program's CR3 (or the kernel's) and TSS.rsp0 *)
          left[n] := quantum[n]; INC(switches[n]); INC(switchesAll);
          r := rsp[n]
        END
      END
    END
    RETURN r
  END Tick;

  PROCEDURE Yield*;
    VAR f: INTEGER;
  BEGIN
    IF active THEN f := KSched.Cli(); yielding := TRUE; KSched.Int32; KSched.Flags(f) END
  END Yield;

  PROCEDURE Sleep*(ms: INTEGER);
    VAR f: INTEGER;
  BEGIN
    IF active THEN
      f := KSched.Cli();
      wake[current] := ticks + ms; state[current] := SLEEPING;
      yielding := TRUE; KSched.Int32; KSched.Flags(f)
    END
  END Sleep;

  PROCEDURE Exit*;   (* the current task has ended; it does not come back *)
    VAR f: INTEGER;
  BEGIN
    f := KSched.Cli();
    state[current] := GONE; yielding := TRUE; KSched.Int32;
    WHILE TRUE DO KSched.Hlt END
  END Exit;

  (* ---------- a new task ----------
     Makes the stack (64 KB) and the start frame: 512 bytes for fxrstor (clean FPU/SSE), then
     r15..rax = 0, then rip, cs, rflags (IF on), rsp, ss - what tim19 pops with iretq.
     place = the wanted slot (1 = idle) or -1 = the first free one from 2. The task stays NEW until Start:
     meanwhile the kernel sets its rip, its ring 3 stack, its registers (64-bit addresses). *)
  PROCEDURE PutQ(a, v: INTEGER);   (* 64 bits, upper half 0 *)
  BEGIN SYSTEM.PUT32(a, v); SYSTEM.PUT32(a + 4, 0)
  END PutQ;

  PROCEDURE New*(place, cs, ss, adrName, q: INTEGER): INTEGER;
    VAR id, i, st, v, p: INTEGER;
  BEGIN
    Lock;
    id := -1;
    IF place >= 0 THEN IF (place < MAX) & (state[place] = FREE) THEN id := place END
    ELSE i := 2; WHILE (id < 0) & (i < MAX) DO IF state[i] = FREE THEN id := i END; INC(i) END
    END;
    IF id >= 0 THEN
      st := KCube.Alloc(STACK);
      IF st = 0 THEN id := -1
      ELSE
        v := (st + STACK) DIV 16 * 16;   (* the top, aligned to 16 *)
        p := v - 160 - 512;              (* 20 words of 8 bytes: the registers and the iretq frame *)
        FOR i := 0 TO 512 + 160 - 4 BY 4 DO SYSTEM.PUT32(p + i, 0) END;
        SYSTEM.PUT32(p, 037FH);          (* default FCW *)
        SYSTEM.PUT32(p + 24, 1F80H);     (* default MXCSR *)
        PutQ(p + 512 + 15 * 8 + 8, cs);       (* rip at +632 is set by the kernel *)
        PutQ(p + 512 + 15 * 8 + 16, 202H);    (* rflags: IF on *)
        PutQ(p + 512 + 15 * 8 + 24, v);       (* rsp (for kernel tasks) *)
        PutQ(p + 512 + 15 * 8 + 32, ss);
        stack[id] := st; top[id] := v; rsp[id] := p; name[id] := adrName;
        IF q > 0 THEN quantum[id] := q ELSE quantum[id] := 10 END;
        left[id] := quantum[id]; switches[id] := 0; wake[id] := 0;
        state[id] := NEW
      END
    END;
    Unlock
    RETURN id
  END New;

  PROCEDURE Start*(id: INTEGER);   (* the frame is ready: the task may get the processor *)
  BEGIN IF Valid(id) & (state[id] = NEW) THEN state[id] := READY END
  END Start;

  PROCEDURE Drop*(id: INTEGER);   (* the NEW task will not start *)
  BEGIN
    IF Valid(id) & (state[id] = NEW) THEN
      Lock; KCube.Free(stack[id]); stack[id] := 0; state[id] := FREE; Unlock
    END
  END Drop;

  (* ---------- cleaning up: finished tasks (memory, stack, files) ---------- *)
  PROCEDURE Clean*;
    VAR i: INTEGER;
  BEGIN
    FOR i := 2 TO MAX - 1 DO
      IF (state[i] = GONE) & (i # current) THEN
        Lock;
        KCube.Free(stack[i]); stack[i] := 0;
        KSched.Clean(i);   (* the program's memory, its files, its fids in Cube *)
        state[i] := FREE;
        Unlock
      END
    END
  END Clean;

  (* a task that is not running right now is stopped; the clean-up (Clean) frees its memory *)
  PROCEDURE Stop*(id: INTEGER): BOOLEAN;
    VAR ok: BOOLEAN;
  BEGIN
    Lock;
    ok := (id >= 2) & (id < MAX) & (id # current) & ((state[id] = READY) OR (state[id] = SLEEPING));
    IF ok THEN state[id] := GONE END;
    Unlock
    RETURN ok
  END Stop;

  (* ---------- idle: clean up, then wait for the next interrupt ----------
     Toor7-87: hlt only in a virtual machine, or with "hlt" on the command line. Up to Toor7-85 the Cube's task never
     slept on a computer without COM2, so after the start idle never ran on the laptop and hlt was never tried there.
     Toor7-86 let it run and the laptop froze, but not from hlt: it was sysret on AMD (Toor7-88, sys49_start in kernel.S).
     On real hardware idle still stays awake, until the "hlt test" of the menu has run on the laptop. *)
  PROCEDURE Idle*;
  BEGIN
    deep := KSched.Virtual();
    WHILE TRUE DO Clean; KSched.Rest(deep) END
  END Idle;

  PROCEDURE Deep*;   (* "hlt" on the command line *)
  BEGIN deep := TRUE
  END Deep;

  (* ---------- the background clock: a line on the serial port every 10 s ---------- *)
  PROCEDURE BackgroundClock*;
    VAR i, alive: INTEGER;
  BEGIN
    WHILE TRUE DO
      Sleep(10000);
      alive := 0; FOR i := 0 TO MAX - 1 DO IF Alive(i) THEN INC(alive) END END;
      Lock;
      Out.String("[Sched1 clock: "); Out.Int(ticks DIV 1000, 0); Out.String(" s, ");
      Out.Int(switchesAll, 0); Out.String(" switches, "); Out.Int(alive, 0); Out.String(" tasks]"); Out.Ln;
      Unlock
    END
  END BackgroundClock;

  (* ---------- start: task 0 is the one running now (main / Pixipogo) ---------- *)
  PROCEDURE StartClock*(adrName0, nirq: INTEGER);
  BEGIN
    adrNirq := nirq;
    state[0] := READY; name[0] := adrName0; quantum[0] := 10; left[0] := 10; current := 0;
    SYSTEM.OUT8(43H, 34H);                  (* PIT channel 0, mode 2 *)
    SYSTEM.OUT8(40H, 1193 MOD 256);         (* 1193182 / 1193 = ~1000 Hz *)
    SYSTEM.OUT8(40H, 1193 DIV 256);
    active := TRUE;
    SYSTEM.OUT8(21H, SYSTEM.IN8(21H) DIV 2 * 2)   (* open IRQ0 *)
  END StartClock;

  PROCEDURE StopClock*;
  BEGIN SYSTEM.OUT8(21H, SYSTEM.IN8(21H) DIV 2 * 2 + 1); active := FALSE
  END StopClock;

END Sched1.
