# patch102.py DIR: the sources of Toor7-101 -> Toor7-102: the installer for the whole disk (Gate 1i), switching off, the disk in TITANIA
import sys,os,shutil,re
D=sys.argv[1]+'/'; P='pixipogo/'; H=os.path.dirname(os.path.abspath(__file__))+'/'
def r(f,a,b,n=1):
    s=open(D+f).read(); assert s.count(a)==n,(f,a[:90],s.count(a)); open(D+f,'w').write(s.replace(a,b))
r('kernel.S','"Toor7-101: no C','"Toor7-102: no C'); r('Kernel1.Mod','RS("Toor7-101 kernel - assembly','RS("Toor7-102 kernel - assembly')
# ---- the Gate
for f in ('Gate1h.Mod','bg1h.sh','uefi7.s'): os.remove(D+'gate/'+f)
for f in ('Gate1i.Mod','bg1i.sh','uefi8.s','Uefi.Mod'): shutil.copy(H+'102/gate/'+f,D+'gate/')
for f in os.listdir(D+'gate'):
    if f.startswith('GATE1h'): os.remove(D+'gate/'+f)
# ---- the kernel: switching off
shutil.copy(H+'102/Power1.Mod',D); s=open(D+'link.txt').read().split(); s.insert(s.index('Update1'),'Power1'); open(D+'link.txt','w').write(' '.join(s)+'\n')
r('KRuntime.Mod','END KRuntime.','  PROCEDURE Acpi*(): INTEGER; BEGIN RETURN 0 END Acpi;   (* where the tables of the board begin (the Gate says it, since 1i); 0 = not known *)\nEND KRuntime.')
r('kernel.S','"KRuntime.Flags", "KRuntime.Reboot"','"KRuntime.Flags", "KRuntime.Reboot", "KRuntime.Acpi"')
r('kernel.S','"KRuntime.Reboot":  ','''"KRuntime.Acpi":                       /* the record of the Gate, +48 (64 bits): the ACPI tables; 0 = above 4 GB, or another loader */
	xorl	%eax, %eax
	cmpl	$0x50373750, mb_semn(%rip)
	jne	1f
	movq	mb_info(%rip), %rcx
	cmpl	$0, 52(%rcx)
	jne	1f
	movl	48(%rcx), %eax
1:	ret
"KRuntime.Reboot":  ''')
s=open(D+'Update1.Mod').read(); i=s.index('IMPORT'); j=s.index('KRuntime',i); s=s[:j]+'Power1, '+s[j:]; open(D+'Update1.Mod','w').write(s)
r('Update1.Mod','    onTrial, rebooting, initStopped: BOOLEAN;','    off: BOOLEAN;   (* Toor7-102: not again, but off *)\n    onTrial, rebooting, initStopped: BOOLEAN;')
r('Update1.Mod','  PROCEDURE AskReboot*; BEGIN rebooting := TRUE; tReboot := Sched1.Ticks() END AskReboot;','  PROCEDURE AskReboot*; BEGIN off := FALSE; rebooting := TRUE; tReboot := Sched1.Ticks() END AskReboot;\n  PROCEDURE AskOff*; BEGIN off := TRUE; rebooting := TRUE; tReboot := Sched1.Ticks() END AskOff;')
r('Update1.Mod','THEN Say("rebooting..."); KRuntime.Reboot END;','THEN IF off THEN Say("switching off..."); Power1.Off ELSE Say("rebooting...") END; KRuntime.Reboot END;')
s=open(D+'Kernel1.Mod').read(); i=s.index('IMPORT'); j=s.index('Update1',i); s=s[:j]+'Power1, '+s[j:]; open(D+'Kernel1.Mod','w').write(s)
r('Kernel1.Mod','    ELSIF Same(w, "reboot") THEN R0; RS("rebooting..."); Note; Update1.AskReboot\n','''    ELSIF Same(w, "reboot") THEN R0; RS("rebooting..."); Note; Update1.AskReboot
    ELSIF Same(w, "off") THEN R0; RS("switching off..."); Note; Update1.AskOff
    ELSIF Same(w, "installer") THEN
      R0; IF Files2.OnDisk() THEN RS("this Toor7 is on the disk already"); Note ELSIF Power1.Tell("install") THEN RS("starting again, into the installer of the Gate..."); Note; Update1.AskReboot ELSE RS("I cannot write on the stick"); Note END
''')
s=open(D+'Kernel1.Mod').read(); m=re.search(r'IMPORT([^;]*);',s).group(1); 
if 'Files2' not in m: i=s.index('IMPORT'); j=s.index('Fat9',i); s=s[:j]+'Files2, '+s[j:]; open(D+'Kernel1.Mod','w').write(s)
r('Kernel1.Mod','clear  updates  update NAME  reboot"','clear  updates  update NAME  reboot  off"')
r('Kernel1.Mod','RS("back NAME (old fairy) | back kernel | reboot | phone: http://IP/update"); Note;','RS("back NAME (old fairy) | back kernel | reboot | off | installer (Toor7 on the disk) | phone: http://IP/update"); Note;')
r('Kernel1.Mod','    Watch1.Turn; Sched1.Clean;','    IF Sched1.Ticks() > 12000 THEN Sched1.Lock; Files2.Idle; Sched1.Unlock END;   (* Toor7-102: how much room there is, counted little by little *)\n    Watch1.Turn; Sched1.Clean;')
r('Disk1.Mod','BEGIN n := 0; cur := -1; lo := 0; hi := 0\nEND Disk1.','''  PROCEDURE Rest*(): BOOLEAN;   (* Toor7-102: the power goes: everything onto the plates, then the heads to their place (STANDBY IMMEDIATE) *)
  BEGIN RETURN Flush() & Do(cur, 0E0H, 0, 0, 0, FALSE)
  END Rest;

BEGIN n := 0; cur := -1; lo := 0; hi := 0
END Disk1.''')
r('Disk1.Mod','    cur: INTEGER;  ','    cur*: INTEGER; ')
# ---- the file system: large disks
f='Fat9.Mod'
r(f,'MODULE Fat9;  (* FAT 9 (23 dec 2026, Toor7-91)','''MODULE Fat9;  (* Toor7-102 (25 dec 2026): whole disks. The free room of a large disk is counted little by little (Idle), and Room answers with what it has
     seen as soon as that is 2 GB; where the free clusters begin is kept in FSInfo, so that after a start nobody looks through what is full.
   FAT 9 (23 dec 2026, Toor7-91)''')
r(f,'fcur, dirb, runb, ent, csize, fsinfo, next: INTEGER;','fcur, dirb, runb, ent, csize, fsinfo, next: INTEGER;\n    hinted, cntAt, cntFree: INTEGER;   (* the hint in FSInfo; the counting: how many sectors of the FAT were seen, how many free clusters were in them *)')
r(f,'SYSTEM.PUT32(fsec + 488, -1); SYSTEM.PUT32(fsec + 492, -1); Wr(','SYSTEM.PUT32(fsec + 488, -1); SYSTEM.PUT32(fsec + 492, next); hinted := next; Wr(')
r(f,'''        IF (old MOD 10000000H = 0) & (v # 0) THEN DEC(freeCl) ELSIF (old MOD 10000000H # 0) & (v = 0) THEN INC(freeCl) END
      END;''','''        IF (old MOD 10000000H = 0) & (v # 0) THEN DEC(freeCl) ELSIF (old MOD 10000000H # 0) & (v = 0) THEN INC(freeCl) END
      ELSIF c DIV 128 < cntAt THEN
        IF (old MOD 10000000H = 0) & (v # 0) THEN DEC(cntFree) ELSIF (old MOD 10000000H # 0) & (v = 0) THEN INC(cntFree) END
      END;''')
r(f,'  PROCEDURE FreeCluster(): INTEGER;','''  PROCEDURE Hint;   (* where to look first after the next start; only a hint, every FAT driver looks for itself *)
  BEGIN
    IF fsWritten & ~err & (ABS(next - hinted) >= 256) THEN
      Rd(part + fsinfo, 1, fsec); IF ~err & (SYSTEM.GET32(fsec) = 41615252H) THEN SYSTEM.PUT32(fsec + 492, next); Wr(part + fsinfo, 1, fsec) END; hinted := next
    END
  END Hint;

  PROCEDURE FreeCluster(): INTEGER;''')
s=open(D+f).read(); i=s.index('  PROCEDURE Close*(h: INTEGER);'); j=s.index('  END Close;',i); c=s[i:j]
assert c.count('FlushFat; IF onDisk')==1 and c.count('ok := CloseEnd(h); IF onDisk')==1
c=c.replace('FlushFat; IF onDisk','FlushFat; Hint; IF onDisk').replace('ok := CloseEnd(h); IF onDisk','ok := CloseEnd(h); Hint; IF onDisk'); s=s[:i]+c+s[j:]
i=s.index('  PROCEDURE Room*(): INTEGER;'); j=s.index('  PROCEDURE Seek*(h, p',i)
s=s[:i]+'''  PROCEDURE CountMore;   (* 64 sectors of the FAT *)
    VAR k, i, c, max: INTEGER;
  BEGIN
    FlushFat; k := fsz - cntAt; IF k > 64 THEN k := 64 END; Rd(fat0 + cntAt, k, runb); c := cntAt * 128; max := maxc;
    FOR i := 0 TO k * 128 - 1 DO IF (c + i >= 2) & (c + i < max) THEN IF SYSTEM.GET32(runb + i * 4) MOD 10000000H = 0 THEN INC(cntFree) END END END;
    cntAt := cntAt + k; IF err THEN freeCl := 0 ELSIF (cntAt >= fsz) OR (cntAt * 128 >= max) THEN freeCl := cntFree END
  END CountMore;

  PROCEDURE Kb(c: INTEGER): INTEGER;   (* clusters -> KB *)
    VAR l: INTEGER;
  BEGIN IF csize >= 1024 THEN l := c * (csize DIV 1024) ELSE l := c DIV 2 END
    RETURN l
  END Kb;

  PROCEDURE Room*(): INTEGER;   (* how much is free, in KB; counted once, then kept. On a large disk that is still being counted: at least so much *)
    VAR l: INTEGER;
  BEGIN l := 0;
    IF mounted THEN
      WHILE (freeCl < 0) & (Kb(cntFree) < 2097152) DO CountMore END;
      IF freeCl >= 0 THEN l := Kb(freeCl) ELSE l := Kb(cntFree) END
    END
    RETURN l
  END Room;

  PROCEDURE Idle*;   (* now and then, when nothing else is to be done *)
  BEGIN IF mounted & ~err & (freeCl < 0) THEN CountMore; IF onDisk & (freeCl < 0) THEN CountMore END END
  END Idle;

'''+s[j:]
a='''        ok := (fatRoot >= 2) & (fatRoot < maxc)
      END
    END;
'''; assert s.count(a)==1
s=s.replace(a,'''        ok := (fatRoot >= 2) & (fatRoot < maxc)
      END;
      IF ok THEN Rd(p + fsinfo, 1, fsec); IF SYSTEM.GET32(fsec) = 41615252H THEN h := SYSTEM.GET32(fsec + 492); IF (h >= 3) & (h < maxc) THEN next := h END END END
    END;
    hinted := next; cntAt := 0; cntFree := 0;
''')
a='  PROCEDURE Disks*;   (* the word "disk"'; assert s.count(a)==1
s=s.replace(a,'''  PROCEDURE DiskAt*(k: INTEGER; VAR name: ARRAY OF CHAR): INTEGER;   (* Toor7-102: disk k inside the laptop: its name, how many MB; -1 none, -3 none, but there is an NVMe one, -4 they are in RAID mode *)
    VAR r, i: INTEGER;
  BEGIN r := -1; name[0] := 0X;
    IF onDisk THEN IF k = 0 THEN k := Disk1.cur ELSE k := ND END ELSIF k = 0 THEN IF m = 0 THEN Memory END; Disk1.Start(m + 5C000H) END;
    IF (k >= 0) & (k < Disk1.n) THEN r := Disk1.size[k] DIV 2048; i := 0; WHILE (i < LEN(name) - 1) & (Disk1.model[k][i] # 0X) DO name[i] := Disk1.model[k][i]; INC(i) END; name[i] := 0X
    ELSIF (k = 0) & (Disk1.other = 0108H) THEN r := -3 ELSIF (k = 0) & (Disk1.other = 0104H) THEN r := -4 END;
    IF ~onDisk THEN Disk1.Use(-1) END
    RETURN r
  END DiskAt;

'''+a).replace('ELSE k := ND END ELSIF k = 0','ELSE k := Disk1.ND END ELSIF k = 0')
open(D+f,'w').write(s)
r('Files2.Mod','  PROCEDURE OnDisk*(): BOOLEAN;','  PROCEDURE Idle*; BEGIN IF stick THEN Fat9.Idle END END Idle;   (* Toor7-102: the room is counted little by little *)\n\n  PROCEDURE OnDisk*(): BOOLEAN;')
r('Call1.Mod','    ELSIF (kind = 2) OR (kind = 3) THEN\n      f := Own(a);','''    ELSIF kind = 14 THEN   (* Toor7-102: disk a inside the laptop: its name to c (at most d bytes); how many MB, or below 0 (Fat9.DiskAt) *)
      Sched1.Lock; r := Fat9.DiskAt(a, e); Sched1.Unlock; i := 0; WHILE e[i] # 0X DO INC(i) END;
      IF Valid(m, 3, c, i + 1) & (i + 1 <= d) THEN KSpace.ToProgram(c, SYSTEM.ADR(e[0]), i + 1) END
    ELSIF (kind = 2) OR (kind = 3) THEN
      f := Own(a);''')
s=open(D+'Call1.Mod').read(); i=s.index('IMPORT'); j=s.index('Files2',i); s=s[:j]+'Fat9, '+s[j:]; open(D+'Call1.Mod','w').write(s)
exec(open(H+'desk102.py').read())
