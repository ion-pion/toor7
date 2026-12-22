MODULE Kernel1;  (* KERNEL 1 (15 dec 2026): English edition of Toor7m - the kernel. This is the "main" of the Toor7 kernel: Pixipogo is not
     linked inside it any more; it is the kernel itself. It starts by itself, keeps track of what happens and starts the first
     program from the stick (init=NAME.ELF on the command line; otherwise INIT.ELF), in ring 3, on a whole panel. If the program
     crashes or ends, it starts it again (at most 5 times). What you put on top of the kernel is decided on the stick.
     Panel 0 (F1) is the kernel's screen: the tasks, the log. F2... are the programs.
     The command line on F1: help, start NAME.ELF[@full|@half|@quarter], stop ID, init, show N, clear,
       updates, update NAME, back NAME|kernel, reboot (the Romanian commands ajutor, porneste, ... still work).
     The CONSOLE for Linux programs: if the first program is Linux (a shell), we stay on the kernel panel (F1) and it
       becomes a terminal: the log without seconds, the bottom line is what you type; when the program waits for the
       keyboard, Enter gives it the line (KConsole.Give) instead of the kernel running it.
       The program's prompt is on the same line as what you type (KConsole.Prompt), history with the up/down arrows
       (16 lines), Ctrl+C stops the programs started by the shell (KConsole.Interrupt; at the prompt: a new line),
       Ctrl+D on an empty line = end, Ctrl+L clears the screen. The line can be edited: left/right arrows, Home, End,
       Delete (the cursor shows where it is); Tab completes file names from the current directory (/PIXIPOGO) or from
       the path typed - one name: writes it whole; several: the common part, and a second Tab shows them.
     The terminal can be used from a browser too (http://IP/terminal, with the password from F1): a line that comes
       through Remote1 (from Net1) is taken as if from the keyboard, even when the kernel panel is not shown.
     Below it, all in Oberon: Sched1 (the scheduler), Cube1 (the Cube), Net1 (the network), Fat8 + Files1 (the stick),
       Update1 (updates over the network or from PIXIPOGO/NEW/), Elf4 (the ELF loader), Panel1 (the panels).
     The name: Toor = root, reversed, written with two O. History: Tor7 10.12.2026 .. Toor7 m 15.12.2026.
     Pion & Claude, 10.12.2026 / 15.12.2026 *)

  IMPORT SYSTEM, Out, Clock, Screen, Font1, Sched1, Files1, Memory1, Keyboard1, Log1, KStart, KTasks, KRuntime, Update1, Net1, KConsole, Remote1, Wifi1, Watch1;

  CONST
    MAXR = 5;            (* how many times the first program is restarted *)
    NJ = 14;             (* lines in the log *)
    BACKGROUND = 120C24H; TITLE = 0F0C040H; TEXT = 0E0DCF0H; FADED = 8C84A8H; GOOD = 60D090H; BAD = 0F06060H;

  VAR
    first, initName: ARRAY 64 OF CHAR;
    id, starts, tStarted, tDead, lastState: INTEGER;
    shown, givenUp: BOOLEAN;
    log: ARRAY NJ OF ARRAY 96 OF CHAR; nj: INTEGER;
    line0: ARRAY 96 OF CHAR; nr: INTEGER;
    W, H, tDraw: INTEGER;
    scr: BOOLEAN;
    cmd: ARRAY 80 OF CHAR; nc, k0, tKey: INTEGER;   (* the command line *)
    dirty: BOOLEAN;
    terminal: BOOLEAN;   (* the first program is Linux: the kernel panel is its console *)
    hist: ARRAY 16, 80 OF CHAR; ni, ip: INTEGER;   (* the history of typed lines; ip = the one shown *)
    pr: ARRAY 128 OF CHAR;   (* the program's prompt *)
    cp: INTEGER;   (* the cursor in cmd *)
    prevTab: BOOLEAN;   (* the previous key was Tab *)
    cleared, vBefore: INTEGER;   (* the log is shown from this line on (clear) *)

  (* ---------- a line of text ---------- *)
  PROCEDURE R0; BEGIN nr := 0; line0[0] := 0X END R0;

  PROCEDURE RS(s: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) & (nr < LEN(line0) - 1) DO line0[nr] := s[i]; INC(nr); INC(i) END; line0[nr] := 0X
  END RS;

  PROCEDURE RN(v: INTEGER);
    VAR t: ARRAY 12 OF CHAR; k: INTEGER;
  BEGIN IF v < 0 THEN RS("-"); v := -v END;
    k := 0; REPEAT t[k] := CHR(ORD("0") + v MOD 10); v := v DIV 10; INC(k) UNTIL v = 0;
    WHILE (k > 0) & (nr < LEN(line0) - 1) DO DEC(k); line0[nr] := t[k]; INC(nr) END; line0[nr] := 0X
  END RN;

  PROCEDURE RM(a: INTEGER);   (* a C string from kernel memory *)
    VAR c: INTEGER;
  BEGIN
    IF a # 0 THEN c := SYSTEM.GET8(a);
      WHILE (c # 0) & (nr < LEN(line0) - 1) DO line0[nr] := CHR(c); INC(nr); INC(a); c := SYSTEM.GET8(a) END;
      line0[nr] := 0X
    END
  END RM;

  PROCEDURE RLa(col: INTEGER);   (* spaces up to column col *)
  BEGIN WHILE nr < col DO RS(" ") END
  END RLa;

  (* ---------- the log: on the kernel screen and on the serial port ---------- *)
  PROCEDURE Note;   (* the current line: to the serial port and the log (through Log1) *)
  BEGIN Out.String("Toor7: "); Out.String(line0); Out.Ln; dirty := TRUE
  END Note;

  (* ---------- the command line: init=NAME.ELF ---------- *)
  PROCEDURE ReadCmdLine;
    VAR a, i, c: INTEGER; w: ARRAY 6 OF CHAR; found: BOOLEAN;
  BEGIN
    first := "INIT.ELF"; w := "init=";
    a := KStart.CmdLine(); found := FALSE;
    IF a # 0 THEN
      c := SYSTEM.GET8(a);
      WHILE (c # 0) & ~found DO
        i := 0; WHILE (i < 5) & (SYSTEM.GET8(a + i) = ORD(w[i])) DO INC(i) END;
        IF i = 5 THEN
          found := TRUE; a := a + 5; i := 0; c := SYSTEM.GET8(a);
          WHILE (c > 32) & (i < 50) DO first[i] := CHR(c); INC(i); INC(a); c := SYSTEM.GET8(a) END;
          first[i] := 0X
        ELSE INC(a); c := SYSTEM.GET8(a)
        END
      END
    END
  END ReadCmdLine;

  PROCEDURE HasPanel(s: ARRAY OF CHAR): BOOLEAN;   (* does it already have @full / @half / @quarter? *)
    VAR i: INTEGER; r: BOOLEAN;
  BEGIN r := FALSE; i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO IF s[i] = "@" THEN r := TRUE END; INC(i) END
    RETURN r
  END HasPanel;

  PROCEDURE Copy(s: ARRAY OF CHAR; VAR d: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) & (i < LEN(d) - 1) DO d[i] := s[i]; INC(i) END; d[i] := 0X
  END Copy;

  (* ---------- the first program ---------- *)
  PROCEDURE StartInit;
  BEGIN
    R0; RS(first); IF ~HasPanel(first) THEN RS("@full") END; Copy(line0, initName);
    id := KStart.Start(SYSTEM.ADR(initName), 10); INC(starts);
    R0;
    IF id >= 0 THEN RS("started "); RS(first); RS(" (task "); RN(id); RS(", ring 3)");
      tStarted := Sched1.Ticks(); shown := FALSE
    ELSIF id = -1 THEN RS("can't find "); RS(first); RS(" on the stick - put it there (or init=OTHER.ELF)"); givenUp := TRUE
    ELSIF id = -2 THEN RS(first); RS(" is not an ELF64 x86-64 program"); givenUp := TRUE
    ELSE RS(first); RS(": does not fit in memory / too many tasks ("); RN(id); RS(")")
    END;
    Note
  END StartInit;

  PROCEDURE Guard;   (* is the first program alive? *)
    VAR now: INTEGER;
  BEGIN now := Sched1.Ticks();
    IF (id >= 0) & ~terminal & KConsole.Linux(id) THEN terminal := TRUE; shown := TRUE; dirty := TRUE END;
    IF id >= 0 THEN
      IF ~Sched1.Alive(id) THEN
        R0; RS(first); RS(" stopped (crashed or finished; see the serial log)"); Note;
        id := -1; tDead := now; KStart.Show(0)
      ELSIF ~shown & (now - tStarted > 2500) & (now - tKey > 10000) THEN   (* after it started, we show it on the screen *)
        shown := TRUE; KStart.Show(KStart.Panel(id))
      END
    ELSIF ~givenUp & (now - tDead > 2000) THEN
      IF starts < MAXR THEN StartInit
      ELSE R0; RS("started it "); RN(starts); RS(" times; leaving it stopped"); Note; givenUp := TRUE
      END
    END
  END Guard;


  (* ---------- the command line ---------- *)
  PROCEDURE Word(VAR p: INTEGER; VAR w: ARRAY OF CHAR);   (* the next word in cmd, from p *)
    VAR i: INTEGER;
  BEGIN
    WHILE (p < nc) & (cmd[p] = " ") DO INC(p) END;
    i := 0; WHILE (p < nc) & (cmd[p] # " ") & (i < LEN(w) - 1) DO w[i] := cmd[p]; INC(i); INC(p) END; w[i] := 0X
  END Word;

  PROCEDURE Number(w: ARRAY OF CHAR): INTEGER;   (* -1 if it is not a number *)
    VAR i, v: INTEGER;
  BEGIN i := 0; v := 0;
    IF w[0] = 0X THEN v := -1 END;
    WHILE (v >= 0) & (i < LEN(w)) & (w[i] # 0X) DO
      IF (w[i] >= "0") & (w[i] <= "9") THEN v := v * 10 + ORD(w[i]) - ORD("0") ELSE v := -1 END; INC(i)
    END
    RETURN v
  END Number;

  PROCEDURE Same(a, b: ARRAY OF CHAR): BOOLEAN;
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(a)) & (i < LEN(b)) & (a[i] # 0X) & (a[i] = b[i]) DO INC(i) END
    RETURN ((i = LEN(a)) OR (a[i] = 0X)) & ((i = LEN(b)) OR (b[i] = 0X))
  END Same;

  PROCEDURE Alias(VAR w: ARRAY OF CHAR; ro, en: ARRAY OF CHAR);   (* the old Romanian command still works *)
  BEGIN IF Same(w, ro) THEN Copy(en, w) END
  END Alias;

  PROCEDURE Append(VAR a: ARRAY OF CHAR; b: ARRAY OF CHAR);   (* a := a + b *)
    VAR i, j: INTEGER;
  BEGIN i := 0; WHILE a[i] # 0X DO INC(i) END; j := 0;
    WHILE (j < LEN(b)) & (b[j] # 0X) & (i < LEN(a) - 1) DO a[i] := b[j]; INC(i); INC(j) END; a[i] := 0X
  END Append;

  PROCEDURE Execute;
    VAR p, k, r: INTEGER; w, a, typed: ARRAY 64 OF CHAR; name: ARRAY 64 OF CHAR;
  BEGIN
    p := 0; Word(p, w); Word(p, a);
    Alias(w, "ajutor", "help"); Alias(w, "porneste", "start"); Alias(w, "opreste", "stop"); Alias(w, "arata", "show");
    Alias(w, "sterge", "clear"); Alias(w, "actualizari", "updates"); Alias(w, "actualizeaza", "update");
    Alias(w, "inapoi", "back"); Alias(w, "reporneste", "reboot");
    Copy(a, typed);
    R0; RS("> "); RS(cmd); Note;
    IF w[0] = 0X THEN (* nothing *)
    ELSIF Same(w, "help") OR Same(w, "?") THEN
      R0; RS("start NAME.ELF[@full|@half|@quarter]  - a program from the stick"); Note;
      R0; RS("stop ID  - stops program ID   |   init  - starts the first program again"); Note;
      R0; RS("show N  - panel N (0 = the kernel)   |   clear  - log from zero"); Note;
      R0; RS("updates - what is in PIXIPOGO/NEW, OLD | update NAME - from PIXIPOGO/NEW/"); Note;
      R0; RS("back NAME (old fairy) | back kernel | reboot | phone: http://IP/update"); Note;
      R0; RS("wifi  - the network cards; wakes the Atheros Wi-Fi card and reads its revision"); Note
    ELSIF Same(w, "wifi") THEN Wifi1.Probe
    ELSIF Same(w, "start") THEN
      IF a[0] = 0X THEN R0; RS("start what? (e.g. start CUB3D.ELF@full)"); Note
      ELSE
        R0; RS(a); IF ~HasPanel(a) THEN RS("@full") END; Copy(line0, name);
        k := KStart.Start(SYSTEM.ADR(name), 10);
        R0;
        IF k >= 0 THEN RS("started "); RS(typed); RS(" (task "); RN(k); RS(")")
        ELSIF k = -1 THEN RS("can't find "); RS(a); RS(" on the stick")
        ELSIF k = -2 THEN RS(a); RS(" is not an ELF64 x86-64 program")
        ELSE RS(a); RS(": does not fit ("); RN(k); RS(")")
        END;
        Note
      END
    ELSIF Same(w, "stop") THEN
      k := Number(a); R0;
      IF k < 0 THEN RS("stop what? (the ID from the task list)")
      ELSIF ~KTasks.Program(k) THEN RS("task "); RN(k); RS(" is not a program (or does not exist); the kernel does not stop")
      ELSIF Sched1.Stop(k) THEN
        RS("stopped task "); RN(k);
        IF k = id THEN givenUp := TRUE; id := -1; RS(" (first program: I won't restart it; 'init' starts it again)") END
      ELSE RS("could not stop task "); RN(k)
      END;
      Note
    ELSIF Same(w, "init") THEN
      IF (id >= 0) & Sched1.Alive(id) THEN R0; RS(first); RS(" is already running (task "); RN(id); RS(")"); Note
      ELSE givenUp := FALSE; starts := 0; StartInit
      END
    ELSIF Same(w, "show") THEN
      k := Number(a);
      IF (k < 0) OR (k > KTasks.Panels()) THEN R0; RS("panels: 0 .. "); RN(KTasks.Panels()); Note
      ELSE KStart.Show(k)
      END
    ELSIF Same(w, "clear") THEN cleared := Log1.Lines()
    ELSIF Same(w, "updates") THEN Update1.List
    ELSIF Same(w, "update") THEN
      R0;
      IF a[0] = 0X THEN RS("update what? (a file put in PIXIPOGO/NEW/)")
      ELSIF Update1.Again(SYSTEM.ADR(a)) THEN RS("installing "); RS(a); RS(" from PIXIPOGO/NEW/ ...")
      ELSE RS("too many jobs waiting")
      END;
      Note
    ELSIF Same(w, "back") THEN
      R0;
      IF a[0] = 0X THEN RS("back what? (NAME.ELF or kernel)")
      ELSIF Update1.PutBack(SYSTEM.ADR(a)) THEN RS("putting back "); RS(a); RS(" ...")
      ELSE RS("too many jobs waiting")
      END;
      Note
    ELSIF Same(w, "reboot") THEN R0; RS("rebooting..."); Note; Update1.AskReboot
    ELSE R0; RS("I don't know '"); RS(w); RS("' - type help"); Note
    END;
    r := 0; nc := 0; cmd[0] := 0X; dirty := TRUE
  END Execute;

  PROCEDURE Keep;   (* the typed line goes into the history *)
    VAR i: INTEGER;
  BEGIN
    IF nc > 0 THEN
      IF ni = 16 THEN FOR i := 0 TO 14 DO hist[i] := hist[i + 1] END; DEC(ni) END;
      hist[ni] := cmd; INC(ni)
    END;
    ip := ni
  END Keep;

  PROCEDURE FromHistory(k: INTEGER);
    VAR i: INTEGER;
  BEGIN
    IF (k >= 0) & (k <= ni) THEN
      ip := k; IF k = ni THEN cmd[0] := 0X ELSE cmd := hist[k] END;
      i := 0; WHILE cmd[i] # 0X DO INC(i) END; nc := i
    END
  END FromHistory;

  PROCEDURE Insert(c: CHAR);   (* letter c at the cursor *)
    VAR i: INTEGER;
  BEGIN
    IF nc < LEN(cmd) - 1 THEN
      i := nc; WHILE i > cp DO cmd[i] := cmd[i - 1]; DEC(i) END;
      cmd[cp] := c; INC(cp); INC(nc); cmd[nc] := 0X
    END
  END Insert;

  PROCEDURE Remove(p: INTEGER);   (* the letter at p *)
    VAR i: INTEGER;
  BEGIN
    IF (p >= 0) & (p < nc) THEN
      FOR i := p TO nc - 1 DO cmd[i] := cmd[i + 1] END; DEC(nc); IF cp > p THEN DEC(cp) END
    END
  END Remove;

  PROCEDURE Lower(c: CHAR): CHAR;
  BEGIN IF (c >= "A") & (c <= "Z") THEN c := CHR(ORD(c) + 32) END
    RETURN c
  END Lower;

  PROCEDURE Complete(showAll: BOOLEAN);   (* Tab: the file name at the cursor *)
    VAR ws, sl, i, j, n, k, count, common, sz, ds, dz: INTEGER; d, pref, name, first0: ARRAY 100 OF CHAR; ok: BOOLEAN;
  BEGIN
    ws := cp; WHILE (ws > 0) & (cmd[ws - 1] # " ") & (cmd[ws - 1] # "|") & (cmd[ws - 1] # ">") & (cmd[ws - 1] # "<") & (cmd[ws - 1] # ";") DO DEC(ws) END;
    sl := -1; FOR i := ws TO cp - 1 DO IF cmd[i] = "/" THEN sl := i END END;
    n := 0;   (* the directory, as Files1 wants it (from the root, no / at the start) *)
    IF (sl >= 0) & (cmd[ws] = "/") THEN i := ws + 1
    ELSE d := "PIXIPOGO"; n := 8; i := ws; IF sl >= 0 THEN d[n] := "/"; INC(n) END
    END;
    WHILE (i < sl) & (n < 98) DO d[n] := cmd[i]; INC(n); INC(i) END;
    IF (n > 0) & (d[n - 1] = "/") THEN DEC(n) END;
    d[n] := 0X;
    j := 0; FOR i := sl + 1 TO cp - 1 DO IF j < 98 THEN pref[j] := cmd[i]; INC(j) END END; pref[j] := 0X;
    IF sl < 0 THEN j := 0; FOR i := ws TO cp - 1 DO IF j < 98 THEN pref[j] := cmd[i]; INC(j) END END; pref[j] := 0X END;
    count := 0; common := 0; k := 0; dz := 0;
    IF showAll THEN Out.String(cmd); Out.Ln END;   (* the second Tab: the line, then the names, as in bash *)
    Sched1.Lock;
    WHILE Files1.EntryS(d, k, name, sz, ds) DO
      i := 0; WHILE (pref[i] # 0X) & (Lower(name[i]) = Lower(pref[i])) DO INC(i) END;
      IF pref[i] = 0X THEN   (* it matches *)
        IF count = 0 THEN first0 := name; i := 0; WHILE first0[i] # 0X DO INC(i) END; common := i; dz := ds
        ELSE i := 0; WHILE (i < common) & (Lower(name[i]) = Lower(first0[i])) DO INC(i) END; common := i
        END;
        IF showAll THEN Out.String(name); IF ds = 1 THEN Out.String("/") END; Out.String("  ") END;
        INC(count)
      END;
      INC(k)
    END;
    Sched1.Unlock;
    IF showAll & (count > 0) THEN Out.Ln END;
    IF count > 0 THEN   (* we replace what was typed with the real name (its upper/lower case), as far as it is common *)
      i := 0; WHILE pref[i] # 0X DO INC(i) END;
      WHILE i > 0 DO Remove(cp - 1); DEC(i) END;
      FOR i := 0 TO common - 1 DO Insert(first0[i]) END;
      IF count = 1 THEN IF dz = 1 THEN Insert("/") ELSE Insert(" ") END END
    END
  END Complete;

  PROCEDURE Keys;   (* keys come only when the kernel panel is shown *)
    VAR k: INTEGER;
  BEGIN
    k := Keyboard1.Next();
    WHILE k >= 0 DO
      tKey := Sched1.Ticks(); dirty := TRUE;
      IF k = 9 THEN Complete(prevTab)
      ELSIF ((k = 1066) OR (k = 10) OR (k = 13)) & KConsole.Waits() THEN   (* the line belongs to the Linux program *)
        Keep; KConsole.Give(SYSTEM.ADR(cmd[0]), nc); Out.String(cmd); Out.Ln; nc := 0; cmd[0] := 0X
      ELSIF (k = 1066) OR (k = 10) OR (k = 13) THEN Keep; Execute   (* Enter: 1000 + the Android code 66 *)
      ELSIF k = 3 THEN   (* Ctrl+C *)
        Out.String(cmd); Out.String("^C"); Out.Ln; nc := 0; cmd[0] := 0X; ip := ni;
        IF (KConsole.Interrupt() = 0) & KConsole.Waits() THEN KConsole.Give(SYSTEM.ADR(cmd[0]), 0) END
      ELSIF (k = 4) & (nc = 0) & KConsole.Waits() THEN KConsole.Give(0, -1)   (* Ctrl+D *)
      ELSIF k = 12 THEN cleared := Log1.Lines()   (* Ctrl+L *)
      ELSIF k = 1019 THEN FromHistory(ip - 1)
      ELSIF k = 1020 THEN FromHistory(ip + 1)
      ELSIF (k = 1067) OR (k = 8) THEN Remove(cp - 1)   (* Backspace *)
      ELSIF k = 1112 THEN Remove(cp)   (* Delete *)
      ELSIF k = 1021 THEN IF cp > 0 THEN DEC(cp) END
      ELSIF k = 1022 THEN IF cp < nc THEN INC(cp) END
      ELSIF k = 1122 THEN cp := 0
      ELSIF k = 1123 THEN cp := nc
      ELSIF k = 1111 THEN nc := 0; cmd[0] := 0X   (* Esc: the line from zero *)
      ELSIF (k >= 32) & (k < 127) THEN Insert(CHR(k))
      END;
      IF ~((k >= 32) & (k < 127) OR (k = 9) OR (k = 8) OR (k >= 1021) & (k <= 1022) OR (k = 1067) OR (k = 1112) OR (k = 1122) OR (k = 1123)) THEN cp := nc END;
      IF cp > nc THEN cp := nc END;
      prevTab := k = 9;
      k := Keyboard1.Next()
    END
  END Keys;

  PROCEDURE FromRemote;   (* a line (or Ctrl+C / Ctrl+D) that came from the browser, through Remote1 *)
    VAR i: INTEGER;
  BEGIN
    IF Remote1.kind = 1 THEN
      i := 0; WHILE (i < LEN(cmd) - 1) & (Remote1.line[i] # 0X) DO cmd[i] := Remote1.line[i]; INC(i) END;
      cmd[i] := 0X; nc := i; cp := nc;
      IF KConsole.Waits() THEN Keep; KConsole.Give(SYSTEM.ADR(cmd[0]), nc); Out.String(cmd); Out.Ln; nc := 0; cmd[0] := 0X
      ELSE Keep; Execute
      END
    ELSIF Remote1.kind = 2 THEN
      Out.String("^C"); Out.Ln; nc := 0; cmd[0] := 0X;
      IF (KConsole.Interrupt() = 0) & KConsole.Waits() THEN KConsole.Give(SYSTEM.ADR(cmd[0]), 0) END
    ELSIF (Remote1.kind = 3) & KConsole.Waits() THEN KConsole.Give(0, -1)
    END;
    cp := nc; dirty := TRUE;
    Remote1.Taken
  END FromRemote;

  (* ---------- the kernel screen (panel 0) ---------- *)
  PROCEDURE StateName(s: INTEGER);
  BEGIN
    IF s = Sched1.READY THEN RS("running") ELSIF s = Sched1.SLEEPING THEN RS("sleeping")
    ELSIF s = Sched1.GONE THEN RS("finished") ELSE RS("-")
    END
  END StateName;

  PROCEDURE Prefix(s, p: ARRAY OF CHAR): BOOLEAN;
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(p)) & (p[i] # 0X) & (i < LEN(s)) & (s[i] = p[i]) DO INC(i) END
    RETURN (i = LEN(p)) OR (p[i] = 0X)
  END Prefix;

  PROCEDURE ClockLine(s: ARRAY OF CHAR): BOOLEAN;   (* the scheduler's 10 s line: we do not show it *)
  BEGIN RETURN Prefix(s, "[Sched1")
  END ClockLine;

  PROCEDURE NoClock(VAR s: ARRAY OF CHAR);   (* removes a "[Sched1 clock: ...]" that landed in the middle of a terminal line *)
    VAR i, j, k: INTEGER; p: ARRAY 13 OF CHAR;
  BEGIN p := "[Sched1 cloc"; i := 0;
    WHILE s[i] # 0X DO
      k := 0; WHILE (k < 12) & (s[i + k] = p[k]) DO INC(k) END;
      IF k = 12 THEN
        j := i; WHILE (s[j] # 0X) & (s[j] # "]") DO INC(j) END; IF s[j] = "]" THEN INC(j) END;
        k := 0; WHILE s[j + k] # 0X DO s[i + k] := s[j + k]; INC(k) END; s[i + k] := 0X
      ELSE INC(i)
      END
    END
  END NoClock;

  PROCEDURE Cut(VAR s: ARRAY OF CHAR): BOOLEAN;   (* the line ends with "[Sched1 clock: ...]" (removed here) *)
    VAR i, n: INTEGER; r: BOOLEAN;
  BEGIN n := 0; WHILE s[n] # 0X DO INC(n) END;
    NoClock(s); i := 0; WHILE s[i] # 0X DO INC(i) END;
    r := (i < n) & (i > 0) & (s[i - 1] = " ")
    RETURN r
  END Cut;

  PROCEDURE Draw;
    VAR y, i, k, z, n, ms: INTEGER; rj: ARRAY 100 OF CHAR; glued: BOOLEAN;
  BEGIN
    Screen.Fill(BACKGROUND);
    IF H >= 1000 THEN z := 2 ELSE z := 1 END;
    Font1.Write(40, 30, "TOOR7", TITLE, 6);
    Font1.Write(40 + Font1.Width("TOOR7 ", 6), 30 + 6 * 11 - 3 * 11, "kernel", TEXT, 3);
    R0; RS("assembly + Oberon   |   up for "); RN(Sched1.Ticks() DIV 1000); RS(" s   |   ");
    RN(Sched1.SwitchesAll()); RS(" switches   |   memory: ");
    RN(Memory1.used DIV 16384); RS(" MB of "); RN(Memory1.total DIV 16384); RS(" MB");
    Font1.Write(40, 110, line0, FADED, z);
    R0;
    IF Net1.address[0] # 0X THEN RS("updates: http://"); RS(Net1.address); RS("/update") ELSE RS("updates: no network (only from PIXIPOGO/NEW)") END;
    IF Update1.password[0] # 0X THEN RS("   |   password: "); RS(Update1.password) END;
    Font1.Write(40, 110 + 14 * z, line0, GOOD, z);
    y := 110 + 25 * z + 24;
    IF ~terminal THEN
    Font1.Write(40, y, "tasks", TITLE, z); y := y + 14 * z;
    k := 0;
    FOR i := 0 TO 63 DO
      IF (Sched1.State(i) # 0) & (y < H DIV 2 + 40) THEN
        R0; RN(i); RLa(4); RM(Sched1.Name(i)); RLa(24); StateName(Sched1.State(i)); RLa(36);
        RN(Sched1.Switches(i)); RS(" switches");
        IF i = id THEN RS("   <- first program") END;
        IF (i = id) & Sched1.Alive(i) THEN Font1.Write(40, y, line0, GOOD, z) ELSE Font1.Write(40, y, line0, TEXT, z) END;
        y := y + 14 * z; INC(k)
      END
    END;
    y := y + 20;
    Font1.Write(40, y, "log", TITLE, z); y := y + 14 * z
    ELSE Font1.Write(40, y, "terminal", TITLE, z); y := y + 14 * z
    END;
    k := (H - 40 - 30 * z - 20 - y) DIV (14 * z);   (* how many lines fit *)
    i := Log1.Lines() - 1; n := 0;
    WHILE (i >= 0) & (n < k) & (i >= Log1.Lines() - 48) DO   (* from the bottom up: the newest *)
      IF Log1.Line(i, rj, ms) & ~ClockLine(rj) & (i >= cleared) THEN INC(n) END; DEC(i)
    END;
    INC(i); glued := FALSE;
    WHILE i < Log1.Lines() DO
      IF Log1.Line(i, rj, ms) & ~ClockLine(rj) & (i >= cleared) THEN
        IF terminal & Cut(rj) THEN   (* the prompt broken by the clock line: we glue it to the next line *)
          IF ~glued THEN R0; glued := TRUE END; RS(rj)
        ELSE
          IF ~glued THEN R0 END; glued := FALSE;
          IF ~terminal THEN RS("["); RN(ms DIV 1000); RS(" s] ") ELSE NoClock(rj) END; RS(rj);
          IF terminal OR Prefix(rj, "Toor7: ") THEN Font1.Write(40, y, line0, TEXT, z) ELSE Font1.Write(40, y, line0, FADED, z) END;
          y := y + 14 * z
        END
      END;
      INC(i)
    END;
    R0;
    IF terminal & KConsole.Waits() THEN
      i := KConsole.Prompt(SYSTEM.ADR(pr[0]), 120); IF (i < 0) OR (i > 120) THEN i := 0 END; pr[i] := 0X; NoClock(pr);
      IF pr[0] = 0X THEN RS("$ ") ELSE RS(pr) END
    ELSE RS("> ")
    END;
    i := nr;   (* where cmd starts in the line *)
    RS(cmd);
    Font1.Write(40, H - 30 - 30 * z, line0, GOOD, 2 * z);
    IF ODD(Sched1.Ticks() DIV 500) THEN Font1.Write(40 + (i + cp) * 14 * z, H - 30 - 30 * z + 2 * z, "_", GOOD, 2 * z) END;
    R0; RS("F1 kernel   F2... programs   type 'help' + Enter");
    Font1.Write(40, H - 30, line0, FADED, 1);
    Screen.Show
  END Draw;

BEGIN
  nj := 0; id := -1; terminal := FALSE; ni := 0; ip := 0; cp := 0; prevTab := FALSE; tDraw := -100000; nc := 0; cmd[0] := 0X; tKey := -100000; dirty := TRUE; starts := 0; givenUp := FALSE; tDead := -100000;
  R0; RS("Toor7-89 kernel - assembly + Oberon"); Note;
  scr := Screen.Open();
  IF scr THEN W := Screen.Width(); H := Screen.Height(); k0 := Screen.Read(16) END;
  ReadCmdLine;
  R0; RS("first program: "); RS(first); Note;
  Clock.Wait(300);
  Update1.Start;
  WHILE TRUE DO
    Watch1.Turn; Sched1.Clean;   (* the finished tasks: we do not wait for idle *)
    Guard;
    Update1.Work(id);
    IF Remote1.kind # 0 THEN FromRemote END;
    IF Update1.InitOprit() THEN starts := 0; givenUp := FALSE END;   (* a new fairy: we start it again *)
    IF scr & (KStart.Shown() = 0) THEN
      IF vBefore # 0 THEN WHILE Keyboard1.Next() >= 0 DO END END;   (* we just came back to F1: the old keys are not the kernel's *)
      Keys;
      IF dirty OR (Sched1.Ticks() - tDraw >= 500) THEN Draw; tDraw := Sched1.Ticks(); dirty := FALSE END
    ELSE WHILE Keyboard1.Next() >= 0 DO END   (* the keys of other panels are not the kernel's *)
    END;
    vBefore := KStart.Shown();
    Clock.Wait(20)
  END
END Kernel1.
