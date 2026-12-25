import random,subprocess,struct,collections
C=collections.Counter()
for name in ('hls1','frag','end','v480'):
    b=open('films/%s.mp4'%name,'rb').read(); hd=[]
    p=0
    while p+8<=len(b):
        n,t=struct.unpack('>I4s',b[p:p+8]); hd.append((p,n if t!=b'mdat' else 16)); p+=n
    for k in range(120):
        r=random.Random(name+str(k)); d=bytearray(b)
        for i in range(r.choice([1,3,20,200])): a,n=r.choice(hd); d[a+r.randrange(n)]=r.choice([0,255,r.randrange(256),127,128])
        if k%5==0: d=d[:r.randrange(len(d))]
        open('/tmp/fz.mp4','wb').write(d)
        for args in ([],['300000','550000','100000','20000000','0']):
            try: q=subprocess.run(['./hb','/tmp/fz.mp4']+args,capture_output=True,timeout=20); c=q.returncode
            except subprocess.TimeoutExpired: c='slow'
            C[c]+=1
            if c!=0: open('/tmp/fz_%s_%d.mp4'%(name,k),'wb').write(d); print(name,k,args,c,q.stderr[-200:])
print(C)
