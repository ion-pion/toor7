# Titania -> the installer -> alone (HOW=2) or next to Fedora (HOW=1); the stick stays in; then from the disk
from g import *
HOW=os.environ.get('HOW','2'); T='r4'+HOW; F=[]
def s(n,k):
    f='%s_%s.png'%(T,k); n.v.shot(f); F.append(f)
d=laptop(T); ex={'FILMS/upright.mp4':open('/home/claude/w3/f/portrait90.mp4','rb').read()}
if os.environ.get('G'): ex['EFI/BOOT/BOOTX64.EFI']=open(os.environ['G'],'rb').read()
mkimg(T+'.img',files(ex),mb=300); n=on(T,8410+int(HOW),T+'.img',d); v=n.v; choose(n); desk(n)
n.tap(*D(n,12),2); n.tap(150,640,1.5); n.key('ret'); v.wait('A digit chooses',60); time.sleep(1.5); n.m.close(); v.keys(HOW)
if HOW=='2': v.wait('Write  ERASE',20); time.sleep(.5); v.keys('erase'); v.hmp('sendkey ret')
else: v.wait('Y = yes',20); time.sleep(.5); v.keys('y')
if os.environ.get('G'):
    v.wait('starts again now',160); time.sleep(1); s(n,'again'); v.hmp('sendkey ret'); time.sleep(14); s(n,'page'); print(seq(n)[-3:]); v.keys(os.environ.get('K','2')); time.sleep(3); s(n,'erase'); v.keys('y')
v.wait('Take the stick out',200); time.sleep(.5); s(n,'done'); a=len(v.serial()); v.hmp('sendkey ret'); time.sleep(4); 
e=time.time()+60
while 'started PIXIPOGO' not in v.serial()[a:] and time.time()<e: time.sleep(.5)
time.sleep(12); s(n,'desk'); t=v.serial()[a:]; print(re.findall(r'BdsDxe: starting [^\r\n]{0,60}|from the disk|PRETENDED GRUB|Toor7-\d+ kernel|started PIXIPOGO|next start[^\r\n]*',t)); v.quit(); time.sleep(1)
n=N.__new__(N); n101.T=T; v=VM(T+'.img',T,8410+int(HOW),mem=2048,disk=d,stick=False,keep=True); v.wait('Toor7-104 kernel',60); print('without the stick:',re.findall(r'BdsDxe: starting [^\r\n]{0,60}|PRETENDED GRUB|Toor7-\d+ kernel|next start[^\r\n]*',v.serial())); v.quit(); sheet(F,'/tmp/%s.png'%T,640)
