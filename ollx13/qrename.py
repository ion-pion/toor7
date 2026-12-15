# qrename.py MOD maps/X.py : I = {old: new} - the identifiers of module MOD, renamed inside MOD (unqualified) and as MOD.old elsewhere.
#   Then the comments (C, H) and strings (S) of MOD, through ctrans.py.
import re,sys,subprocess
mod=sys.argv[1]; ns={}; exec(open(sys.argv[2]).read(),ns); I=ns.get('I',{})
mods=open('link.txt').read().split()
pat=re.compile(r'\(\*.*?\*\)|"[^"\n]*"',re.S)
def apply(s,f):
    out=''; p=0
    for x in pat.finditer(s): out+=f(s[p:x.start()])+x.group(0); p=x.end()
    return out+f(s[p:])
s=open(mod+'.Mod').read()
code=pat.sub(' ',s); un=set(re.findall(r'(?<![.\w])[A-Za-z][A-Za-z0-9]*\b',code))
bad=[(o,n) for o,n in I.items() if o in un and n in un and n not in I]
if bad: print('COLLISION',bad); sys.exit(1)
def inner(t):   # unqualified only (a name after "X." belongs to module X)
    return re.sub(r'(?<![.\w])[A-Za-z][A-Za-z0-9]*\b',lambda x: I.get(x.group(0),x.group(0)),t)
open(mod+'.Mod','w').write(apply(s,inner))
for m in mods:
    if m==mod: continue
    t=open(m+'.Mod').read()
    t2=apply(t,lambda c: re.sub(r'\b'+mod+r'\.([A-Za-z][A-Za-z0-9]*)',lambda x: mod+'.'+I.get(x.group(1),x.group(1)),c))
    if t2!=t: open(m+'.Mod','w').write(t2); print('uses',m)
if ns.get('C') or ns.get('H') or ns.get('S'): subprocess.run(['python3','ctrans.py',mod,sys.argv[2]])
