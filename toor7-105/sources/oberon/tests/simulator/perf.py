from s1 import *
import time
def T(name,s,n=1500):
    b=run(s+'wait 1',new=False); t=time.time(); run(s+'wait 1'); t1=time.time()-t; t=time.time(); run(s+'wait %d'%n); print(name,round((time.time()-t-t1)*1000/n,2),'ms a frame')
import os
H=S+go('10.0.2.2:7110/page')
T('desk','ms 9000\ntap 700 300\nwait 10\n'); T('nora start',S); T('nora page',H+'ms 1000\n'); T('synth',S1)
