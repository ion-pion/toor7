from u101 import *
b=open('up/Toor7-102.pxp','rb').read(); evil=b'PXP1 Toor7-105 - evil\nF 5 ../../x.txt\nhelloF 4 PIXIPOGO/PIXIPOGO.ELF\nabcdF 3 limine.conf\nabcEND\n'
n=start(T+'.img',T,8415,files={'PIXIPOGO/update.cfg':b'http://10.0.2.2:7100/up/bad/UPDATE.TXT\n','SHARED/cut.pxp':b[:7000000],'SHARED/evil.pxp':evil,'SHARED/nota.pxp':b'hello'*50,'PIXIPOGO/System.Tool':b'my own words\n'}); F=[]
def s(): F.append(n.shot(str(len(F)+1)))
Y=lambda i,k: n.H-20-124-k*34+6+10+34*i
n.tap(*D(n,12),2); n.tap(300,130+426+25,5); s(); n.key('ret'); time.sleep(45); s()
for i in range(3): n.tap(300,Y(i,3),2); s(); n.key('ret'); time.sleep(6); s()
os.environ['MTOOLS_SKIP_CHECK']='1'; n.v.quit(); sheet(F,T+'.png',900); print(subprocess.run('mdir -b -i %s.img@@1M ::UPDATE; mtype -i %s.img@@1M ::limine.conf | tail -5; mdir -b -i %s.img@@1M :: | grep x.txt'%(T,T,T),shell=True,capture_output=True,text=True).stdout)
