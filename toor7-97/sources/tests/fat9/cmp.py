# what an independent reader (mtools) finds, against the model
import sys,subprocess,os
W=sys.argv[1]; fail=len(sys.argv)>2; os.makedirs(W+'/m',exist_ok=True)
r=subprocess.run(['mcopy','-s','-Q','-n','-m','-i',W+'/d.img@@1M','::TOOR7',W+'/m/'],capture_output=True,text=True)
if r.stderr.strip() and not fail: print('mtools:',r.stderr[:200])
now=open(W+'/now.txt',encoding='utf-8').read().strip(); T=W+'/m/TOOR7/'
have={}
for d,_,fs in os.walk(T):
    r=os.path.relpath(d,T)
    if r!='.': have[r.lower()]=None
    for x in fs: have[os.path.normpath(os.path.join(r,x)).lower()]=open(os.path.join(d,x),'rb').read()
def h(b):
    s=7
    for c in b: s=(s*31+c)&0xffffffff
    return s
import array
bad=[]; n=0; M={}
for l in open(W+'/model0.txt',encoding='utf-8'):
    ds,sz,s,p=l.rstrip('\n').split(' ',3); M[p.lower()]=(int(ds),int(sz),int(s)); 
names=[x.strip().lower() for x in now.split(' ',1)[1].split(' -> ')] if now else []
def touched(p): return any(p==x or p.startswith(x+'/') for x in names)
for p,(ds,sz,s) in M.items():
    if touched(p): continue
    n+=1
    if names and len(names)==2 and p not in have and any(p==x or x.startswith(p) for x in names): continue
    if p not in have: bad.append('missing '+p); continue
    b=have[p]
    if ds: 
        if b is not None: bad.append('not a folder '+p)
    elif b is None or len(b)!=sz or (sz<300000 and h(b)!=s): bad.append('content '+p)
extra=[p for p in have if p not in M and p!='pixipogo' and not touched(p) and not (names and '~' in p)]
if extra: bad.append('extra %r'%extra[:3])
if fail and now.startswith('rename') and len(names)==2 and names[0] in M and names[0]!=names[1]:
    a,b=names; old=M[a]; sub=[p for p in M if p.startswith(a+'/')]
    okA = a in have and (old[0] or (len(have[a] or b'')==old[1] and h(have[a] or b'')==old[2])) and all(p in have for p in sub)
    okB = b in have and (old[0] or (len(have[b] or b'')==old[1] and h(have[b] or b'')==old[2])) and all(b+p[len(a):] in have for p in sub)
    if not(okA or okB): bad.append('RENAME LOST '+now)
if fail and now.startswith('append') and names[0] in M:
    a=names[0]; old=M[a]
    if a not in have or len(have[a])<old[1] or h(have[a][:old[1]])!=old[2]: bad.append('APPEND LOST '+now)
print('mtools: %d the same, %s'%(n,'fine' if not bad else 'BAD '+'; '.join(bad[:4])), '| broke off at: '+now if now else '')
