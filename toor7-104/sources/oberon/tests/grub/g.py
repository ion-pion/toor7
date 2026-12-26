# the laptop as it is: Fedora (a pretended GRUB) first in the boot list, the stick only when somebody chooses it
import sys,os; sys.path.insert(0,'/home/claude/w3'); os.environ.setdefault('GEO','1360x768')
os.chdir('/home/claude/w4')
from h import *
import vm as _v
sh=lambda x: subprocess.run(x,shell=True,capture_output=True,text=True).stdout
if not getattr(_v,'plain',0):
    P0=subprocess.Popen
    def P1(a,**k):
        if a and a[0]=='qemu-system-x86_64': a=[x.replace(',bootindex=0','').replace(',bootindex=1','') for x in a]
        return P0(a,**k)
    _v.subprocess=type('S',(),dict(subprocess.__dict__)); _v.subprocess.Popen=staticmethod(P1); _v.plain=1
def laptop(name,gb=20):
    img=name+'.hd'; fedora(img,gb); G='/home/claude/w4/GRUB.EFI'
    sh('mcopy -o -i %s@@1M %s ::EFI/fedora/shimx64.efi; mcopy -o -i %s@@1M %s ::EFI/BOOT/BOOTX64.EFI'%(img,G,img,G))
    v=VM(img,name,8400,mem=1024,disk=img,stick=False); v.wait('u = the stick, once',60); print('first:',re.findall(r'list:.*',v.serial())); v.quit(); time.sleep(.5); return img
def on(name,port,stickimg,disk,stick=True):   # power on; GRUB comes; the person chooses the stick
    n101.T=name; n=N.__new__(N); n.v=VM(stickimg,name,port,mem=2048,disk=disk,stick=stick,keep=True); n.m=None; n.W,n.H=map(int,GEO.split('x')); n.v.wait('u = the stick, once',60); time.sleep(.5); return n
def choose(n): n.v.keys('u')
def desk(n,k=1):   # Pixipogo is up for the k-th time
    e=time.time()+120
    while n.v.serial().count('started PIXIPOGO')<k:
        assert time.time()<e,n.v.serial()[-800:]; time.sleep(.3)
    time.sleep(14); n.m=Mouse(n.v); n.m.home()
def seq(n): return re.findall(r'PRETENDED GRUB|Toor7 Gate 1\w|Toor7-\d+ kernel|started PIXIPOGO|A digit chooses|next \w+',n.v.serial())
