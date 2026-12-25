# build_native.py: PIXIPOGO.ELF from this folder, without Java: python3 build_native.py [OUT.ELF]
# ../native/OLLX.ELF (OLLX 13) makes the .ll, clang the objects, ld.lld links with rtu1.s and mesh8.s
import subprocess,sys,os,shutil
here=os.path.dirname(os.path.abspath(__file__)); OUT=os.path.abspath(sys.argv[1] if len(sys.argv)>1 else 'PIXIPOGO.ELF'); os.chdir(here)
L=open('link.txt').read().split(); shutil.copy('../native/OLLX.ELF','ollx'); os.chmod('ollx',0o755)
r=subprocess.run(['./ollx']+[m+'.Mod' for m in L],capture_output=True,text=True,errors='replace')
if r.returncode: print(r.stdout[-2000:],r.stderr); sys.exit(1)
F=['--target=x86_64-unknown-none']; O=[]
for m in L:
    if m!='Mesh8': subprocess.run(['clang']+F+['-ffreestanding','-fno-pic','-mcmodel=large','-mno-red-zone','-O2','-Wno-override-module','-c',m+'.ll','-o',m+'.o'],check=True); O.append(m+'.o')
for s in ('mesh8','rtu1'): subprocess.run(['clang']+F+['-c',s+'.s','-o',s+'.o'],check=True)
subprocess.run(['ld.lld','-T','user22.ld','rtu1.o','mesh8.o']+O+['-o',OUT],check=True); print(OUT,os.path.getsize(OUT))
