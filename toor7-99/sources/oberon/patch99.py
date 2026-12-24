# patch99.py DIR: the sources of Toor7-98 -> Toor7-99: Pixipogo for a wide screen, smooth letters and edges, a quiet start
import sys,os,shutil,subprocess,re
D=sys.argv[1]+'/'; P='pixipogo/'; H=os.path.dirname(os.path.abspath(__file__))+'/'
def r(f,a,b,n=1):
    s=open(D+f).read(); assert s.count(a)==n,(f,a[:90],s.count(a)); open(D+f,'w').write(s.replace(a,b))
r('kernel.S','"Toor7-98: no C','"Toor7-99: no C'); r('Kernel1.Mod','RS("Toor7-98 kernel - assembly','RS("Toor7-99 kernel - assembly')
for f in ('Letters1.Mod','Mesh8.Mod','mesh8.s','rtu1.s','Gl1.Mod','OllGL7.Mod','OllGL6.Mod','Graphics1.Mod','Text1.Mod'): shutil.copy(H+'99/'+f,D+P+f)
# ---- the order of the modules: Letters1 is new, Graphics1 needs it and Mesh8
s=open(D+P+'link.txt').read(); assert s.startswith('Maths1 Graphics1 '); open(D+P+'link.txt','w').write(s.replace(' Mesh8 ',' ').replace('Maths1 Graphics1 ','Maths1 Mesh8 Letters1 Graphics1 '))
L=open(D+'llx/PLIST.TXT').read(); assert L.startswith('Maths1.Mod\nGraphics1.Mod\n'); open(D+'llx/PLIST.TXT','w').write(L.replace('\nMesh8.Mod\n','\n').replace('Maths1.Mod\nGraphics1.Mod\n','Maths1.Mod\nMesh8.Mod\nLetters1.Mod\nGraphics1.Mod\n'))
L=open(D+'llx/PLL.TXT').read(); assert L.startswith('Maths1.ll\nGraphics1.ll\n'); open(D+'llx/PLL.TXT','w').write(L.replace('Maths1.ll\nGraphics1.ll\n','Maths1.ll\nLetters1.ll\nGraphics1.ll\n'))
r('keytest/build_native.py',"L='Maths1 Graphics1 Text1 Keys1 KeyTest'.split()","L='Maths1 Mesh8 Letters1 Graphics1 Text1 Keys1 KeyTest'.split()")
r('keytest/build_native.py',"shutil.copy('../native/OLLX.ELF','ollx')","open('mesh8.s','w').write(open(P+'mesh8.s').read().replace('\t.set\tfb_rows, 20','\t.set\tfb_rows, 0'))   # no sound under its picture\nshutil.copy('../native/OLLX.ELF','ollx')")
r('keytest/build_native.py',"for m in L: subprocess.run(['clang']","L.remove('Mesh8')\nfor m in L: subprocess.run(['clang']")
r('keytest/build_native.py',"subprocess.run(['clang']+F+['-c','rtu1.s','-o','rtu1.o'],check=True)","[subprocess.run(['clang']+F+['-c',x+'.s','-o',x+'.o'],check=True) for x in ('rtu1','mesh8')]")
r('keytest/build_native.py',"'user22.ld','rtu1.o']","'user22.ld','rtu1.o','mesh8.o']")
r('keytest/build_native.py',"for m in L[:-1]: os.remove(m+'.Mod')","for m in ['Mesh8']+L[:-1]: os.remove(m+'.Mod')")
r('keytest/build_native.py',"in('ollx','rtu1.s','user22.ld')","in('ollx','rtu1.s','mesh8.s','user22.ld')")
# ---- the kernel: a program may ask for rows under its picture (call 11 with rows * 256); they are not shown
K='kernel.S'
r(K,'''	pushq	%r15
	movl	%edi, %r12d
	call	cur49
	movq	%rax, %rbx
	cmpq	$0, O_TAB(%rbx)
''','''	pushq	%r15
	subq	$16, %rsp                          /* Toor7-99: (%rsp) = the rows under the picture that the program asks for */
	movl	%edi, %r12d
	andl	$0xFF, %r12d
	shrl	$8, %edi
	andl	$63, %edi
	movl	%edi, (%rsp)
	call	cur49
	movq	%rax, %rbx
	cmpq	$0, O_TAB(%rbx)
''')
r(K,'''	movl	g49+12(%rip), %eax                 /* len = 32 + w*h*4 */
	imull	g49+16(%rip), %eax
''','''	movl	g49+16(%rip), %eax                 /* len = 32 + w*h*4 */
	addl	(%rsp), %eax
	imull	g49+12(%rip), %eax
''')
r(K,'''	movl	g49+16(%rip), %eax
	movl	%eax, 8(%r15)
''','''	movl	g49+16(%rip), %eax
	addl	(%rsp), %eax
	movl	%eax, 8(%r15)
''')
s=open(D+K).read(); a=s.index('screen49:\n'); b=s.index('/* ---------- the input: keyboard and mouse',a); t=s[a:b]
x='8:	movq	$-1, %rax\n9:	popq	%r15\n'; assert t.count(x)==1; t=t.replace(x,'8:	movq	$-1, %rax\n9:	addq	$16, %rsp\n	popq	%r15\n'); open(D+K,'w').write(s[:a]+t+s[b:])
r(K,'''	movl	O_CY(%rbx), %r12d
	addl	O_CH(%rbx), %r12d
	subl	%eax, %r12d
''','''	movq	O_FB(%rbx), %rcx                   /* Toor7-99: shown = min(the cell, the picture without the rows of the sound) */
	movl	8(%rcx), %ecx
	subl	%eax, %ecx
	cmpl	O_CH(%rbx), %ecx
	jle	43f
	movl	O_CH(%rbx), %ecx
43:	movl	O_CY(%rbx), %r12d
	addl	%ecx, %r12d
''')
r(K,'''	call	"Sound1.Hidden"
	movl	O_CY(%rbx), %ecx
	addl	O_CH(%rbx), %ecx
	subl	%eax, %ecx
''','''	call	"Sound1.Hidden"
	movq	O_FB(%rbx), %rcx
	movl	8(%rcx), %ecx
	subl	%eax, %ecx
	cmpl	O_CH(%rbx), %ecx
	jle	44f
	movl	O_CH(%rbx), %ecx
44:	addl	O_CY(%rbx), %ecx
''')
r('Sound1.Mod','NoteAfter(523, 180, 60, 0); NoteAfter(659, 180, 60, 150); NoteAfter(784, 180, 60, 300); NoteAfter(1047, 500, 60, 450)','NoteAfter(523, 180, 8, 0); NoteAfter(659, 180, 8, 150); NoteAfter(784, 180, 8, 300); NoteAfter(1047, 500, 8, 450)   (* Toor7-99: softly, 8 instead of 60 *)')
for p in ('desk99','fairy99','nora99'):
    if os.path.exists(H+p+'.py'): subprocess.run([sys.executable,H+p+'.py',D+P],check=True)
