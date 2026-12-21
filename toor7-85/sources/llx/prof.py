# prof.py: the time of an LLX program by function (valgrind callgrind + llx.map)
import collections, bisect, sys
m = sorted((int(l.split()[0], 16), l.split()[1]) for l in open(sys.argv[1])); addrs = [a for a, _ in m]
cnt = collections.Counter(); B = 0x108000; skip = False; tot = 0
for l in open(sys.argv[2]):
    if l.startswith('calls='): skip = True; continue
    if l.startswith('0x'):
        f = l.split()
        if skip: skip = False; continue
        a = int(f[0], 16) - B; c = int(f[2]); i = bisect.bisect_right(addrs, a) - 1
        cnt[m[i][1] if i >= 0 else 'rt'] += c; tot += c
for n, c in cnt.most_common(12): print('%5.1f%% %s' % (100 * c / tot, n))
