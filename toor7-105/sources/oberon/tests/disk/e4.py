# alone on the disk: 102 brings 103, and the Gate too
from h import *; sh=lambda x: subprocess.run(x,shell=True,capture_output=True,text=True).stdout
def g(): return sh('for x in TOOR7/GATE.EFI BOOT/BOOTX64.EFI; do mtype -i e4.hd@@1M ::EFI/$x | strings | grep -a "Toor7 Gate"; done; mdir -b -i e4.hd@@1M ::TOOR7/GATE.NEW 2>&1 | tail -1').split('\n')
print(g()); n=up('e4',8581,disk='e4.hd',stick=False,keep=True); v=n.v; F=[]; n.tap(*D(n,12),2); n.tap(300,130+426+25,6); F.append(n.shot('a')); n.key('ret'); time.sleep(100); F.append(n.shot('b')); print(g())
k=len(v.serial()); n.key('ret')
e=time.time()+90
while time.time()<e and 'Gate 1i, from the disk' not in v.serial()[k:]: time.sleep(.3)
time.sleep(3); n.m.close(); v.shot('e4_c.png'); F.append('e4_c.png'); print(g()); v.wait('Toor7-103 kernel',60); time.sleep(20); n.m.again(); n.m.home(); n.m.to(1320,40); n.m.click(); time.sleep(1.5); n.key('down','ret'); k=len(v.serial())
e=time.time()+90
while time.time()<e and 'Gate 1j, from the disk' not in v.serial()[k:]: time.sleep(.3)
time.sleep(3); n.m.close(); v.shot('e4_d.png'); F.append('e4_d.png'); v.hmp('sendkey o'); print('off from the Gate:',ended(n,30)); sheet(F,'e4.png',800); print(sh('dd if=e4.hd of=/tmp/f.p bs=1M skip=1 count=61438 conv=sparse status=none; fsck.vfat -n /tmp/f.p | tail -3; rm /tmp/f.p'))
