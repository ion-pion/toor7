# the power goes in the middle of an update: T=.. KILL=seconds
from u101 import *
import hashlib,pxp
os.environ['MTOOLS_SKIP_CHECK']='1'; KS=os.environ['KILL']; K=0 if KS in ('conf','pix') else float(KS); PORT=int(os.environ['PORT']); h,o,f=pxp.read('up/Toor7-102.pxp'); R=[]
n=start(T+'.img',T,PORT,files={'UPDATE/Toor7-102.pxp':open('up/Toor7-102.pxp','rb').read()})
def install(n):
    n.tap(*D(n,12),2); n.tap(300,130+426+25,6)            # the settings, look for ...: it asks (there is an answer), the list is under it
    n.key('esc'); time.sleep(1); n.key('esc'); time.sleep(1)
    n.tap(*D(n,13),2)
def go(n):   # through PORTIA's neighbour: the page of the update, the package on the stick
    n.tap(*D(n,12),2); n.tap(300,130+426+25,5); a=n.shot('p'); n.tap(300,n.H-20-124-34+6+10,1.5); b=n.shot('q'); n.key('ret'); return a,b
R+=go(n); time.sleep(K)
if not K:
    g=lambda x: subprocess.run(['mtype','-i',T+'.img@@1M','::'+x],capture_output=True).stdout
    w='limine.conf' if KS=='conf' else 'PIXIPOGO/PIXIPOGO.ELF'; a=g(w); t=time.time()
    while time.time()-t<120:
        b=g(w)
        if b!=a and len(b)>0: break
    n.v.p.kill(); print('killed when',w,'changed',time.time()-t,len(a),len(b)); K=KS
else: R.append(n.shot('k')); n.v.p.kill()
time.sleep(1)
subprocess.run('dd if=%s.img of=/tmp/%s.p bs=1M skip=1 status=none'%(T,T),shell=True); print(K,subprocess.run('fsck.vfat -n /tmp/%s.p | tail -5; mtype -i %s.img@@1M ::limine.conf | grep "^/" | tail -3'%(T,T),shell=True,capture_output=True,text=True).stdout)
n=start(T+'.img',T,PORT,fresh=False); print('after the break starts:',re.findall(r'Toor7-\d+ kernel',n.v.serial())); R.append(n.shot('r'))
if KS in('conf','pix','12'): n.tap(*D(n,12),2); n.tap(300,130+426+25,5); R.append(n.shot('b')); n.key('ret')
else: R+=go(n)
time.sleep(70); R.append(n.shot('e')); n.m.close(); n.v.quit(); sheet(R,T+'.png',900)
bad=[]; print('half:',subprocess.run('mdir -b -i %s.img@@1M ::UPDATE'%T,shell=True,capture_output=True,text=True).stdout)
for k in f:
    d=subprocess.run(['mtype','-i',T+'.img@@1M','::'+k],capture_output=True).stdout
    if d!=f[k] and k not in ('limine.conf','PIXIPOGO/PIXIOLD.ELF'): bad.append(k)
print(K,'different after the second try:',bad); c=subprocess.run(['mtype','-i',T+'.img@@1M','::limine.conf'],capture_output=True,text=True).stdout; print([l for l in c.split('\n') if l.startswith('/')][-3:]); p=subprocess.run(['mtype','-i',T+'.img@@1M','::PIXIPOGO/PIXIOLD.ELF'],capture_output=True).stdout; print('old is 101:',p==open(ELF,'rb').read(),flush=True)
