# dem.py film.mp4 out.pak : the video samples of an mp4, for the test harness
import struct,sys
d=open(sys.argv[1],'rb').read()
def boxes(a,e):
    while a+8<=e:
        n,t=struct.unpack('>I4s',d[a:a+8]); h=8
        if n==1: n=struct.unpack('>Q',d[a+8:a+16])[0]; h=16
        if n==0: n=e-a
        yield t,a+h,a+n; a+=n
def find(path,a=0,e=len(d)):
    for t,s,f in boxes(a,e):
        if t==path[0]:
            if len(path)==1: yield s,f
            else: yield from find(path[1:],s,f)
for s,f in find([b'moov',b'trak']):
    h=next(find([b'mdia',b'hdlr'],s,f))[0]
    if d[h+8:h+12]==(b'soun' if len(sys.argv)>3 else b'vide'): break
st=next(find([b'mdia',b'minf',b'stbl'],s,f))
sd=next(find([b'stsd'],*st))[0]; e=sd+8; 
if len(sys.argv)>3:
    E=next(find([b'esds'],e+36,e+struct.unpack('>I',d[e:e+4])[0])); x=E[0]+4
    def tag():
        global x
        t=d[x]; x+=1; l=0
        while True:
            c=d[x]; x+=1; l=l*128+(c&127)
            if c<128: break
        return t,l
    assert tag()[0]==3; x+=3; assert tag()[0]==4; x+=13; t,l=tag(); assert t==5; avcC=d[x:x+l]
else: av=next(find([b'avcC'],e+8+78,e+struct.unpack('>I',d[e:e+4])[0])); avcC=d[av[0]:av[1]]
u=lambda a:struct.unpack('>I',d[a:a+4])[0]
z=next(find([b'stsz'],*st))[0]; n=u(z+8); sz=[u(z+4) or u(z+12+4*i) for i in range(n)]
c=next(find([b'stco'],*st))[0]; co=[u(c+8+4*i) for i in range(u(c+4))]
q=next(find([b'stsc'],*st))[0]; sc=[(u(q+8+12*i),u(q+12+12*i)) for i in range(u(q+4))]
t=next(find([b'stts'],*st))[0]; dts=[];x=0
for i in range(u(t+4)):
    for k in range(u(t+8+8*i)): dts.append(x); x+=u(t+12+8*i)
ct=[0]*n
for a,_ in find([b'ctts'],*st):
    i=0
    for k in range(u(a+4)):
        for j in range(u(a+8+8*k)): ct[i]=struct.unpack('>i',d[a+12+8*k:a+16+8*k])[0]; i+=1
o=open(sys.argv[2],'wb'); o.write(struct.pack('<I',len(avcC))+avcC+struct.pack('<I',n)); i=0
for k,off in enumerate(co):
    per=[m for f,m in sc if f<=k+1][-1]
    for j in range(per):
        if i<n: o.write(struct.pack('<Ii',sz[i],dts[i]+ct[i])+d[off:off+sz[i]]); off+=sz[i]; i+=1
