# patch98.py DIR: the sources of Toor7-97 -> Toor7-98: Nora on the net, deleting works, the passing files stay in memory
import sys,os,subprocess,shutil
D=sys.argv[1]+'/'; P='pixipogo/'; H=os.path.dirname(os.path.abspath(__file__))+'/'
def r(f,a,b,n=1):
    s=open(D+f).read(); assert s.count(a)==n,(f,a[:80],s.count(a)); open(D+f,'w').write(s.replace(a,b))
r('kernel.S','"Toor7-97: no C','"Toor7-98: no C'); r('Kernel1.Mod','RS("Toor7-97 kernel - assembly','RS("Toor7-98 kernel - assembly')
# ---- deleting a file from a program of Pixipogo (it did nothing and said nothing)
r(P+'rtu1.s','remove:\n\tmovl\t$-1, %eax\n\tret\n','''remove:                                    /* (name): Toor7-98; until now it did nothing. 0, or -1 */
	movq	%rdi, %rsi
	movl	$5, %edi
	movl	$14, %eax
	syscall
	ret
''')
# ---- Files2: what only passes from one module of Nora to another is never written on the stick
F='Files2.Mod'
r(F,'MODULE Files2;  (* FILES 2 (23 dec 2026, Toor7-91)','''MODULE Files2;  (* Toor7-98 (24 dec 2026): the files that only pass (Passing: the page that comes, its pictures, the pages kept for BACK, what is
     copied) stay in memory even when there is a stick: quicker, and the stick is not worn by reading the news.
   FILES 2 (23 dec 2026, Toor7-91)''')
r(F,'''  (* adrName: C string; write: TRUE = a new file (or rewritten).''','''  PROCEDURE Passing(s: ARRAY OF CHAR): BOOLEAN;   (* a file of PIXIPOGO that nobody needs after the machine stops (the names are given in Start) *)
    VAR i, k, a: INTEGER; yes: BOOLEAN;
  BEGIN
    yes := FALSE; i := 0; a := 0; WHILE (a < 9) & (s[a] = pass[a]) DO INC(a) END;   (* "PIXIPOGO/" *)
    IF a = 9 THEN
      i := 9;
      WHILE ~yes & (pass[i] # 0X) DO
        k := 9; WHILE (pass[i] > " ") & (pass[i] = s[k]) DO INC(i); INC(k) END;
        IF (pass[i] = " ") & (s[k] = 0X) THEN yes := TRUE
        ELSE WHILE pass[i] > " " DO INC(i) END; IF pass[i] = " " THEN INC(i) END
        END
      END;
      IF ~yes & (s[9] = "n") & (s[10] = "c") & (s[11] >= "0") & (s[11] <= "9") THEN   (* nc0.htm .. nc23.htm *)
        k := 12; IF (s[k] >= "0") & (s[k] <= "9") THEN INC(k) END;
        yes := (s[k] = ".") & (s[k + 1] = "h") & (s[k + 2] = "t") & (s[k + 3] = "m") & (s[k + 4] = 0X)
      END
    END
    RETURN yes
  END Passing;

  PROCEDURE Forget(k: INTEGER);   (* memory file k *)
  BEGIN rName[k][0] := 0X; IF rAdr[k] # 0 THEN KCube.Free(rAdr[k]) END; rAdr[k] := 0; rCap[k] := 0; rLen[k] := 0
  END Forget;

  (* adrName: C string; write: TRUE = a new file (or rewritten).''')
r(F,'''      IF stick THEN
        IF write THEN k := Fat9.Create(s);''','''      IF stick & ~Passing(s) THEN
        IF write THEN k := Fat9.Create(s);''')
r(F,'''    IF stick THEN ok := Fat9.Delete(s)
    ELSE k := Find(s); ok := k >= 0;
      IF ok THEN rName[k][0] := 0X; IF rAdr[k] # 0 THEN KCube.Free(rAdr[k]) END; rAdr[k] := 0; rCap[k] := 0; rLen[k] := 0 END
    END''','''    IF stick & ~Passing(s) THEN ok := Fat9.Delete(s)
    ELSE k := Find(s); ok := k >= 0; IF ok THEN Forget(k) END
    END''')
r(F,'    IF stick THEN ok := Fat9.Info(s, sz, dir)\n','    IF stick & ~Passing(s) THEN ok := Fat9.Info(s, sz, dir)\n')
r(F,'''  BEGIN Start
    RETURN stick & Fat9.Delete(s)
  END DeleteS;''','''    VAR k: INTEGER; ok: BOOLEAN;
  BEGIN Start;
    IF stick & ~Passing(s) THEN ok := Fat9.Delete(s) ELSE k := Find(s); ok := k >= 0; IF ok THEN Forget(k) END END
    RETURN ok
  END DeleteS;''')
r(F,'    rAdr, rLen, rCap: ARRAY MR OF INTEGER;\n','    rAdr, rLen, rCap: ARRAY MR OF INTEGER;\n    pass: ARRAY 200 OF CHAR;                          (* PIXIPOGO/, then the names that only pass, a blank after each *)\n')
r(F,'      started := TRUE;\n','''      started := TRUE;
      pass := "PIXIPOGO/net.html net-ok.txt web.dat web-ok.txt web-body.txt zyn.html zyn-console.txt zyn-demo.html zyn-fetch.html films.html clip-in.txt clip-out.txt clip-go clip-req ";
''')
# ---- the list of trusted roots, without the three that were not Mozilla's (made by roots98.py)
shutil.copy(H+'98/Roots2.Mod',D+P+'Roots2.Mod')
for p in ('tls98','http98','nora98'): subprocess.run([sys.executable,H+p+'.py',D+P],check=True)
