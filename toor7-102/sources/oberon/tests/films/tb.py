import subprocess,sys,json
def ref(f):
    j=json.loads(subprocess.run(['ffprobe','-v','error','-show_packets','-show_entries','packet=stream_index,codec_type,pts_time,dts_time,size,pos,flags','-of','json',f],capture_output=True,text=True).stdout)['packets']
    V=[p for p in j if p['codec_type']=='video']; A=[p for p in j if p['codec_type']=='audio']; return V,A
def test(f):
    o=subprocess.run(['./hb',f],capture_output=True,text=True); L=[list(map(int,l.split())) for l in o.stdout.split('\n') if l]; V,A=ref(f)
    out=[]
    for t,R in ((0,V),(1,A)):
        M=[x for x in L if x[0]==t]; bad=0
        if R and 'pos' in R[0]:
            R=sorted(R,key=lambda p:int(p['pos'])); M=sorted(M,key=lambda x:x[4])
        for m,p in zip(M,R):
            pts=float(p['pts_time'])*10000 if 'pts_time' in p else None
            if m[3]!=int(p['size']) or m[4]!=int(p['pos']) or (pts is not None and abs(m[1]+m[2]-pts)>12) or (t==0 and m[5]!=(p['flags'][0]=='K')): bad+=1; 
            if bad==1 and m[3]!=int(p['size']) or bad==1: ex=(m,p); 
        out.append((len(M),len(R),bad)); 
        if bad: print(ex)
    print(f,o.stderr.strip(),'video',out[0],'sound',out[1],'rc',o.returncode)
for f in sys.argv[1:]: test(f)
