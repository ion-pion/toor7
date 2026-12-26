# roots98.py IN/Roots2.Mod OUT/Roots2.Mod CACERT.PEM: the roots that NORA and the Oberon trust, checked one by one against Mozilla's own list
# (cacert.pem of the package certifi): what is not there goes out; a key that is not the same stops the work.
import sys,re,hashlib,warnings; warnings.filterwarnings('ignore')
from cryptography import x509
from cryptography.hazmat.primitives.serialization import Encoding,PublicFormat
src,dst,pem=sys.argv[1:4]
moz={}
for c in re.findall(r'-----BEGIN CERTIFICATE-----.*?-----END CERTIFICATE-----',open(pem).read(),re.S):
    k=x509.load_pem_x509_certificate(c.encode()); moz.setdefault(hashlib.sha256(k.subject.public_bytes()).digest(),[]).append(k)
s=open(src).read(); fills={m[1]:m[2] for m in re.finditer(r'PROCEDURE (Fill\d+);\s*BEGIN(.*?)END \1;',s,re.S)}
d=b''
for t in re.finditer(r'B\("([0-9a-f]+)"\)|(Fill\d+)',s[s.rindex('BEGIN'):]): d+=bytes.fromhex(t[1] if t[1] else ''.join(re.findall(r'B\("([0-9a-f]+)"\)',fills[t[2]])))
out=b''; n=p=0
while p<len(d):
    k=d[p]; h=d[p+1:p+33]; q=p+33
    if k==1: m=int.from_bytes(d[q:q+2],'big'); key=d[q+2:q+2+m]; q+=3+m+d[q+2+m]
    else: m=65 if k==2 else 97; key=d[q:q+m]; q+=m
    if h in moz:
        f=[x.public_key() for x in moz[h]]; f=[x.public_numbers().n.to_bytes((x.key_size+7)//8,'big') if k==1 else x.public_bytes(Encoding.X962,PublicFormat.UncompressedPoint) for x in f]
        assert key in f,moz[h][0].subject; out+=d[p:q]; n+=1
    else: print('out:',h.hex())
    p=q
H=out.hex(); L=['    B("%s")'%H[i:i+120] for i in range(0,len(H),120)]; G=[L[i:i+64] for i in range(0,len(L),64)]
head='''MODULE Roots2;  (* ROOTS 2 for Toor7 (14 dec 2026, formerly Radacini1; the list looked over on 24 dec 2026, Toor7-98): the roots Ozana trusts,
     from the Mozilla list, in the same format as Ozana's Radacini1. A root: kind (1 RSA, 2 P-256, 3 P-384), SHA-256 of the name (32),
     then RSA: the length of n (2), n, the length of e (1), e; or the point 04 X Y (65 / 97).
     Until Toor7-97 there were three more, which are not Mozilla's: the certificates of the network in which Claude works. They had come in with the list of
     that computer. They are out: every root here has the same name and the same key as in Mozilla's list (roots98.py checks it).
     %d roots, %d bytes. Pion & Claude, 14.12.2026 / 24.12.2026 *)

  CONST N* = %d; LEN0 = %d;
'''%(n,len(out),n,len(out))
mid=s[s.index('\n  VAR d: ARRAY LEN0'):s.index('  PROCEDURE Fill0;')]
body=''.join('  PROCEDURE Fill%d;\n  BEGIN\n%s\n  END Fill%d;\n\n'%(i,';\n'.join(g),i) for i,g in enumerate(G))
open(dst,'w').write(head+mid+body+'BEGIN\n  nd := 0; '+'; '.join('Fill%d'%i for i in range(len(G)))+'\nEND Roots2.\n'); print(n,'roots',len(out),'bytes')
