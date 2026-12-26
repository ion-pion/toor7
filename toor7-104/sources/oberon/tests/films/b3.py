import a2,sys,time
from a2 import *
n=boot('b3',8331,['a720.mp4'],audio=True,extra={'PIXIPOGO/PIXIPOGO.ELF':open('/tmp/P103F.ELF','rb').read()}); F=[]
def s(k,w=0):
    if w: time.sleep(w)
    F.append(n.shot(k))
def w(x):
    for c in x: n.key('spc' if c==' ' else c)
    n.key('ret'); time.sleep(1)
try:
    n.tap(*X(n,7),3); n.tap(*X(n,7),3); n.key('ret'); n.key('i'); s('a',3); s('b',3); s('c',3); s('d',3); n.key('f1'); time.sleep(1); w('processors'); s('p'); n.key('f2'); n.key('esc'); time.sleep(1); n.key('ret'); s('again',5); n.key('esc'); s('juno',1)
finally: sheet(F,'/tmp/b3.png',640); tail(n,1100); n.v.quit()
