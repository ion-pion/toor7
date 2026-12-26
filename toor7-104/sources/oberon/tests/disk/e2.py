# next to Fedora (as before), then off the disk again (D): what is outside must stay the same
import os; os.environ.setdefault('PXP','/home/claude/rel102/Toor7-102.pxp')
import sys; sys.argv=[sys.argv[0],'x','0']; from i import G; from h import *
sh=lambda x: subprocess.run(x,shell=True,capture_output=True,text=True).stdout
fedora('e2.hd',3); o=lambda: sh('python3 ../ft/outside.py e2.hd').strip(); A=o(); sh('rm -rf e2a; mkdir e2a; mcopy -s -i e2.hd@@1M ::EFI e2a/')
g=G('e2',8561,disk='e2.hd',extra={'MUSIC/x.mp3':b'q'*70000}); g.mark(); g.k('i'); g.wait('A digit chooses'); g.shot(); g.mark(); g.k('1'); g.wait('Y = yes'); g.shot(); g.mark(); g.k('y'); g.wait('Done. Take the stick',120); g.shot(); g.v.quit(); time.sleep(1)
print('outside the same',A==o()); print(sh('mdir -b -i e2.hd@@1M ::; mdir -b -i e2.hd@@1M ::EFI/TOOR7'))
n=up('e2',8562,disk='e2.hd',stick=False,keep=True); print(re.findall(r'disk: TOOR7[^\r\n]*',n.v.serial())); n.tap(*D(n,12),2); n.tap(150,640,1.5); g.F.append(n.shot('d')); n.m.close(); n.v.quit(); time.sleep(1)
g2=G('e2',8563,disk='e2.hd',fresh=False,keep=True); g2.n='e2z'; g2.shot(); g2.mark(); g2.k('d'); g2.wait('Y = yes'); g2.shot(); g2.mark(); g2.k('y'); g2.wait('off the disk|some files stayed',90); g2.shot(); g2.v.quit(); time.sleep(1)
sh('rm -rf e2b; mkdir e2b; mcopy -s -i e2.hd@@1M ::EFI e2b/'); print('EFI as before:',sh('diff -r e2a/EFI e2b/EFI')=='' ,'outside the same',A==o()); print(sh('mdir -b -i e2.hd@@1M ::; dd if=e2.hd of=/tmp/f.p bs=1M skip=1 count=600 status=none; fsck.vfat -n /tmp/f.p | tail -3; rm /tmp/f.p')); sheet(g.F+g2.F,'e2.png',800)
