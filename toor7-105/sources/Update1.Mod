MODULE Update1;  (* UPDATE 1 (15 dec 2026): English edition of Actualizare4 - fairies (programs) and the kernel are changed without taking the stick out.
     Where they come from: the network (the page http://IP/update from the phone, or PUT /update/NAME), or put by hand
       on the stick in PIXIPOGO/NEW/ and installed with "update NAME".
     Over the network updates are accepted only with the password in PIXIPOGO/PASSWORD.TXT (the kernel makes it at
       first boot, 6 digits, and shows it on F1; you can change it by writing another one in the file). After a wrong
       password nothing is accepted for 2 s. The commands typed on F1 need no password.
     What happens to a received file (first written to PIXIPOGO/NEW/NAME and read back):
       - a fairy (ELF64 x86-64): the old one goes to PIXIPOGO/OLD/NAME, the new one to PIXIPOGO/NAME, and the tasks that
         ran it are stopped and started again (the first program is restarted by Toor7). "back NAME" puts the old one back.
         An updated fairy comes back into the same cell (whole / half / quarter), through Panel1.Kind.
       - a kernel (ELF with a multiboot header): /Toor7.elf goes to /Toor7-old.elf, the new one to /Toor7.elf, and limine.conf
         is written again: "Toor7 (updated)" as default, "Toor7 (previous)" and the stick's old entries after it
         (the original stays in limine-before.conf). It shows at the next reboot.
     Trial of a new kernel: at its first boot (toor7=new on the command line + PIXIPOGO/KERNEL.NEW) it moves the default to
       "previous"; if it runs for 60 s it moves it back to itself (confirmed). If it hangs after it saw the stick, Ctrl+Alt+Del /
       reset starts the previous one, which puts the old kernel back. If it hangs very early, choose
       "Toor7 (previous)" in the boot menu (5 s).
     The Romanian names of Toor7-76 and earlier (NOU, VECHI, PAROLA.TXT, NUCLEU.NOU, Toor7-vechi.elf, limine-inainte.conf,
       toor7=nou/vechi) are still understood, and the files are renamed to the English ones at boot.
     History: Actualizare1..4, 11-14.12.2026.
     Pion & Claude, 11.12.2026 / 15.12.2026 *)

  IMPORT SYSTEM, Out, Fat9, Sched1, Files2, Panel1, KCube, KStart, KTasks, Power1, KRuntime;

  CONST
    NQ = 8;            (* jobs waiting *)
    NJ = 16;           (* lines kept for the page *)
    PIECE = 4096;        (* bytes written to the stick in one piece (with the lock held) *)
    TRIAL = 60000;     (* ms until the new kernel is confirmed *)
    NET = 1; AGAIN = 2; BACK = 3;

  VAR
    qKind, qA, qN: ARRAY NQ OF INTEGER; qName: ARRAY NQ OF ARRAY 64 OF CHAR; nq: INTEGER;
    log: ARRAY NJ OF ARRAY 120 OF CHAR; nlog*: INTEGER;
    ln: ARRAY 120 OF CHAR; nl: INTEGER;
    off: BOOLEAN;   (* Toor7-102: not again, but off *)
    onTrial, rebooting, initStopped: BOOLEAN; tTrial, tReboot, kind: INTEGER;
    line: ARRAY 200 OF CHAR;
    cA, cN: INTEGER;   (* the last file read *)
    password*: ARRAY 24 OF CHAR; tWrong: INTEGER;

  (* ---------- texts ---------- *)
  PROCEDURE L0; BEGIN nl := 0; ln[0] := 0X END L0;
  PROCEDURE LS(s: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) & (nl < LEN(ln) - 1) DO ln[nl] := s[i]; INC(nl); INC(i) END; ln[nl] := 0X
  END LS;
  PROCEDURE LN(v: INTEGER);
    VAR t: ARRAY 12 OF CHAR; k: INTEGER;
  BEGIN IF v < 0 THEN LS("-"); v := -v END;
    k := 0; REPEAT t[k] := CHR(ORD("0") + v MOD 10); v := v DIV 10; INC(k) UNTIL v = 0;
    WHILE (k > 0) & (nl < LEN(ln) - 1) DO DEC(k); ln[nl] := t[k]; INC(nl) END; ln[nl] := 0X
  END LN;
  PROCEDURE Note;   (* to the serial port and the kernel log (Out -> Log1), and for the page *)
    VAR i: INTEGER;
  BEGIN Out.String("Update1: "); Out.String(ln); Out.Ln;
    i := 0; WHILE (i < LEN(ln)) & (ln[i] # 0X) DO log[nlog MOD NJ][i] := ln[i]; INC(i) END; log[nlog MOD NJ][i] := 0X;
    INC(nlog)
  END Note;
  PROCEDURE Say(s: ARRAY OF CHAR); BEGIN L0; LS(s); Note END Say;

  PROCEDURE Line*(k: INTEGER): INTEGER;   (* the address of line k of the log (C string), 0 if it left the window *)
    VAR r: INTEGER;
  BEGIN IF (k >= 0) & (k < nlog) & (nlog - k <= NJ) THEN r := SYSTEM.ADR(log[k MOD NJ][0]) ELSE r := 0 END
    RETURN r
  END Line;

  PROCEDURE Cop(s: ARRAY OF CHAR; VAR d: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) & (i < LEN(d) - 1) DO d[i] := s[i]; INC(i) END; d[i] := 0X
  END Cop;
  PROCEDURE Ad(VAR d: ARRAY OF CHAR; s: ARRAY OF CHAR);
    VAR i, k: INTEGER;
  BEGIN k := 0; WHILE d[k] # 0X DO INC(k) END;
    i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) & (k < LEN(d) - 1) DO d[k] := s[i]; INC(k); INC(i) END; d[k] := 0X
  END Ad;
  PROCEDURE AdC(VAR d: ARRAY OF CHAR; c: CHAR);
    VAR k: INTEGER;
  BEGIN k := 0; WHILE d[k] # 0X DO INC(k) END; IF k < LEN(d) - 1 THEN d[k] := c; d[k + 1] := 0X END
  END AdC;
  PROCEDURE CopM(a: INTEGER; VAR d: ARRAY OF CHAR);   (* a C string from memory *)
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(d) - 1) & (SYSTEM.GET8(a + i) # 0) DO d[i] := CHR(SYSTEM.GET8(a + i)); INC(i) END; d[i] := 0X
  END CopM;
  PROCEDURE Lower(c: CHAR): CHAR;
  BEGIN IF (c >= "A") & (c <= "Z") THEN c := CHR(ORD(c) + 32) END; RETURN c
  END Lower;
  PROCEDURE Same(a, b: ARRAY OF CHAR): BOOLEAN;   (* ignoring case *)
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(a) - 1) & (a[i] # 0X) & (Lower(a[i]) = Lower(b[i])) DO INC(i) END
    RETURN Lower(a[i]) = Lower(b[i])
  END Same;
  PROCEDURE GoodName(s: ARRAY OF CHAR): BOOLEAN;   (* no directories, no ".." *)
    VAR i: INTEGER; ok: BOOLEAN;
  BEGIN ok := (s[0] # 0X) & (s[0] # "."); i := 0;
    WHILE (i < LEN(s)) & (s[i] # 0X) DO IF (s[i] = "/") OR (s[i] = 5CX) OR (s[i] < " ") THEN ok := FALSE END; INC(i) END
    RETURN ok
  END GoodName;

  (* ---------- the files on the stick (Fat7, with the lock held piece by piece: the other tasks run in between) ---------- *)
  PROCEDURE Exists(path: ARRAY OF CHAR): BOOLEAN;
    VAR h: INTEGER;
  BEGIN Sched1.Lock; h := Fat9.Open(path); IF h >= 0 THEN Fat9.Close(h) END; Sched1.Unlock
    RETURN h >= 0
  END Exists;

  PROCEDURE ReadFile(path: ARRAY OF CHAR): BOOLEAN;   (* the whole file in memory: cA, cN (cA to be freed) *)
    VAR h, n, i, c: INTEGER; ok: BOOLEAN;
  BEGIN cA := 0; cN := 0; ok := FALSE;
    Sched1.Lock; h := Fat9.Open(path); Sched1.Unlock;
    IF h >= 0 THEN
      n := 0; c := 0;
      WHILE c >= 0 DO Sched1.Lock; i := 0; WHILE (i < PIECE) & (c >= 0) DO c := Fat9.Read(h); IF c >= 0 THEN INC(n) END; INC(i) END; Sched1.Unlock END;
      Sched1.Lock; Fat9.Close(h); h := Fat9.Open(path); Sched1.Unlock;
      cA := KCube.Alloc(n + 1);
      IF (cA # 0) & (h >= 0) THEN
        i := 0;
        WHILE i < n DO
          Sched1.Lock; c := 0; WHILE (c < PIECE) & (i < n) DO SYSTEM.PUT8(cA + i, Fat9.Read(h)); INC(i); INC(c) END; Sched1.Unlock
        END;
        cN := n; ok := TRUE
      END;
      IF h >= 0 THEN Sched1.Lock; Fat9.Close(h); Sched1.Unlock END
    END
    RETURN ok
  END ReadFile;

  PROCEDURE WriteFile(path: ARRAY OF CHAR; a, n: INTEGER): BOOLEAN;   (* writes, then reads back and compares *)
    VAR h, i, c: INTEGER; ok: BOOLEAN;
  BEGIN
    Sched1.Lock; h := Fat9.Create(path); Sched1.Unlock;
    ok := h >= 0;
    IF ok THEN
      i := 0;
      WHILE i < n DO Sched1.Lock; c := 0; WHILE (c < PIECE) & (i < n) DO Fat9.Write(h, SYSTEM.GET8(a + i)); INC(i); INC(c) END; Sched1.Unlock END;
      Sched1.Lock; Fat9.Close(h); Sched1.Unlock;
      Sched1.Lock; h := Fat9.Open(path); Sched1.Unlock;
      ok := h >= 0; i := 0;
      WHILE ok & (i < n) DO
        Sched1.Lock; c := 0; WHILE ok & (c < PIECE) & (i < n) DO ok := Fat9.Read(h) = SYSTEM.GET8(a + i); INC(i); INC(c) END; Sched1.Unlock
      END;
      IF ok THEN Sched1.Lock; ok := Fat9.Read(h) = -1; Sched1.Unlock END;
      IF h >= 0 THEN Sched1.Lock; Fat9.Close(h); Sched1.Unlock END
    END
    RETURN ok
  END WriteFile;

  PROCEDURE CopyFile(from, to: ARRAY OF CHAR): BOOLEAN;
    VAR ok: BOOLEAN;
  BEGIN ok := ReadFile(from);
    IF ok THEN ok := WriteFile(to, cA, cN); KCube.Free(cA); cA := 0 END
    RETURN ok
  END CopyFile;

  PROCEDURE Delete(path: ARRAY OF CHAR);
    VAR ok: BOOLEAN;
  BEGIN Sched1.Lock; ok := Fat9.Delete(path); Sched1.Unlock
  END Delete;

  PROCEDURE Dirs;
    VAR ok: BOOLEAN;
  BEGIN Sched1.Lock; ok := Fat9.MakeDir("PIXIPOGO"); ok := Fat9.MakeDir("PIXIPOGO/NEW"); ok := Fat9.MakeDir("PIXIPOGO/OLD"); Sched1.Unlock
  END Dirs;

  (* ---------- what kind of file ---------- *)
  PROCEDURE Elf(a, n: INTEGER): BOOLEAN;   (* ELF64, x86-64 *)
  BEGIN RETURN (n > 64) & (SYSTEM.GET8(a) = 7FH) & (SYSTEM.GET8(a + 1) = ORD("E")) & (SYSTEM.GET8(a + 2) = ORD("L"))
      & (SYSTEM.GET8(a + 3) = ORD("F")) & (SYSTEM.GET8(a + 4) = 2) & (SYSTEM.GET8(a + 18) = 3EH) & (SYSTEM.GET8(a + 19) = 0)
  END Elf;

  PROCEDURE Lo(a: INTEGER): INTEGER; BEGIN RETURN SYSTEM.GET8(a) + SYSTEM.GET8(a + 1) * 100H END Lo;

  PROCEDURE IsKernel(a, n: INTEGER): BOOLEAN;   (* a multiboot 1 header in the first 8 KB: magic + flags + checksum = 0 *)
    VAR i, lo, hi: INTEGER; yes: BOOLEAN;
  BEGIN yes := FALSE; i := 0;
    WHILE ~yes & (i + 12 <= n) & (i < 8192) DO
      IF (SYSTEM.GET8(a + i) = 02H) & (SYSTEM.GET8(a + i + 1) = 0B0H) & (SYSTEM.GET8(a + i + 2) = 0ADH) & (SYSTEM.GET8(a + i + 3) = 1BH) THEN
        lo := Lo(a + i) + Lo(a + i + 4) + Lo(a + i + 8);   (* 32-bit sum, in halves *)
        hi := Lo(a + i + 2) + Lo(a + i + 6) + Lo(a + i + 10) + lo DIV 10000H;
        yes := (lo MOD 10000H = 0) & (hi MOD 10000H = 0)
      END;
      i := i + 4
    END
    RETURN yes
  END IsKernel;

  (* ---------- limine.conf ---------- *)
  PROCEDURE Words;   (* the command line, without "toor7=..." *)
    VAR a, i, k, j: INTEGER; w: ARRAY 64 OF CHAR;
  BEGIN a := KStart.CmdLine(); line[0] := 0X; kind := 0; i := 0;
    WHILE (i < 190) & (SYSTEM.GET8(a + i) # 0) DO
      WHILE SYSTEM.GET8(a + i) = ORD(" ") DO INC(i) END;
      k := 0; WHILE (SYSTEM.GET8(a + i) # 0) & (SYSTEM.GET8(a + i) # ORD(" ")) DO IF k < 63 THEN w[k] := CHR(SYSTEM.GET8(a + i)); INC(k) END; INC(i) END;
      w[k] := 0X;
      IF Same(w, "toor7=new") OR Same(w, "toor7=nou") OR Same(w, "tor7=nou") THEN kind := 1
      ELSIF Same(w, "toor7=old") OR Same(w, "toor7=vechi") OR Same(w, "tor7=vechi") THEN kind := 2
      ELSIF Same(w, "disk") THEN (* the Gate says it again when it starts us from the disk *)
      ELSIF k > 0 THEN j := 0; WHILE line[j] # 0X DO INC(j) END; IF j > 0 THEN Ad(line, " ") END; Ad(line, w)
      END
    END
  END Words;

  PROCEDURE Conf(defaultNew: BOOLEAN): BOOLEAN;
    VAR b, n, i, k, d, s: INTEGER; hasNew, hasOld, ok, ours: BOOLEAN; t: ARRAY 2600 OF CHAR;
  BEGIN
    ours := FALSE;   (* is limine.conf ours? if not (a new stick / written by Stick1), we keep it as "before" *)
    IF ReadFile("limine.conf") THEN
      ours := (cN > 20) & (SYSTEM.GET8(cA) = ORD("#")) & (SYSTEM.GET8(cA + 2) = ORD("T")) & (SYSTEM.GET8(cA + 3) = ORD("O"))
        & (((SYSTEM.GET8(cA + 4) = ORD("R")) & (SYSTEM.GET8(cA + 5) = ORD("7"))) OR ((SYSTEM.GET8(cA + 4) = ORD("O")) & (SYSTEM.GET8(cA + 5) = ORD("R"))));   (* "# TOR7:" or "# TOOR7:" *)
      KCube.Free(cA); cA := 0
    END;
    IF ~ours OR ~Exists("limine-before.conf") THEN
      IF CopyFile("limine.conf", "limine-before.conf") THEN Say("the stick's limine.conf is kept in limine-before.conf") END
    END;
    hasNew := Exists("Toor7.elf"); hasOld := Exists("Toor7-old.elf");
    IF defaultNew & hasNew THEN d := 1 ELSIF hasNew THEN d := 2 ELSE d := 1 END;
    t := "# TOOR7: UPDATES (written by the kernel; the previous one is in limine-before.conf)"; AdC(t, 0AX);
    Ad(t, "timeout: 5"); AdC(t, 0AX);
    IF (d = 1) & hasNew OR (d = 2) & hasOld THEN   (* otherwise no default: the Gate then takes the newest of the old entries (Toor7-91; before, it was the first one, 77) *)
      Ad(t, "default_entry: "); k := 0; WHILE t[k] # 0X DO INC(k) END; t[k] := CHR(ORD("0") + d); t[k + 1] := 0X; AdC(t, 0AX)
    END;
    IF hasNew THEN
      AdC(t, 0AX); Ad(t, "/Toor7 (updated)"); AdC(t, 0AX); Ad(t, "    protocol: multiboot1"); AdC(t, 0AX);
      Ad(t, "    path: boot():/Toor7.elf"); AdC(t, 0AX); Ad(t, "    cmdline: "); Ad(t, line); Ad(t, " toor7=new"); AdC(t, 0AX)
    END;
    IF hasOld THEN
      AdC(t, 0AX); Ad(t, "/Toor7 (previous)"); AdC(t, 0AX); Ad(t, "    protocol: multiboot1"); AdC(t, 0AX);
      Ad(t, "    path: boot():/Toor7-old.elf"); AdC(t, 0AX); Ad(t, "    cmdline: "); Ad(t, line); Ad(t, " toor7=old"); AdC(t, 0AX)
    END;
    k := 0; WHILE t[k] # 0X DO INC(k) END;
    n := 0; b := 0;
    IF ReadFile("limine-before.conf") THEN b := cA; n := cN END;
    i := 0; s := -1;   (* the old entries: from the first line that starts with "/" *)
    WHILE (s < 0) & (i < n) DO
      IF (SYSTEM.GET8(b + i) = ORD("/")) & ((i = 0) OR (SYSTEM.GET8(b + i - 1) = 10)) THEN s := i END; INC(i)
    END;
    IF s >= 0 THEN
      t[k] := 0AX; INC(k);
      WHILE (s < n) & (k < LEN(t) - 1) DO t[k] := CHR(SYSTEM.GET8(b + s)); INC(k); INC(s) END
    END;
    t[k] := 0X;
    IF b # 0 THEN KCube.Free(b); cA := 0 END;
    ok := WriteFile("limine.conf", SYSTEM.ADR(t[0]), k);
    L0; LS("limine.conf: default entry "); LN(d);
    IF hasNew & (d = 1) THEN LS(" (Toor7 updated)") ELSIF hasOld & (d = 2) THEN LS(" (Toor7 previous)") ELSE LS(": the newest of the entries from before") END;
    IF ~ok THEN LS(" - COULD NOT WRITE!") END;
    Note
    RETURN ok
  END Conf;

  (* ---------- installing ---------- *)
  PROCEDURE Restart(name: ARRAY OF CHAR; initId: INTEGER);   (* the tasks that run the fairy "name" *)
    VAR id, k, i, r, f: INTEGER; pn, p: ARRAY 80 OF CHAR;
  BEGIN
    FOR id := 1 TO 63 DO
      IF KTasks.Program(id) & Sched1.Alive(id) & (Sched1.Name(id) # 0) THEN
        CopM(Sched1.Name(id), pn);
        k := 0; WHILE (pn[k] # 0X) & (pn[k] # "@") DO p[k] := pn[k]; INC(k) END; p[k] := 0X;
        IF Same(p, name) THEN
          f := Panel1.Kind(id);
          IF (pn[k] = 0X) & (f = 1) THEN Ad(pn, "@half") ELSIF (pn[k] = 0X) & (f = 2) THEN Ad(pn, "@quarter") ELSIF pn[k] = 0X THEN Ad(pn, "@full") END;
          IF Sched1.Stop(id) THEN
            L0; LS("stopped task "); LN(id); LS(" ("); LS(pn); LS(")");
            IF id = initId THEN initStopped := TRUE; LS("; the kernel starts it again")
            ELSE
              i := 0; WHILE i < 200 DO Sched1.Clean; Sched1.Sleep(5); i := i + 5 END;
              r := KStart.Start(SYSTEM.ADR(pn), 10);
              IF r >= 0 THEN LS(", started again as task "); LN(r) ELSE LS(", did not start again ("); LN(r); LS(")") END
            END;
            Note
          END
        END
      END
    END
  END Restart;

  PROCEDURE PutFairy(name: ARRAY OF CHAR; a, n, initId: INTEGER);
    VAR c, v: ARRAY 100 OF CHAR;
  BEGIN
    c := "PIXIPOGO/"; Ad(c, name); v := "PIXIPOGO/OLD/"; Ad(v, name);
    IF Exists(c) THEN
      IF CopyFile(c, v) THEN L0; LS("the old one is in "); LS(v); Note ELSE Say("could not keep the old one - changing nothing"); n := -1 END
    END;
    IF n >= 0 THEN
      IF WriteFile(c, a, n) THEN
        L0; LS(name); LS(": installed ("); LN(n); LS(" bytes, verified)"); Note;
        Restart(name, initId)
      ELSE Say("writing the fairy to the stick went wrong; repeat or type 'back NAME'")
      END
    END
  END PutFairy;

  PROCEDURE PutKernel(a, n: INTEGER);
    VAR ok: BOOLEAN; m: ARRAY 4 OF CHAR;
  BEGIN ok := TRUE;
    IF Exists("Toor7.elf") THEN
      ok := CopyFile("Toor7.elf", "Toor7-old.elf");
      IF ok THEN Say("previous /Toor7.elf -> /Toor7-old.elf") ELSE Say("could not keep the previous kernel - changing nothing") END
    END;
    IF ok THEN
      IF WriteFile("Toor7.elf", a, n) THEN
        L0; LS("the new kernel is /Toor7.elf ("); LN(n); LS(" bytes, verified)"); Note;
        m := "1"; ok := WriteFile("PIXIPOGO/KERNEL.NEW", SYSTEM.ADR(m[0]), 1);
        IF Conf(TRUE) THEN Say("reboot ('reboot' or the button on the page) to try it") END
      ELSE Say("writing the kernel went wrong; limine.conf stays as it was")
      END
    END
  END PutKernel;

  PROCEDURE Install(name: ARRAY OF CHAR; a, n, initId: INTEGER);
  BEGIN
    IF IsKernel(a, n) & Elf(a, n) THEN L0; LS(name); LS(": is a kernel (multiboot)"); Note; PutKernel(a, n)
    ELSIF Elf(a, n) THEN PutFairy(name, a, n, initId)
    ELSE L0; LS(name); LS(": is not ELF64 x86-64 - not installing it (it stays in PIXIPOGO/NEW/)"); Note
    END
  END Install;

  PROCEDURE Back(name: ARRAY OF CHAR; initId: INTEGER);
    VAR c, v: ARRAY 100 OF CHAR; a, n: INTEGER;
  BEGIN
    IF (Same(name, "kernel") OR Same(name, "nucleu")) THEN   (* swaps /Toor7.elf and /Toor7-old.elf *)
      IF ReadFile("Toor7-old.elf") THEN
        a := cA; n := cN;
        IF CopyFile("Toor7.elf", "Toor7-old.elf") & WriteFile("Toor7.elf", a, n) THEN
          Say("the previous kernel is /Toor7.elf again (the other one is in /Toor7-old.elf)");
          IF Conf(TRUE) THEN Say("reboot to use it") END
        ELSE Say("swapping the kernels did not work")
        END;
        KCube.Free(a)
      ELSE Say("/Toor7-old.elf does not exist")
      END
    ELSE
      c := "PIXIPOGO/"; Ad(c, name); v := "PIXIPOGO/OLD/"; Ad(v, name);
      IF ReadFile(v) THEN
        a := cA; n := cN;
        IF WriteFile(c, a, n) THEN L0; LS(name); LS(": is the old one again"); Note; Restart(name, initId)
        ELSE Say("could not put the old one back")
        END;
        KCube.Free(a)
      ELSE L0; LS("does not exist: "); LS(v); Note
      END
    END
  END Back;

  (* ---------- what the others call ---------- *)
  PROCEDURE Stick(): BOOLEAN;
    VAR r: BOOLEAN;
  BEGIN Sched1.Lock; r := Files2.OnStick(); Sched1.Unlock; RETURN r
  END Stick;

  PROCEDURE Put*(kind, nameAdr, a, n: INTEGER): BOOLEAN;   (* a new job (kind NET: a/n are ours from now on) *)
    VAR ok: BOOLEAN;
  BEGIN Sched1.Lock;
    ok := nq < NQ;
    IF ok THEN qKind[nq] := kind; qA[nq] := a; qN[nq] := n; CopM(nameAdr, qName[nq]); INC(nq) END;
    Sched1.Unlock
    RETURN ok
  END Put;

  PROCEDURE FromNet*(nameAdr, a, n: INTEGER): BOOLEAN; BEGIN RETURN Put(NET, nameAdr, a, n) END FromNet;
  PROCEDURE Again*(nameAdr: INTEGER): BOOLEAN; BEGIN RETURN Put(AGAIN, nameAdr, 0, 0) END Again;
  PROCEDURE PutBack*(nameAdr: INTEGER): BOOLEAN; BEGIN RETURN Put(BACK, nameAdr, 0, 0) END PutBack;
  PROCEDURE AskReboot*; BEGIN off := FALSE; rebooting := TRUE; tReboot := Sched1.Ticks() END AskReboot;
  PROCEDURE AskOff*; BEGIN off := TRUE; rebooting := TRUE; tReboot := Sched1.Ticks() END AskOff;
  PROCEDURE Busy*(): BOOLEAN; BEGIN RETURN nq > 0 END Busy;

  PROCEDURE InitOprit*(): BOOLEAN;   (* the first program was stopped for an update (once) *)
    VAR r: BOOLEAN;
  BEGIN r := initStopped; initStopped := FALSE; RETURN r
  END InitOprit;

  PROCEDURE List*;   (* what is in NEW and OLD, to the log *)
  BEGIN
    Out.String("Update: PIXIPOGO/NEW:"); Out.Ln; Sched1.Lock; Fat9.List("PIXIPOGO/NEW"); Sched1.Unlock;
    Out.String("Update: PIXIPOGO/OLD:"); Out.Ln; Sched1.Lock; Fat9.List("PIXIPOGO/OLD"); Sched1.Unlock;
    IF Exists("Toor7.elf") THEN Say("/Toor7.elf exists (the updated kernel)") END;
    IF Exists("Toor7-old.elf") THEN Say("/Toor7-old.elf exists (the previous kernel)") END;
    IF onTrial THEN Say("this kernel is on trial (confirmed after 60 s)") END
  END List;

  PROCEDURE LoadPassword;   (* PIXIPOGO/PASSWORD.TXT: the first word; if it is missing, we make it *)
    VAR i, k, x: INTEGER; t: ARRAY 160 OF CHAR;
  BEGIN password[0] := 0X;
    IF ReadFile("PIXIPOGO/PASSWORD.TXT") THEN
      i := 0; WHILE (i < cN) & (SYSTEM.GET8(cA + i) <= 32) DO INC(i) END;
      k := 0; WHILE (i < cN) & (SYSTEM.GET8(cA + i) > 32) & (k < LEN(password) - 1) DO password[k] := CHR(SYSTEM.GET8(cA + i)); INC(k); INC(i) END;
      password[k] := 0X; KCube.Free(cA); cA := 0
    END;
    IF password[0] = 0X THEN
      x := KRuntime.Tsc() DIV 16 MOD 1000000; IF x < 0 THEN x := -x END;
      x := (x * 7919 + Sched1.Ticks() * 31) MOD 1000000; IF x < 0 THEN x := -x END;
      FOR k := 5 TO 0 BY -1 DO password[k] := CHR(ORD("0") + x MOD 10); x := x DIV 10 END; password[6] := 0X;
      t := ""; Ad(t, password); AdC(t, 0DX); AdC(t, 0AX);
      Ad(t, "# password for http://IP/update - you can change it (the first word in the file)"); AdC(t, 0DX); AdC(t, 0AX);
      k := 0; WHILE t[k] # 0X DO INC(k) END;
      IF WriteFile("PIXIPOGO/PASSWORD.TXT", SYSTEM.ADR(t[0]), k) THEN Say("made a new password for updates, in PIXIPOGO/PASSWORD.TXT") END
    END;
    L0; LS("password for updates over the network: "); LS(password); Note
  END LoadPassword;

  PROCEDURE Check*(adr: INTEGER): BOOLEAN;   (* is the password sent (C string) right? *)
    VAR i: INTEGER; ok: BOOLEAN;
  BEGIN
    ok := (password[0] # 0X) & (Sched1.Ticks() - tWrong > 2000);
    IF ok THEN
      i := 0; WHILE (password[i] # 0X) & (SYSTEM.GET8(adr + i) = ORD(password[i])) DO INC(i) END;
      ok := (password[i] = 0X) & (SYSTEM.GET8(adr + i) = 0);
      IF ~ok THEN tWrong := Sched1.Ticks(); Say("someone sent a wrong password") END
    END
    RETURN ok
  END Check;

  PROCEDURE Migrate(from, to: ARRAY OF CHAR);   (* MIGRATE: an old Romanian name becomes the English one *)
  BEGIN
    IF Exists(from) & ~Exists(to) & CopyFile(from, to) THEN Delete(from); L0; LS("renamed /"); LS(from); LS(" -> /"); LS(to); Note END
  END Migrate;

  PROCEDURE Start*;   (* once, after the kernel saw the stick *)
  BEGIN
    Words;
    IF Stick() THEN
      Dirs; Migrate("PIXIPOGO/PAROLA.TXT", "PIXIPOGO/PASSWORD.TXT"); LoadPassword;
      Migrate("Toor7-vechi.elf", "Toor7-old.elf"); Migrate("limine-inainte.conf", "limine-before.conf"); Migrate("PIXIPOGO/NUCLEU.NOU", "PIXIPOGO/KERNEL.NEW");
      IF Exists("Tor7.elf") & ~Exists("Toor7.elf") THEN   (* from Tor7-45: the old names *)
        IF CopyFile("Tor7.elf", "Toor7.elf") THEN Delete("Tor7.elf"); Say("moved /Tor7.elf -> /Toor7.elf") END;
        IF Exists("Tor7-vechi.elf") & CopyFile("Tor7-vechi.elf", "Toor7-old.elf") THEN Delete("Tor7-vechi.elf"); Say("moved /Tor7-vechi.elf -> /Toor7-old.elf") END;
        IF ~Exists("PIXIPOGO/KERNEL.NEW") & Conf(TRUE) THEN END
      END;
      IF Exists("PIXIPOGO/KERNEL.NEW") THEN
        IF kind = 1 THEN
          Say("first boot of the new kernel: the default goes back to the previous one until confirmed (60 s)");
          IF Conf(FALSE) THEN onTrial := TRUE; tTrial := Sched1.Ticks() END
        ELSE
          Say("the new kernel did not reach confirmation; the previous one started");
          IF (kind = 2) & Exists("Toor7-old.elf") THEN
            IF CopyFile("Toor7-old.elf", "Toor7.elf") THEN Say("put the previous kernel back in /Toor7.elf") END
          ELSIF kind = 0 THEN Delete("Toor7.elf"); Say("removed /Toor7.elf (it was not good)")
          END;
          Delete("PIXIPOGO/KERNEL.NEW");
          IF Conf(TRUE) THEN END
        END
      END
    END
  END Start;

  PROCEDURE Work*(initId: INTEGER);   (* from the kernel loop (Toor7), not from the network *)
    VAR fl, a, n, i: INTEGER; name, c: ARRAY 100 OF CHAR;
  BEGIN
    IF onTrial & (Sched1.Ticks() - tTrial > TRIAL) THEN
      onTrial := FALSE;
      Delete("PIXIPOGO/KERNEL.NEW");
      IF Conf(TRUE) THEN Say("the new kernel has run for 60 s: confirmed, stays the default") END
    END;
    IF rebooting & ~(nq > 0) & (Sched1.Ticks() - tReboot > 1000) THEN IF off THEN Say("switching off..."); Power1.Off ELSE Say("rebooting...") END; KRuntime.Reboot END;
    IF nq > 0 THEN
      fl := qKind[0]; a := qA[0]; n := qN[0]; Cop(qName[0], name);
      Sched1.Lock; FOR i := 1 TO nq - 1 DO qKind[i - 1] := qKind[i]; qA[i - 1] := qA[i]; qN[i - 1] := qN[i]; qName[i - 1] := qName[i] END; DEC(nq); Sched1.Unlock;
      IF ~Stick() THEN Say("no stick: nowhere to put the update")
      ELSIF ~GoodName(name) THEN L0; LS("unsuitable name: '"); LS(name); LS("'"); Note
      ELSIF fl = NET THEN
        Dirs; c := "PIXIPOGO/NEW/"; Ad(c, name);
        L0; LS("received "); LS(name); LS(" ("); LN(n); LS(" bytes) over the network"); Note;
        IF WriteFile(c, a, n) THEN Install(name, a, n, initId); Delete(c)
        ELSE Say("could not write to PIXIPOGO/NEW/ (stick full?)")
        END
      ELSIF fl = AGAIN THEN
        c := "PIXIPOGO/NEW/"; Ad(c, name);
        IF ReadFile(c) THEN a := cA; n := cN; Install(name, a, n, initId); Delete(c)
        ELSE L0; LS("can't find "); LS(c); Note
        END
      ELSIF fl = BACK THEN Back(name, initId); a := 0
      END;
      IF a # 0 THEN KCube.Free(a) END
    END
  END Work;

BEGIN
  nq := 0; nlog := 0; password[0] := 0X; tWrong := -100000; onTrial := FALSE; rebooting := FALSE; initStopped := FALSE; kind := 0; cA := 0
END Update1.
