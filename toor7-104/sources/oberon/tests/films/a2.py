import os,sys
os.environ.setdefault('GEO','1360x768'); os.environ['PXP']='/home/claude/out/Toor7-102.pxp'
from h import *
import h
rd=lambda n:open('/home/claude/w3/f/'+n,'rb').read()
def boot(name,port,films,**kw):
    fs={'FILMS/%d %s'%(i,n):rd(n) for i,n in enumerate(films)}
    fs['PIXIPOGO/PIXIPOGO.ELF']=open('/tmp/P103.ELF','rb').read(); fs['Toor7-102.elf']=open('/tmp/K103.elf','rb').read(); fs.update(kw.pop('extra',{}))
    return up(name,port,mb=kw.pop('mb',400),extra=fs,**kw)
def tail(n,k=1500): print(n.v.serial()[-k:])
if __name__=='__main__':
    n=boot('a2',8302,['a720.mp4','portrait90.mp4','b43.mp4'],audio=True)
    try:
        F=[]; n.tap(*X(n,7),3); n.tap(*X(n,7),3); F.append(n.shot('juno')); n.key('ret'); time.sleep(6); F.append(n.shot('f1')); time.sleep(3); F.append(n.shot('f2')); n.key('i'); time.sleep(2); F.append(n.shot('f3'))
        sheet(F,'/tmp/a2.png',900)
    finally: tail(n); n.v.quit()
