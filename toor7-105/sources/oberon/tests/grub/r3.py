# other ways: 1 "reboot" and the stick taken out; 2 GRUB itself started the stick; 3 off and on
from g import *
T='r3'; d=laptop(T); mkimg(T+'.img',files(),mb=300)
def word(n,w):
    n.m.close(); n.v.hmp('sendkey f1'); time.sleep(1); n.v.keys(w); n.v.hmp('sendkey ret')
def pwait(n,p,k,t=90):
    e=time.time()+t
    while n.v.serial().count(p)<k:
        if n.v.p.poll() is not None or time.time()>e: return False
        time.sleep(.3)
    return True
print('--- 1: chosen in the menu of the firmware, then the word reboot')
n=on(T,8403,T+'.img',d); choose(n); desk(n); word(n,'reboot'); print('stick again:',pwait(n,'Toor7-104 kernel',2),seq(n)[-5:]); time.sleep(3); n.v.quit(); time.sleep(1)
print('--- the stick is out now (BootNext points nowhere)')
n=on(T,8403,T+'.img',d,stick=False); print(seq(n)); n.v.quit(); time.sleep(1)
print('--- and in again'); n=on(T,8403,T+'.img',d); print(seq(n),re.findall('list.*',n.v.serial())[-1][:60])
print('--- 2: GRUB starts the stick by itself'); n.v.keys('c'); desk(n); print(re.findall(r'next start[^\r\n]*',n.v.serial())); word(n,'reboot'); print('stick again:',pwait(n,'Toor7-104 kernel',2),seq(n)[-5:])
desk(n,2); word(n,'reboot'); print('and again:',pwait(n,'Toor7-104 kernel',3),re.findall(r'BdsDxe: starting [^\r\n]{0,60}',n.v.serial()))
print('--- 3: off, then on with the stick in'); desk(n,3); word(n,'off'); print('off:',ended(n,40)); time.sleep(1)
n101.T=T; v=VM(T+'.img',T,8403,mem=2048,disk=d,keep=True); time.sleep(14); print(re.findall(r'PRETENDED GRUB|Toor7 Gate 1\w',v.serial())[:2]); v.quit()
