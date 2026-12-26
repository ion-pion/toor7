# makes pp/Mp31.Mod: the decoder below + the tables of minimp3.h (public domain), as strings of numbers
import re
H=open('dl/minimp3.h').read()
def tab(name,fn=None):
    i=H.index(name+'[') if fn is None else H.index(name+'[',H.index(fn))
    i=H.index('=',i); a=H.index('{',i); d=0; j=a
    while True:
        if H[j]=='{': d+=1
        if H[j]=='}': d-=1
        if d==0: break
        j+=1
    return re.sub(r'/\*.*?\*/','',H[a:j+1],flags=re.S)
def nums(t): return [x for x in re.findall(r'-?\d+\.?\d*(?:e-?\d+)?',t.replace('f',''))]
def rows(t): return [nums(r) for r in re.findall(r'\{([^{}]*)\}',t)]
I=lambda l:[int(x) for x in l]; R=lambda l:[round(float(x)*1e8) for x in l]
out=[]
def emit(proc,var,vals):
    s=''; 
    for v in vals:
        w=str(v)
        if len(s)+len(w)>96: out.append('    %s(%s, "%s");'%(proc,var,s)); s=''
        s+=w+' '
    if s: out.append('    %s(%s, "%s");'%(proc,var,s.strip()))
def start(): out.append('    n := 0;')
tabs=I(nums(tab('tabs','static void L3_huffman'))); t32=I(nums(tab('tab32','static void L3_huffman'))); t33=I(nums(tab('tab33','static void L3_huffman')))
ti=I(nums(tab('tabindex','static void L3_huffman'))); lb=I(nums(tab('g_linbits','static void L3_huffman')))
print(len(tabs),len(t32),len(t33),len(ti),len(lb))
start(); emit('T','tabs',tabs); start(); emit('T','c32',t32); start(); emit('T','c33',t33); start(); emit('T','tabAt',ti); start(); emit('T','linb',lb)
for k,nm in enumerate(('g_scf_long','g_scf_short','g_scf_mixed')):
    rr=rows(tab(nm,'static int L3_read_side_info')); assert len(rr)==8,(nm,len(rr))
    for s,r in enumerate(rr):
        r=I(r); r=r+[0]*(40-len(r)); assert len(r)==40; start(); emit('T','sfb[%d]'%(k*8+s),r)
rr=rows(tab('g_scf_partitions','static void L3_decode_scalefactors'))
for k,r in enumerate(rr): assert len(r)==28; start(); emit('T','parts[%d]'%k,I(r))
start(); emit('T','scfc',I(nums(tab('g_scfc_decode','static void L3_decode_scalefactors')))); start(); emit('T','gmod',I(nums(tab('g_mod','static void L3_decode_scalefactors')))); start(); emit('T','preamp',I(nums(tab('g_preamp','static void L3_decode_scalefactors'))))
aa=rows(tab('g_aa','static void L3_antialias')); start(); emit('TR','aa',R(aa[0]+aa[1]))
start(); emit('TR','twid9',R(nums(tab('g_twid9','static void L3_imdct36')))); start(); emit('TR','twid3',R(nums(tab('g_twid3','static void L3_imdct12'))))
w=rows(tab('g_mdct_window','static void L3_imdct_gr')); start(); emit('TR','window',R(w[0]+w[1])); assert len(w[0])==18
start(); emit('TR','sec',R(nums(tab('g_sec','static void mp3d_DCT_II')))); start(); emit('T','win',I(nums(tab('g_win','static void mp3d_synth(')))); start(); emit('TR','pan',R(nums(tab('g_pan','static void L3_stereo_process'))))
src=open('mp31.src').read().replace('%%TABLES%%','\n'.join(out)).replace('%%NT%%',str(len(tabs)))
open('pp/Mp31.Mod','w').write(src); print(len(src),'bytes')
