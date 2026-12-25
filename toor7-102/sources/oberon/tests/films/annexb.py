import sys,struct,re
d=open(sys.argv[1],'rb').read()
P=[m.start() for m in re.finditer(b'\0\0\1',d)]+[len(d)]
N=[d[P[i]+3:P[i+1]].rstrip(b'\0') for i in range(len(P)-1)]
N=[n for n in N if n]
class B:
    def __init__(s,b): s.b=re.sub(b'\0\0\3',b'\0\0',b[:40]); s.p=0
    def u(s,n):
        v=0
        for _ in range(n): v=v*2+(s.b[s.p>>3]>>(7-(s.p&7))&1 if s.p>>3<len(s.b) else 0); s.p+=1
        return v
    def ue(s):
        z=0
        while s.u(1)==0 and z<32: z+=1
        return (1<<z)-1+s.u(z)
AU=[];cur=[]; have=False
for n in N:
    t=n[0]&31
    if t in(1,5):
        f=B(n[1:]).ue()
        if f==0 and have: AU.append(cur); cur=[]
        cur.append(n); have=True
    elif t in (6,7,8,9) :
        if have: AU.append(cur); cur=[]; have=False
        cur.append(n)
    elif t in (2,3,4,20,14,15): pass
if cur: AU.append(cur)
sps=next(n for n in N if n[0]&31==7); pps=[n for n in N if n[0]&31==8][:1]
c=bytes([1,sps[1],sps[2],sps[3],0xff,0xe1])+struct.pack('>H',len(sps))+sps+bytes([len(pps)])+b''.join(struct.pack('>H',len(p))+p for p in pps)
o=open(sys.argv[2],'wb'); o.write(struct.pack('<I',len(c))+c+struct.pack('<I',len(AU)))
for i,a in enumerate(AU): b=b''.join(struct.pack('>I',len(n))+n for n in a); o.write(struct.pack('<Ii',len(b),i)+b)
