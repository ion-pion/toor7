import random,sys
seed=int(sys.argv[1]); n=int(sys.argv[2]); random.seed(seed); import os; W,H=map(int,os.environ.get('GEO','1280x800').split('x')); o=[]
def pt(): 
    r=random.random()
    if r<.25: return random.randrange(W),random.choice([5,10,245,250,random.randrange(H)])
    return random.randrange(W),random.randrange(H)
codes=[1066,1066,1019,1020,1020,1067,1112,1019,1020,1021,1022,1122,1123,1092,1093,9,1,3,22,24,26,6,1139,10,1140,1111,19]
for i in range(n):
    r=random.random()
    if r<.35: x,y=pt(); b=random.choice([1,1,1,2,2,4]); o+=['mouse %d %d 0'%(x,y),'mouse %d %d %d'%(x,y,b),'mouse %d %d 0'%(x,y)]
    elif r<.5:
        x,y=pt(); b=random.choice([1,1,2]); o+=['mouse %d %d %d'%(x,y,b)]
        for k in range(random.randrange(1,5)): x,y=(x+random.randrange(-200,200),y+random.randrange(-150,150)) if random.random()<.7 else pt(); x=max(0,min(W-1,x)); y=max(0,min(H-1,y)); o+=['mouse %d %d %d'%(x,y,b)]
        o+=['mouse %d %d 0'%(x,y)]
    elif r<.55:
        for k in range(6): x,y=pt(); o+=['mouse %d %d 0'%(x,y)]
    elif r<.8: 
        o+=['mod %d'%random.choice([0,0,0,1,2,3])]+['key %d'%random.choice(codes) for k in range(random.randrange(1,8))]+['mod 0']
    elif r<.90: o+=['type '+''.join(random.choice('abc XY.;(*) 12"\\n') if random.random()<.9 else 'ț' for k in range(random.randrange(1,20))).replace('\\','').replace('ț','x')]
    elif r<.97: o+=['line '+random.choice(['System.OpenLog','System.Watch','Welcome.Tool','Guide.Tool','Edit.Change','Edit.Open Files.Tool','System.Directory *.Tool','System.Restart','Edit.New','System.Recall','Edit.Open Oberon.Mod','Edit.Open System.Tool','Cube.Open','System.ShowModules','System.Close','System.Dark','System.Light','System.Letters %d'%random.randrange(6,20),'Edit.Undo','Hello.Do','System.Directory','System.Free Cube Hello Linux','Edit.Replace a bb','Compiler.Compile Hello.Mod Cube.Mod Linux.Mod','Edit.Open Net.Tool','House.Look 1','House.Look 1','House.Who','House.Corners','Web.Get http://localhost:7071/big.bin','Web.Open http://localhost:7071/page.html','Web.Stop','Web.Show','Music.Play','Music.Play','Music.Play "Test one.mp3"','Music.Play Telegraph.cri','Music.Play *','Music.Pause','Music.Pause','Music.Stop','Music.Next','Music.Previous','Music.Go 0:%d'%random.randrange(60),'Music.Volume 50','Music.Show','Glow.Open','Glow.Open','Pictures.Show','Pictures.Show "big photo.jpg"','Pictures.Show g.gif','System.Free Glow Music Sound Pictures Pic6','Edit.Open First.cri','System.Directory /MUSIC','System.Grow','System.Open t22.wav','Find.Text the','Find.Text ^ *.Mod','Find.Text writeln Edit.Mod','System.Free Find House Web','House.Bring 1 0,0,6 "notes.txt"','Compiler.Compile Web.Mod House.Mod Find.Mod'])]
    else: o+=['sleep 1']
o+=['shot z.ppm','sleep 1','quit']
print('\n'.join(o))
