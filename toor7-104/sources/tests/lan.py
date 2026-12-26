# lan.py: a small house network in Python on the other end of QEMU's cable: DHCP (lease 120 s), ARP, mDNS questions, TCP knocks
import socket,struct,time,sys; from dr import *
s=socket.socket(socket.AF_INET,socket.SOCK_DGRAM); s.bind(('127.0.0.1',9101)); s.settimeout(.2); T=('127.0.0.1',9102)
N=['-netdev','dgram,id=n0,local.type=inet,local.host=127.0.0.1,local.port=9102,remote.type=inet,remote.host=127.0.0.1,remote.port=9101','-device','e1000,netdev=n0']
d=D('L','s91.img',args=N,mem='2560')
R=b'\x02\0\0\0\0\x01'; rip=bytes([192,168,1,1]); me=bytes([192,168,1,77]); vm=None
def ck(b):
    if len(b)&1: b+=b'\0'
    t=sum(struct.unpack('>%dH'%(len(b)//2),b))
    while t>>16: t=(t&65535)+(t>>16)
    return 65535-t
def ip(src,dst,pr,b,dm,sm=R): h=struct.pack('>BBHHHBBH4s4s',0x45,0,20+len(b),1,0,64,pr,0,src,dst); h=h[:10]+struct.pack('>H',ck(h))+h[12:]; s.sendto(dm+sm+b'\x08\0'+h+b,T)
def udp(src,sp,dst,dp,b,dm): ip(src,dst,17,struct.pack('>HHHH',sp,dp,8+len(b),0)+b,dm)
def dhcp(q,kind,lease=120):
    b=b'\x02\x01\x06\0'+q[4:8]+b'\0'*8+me+rip+b'\0'*4+q[28:44]+b'\0'*192+b'\x63\x82\x53\x63'+bytes([53,1,kind,54,4])+rip+bytes([51,4])+struct.pack('>I',lease)+bytes([1,4,255,255,255,0,3,4])+rip+bytes([6,4])+rip+b'\xff'
    udp(rip,67,b'\xff'*4,68,b.ljust(300,b'\0'),b'\xff'*6)
def opts(q):
    o={}; k=240
    while k<len(q) and q[k]!=255:
        if q[k]==0: k+=1; continue
        o[q[k]]=q[k+2:k+2+q[k+1]]; k+=2+q[k+1]
    return o
nm=b'\x05toor7\x05local\0'
def ask(t,sp,name=nm): 
    q=struct.pack('>HHHHHH',0 if sp==5353 else 777,0,1,0,0,0)+name+struct.pack('>HH',t,1); udp(bytes([192,168,1,50]),sp,bytes([224,0,0,251]),5353,q,b'\x01\0\x5e\0\0\xfb')
def knock(src): ip(src,me,6,(lambda h: h[:16]+struct.pack('>H',ck(src+me+struct.pack('>BBH',0,6,20)+h))+h[18:])(struct.pack('>HHIIBBHHH',5555,80,1000,0,0x50,2,8192,0,0)),vm,b'\x02\0\0\0\0\x99')
t0=time.time(); tb=None; step=0; END=float(sys.argv[1])
time.sleep(5); d.key('1')
while time.time()-t0<END:
    try: f,_=s.recvfrom(4000)
    except socket.timeout: f=b''
    n=time.time()-t0
    if len(f)>34:
        ty=f[12:14]
        if ty==b'\x08\x06' and f[20:22]==b'\0\x01' and f[38:42]!=me: s.sendto(f[6:12]+R+f[12:20]+b'\0\2'+R+f[38:42]+f[22:32],T)
        elif ty==b'\x08\0':
            h=f[14:]; pr=h[9]; src,dst=h[12:16],h[16:20]; p=h[20:]
            if pr==17:
                sp,dp=struct.unpack('>HH',p[:4]); b=p[8:]
                if dp==67:
                    o=opts(b); k=o[53][0]; vm=f[6:12]; print('%5.1f DHCP %d name %s ciaddr %s src %s'%(n,k,o.get(12),b[12:16].hex(),src.hex()),flush=True)
                    if k==1: dhcp(b,2)
                    elif k==3: dhcp(b,5); tb=tb or n
                elif sp==5353: print('%5.1f mDNS -> %s:%d ttl %d  %s'%(n,'.'.join(map(str,dst)),dp,h[8],b.hex()),flush=True)
            elif pr==6: print('%5.1f TCP flags %02x to %s'%(n,p[13],'.'.join(map(str,dst))),flush=True)
    if tb:
        q=n-tb
        if step==0 and q>4: step=1; ask(1,5353); print('ask A')
        elif step==1 and q>5: step=2; ask(28,5353); print('ask AAAA')
        elif step==2 and q>6: step=3; ask(1,40001); print('ask A from 40001')
        elif step==3 and q>7: step=4; ask(1,5353,b'\x05toor8\x05local\0'); print('ask toor8')
        elif step==4 and q>8: step=5; knock(bytes([192,168,1,50])); print('knock from the house')
        elif step==5 and q>9: step=6; knock(bytes([8,8,8,8])); print('knock from the internet')
        elif step==6 and q>10: step=7; print('silence')
d.quit()
