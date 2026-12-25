# desk102.py (called by patch102.py): Mesh8.Disk, PLACE (the disk, off), TITANIA, the desk, the update on the disk
shutil.copy(H+'102/Place1.Mod',D+P)
for f,e in ((P+'link.txt',''),('llx/PLIST.TXT','.Mod'),('llx/PLL.TXT','.ll')):
    s=open(D+f).read(); a='Portia1'+e; assert s.count(a)==1,f; open(D+f,'w').write(s.replace(a,a+('\n' if e else ' ')+'Place1'+e))
r(P+'Mesh8.Mod','  PROCEDURE Word*(s: ARRAY OF CHAR): INTEGER;','  PROCEDURE Disk*(k: INTEGER; VAR name: ARRAY OF CHAR): INTEGER; BEGIN RETURN -1 END Disk;   (* Toor7-102: disk k inside the laptop: its name, how many MB; -1 none that the kernel can read, -3 an NVMe one, -4 RAID mode *)\n  PROCEDURE Word*(s: ARRAY OF CHAR): INTEGER;')
r(P+'mesh8.s','"Mesh8.OnDisk", "Mesh8.Word"','"Mesh8.OnDisk", "Mesh8.Word", "Mesh8.Disk"')
r(P+'mesh8.s','"Mesh8.Word":                         /*','''"Mesh8.Disk":                         /* (k edi, name ptr rsi, len edx): how many MB; -1 */
	movb	$0, (%rsi)
	movq	%rsi, %r10
	movslq	%edx, %r8
	movslq	%edi, %rsi
	xorl	%edx, %edx
	movl	$14, %edi
	movl	$14, %eax
	syscall
	ret
"Mesh8.Word":                         /*''')
r(P+'Ily1.Mod','  PROCEDURE Making*(): BOOLEAN;','  PROCEDURE Busy*(): BOOLEAN; BEGIN RETURN (state = Key0) OR (state = Works) END Busy;\n  PROCEDURE Making*(): BOOLEAN;')
r(P+'Arch2.Mod','  PROCEDURE Percent*(): INTEGER;','  PROCEDURE Busy*(): BOOLEAN; BEGIN RETURN busy END Busy;\n  PROCEDURE Percent*(): INTEGER;')
# ---- the update
f=P+'Renew1.Mod'
r(f,'VER* = 101;','VER* = 102;'); r(f,'MODULE Renew1;  (* RENEW 1','MODULE Renew1;  (* Toor7-102: on the disk the Gate of the package goes to /GATE.NEW; the Gate itself puts it in its place at the next start.\n   RENEW 1')
r(f,'''~((Mesh8.OnDisk() = 1) & Begins(nm[i], 0, "efi/")) THEN Put(i) END;''','''~((Mesh8.OnDisk() = 1) & Begins(nm[i], 0, "efi/")) THEN Put(i)
          ELSIF (Mesh8.OnDisk() = 1) & Begins(nm[i], 0, "efi/boot/bootx64.efi") THEN IF ~Write(i, "/GATE.NEW") THEN IF Mesh8.Delete("/GATE.NEW") THEN END END END;''')
r(f,'  PROCEDURE Key*(k: INTEGER): INTEGER;','  PROCEDURE Working*(): BOOLEAN; BEGIN RETURN state = Works END Working;\n\n  PROCEDURE Key*(k: INTEGER): INTEGER;')
# ---- the scenes 25 DISK, 26 OFF; the actions 27, 28
f=P+'CubN58.Mod'
r(f,'MODULE CubN58;  (*','MODULE CubN58;  (* Toor7-102 (25 Dec 2026): the scenes 25 the disk, 26 off (Place1).\n  ')
r(f,'Portia1;','Portia1, Place1;'); r(f,'LOADS = 23; UPDATE = 24;','LOADS = 23; UPDATE = 24; DISK = 25; OFF = 26;')
r(f,'ELSIF scene = UPDATE THEN Renew1.Enter\n','ELSIF scene = UPDATE THEN Renew1.Enter ELSIF scene = DISK THEN Place1.Enter ELSIF scene = OFF THEN Place1.Rest\n')
r(f,'ELSIF (r >= 23) & (r <= 26) THEN Open(r - 2)   (* 23 VIOLA 24 PORTIA 25 LOADS 26 UPDATE *)','ELSIF (r >= 23) & (r <= 28) THEN Open(r - 2)   (* 23 VIOLA 24 PORTIA 25 LOADS 26 UPDATE 27 the DISK 28 OFF *)')
r(f,'Renew1.Start(W, H)\n','Renew1.Start(W, H); Place1.Start(W, H)\n')
r(f,'    ELSIF cur = UPDATE THEN r := Renew1.Frame(Motor2.Down(), x, Motor2.Y())\n','''    ELSIF cur = UPDATE THEN r := Renew1.Frame(Motor2.Down(), x, Motor2.Y())
    ELSIF cur = DISK THEN r := Place1.FrameDisk(Motor2.Down(), x, Motor2.Y())
    ELSIF cur = OFF THEN r := Place1.FrameOff(Motor2.Down(), x, Motor2.Y())
''')
r(f,'IF (now >= BOOKS) & (now <= UPDATE) THEN Tool(now)','IF (now >= BOOKS) & (now <= OFF) THEN Tool(now)')
r(f,'HUNT, VIOLA, PORTIA, LOADS, UPDATE}','HUNT, VIOLA, PORTIA, LOADS, UPDATE, DISK, OFF}')
r(f,'''        ELSIF (s = LOADS) OR (s = UPDATE) THEN''','''        ELSIF s = DISK THEN r := Place1.KeyDisk(k); IF r = -9 THEN r := 0 END
        ELSIF s = OFF THEN r := Place1.KeyOff(k); IF r = -9 THEN r := 0 END
        ELSIF (s = LOADS) OR (s = UPDATE) THEN''')
# ---- the desk: the sign for off, at the right, at the top; TITANIA: two more buttons
f=P+'Desk6.Mod'
r(f,'MODULE Desk6;  (*','MODULE Desk6;  (* Toor7-102 (25 Dec 2026): the sign for off on the desk; TITANIA has THE DISK and SWITCH OFF.\n  ')
r(f,'  PROCEDURE HomeWide(x, y: INTEGER);','''  PROCEDURE Power(cx, cy, d, c: INTEGER; under: INTEGER);   (* the sign for off: a ring, open at the top, and a stroke *)
  BEGIN OllGL6.Ring2D(cx, cy, d, d DIV 5 + 1, c); OllGL6.Rect2D(cx - d DIV 3 - 1, cy - d - 2, 2 * (d DIV 3) + 3, d, under); OllGL6.Rect2D(cx - d DIV 10 - 1, cy - d - 1, 2 * (d DIV 10) + 3, d, c)
  END Power;

  PROCEDURE HomeWide(x, y: INTEGER);''')
r(f,'''    x := Screen.Read(1); y := Screen.Read(2);
    FOR k := 0 TO NT() - 2 DO
''','''    x := Screen.Read(1); y := Screen.Read(2);
    IF ~Host5.Hosted() THEN
      IF (x >= W - 72) & (y < 72) THEN OllGL6.Circle2D(W - 40, 40, 25, surface2); Power(W - 40, 41, 12, gold, surface2); End(W - 76, 34, "SWITCH OFF", 10, muted) ELSE Power(W - 40, 41, 12, muted, bg) END
    END;
    FOR k := 0 TO NT() - 2 DO
''')
r(f,'''      ELSIF ~moved & (y0 < BAR + 10) & ~Wide() THEN r := 7   (* the status bar: the settings *)''','''      ELSIF ~moved & Wide() & (x0 >= W - 72) & (y0 < 72) & ~Host5.Hosted() THEN r := 28   (* off: Place1 *)
      ELSIF ~moved & (y0 < BAR + 10) & ~Wide() THEN r := 7   (* the status bar: the settings *)''')
r(f,'IF fRow < 5 THEN INC(fRow) END','IF fRow < 7 THEN INC(fRow) END')
r(f,'ELSIF (fRow = 5) & ~Host5.Hosted() THEN r := 26 END','ELSIF (fRow >= 5) & ~Host5.Hosted() THEN r := fRow + 21 END')
r(f,'THEN r := 26   (* a new version? Renew1 *)\n','THEN r := 26   (* a new version? Renew1 *)\n        ELSIF (y0 >= yy + 486) & (y0 < yy + 542) & ~Host5.Hosted() THEN r := 27; IF x0 >= SetW() DIV 2 THEN r := 28 END   (* the disk, off: Place1 *)\n')
r(f,'ELSIF fRow >= 4 THEN OllGL6.Round2D(rL - 2, yy + 362 + (fRow - 4) * 62, rR - rL + 4, 54, 27, gold) END;','''ELSIF (fRow = 4) OR (fRow = 5) THEN OllGL6.Round2D(rL - 2, yy + 362 + (fRow - 4) * 62, rR - rL + 4, 54, 27, gold)
    ELSIF fRow > 5 THEN n := (rR - rL - 12) DIV 2; OllGL6.Round2D(rL - 2 + (fRow - 6) * (n + 12), yy + 486, n + 4, 54, 27, gold) END;''')
r(f,'"LOOK FOR A NEW VERSION OF TOOR7", 2, gold) END;','''"LOOK FOR A NEW VERSION OF TOOR7", 2, gold);
      n := (SetW() - 60) DIV 2; OllGL6.Round2D(24, yy + 488, n, 50, 25, surface2); Centre(24 + n DIV 2, yy + 506, "THE DISK", 2, text);
      OllGL6.Round2D(36 + n, yy + 488, n, 50, 25, surface2); Centre(36 + n + n DIV 2, yy + 506, "SWITCH OFF", 2, text) END;''')
r(f,'ELSE yy := yy + 112 END;','ELSE yy := yy + 174 END;'); r(f,'"TOOR7-101"','"TOOR7-102"'); r(f,'"PIXIPOGO 53"','"PIXIPOGO 54"')
r(P+'Boot5.Mod','PIXIPOGO 53','PIXIPOGO 54',2)
r(P+'Letters1.Mod','keep, sevens: ARRAY 100 OF CHAR','keep, sevens: ARRAY 160 OF CHAR')
r(P+'Letters1.Mod','AAC AVI HLS OGG WEBM SHA IV ELF USB "','AAC AVI HLS OGG WEBM SHA IV ELF USB SATA AHCI NVME RAID BIOS ERASE "')
r(P+'Fairies5.Mod','    RbT("HERNE: THE ARROWS RUN, ENTER = AGAIN.");','''    RbT("TITANIA, THE DISK: TOOR7 ON THE DISK OF");
    RbT("THE LAPTOP, ALONE OR NEXT TO ANOTHER.");
    RbT("THE SIGN ABOVE, AT THE RIGHT, ON THE");
    RbT("DESK: SWITCH OFF OR START AGAIN.");
    RbT("HERNE: THE ARROWS RUN, ENTER = AGAIN.");''')
