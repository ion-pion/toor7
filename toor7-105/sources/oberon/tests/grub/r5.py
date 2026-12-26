# the stick of now (102): Titania brings 104 while GRUB is the first in the list
from g import *; import pxp
T='r5'; F=[]; d=laptop(T); U='/home/claude/w/up/'
def s(n,k):
    f='%s_%s.png'%(T,k); (n.v.shot(f) if not n.m else n.shot(k)); F.append(f)
h_,o,f=pxp.read('/home/claude/out/Toor7-102.pxp'); f['SCREEN.TXT']=b'1360x768\n'; f['PIXIPOGO/update.cfg']=b'http://10.0.2.2:7100/up/UPDATE.TXT\n'; f['MUSIC/mine.mp3']=b'mm'*50000; mkimg(T+'.img',f,mb=300)
n=on(T,8421,T+'.img',d); v=n.v; choose(n); desk(n); n.tap(*D(n,12),2); n.tap(300,130+426+25,6); s(n,'a'); n.key('ret'); time.sleep(75); s(n,'b'); n.key('ret'); time.sleep(20); print(seq(n)[-3:]); n.m.close(); n.m=None; s(n,'c')
v.keys('u'); desk(n,2); print(seq(n)[-4:]); n.tap(*D(n,12),2); n.tap(150,640,1.5); s(n,'d'); n.key('ret'); time.sleep(16); n.m.close(); n.m=None; s(n,'e'); print(seq(n)[-3:]); v.quit()
print(sh('mtype -i r5.img@@1M ::limine.conf | grep "^/"; mdir -b -i r5.img@@1M ::/ | head -40; mdir -b -i r5.img@@1M ::MUSIC'))
D0='/tmp/r5d'; shutil=__import__('shutil'); shutil.rmtree(D0,ignore_errors=True); os.makedirs(D0); sh('mcopy -s -o -i r5.img@@1M :: %s/'%D0); h2,o2,g=pxp.read(os.environ['NEWP']); print('different from the package:',[k for k in o2 if not os.path.exists(os.path.join(D0,k)) or open(os.path.join(D0,k),'rb').read()!=g[k]]); sheet(F,'/tmp/r5.png',640)
