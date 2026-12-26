import subprocess,os,shutil,random,wave,struct,sys
R='/tmp/ar'; shutil.rmtree(R,ignore_errors=True); os.makedirs(R+'/S'); os.makedirs(R+'/PIXIPOGO')
def run(*a,**e): r=subprocess.run(['./ar',R]+list(a),capture_output=True,text=True,env={**os.environ,**e}); return r.stdout.strip()+('' if r.returncode==0 else ' RC%d'%r.returncode)
src='/home/claude/k100/pixipogo/'; F=[]
for n in ['Nora50.Mod','Synth9.Mod','Fairies5.Mod']: shutil.copy(src+n,R+'/S/'+n); F.append('/S/'+n)
open(R+'/S/noise.bin','wb').write(os.urandom(150000)); F.append('/S/noise.bin'); open(R+'/S/empty.txt','w'); F.append('/S/empty.txt')
w=wave.open(R+'/S/a very long name of a song that nobody would type by hand, with sixty and more letters.wav','wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(44100); import math
w.writeframes(b''.join(struct.pack('<hh',int(9000*math.sin(i*.05)),int(7000*math.sin(i*.031))) for i in range(60000))); w.close(); F.append('/S/a very long name of a song that nobody would type by hand, with sixty and more letters.wav')
print(run('pack','/S/one.z7c',*F)); print(run('look','/S/one.z7c')); print(run('prove','/S/one.z7c')); print(run('out','/S/one.z7c','-1','/S/OUT'))
o=sorted(os.listdir(R+'/S/OUT')); print(o); print('same:',all(any(open(R+f,'rb').read()==open(R+'/S/OUT/'+x,'rb').read() for x in o) for f in F),len(o))
print(run('out','/S/one.z7c','1','/S')); print(run('find','/S/one.z7c','Pion'))
shutil.copy(src+'Desk6.Mod',R+'/S/Desk6.Mod'); print(run('join','/S/one.z7c','/S/Desk6.Mod')); print(run('out','/S/one.z7c','6','/S')); print('joined same',open(R+'/S/Desk6-2.Mod','rb').read()==open(R+'/S/Desk6.Mod','rb').read())
b0=open(R+'/S/one.z7c','rb').read()
for st in ('1','5','40','90'):
    print('stop',st,run('join','/S/one.z7c','/S/Nora50.Mod',STOP=st),open(R+'/S/one.z7c','rb').read()==b0,os.listdir(R+'/PIXIPOGO'))
print(run('pack','/S/two.z7c',*F[:2],STOP='30'),sorted(os.listdir(R+'/S')))
# broken cubes
bad=0
for k in range(30):
    c=bytearray(b0); q=random.randrange(len(c)); c[q]^=1<<random.randrange(8); 
    if k%5==4: c=c[:q]
    open(R+'/S/b.z7c','wb').write(c); r=run('out','/S/b.z7c','-1','/S/B%d'%k); 
    if 'RC' in r: bad+=1; print(r)
    d=R+'/S/B%d'%k
    if os.path.isdir(d):
        for x in os.listdir(d):
            t=open(d+'/'+x,'rb').read(); assert any(t==open(R+f,'rb').read() for f in F+['/S/Desk6.Mod']),(k,x)
        shutil.rmtree(d)
print('crashes on broken cubes',bad); print(run('cmd','arch list /S/one'))
