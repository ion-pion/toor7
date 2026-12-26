c=open('/home/claude/k104/pixipogo/CubN58.Mod').read()
def rep(a,b,n=1):
    global c
    assert c.count(a)==n,(c.count(a),a); c=c.replace(a,b)
rep('Graphics1, Synth9, Shell13','Graphics1, Synth9, SynthT1, Shell13')
rep('''  BEGIN IF started THEN Synth9.Sound END
  END Pump;''','''  BEGIN IF started THEN IF written & (Motor2.CurrentScene() # SYNTH) THEN SynthT1.Away END; Synth9.Sound END
  END Pump;''')
rep('VAR keys: BOOLEAN; kSeen,','VAR keys, written: BOOLEAN; kSeen,')
rep('Desk6.Start(W, H); Files14','Desk6.Start(W, H); written := Desk6.Wide() & ~Host5.Hosted(); IF written THEN SynthT1.Start(W, H) END; Files14')
rep('        ELSIF s = SYNTH THEN Piano(k)','        ELSIF (s = SYNTH) & written & ~SynthT1.Screens() THEN SynthT1.Key(k)\n        ELSIF s = SYNTH THEN Piano(k)')
rep('          ELSIF (s = BROWSER) & Nora50.Editing() THEN Nora50.Escape','          ELSIF (s = BROWSER) & Nora50.Editing() THEN Nora50.Escape\n          ELSIF (s = SYNTH) & written & SynthT1.Editing() THEN SynthT1.Escape')
rep('''      IF Synth9.Frame(Motor2.Down(), Motor2.X(), Motor2.Y()) THEN Motor2.SetScene(HOME) END''','''      IF written & ~SynthT1.Screens() THEN Go(SynthT1.Frame(Motor2.Down(), Motor2.X(), Motor2.Y())); Motor2.Shown   (* Toor7-105: the synth as texts *)
      ELSIF Synth9.Frame(Motor2.Down(), Motor2.X(), Motor2.Y()) THEN IF written THEN SynthT1.Back ELSE Motor2.SetScene(HOME) END END''')
rep('  keys := FALSE; kSeen := 0;','  keys := FALSE; written := FALSE; kSeen := 0;')
open('/home/claude/w5/pix/CubN58.Mod','w').write(c)
L=open('/home/claude/k104/pixipogo/link.txt').read().split(); L.insert(L.index('Desk6')+1,'SynthT1'); open('/home/claude/w5/pix/link.txt','w').write('\n'.join(L)+'\n')
