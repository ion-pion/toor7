set -e
K=${1:-../..}   # the folder with Fat9.ll (after build_native.py)
sed -e '/^target /d' -e 's/call i8 asm sideeffect "inb[^"]*", "[^"]*"([^)]*)/call i8 @xinb()/' -e 's/call void asm sideeffect "outb.*$//' $K/Fat9.ll > f9.ll; grep -c "xinb()" f9.ll || true; 
echo 'declare i8 @xinb()' >> f9.ll
clang -O2 -g -fno-pic -Wno-override-module -c f9.ll -o f9.o; gcc -O1 -fno-pic -no-pie -static -w ftb.c f9.o -o ftb -lm
