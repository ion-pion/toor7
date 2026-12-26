# one.sh SEED OPS ESP_MB SPC [FAILAT]
W=/tmp/ftb$1; rm -rf $W; mkdir $W; python3 mkdisk.py $W/d.img ${3:-64} $4 >/dev/null 2>&1; I=$W/d.img@@1M; export LC_ALL=C.UTF-8 MTOOLS_SKIP_CHECK=1
mkdir -p $W/efi/EFI/fedora; for x in shimx64.efi grubx64.efi; do head -c $((RANDOM*20+5000)) /dev/urandom > $W/efi/EFI/fedora/$x; done
mcopy -s -i $I $W/efi/EFI ::; mmd -i $I ::TOOR7 ::TOOR7/PIXIPOGO
A=$(python3 outside.py $W/d.img); cp ftb $W/; (cd $W && ./ftb d.img $1 $2 $5 | grep -v "^Fat9: could not write") | tee $W/out.txt; R=$(grep -o "room [0-9]*" $W/out.txt | cut -d" " -f2); [ -n "$5" ] || python3 free.py $W/d.img $R
B=$(python3 outside.py $W/d.img); [ "$A" = "$B" ] || echo "OUTSIDE CHANGED seed $1"
dd if=$W/d.img of=$W/p.img bs=1M skip=1 count=${3:-64} status=none; fsck.vfat -n $W/p.img > $W/fsck.txt 2>&1 || echo "fsck seed $1: $(grep -v '^fsck\|^There are\|^  \|Not auto\|^1)\|^2)\|Leaving\|files,\|^ ' $W/fsck.txt | sort | uniq -c | sort -rn | head -8 | tr '\n' ';')"
mkdir $W/back; mcopy -s -n -i $I ::EFI $W/back/ ; diff -r $W/efi/EFI $W/back/EFI >/dev/null || echo "EFI CHANGED seed $1"
python3 cmp.py $W $5
[ -n "$KEEP" ] || rm -rf $W
