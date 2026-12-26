# the stick of now (102): Titania brings 104 while GRUB is the first in the list
from g import *; import pxp
T='d7'; F=[]; d=laptop(T); U='/home/claude/w/up/'
def s(n,k):
    f='%s_%s.png'%(T,k); (n.v.shot(f) if not n.m else n.shot(k)); F.append(f)
h_,o,f=pxp.read('/home/claude/out/Toor7-104.pxp'); f['SCREEN.TXT']=b'1360x768\n'; f['PIXIPOGO/update.cfg']=b'http://10.0.2.2:7100/up/UPDATE.TXT\n'; f['MUSIC/mine.mp3']=b'mm'*50000; mkimg(T+'.img',f,mb=300)
n=on(T,8451,T+'.img',d); v=n.v; choose(n); desk(n); n.tap(*D(n,12),2); n.tap(300,130+426+25,6); s(n,'a'); n.key('ret'); 
for i in range(40):
    x=sh('mdir -b -i d7.img@@1M ::UPDATE 2>&1; mdir -b -i d7.img@@1M ::/')
    if 'HALF' not in x and 'VERSIONS105' in x: break
    time.sleep(6)
print('after s',i*6); time.sleep(12); s(n,'b'); n.key('ret'); n.m.close(); n.m=None; desk(n,2); print(seq(n)[-4:]); n.tap(*X(n,2),2); n.tap(*X(n,2),2.5); n.m.close(); v.hmp('sendkey ctrl-l'); time.sleep(.5); v.keys('10.0.2.2'); v.hmp('sendkey shift-semicolon'); v.keys('7100/up/p.mp4'); v.hmp('sendkey ret'); time.sleep(12); v.shot('d7_film.png'); F.append('d7_film.png'); time.sleep(3); v.shot('d7_film2.png'); F.append('d7_film2.png'); v.quit()
print(sh('mtype -i d7.img@@1M ::limine.conf | grep "^/"; mdir -b -i d7.img@@1M ::/ | head -40; mdir -b -i d7.img@@1M ::MUSIC'))
D0='/tmp/d7d'; shutil=__import__('shutil'); shutil.rmtree(D0,ignore_errors=True); os.makedirs(D0); sh('mcopy -s -o -i d7.img@@1M :: %s/'%D0); h2,o2,g=pxp.read(os.environ['NEWP']); print('different from the package:',[k for k in o2 if not os.path.exists(os.path.join(D0,k)) or open(os.path.join(D0,k),'rb').read()!=g[k]]); sheet(F,'/tmp/d7.png',640)
