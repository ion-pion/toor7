# AvcT1.Mod: the number tables of the standard ITU-T H.264, written out as strings
from tabs import *
A=D[0][1]; X=D[1][1]
I=find('I',s8(20,-15,2,54,3,74,20,-15,2,54,3,74,-28,127,-23,104,-6,53,-1,54,7,51))
base=[o for f,o in I if 'avcodec' in f]; print(base)
base=[base[3]]+base[:3]; T=[A[b:b+2048] for b in base]
assert T[1][22:28]==s8(23,33,23,2,21,0)
R=list(range(0,460))+list(range(1012,1024))
cab=''
for t in T:
    for c in R: cab+='%02X%02X'%(t[2*c],t[2*c+1])
i=X.find(bytes([2,2,2,2,6,7,8,9])); L=X[i:i+256]; rows=[L[4*k:4*k+4] for k in range(64)]; print(rows[:3],rows[-1]); 
if rows[-1][0]==128: rows=rows[::-1]
assert list(rows[0])==[128,176,208,240]; lps=''.join('%02X'%v for r in rows for v in r)
ct=A.find(bytes([1,0,0,0,6,2,0,0,8,6,3,0,9,8,7,5])); ctl=A[ct:ct+4*68]
b=[A.find(p) for p in (bytes([1,0,0,0,5,1,0,0,7,4,1,0,7,6,5,3]),)]; print('bits',b,ct); ctb=A[b[0]:b[0]+4*68]
cl=A.find(bytes([2,0,0,0,6,1,0,0,6,6,3,0,6,7,7,6,6,8,8,7])); cb=A.find(bytes([1,0,0,0,7,1,0,0,4,6,1,0,3,3,2,5,2,3,2,0])); print('cdc',cl,cb)
tl=A.find(bytes([1,3,3,4,4,5,5,6,6,7,7,8,8,9,9,9])); tb=A.find(bytes([1,3,2,3,2,3,2,3,2,3,2,3,2,3,2,1])); print('tz',tl,tb)
for k in range(15): print(list(A[tl+16*k:tl+16*k+16]),list(A[tb+16*k:tb+16*k+16]))
s=A.find(bytes([0,1,2,3,4,5,5,4,4,3,3,4,4,4,5,5,4,4,4,4,3,3,6,7,7,7,8,9,10,9,8,7])); print('sig8',s,list(A[s:s+63])); sig=A[s:s+63]
z=A.find(bytes([0]+[1]*15+[2]*16+[3]*8)); print('last8',list(A[z:z+64])); las=A[z:z+63]
hx=lambda b: ''.join('%02X'%v for v in b)
def lines(name,h,w=120):
    o=''
    for k in range(0,len(h),w): o+='    H(%s, "%s");\n'%(name,h[k:k+w])
    return '    n := 0;\n'+o
M='''MODULE AvcT1;  (* AVC TABLES 1 (25 Dec 2026, Toor7-100): the number tables of the standard H.264 (ITU-T, 2003), for Avc1: how the contexts of the arithmetic
     decoder begin, its ranges, the codes of variable length.
     Pion & Claude, 25.12.2026 *)

  CONST NC = 472;   (* contexts we need: 0 .. 459, then 1012 .. 1023 *)

  VAR cab*: ARRAY 3776 OF CHAR;      (* 4 sets (0: I slices; 1 .. 3: cabac_init_idc 0 .. 2), NC contexts, m and n (as 0 .. 255) *)
    lps*: ARRAY 256 OF CHAR;         (* 64 states, 4 ranges *)
    ctl*, ctb*: ARRAY 272 OF CHAR;   (* coeff_token: length and code; 4 tables, 17 totals, 4 numbers of ones *)
    cdl*, cdb*: ARRAY 20 OF CHAR;    (* the same for the DC of the colours *)
    tzl*, tzb*: ARRAY 240 OF CHAR;   (* total_zeros: 15 tables of 16 *)
    sig*, las*: ARRAY 63 OF CHAR;    (* 8x8: the contexts of the map *)
    n: INTEGER;

  PROCEDURE V(c: CHAR): INTEGER;
    VAR v: INTEGER;
  BEGIN v := ORD(c) - ORD("0"); IF v > 9 THEN v := v - 7 END
    RETURN v
  END V;

  PROCEDURE H(VAR a: ARRAY OF CHAR; s: ARRAY OF CHAR);   (* the pairs of hexadecimal digits go on at a[n] *)
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i + 1 < LEN(s)) & (s[i] # 0X) DO a[n] := CHR(V(s[i]) * 16 + V(s[i + 1])); INC(n); i := i + 2 END
  END H;

'''
P=[]
hl=cab; k=0; body=''
chunks=[cab[i:i+120] for i in range(0,len(cab),120)]
for g in range(0,len(chunks),32):
    body+='  PROCEDURE C%d;\n  BEGIN\n'%(g//32)+''.join('    H(cab, "%s");\n'%c for c in chunks[g:g+32])+'  END C%d;\n\n'%(g//32); P.append('C%d'%(g//32))
M+=body
M+='  PROCEDURE Rest;\n  BEGIN\n'+lines('lps',lps)+lines('ctl',hx(ctl))+lines('ctb',hx(ctb))+lines('cdl',hx(A[cl:cl+20]))+lines('cdb',hx(A[cb:cb+20]))+lines('tzl',hx(A[tl:tl+240]))+lines('tzb',hx(A[tb:tb+240]))+lines('sig',hx(sig))+lines('las',hx(las))+'    n := 0\n  END Rest;\n\nBEGIN n := 0; '+'; '.join(P)+'; Rest\nEND AvcT1.\n'
open('AvcT1.Mod','w').write(M); print(len(M))
