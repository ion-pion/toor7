# build.py SRC : the modules of SRC/link.txt for this machine -> /home/claude/hs/pixi (only what changed is made again)
import sys,os,subprocess,hashlib,shutil,re
from concurrent.futures import ThreadPoolExecutor as TP
S=os.path.abspath(sys.argv[1]); C='/home/claude/hs/cache'; T='/home/claude/hs/tmp'; OLLX=os.environ.get('OLLX','/home/claude/k104/native/OLLX.ELF'); os.makedirs(C,exist_ok=True); shutil.rmtree(T,ignore_errors=True); shutil.copytree(S,T)
os.chdir(T); L=open('link.txt').read().split(); r=subprocess.run([OLLX]+[m+'.Mod' for m in L],capture_output=True,text=True,errors='replace')
if r.returncode or not all(os.path.exists(m+'.ll') for m in L if m!='Mesh8'): print('\n'.join([x for x in (r.stdout+r.stderr).split('\n') if 'Mod:' in x or 'error' in x][:25])); sys.exit(1)
F='--target=x86_64-unknown-none -ffreestanding -fno-pic -mcmodel=large -mno-red-zone -Wno-override-module'.split()
def one(m):
    b=open(m+'.ll','rb').read(); o=C+'/'+hashlib.md5(b).hexdigest()+'.o'
    if not os.path.exists(o): subprocess.run(['clang']+F+['-O2','-c',m+'.ll','-o',o+'.t%s'%m],check=True); os.rename(o+'.t%s'%m,o)
    return o
O=list(TP(2).map(one,[m for m in L if m!='Mesh8']))
for s in ('mesh8','rtu1'):
    t=re.sub(r'(?m)^(\s+)syscall\b',r'\1call tsys',open(s+'.s').read()); open(s+'h.s','w').write(t); subprocess.run(['clang','--target=x86_64-unknown-none','-c',s+'h.s','-o',s+'.o'],check=True)
subprocess.run(['clang']+F+['-O2','-w','-mno-sse','-fno-builtin','-c','/home/claude/hs/host.c','-o','host.o'],check=True)
subprocess.run(['ld.lld','-T','/home/claude/hs/h.ld','-e','hstart','rtu1.o','mesh8.o','host.o']+O+['-o','/home/claude/hs/pixi'],check=True); print('ok',os.path.getsize('/home/claude/hs/pixi'))
