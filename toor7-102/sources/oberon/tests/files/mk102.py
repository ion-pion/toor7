# a pretended Toor7-102 for the test of the update: up/Toor7-102.pxp, up/UPDATE.TXT
import sys,os,hashlib,subprocess,re; sys.path.insert(0,'/home/claude/w'); import pxp
h,o,f=pxp.read('/home/claude/rel101/Toor7-101.pxp')
if not os.path.exists('/tmp/P102.ELF') or '-b' in sys.argv:
    subprocess.run('rm -rf /tmp/t102; cp -r /tmp/t101 /tmp/t102; cd /tmp/t102/pixipogo; sed -i "s/VER\\* = 101/VER* = 102/" Renew1.Mod; python3 build_native.py /tmp/P102.ELF',shell=True,check=True)
f['Toor7-102.elf']=f['Toor7-101.elf'].replace(b'Toor7-101 kernel',b'Toor7-102 kernel'); o.insert(o.index('Toor7-101.elf')+1,'Toor7-102.elf')
f['PIXIPOGO/PIXIOLD.ELF']=f['PIXIPOGO/PIXIPOGO.ELF']; f['PIXIPOGO/PIXIPOGO.ELF']=open('/tmp/P102.ELF','rb').read()
c=f['limine.conf'].decode().replace('Toor7-100 ','@@').replace('Toor7-100.elf','@@.elf').replace('Toor7-101','Toor7-102').replace('oor7-101','oor7-102').replace('OOR7-101','OOR7-102').replace('@@.elf','Toor7-101.elf').replace('@@','Toor7-101 '); f['limine.conf']=c.encode()
f['VERSIONS102.txt']=b'a test\n'; o.insert(o.index('VERSIONS101.txt')+1 if 'VERSIONS101.txt' in o else len(o),'VERSIONS102.txt'); f['PIXIPOGO/System.Tool']+=b'\nnew line\n'; f['NEWDIR/SUB/a.txt']=b'deep'; o.append('NEWDIR/SUB/a.txt')
os.makedirs('up',exist_ok=True); P='up/Toor7-102.pxp'; pxp.write(P,h.replace(b'Toor7-101',b'Toor7-102'),o,f); b=open(P,'rb').read()
open('up/UPDATE.TXT','w').write('TOOR7 UPDATE\nVERSION 102\nFILE Toor7-102.pxp\nSIZE %d\nSHA256 %s\nDATE 3 January 2027\nNEW A test of the update: this is not a real version\nNEW The second line of what is new\n'%(len(b),hashlib.sha256(b).hexdigest())); print(open('up/UPDATE.TXT').read())
