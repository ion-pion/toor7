MODULE Plat7;  (* PLAT 7, ANDROID EDITION (16 dec 2026, Toor7 A5; was Droid1 in A1-A4: one name for every platform, so Kern7A, Srv7A
     and Pan7A are the same files on the phone and on Fedora).
   DROID 1 (16 dec 2026, Toor7 A1): Toor7's platform module for Android.
     Pion's idea for a Toor7 that runs everywhere: one module per platform, switched on when the platform is found.
     On the laptop the platform is the kernel itself (Kernel1 + kernel.S on x86-64, bare metal). Here, on the phone,
     Toor7 is hosted: Android gives the window, the touches, the sound and the files through Byz7's window
     (Screen, File, Clock), and this module says what the platform is and what it can do.
     Everything above it (Kern7A, Pan7A, Pixipogo) does not know whether it sits on metal or on Android.
     Pion & Claude, 16.12.2026 *)
  IMPORT Clock, Host5;

  CONST
    Metal* = 0; Android* = 1;      (* the platforms Toor7 knows *)

  VAR t0: INTEGER;

  PROCEDURE Copy(s: ARRAY OF CHAR; VAR d: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) & (i < LEN(d) - 1) DO d[i] := s[i]; INC(i) END; d[i] := 0X
  END Copy;


  PROCEDURE Version*(VAR s: ARRAY OF CHAR); BEGIN Copy("A5", s) END Version;   (* the edition of Toor7 hosted here *)
  PROCEDURE Module*(VAR s: ARRAY OF CHAR); BEGIN Copy("PLAT7 ANDROID", s) END Module;
  PROCEDURE Host*(VAR s: ARRAY OF CHAR); BEGIN Copy("ANDROID", s) END Host;
  PROCEDURE Me*(VAR s: ARRAY OF CHAR); BEGIN Copy("THIS PHONE", s) END Me;
  PROCEDURE Machine*(VAR s: ARRAY OF CHAR); BEGIN Copy("Toor7 A5 (phone)", s) END Machine;

  PROCEDURE Kind*(): INTEGER;   (* this module is the Android one *)
  BEGIN RETURN Android
  END Kind;

  PROCEDURE Name*(VAR s: ARRAY OF CHAR);   (* "ANDROID 14" as the window tells it; "ANDROID" until it answers *)
    VAR t: ARRAY 40 OF CHAR;
  BEGIN
    IF Host5.Hosted() THEN Host5.System(t); Copy(t, s) ELSE Copy("ANDROID", s) END
  END Name;

  PROCEDURE Cpu*(VAR s: ARRAY OF CHAR);
  BEGIN Copy("ARM64 (AARCH64)", s)
  END Cpu;

  PROCEDURE Model*(VAR s: ARRAY OF CHAR);
    VAR t: ARRAY 40 OF CHAR;
  BEGIN
    IF Host5.Hosted() THEN Host5.Model(t); Copy(t, s) ELSE Copy("PHONE", s) END
  END Model;

  PROCEDURE Uptime*(): INTEGER;   (* ms since Toor7 started on this phone *)
  BEGIN RETURN Clock.Ms() - t0
  END Uptime;

  PROCEDURE Battery*(): INTEGER;   (* percent; -1 = not known *)
  BEGIN RETURN Host5.Battery()
  END Battery;

  PROCEDURE Charging*(): BOOLEAN;
  BEGIN RETURN Host5.Charging()
  END Charging;

  PROCEDURE HasNet*(): BOOLEAN;   (* the mesh (layer z = 5) has no net yet on Android *)
  BEGIN RETURN FALSE
  END HasNet;

BEGIN t0 := Clock.Ms()
END Plat7.
