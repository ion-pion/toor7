from s1 import *
import random
def fz(seed,where,n=1200):
    r=random.Random(seed); L=[]
    base=S+go('10.0.2.2:7110/'+r.choice(['page','poze'])) if where=='nora' else S1
    ks=[1066,1067,1112,9,1019,1020,1021,1022,1092,1093,1122,1123,1111,20,23,12,18,6,4,1,3,22,24,26,10]
    for i in range(n):
        q=r.random()
        if q<.35: L.append('tap %d %d'%(r.randrange(1366),r.randrange(700)))
        elif q<.55: L.append('key %d'%r.choice(ks))
        elif q<.7: L.append('type '+''.join(r.choice('abcdefgh 0123456789.:/+-#@|,xC') for _ in range(r.randrange(1,9))))
        elif q<.76: L.append('move %d %d'%(r.randrange(1366),r.randrange(768)))
        elif q<.8: L+=['buttons 2','buttons 0']
        elif q<.83: L+=['buttons 4','buttons 0']
        elif q<.88: L+=['mods %d'%r.choice([1,2,4]),'key %d'%r.choice([9,43,45,48,49,50,1021,1022,61]),'mods 0']
        elif q<.93: L+=['down','move %d %d'%(r.randrange(1366),r.randrange(690)),'move %d %d'%(r.randrange(1366),r.randrange(690)),'up']
        elif q<.98: c=r.randrange(1,70); L+=['hold %d'%c,'wait %d'%r.randrange(1,20),'free %d'%c]
        else: L.append('tap %d 735'%r.choice([357,411]))
    L.append('tap %d 735'%(411 if where=='nora' else 357)); L.append('wait 9'); L.append('shot f%s%d'%(where[0],seed))
    o=run(base+'\n'.join(L),new=True,t=300); bad=[x for x in o[1].split('\n') if 'exit' in x or 'trap' in x.lower() or 'index' in x.lower()]
    print(where,seed,o[0]!=[],bad,'' if o[0] else o[1][-300:])
import sys
for s in range(int(sys.argv[1]),int(sys.argv[2])): fz(s,'nora'); fz(s,'synth')
