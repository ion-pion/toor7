import sys; from h import *
T=sys.argv[1]
def off(n): n.m.to(1320,40); n.m.click(); time.sleep(1.2); n.key('ret')
n=up(T,int(sys.argv[2])); off(n); t=time.time(); e=ended(n,90); print(T,'ended',e,round(time.time()-t,1)); print([l for l in n.v.serial().replace('\r','').split('\n') if 'Power1' in l or 'switching' in l or 'Toor7 Gate' in l])
if not e: n.v.shot(T+'.png'); n.v.quit()
else:
    print(subprocess.run('mdir -b -i %s.img@@1M ::GATE.TXT; dd if=%s.img of=/tmp/q.p bs=1M skip=1 status=none; fsck.vfat -n /tmp/q.p | tail -2'%(T,T),shell=True,capture_output=True,text=True).stdout)
