from tabs import *
A=D[0][1]
want={1:(81,[11,9,11,10,7]),2:(81,[9,7,9,8,6,8]),3:(81,[1,4,8,4,5,8]),4:(81,[4,5,8,5,4,8]),5:(81,[13,12,11,11,10]),6:(81,[11,10,9,9,9,9]),7:(64,[1,3,6,7,8,9]),8:(64,[5,4,5,6,7,8]),9:(169,[1,3,6,8,9,10]),10:(169,[6,5,6,6,7,8]),11:(289,[4,5,6,7,8,8])}
lo,hi=12200000,12240000
B={}
def full(cs):   # prefix free and complete
    s=sorted((c<<(16-l),l) for c,l in cs); x=0
    for c,l in s:
        if c!=x: return False
        x+=1<<(16-l)
    return x==65536
for b,(n,h) in want.items():
    bits=[i for i in range(lo,hi) if A[i:i+len(h)]==bytes(h) and all(1<=v<=16 for v in A[i:i+n]) and sum(2.0**-v for v in A[i:i+n])==1]
    if not bits: print(b,'no bits',[i for i in range(lo,hi) if A[i:i+len(h)]==bytes(h)]); continue
    L=A[bits[0]:bits[0]+n]; ok=[]
    for o in range(lo,hi,2):
        C=struct.unpack('<%dH'%n,A[o:o+2*n])
        if all(c>>l==0 for c,l in zip(C,L)) and full(list(zip(C,L))): ok.append(o)
    print(b,bits,ok); B[b]=(list(L),list(struct.unpack('<%dH'%n,A[ok[0]:ok[0]+2*n])))
sc=A.find(u32(0x3ffe8,0x3ffe6,0x3ffe7,0x3ffe5,0x7fff5)); C=struct.unpack('<121I',A[sc:sc+484])
for i in range(lo,hi):
    if A[i:i+10]==bytes([18,18,18,18,19,19,19,19,19,19]) and sum(2.0**-v for v in A[i:i+121])==1: L=list(A[i:i+121]); break
s=sorted((c<<(19-l),l) for c,l in zip(C,L)); x=0
for c,l in s: assert c==x; x+=1<<(19-l)
print('sf ok',i,x==1<<19); SF=(L,list(C))
# canonical?
for b,(L,C) in list(B.items())+[('sf',SF)]:
    s=sorted(range(len(L)),key=lambda k:(L[k],C[k])); j=[C[k]<<(19-L[k]) for k in s]; print(b,'canonical',j==sorted(j))
# swb offsets
import re
def u16at(o):
    v=[]; 
    while True:
        x=struct.unpack('<H',A[o:o+2])[0]; v.append(x); o+=2
        if x in(1024,128) and len(v)>10: return v
        if len(v)>60: return None
S={}
for i in range(lo,hi,2):
    if A[i:i+8]==u16(0,4,8,12) and A[i-2:i]!=b'': 
        v=u16at(i)
        if v and v==sorted(set(v)): S.setdefault(tuple(v),i)
for v,i in S.items(): print(i,len(v)-1,v)
import pickle; pickle.dump((B,SF),open('aac.pkl','wb'))
