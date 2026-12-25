# patch96.py DIR: the sources of Toor7-95 -> Toor7-96. The kernel only changes its name; new: the Gate (gate96.py), Synth9 (9e), KeyTest (2).
import sys,os,shutil
H=os.path.dirname(os.path.abspath(__file__))+'/'; D=sys.argv[1]+'/'
def r(f,a,b):
    s=open(D+f).read(); assert s.count(a)==1,(f,a,s.count(a)); open(D+f,'w').write(s.replace(a,b))
r('kernel.S','"Toor7-95: no C','"Toor7-96: no C')
r('Kernel1.Mod','RS("Toor7-95 kernel - assembly','RS("Toor7-96 kernel - assembly')
shutil.copy(H+'96/Synth9.Mod',D+'pixipogo/'); shutil.copy(H+'96/KeyTest.Mod',D+'keytest/'); shutil.copy(H+'96/build_native.py',D+'keytest/')
for a,b in (('Gate1f.Mod','Gate1g.Mod'),('uefi5.s','uefi6.s'),('bg1f.sh','bg1g.sh')): os.rename(D+'gate/'+a,D+'gate/'+b)
