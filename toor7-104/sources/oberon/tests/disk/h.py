import sys,os,subprocess,time; sys.path.insert(0,'/home/claude/w'); sys.path.insert(0,'/home/claude/rel101')
os.environ['MTOOLS_SKIP_CHECK']='1'; os.environ['LC_ALL']='C.UTF-8'
HD=os.getcwd()
import vm
import n101; from n101 import *; import pxp
KE=os.environ.get('KE','/tmp/K102.elf'); PE=os.environ.get('PE','/tmp/P102.ELF'); GE=os.environ.get('GATE','/tmp/gb/GATE1i.EFI')
os.chdir(HD); vm.HERE=HD; import v101; v101.HERE=HD
X=lambda n,k:(n.W//2-15*27+k*54+27, n.H-58)
D=lambda n,k:(n.W//2-(n.W-64)//14*7+k*((n.W-64)//14)+46, n.H-128)
def files(extra={},timeout=5):
    P=os.environ.get('PXP')
    h,o,f=pxp.read(P or '/home/claude/out/Toor7-101.pxp'); f['SCREEN.TXT']=(GEO+'\n').encode()
    if not P:
        f['EFI/BOOT/BOOTX64.EFI']=open(GE,'rb').read(); f['Toor7-102.elf']=open(KE,'rb').read(); f['PIXIPOGO/PIXIPOGO.ELF']=open(PE,'rb').read(); f['limine.conf']=f['limine.conf'].replace(b'oor7-101',b'oor7-102')
    f['limine.conf']=f['limine.conf'].replace(b'timeout: 5',b'timeout: %d'%timeout); f.update(extra); return f
def fedora(img,gb=20):
    if os.path.exists(img): os.remove(img)
    subprocess.run([sys.executable,'mkdisk2.py',img,'600','8'],check=True,env=dict(os.environ,GB=str(gb)),stderr=subprocess.DEVNULL); d=img+'.d'
    subprocess.run("rm -rf %s; mkdir -p %s/EFI/fedora %s/EFI/BOOT; head -c 900000 /dev/urandom > %s/EFI/fedora/shimx64.efi; cp %s/EFI/fedora/shimx64.efi %s/EFI/BOOT/BOOTX64.EFI; mcopy -s -i %s@@1M %s/EFI ::; rm -rf %s"%(d,d,d,d,d,d,img,d,d),shell=True,check=True)
def up(name,port,img=None,disk=None,stick=True,keep=False,mb=300,row='1',extra={},ready=14,**kw):
    n101.T=name; img=img or name+'.img'
    if not keep and stick: mkimg(img,files(extra),mb=mb)
    n=N.__new__(N); n.v=VM(img,name,port,mem=2048,disk=disk,stick=stick,keep=keep,**kw); n.W,n.H=map(int,GEO.split('x')); n.v.wait('Toor7 Gate',60); time.sleep(2.5); n.v.hmp('sendkey '+row); n.v.wait('started PIXIPOGO',90); time.sleep(ready); n.m=Mouse(n.v); n.m.home(); return n
def ended(n,t=40):
    e=time.time()+t
    while time.time()<e:
        if n.v.p.poll() is not None: return True
        time.sleep(.3)
    return False
