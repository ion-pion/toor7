# keys.py: Keys1 of 104 -> 105: how Shift, Ctrl and Alt stood when a key was pressed
s=open('/home/claude/k104/pixipogo/Keys1.Mod').read()
def rep(a,b):
    global s; assert s.count(a)==1,(a,s.count(a)); s=s.replace(a,b)
rep('''    RETURN r
  END Take;
''','''    RETURN r
  END Take;

  PROCEDURE Held*(seen: INTEGER): INTEGER;   (* Toor7-105: 1 Shift, 2 Ctrl, 4 Alt, as they were when the key that Take gave last was pressed.
      Slot 30 = (number of the last key MOD 64) * 2^24 + three bits for each of the last 8 keys. A key that is read late (a slow frame) used to meet the Ctrl of now, not its own *)
    VAR w, k: INTEGER;
  BEGIN w := Screen.Read(30); k := (w DIV 16777216 - seen) MOD 64;
    IF (Screen.Read(10) = 1145851208) & (k < 8) THEN w := w MOD 16777216; WHILE k > 0 DO w := w DIV 8; DEC(k) END; w := w MOD 8 ELSE w := Screen.Read(5) END
    RETURN w
  END Held;
''')
open('pix/Keys1.Mod','w').write(s)
