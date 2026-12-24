# patch93.py DIR: the sources of Toor7-92 (kernel) -> Toor7-93. Every change is an exact text that must be there once.
import sys,os,shutil
d=sys.argv[1]; here=os.path.dirname(os.path.abspath(__file__))
def rd(f): return open(os.path.join(d,f),encoding='utf-8').read()
def wr(f,s): open(os.path.join(d,f),'w',encoding='utf-8').write(s)
S={}
def r(f,a,b,c=1):
    if f not in S: S[f]=rd(f)
    assert S[f].count(a)==c,(f,a[:90],S[f].count(a)); S[f]=S[f].replace(a,b)
for f in ('link1.s','KLink.Mod'): shutil.copy(os.path.join(here,f),os.path.join(d,f))
# ---------- kernel.S
r('kernel.S','	.include "bridge1.s"\n','	.include "bridge1.s"\n	.include "link1.s"\n')
r('kernel.S','''	mov	%rsp, %rdi
	and	$-16, %rsp
	call	exc20_report                /* ring 3 -> stops the task; kernel -> stops everything */
''','''	mov	%rsp, %rdi
	call	link_exc                    /* Toor7-93: a program that takes care of its own traps (the Oberon) goes on at its handler */
	test	%eax, %eax
	jnz	2f
	mov	%rsp, %rdi
	and	$-16, %rsp
	call	exc20_report                /* ring 3 -> stops the task; kernel -> stops everything */
''')
r('kernel.S','''1:	cli
	hlt
	jmp	1b

	.globl	exc18_0
''','''1:	cli
	hlt
	jmp	1b
2:	popq	%r15
	popq	%r14
	popq	%r13
	popq	%r12
	popq	%r11
	popq	%r10
	popq	%r9
	popq	%r8
	popq	%rbp
	popq	%rdi
	popq	%rsi
	popq	%rdx
	popq	%rcx
	popq	%rbx
	popq	%rax
	addq	$16, %rsp
	iretq

	.globl	exc18_0
''')
r('kernel.S','''	call	p7_fs_switch              /* the FS of the Linux program that continues */
	fxrstor	(%rsp)
''','''	call	p7_fs_switch              /* the FS of the Linux program that continues */
	call	link_tick                 /* Toor7-93: Ctrl+C for a command of the Oberon */
	fxrstor	(%rsp)
''')
r('kernel.S','''	movl	%eax, %edi
	call	s49
	movq	O_IN(%rax), %rdx
	testq	%rdx, %rdx
	jz	5f
	movl	mb49(%rip), %ecx
''','''	movl	%eax, %edi
	movl	%eax, %r12d
	call	s49
	movq	O_IN(%rax), %rdx
	testq	%rdx, %rdx
	jz	5f
	movl	mb49(%rip), %ecx
''')
r('kernel.S','''	movl	frozen49+64(%rip), %esi
	call	"Keyboard1.Forward"
''','''	movl	frozen49+64(%rip), %esi
	movl	%r12d, %edx
	call	"Keyboard1.Forward"
''')
S['kernel.S']=S['kernel.S'].replace('Toor7-92: no C','Toor7-93: no C')
# ---------- bridge1.s: a task that ended
r('bridge1.s','''	movslq	%edi, %rbx
	movq	%rbx, %rdi
	call	p7_child_clean
''','''	movslq	%edi, %rbx
	call	link_clean                         /* Toor7-93: link1.s */
	movq	%rbx, %rdi
	call	p7_child_clean
''')
# ---------- Keyboard1
r('Keyboard1.Mod','''  IMPORT SYSTEM, KPixels, KRuntime;''','''  IMPORT SYSTEM, KPixels, KRuntime, KLink;''')
r('Keyboard1.Mod','''slowly at first, then faster; 5 is the button (it can be held, to drag), 0 is a hold that stays until 0 or 5. Pion''','''slowly at first, then faster; 5 is the button (it can be held, to drag), 0 is a hold that stays until 0 or 5.
     Toor7-93, for the Oberon: a fairy also gets [4] all the buttons (1 left, 2 right, 4 middle) and [5] what is held down (1 Shift, 2 Ctrl,
     4 Alt); new keys: Ctrl+Enter = 10, F9 .. F12 = 1139 .. 1142 (F1 .. F8 are the panels); Ctrl+C also stops the command that runs. Pion''')
r('Keyboard1.Mod','''    mn, mx, my, mdown, tLast: INTEGER;''','''    mn, mx, my, mdown, mall, tLast: INTEGER;''')
r('Keyboard1.Mod','''          ELSIF k = 28 THEN Key(1066)
          ELSIF k = 14''','''          ELSIF k = 28 THEN IF ctrl THEN Key(10) ELSE Key(1066) END
          ELSIF (k = 67) OR (k = 68) THEN Key(1072 + k)       (* F9, F10 *)
          ELSIF (k = 87) OR (k = 88) THEN Key(1054 + k)       (* F11, F12 *)
          ELSIF k = 14''')
r('Keyboard1.Mod','''          mdown := b
''','''          mdown := b; mall := pk[0] MOD 8
''')
r('Keyboard1.Mod','''  PROCEDURE Forward*(dst, from: INTEGER);
    VAR n, c, code: INTEGER;
  BEGIN n := In(16); SYSTEM.PUT32(dst + 124, QSIGN);''','''  PROCEDURE Forward*(dst, from, id: INTEGER);   (* id: which program it is *)
    VAR n, c, code: INTEGER;
  BEGIN n := In(16);
    code := mall; IF ~ODD(code) & (In(0) # 0) THEN INC(code) END; SYSTEM.PUT32(dst + 16, code);
    code := 0; IF shift THEN code := 1 END; IF ctrl THEN code := code + 2 END; IF alt THEN code := code + 4 END; SYSTEM.PUT32(dst + 20, code);
    SYSTEM.PUT32(dst + 124, QSIGN);''')
r('Keyboard1.Mod','''      INC(from); code := In(QBASE + from MOD QLEN);
''','''      INC(from); code := In(QBASE + from MOD QLEN); IF code = 3 THEN KLink.Break(id) END;
''')
r('Keyboard1.Mod','''mdown := In(0); padDown''','''mdown := In(0); mall := mdown; padDown''')
# ---------- Call1: call 15
r('Call1.Mod','''  IMPORT SYSTEM, Out, File, Files2, Sched1, Cube1, Elf4, KSpace, Net2, KZone;''','''  IMPORT SYSTEM, Out, File, Files2, Sched1, Cube1, Elf4, KSpace, Net2, KZone, Pipe1, KLink, Log1;''')
r('Call1.Mod','''     Paths are as in Linux: "/" is the root''','''      15 link(kind, ...) (Toor7-93) - other programs and the console, for the Oberon:
          0 start(words, n, count): a program (for Linux, or a fairy) with its words, its input and its output pipes of the one that calls
            -> task + 64 * input pipe + 1024 * output pipe; -1 no such file, -2 not a program, -4 no room
          1 read(pipe, buf, cap): how many, 0 = nothing yet, -1 = the end     2 write(pipe, buf, n): how many, -1 = nobody reads
          3 state(task): -1 it runs, else the code it ended with (256 + n: stopped)     4 stop(task), only one that it started
          5 close(pipe)     6 line(buf, cap): the line typed on F1 or on the phone, -1 = none; who asks takes them all
          7 trap(handler, armed): its traps come to the handler, Ctrl+C too when the flag at armed is not 0
          8 word(text): the kernel does it (help, tasks, server ...); the number of the first line of its answer in the log
          10 log(k, buf, cap): line k of the answer to the last word, -1 = no more
     Paths are as in Linux: "/" is the root''')
r('Call1.Mod','''    wd: ARRAY 64, 256 OF CHAR;''','''    word*: ARRAY 200 OF CHAR; asked*: INTEGER;   (* call 15, 8: a word for the kernel; 1 = Kernel1 must do it, 2 = done *)
    log0, log1: INTEGER;                         (* its answer: these lines of the log *)
    wd: ARRAY 64, 256 OF CHAR;''')
r('Call1.Mod','''  (* called from assembly with interrupts enabled''','''  (* ---------- call 15: other programs, the console ---------- *)

  PROCEDURE Answered*(from, to: INTEGER); BEGIN log0 := from; log1 := to; asked := 2 END Answered;   (* from Kernel1 *)

  PROCEDURE StartLinked(m, a, n, count: INTEGER): INTEGER;
    VAR s: ARRAY 256 OF CHAR; b: ARRAY 1700 OF CHAR; r, me, p, q, id, i, k: INTEGER; env: ARRAY 48 OF CHAR;
  BEGIN r := -1; me := Sched1.Current();
    IF Valid(m, 1, a, n) & (n > 1) & (n < 1600) & (count > 0) & Path(m, 1, a, s) THEN
      KSpace.FromProgram(SYSTEM.ADR(b[0]), a, n); b[n - 1] := 0X;
      env := "TOOR7=1|PATH=/PIXIPOGO|HOME=/PIXIPOGO|"; k := n; i := 0;
      WHILE env[i] # 0X DO IF env[i] = "|" THEN b[k] := 0X ELSE b[k] := env[i] END; INC(k); INC(i) END;
      Sched1.Lock;
      p := Pipe1.New(me); q := -1; IF p >= 0 THEN q := Pipe1.New(me) END;
      IF q < 0 THEN r := -4; IF p >= 0 THEN Pipe1.Close(p, 0, me); Pipe1.Close(p, 1, me) END
      ELSE
        Elf4.Args(SYSTEM.ADR(b[0]), k, count); id := Elf4.Start(SYSTEM.ADR(s[0]), 10); Elf4.Args(0, 0, 0);
        IF id < 0 THEN r := id; Pipe1.Close(p, 0, me); Pipe1.Close(p, 1, me); Pipe1.Close(q, 0, me); Pipe1.Close(q, 1, me)
        ELSE
          Inherit(me, id); Pipe1.Give(p, 0, id); Pipe1.Give(q, 1, id); Pipe1.Close(p, 0, me); Pipe1.Close(q, 1, me);
          KLink.Name(id, 0, 300 + 2 * p); KLink.Name(id, 1, 301 + 2 * q); KLink.Name(id, 2, 301 + 2 * q); KLink.Child(id, me);
          r := id + 64 * p + 1024 * q
        END
      END;
      Sched1.Unlock
    END
    RETURN r
  END StartLinked;

  PROCEDURE Link(m, kind, a, b, c: INTEGER): INTEGER;
    VAR r, me, n, i, ms: INTEGER; s: ARRAY 512 OF CHAR;
  BEGIN r := -1; me := Sched1.Current();
    IF kind = 0 THEN r := StartLinked(m, a, b, c)
    ELSIF kind = 1 THEN
      IF Valid(m, 2, b, c) THEN Sched1.Lock; r := Pipe1.Read(a, b, c, me); Sched1.Unlock; IF r = -11 THEN r := 0 ELSIF r <= 0 THEN r := -1 END END
    ELSIF kind = 2 THEN
      IF Valid(m, 2, b, c) THEN Sched1.Lock; r := Pipe1.Write(a, b, c, me); Sched1.Unlock; IF r < 0 THEN r := -1 END END
    ELSIF kind = 3 THEN r := KLink.State(a, me); IF r = -2 THEN r := 0 END
    ELSIF kind = 4 THEN IF KLink.State(a, me) = -1 THEN KLink.Stop(a); r := 0 END
    ELSIF kind = 5 THEN Sched1.Lock; Pipe1.Close(a, 0, me); Pipe1.Close(a, 1, me); Sched1.Unlock; r := 0
    ELSIF kind = 6 THEN n := LEN(s); IF b < n THEN n := b END;
      IF Valid(m, 1, a, b) & (b > 0) THEN Sched1.Lock; r := KLink.Line(me, SYSTEM.ADR(s[0]), n - 1); Sched1.Unlock; IF r >= 0 THEN s[r] := 0X; KSpace.ToProgram(a, SYSTEM.ADR(s[0]), r + 1) END END
    ELSIF kind = 7 THEN IF Valid(m, 1, a, 1) & Valid(m, 2, b, 4) THEN KLink.Trap(me, a, b); r := 0 END
    ELSIF kind = 8 THEN
      IF CName(m, 1, a, s) THEN s[199] := 0X; i := 0; WHILE (asked = 1) & (i < 300) DO Sched1.Sleep(10); INC(i) END;
        i := 0; REPEAT word[i] := s[i]; INC(i) UNTIL s[i - 1] = 0X; log0 := 0; log1 := 0; asked := 1;
        i := 0; WHILE (asked = 1) & (i < 500) DO Sched1.Sleep(10); INC(i) END; asked := 0; r := log0
      END
    ELSIF kind = 10 THEN
      IF (a >= log0) & (a < log1) & Valid(m, 2, b, c) & (c > 0) THEN
        IF Log1.Line(a, s, ms) THEN i := 0; WHILE s[i] # 0X DO INC(i) END; IF i > c - 1 THEN i := c - 1; s[i] := 0X END; KSpace.ToProgram(b, SYSTEM.ADR(s[0]), i + 1); r := i END
      END
    END
    RETURN r
  END Link;

  (* called from assembly with interrupts enabled''')
r('Call1.Mod','''    ELSIF nr = 14 THEN r := Dir(m, a1, a2, a3, a4, a5)
''','''    ELSIF nr = 14 THEN r := Dir(m, a1, a2, a3, a4, a5)
    ELSIF nr = 15 THEN r := Link(m, a1, a2, a3, a4)
''')
# ---------- Kernel1
k='Kernel1.Mod'
r(k,'Toor7-92 kernel - assembly','Toor7-93 kernel - assembly')
r(k,'''       starts Pixipogo; "shell" starts the shell (SHELL.ELF, in Oberon) here while Pixipogo runs on F2 ("exit" ends it).
''','''       starts Pixipogo.
     Toor7-93: the shell is gone. What it did is done in the Oberon (OBERON.ELF, after N. Wirth): "oberon" starts it on its own panel. While it
       runs, the kernel's words are still answered here, and any other line - a command M.P with its parameters, from F1 or from the phone - goes
       to it (KConsole.Give, call 15); Ctrl+C from the phone stops the command that runs in it. The Oberon can ask for the kernel's words too.
''')
r(k,'Remote1, Wifi1, Watch1, Panel1;','Remote1, Wifi1, Watch1, Panel1, Call1, KLink;')
r(k,'''    sid: INTEGER;   (* the shell started with "shell" (-1 = none) *)
''','''    oid: INTEGER;   (* the Oberon started with "oberon" (-1 = none) *)
''')
r(k,'''    IF sid >= 0 THEN   (* the shell started by hand *)
      IF ~Sched1.Alive(sid) THEN sid := -1; terminal := FALSE; dirty := TRUE; R0; RS("the shell ended"); Note
      ELSIF ~terminal & KConsole.Linux(sid) THEN terminal := TRUE; dirty := TRUE
      END
    END;
''','''    IF (oid >= 0) & ~Sched1.Alive(oid) THEN oid := -1; R0; RS("the Oberon ended ('oberon' starts it again)"); Note END;
''')
r(k,'''  PROCEDURE Tasks;   (* the task list''','''  PROCEDURE Oberon;   (* its panel; if it does not run, it starts *)
    VAR t: INTEGER;
  BEGIN t := KLink.Taker(); IF t < 0 THEN t := oid END;
    IF (t >= 0) & Sched1.Alive(t) THEN KStart.Show(KStart.Panel(t)) ELSE oid := StartOne("OBERON.ELF") END
  END Oberon;

  PROCEDURE Tasks;   (* the task list''')
r(k,'''      R0; RS("FILES    ls cat more cp mv rm mkdir rmdir touch find du stat cmp diff tee"); Say;
      R0; RS("TEXT     grep sed head tail sort uniq wc cut tr tac rev nl xxd md5sum sha256sum"); Say;
      R0; RS("SHELL    cd pwd echo calc seq date sleep time set wget sh ...   > >> < | && ; if for while"); Say;
      R0; RS("         ./NAME.ELF = a program   NAME.SH = a script   help WORD = more about a command"); Say;
      R0; RS("KERNEL   server  disk  tasks  wifi  start NAME.ELF  stop ID  clear  updates  update NAME  reboot"); Say;
''','''      R0; RS("KERNEL   oberon  pixipogo  server  disk  tasks  wifi  start NAME.ELF  stop ID  clear  updates  update NAME  reboot"); Say;
''')
r(k,'''      IF Net2.address[0] # 0X THEN R0; RS("PHONE    http://"); RS(Net2.address); RS("/files   password: "); RS(Update1.password); RS("   (more: server)"); Say END;
      IF sid >= 0 THEN R0; RS("exit     back to the kernel's own line"); Say END
''','''      IF Net2.address[0] # 0X THEN R0; RS("PHONE    http://"); RS(Net2.address); RS("/files   password: "); RS(Update1.password); RS("   (more: server)"); Say END
''')
r(k,'''    ELSIF Same(w, "shell") THEN
      IF terminal THEN R0; RS("this is the shell"); Note ELSE sid := StartOne("SHELL.ELF") END
''','''    ELSIF Same(w, "oberon") OR Same(w, "shell") THEN Oberon
''')
r(k,'''      R0; RS("shell  - ls, cat, wget ... here on F1   |   pixipogo  - Pixipogo, on F2"); Note;
''','''      R0; RS("oberon  - the Oberon: texts, commands, compiler, Linux programs   |   pixipogo  - Pixipogo"); Note;
      R0; RS("while the Oberon runs, a line Module.Procedure here (or on the phone) is a command of it: System.Watch"); Note;
''')
r(k,'''    ELSE R0; RS("I don't know '"); RS(w); RS("' - type help"); Note
''','''    ELSE R0; RS("I don't know '"); RS(w); RS("' - type help"); k := 0; WHILE (w[k] # 0X) & (w[k] # ".") DO INC(k) END; IF w[k] = "." THEN RS("   (a command of the Oberon? type first: oberon)") END; Note
''')
r(k,'''    n := KConsole.Prompt(SYSTEM.ADR(pr[0]), 120);
    IF (n >= 2) & (n <= 120) & (pr[n - 1] = " ") & ((pr[n - 2] = "#") OR (pr[n - 2] = "$")) THEN
''','''    n := KConsole.Prompt(SYSTEM.ADR(pr[0]), 120);
    IF (KLink.Taker() >= 0) OR (n >= 2) & (n <= 120) & (pr[n - 1] = " ") & ((pr[n - 2] = "#") OR (pr[n - 2] = "$")) THEN
''')
r(k,'''OR Same(w, "pixipogo") OR Same(w, "shell") OR Same(w, "show")
''','''OR Same(w, "pixipogo") OR Same(w, "oberon") OR Same(w, "shell") OR Same(w, "show") OR Same(w, "init")
''')
r(k,'''  PROCEDURE ToShell;   (* the line belongs to the Linux program; the kernel's words at the shell's prompt are answered here *)
    VAR mine: BOOLEAN;
  BEGIN
    mine := KernelsWord();
''','''  PROCEDURE ToShell;   (* the line belongs to the Oberon, or to the Linux program; the kernel's words are answered here *)
    VAR mine: BOOLEAN;
  BEGIN
    mine := KernelsWord();
    IF KLink.Taker() >= 0 THEN Keep;
      IF mine OR (nc = 0) THEN Execute
      ELSIF KConsole.Waits() THEN KConsole.Give(SYSTEM.ADR(cmd[0]), nc)
      ELSE R0; RS("the Oberon is busy with a command; Ctrl+C stops it"); Note
      END
    ELSE
''')
r(k,'''KConsole.Give(SYSTEM.ADR(cmd[0]), 0) END;   (* an empty line: the shell writes its prompt again *)
''','''KConsole.Give(SYSTEM.ADR(cmd[0]), 0) END   (* an empty line: the program writes its prompt again *)
    END;
''')
r(k,'''      Out.String("^C"); Out.Ln; nc := 0; cmd[0] := 0X;
      IF (KConsole.Interrupt() = 0) & KConsole.Waits() THEN KConsole.Give(SYSTEM.ADR(cmd[0]), 0) END
''','''      Out.String("^C"); Out.Ln; nc := 0; cmd[0] := 0X;
      IF KLink.Taker() >= 0 THEN KLink.Break(KLink.Taker())
      ELSIF (KConsole.Interrupt() = 0) & KConsole.Waits() THEN KConsole.Give(SYSTEM.ADR(cmd[0]), 0)
      END
''')
r(k,'''        Out.String(cmd); Out.String("^C"); Out.Ln; nc := 0; cmd[0] := 0X; ip := ni;
        IF (KConsole''','''        Out.String(cmd); Out.String("^C"); Out.Ln; nc := 0; cmd[0] := 0X; ip := ni;
        IF KLink.Taker() >= 0 THEN KLink.Break(KLink.Taker())
        ELSIF (KConsole''')
r(k,'''      ELSIF ((k = 1066) OR (k = 10) OR (k = 13)) & KConsole.Waits() THEN ToShell''','''      ELSIF ((k = 1066) OR (k = 10) OR (k = 13)) & (KConsole.Waits() OR (KLink.Taker() >= 0)) THEN ToShell''')
r(k,'''      IF KConsole.Waits() THEN ToShell
      ELSE Keep; Execute''','''      IF KConsole.Waits() OR (KLink.Taker() >= 0) THEN ToShell
      ELSE Keep; Execute''')
r(k,'''  (* ---------- the kernel screen (panel 0) ---------- *)
''','''  PROCEDURE FromOberon;   (* call 15, 8: a word asked by the Oberon; its answer is a piece of the log *)
    VAR i, n, a: INTEGER; keep: ARRAY 400 OF CHAR; was: BOOLEAN;
  BEGIN keep := cmd; n := nc; was := terminal; terminal := TRUE;   (* TRUE: short answers, without the name of the kernel *)
    i := 0; WHILE (i < 199) & (Call1.word[i] # 0X) DO cmd[i] := Call1.word[i]; INC(i) END; cmd[i] := 0X; nc := i;
    a := Log1.Lines(); Execute; terminal := was; Call1.Answered(a, Log1.Lines()); cmd := keep; nc := n; IF cp > nc THEN cp := nc END
  END FromOberon;

  (* ---------- the kernel screen (panel 0) ---------- *)
''')
r(k,'''    IF terminal THEN RS("F2 = Pixipogo   type 'help' + Enter"); IF sid >= 0 THEN RS("   'exit' = back to the kernel") END
    ELSE RS("F2 = Pixipogo   type 'help' + Enter   'shell' + Enter = ls, cat, wget ...")
    END;
''','''    RS("F2, F3 ... = the programs   type 'help' + Enter   'oberon' + Enter = the Oberon   'pixipogo' + Enter = Pixipogo");
''')
r(k,'''id := -1; sid := -1; terminal''','''id := -1; oid := -1; terminal''')
r(k,'''    IF Remote1.kind # 0 THEN FromRemote END;
''','''    IF Remote1.kind # 0 THEN FromRemote END;
    IF Call1.asked = 1 THEN FromOberon END;
''')
r('Remote1.Mod','(the shell) gets it','(the Oberon, the shell) gets it') if 'Remote1.Mod' not in S and '(the shell) gets it' in rd('Remote1.Mod') else None
r(k,"""    IF a # 0 THEN c := SYSTEM.GET8(a);
      WHILE (c # 0)""","""    IF a # 0 THEN c := SYSTEM.GET8(a);
      IF (c = ORD(":")) & (SYSTEM.GET8(a + 1) = ORD("P")) & (SYSTEM.GET8(a + 9) = ORD("/")) THEN a := a + 10; c := SYSTEM.GET8(a) END;   (* :PIXIPOGO/NAME.ELF -> NAME.ELF *)
      WHILE (c # 0)""")
# ---------- the page of the phone: a word M.P is a command, it is enough to touch it
n='Net2.Mod'
r(n,"""if(a.length){var j=o.scrollTop+o.clientHeight>=o.scrollHeight-8;o.textContent+=a+'\\n';if(j)""","""if(a.length){var j=o.scrollTop+o.clientHeight>=o.scrollHeight-8;A(a);if(j)""")
r(n,"""    Hs("function k(x){fetch('/terminal/'""","""    Hs("function A(a){a.split('\\n').forEach(function(l){var e=document.createElement('div'),r=/[A-Za-z][A-Za-z0-9]*\\.[A-Z][A-Za-z0-9]*/g,m,q=0;");
    Hs("function T(x){e.appendChild(document.createTextNode(x))}while(m=r.exec(l)){T(l.slice(q,m.index));(function(w,z){var u=document.createElement('span');u.className='w';u.textContent=w;");
    Hs("u.onclick=function(){d(/\\.(Mod|Tool|Text)$/.test(w)?'System.Open '+w:z.split('   ')[0])};e.appendChild(u)})(m[0],l.slice(m.index));q=m.index+m[0].length}T(l.slice(q)||(l?'':' '));o.appendChild(e)})}");
    Hs("function k(x){fetch('/terminal/'""")
r(n,"""button,input{font-size:16px""",""".w{color:#7fc8ff;border-bottom:1px dotted #46688a}button,input{font-size:16px""")
r(n,"""<button id=b5>ls</button>""","""<button id=b5>System.Tool</button>""")
r(n,"""function(){d('ls')}""","""function(){d('System.Open System.Tool')}""")
r(n,"""       The line reaches the kernel shell through Remote1, as if typed on the keyboard.""","""       The line reaches the kernel or the Oberon through Remote1, as if typed on the keyboard; a word M.P on the page is a command (touch it).""")
r(n,"""fetch('/terminal/write?'+encodeURIComponent(x)""","""fetch('/terminal/write?~'+(++I)+'~'+encodeURIComponent(x)""")
r(n,"""N=0,H=[],hi=0;""","""N=0,H=[],hi=0,I=Date.now()%1e9;""")
r(n,"""function t(){fetch('/terminal/text?from='+N,""","""function t(){var F=N;fetch('/terminal/text?from='+F,""")   # two questions at once brought the same lines twice
r(n,"""var n=parseInt(L[0]);if(isNaN(n))return;""","""var n=parseInt(L[0]);if(isNaN(n)||F!=N)return;""")
r(n,"""      i := 0; WHILE (i < 399) & (path[16 + i] # 0X) DO rj[i] := path[16 + i]; INC(i) END; rj[i] := 0X;
      IF path[16 + i] # 0X THEN""","""      from := 16; k := 0;   (* ~number~line: a browser may send the same request twice; the second one is not a second command *)
      IF path[16] = "~" THEN INC(from); WHILE (path[from] >= "0") & (path[from] <= "9") DO k := k * 10 + ORD(path[from]) - 48; INC(from) END; IF path[from] = "~" THEN INC(from) END END;
      i := 0; WHILE (i < 399) & (path[from + i] # 0X) DO rj[i] := path[from + i]; INC(i) END; rj[i] := 0X;
      IF (k # 0) & (k = lastLine) THEN ReplyS(L, 200, "ok")
      ELSIF path[from + i] # 0X THEN""")
r(n,"""      ELSIF Remote1.Give(rj, 1) THEN ReplyS(L, 200, "ok") ELSE""","""      ELSIF Remote1.Give(rj, 1) THEN lastLine := k; ReplyS(L, 200, "ok") ELSE""")
r(n,"""    arp: ARRAY 8 * 4 OF INTEGER; narp: INTEGER;""","""    arp: ARRAY 8 * 4 OF INTEGER; narp: INTEGER;
    lastLine: INTEGER;                (* the number of the last line that came from the phone (Terminal) *)""")
r(n,"""    VAR i, from: INTEGER; rj: ARRAY 400 OF CHAR;""","""    VAR i, k, from: INTEGER; rj: ARRAY 400 OF CHAR;""")
r(n,"""    IF KConsole.Waits() THEN
      i := KConsole.Prompt(""","""    IF KConsole.Waits() & (KLink.Taker() < 0) THEN
      i := KConsole.Prompt(""")
r(n,"""KConsole, Remote1, Watch1, Files2, Share1;""","""KConsole, Remote1, Watch1, Files2, Share1, KLink;""")
for f in S: wr(f,S[f])
print('patched',', '.join(sorted(S)))
