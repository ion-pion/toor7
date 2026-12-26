# patch103.py DIR: the sources of Toor7-102 -> Toor7-103: the films (Avc2, Movie2, Film2, film.s), the second processor (Twin1, twin1.s), a picture at once on the glass
import sys,os,shutil,re
D=sys.argv[1]+'/'; P='pixipogo/'; H=os.path.dirname(os.path.abspath(__file__))+'/'; N=H+'103/'
def r(f,a,b,n=1):
    s=open(D+f).read(); assert s.count(a)==n,(f,a[:90],s.count(a)); open(D+f,'w').write(s.replace(a,b))
r('kernel.S','"Toor7-102: no C','"Toor7-103: no C'); r('Kernel1.Mod','RS("Toor7-102 kernel - assembly','RS("Toor7-103 kernel - assembly')
# ---- the kernel: the second processor
for f in ('KTwin.Mod','Twin1.Mod','twin1.s'): shutil.copy(N+f,D)
s=open(D+'link.txt').read().split(); s.insert(s.index('Update1'),'Twin1'); open(D+'link.txt','w').write(' '.join(s)+'\n')
r('kernel.S','gdt_ptr:\n        .word 55','gdt_tss2:.quad 0, 0                        /* 0x38 the TSS of the second processor (twin1.s) */\ngdt_ptr:\n        .word 55')
r('kernel.S','''	pushq	%r15
	mov	%rsp, %rdi
	call	link_exc ''','''	pushq	%r15
	str	%ax                         /* Toor7-103: on the second processor? (twin1.s) */
	cmpw	$0x38, %ax
	je	tw_exc
	mov	%rsp, %rdi
	call	link_exc ''')
r('kernel.S','''	pushq	%r13
	movl	%edi, %r12d
	call	s49
	movq	%rax, %rbx
	movl	%r12d, %edi                        /* a Linux thread?''','''	pushq	%r13
	movl	%edi, %r12d
	cmpl	%edi, tw_task(%rip)                /* Toor7-103: the second processor works in its memory: that ends first */
	jne	2f
	call	"KTwin.Drop"
	movl	%r12d, %edi
2:	call	s49
	movq	%rax, %rbx
	movl	%r12d, %edi                        /* a Linux thread?''')
r('kernel.S','	.include "bridge1.s"\n','	.include "twin1.s"\n	.include "bridge1.s"\n')
# ---- the kernel: call 14, 15 (the second processor), call 11, 16 (a new picture, at once)
r('Call1.Mod','    ELSIF (kind = 2) OR (kind = 3) THEN\n      f := Own(a);','''    ELSIF kind = 15 THEN   (* Toor7-103: the second processor (Twin1): a = 0: it works for this program: the procedure b, the stack c -> 1, or 0: there is none; 1: how it is -> 0 none, 1 rests, 2 works, 3 fell; 2: stop *)
      f := Sched1.Current();
      IF a = 0 THEN IF Valid(m, 2, b, 16) & Valid(m, 3, c - 64, 64) THEN r := Twin1.Go(f, b, c) END
      ELSIF a = 1 THEN r := Twin1.State(f) ELSIF a = 2 THEN Twin1.Stop(f); r := Twin1.State(f) ELSIF a = 3 THEN r := Twin1.count
      ELSIF (a >= 4) & (a <= 7) THEN Twin1.Fell(sz, ds, i, r); IF a = 4 THEN r := sz ELSIF a = 5 THEN r := ds ELSIF a = 6 THEN r := i END
      END
    ELSIF (kind = 2) OR (kind = 3) THEN
      f := Own(a);''')
r('Call1.Mod','    ELSIF nr = 11 THEN r := KSpace.Screen(a1)','    ELSIF nr = 11 THEN IF a1 = 16 THEN r := Panel1.Now(Sched1.Current(), a2 MOD 65536, a2 DIV 65536, a3 MOD 65536, a3 DIV 65536, a4 = 1) ELSE r := KSpace.Screen(a1) END')
s=open(D+'Call1.Mod').read(); i=s.index('IMPORT'); j=s.index(';',i); s=s[:j]+', Panel1, Twin1'+s[j:]; open(D+'Call1.Mod','w').write(s)
r('Call1.Mod','           8 the current directory := path   9 another name','           15 the second processor (Toor7-103, Twin1)\n          8 the current directory := path   9 another name') if '           8 the current directory := path   9 another name' in open(D+'Call1.Mod').read() else None
r('Panel1.Mod','BEGIN\n  panel := 0; request := -1;','''  PROCEDURE Now*(id, x0, y0, x1, y1: INTEGER; hide: BOOLEAN): INTEGER;   (* Toor7-103: a program says that this part of its picture is new: on the glass at once (Step looks only every 15 ms); hide: the arrow of the mouse stays away until it moves *)
    VAR q, r: INTEGER;
  BEGIN r := 0; q := 0;
    IF (id >= 2) & (id < Z) & (panel # 0) & KPixels.Screen() THEN
      WHILE (r = 0) & (q < 4) DO IF cells[panel * 4 + q] = id THEN r := 1 END; INC(q) END;
      IF r = 1 THEN
        Sched1.Lock; last[id] := KPixels.Frame(id); KPixels.Hide(hide);
        IF x1 > gw[id] THEN x1 := gw[id] END; IF y1 > gh[id] THEN y1 := gh[id] END;
        KPixels.Zone(gx[id] + x0, gy[id] + y0, gx[id] + x1, gy[id] + y1); Sched1.Unlock
      END
    END
    RETURN r
  END Now;

BEGIN
  panel := 0; request := -1;''')
r('KPixels.Mod','  PROCEDURE Pointer*; BEGIN','  PROCEDURE Hide*(on: BOOLEAN); BEGIN END Hide;   (* Toor7-103: Zone leaves the pointer out, until the mouse moves *)\n  PROCEDURE Pointer*; BEGIN')
r('kernel.S','"KPixels.Zone":                           /* (x0, y0, x1, y1): the zone, and the pointer if it was there */','''	.globl	"KPixels.Hide"
"KPixels.Hide":                           /* (on) Toor7-103 */
	andl	$1, %edi
	movl	%edi, hide49(%rip)
	ret
"KPixels.Zone":                           /* (x0, y0, x1, y1): the zone, and the pointer if it was there */''')
r('kernel.S','''	call	zone49
	cmpl	$0, panel49(%rip)
	je	9f
	movl	curx49(%rip), %eax''','''	call	zone49
	cmpl	$0, panel49(%rip)
	je	9f
	cmpl	$0, hide49(%rip)
	jne	9f
	movl	curx49(%rip), %eax''')
r('kernel.S','''1:	subq	$8, %rsp
	movl	curx49(%rip), %edi''','''1:	subq	$8, %rsp
	movl	$0, hide49(%rip)
	movl	curx49(%rip), %edi''')
r('kernel.S','curx49:','hide49:	.long	0\ncurx49:')
# the word "cores"
s=open(D+'Kernel1.Mod').read(); i=s.index('IMPORT'); j=s.index('Update1',i); s=s[:j]+'Twin1, '+s[j:]; open(D+'Kernel1.Mod','w').write(s)
r('Kernel1.Mod','    ELSIF Same(w, "disk") THEN Sched1.Lock; Fat9.Disks; Sched1.Unlock\n','''    ELSIF Same(w, "disk") THEN Sched1.Lock; Fat9.Disks; Sched1.Unlock
    ELSIF Same(w, "processors") THEN
      R0; IF Twin1.Awake() THEN RN(Twin1.count); RS(" processors: the kernel is on the first, the second one"); k := Twin1.State(-1); IF k = 1 THEN RS(" rests (films ask for it)") ELSE RS(" works for a program") END ELSE RS("one processor, or the second one does not answer") END; Note
''')
r('Kernel1.Mod','OR Same(w, "disk") OR Same(w, "wifi")','OR Same(w, "disk") OR Same(w, "processors") OR Same(w, "wifi")')
r('Kernel1.Mod','RS("KERNEL   oberon  pixipogo  server  disk  tasks','RS("KERNEL   oberon  pixipogo  server  disk  processors  tasks')
# ---- the films
for f in ('AvcB1.Mod','AvcP1.Mod','Avc1.Mod','Movie1.Mod','Film1.Mod'): os.remove(D+P+f)
for f in ('AvcB2.Mod','Avc2.Mod','Movie2.Mod','Film2.Mod'): shutil.copy(N+f,D+P)
for f,e in ((P+'link.txt',''),('llx/PLIST.TXT','.Mod'),('llx/PLL.TXT','.ll')):
    s=open(D+f).read(); S='\n' if e else ' '
    for a,b in (('AvcB1'+e+S+'AvcP1'+e+S+'Avc1'+e,'AvcB2'+e+S+'Avc2'+e),('Movie1'+e,'Movie2'+e),('Film1'+e,'Film2'+e)): assert s.count(a)==1,(f,a); s=s.replace(a,b)
    open(D+f,'w').write(s)
for f in ('Nora50.Mod','Fairies6.Mod','Down1.Mod'): s=open(D+P+f).read(); s=re.sub(r'\bFilm1\b','Film2',s); s=re.sub(r'\bMovie1\b','Movie2',s); open(D+P+f,'w').write(s)
shutil.copy(N+'Mesh8.Mod',D+P)
s=open(D+P+'mesh8.s').read(); a=s.index('/* ---- Toor7-100: the fast parts of the films (AvcP1, Movie1)'); b=s.index('/* ---- Toor7-101: files that are written')
assert s.count('fb_rows')>=1; open(D+P+'mesh8.s','w').write(s[:a]+open(N+'film.s').read()+'\n'+s[b:])
f=P+'Box1.Mod'
r(f,'    w*, h*, turn*: INTEGER;','    w*, h*, turn*: INTEGER; parW*, parH*: INTEGER;   (* its size; turned by 90, 180, 270 degrees to the right; the shape of a point (0: not said) *)')
r(f,'tTurn, tW, tH: INTEGER;','tTurn, tW, tH, tPw, tPh: INTEGER;')
r(f,'tCfg := x + 8; tCfgN := v - x - 8 END; x := v END','tCfg := x + 8; tCfgN := v - x - 8 ELSIF Is(x + 4, "pasp") THEN tPw := U4(x + 8); tPh := U4(x + 12) END; x := v END')
r(f,'w := tW; h := tH; turn := tTurn END;','w := tW; h := tH; turn := tTurn; parW := tPw; parH := tPh; IF (parW < 1) OR (parH < 1) OR (parW > 65535) OR (parH > 65535) THEN parW := 0; parH := 0 END END;')
r(f,'        tHand := -1; tCodec := None;','        tPw := 0; tPh := 0; tTurn := 0; tHand := -1; tCodec := None;')
f=P+'Reel1.Mod'
r(f,'    speed*, tSpeed, nSpeed, tAsk: INTEGER;','    lazy: BOOLEAN;                            (* Toor7-103: the player has no time: from the stick only what it needs soon *)\n    speed*, tSpeed, nSpeed, tAsk: INTEGER;')
r(f,'  PROCEDURE Work*;   (* in every frame','  PROCEDURE Lazy*(on: BOOLEAN); BEGIN lazy := on END Lazy;\n\n  PROCEDURE Work*;   (* in every frame')
r(f,'        t := Clock.Ms(); n := 0;\n','        t := Clock.Ms(); n := 0; IF lazy & (m > rp + 1500000) THEN m := -1 END;\n')
r(f,'have[s] := have[s] + k; INC(n); m := Missing() END','have[s] := have[s] + k; INC(n); m := Missing(); IF lazy & (m > rp + 1500000) THEN m := -1 END END')
r(f,'BEGIN h := -1; on := FALSE;','BEGIN lazy := FALSE; h := -1; on := FALSE;')
r(P+'Synth9.Mod','  PROCEDURE Latency*(): INTEGER;','  PROCEDURE Ahead*(ms: INTEGER); BEGIN IF (ms = 50) OR (ms > aheadMs) THEN aheadMs := ms END END Ahead;   (* Toor7-103: a film keeps the processor busy: more sound in store *)\n  PROCEDURE Latency*(): INTEGER;')
# ---- the names
r(P+'Boot5.Mod','PIXIPOGO 54 .','PIXIPOGO 55 .',2); r(P+'Desk6.Mod','"PIXIPOGO 54"','"PIXIPOGO 55"'); r(P+'Desk6.Mod','"TOOR7-102"','"TOOR7-103"')
f=P+'Renew1.Mod'; r(f,'VER* = 102;','VER* = 103;'); r(f,'VERSION 102','VERSION 103'); r(f,'FILE Toor7-102.pxp','FILE Toor7-103.pxp')
if os.path.exists(H+'desk103.py'): exec(open(H+'desk103.py').read())
