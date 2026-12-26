import a2,sys,time
from a2 import *
S=os.environ.get('SMP','1'); T='b1_%s'%S
n=boot(T,8310+int(S),['a720.mp4','portrait90.mp4','b43.mp4','sar.mp4'],audio=True); F=[]
def s(k,w=0):
    if w: time.sleep(w)
    F.append(n.shot(k)); 
try:
    n.tap(*X(n,7),3); n.tap(*X(n,7),3)
    n.key('down'); time.sleep(.5); n.key('ret'); s('p1',5); s('p2',1.5); n.key('f'); s('fill',1.5); n.key('f'); n.key('i'); n.key('right'); s('seek',2); n.key('spc'); s('pause1',1); s('pause2',1); n.key('spc'); s('go',2)
    n.key('f1'); s('F1',2); n.key('f2'); s('F2',1); n.key('f3'); s('F3',2); 
    n.key('esc'); s('out',2); n.key('down'); n.key('ret'); s('b43',5); n.key('esc'); time.sleep(1); n.key('down'); n.key('ret'); s('sar',5); s('end',5)
    n.key('esc'); s('juno2',2); print('alive',n.v.p.poll())
finally:
    sheet(F,'/tmp/%s.png'%T,640); tail(n,900); n.v.quit()
