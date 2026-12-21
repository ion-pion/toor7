# build.py - compiles the Toor7 kernel modules in import order (OLLX 12), then links Toor7-E.elf
import re,subprocess,sys,os
os.chdir('/home/claude/en')
LINK=open('link.txt').read().split()      # modules linked into the kernel, in link order
mods={}
for f in os.listdir('.'):
    if f.endswith('.Mod'):
        s=open(f).read(); n=re.match(r'\s*MODULE\s+(\w+)',s).group(1)
        im=re.search(r'IMPORT\s+([^;]*);',re.sub(r'\(\*.*?\*\)','',s,flags=re.S))
        deps=[x.strip().split(':=')[-1].strip() for x in im.group(1).split(',')] if im else []
        mods[n]=(f,[d for d in deps if d!='SYSTEM'])
need=set()
def add(m):
    if m in need or m not in mods: return
    need.add(m); [add(d) for d in mods[m][1]]
for m in LINK: add(m)
done=[]; 
def visit(m,st=()):
    if m in done or m not in mods: return
    for d in mods[m][1]: visit(d)
    done.append(m)
for m in sorted(need): visit(m)
main=LINK[0]
CP='/home/claude/ollx12/clase:/home/claude/oberonc/bin'
for m in done:
    f=mods[m][0]
    arg=f if m==main else f+' Empty.Mod'
    r=subprocess.run(['java','-cp',CP,'Ollx'],env=dict(os.environ,OLLX_MODULE=arg),capture_output=True,text=True)
    err=[l for l in (r.stdout+r.stderr).split('\n') if l and 'Picked' not in l and not l.endswith('.ll')]
    if err: print(m,'\n'.join(err)); sys.exit(1)
    if m in LINK:
        r=subprocess.run(['sh','kllz.sh',m],capture_output=True,text=True)
        if r.returncode: print(m,r.stderr); sys.exit(1)
print('compiled',len(done))
asm=sys.argv[1] if len(sys.argv)>1 else 'kernel.S'
subprocess.run(['clang','--target=x86_64-unknown-none','-Oz','-c',asm,'-o','k.o'],check=True)
objs=['k.o']+['oz/'+m+'.o' for m in LINK]
subprocess.run(['ld.lld','-s','-T','metal0.ld']+objs+['-o','k.elf'],check=True)
subprocess.run(['ld.lld','-T','metal0.ld']+objs+['-o','ks.elf'],check=True)
b=bytearray(open('k.elf','rb').read()); i=(b.index(b'CMDLINE:') if b'CMDLINE:' in b else b.index(b'LINIE28:'))+8; assert b[i]==0; b[i:i+8]=b'cubenet\x00'
open('Toor7-E.elf','wb').write(b); print('kernel',len(b))
