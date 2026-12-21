# rename.py OLD NEW a=b c=d ... : module OLD -> NEW, exported identifiers renamed, in every .Mod, kernel.S and bridge1.s
import re,sys,os
os.chdir('/home/claude/en')
old,new=sys.argv[1],sys.argv[2]
ids=dict(x.split('=') for x in sys.argv[3:])
files=[f for f in os.listdir('.') if f.endswith('.Mod')]+['kernel.S','bridge1.s']
for f in files:
    s=open(f).read(); t=s
    # qualified uses: Old.Ident
    t=re.sub(r'(?<![\w.])'+old+r'\.(\w+)',lambda m:new+'.'+ids.get(m.group(1),m.group(1)),t)
    # IMPORT lists
    def imp(m):
        return re.sub(r'(?<![\w])'+old+r'(?![\w])',new,m.group(0))
    t=re.sub(r'IMPORT[^;]*;',imp,t,count=1)
    if t!=s: open(f,'w').write(t); print('  changed',f)
