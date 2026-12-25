# theme97.py DIR: the sources of Toor7-96 -> Toor7-97: every screen in the colours of Byz7, dark violet and gold.
#   ground 22,4,42 (16042A)   letters 201,167,93 (C9A75D)   plates 52,22,86 (341656)   bright gold 212,160,23 (D4A017)
import sys,re,os,shutil
H=os.path.dirname(os.path.abspath(__file__))+'/'; D=sys.argv[1]+'/'
def r(f,a,b,n=1):
    s=open(D+f).read(); assert s.count(a)==n,(f,a[:80],s.count(a)); open(D+f,'w').write(s.replace(a,b))
# ---- the kernel: its text, the panel F1, the dots of the panels, the empty panel, the pointer, the line of Watch1
r('kernel.S','"Toor7-96: no C','"Toor7-97: no C'); r('Kernel1.Mod','RS("Toor7-96 kernel - assembly','RS("Toor7-97 kernel - assembly')
r('kernel.S','$0x140C24','$0x16042A',2); r('kernel.S','$0xF0ECFA','$0xC9A75D')
r('kernel.S','movl	$0x505060, %r11d','movl	$0x5A2C8E, %r11d'); r('kernel.S','movl	$0xFFFFFF, %r11d','movl	$0xD4A017, %r11d')
r('kernel.S','/* the pixels: 0x202030 */','/* the pixels: the violet of Byz7 */'); r('kernel.S','movl	$0x202030, %eax','movl	$0x16042A, %eax')
s=open(D+'kernel.S').read(); i=s.index("cmpb	$'X', (%r10,%r11)"); j=s.rindex('movl	$0xFFFFFF, %eax',0,i); assert i-j<60; k=s.index('xorl	%eax, %eax',i); assert k-i<60
s=s[:j]+'movl	$0xFFD968, %eax'+s[j+len('movl	$0xFFFFFF, %eax'):k]+'movl	$0x16042A, %eax'+s[k+len('xorl	%eax, %eax'):]; open(D+'kernel.S','w').write(s)
r('Kernel1.Mod','BACKGROUND = 120C24H; TITLE = 0F0C040H; TEXT = 0E0DCF0H; FADED = 8C84A8H; GOOD = 60D090H; BAD = 0F06060H;','BACKGROUND = 16042AH; TITLE = 0F0C448H; TEXT = 0C9A75DH; FADED = 8C78A8H; GOOD = 0F0C448H; BAD = 0F06060H;   (* the colours of Byz7 *)')
r('Watch1.Mod','THEN c := 0FFFFFFH ELSE c := 0 END','THEN c := 0F0C448H ELSE c := 16042AH END')
# ---- its pages for the phone
C=(('#140c26','#16042a'),('#120c24','#16042a'),('#ede6ff','#c9a75d'),('#e0dcf0','#c9a75d'),('#e6b33c','#f0c448'),('#f0c040','#f0c448'),('#22163c','#341656'),('#3a2a62','#4a2478'),('#0c0618','#100220'),('#0a0618','#100220'),('#8a80a8','#8c78a8'),('#8c84a8','#8c78a8'),
   ('background:#000;color:#9ad','background:#100220;color:#c9a75d'),('background:#000;color:#60d090;border:1px solid #444','background:#100220;color:#f0c448;border:1px solid #4a2478'),('#60d090','#f0c448'),('#7fc8ff','#f0c448'),('#46688a','#8a6a3a'),('#4fc8d8','#d0a8ff'),('#5fd38a','#e8be5a'),('#2d1f50','#3d1c66'),('#a79cc8','#9a86b8'),('#55448a','#5a2c8e'),('solid #fff','solid #f0c448'))
for f in ('cube31.html','files1.html','Net2.Mod'):
    s=open(D+f).read()
    for a,b in C: s=s.replace(a,b)
    open(D+f,'w').write(s); print(f,sorted(set(re.findall(r'#[0-9a-f]{3,6}\b',s))))
# ---- Pixipogo
P='pixipogo/'; INK='RGB(201, 167, 93)'
def c(f,name,old,new,n=1): r(P+f,'%s := %s'%(name,old),'%s := %s'%(name,new),n)
for f,m in (('CubN58.Mod','OllGL6.'),('Desk6.Mod','OllGL6.'),('Herne1.Mod','OllGL6.'),('Edit4.Mod','Graphics1.'),('Shell13.Mod','Graphics1.')): c(f,'bg',m+'RGB(14, 4, 28)',m+'RGB(22, 4, 42)')
for f,m in (('CubN58.Mod','OllGL6.'),('Edit4.Mod','Graphics1.'),('Shell13.Mod','Graphics1.'),('Keys1.Mod','Graphics1.'),('Synth9.Mod','Graphics1.')): c(f,'white',m+'RGB(240, 235, 250)',m+INK)
for f in ('Desk6.Mod','Herne1.Mod'): c(f,'text','OllGL6.RGB(240, 235, 250)','OllGL6.'+INK)
for f in ('Edit4.Mod','Shell13.Mod','Keys1.Mod','Synth9.Mod'): c(f,'cyan','Graphics1.RGB(125, 211, 252)','Graphics1.RGB(208, 168, 255)')
for f in ('Edit4.Mod','Shell13.Mod','Synth9.Mod'): c(f,'green','Graphics1.RGB(74, 222, 128)','Graphics1.RGB(232, 190, 90)')
c('CubN58.Mod','green','OllGL6.RGB(74, 222, 128)','OllGL6.RGB(232, 190, 90)')
r(P+'Shell13.Mod','L("  Screen.Clear(Screen.RGB(14, 4, 28));");','L("  Screen.Clear(Screen.RGB(22, 4, 42));");'); r(P+'Shell13.Mod','L("    Screen.Clear(Screen.RGB(14, 4, 28));");','L("    Screen.Clear(Screen.RGB(22, 4, 42));");',2)
r(P+'Synth9.Mod','bgc, panel, gold, white, grey, violet, cyan, red, green, black: INTEGER;','bgc, panel, gold, white, grey, violet, cyan, red, green, black, ivory: INTEGER;   (* white: the letters, gold as in Byz7 since 9f; ivory: the keys of the piano *)')
r(P+'Synth9.Mod','IF keyDown = k THEN c := white ELSE','IF keyDown = k THEN c := ivory ELSE'); r(P+'Synth9.Mod','THEN c := gold ELSE c := white END;','THEN c := gold ELSE c := ivory END;'); r(P+'Synth9.Mod','IF seqRuns & (i = seqNow) THEN c := white END;','IF seqRuns & (i = seqNow) THEN c := ivory END;')
r(P+'Synth9.Mod','black := Graphics1.RGB(10, 4, 20);','black := Graphics1.RGB(10, 4, 20); ivory := Graphics1.RGB(240, 230, 205);')
r(P+'Synth9.Mod','MODULE Synth9;  (* SYNTH Z7 9e','MODULE Synth9;  (* SYNTH Z7 9f (24 Dec 2026, Toor7-97): the colours of Byz7.\n   SYNTH Z7 9e')
G=P+'Desk6.Mod'
r(G,'surface := OllGL6.RGB(34, 18, 58); surface2 := OllGL6.RGB(56, 32, 92); edge := OllGL6.RGB(80, 58, 112);','surface := OllGL6.RGB(40, 15, 68); surface2 := OllGL6.RGB(60, 27, 98); edge := OllGL6.RGB(112, 88, 56);')
r(G,'cyan := OllGL6.RGB(125, 211, 252); green := OllGL6.RGB(74, 222, 128);','cyan := OllGL6.RGB(208, 168, 255); green := OllGL6.RGB(232, 190, 90);')
r(G,'dark := OllGL6.RGB(8, 2, 16)','dark := OllGL6.RGB(14, 2, 28)')
s=open(D+G).read(); a=s.index('    IF kind = 0 THEN c := gold ELSIF kind = 1 THEN c := green'); b=s.index('    OllGL6.Round2D(x, y, sz, sz, sz DIV 4, c);',a); e=s.index('  END Glyph;')
g=s[b:e]
g=g.replace('OllGL6.Round2D(x, y, sz, sz, sz DIV 4, c);\n    IF kind = 2 THEN OllGL6.Ring2D(x + sz DIV 2, y + sz DIV 2, sz DIV 2 - 1, 1, edge) END;','OllGL6.Round2D(x - 1, y - 1, sz + 2, sz + 2, sz DIV 4 + 1, edge); OllGL6.Round2D(x, y, sz, sz, sz DIV 4, c);')
g=re.sub(r'OllGL6\.RGB\([^)]*\)','text',g)                                   # every drawing in the gold of the letters ...
for a1,b1 in (('u, red)','u, c)'),('2 * u, 2 * u, gold)','2 * u, 2 * u, c)'),('sz DIV 24, green)','sz DIV 24, gold)'),('u DIV 3 + 2, green)','u DIV 3 + 2, gold)'),('dark)\n    ELSIF kind = 2','text)\n    ELSIF kind = 2'),('cyan)','text)')):
    assert a1 in g,a1; g=g.replace(a1,b1)
g=g.replace('u DIV 2, y + 2 * u, 5, 5 * u DIV 2, dark)','u DIV 2, y + 2 * u, 5, 5 * u DIV 2, dark)')
# ... and what lies on a gold page is cut out of it in violet
def one(a1,b1):
    global g; assert g.count(a1)==1,(a1,g.count(a1)); g=g.replace(a1,b1)
one('OllGL6.Circle2D(x + 5 * u, y + 3 * u, u, gold);','OllGL6.Circle2D(x + 5 * u, y + 3 * u, u, c);'); one('x + 6 * u, y + 13 * u DIV 2, text)\n    ELSIF kind = 17','x + 6 * u, y + 13 * u DIV 2, c)\n    ELSIF kind = 17')
one('y + 5 * u, x + 5 * u, y + 4 * u, gold)','y + 5 * u, x + 5 * u, y + 4 * u, c)')
one('OllGL6.Circle2D(x + 4 * u, y + 2 * u, u DIV 2, text)','OllGL6.Circle2D(x + 4 * u, y + 2 * u, u DIV 2, c)')
one('OllGL6.Circle2D(x + 5 * u DIV 2, y + 7 * u DIV 2, 2, text);','OllGL6.Circle2D(x + 5 * u DIV 2, y + 7 * u DIV 2, 2, c);')
one('x + 1 * u, y','x + u, y') if 'x + 1 * u, y' in g else None
s=s[:a]+'    c := surface2; IF kind = 2 THEN c := dark END;   (* Toor7-97: gold on violet, as Byz7 - the plates were of many colours *)\n'+g+s[e:]; open(D+G,'w').write(s)
# ---- the key test
K='keytest/KeyTest.Mod'
r(K,'back := Graphics1.RGB(12, 16, 28); off := Graphics1.RGB(34, 42, 60); on := Graphics1.RGB(240, 170, 40); was := Graphics1.RGB(30, 110, 90);','back := Graphics1.RGB(22, 4, 42); off := Graphics1.RGB(52, 22, 86); on := Graphics1.RGB(255, 228, 150); was := Graphics1.RGB(212, 160, 23);   (* the colours of Byz7 *)')
r(K,'white := Graphics1.RGB(240, 244, 250); grey := Graphics1.RGB(140, 150, 170); gold := Graphics1.RGB(250, 200, 80);','white := Graphics1.RGB(201, 167, 93); grey := Graphics1.RGB(140, 120, 168); gold := Graphics1.RGB(240, 196, 72);')
r(K,'IF c = off THEN c := grey ELSE c := white END;','IF c = off THEN c := white ELSE c := back END;'); r(K,'each one that works stays green.','each one that works turns gold.')
r(K,'c := off; IF ODD(b) THEN c := on END; b := b DIV 2;','c := off; k := white; IF ODD(b) THEN c := was; k := back END; b := b DIV 2;')
for t in ('LEFT','RIGHT','MID'): r(K,'"%s", 2, white)'%t,'"%s", 2, k)'%t)
r(K,'VAR i, c, x, y, m, b: INTEGER;','VAR i, c, x, y, m, b, k: INTEGER;')
r(K,'KEY TEST 2 (24 Dec 2026, Toor7-96)','KEY TEST 3 (24 Dec 2026, Toor7-97: the colours of Byz7; Toor7-96)')
# ---- the colours of the kernel lie in a table; on a screen with red below (RGBx) the table is turned once, at the start
s=open(D+'kernel.S').read()
def q(a,b,n=1):
    global s; assert s.count(a)==n,(a,s.count(a)); s=s.replace(a,b)
q('movl	$0x16042A, %edx','movl	col97(%rip), %edx'); q('movl	$0xC9A75D, %edx','movl	col97+4(%rip), %edx')
q('2:	movl	$0x16042A, (%rax)','2:	movl	col97(%rip), %r9d\n	movl	%r9d, (%rax)')
q('movl	$0xFFD968, %eax','movl	col97+8(%rip), %eax')
i=s.index('col97+8(%rip), %eax'); j=s.index('movl	$0x16042A, %eax',i); assert j-i<100; s=s[:j]+'movl	col97(%rip), %eax'+s[j+len('movl	$0x16042A, %eax'):]
q('movl	$0x5A2C8E, %r11d','movl	col97+12(%rip), %r11d'); q('movl	$0xD4A017, %r11d','movl	col97+16(%rip), %r11d')
q('''	call	video_start
	testl	%eax, %eax
	jz	2f
''','''	call	video_start
	testl	%eax, %eax
	jz	2f
	cmpl	$0, rosu_jos(%rip)                 /* red below: the colours of the kernel turn too */
	je	8f
	leaq	col97(%rip), %rcx
	movl	$5, %edx
7:	movl	(%rcx), %eax
	bswapl	%eax
	rorl	$8, %eax
	movl	%eax, (%rcx)
	addq	$4, %rcx
	decl	%edx
	jnz	7b
8:
''')
q('	.globl	metal_start\nmetal_start:','''	.data
	.align	4
col97:	.long	0x16042A, 0xC9A75D, 0xFFD968, 0x5A2C8E, 0xD4A017   /* Toor7-97, as Byz7: the ground, the letters, the pointer, a panel, the panel of now */
	.text
	.globl	metal_start
metal_start:''')
open(D+'kernel.S','w').write(s)
# ---- the first program, inside the kernel too
if os.path.exists(H+'97/init'): shutil.copytree(H+'97/init',D+'init',dirs_exist_ok=True)
r('kernel.S','"INIT77.ELF"','"INIT97.ELF"')
if os.path.exists(D+'INIT77.ELF'): os.remove(D+'INIT77.ELF')
# ---- small corrections after looking at the screens
s=open(D+P+'Synth9.Mod').read(); a=s.index('Ad("NO SOUND CARD THAT'); b=s.index('Write(10, H - 34, 2, white) END',a)+40; t=s[a:b]; assert t.count('2, white)')==4,t.count('2, white)'); s=s[:a]+t.replace('2, white)','2, black)')+s[b:]; open(D+P+'Synth9.Mod','w').write(s)
r(P+'Shell13.Mod','cyan := Graphics1.RGB(208, 168, 255)','cyan := Graphics1.RGB(201, 167, 93)')
N=P+'Nora50.Mod'   # Nora in her theme 0 (Byz7): links in bright gold, the pink buttons and the bar in violet; her other themes keep their links
r(N,'IF k = 0 THEN ink := OllGL6.RGB(201, 167, 93); paper := OllGL6.RGB(22, 4, 42); linkc := OllGL6.RGB(125, 211, 252);','IF k = 0 THEN ink := OllGL6.RGB(201, 167, 93); paper := OllGL6.RGB(22, 4, 42); linkc := OllGL6.RGB(255, 217, 104);')
r(N,'linkc := OllGL6.RGB(125, 211, 252); press := OllGL6.RGB(56, 32, 92); panel := OllGL6.RGB(128, 50, 110); barc := OllGL6.RGB(92, 36, 86);   (* pink buttons, a lighter bar: Pion (Nora 38) *)','linkc := OllGL6.RGB(255, 217, 104); press := OllGL6.RGB(92, 44, 148); panel := OllGL6.RGB(66, 30, 108); barc := OllGL6.RGB(52, 22, 86);   (* Toor7-97: violet as Byz7; they were pink, 128 50 110, and the bar 92 36 86 (Nora 38) *)')
r(N,'white := OllGL6.RGB(240, 235, 250); gold := OllGL6.RGB(212, 160, 23); red','white := OllGL6.RGB(201, 167, 93); gold := OllGL6.RGB(212, 160, 23); red')
# ---- the fields and the buttons of the pages
r('Net2.Mod','Hs("button,input{font-size:18px;margin:8px 4px 8px 0}pre','Hs("button,input,::file-selector-button{font-size:18px;margin:8px 4px 8px 0;background:#341656;color:#f0c448;border:1px solid #5a2c8e;border-radius:6px;padding:6px 10px}");\n    Hs("pre')
r('Net2.Mod','button,input{font-size:16px;margin:4px 4px 0 0}.m{','button,input{font-size:16px;margin:4px 4px 0 0;background:#341656;color:#f0c448;border:1px solid #5a2c8e;border-radius:6px;padding:5px 9px}.m{')
s=open(D+'cube31.html').read(); assert s.count('#e8be5a')==2 and s.count("'#fff'")==1; open(D+'cube31.html','w').write(s.replace('#e8be5a','#fff0c0').replace("'#fff'","'#f0c448'"))   # files gold, fairies cream, machines lilac
