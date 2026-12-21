# grename.py DICT.py : renames identifiers in the code (not in strings or comments) of every module in link.txt (and the
#   asm files' quoted "Module.Name" symbols). D = {old: new} for every identifier, module names included; B = the built-ins.
#   Checks first that no new name already exists in a module that uses the old one.
import re,sys,os
ns={}; exec(open(sys.argv[1]).read(),ns); D=ns.get('D',{}); MOD=ns.get('MOD',{})
D=dict(D); D.update(MOD); EXC=ns.get('EXC',{})
B={('Fisier','Citeste'):'Read',('Fisier','Scrie'):'Write',('Fisier','Deschide'):'Open',('Fisier','Gata'):'Close',('Fisier','Creeaza'):'Create',
   ('Fisier','Sterge'):'Delete',('Fisier','Nou'):'New',('Fisier','Octet'):'Byte',('Fisier','Inchide'):'Finish',('Fisier','Intrare'):'Input',
   ('Ecran','Deschide'):'Open',('Ecran','Latime'):'Width',('Ecran','Inaltime'):'Height',('Ecran','Citeste'):'Read',('Ecran','Deschis'):'IsOpen',
   ('Ecran','Pune'):'Put',('Ecran','Umple'):'Fill',('Ecran','Arata'):'Show',('Ecran','Nota'):'Note',('Ceas','Asteapta'):'Wait',('Ceas','Ms'):'Ms',
   ('Retea','Asculta'):'Listen',('Retea','Accepta'):'Accept',('Retea','Citeste'):'Read',('Retea','Scrie'):'Write',('Retea','Trimite'):'Send',('Retea','Inchide'):'Close'}
BM={'Fisier':'File','Ecran':'Screen','Ceas':'Clock','Retea':'Net'}
mods=open('link.txt').read().split()
pat=re.compile(r'\(\*.*?\*\)|"[^"\n]*"',re.S)
def ids_of(s):
    code=pat.sub(' ',s); return set(re.findall(r'(?<![.\w])[A-Za-z][A-Za-z0-9]*\b',code))
bad=False
for m in mods:
    s=open(m+'.Mod').read(); I=ids_of(s); Dm=dict(D); Dm.update(EXC.get(m,{}))
    for o,n in Dm.items():
        if o in I and n in I and n not in Dm: print('COLLISION in',m,':',o,'->',n); bad=True
if bad and '-f' not in sys.argv: sys.exit(1)
def sub_code(t,D=D):
    t=re.sub(r'\b(Fisier|Ecran|Ceas|Retea)\s*\.\s*([A-Za-z][A-Za-z0-9]*)',lambda x: BM[x.group(1)]+'.'+B.get((x.group(1),x.group(2)),x.group(2)),t)
    t=re.sub(r'\b(Fisier|Ecran|Ceas|Retea)\b',lambda x: BM[x.group(1)],t)   # in IMPORT lists
    return re.sub(r'\b[A-Za-z][A-Za-z0-9]*\b',lambda x: D.get(x.group(0),x.group(0)),t)
new=[]
for m in mods:
    s=open(m+'.Mod').read(); out=''; p=0; Dm=dict(D); Dm.update(EXC.get(m,{}))
    for x in pat.finditer(s): out+=sub_code(s[p:x.start()],Dm)+x.group(0); p=x.end()
    out+=sub_code(s[p:],Dm)
    nm=MOD.get(m,m)
    open(nm+'.Mod','w').write(out)
    if nm!=m: os.remove(m+'.Mod')
    new.append(nm)
open('link.txt','w').write(' '.join(new))
for f in [x for x in os.listdir('.') if x.endswith('.s')]:
    s=open(f).read()
    s2=re.sub(r'"([A-Za-z][A-Za-z0-9]*)\.([A-Za-z][A-Za-z0-9]*)"',lambda x:'"%s.%s"'%(D.get(x.group(1),x.group(1)),D.get(x.group(2),x.group(2)) if x.group(1) in D or x.group(1) in MOD.values() else x.group(2)),s)
    if s2!=s: open(f,'w').write(s2); print('asm',f)
print('ok',len(D))
