# run(script, W, H, name) -> pictures as PNG in /tmp/hs/name_*.png
import subprocess,os,sys,glob,struct,numpy as np,cv2,shutil
def tree(new=False,pxp='/home/claude/rel104/Toor7-104.pxp',extra={}):
    R='/tmp/hs/root'
    if new or not os.path.exists(R):
        sys.path.insert(0,'/home/claude/w'); import pxp as P; shutil.rmtree(R,ignore_errors=True); h,o,f=P.read(pxp); f.update(extra)
        for k in f: p=os.path.join(R,k); os.makedirs(os.path.dirname(p),exist_ok=True); open(p,'wb').write(f[k])
        for d in ('MUSIC','PICTURES','FILMS','BOOKS','SHARED'): os.makedirs(R+'/'+d,exist_ok=True)
    return R
def run(script,W=1366,H=768,name='x',new=False,t=120,extra={}):
    R=tree(new,extra=extra); O='/tmp/hs/out'; shutil.rmtree(O,ignore_errors=True); os.makedirs(O); open('/tmp/hs/s.txt','w').write(script+'\nend\n')
    r=subprocess.run(['/home/claude/hs/pixi',R,str(W),str(H),'/tmp/hs/s.txt',O],capture_output=True,timeout=t); res=[]
    if r.returncode: print('code',r.returncode)
    out=(r.stdout+r.stderr).decode('latin1'); 
    for p in sorted(glob.glob(O+'/*.raw'),key=os.path.getmtime):
        if p.endswith('sound.raw'): continue
        b=open(p,'rb').read(); w,h=struct.unpack('<ii',b[:8]); a=np.frombuffer(b,np.uint8,w*h*4,8).reshape(h,w,4)[:,:,:3]; q='/tmp/hs/%s_%s.png'%(name,os.path.basename(p)[:-4]); cv2.imwrite(q,a,[cv2.IMWRITE_PNG_COMPRESSION,1]); res.append(q)
    return res,out
X=lambda k,W=1366,H=768:(W//2-15*27+k*54+27,H-58)
