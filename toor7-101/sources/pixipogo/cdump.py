import re,sys
s=open(sys.argv[1]+'.Mod').read(); seen=[]
for c in re.findall(r'\(\*(.*?)\*\)',s,re.S)[1:]:
    k=' '.join(c.split())
    if k not in seen: seen.append(k)
for k in seen: print(repr(k)+':"",')
