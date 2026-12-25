import sys,struct
b=open(sys.argv[1],'rb').read(); p=0
def u():
    global p; v=struct.unpack_from('<i',b,p)[0]; p+=4; return v
def z():
    global p; e=b.index(0,p); s=b[p:e].decode('latin1'); p=e+1; return s
assert u()==0x374A424F; k=u(); print(z(),hex(k))
n=u()
for i in range(n): a=z(); print('  imports',a,hex(u()))
n=u(); print(b[p:p+n].decode('latin1') if len(sys.argv)>2 else '  interface %d'%n); p+=n
nc,nd,nv,ns=u(),u(),u(),u(); print('  code',nc,'data',nd,'bss',nv,'syms',ns)
for i in range(ns): kd=b[p]; p+=1; v=u(); print('   ',i,kd,v,z())
