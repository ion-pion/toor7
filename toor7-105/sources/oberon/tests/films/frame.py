import subprocess,sys,numpy as np,cv2,os
for f in sys.argv[1:]:
  for fill in (0,1):
    env=dict(os.environ,PPM='/tmp/s.ppm',Q='1',SPEED='1',TWO='1'); 
    if fill: env['FILL']='1'
    subprocess.run(['./sim',f,'2.2'],env=env,stdout=subprocess.DEVNULL)
    a=cv2.imread('/tmp/s.ppm'); 
    vf=("scale=1366:768:force_original_aspect_ratio=increase:flags=bilinear,crop=1366:768" if fill else "scale=iw*sar:ih,scale=1366:768:force_original_aspect_ratio=decrease:flags=bilinear,pad=1366:768:(ow-iw)/2:(oh-ih)/2")
    if fill: vf="scale=iw*sar:ih,"+vf
    p=subprocess.run(['ffmpeg','-v','error','-ss','1.2','-t','1.3','-i',f,'-vf',vf,'-f','rawvideo','-pix_fmt','bgr24','-'],stdout=subprocess.PIPE).stdout
    b=np.frombuffer(p,np.uint8).reshape(-1,768,1366,3)
    d=[float(cv2.absdiff(a,x).mean()) for x in b]; k=int(np.argmin(d))
    def box(x): 
        m=x.max(2)>40; r=np.where(m.any(1))[0]; c=np.where(m.any(0))[0]; return (c[0],r[0],c[-1],r[-1]) if len(r) else None
    print(os.path.basename(f),'fill' if fill else 'fit','diff',round(d[k],2),'frame',k,'box',box(a),box(b[k]),flush=True)
    cv2.imwrite('/tmp/fr_%s_%d.png'%(os.path.basename(f)[:-4],fill),cv2.resize(np.vstack([a,b[k]]),None,fx=.4,fy=.4))
