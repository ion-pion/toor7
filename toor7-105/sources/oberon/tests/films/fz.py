import sys,random,struct,subprocess
from concurrent.futures import ThreadPoolExecutor
names=sys.argv[2:]; N=int(sys.argv[1])
def one(k):
    r=random.Random(k); n=names[k%len(names)]; d=bytearray(open('t/%s.pak'%n,'rb').read()); al=struct.unpack('<I',d[:4])[0]
    cnt=struct.unpack('<I',d[4+al:8+al])[0]; p=8+al; spans=[]
    for i in range(cnt): sz=struct.unpack('<I',d[p:p+4])[0]; spans.append((p+8,sz)); p+=8+sz
    if r.random()<.3:
        for _ in range(r.randint(1,3)): d[4+r.randrange(al)]=r.randrange(256)
    m=r.choice([1,3,20,200])
    for _ in range(m):
        a,s=r.choice(spans); q=r.random()
        if q<.6: d[a+r.randrange(s)]=r.randrange(256)
        elif q<.8: d[a+r.randrange(min(s,40))]=r.randrange(256)
        else:
            x=a+r.randrange(s); l=min(r.randint(1,60),a+s-x); d[x:x+l]=bytes(r.randrange(256) for _ in range(l))
    f='/tmp/fz%d.pak'%(k%4); open(f,'wb').write(d)
    try: o=subprocess.run(['./h',f],capture_output=True,text=True,timeout=60)
    except subprocess.TimeoutExpired: return k,n,'HANG'
    import re
    return (k,n,o.returncode) if o.returncode not in(0,2,3) else (k,n,None)
bad=[]
for k in range(N):
    x=one(k)
    if x[2] is not None:
        bad.append(x); print(x,flush=True)
        import shutil; shutil.copy('/tmp/fz%d.pak'%(k%4),'/tmp/bad%d.pak'%len(bad))
        if len(bad)>=5: break
print('tried',k+1,'bad',len(bad))
