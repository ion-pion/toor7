import numpy as np,subprocess,sys
from scipy.signal import fftconvolve
o=np.fromfile('/tmp/o.raw',np.int16).astype(float)
def ref(f):
    b=subprocess.run(['ffmpeg','-loglevel','error','-i',f,'-ar','48000','-ac','2','-f','s16le','-'],capture_output=True).stdout
    return np.frombuffer(b,np.int16).astype(float).reshape(-1,2).mean(1)*.8
print('recorded %.2f s'%(len(o)/48000))
for z in sys.argv[1:]:
    f,LO,HI=z.split('@'); LO=float(LO); HI=float(HI)
    r=ref(f); seg=r[48000:48000+96000]; c=fftconvolve(o,seg[::-1],'valid'); 
    e=np.cumsum(np.concatenate([[0],o**2])); en=np.sqrt((e[len(seg):]-e[:-len(seg)])*np.sum(seg**2))+1; q=c/en; q[:int(LO*48000)]=0; q[int(HI*48000):]=0; p=int(np.argmax(q)); a=p-48000
    n=min(len(r),len(o)-a); d=o[max(a,0):a+n]-r[max(-a,0):n]; m=slice(2000,-6000)
    print(f,'starts at %.3f s, match %.5f, error %.1f dB below the music'%(a/48000,q[p],10*np.log10(np.mean(r[:n][m]**2)/np.mean(d[m]**2))))
