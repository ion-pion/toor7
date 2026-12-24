# build_native.py OUT: INIT.ELF, the first program of Toor7: Maths1, Font1, Init3 (Oberon) + rtu1.s; OLLX.ELF compiles, clang and ld.lld assemble and link
import subprocess,os,shutil,sys
OUT=os.path.abspath(sys.argv[1] if len(sys.argv)>1 else 'INIT.ELF'); here=os.path.dirname(os.path.abspath(__file__)); os.chdir(here); L=['Maths1','Font1','Init3']
for a in ('pixipogo/Maths1.Mod','Font1.Mod','pixipogo/rtu1.s','pixipogo/user22.ld'): shutil.copy('../'+a,'.')
shutil.copy('../native/OLLX.ELF','ollx'); os.chmod('ollx',0o755)
r=subprocess.run(['./ollx']+[m+'.Mod' for m in L],capture_output=True,text=True,errors='replace')
if r.returncode: print(r.stdout,r.stderr); sys.exit(1)
F=['clang','--target=x86_64-unknown-none']
for m in L: subprocess.run(F+['-ffreestanding','-fno-pic','-mcmodel=large','-mno-red-zone','-O2','-Wno-override-module','-c',m+'.ll','-o',m+'.o'],check=True)
subprocess.run(F+['-c','rtu1.s','-o','rtu1.o'],check=True); subprocess.run(['ld.lld','-T','user22.ld','rtu1.o']+[m+'.o' for m in L]+['-o',OUT],check=True); print(OUT,os.path.getsize(OUT))
for f in os.listdir('.'):
    if f.endswith(('.ll','.o','.smb')) or f in ('ollx','rtu1.s','user22.ld','Maths1.Mod','Font1.Mod'): os.remove(f)
