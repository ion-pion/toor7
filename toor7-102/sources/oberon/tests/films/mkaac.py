import pickle; B,SF=pickle.load(open('aac.pkl','rb'))
books=[B[b] for b in range(1,12)]+[SF]
cnt='';sym='';first=0
for L,C in books:
    cnt+=''.join('%03X'%sum(1 for l in L if l==k) for k in range(1,20)); sym+=''.join('%03X'%k for k in sorted(range(len(L)),key=lambda k:(L[k],C[k])))
n=[len(L) for L,C in books]; print(n,sum(n))
Z={'96l':(0,4,8,12,16,20,24,28,32,36,40,44,48,52,56,64,72,80,88,96,108,120,132,144,156,172,188,212,240,276,320,384,448,512,576,640,704,768,832,896,960,1024),
'64l':(0,4,8,12,16,20,24,28,32,36,40,44,48,52,56,64,72,80,88,100,112,124,140,156,172,192,216,240,268,304,344,384,424,464,504,544,584,624,664,704,744,784,824,864,904,944,984,1024),
'48l':(0,4,8,12,16,20,24,28,32,36,40,48,56,64,72,80,88,96,108,120,132,144,160,176,196,216,240,264,292,320,352,384,416,448,480,512,544,576,608,640,672,704,736,768,800,832,864,896,928,1024),
'32l':(0,4,8,12,16,20,24,28,32,36,40,48,56,64,72,80,88,96,108,120,132,144,160,176,196,216,240,264,292,320,352,384,416,448,480,512,544,576,608,640,672,704,736,768,800,832,864,896,928,960,992,1024),
'24l':(0,4,8,12,16,20,24,28,32,36,40,44,52,60,68,76,84,92,100,108,116,124,136,148,160,172,188,204,220,240,260,284,308,336,364,396,432,468,508,552,600,652,704,768,832,896,960,1024),
'16l':(0,8,16,24,32,40,48,56,64,72,80,88,100,112,124,136,148,160,172,184,196,212,228,244,260,280,300,320,344,368,396,424,456,492,532,572,616,664,716,772,832,896,960,1024),
'8l':(0,12,24,36,48,60,72,84,96,108,120,132,144,156,172,188,204,220,236,252,268,288,308,328,348,372,396,420,448,476,508,544,580,620,664,712,764,820,880,944,1024),
'96s':(0,4,8,12,16,20,24,32,40,48,64,92,128),'48s':(0,4,8,12,16,20,28,36,44,56,68,80,96,112,128),'24s':(0,4,8,12,16,20,24,28,36,44,52,64,76,92,108,128),
'16s':(0,4,8,12,16,20,24,28,32,40,48,60,72,88,108,128),'8s':(0,4,8,12,16,20,24,28,36,44,52,60,72,88,108,128)}
longs=['96l','64l','48l','32l','24l','16l','8l']; shorts=['96s','48s','24s','16s','8s']
for k in Z: assert list(Z[k])==sorted(set(Z[k]))
def H(a,h): return ''.join('    H(%s, "%s");\n'%(a,h[i:i+120]) for i in range(0,len(h),120))
sw=''
for k in longs+shorts: v=list(Z[k]); v+=[v[-1]]*(52-len(v)); sw+=''.join('%03X'%x for x in v)
nb=''.join('%03X'%(len(Z[k])-1) for k in longs+shorts)
def procs(name,a,h):
    ch=[h[i:i+120] for i in range(0,len(h),120)]; o='';p=[]
    for g in range(0,len(ch),40): o+='  PROCEDURE %s%d;\n  BEGIN\n'%(name,g//40)+''.join('    H(%s, "%s");\n'%(a,c) for c in ch[g:g+40])+'  END %s%d;\n\n'%(name,g//40); p.append('%s%d'%(name,g//40))
    return o,p
a,p=procs('S','sym',sym); b,q=procs('W','swb',sw)
M='''MODULE AacT1;  (* AAC TABLES 1 (25 Dec 2026, Toor7-100): the codes and the bands of the standard ISO/IEC 14496-3 (AAC), for Aac1.
     The codes of a book are in order: counting them by length is enough to find them again.
     Pion & Claude, 25.12.2026 *)

  VAR cnt*: ARRAY 12 * 19 OF INTEGER;      (* book (0 .. 10; 11 = the scale factors), how many codes of 1 .. 19 bits *)
    sym*: ARRAY %d OF INTEGER;           (* the values, book after book, in the order of the codes *)
    swb*: ARRAY 12 * 52 OF INTEGER;        (* where the bands begin: 7 long (96, 64, 48, 32, 24, 16, 8 kHz), 5 short (96, 48, 24, 16, 8) *)
    nswb*: ARRAY 12 OF INTEGER;            (* how many bands *)
    n: INTEGER;

  PROCEDURE V(c: CHAR): INTEGER;
    VAR v: INTEGER;
  BEGIN v := ORD(c) - ORD("0"); IF v > 9 THEN v := v - 7 END
    RETURN v
  END V;

  PROCEDURE H(VAR a: ARRAY OF INTEGER; s: ARRAY OF CHAR);   (* groups of 3 hexadecimal digits *)
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i + 2 < LEN(s)) & (s[i] # 0X) DO a[n] := V(s[i]) * 256 + V(s[i + 1]) * 16 + V(s[i + 2]); INC(n); i := i + 3 END
  END H;

'''%sum(n)+a+b+'BEGIN\n  n := 0; '+'; '.join(p)+'; n := 0; '+'; '.join(q)+';\n  n := 0;\n'+H('cnt',cnt)+'  n := 0;\n'+H('nswb',nb)+'  n := 0\nEND AacT1.\n'
open('AacT1.Mod','w').write(M); print(len(M))
