# the whole way: stick -> TITANIA -> installer -> alone on the disk -> files, films, restart, off
import os; os.environ.setdefault('PXP','/home/claude/rel102/Toor7-102.pxp')
from h import *; import urllib.request
def off(n): n.key('esc'); n.key('esc'); time.sleep(.8); n.key('esc'); time.sleep(.5); n.tap(*X(n,0),1); n.m.to(1320,40); n.m.click(); time.sleep(1.2); n.key('ret'); return ended(n,60)
def put(v,name,b):
    r=urllib.request.Request('http://127.0.0.1:%d/files/%s'%(v.port,urllib.parse.quote(name)),data=b,headers={'X-Password':v.pw},method='PUT'); t=time.time(); x=urllib.request.urlopen(r,timeout=200).read().decode(); print('put',name,len(b),'in',round(time.time()-t,1),x.strip()); return b
if __name__=='__main__':
    big={'FILMS/Test film.mp4':open('/home/claude/v/films/j360.mp4','rb').read(),'MUSIC/Mine é ș.mp3':os.urandom(300001)}
    fedora('e1.hd',120); n=up('e1',8551,disk='e1.hd',extra=big); v=n.v; F=[]; n.tap(*D(n,12),2); n.tap(150,640,1.5); n.key('ret'); v.wait('A digit chooses',60); time.sleep(2); n.m.close(); v.keys('2'); v.wait('Write  ERASE',20); time.sleep(.5); v.keys('erase'); v.hmp('sendkey ret'); v.wait('Done. Toor7 has',100); time.sleep(.5)
    v.shot('e1_i.png'); v.quit(); time.sleep(1)
    n=up('e1',8552,disk='e1.hd',stick=False,keep=True); v=n.v; v.pw=re.search(r'password[^\n]*?(\d{6})',v.serial()).group(1); W={}
    for nm,k in (('A film.mp4',60),('A song é.mp3',5),('Book.pdf',1),('pic.jpg',2)): W[nm]=put(v,nm,os.urandom(1<<20)*k+os.urandom(77))
    print(re.findall(r'"free":\d+|"where":"[^"]*"|free[^,]{0,20}',v.http('/files/list'))[:3])
    n.tap(*D(n,1),4); n.go('10.0.2.2:7100/dl',5)
    for i in (5,3,1,0): n.tap(240,138+int(i*36.2),2)
    time.sleep(14); n.tap(1200,36,3); F.append(n.shot('l')); n.tap(*X(n,7),3); F.append(n.shot('j')); n.key('ret'); time.sleep(5); F.append(n.shot('k')); n.key('esc'); time.sleep(1); n.tap(*X(n,4),2); F.append(n.shot('m'))
    n.tap(*X(n,0),2); n.m.to(1320,40); n.m.click(); time.sleep(1); n.key('down','ret'); at=len(v.serial()); time.sleep(3)
    for i in range(80):
        if 'started PIXIPOGO' in v.serial()[at:]: break
        time.sleep(.5)
    print('started again:','started PIXIPOGO' in v.serial()[at:]); time.sleep(14); n.m.again(); n.m.home(); n.m.to(1320,40); n.m.click(); time.sleep(1.2); F.append(n.shot('o')); n.key('ret'); print('off:',ended(n,60)); print(re.findall(r'[^\r\n]*(?:exception|crash|WATCHDOG|REFUSED|could not)[^\r\n]*',v.serial()) or 'fine')
    sheet(F,'e1.png',900); print(subprocess.run('dd if=e1.hd of=/tmp/f.p bs=1M skip=1 count=122878 conv=sparse status=none; fsck.vfat -n /tmp/f.p | tail -3; rm /tmp/f.p; mdir -b -i e1.hd@@1M ::TOOR7/FILMS ::TOOR7/MUSIC ::TOOR7/BOOKS ::TOOR7/PICTURES ::TOOR7/SHARED; mdir -i e1.hd@@1M ::TOOR7/GATE.TXT | tail -1',shell=True,capture_output=True,text=True).stdout)
    for nm,b in W.items():
        d={'mp4':'FILMS','mp3':'MUSIC','pdf':'BOOKS','jpg':'PICTURES'}[nm[-3:]]; r=subprocess.run(['mtype','-i','e1.hd@@1M','::TOOR7/%s/%s'%(d,nm)],capture_output=True).stdout; print(nm,'same' if r==b else 'DIFFERENT %d %d'%(len(r),len(b)))
