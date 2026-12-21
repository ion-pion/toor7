echo "== Toor7: shell (BusyBox hush) =="
uname -sr
echo "programs on the stick: $(ls /PIXIPOGO | grep -c ELF)"
ls -l / | grep -i elf | sort -k5 -n | tail -n 2
for n in 7 49 343; do echo "$n = $(factor $n)"; done
echo "E pur si torque" > /PIXIPOGO/MOTO.TXT
cat /PIXIPOGO/MOTO.TXT | tr a-z A-Z
md5sum /PIXIPOGO/MOTO.TXT
if [ -f /PIXIPOGO/MOTO.TXT ]; then echo "MOTO.TXT is there ($(wc -c < /PIXIPOGO/MOTO.TXT) bytes)"; fi
seq 1 10 | awk '{s+=$1} END {print "1+2+...+10 =", s}'
echo done
