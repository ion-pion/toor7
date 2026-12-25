# his way: the stick has 101; TITANIA brings 102; then the installer of 102 from that same stick
from h import *; import pxp
sh=lambda x: subprocess.run(x,shell=True,capture_output=True,text=True).stdout
h,o,f=pxp.read('/home/claude/out/Toor7-101.pxp'); f['SCREEN.TXT']=b'1360x768\n'; f['PIXIPOGO/update.cfg']=b'http://10.0.2.2:7100/up/UPDATE.TXT\n'; f['MUSIC/mine.mp3']=b'mm'*50000; mkimg('e3.img',f,mb=300); fedora('e3.hd',60)
n=up('e3',8571,disk='e3.hd',keep=False,img='e3.img') if 0 else None
n101.T='e3'; n=N.__new__(N); n.v=VM('e3.img','e3',8571,mem=2048,disk='e3.hd'); n.W,n.H=1360,768; v=n.v; v.wait('started PIXIPOGO',90); time.sleep(14); n.m=Mouse(v); n.m.home(); F=[]
n.tap(*D(n,12),2); n.tap(300,130+426+25,6); F.append(n.shot('a')); n.key('ret'); at=time.time()
time.sleep(60); F.append(n.shot('b'))
for i in range(12):
    time.sleep(10); 
    s=sh('mdir -b -i e3.img@@1M ::UPDATE 2>&1')
    if 'HALF' not in s and i>2: break
F.append(n.shot('c')); n.key('ret'); k=len(v.serial()); v.wait('Gate 1i',90); time.sleep(3); n.m.close(); v.shot('e3_d.png'); F.append('e3_d.png'); print(re.findall(r'Toor7-\d+ kernel',v.serial())); v.wait('Toor7-102 kernel',60); time.sleep(25)
n.m.again(); n.m.home(); n.tap(*D(n,12),2); F.append(n.shot('e')); n.tap(150,640,1.5); n.key('ret'); v.wait('A digit chooses',90); time.sleep(2.5); n.m.close(); v.keys('2'); v.wait('Write  ERASE',30); time.sleep(.5); v.keys('erase'); v.hmp('sendkey ret'); v.wait('Done. Toor7 has',100); v.shot('e3_f.png'); F.append('e3_f.png'); v.quit(); time.sleep(1)
print(sh('mtype -i e3.hd@@1M ::TOOR7/limine.conf | grep "^/"; mdir -b -i e3.hd@@1M ::TOOR7/MUSIC')); sheet(F,'e3.png',800)
