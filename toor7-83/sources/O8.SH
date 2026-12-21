echo "== a Toor7 fairy (native) =="
SALUT7N.ELF
echo "exit code $?"
echo "== in a pipe =="
SALUT7N.ELF | grep -c a
SALUT7N.ELF > NATIV.TXT
wc -l NATIV.TXT
tail -n 1 NATIV.TXT
echo "== Linux (rt7) =="
SALUT7.ELF | wc -l
echo done
