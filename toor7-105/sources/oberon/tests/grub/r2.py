# Titania's installer and "start again", with the stick; then alone on the disk; then the disk by itself
from g import *
T='r2'; F=[]
def s(n,k):
    f='%s_%s.png'%(T,k)
    if n.m: n.shot(k)
    else: n.v.shot(f)
    F.append(f)
d=laptop(T); mkimg(T+'.img',files(),mb=300); n=on(T,8402,T+'.img',d); v=n.v; choose(n); desk(n)
n.tap(*D(n,12),2); n.tap(150,640,1.5); s(n,'a'); n.key('ret'); v.wait('A digit chooses',60); time.sleep(1.5); n.m.close(); n.m=None; s(n,'b'); print(seq(n)); print(re.findall(r'next start[^\r\n]*',v.serial()))
v.keys('x'); time.sleep(2); s(n,'c'); v.keys('1'); desk(n,2); n.tap(*X(n,0),2); n.m.to(1320,40); n.m.click(); time.sleep(1.5); s(n,'d'); n.key('down'); n.key('ret'); time.sleep(22); n.m.close(); n.m=None; s(n,'e'); print(seq(n)[-4:])
sheet(F,'/tmp/r2.png',640); v.quit()
