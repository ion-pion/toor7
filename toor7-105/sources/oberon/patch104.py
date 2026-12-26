# patch104.py DIR: the sources of Toor7-103 in DIR -> Toor7-104 (the laptop comes back to the stick after "start again"); the Gate itself: 104/g1j.py
import sys,os,shutil
D=sys.argv[1]+'/'; K=os.path.dirname(os.path.abspath(__file__))+'/104/gate/'
def ed(f,rs):
    s=open(D+f).read()
    for a,b in rs: assert s.count(a)==1,(f,a[:90],s.count(a)); s=s.replace(a,b)
    open(D+f,'w').write(s)
ed('Kernel1.Mod',[('RS("Toor7-103 kernel - assembly + Oberon")','RS("Toor7-104 kernel - assembly + Oberon")')])
ed('pixipogo/Desk6.Mod',[('"TOOR7-103") END;','"TOOR7-104") END;'),('"PIXIPOGO 55"','"PIXIPOGO 56"')])
s=open(D+'pixipogo/Boot5.Mod').read(); assert s.count('PIXIPOGO 55')==2; open(D+'pixipogo/Boot5.Mod','w').write(s.replace('PIXIPOGO 55','PIXIPOGO 56'))
ed('pixipogo/Renew1.Mod',[('VER* = 103;','VER* = 104;'),
 ('RIGHT UNDER THE NEW ONE: THE WAY BACK", 10, Desk6.muted);\n','RIGHT UNDER THE NEW ONE: THE WAY BACK", 10, Desk6.muted);\n      IF Mesh8.OnDisk() # 1 THEN k := Pick1.Para(x, yy + 162, w, "IF ANOTHER SYSTEM STARTS INSTEAD: START THE LAPTOP AGAIN, PRESS ESC (OR F12) AT ITS FIRST PICTURE AND CHOOSE THE STICK", 10, Desk6.muted) END;\n')])
ed('pixipogo/Place1.Mod',[
 ('Toor7-102): where Toor7 lives, and how it stops.','Toor7-102; the word about the stick: 26 Dec, Toor7-104): where Toor7 lives, and how it stops.'),
 ('"YOUR MUSIC, PICTURES, FILMS, BOOKS AND SHARED FILES ON THE STICK GO TOO.");\n','"YOUR MUSIC, PICTURES, FILMS, BOOKS AND SHARED FILES ON THE STICK GO TOO.");\n        yy := Point(x, yy, w, "THE LAPTOP STARTS AGAIN, FROM THE STICK. IF ANOTHER SYSTEM COMES INSTEAD: ONCE MORE, WITH ESC (OR F12) AT ITS FIRST PICTURE, AND CHOOSE THE STICK. THE INSTALLER WAITS THERE FOR AN HOUR.");\n')])
for f in os.listdir(D+'gate'):
    if f in ('Gate1i.Mod','bg1i.sh','GATE1i.EFI'): os.remove(D+'gate/'+f)
for f in ('Gate1j.Mod','bg1j.sh'): shutil.copy(K+f,D+'gate/')
