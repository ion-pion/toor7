# sc.py: small language -> host script.  r X Y (right click)  l X Y (left click)  d X Y X2 Y2 (drag)  k CODE..  t TEXT  s FILE (shot)  other lines as they are
import sys
o=[]
for l in sys.stdin.read().split('\n'):
    w=l.split()
    if not w: continue
    if w[0] in('r','l'):
        b=2 if w[0]=='r' else 1; x,y=w[1:3]; o+=['mouse %s %s 0'%(x,y),'mouse %s %s %d'%(x,y,b),'mouse %s %s 0'%(x,y),'sleep 1']
    elif w[0]=='d': o+=['mouse %s %s 0'%(w[1],w[2]),'mouse %s %s 1'%(w[1],w[2]),'mouse %s %s 1'%(w[3],w[4]),'mouse %s %s 0'%(w[3],w[4])]
    elif w[0]=='z': o+=['sleep 3']*int(w[1])
    elif w[0]=='k': o+=['key '+x for x in w[1:]]
    elif w[0]=='t': o+=['type '+l[2+i:2+i+16] for i in range(0,len(l)-2,16)]
    elif w[0]=='s': o+=['sleep 1','shot '+w[1]+'.ppm']
    else: o.append(l)
print('\n'.join(o))
