from n101 import *
import pxp
def start(img,name,port,fresh=True,files={},keep=False):
    if fresh:
        h,o,f=pxp.read('/home/claude/rel101/Toor7-101.pxp'); f['SCREEN.TXT']=(GEO+'\n').encode(); f['PIXIPOGO/update.cfg']=b'http://10.0.2.2:7100/up/UPDATE.TXT\n'; f['PIXIPOGO/PIXIPOGO.ELF']=open(ELF,'rb').read(); f.update(files); mkimg(img,f,mb=300)
    n=N.__new__(N); n.v=VM(img,name,port,mem=2048,keep=keep); n.W,n.H=map(int,GEO.split('x')); n.v.wait('started PIXIPOGO',90); time.sleep(14); n.m=Mouse(n.v); n.m.home(); return n
X=lambda n,k:(n.W//2-15*27+k*54+27, n.H-58)
D=lambda n,k:(n.W//2-(n.W-64)//14*7+k*((n.W-64)//14)+46, n.H-128)   # the row of the desk: 0 ARIEL, 1 NORA ... 12 TITANIA, 13 COURT
if __name__=='__main__':
    import pxp
    n=start(T+'.img',T,8413); F=[]
    def s(): F.append(n.shot(str(len(F)+1)))
    n.tap(*D(n,12),2); s(); n.tap(300,130+426+25,5); s(); n.key('ret'); time.sleep(12); s(); 
    for i in range(9): time.sleep(12); s()
    s(); sheet(F,T+'.png',900); n.key('ret'); time.sleep(3)
    try: n.v.wait('Toor7-102 kernel',60); print('102 starts')
    except Exception as e: print(str(e)[-1500:])
    time.sleep(40); n.shot('z'); n.v.quit()
