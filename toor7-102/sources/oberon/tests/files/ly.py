import subprocess,os,hashlib,random,shutil,struct,time
from cryptography.hazmat.primitives.ciphers.aead import ChaCha20Poly1305 as C
R='/tmp/ly'; shutil.rmtree(R,ignore_errors=True); os.makedirs(R+'/S')
def run(*a): return subprocess.run(['./ly',R]+list(a),capture_output=True,text=True).stdout.strip()
ok=0
for n in [0,1,100,65000,65536-13-1,65536,65537,200000]:
    d=os.urandom(n); open(R+'/S/my file.bin','wb').write(d); r=run('l','/S/my file.bin','/S/my file.bin.ily','pass word'); assert r.startswith('3 |'),r
    f=r.split('|')[1]; b=open(R+f,'rb').read(); h=b[:60]; mk=hashlib.pbkdf2_hmac('sha256',b'pass word',h[8:24],1<<18,96); p=60; cnt=0; last=0; pl=[]
    while not last:
        last=b[p]; m=int.from_bytes(b[p+1:p+4],'big'); no=bytearray(h[24:36]); 
        for i in range(4): no[8+i]^=(cnt>>(24-8*i))&255
        pl.append(C(mk[:32]).decrypt(bytes(no),b[p+4:p+4+m+16],h+struct.pack('>I',cnt)+b[p:p+4])); p+=m+20; cnt+=1
    assert p==len(b)   # the outer layer is what RFC 8439 says
    r=run('u',f,'/S','pass word'); assert r.startswith('3 |'),(n,r); g=r.split('|')[1]; assert open(R+g,'rb').read()==d,(n,g); ok+=1; os.remove(R+f); os.remove(R+g)
print('same after lock and unlock:',ok,'of 8, last name',g)
d=os.urandom(150000); open(R+'/S/a.txt','wb').write(d); f=run('l','/S/a.txt','/S/a.ily','x').split('|')[1]; b=open(R+f,'rb').read(); print(run('u',f,'/S','y'))
bad=0
for k in range(40):
    c=bytearray(b); q=random.randrange(len(c)); 
    if k%4==3: c=c[:q]
    else: c[q]^=1<<random.randrange(8)
    open(R+'/S/b.ily','wb').write(c); r=run('u','/S/b.ily','/S','x'); bad+= not r.startswith('4 ')
    if k in(0,3,7): print(q,r)
print('changed files let through:',bad); print(run('l','/S/a.txt','/S/c.ily','x','90000')); print(sorted(os.listdir(R+'/S')))
