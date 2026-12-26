# the laptop as it is now: Toor7-104 alone on the disk, no stick; Titania brings the new one
from g import *; import pxp,shutil
T='d5'; F=[]
def s(k):
    f='%s_%s.png'%(T,k); (n.v.shot(f) if not n.m else n.shot(k)); F.append(f)
n101.T=T; n=N.__new__(N); n.v=v=VM(T+'.img',T,8431,mem=2048,disk='d5.hd',stick=False,keep=True); n.m=None; n.W,n.H=1360,768; desk(n)
n.tap(*D(n,12),2); s('a'); n.tap(300,130+426+25,8); s('b'); n.key('ret'); t0=time.time()
time.sleep(10); s('c')
while time.time()-t0<170:
    x=sh('mdir -b -i d5.hd@@1M ::TOOR7')
    if 'VERSIONS105' in x: break
    time.sleep(4)
print('files are there after',int(time.time()-t0),'s'); time.sleep(12); s('d'); k=len(v.serial()); n.key('ret'); n.m.close(); n.m=None; time.sleep(4); s('e'); e=time.time()+90
while 'started PIXIPOGO' not in v.serial()[k:] and time.time()<e: time.sleep(.5)
time.sleep(12); s('f'); n.m=Mouse(v); n.m.home(); n.tap(*X(n,1),2); n.tap(*X(n,1),2.5); s('g'); n.tap(*X(n,2),3); s('h')
print(seq(n)); print(re.findall(r'[^\r\n]*(?:exception|crash|WATCHDOG)[^\r\n]*',v.serial())); sheet(F,'/tmp/d5.png',800); v.quit(); time.sleep(1)
D0='/tmp/d5d'; shutil.rmtree(D0,ignore_errors=True); os.makedirs(D0); sh('mcopy -s -o -i d5.hd@@1M ::TOOR7 %s/'%D0); sh('mcopy -s -o -i d5.hd@@1M ::EFI %s/'%D0); D0+='/TOOR7'
h2,o2,g=pxp.read('/home/claude/rel105/Toor7-105.pxp')
print('different from the package:',[k for k in o2 if not os.path.exists(os.path.join(D0,k)) or open(os.path.join(D0,k),'rb').read()!=g[k]])
print('mine kept',open(D0+'/MUSIC/mine.mp3','rb').read()==open('/tmp/mine.mp3','rb').read()); print(sh('grep "^/" %s/limine.conf; ls %s | tr "\\n" " "; ls -R /tmp/d5d/EFI; ls %s/PIXIOLD | head'%(D0,D0,D0)))
