import re,sys
from wordfreq import zipf_frequency as z
def ro(p):
    p=p.lower(); return len(p)>=3 and z(p,'ro')>2.0 and z(p,'ro')>z(p,'en')+0.5
for m in sys.argv[1:]:
    s=open(m+'.Mod').read()
    code=re.sub(r'"[^"\n]*"','',re.sub(r'\(\*.*?\*\)','',s,flags=re.S))
    ids=sorted(set(re.findall(r'(?<![.\w])[A-Za-z][A-Za-z0-9]*\b',code)))
    print(m+':',' '.join(w for w in ids if any(ro(p) for p in re.findall(r'[A-Z]?[a-z]+|[A-Z]+(?![a-z])',w)) and w not in ('MOD',)))
