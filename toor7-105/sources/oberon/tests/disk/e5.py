# a newer stick (103) brings the disk (102, alone) up to date; the pages on a small screen (800 x 600)
import os; os.environ['PXP']='/home/claude/w/up/Toor7-103.pxp'
import sys; sys.argv=[sys.argv[0],'x','0']; from i import G; from h import *
sh=lambda x: subprocess.run(x,shell=True,capture_output=True,text=True).stdout
sh('head -c 90000 /dev/urandom > /tmp/own.mp3; mcopy -o -i e5.hd@@1M /tmp/own.mp3 ::TOOR7/MUSIC/own.mp3')
import vm as VMM; g=G('e5',8591,['-global','VGA.xres=800','-global','VGA.yres=600'],disk='e5.hd',keep=False); g.shot(); g.mark(); g.k('i'); g.wait('A digit chooses'); time.sleep(1.5); g.shot(); g.mark(); g.k('1'); g.wait('Y = yes'); g.shot(); g.mark(); g.k('y'); g.wait('Done. Take the stick',120); g.shot(); g.v.quit(); time.sleep(1)
print(sh('for x in TOOR7/GATE.EFI BOOT/BOOTX64.EFI; do mtype -i e5.hd@@1M ::EFI/$x | strings | grep -a "Toor7 Gate 1"; done; mdir -b -i e5.hd@@1M ::TOOR7/MUSIC; mtype -i e5.hd@@1M ::TOOR7/MUSIC/own.mp3 | cmp - /tmp/own.mp3 && echo own the same; mtype -i e5.hd@@1M ::TOOR7/limine.conf | grep -c 103'))
g=G('e5',8592,['-global','VGA.xres=800','-global','VGA.yres=600'],disk='e5.hd',fresh=False,keep=True); g.n='e5z'; g.mark(); g.k('i'); g.wait('A digit chooses'); time.sleep(1.5); g.mark(); g.k('2'); g.wait('ERASE  and press'); g.shot(); g.mark(); g.k('erase'); g.v.hmp('sendkey ret'); g.wait('Done. Toor7 has',100); g.shot(); g.v.quit()
f=['e5_%d.png'%i for i in range(4)]+['e5z_0.png','e5z_1.png']; sheet(f,'e5.png',800); print(Image.open('e5_0.png').size)
