# patch105.py DIR: the sources of Toor7-104 in DIR -> Toor7-105 (Nora in lavender with tabs, the synth written as texts, the keys that are held, a patient stick); the new modules: 105/pixipogo
import sys,os,shutil
D=sys.argv[1]+'/'; K=os.path.dirname(os.path.abspath(__file__))+'/105/pixipogo/'
def ed(f,rs):
    s=open(D+f).read()
    for a,b in rs: assert s.count(a)==1,(f,a[:90],s.count(a)); s=s.replace(a,b)
    open(D+f,'w').write(s)
for f in sorted(os.listdir(K)): shutil.copy(K+f,D+'pixipogo/')
for f,e in (('pixipogo/link.txt',''),('llx/PLIST.TXT','.Mod'),('llx/PLL.TXT','.ll')):
    t=open(D+f).read(); s=t.split(); s.insert(s.index('Desk6'+e)+1,'SynthT1'+e); open(D+f,'w').write(('\n' if '\n' in t.strip() else ' ').join(s)+'\n')
ed('Kernel1.Mod',[('RS("Toor7-104 kernel - assembly + Oberon")','RS("Toor7-105 kernel - assembly + Oberon")')])
ed('pixipogo/Desk6.Mod',[('"TOOR7-104") END;','"TOOR7-105") END;'),('"PIXIPOGO 56"','"PIXIPOGO 57"')])
s=open(D+'pixipogo/Boot5.Mod').read(); assert s.count('PIXIPOGO 56')==2; open(D+'pixipogo/Boot5.Mod','w').write(s.replace('PIXIPOGO 56','PIXIPOGO 57'))
ed('pixipogo/Renew1.Mod',[('VER* = 104;','VER* = 105;')])
# the keys that are held (for the piano of the synth)
ed('Keyboard1.Mod',[
('  VAR\n    low, up: ARRAY 58 OF INTEGER;','  VAR\n    held: ARRAY 4 OF INTEGER; beat, modq: INTEGER;   (* Toor7-105: which keys are down now, 24 scan codes in each; how many times it was told *)\n    low, up: ARRAY 58 OF INTEGER;'),
('  PROCEDURE Keys;\n','''  PROCEDURE Mark(k: INTEGER; down: BOOLEAN);   (* key k (scan code of set 1, without E0) goes down or up *)
    VAR b, w: INTEGER; was: BOOLEAN;
  BEGIN
    IF k < 96 THEN w := k DIV 24; b := LSL(1, k MOD 24); was := ODD(held[w] DIV b); IF down & ~was THEN held[w] := held[w] + b ELSIF ~down & was THEN held[w] := held[w] - b END END
  END Mark;

  PROCEDURE Keys;
'''),
('  BEGIN n := In(16) + 1; Put(15, code); Put(QBASE + n MOD QLEN, code); Put(31, QSIGN); Put(16, n);\n','''  BEGIN n := In(16) + 1; modq := (modq MOD 2097152) * 8 + Mods(); Put(15, code); Put(QBASE + n MOD QLEN, code); Put(31, QSIGN); Put(16, n);
'''),
('  PROCEDURE Key(code: INTEGER);\n','''  PROCEDURE Mods(): INTEGER;   (* what is held down: 1 Shift, 2 Ctrl, 4 Alt *)
    VAR m: INTEGER;
  BEGIN m := 0; IF shift THEN m := 1 END; IF ctrl THEN m := m + 2 END; IF alt THEN m := m + 4 END; RETURN m
  END Mods;

  PROCEDURE Key(code: INTEGER);
'''),
('    code := 0; IF shift THEN code := 1 END; IF ctrl THEN code := code + 2 END; IF alt THEN code := code + 4 END; SYSTEM.PUT32(dst + 20, code);\n','    SYSTEM.PUT32(dst + 20, Mods());\n'),
('''      SYSTEM.PUT32(dst + 64, c)
    END
''','''      SYSTEM.PUT32(dst + 64, c)
    END;
    SYSTEM.PUT32(dst + 120, SYSTEM.GET32(dst + 64) MOD 64 * 16777216 + modq)   (* Toor7-105: slot 30, Shift, Ctrl and Alt as they were at each of the last 8 keys (Keys1.Held) *)
'''),
('        k := c MOD 128; x := e0; e0 := FALSE;\n','        k := c MOD 128; x := e0; e0 := FALSE; IF ~x THEN Mark(k, c < 128) END;\n'),
('ELSIF c < 128 THEN   (* a press; releases do not matter *)','ELSIF c < 128 THEN   (* a press; a release only matters for Mark *)'),
('    SYSTEM.PUT32(dst + 124, QSIGN);   (* Toor7-90','''    SYSTEM.PUT32(dst + 40, 1145851208); INC(beat); SYSTEM.PUT32(dst + 44, beat); FOR c := 0 TO 3 DO SYSTEM.PUT32(dst + 104 + 4 * c, held[c]) END;   (* Toor7-105: slot 10 "HELD", 11 goes on while the program is shown, 26 .. 29 the keys that are down *)
    SYSTEM.PUT32(dst + 124, QSIGN);   (* Toor7-90'''),
])
s=open(D+'Keyboard1.Mod').read(); assert s.count('\nBEGIN\n')==1; open(D+'Keyboard1.Mod','w').write(s.replace('\nBEGIN\n','\nBEGIN\n    held[0] := 0; held[1] := 0; held[2] := 0; held[3] := 0; beat := 0; modq := 0;\n'))
# a stick that needs some seconds to write
ed('Fat9.Mod',[
('    err*: BOOLEAN;  ','    patience: INTEGER;     (* Toor7-105: how many ms we wait for an answer. A cheap stick sometimes stops for some seconds while it writes: "from now on I only read" came too early *)\n    err*: BOOLEAN;  '),
('(* the type of the next event, -1 if nothing comes in 2 seconds *)','(* the type of the next event, -1 if nothing comes in time *)'),
('WHILE (kind < 0) & (Clock.Ms() - t0 < 2000) DO','WHILE (kind < 0) & (Clock.Ms() - t0 < patience) DO'),
('''    REPEAT t := Event() UNTIL (t = 32) OR (t < 0);
    IF t < 0 THEN r := -1 ELSE r := Bits(evS, 24, 8) END
    RETURN r
  END Bulk;''','''    IF mounted & ~tired THEN patience := 20000 END;
    REPEAT t := Event() UNTIL (t = 32) OR (t < 0);
    patience := 2000; IF t < 0 THEN r := -1 ELSE r := Bits(evS, 24, 8) END; tired := (r # 1) & (r # 13)   (* once it failed, the next tries are short again *)
    RETURN r
  END Bulk;'''),
('  mounted := FALSE; onDisk := FALSE; err := FALSE; closedOk := TRUE; m := 0;','  patience := 2000; tired := FALSE; mounted := FALSE; onDisk := FALSE; err := FALSE; closedOk := TRUE; m := 0;'),
])
s=open(D+'Fat9.Mod').read(); s=s.replace('    patience: INTEGER;     (* Toor7-105','    tired: BOOLEAN; patience: INTEGER;     (* Toor7-105',1); open(D+'Fat9.Mod','w').write(s)
# full is said only when it is full
ed('pixipogo/Load1.Mod',[
('    url: ARRAY NQ, 1400 OF CHAR;','    lost: ARRAY 160 OF CHAR;\n    url: ARRAY NQ, 1400 OF CHAR;'),
('  PROCEDURE End(st: INTEGER; w: ARRAY OF CHAR);','''  PROCEDURE Lost(VAR w: ARRAY OF CHAR);   (* Toor7-105: why a piece could not be kept; "full" was said even when there was room *)
    VAR k: INTEGER;
  BEGIN k := Mesh8.Room();
    IF (k >= 0) & (k < 2048) THEN IF Mesh8.OnDisk() = 1 THEN Copy("THE DISK IS FULL", w) ELSE Copy("THE STICK IS FULL", w) END
    ELSIF Mesh8.OnDisk() = 1 THEN Copy("THE DISK DID NOT TAKE A PIECE: START TOOR7 AGAIN, IT GOES ON FROM THERE", w)
    ELSE Copy("THE STICK DID NOT TAKE A PIECE: START TOOR7 AGAIN, IT GOES ON FROM THERE", w) END
  END Lost;

  PROCEDURE End(st: INTEGER; w: ARRAY OF CHAR);'''),
('IF ~Spill() THEN End(Failed, "THE STICK IS FULL") END END','IF ~Spill() THEN Lost(lost); End(Failed, lost) END END'),
('    IF ~Spill() THEN End(Failed, "THE STICK IS FULL")','    IF ~Spill() THEN Lost(lost); End(Failed, lost)'),
])
ed('pixipogo/Renew1.Mod',[('Fail("THE STICK IS FULL: ", p) ELSE Fail("THE STICK DID NOT KEEP ", p) END','IF Mesh8.OnDisk() = 1 THEN Fail("THE DISK IS FULL: ", p) ELSE Fail("THE STICK IS FULL: ", p) END ELSE Fail("IT COULD NOT BE WRITTEN: START TOOR7 AGAIN AND TRY ONCE MORE. ", p) END')])
