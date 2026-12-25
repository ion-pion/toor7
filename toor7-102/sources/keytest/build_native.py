# build_native.py: KEYTEST.ELF without Java: python3 build_native.py  (OLLX.ELF makes the .ll; clang and ld.lld as for Pixipogo)
import subprocess,os,shutil
here=os.path.dirname(os.path.abspath(__file__)); os.chdir(here); P='../pixipogo/'; L='Maths1 Mesh8 Letters1 Graphics1 Text1 Keys1 KeyTest'.split()
for f in [m+'.Mod' for m in L[:-1]]+['rtu1.s','user22.ld']: shutil.copy(P+f,'.')
open('mesh8.s','w').write(open(P+'mesh8.s').read().replace('	.set	fb_rows, 20','	.set	fb_rows, 0'))   # no sound under its picture
shutil.copy('../native/OLLX.ELF','ollx'); os.chmod('ollx',0o755)
r=subprocess.run(['./ollx']+[m+'.Mod' for m in L],capture_output=True,text=True,errors='replace'); print(r.stdout if r.returncode else '',r.stderr)
F=['--target=x86_64-unknown-none']
L.remove('Mesh8')
for m in L: subprocess.run(['clang']+F+['-ffreestanding','-fno-pic','-mcmodel=large','-mno-red-zone','-O2','-Wno-override-module','-c',m+'.ll','-o',m+'.o'],check=True)
[subprocess.run(['clang']+F+['-c',x+'.s','-o',x+'.o'],check=True) for x in ('rtu1','mesh8')]
subprocess.run(['ld.lld','-T','user22.ld','rtu1.o','mesh8.o']+[m+'.o' for m in L]+['-o','KEYTEST.ELF'],check=True); print('KEYTEST.ELF',os.path.getsize('KEYTEST.ELF'))
for m in ['Mesh8']+L[:-1]: os.remove(m+'.Mod')
for f in os.listdir('.'):
    if f.endswith(('.ll','.o','.smb')) or f in('ollx','rtu1.s','mesh8.s','user22.ld'): os.remove(f)
