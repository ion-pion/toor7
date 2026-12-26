# one.sh SEED OPS ESP_MB SPC
set -e
W=/tmp/ftw$1; rm -rf $W; mkdir $W; python3 mkdisk.py $W/d.img ${3:-600} $4; I=$W/d.img@@1M
mkdir -p $W/efi/EFI/fedora $W/efi/EFI/BOOT; for x in shimx64.efi grubx64.efi mmx64.efi; do head -c $((RANDOM*40+5000)) /dev/urandom > $W/efi/EFI/fedora/$x; done; echo "search --no-floppy" > $W/efi/EFI/fedora/grub.cfg; cp $W/efi/EFI/fedora/shimx64.efi $W/efi/EFI/BOOT/BOOTX64.EFI
mcopy -s -i $I $W/efi/EFI ::; mmd -i $I ::TOOR7 ::TOOR7/PIXIPOGO; echo x > $W/k; mcopy -i $I $W/k ::TOOR7/PIXIPOGO/KEEP.ELF
A=$(python3 outside.py $W/d.img); cp ft $W/; (cd $W && ./ft d.img $1 $2 $5) || echo "EXIT $?"
B=$(python3 outside.py $W/d.img); [ "$A" = "$B" ] || echo "OUTSIDE CHANGED"
dd if=$W/d.img of=$W/p.img bs=1M skip=1 count=${3:-600} status=none; fsck.vfat -n $W/p.img > $W/fsck.txt 2>&1 || { echo "FSCK seed $1"; head -30 $W/fsck.txt; }
mkdir $W/back; mcopy -s -i $I ::EFI $W/back/ ; diff -r $W/efi/EFI $W/back/EFI || echo "EFI CHANGED"
python3 - $W <<'P'
import sys,subprocess,os
W=sys.argv[1]; subprocess.run(['7z','x','-y','-o'+W+'/x',W+'/p.img'],stdout=subprocess.DEVNULL) if 0 else None
os.environ['LC_ALL']='C.UTF-8'; os.makedirs(W+'/m',exist_ok=True)
r=subprocess.run(['mcopy','-s','-Q','-n','-m','-i',W+'/d.img@@1M','::TOOR7',W+'/m/'],capture_output=True,text=True)
if r.stderr: print(r.stderr[:300])
n=bad=0
for l in open(W+'/model.txt',encoding='utf-8'):
    sz,s,p=l.rstrip('\n').split(' ',2); q=W+'/m/TOOR7/'+p; n+=1
    if not os.path.exists(q):
        if '😀' in p: continue
        bad+=1; print('missing for mtools:',p); continue
    d=open(q,'rb').read()
    if len(d)!=int(sz): bad+=1; print('size',p)
print('mtools sees',n-bad,'of',n)
P
rm -rf $W
