# patch94.py DIR: the sources of Toor7-93 (kernel) -> Toor7-94. The kernel is the one of 93; only its name changes.
import sys
D=sys.argv[1]+'/'
def r(f,a,b):
    s=open(D+f).read(); assert s.count(a)==1,(f,a,s.count(a)); open(D+f,'w').write(s.replace(a,b))
r('kernel.S','"Toor7-93: no C','"Toor7-94: no C')
r('Kernel1.Mod','RS("Toor7-93 kernel - assembly','RS("Toor7-94 kernel - assembly')
