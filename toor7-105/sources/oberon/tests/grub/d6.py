# the way back on the disk (row 2), then Nora in 105 with a site, a film, a download
from g import *
T='d6'; F=[]
def s(k):
    f='%s_%s.png'%(T,k); (n.v.shot(f) if not n.m else n.shot(k)); F.append(f)
def boot(row,port):
    n=N.__new__(N); n101.T=T; n.v=VM(T+'.img',T,port,mem=2048,disk='d5.hd',stick=False,keep=True); n.m=None; n.W,n.H=1360,768; n.v.wait('Toor7 Gate',60); time.sleep(2.5); n.v.hmp('sendkey '+row); n.v.wait('started PIXI',90); time.sleep(14); n.m=Mouse(n.v); n.m.home(); return n
n=boot('1',8442); v=n.v; n.tap(*X(n,2),2); n.tap(*X(n,2),3); n.m.close()
def ty(t,w=6):
    for i,x in enumerate(t.split(':')):
        if i: v.hmp('sendkey shift-semicolon'); time.sleep(.2)
        v.keys(x)
    time.sleep(.3); v.hmp('sendkey ret'); time.sleep(w)
v.hmp('sendkey ctrl-l'); time.sleep(.5); ty('10.0.2.2:7100/'); v.shot(T+'_p1.png'); F.append(T+'_p1.png')
v.hmp('sendkey ctrl-t'); time.sleep(1); ty('10.0.2.2:7110/'); v.shot(T+'_p2.png'); F.append(T+'_p2.png')
v.hmp('sendkey ctrl-t'); time.sleep(1); ty('10.0.2.2:7100/film.mp4',9); v.shot(T+'_film.png'); F.append(T+'_film.png'); v.hmp('sendkey esc'); time.sleep(2); v.shot(T+'_back.png'); F.append(T+'_back.png')
v.hmp('sendkey ctrl-l'); time.sleep(.5); ty('10.0.2.2:7100/r/big.zip',4); v.shot(T+'_dl.png'); F.append(T+'_dl.png')
time.sleep(25); v.shot(T+'_dl2.png'); F.append(T+'_dl2.png')
print([l for l in v.serial().split('\n') if re.search('exception|crash|WATCHDOG|stopp',l)]); v.quit(); sheet(F,'/tmp/d6.png',800); print(sh('mdir -/ -i d5.hd@@1M ::TOOR7/DOWNLOAD 2>&1 | tail -8'))
