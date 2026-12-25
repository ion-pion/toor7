# the update of the Toor7 on the internal disk
from u101 import *
os.environ['MTOOLS_SKIP_CHECK']='1'; os.environ['LC_ALL']='C.UTF-8'
h,o,f=pxp.read('/home/claude/rel101/Toor7-101.pxp'); f['SCREEN.TXT']=(GEO+'\n').encode(); f['PIXIPOGO/update.cfg']=b'http://10.0.2.2:7100/up/UPDATE.TXT\n'; mkimg('u5.img',f,mb=300)
subprocess.run([sys.executable,'/home/claude/ft/mkdisk.py','hdu5.img','600'],check=True)
subprocess.run("rm -rf hdfu5; mkdir -p hdfu5/EFI/fedora hdfu5/EFI/BOOT; head -c 900000 /dev/urandom > hdfu5/EFI/fedora/shimx64.efi; head -c 400000 /dev/urandom > hdfu5/EFI/fedora/grubx64.efi; cp hdfu5/EFI/fedora/shimx64.efi hdfu5/EFI/BOOT/BOOTX64.EFI; mcopy -s -i hdu5.img@@1M hdfu5/EFI ::",shell=True,check=True)
f['limine.conf']=f['limine.conf'].replace(b'timeout: 5',b'timeout: 30'); mkimg('u5.img',f,mb=300)
v=VM('u5.img','u5',port=8418,mem=2048,disk='hdu5.img'); time.sleep(12); v.hmp('sendkey i'); time.sleep(4); v.hmp('sendkey y'); time.sleep(60); v.shot('u5_i.png'); v.quit(); time.sleep(1)
n=N.__new__(N); n.v=VM('u5.img','u5',8418,mem=2048,disk='hdu5.img',stick=False,keep=True); n.W,n.H=1360,768
for i in range(60):
    time.sleep(.5)
    if 'Toor7 Gate' in n.v.serial(): break
time.sleep(1.5); n.v.shot('u5_g.png'); n.v.hmp('sendkey 1'); n.v.wait('started PIXIPOGO',90); print(re.findall(r'Files2:[^\r\n]*',n.v.serial())); time.sleep(14); n.m=Mouse(n.v); n.m.home(); T='u5'; F=['u5_i.png','u5_g.png']
def s(): F.append(n.shot(str(len(F)+1)))
import n101; n101.T='u5'
n.tap(*D(n,12),2); n.tap(300,130+426+25,5); s(); n.key('ret'); time.sleep(75); s(); n.key('ret'); time.sleep(3)
for i in range(60):
    time.sleep(.5)
    if n.v.serial().count('Toor7 Gate')>1 : break
time.sleep(1.5); n.m.close(); n.v.shot('u5_h.png'); F.append('u5_h.png'); time.sleep(40); n.v.shot('u5_z.png'); F.append('u5_z.png'); print(re.findall(r'Toor7-\d+ kernel',n.v.serial())); n.v.quit(); sheet(F,'u5.png',900)
print(subprocess.run('mdir -b -i hdu5.img@@1M ::; mdir -b -i hdu5.img@@1M ::TOOR7 | tail -5; mtype -i hdu5.img@@1M ::TOOR7/limine.conf | grep "^/"; dd if=hdu5.img of=/tmp/h5.p bs=1M skip=1 status=none count=598; fsck.vfat -n /tmp/h5.p | tail -3',shell=True,capture_output=True,text=True).stdout)
