set -e
cd /home/claude/v/bx; cp /tmp/t100/pixipogo/{Mesh8,Http11,Tcp3,Tls8,Cipher3,Cert4,Aes1,Gz2,Big4,Hash5,Roots2}.Mod /tmp/t100/pixipogo/Mesh8.Mod .; cp /home/claude/ob/k/100/{Reel1,Box1}.Mod .
/home/claude/k99/native/OLLX.ELF Mesh8.Mod Tcp3.Mod Gz2.Mod Cipher3.Mod Aes1.Mod Hash5.Mod Big4.Mod Roots2.Mod Cert4.Mod Tls8.Mod Http11.Mod Reel1.Mod Box1.Mod | grep -v "ll$" || true
for m in Reel1 Box1; do sed -i 's/^define i32 @main()/define internal i32 @main.'$m'()/' $m.ll; clang -O2 -Wno-override-module -mcmodel=large -c $m.ll -o $m.o; done
clang -O2 -w -mcmodel=large -no-pie ../hb.c Reel1.o Box1.o -lm -o ../hb
