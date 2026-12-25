# patch101.py DIR: the sources of Toor7-100 -> Toor7-101: downloads, updates, VIOLA (Ilyrium) and PORTIA (Z7 Arch)
import sys,os,shutil,re
D=sys.argv[1]+'/'; P='pixipogo/'; H=os.path.dirname(os.path.abspath(__file__))+'/'
def r(f,a,b,n=1):
    s=open(D+f).read(); assert s.count(a)==n,(f,a[:90],s.count(a)); open(D+f,'w').write(s.replace(a,b))
r('kernel.S','"Toor7-100: no C','"Toor7-101: no C'); r('Kernel1.Mod','RS("Toor7-100 kernel - assembly','RS("Toor7-101 kernel - assembly')
NEW='Sum1 Load1 Pick1 Renew1 Ilyrium2 Ily1 Viola1 Portia1 Down1'.split()
have=[m for m in NEW if os.path.exists(H+'101/'+m+'.Mod')]
for m in have+['Arch2']: shutil.copy(H+'101/'+m+'.Mod',D+P) if os.path.exists(H+'101/'+m+'.Mod') else None
# ---- the order: Sum1 and Load1 after the net, the rest before the desk of all (CubN58); the net itself before Shell13 is not needed
def order(L,e):
    i=L.index('Http11'+e); L[i+1:i+1]=[x+e for x in ('Sum1','Load1') if x in have]; i=L.index('Fairies6'+e); L[i+1:i+1]=[x+e for x in NEW if x not in ('Sum1','Load1') and x in have]
    if os.path.exists(H+'101/Arch2.Mod'): L[L.index('Arch1'+e)]='Arch2'+e
    return L
open(D+P+'link.txt','w').write(' '.join(order(open(D+P+'link.txt').read().split(),''))+'\n') if False else None
s=open(D+P+'link.txt').read().split(); open(D+P+'link.txt','w').write(' '.join(order(s,''))+'\n')
for f,e in (('llx/PLIST.TXT','.Mod'),('llx/PLL.TXT','.ll')): open(D+f,'a').close(); s=open(D+f).read().split('\n'); open(D+f,'w').write('\n'.join(order(s,e)))
# ---- the kernel: how much room there is, and whether the files are on the internal disk (call 14: 12, 13)
r('Call1.Mod','''    ELSIF (kind = 2) OR (kind = 3) THEN
      f := Own(a);''','''    ELSIF kind = 12 THEN Sched1.Lock; r := Files2.Room(); Sched1.Unlock   (* Toor7-101: KB free *)
    ELSIF kind = 13 THEN IF Files2.OnDisk() THEN r := 1 ELSE r := 0 END
    ELSIF (kind = 2) OR (kind = 3) THEN
      f := Own(a);''')
# ---- Mesh8
r(P+'Mesh8.Mod','END Mesh8.',open(H+'101/mesh8decl.txt').read()); r(P+'Mesh8.Mod','  PROCEDURE Open*(address','  TYPE Job* = PROCEDURE;\n  PROCEDURE Open*(address')
s=open(D+P+'mesh8.s').read(); a='/* ---- Toor7-99: the picture of the program'; assert s.count(a)==1; open(D+P+'mesh8.s','w').write(s.replace(a,open(H+'101/disk.s').read()+a))
# ---- Tls8: two connections at once (Nora's and the downloads'): what belongs to one is an array, u is the one in hand
f=P+'Tls8.Mod'; s=open(D+f).read(); i=s.index('  VAR\n    (* the one connection'); j=s.index('  PROCEDURE Copy(VAR d',i); head,decl,body=s[:i],s[i:j],s[j:]
names='gSt gTc gWait gSuite gHost gErr gPriv gPub gPriv256 gPriv384 gHsSec gCHs gSHs gCAp gSAp gRKey gWKey gRIv gWIv gRSeq gWSeq gREnc gSentHello gCertReq gRec gRecN gHs gHsN gOut gOHead gOCnt gQ gQN gCert gCertN gCv gCvN gCvHash gPeerClosed gChecked g12 gEms gCRnd gSRnd gMaster gSke gSkeN gSid gGroup gAgain gCookie gCookieN gPubEc'.split()
assert sorted(set(re.findall(r'\bg[A-Z0-9]\w*',decl)))==sorted(names),set(re.findall(r'\bg[A-Z0-9]\w*',decl))^set(names)
def one(m):   # "a, b: TYPE;" with names of the connection -> arrays of them
    a,t=m.group(1),m.group(2); assert all(x.strip() in names for x in a.split(',')),a
    return a+': ARRAY NT'+(', '+t[6:] if t.startswith('ARRAY ') else ' OF '+t)+';'
decl=re.sub(r'\b(g[A-Z0-9]\w*(?:, g[A-Z0-9]\w*)*): ([^;]+);',one,decl)
decl=decl.replace('(* the one connection (Tls 2 keeps one; Http2 needs no more): plain variables, no RECORD *)','(* Toor7-101: NT connections, each thing is an array of them, still no RECORD; u = the one in hand *)\n    u: INTEGER;')
body=re.sub(r'\b('+'|'.join(sorted(names,key=len,reverse=True))+r')\b(?!\()',r'\1[u]',body)
s=head+decl+body
def q(a,b,n=1):
    global s
    assert s.count(a)==n,(a,s.count(a)); s=s.replace(a,b)
q('NT* = 1;','NT* = 2;'); q('    TR = 9;   (* the SHA-256 context of the transcript (Cifru2) *)\n','')
s=re.sub(r'\bTR\b','9 - u',s)   # the transcripts: contexts 9 and 8 of Cipher3
q('t := 0; WHILE (t < NT) & (gSt[u] # Free) DO INC(t) END;\n    IF t < NT THEN','t := 0; WHILE (t < NT) & (gSt[t] # Free) DO INC(t) END;\n    IF t < NT THEN u := t;')
q('IF (t >= 0) & (t < NT) THEN r := gSt[u] ELSE','IF (t >= 0) & (t < NT) THEN r := gSt[t] ELSE')
q('  BEGIN Copy(e, gErr[u])','  BEGIN IF (t >= 0) & (t < NT) THEN Copy(e, gErr[t]) ELSE e[0] := 0X END')
q('  BEGIN RETURN gSuite[u]','  BEGIN RETURN gSuite[t]'); q('IF g12[u] THEN v := 12','IF g12[t] THEN v := 12'); q('  BEGIN RETURN gChecked[u]','  BEGIN RETURN (t >= 0) & (t < NT) & gChecked[t]')
q('''    IF (t >= 0) & (t < NT) THEN
      IF gSt[u] = Ready THEN FOR''','''    IF (t >= 0) & (t < NT) THEN u := t;
      IF gSt[u] = Ready THEN FOR''')
q('IF (t >= 0) & (t < NT) THEN r := gOCnt[u] ELSE','IF (t >= 0) & (t < NT) THEN r := gOCnt[t] ELSE')
q('''    IF (t >= 0) & (t < NT) & (gOCnt[u] > 0) THEN
      r := ORD(gOut[u][gOHead[u]]) MOD 256; gOHead[u] := (gOHead[u] + 1) MOD OMAX; DEC(gOCnt[u])''','''    IF (t >= 0) & (t < NT) & (gOCnt[t] > 0) THEN
      r := ORD(gOut[t][gOHead[t]]) MOD 256; gOHead[t] := (gOHead[t] + 1) MOD OMAX; DEC(gOCnt[t])''')
q('IF (t >= 0) & (t < NT) & (gSt[u] # Free) THEN\n','IF (t >= 0) & (t < NT) & (gSt[t] # Free) THEN u := t;\n')
q('  BEGIN\n    certN := gCertN[u];','  BEGIN u := t;\n    certN := gCertN[u];')
q('    FOR t := 0 TO NT - 1 DO\n      IF (gSt[u] = Handshake)','    FOR t := 0 TO NT - 1 DO u := t;\n      IF (gSt[u] = Handshake)')
q('    gSt[u] := Free;\n    stir := 0','    FOR i := 0 TO NT - 1 DO gSt[i] := Free; gOCnt[i] := 0; gChecked[i] := FALSE END; u := 0;\n    stir := 0')
q('MODULE Tls8;  (* Toor7-98','MODULE Tls8;  (* Toor7-101 (25 Dec 2026): two connections at once, so that a download does not wait for the pages (Load1).\n   Toor7-98')
open(D+f,'w').write(s)
# ---- Http11: do the ciphers work here? (for Load1)
r(P+'Http11.Mod','''  PROCEDURE Extra*(lines''','''  PROCEDURE Fit*(): BOOLEAN;   (* Toor7-101: the ciphers were tried on their known answers, and they are right *)
  BEGIN
    IF selfTest < 0 THEN
      selfTest := Cipher3.SelfTest(); IF selfTest = 0 THEN selfTest := Cert4.SelfTest() END; IF selfTest = 0 THEN selfTest := Aes1.SelfTest() END
    END
    RETURN selfTest = 0
  END Fit;

  PROCEDURE Extra*(lines''')
exec(open(H+'desk101.py').read())
