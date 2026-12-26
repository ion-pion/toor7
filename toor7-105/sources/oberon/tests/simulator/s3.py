from s1 import *
import numpy as np
def notes(L): # (scan code, start ms, end ms)
    ev=sorted([(a,1,c) for c,a,b in L]+[(b,0,c) for c,a,b in L]); t=0; s=''
    for x,on,c in ev:
        if x>t: s+='ms %d\n'%(x-t); t=x
        s+='%s %d\n'%('hold' if on else 'free',c)
    return s
if __name__=='__main__':
    # record: C E G chord, then a tune
    rec='tap 257 310\nms 500\n'+notes([(44,0,600),(46,0,600),(48,0,600),(16,600,900),(17,900,1200),(18,1200,2400)])+'ms 300\nshot u1\nkey 1111\nms 100\nshot u2\n'
    loop='tap 432 310\nwait 3\ntap 257 310\nms 610\n'+notes([(19,0,500),(20,1200,1500)])+'ms 2600\nshot u3\ntap 382 310\nms 200\n'
    cube='tap 146 557\nms 100\nhold 21\nms 500\nshot u4\nfree 21\nms 100\ntap 86 557\nwait 3\nhold 21\nms 1000\nfree 21\nms 300\n'
    files='tap 252 14\nwait 3\ntap 487 310\nwait 3\nmove 1000 480\nkey 1020\nkey 1020\nkey 1020\nwait 3\nshot u5\n'
    r,o=run(S1+rec+loop+cube+files,new=True); print(r,o[-300:])
    a=np.fromfile('/tmp/hs/out/sound.raw',np.int16).astype(float); print(len(a)/48000,abs(a).max())
    # the last held note = A4 (21 = A, upper row from C4)
    seg=a[-int(48000*2.2):]; best=0
    for i in range(0,len(seg)-16384,4096):
        w=seg[i:i+16384]*np.hanning(16384); f=abs(np.fft.rfft(w,131072)); k=f.argmax()
        if f[k]>best: best=f[k]; hz=k*48000/131072
    print('A4 =',round(hz,2))
