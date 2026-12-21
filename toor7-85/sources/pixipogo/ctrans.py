# ctrans.py MOD maps/MOD.py : the comments of MOD.Mod in English (H = the first comment, C = {Romanian text: English}),
#   strings too (S = {old string: new string}). Prints the comments that have no translation yet.
import re,sys
mod=sys.argv[1]; ns={}; exec(open(sys.argv[2]).read(),ns); C=ns.get('C',{}); H=ns.get('H'); S=ns.get('S',{})
s=open(mod+'.Mod').read(); out=''; pos=0; first=True; miss=[]
while pos<len(s):
    if s.startswith('(*',pos):
        d=0;j=pos
        while j<len(s):
            if s.startswith('(*',j): d+=1; j+=2
            elif s.startswith('*)',j): d-=1; j+=2
            else: j+=1
            if d==0: break
        c=s[pos+2:j-2]; k=' '.join(c.split())
        if first and H is not None: out+='(* '+H+' *)'
        elif k in C: out+='(* '+C[k]+' *)'
        else: out+=s[pos:j]; miss.append(k)
        first=False; pos=j; continue
    if s[pos]=='"':
        j=s.index('"',pos+1); t=s[pos+1:j]; out+='"'+S.get(t,t)+'"'; pos=j+1; continue
    out+=s[pos]; pos+=1
open(mod+'.Mod','w').write(out)
if miss: print('UNTRANSLATED',mod,len(miss)); [print('  |'+m) for m in miss[:300]]
