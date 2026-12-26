# life on the disk alone: q1.py NAME PORT
from h import *; import urllib.request
T,PORT=sys.argv[1],int(sys.argv[2]); os.environ['T']=T
t=time.time(); n=up(T,PORT,disk=T+'.hd',stick=False,keep=True); v=n.v; F=[]
def s(): F.append(n.shot('q%d'%len(F)))
s(); print(re.findall(r'disk: TOOR7[^\r\n]*|Files2:[^\r\n]*',v.serial()))
n.tap(*D(n,12),2); n.tap(150,640,1.5); s(); time.sleep(20); s()
v.pw=re.search(r'password[^\n]*?(\d{6})',v.serial()).group(1)
b=os.urandom(1<<20)*33+b'tail'
r=urllib.request.Request('http://127.0.0.1:%d/share/put?name=%s'%(PORT,'Film%20one.mp4'),data=b,headers={'X-Password':v.pw}) if 0 else None
print(open('/home/claude/w2/u.txt').read() if 0 else '')
def do(x,t=2,c=700):
    k=len(v.serial()); v.http('/terminal/write?'+urllib.parse.quote(x)); time.sleep(t); print('>>>',x); print(re.sub(r'\[Sched1 clock[^\]]*\]\n?','',v.serial()[k:].replace('\r',''))[-c:])
do('disk')
n.key('esc'); time.sleep(1); n.key('esc'); time.sleep(1); n.m.to(1320,40); n.m.click(); time.sleep(1); s(); n.key('ret'); print('off:',ended(n,60)); print(re.findall(r'Power1[^\r\n]*',v.serial()))
sheet(F,T+'_q.png',900)
if T!='c': print(subprocess.run('dd if=%s.hd of=/tmp/f.p bs=1M skip=1 count=%d conv=sparse status=none; fsck.vfat -n /tmp/f.p | tail -3; rm /tmp/f.p'%(T,{'a':40958,'b':511998,'c':1048575}[T]),shell=True,capture_output=True,text=True).stdout)
