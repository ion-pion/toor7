# mkupdate.py PACKAGE.pxp VERSION "DATE" NEWS.txt > UPDATE.TXT
# UPDATE.TXT goes into the release, next to the package: it is what Titania (Renew1.Mod) reads when she looks for a new version.
# NEWS.txt: one thing on a line, at most 8 lines of 95 letters. Only the newest release of the repository (the "latest" one) is asked.
import sys,hashlib,os
p,v,d,n=sys.argv[1:5]; b=open(p,'rb').read(); assert b.startswith(b'PXP1 Toor7-%d '%int(v)),b[:30]
L=[l.strip() for l in open(n) if l.strip()]; assert len(L)<=8 and all(len(l)<=95 and l.isascii() for l in L)
sys.stdout.write('TOOR7 UPDATE\nVERSION %s\nFILE %s\nSIZE %d\nSHA256 %s\nDATE %s\n'%(v,os.path.basename(p),len(b),hashlib.sha256(b).hexdigest(),d)+''.join('NEW %s\n'%l for l in L))
