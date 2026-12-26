# 103 or later: TITANIA, THE DISK, START THE INSTALLER: where does the laptop go?
from g import *
T=os.environ.get('T','r1'); P=int(os.environ.get('PORT','8401'))
d=laptop(T); mkimg(T+'.img',files(),mb=300); n=on(T,P,T+'.img',d); v=n.v; choose(n); desk(n); F=[]
n.tap(*D(n,12),2); n.tap(150,640,1.5); F.append(n.shot('a')); n.key('ret'); time.sleep(25); F.append(n.shot('b')); print(seq(n)); print(v.serial()[-500:]); sheet(F,'/tmp/%s.png'%T,800); v.quit()
