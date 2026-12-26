MODULE Place1;  (* PLACE 1 (25 Dec 2026, Toor7-102; the word about the stick: 26 Dec, Toor7-104): where Toor7 lives, and how it stops. Pion: "we still have no installer", then "alone" (on the disk).
     The disk (from TITANIA): does Toor7 run from the stick or from the disk of the laptop, which disk the kernel can read, and a button that starts
     again straight into the installer of the Gate; the installer itself is there (Gate 1i), where the disk can be taken as a whole.
     Off (from the desk, the sign at the right, at the top; from TITANIA): switch off, start again, stay. Power1 does it in the kernel.
     Pion & Claude, 25.12.2026 *)

  IMPORT Clock, Mesh8, Load1, Arch2, Ily1, Renew1, OllGL6, Desk6, Pick1;

  CONST Stay = 0; Off = 1; Again = 2; Installer = 3;

  VAR sure: BOOLEAN; W, H, going, tGo, on, mb, room, mark, tRoom: INTEGER; name: ARRAY 60 OF CHAR;

  PROCEDURE L(x, y: INTEGER; s: ARRAY OF CHAR; w, c: INTEGER); BEGIN OllGL6.Write2D(x, y, s, w, c) END L;

  PROCEDURE AddMb(VAR s: ARRAY OF CHAR; m: INTEGER);
  BEGIN IF m >= 10240 THEN Pick1.AddN(s, (m + 512) DIV 1024); Pick1.Add(s, " GB") ELSE Pick1.AddN(s, m); Pick1.Add(s, " MB") END
  END AddMb;

  PROCEDURE Go(what: INTEGER); BEGIN going := what; tGo := Clock.Ms() END Go;

  PROCEDURE Going(): BOOLEAN;   (* the last picture, then the word for the kernel *)
    VAR s: ARRAY 60 OF CHAR; r: INTEGER;
  BEGIN
    IF going # Stay THEN
      OllGL6.Begin(Desk6.dark); IF going = Off THEN s := "SWITCHING OFF" ELSIF going = Again THEN s := "STARTING AGAIN" ELSE s := "STARTING THE INSTALLER" END;
      L((W - Pick1.Len(s) * 18) DIV 2, H DIV 2 - 20, s, 18, Desk6.Accent()); OllGL6.Show;
      IF (tGo > 0) & (Clock.Ms() - tGo > 400) THEN tGo := 0;
        IF going = Off THEN r := Mesh8.Word("off") ELSIF going = Again THEN r := Mesh8.Word("reboot") ELSE r := Mesh8.Word("installer") END;
        IF r < 0 THEN going := Stay; Desk6.Say("THE KERNEL DOES NOT ANSWER: HOLD THE POWER BUTTON") END
      END
    END
    RETURN going # Stay
  END Going;

  PROCEDURE Work(VAR s: ARRAY OF CHAR): BOOLEAN;   (* what would be cut in two; s = "" = nothing. TRUE: it must be waited for *)
    VAR wait: BOOLEAN;
  BEGIN s[0] := 0X; wait := FALSE;
    IF Renew1.Working() THEN Pick1.Copy("A NEW VERSION IS BEING INSTALLED: WAIT FOR ITS END", s); wait := TRUE
    ELSIF Ily1.Busy() THEN Pick1.Copy("VIOLA STILL WORKS ON A FILE: IT WOULD STAY AS IT WAS", s)
    ELSIF Arch2.Busy() THEN Pick1.Copy("PORTIA STILL WORKS ON A CUBE: IT WOULD NOT BE FINISHED", s)
    ELSIF Load1.Busy() THEN Pick1.Copy("A FILE STILL COMES FROM THE NET: IT GOES ON AFTER THE NEXT START", s) END
    RETURN wait
  END Work;

  (* ---------- off ---------- *)

  PROCEDURE FrameOff*(isDown: BOOLEAN; x, y: INTEGER): INTEGER;
    VAR r, w, yy, k: INTEGER; s: ARRAY 100 OF CHAR; wait: BOOLEAN;
  BEGIN r := 0;
    IF ~Going() THEN
      Pick1.Hand(isDown, x, y); IF Pick1.Home() THEN r := -1 END;
      OllGL6.Begin(Desk6.bg); w := 560; IF w > W - 40 THEN w := W - 40 END; x := (W - w) DIV 2; yy := H DIV 2 - 190; IF yy < 100 THEN yy := 100 END;
      OllGL6.Round2D(x, yy, w, 316, 22, Desk6.surface); wait := Work(s); x := x + 40; w := w - 80;
      IF s[0] # 0X THEN k := Pick1.Para(x, yy + 24, w, s, 10, Desk6.Accent()) ELSE k := Pick1.Para(x, yy + 24, w, "WHAT YOU WROTE AND SAVED IS KEPT ALREADY.", 10, Desk6.muted) END;
      IF wait THEN k := 2 ELSE k := ORD(mark = 0) END;
      IF Pick1.Button(x, yy + 90, w, "SWITCH OFF", k) THEN Go(Off) END;
      IF wait THEN k := 2 ELSE k := ORD(mark = 1) END;
      IF Pick1.Button(x, yy + 152, w, "START AGAIN", k) THEN Go(Again) END;
      IF Pick1.Button(x, yy + 230, w, "STAY", ORD(mark = 2)) THEN r := -1 END;
      Desk6.Header("GOOD NIGHT", "SWITCH OFF OR START AGAIN"); Desk6.Bottom; Desk6.Hints("UP DOWN CHOOSE   ENTER DOES IT", "ESC: STAY"); OllGL6.Show
    END
    RETURN r
  END FrameOff;

  PROCEDURE KeyOff*(k: INTEGER): INTEGER;
    VAR r: INTEGER; s: ARRAY 100 OF CHAR; wait: BOOLEAN;
  BEGIN r := 0;
    IF going # Stay THEN
    ELSIF k = 1019 THEN IF mark > 0 THEN DEC(mark) END ELSIF k = 1020 THEN IF mark < 2 THEN INC(mark) END
    ELSIF k = Pick1.ENTER THEN wait := Work(s); IF mark = 2 THEN r := -1 ELSIF ~wait THEN IF mark = 0 THEN Go(Off) ELSE Go(Again) END END
    ELSIF k = Pick1.ESC THEN r := -1 ELSE r := -9 END
    RETURN r
  END KeyOff;

  (* ---------- the disk ---------- *)

  PROCEDURE Point(x, y, w: INTEGER; s: ARRAY OF CHAR): INTEGER;
  BEGIN OllGL6.Circle2D(x + 6, y + 8, 3, Desk6.Accent()); RETURN Pick1.Para(x + 22, y, w - 22, s, 10, Desk6.text) + 6
  END Point;

  PROCEDURE FrameDisk*(isDown: BOOLEAN; x, y: INTEGER): INTEGER;
    VAR r, w, yy, k: INTEGER; s: ARRAY 200 OF CHAR; wait: BOOLEAN;
  BEGIN r := 0;
    IF ~Going() THEN
      Pick1.Hand(isDown, x, y); IF Pick1.Home() THEN r := -1 END; IF Clock.Ms() - tRoom > 1000 THEN tRoom := Clock.Ms(); k := Mesh8.Room(); sure := k = room; room := k END;
      OllGL6.Begin(Desk6.bg); w := W - 56; IF w > 1000 THEN w := 1000 END; x := (W - w) DIV 2; yy := 108; OllGL6.Round2D(x, yy, w, H - 92 - yy, 18, Desk6.surface); x := x + 32; w := w - 64; yy := yy + 26;
      IF on = 1 THEN s := "THIS TOOR7 LIVES ON THE DISK OF THE LAPTOP" ELSE s := "THIS TOOR7 RUNS FROM THE STICK" END; L(x, yy, s, 15, Desk6.Accent()); yy := yy + 40;
      IF room >= 0 THEN s[0] := 0X; AddMb(s, room DIV 1024); Pick1.Add(s, " FREE"); IF ~sure & (on = 1) THEN Pick1.Add(s, ", STILL COUNTING") END; L(x, yy, s, 11, Desk6.muted); yy := yy + 30 END;
      IF mb > 0 THEN s := "THE DISK INSIDE: "; AddMb(s, mb); L(x, yy, s, 11, Desk6.text); Pick1.Name2D(x + Pick1.Len(s) * 11 + 22, yy, name, 11, 40, Desk6.muted) 
      ELSIF mb = -3 THEN L(x, yy, "THE DISK INSIDE IS AN NVME ONE: TOOR7 CANNOT READ IT YET", 11, Desk6.red) ELSIF mb = -4 THEN L(x, yy, "THE DISKS ARE IN RAID MODE: SET SATA TO AHCI IN THE BIOS", 11, Desk6.red)
      ELSE L(x, yy, "NO DISK INSIDE THAT TOOR7 CAN READ (SATA, AHCI)", 11, Desk6.red) END;
      yy := yy + 34; OllGL6.Rect2D(x, yy, w, 1, Desk6.edge); yy := yy + 20;
      IF on = 1 THEN
        yy := Point(x, yy, w, "THE STICK IS NOT NEEDED ANY MORE. KEEP IT ALL THE SAME: IT STARTS THE LAPTOP IF SOMETHING HAPPENS TO THE DISK.");
        yy := Point(x, yy, w, "NEW VERSIONS COME FROM GITHUB: THE BUTTON IN TITANIA. OR FROM A NEWER STICK: THE KEY I IN ITS MENU.");
        yy := Point(x, yy, w, "FILES FROM THE PHONE: TOOR7.LOCAL/FILES, STRAIGHT ONTO THIS DISK.")
      ELSE
        yy := Point(x, yy, w, "ALONE: TOOR7 TAKES THE WHOLE DISK AND STARTS BY ITSELF, WITHOUT THE STICK. EVERYTHING ON THE DISK IS ERASED, THE OTHER SYSTEM TOO.");
        yy := Point(x, yy, w, "NEXT TO THE OTHER SYSTEM: ONE FOLDER ON THE SMALL PARTITION THE LAPTOP STARTS FROM. NOTHING IS DELETED, BUT THERE IS LITTLE ROOM.");
        yy := Point(x, yy, w, "YOU CHOOSE THERE, WITH THE KEYS. THE INSTALLER SHOWS WHAT IS ON THE DISK, AND NOTHING CHANGES UNTIL YOU SAY YES (FOR THE WHOLE DISK, UNTIL YOU WRITE ERASE).");
        yy := Point(x, yy, w, "YOUR MUSIC, PICTURES, FILMS, BOOKS AND SHARED FILES ON THE STICK GO TOO.");
        yy := Point(x, yy, w, "THE LAPTOP STARTS AGAIN, FROM THE STICK. IF ANOTHER SYSTEM COMES INSTEAD: ONCE MORE, WITH ESC (OR F12) AT ITS FIRST PICTURE, AND CHOOSE THE STICK. THE INSTALLER WAITS THERE FOR AN HOUR.");
        yy := yy + 12; wait := Work(s);
        IF wait THEN L(x, yy + 14, s, 10, Desk6.Accent()) ELSIF Pick1.Button(x, yy, 360, "START THE INSTALLER", ORD(mb > 0)) THEN Go(Installer) END;
        IF Pick1.Button(x + 380, yy, 180, "NOT NOW", 0) THEN r := 7 END
      END;
      Desk6.Header("TITANIA", "THE DISK OF THE LAPTOP"); Desk6.Bottom; IF on = 1 THEN Desk6.Hints("", "ESC: BACK") ELSE Desk6.Hints("ENTER: THE INSTALLER", "ESC: BACK") END; OllGL6.Show
    END
    RETURN r
  END FrameDisk;

  PROCEDURE KeyDisk*(k: INTEGER): INTEGER;
    VAR r: INTEGER; s: ARRAY 100 OF CHAR;
  BEGIN r := 0;
    IF going # Stay THEN ELSIF k = Pick1.ENTER THEN IF (on # 1) & (mb > 0) & ~Work(s) THEN Go(Installer) END ELSIF k = Pick1.ESC THEN r := 7 ELSE r := -9 END
    RETURN r
  END KeyDisk;

  PROCEDURE Enter*; BEGIN Pick1.Enter; sure := FALSE; mark := 0; on := Mesh8.OnDisk(); mb := Mesh8.Disk(0, name); room := Mesh8.Room(); tRoom := Clock.Ms() END Enter;
  PROCEDURE Rest*; BEGIN Pick1.Enter; mark := 0 END Rest;
  PROCEDURE Start*(w, h: INTEGER); BEGIN W := w; H := h END Start;

BEGIN sure := FALSE; W := 1; H := 1; going := Stay; tGo := 0; on := 0; mb := -1; room := -1; mark := 0; tRoom := 0; name[0] := 0X
END Place1.
