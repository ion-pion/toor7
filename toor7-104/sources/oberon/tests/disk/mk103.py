# a pretended 103, with another Gate ("1j"), for the updates of the disk
import sys,os,subprocess; sys.path.insert(0,'/home/claude/w'); import pxp
subprocess.run('rm -rf /tmp/t103; cp -r /home/claude/k102 /tmp/t103; cd /tmp/t103/pixipogo; sed -i "s/VER\\* = 102/VER* = 103/" Renew1.Mod; python3 build_native.py /tmp/P103.ELF; cd ../gate; sed -i "s/Gate 1i/Gate 1j/g" Gate1i.Mod; OLLX=/home/claude/k101/native/OLLX.ELF sh bg1i.sh',shell=True,check=True,stdout=subprocess.DEVNULL)
h,o,f=pxp.read('/home/claude/rel102/Toor7-102.pxp')
f['Toor7-103.elf']=f['Toor7-102.elf'].replace(b'Toor7-102 kernel',b'Toor7-103 kernel'); o.insert(o.index('Toor7-102.elf')+1,'Toor7-103.elf'); f['PIXIPOGO/PIXIOLD.ELF']=f['PIXIPOGO/PIXIPOGO.ELF']; f['PIXIPOGO/PIXIPOGO.ELF']=open('/tmp/P103.ELF','rb').read(); f['EFI/BOOT/BOOTX64.EFI']=open('/tmp/t103/gate/GATE1i.EFI','rb').read()
f['limine.conf']=f['limine.conf'].decode().replace('Toor7-101 ','@@').replace('Toor7-101.elf','@@.elf').replace('oor7-102','oor7-103').replace('OOR7-102','OOR7-103').replace('@@.elf','Toor7-102.elf').replace('@@','Toor7-102 ').encode()
pxp.write('/home/claude/w/up/Toor7-103.pxp',h.replace(b'Toor7-102',b'Toor7-103'),o,f); open('/tmp/n','w').write('A test\n')
open('/home/claude/w/up/UPDATE.TXT','w').write(subprocess.run([sys.executable,'/home/claude/gh101/mkupdate.py','/home/claude/w/up/Toor7-103.pxp','103','1 January 2027','/tmp/n'],capture_output=True,text=True).stdout); print(open('/home/claude/w/up/UPDATE.TXT').read())
