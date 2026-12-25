# build_native.py - the Toor7 kernel from this folder, without Java: python3 build_native.py [OUT.elf]
# The same steps as build.py, with the native compiler native/OLLX.ELF (OLLX 13); needs clang (as an assembler and for
# the .ll) and ld.lld. Checked: from the sources of Toor7-85 it makes the published Toor7-85.elf, byte for byte.
import re,subprocess,sys,os,shutil
here=os.path.dirname(os.path.abspath(__file__)); os.chdir(here)
OUT=sys.argv[1] if len(sys.argv)>1 else 'Toor7-E.elf'
OLLX=os.path.join(here,'ollx'); shutil.copy('native/OLLX.ELF',OLLX); os.chmod(OLLX,0o755)
LINK=open('link.txt').read().split(); mods={}
for f in os.listdir('.'):
    if f.endswith('.Mod'):
        s=open(f).read(); n=re.match(r'\s*MODULE\s+(\w+)',s).group(1)
        im=re.search(r'IMPORT\s+([^;]*);',re.sub(r'\(\*.*?\*\)','',s,flags=re.S))
        deps=[x.strip().split(':=')[-1].strip() for x in im.group(1).split(',')] if im else []
        mods[n]=(f,[d for d in deps if d!='SYSTEM'])
done=[]
def visit(m):
    if m in done or m not in mods: return
    for d in mods[m][1]: visit(d)
    done.append(m)
for m in LINK: visit(m)
for m in done:
    a=[mods[m][0]] if m==LINK[0] else [mods[m][0],'Empty.Mod']
    r=subprocess.run([OLLX]+a,capture_output=True,text=True,errors='replace')
    err=[l for l in (r.stdout+r.stderr).split('\n') if l and not l.endswith('.ll')]
    if err or r.returncode: print(m,'\n'.join(err)); sys.exit(1)
    if m in LINK:
        r=subprocess.run(['sh','kllz.sh',m],capture_output=True,text=True)
        if r.returncode: print(m,r.stderr); sys.exit(1)
subprocess.run(['clang','--target=x86_64-unknown-none','-Oz','-c','kernel.S','-o','k.o'],check=True)
objs=['k.o']+['oz/'+m+'.o' for m in LINK]
subprocess.run(['ld.lld','-s','-T','metal0.ld']+objs+['-o','k.elf'],check=True)
subprocess.run(['ld.lld','-T','metal0.ld']+objs+['-o','ks.elf'],check=True)
b=bytearray(open('k.elf','rb').read()); i=b.index(b'CMDLINE:')+8; assert b[i]==0; b[i:i+8]=b'cubenet\x00'
open(OUT,'wb').write(b); print('kernel',OUT,len(b))
