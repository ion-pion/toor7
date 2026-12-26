# the installer in many situations; only the Gate (no kernel): i.py CASE PORT
import sys,hashlib; from h import *
C,PORT=sys.argv[1],int(sys.argv[2])
def sp(x): return subprocess.run(x,shell=True,capture_output=True,text=True).stdout
class G:
    def __init__(s,name,port,args=[],img=None,disk=None,fresh=True,stick=True,keep=False,extra={}):
        img=img or name+'.img'
        if fresh: mkimg(img,files(extra,60),mb=300)
        P=subprocess.Popen
        def pop(a,**k): return P(a+args,**k)
        vm.subprocess.Popen=pop; s.v=VM(img,name,port,mem=1024,disk=disk,stick=stick,keep=keep); vm.subprocess.Popen=P; s.F=[]; s.n=name; s.v.wait('Starting on my own|Up/Down',90); time.sleep(2)
    def shot(s): time.sleep(.6); f='%s_%d.png'%(s.n,len(s.F)); s.v.shot(f); s.F.append(f)
    def k(s,t): s.v.keys(t)
    def mark(s): s.at=len(s.v.serial())
    def wait(s,pat,t=60):
        e=time.time()+t
        while time.time()<e:
            x=s.v.serial()[s.at:]
            if re.search(pat,x): return x
            time.sleep(.2)
        s.v.p.kill(); raise Exception('timeout '+pat+'\n'+s.v.serial()[s.at:][-1500:])
    def end(s): sheet(s.F,s.n+'.png',900); s.v.quit(); time.sleep(.6)
    def whole(s,digit,word='erase',pat='press a key',t=400):
        s.mark(); s.k('i'); s.wait('A digit chooses'); s.shot(); s.mark(); s.k(digit); s.wait('ERASE  and press|any other key = no|press a key'); s.shot()
        if word: s.mark(); s.k(word); s.v.hmp('sendkey ret'); a=time.time(); x=s.wait(pat,t); print('   took',round(time.time()-a,1),'s'); s.shot(); return x
def check(hd):
    print(sp('sgdisk -v %s | tail -4 | head -3; sgdisk -p %s | tail -2; mdir -b -i %s@@1M ::; mdir -b -i %s@@1M ::EFI/TOOR7; du -h %s'%((hd,)*5)))
def fsck(hd,mb): print(sp('dd if=%s of=/tmp/f.p bs=1M skip=1 count=%d conv=sparse status=none; fsck.vfat -n /tmp/f.p | tail -3; rm /tmp/f.p'%(hd,mb)))
def same(hd,img):   # the files on the disk against the stick
    sp('rm -rf /tmp/sa /tmp/sb; mkdir /tmp/sa /tmp/sb; mcopy -s -n -i %s@@1M ::TOOR7/* /tmp/sa/; mcopy -s -n -i %s@@1M ::* /tmp/sb/'%(hd,img)); print(sp('diff -rq /tmp/sa /tmp/sb; find /tmp/sa -type f | wc -l; rm -rf /tmp/sa /tmp/sb'))
big={'FILMS/A long film.mp4':os.urandom(1<<20)*37+b'xyz','MUSIC/Mine é ș.mp3':os.urandom(300001),'SHARED/empty.txt':b''}
hd=C+'.hd'
if C=='a': sp('rm -f a.hd; truncate -s 40G a.hd'); g=G('a',PORT,disk=hd,extra=big); g.whole('1'); g.end(); check(hd); fsck(hd,40958); same(hd,'a.img')
if C=='b': fedora(hd,500); g=G('b',PORT,disk=hd,extra=big); g.whole('2'); g.end(); check(hd); same(hd,'b.img')
if C=='c': fedora(hd,20); sp('truncate -s 3T c.hd'); g=G('c',PORT,disk=hd); g.whole('2'); g.end(); check(hd)
if C=='f':
    fedora(hd,3); m=sp('md5sum f.hd'); g=G('f',PORT,disk=hd)
    print('nothing was changed' in g.whole('2','eraze','nothing was changed')); g.whole('2',''); g.v.hmp('sendkey esc'); time.sleep(1); g.shot(); g.whole('2',''); g.v.hmp('sendkey ret'); time.sleep(1); g.shot(); g.end(); print('the disk as before',m==sp('md5sum f.hd'))
if C=='d':   # two disks inside, one on USB
    fedora(hd,5); sp('rm -f d2.hd d3.hd; truncate -s 10G d2.hd; truncate -s 8G d3.hd'); m=sp('md5sum d.hd')
    g=G('d',PORT,['-drive','if=none,id=h2,format=raw,file=d2.hd','-device','ide-hd,drive=h2,bus=ide.1','-drive','if=none,id=h3,format=raw,file=d3.hd','-device','usb-storage,drive=h3,removable=off'],disk=hd)
    g.mark(); g.k('i'); g.wait('A digit chooses'); g.shot(); g.mark(); g.k('2'); x=g.wait('any other key = back'); g.shot(); print(x.replace('\r','')); d='2' if '2  10 GB' in x else '1'
    g.mark(); g.k(d); g.wait('ERASE  and press'); g.shot(); g.mark(); g.k('erase'); g.v.hmp('sendkey ret'); g.wait('press a key'); g.shot(); g.end(); check('d2.hd'); print('the first disk as before',m==sp('md5sum d.hd'),'the USB one empty',sp('du -k d3.hd'))
if C=='n':   # NVMe
    sp('rm -f n.hd; truncate -s 10G n.hd'); g=G('n',PORT,['-drive','if=none,id=h2,format=raw,file=n.hd','-device','nvme,drive=h2,serial=77']); g.whole('1',''); g.end(); print(sp('du -k n.hd'))
if C=='g':   # the power goes at different moments, then once more
    for i,w in enumerate((.35,.8,1.6,3)):
        fedora(hd,20); g=G('g',PORT+i,disk=hd,extra=big); g.whole('2',''); g.k('erase'); g.v.hmp('sendkey ret'); time.sleep(w); g.v.p.kill(); time.sleep(.5); print('cut after',w,sp('sgdisk -p g.hd 2>&1 | tail -1').strip()[:90])
        g=G('g',PORT+10+i,disk=hd,fresh=False,keep=True); g.shot(); g.mark(); g.k('i'); x=g.wait('A digit chooses'); d=re.search(r'(\d)  Toor7 alone',x).group(1); g.shot(); g.mark(); g.k(d); x=g.wait('ERASE  and press|any other key = no'); g.shot(); a='already' in x
        g.mark(); 
        if a: g.k('y')
        else: g.k('erase'); g.v.hmp('sendkey ret')
        x=g.wait('press a key'); print('  made empty already:',a,'| done:','Done.' in x); g.shot(); g.end(); fsck(hd,20478)
if C in 'hj':   # h: the first copying fails (a Gate that lies); j: the firmware does not look again
    fedora(hd,200); g=G(C,PORT,disk=hd,extra=big); x=g.whole('2'); print(x.replace('\r','')[-900:])
    if C=='j':
        g.end(); g=G(C,PORT+1,disk=hd,fresh=False,keep=True); g.mark(); g.k('i'); x=g.wait('A digit chooses'); d=re.search(r'(\d)  Toor7 alone',x).group(1); g.k(d); g.wait('any other key = no'); g.shot(); g.mark(); g.k('y'); print('Done.' in g.wait('press a key')); g.shot()
    g.end(); check(hd)
