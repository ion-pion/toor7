import a2,sys,time
from a2 import *
S=os.environ.get('SMP','1'); T='b2_%s'%S; OLD=os.environ.get('OLDK')
ex={}
n=boot(T,8320+int(S),['a720.mp4'],audio=True,**({'extra':{'Toor7-102.elf':__import__('pxp').read('/home/claude/out/Toor7-102.pxp')[2]['Toor7-102.elf']}} if OLD else {})); F=[]
if OLD:
    T+='o'
def s(k,w=0):
    if w: time.sleep(w)
    F.append(n.shot(k))
try:
    n.tap(*X(n,2),3); n.tap(*X(n,2),3); s('nora'); n.go('10.0.2.2:7100/films',6); s('films')
    n.go('10.0.2.2:7100/v720.mp4',10); s('film',2); n.key('i'); s('i',3); n.key('left'); s('seek',3); n.key('esc'); s('back',2)
    n.go('10.0.2.2:7100/frag.mp4',9); s('frag'); n.key('f'); s('fragf',2); n.key('esc'); time.sleep(1)
    # stop Pixipogo while the second processor works
    n.tap(*X(n,7),3); n.tap(*X(n,7),3); n.key('ret'); time.sleep(4); s('juno'); n.key('f1'); time.sleep(1.5); s('F1')
    def w(x):
        for c in x: n.key('spc' if c==' ' else c)
        n.key('ret'); time.sleep(1)
    w('processors'); w('stop 7'); w('processors'); s('stop',1); w('init'); time.sleep(14); s('again'); n.tap(*X(n,7),3); n.tap(*X(n,7),3); n.key('ret'); s('film2',5); n.key('f1'); time.sleep(1)
    for c in 'processors': n.key(c)
    n.key('ret'); time.sleep(1); s('proc'); print('alive',n.v.p.poll())
finally:
    sheet(F,'/tmp/%s.png'%T,640); tail(n,900); n.v.quit()
