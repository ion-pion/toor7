import sys,hashlib,os   # hash of everything outside the ESP
f=open(sys.argv[1],'rb'); f.seek(1024+32); a,b=__import__('struct').unpack('<QQ',f.read(16)); h=hashlib.md5(); f.seek(0); h.update(f.read(a*512)); f.seek((b+1)*512)
while True:
    d=f.read(1<<20)
    if not d: break
    h.update(d)
print(h.hexdigest())
