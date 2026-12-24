MODULE KitStick9;  (* KIT STICK 9 (24 dec 2026): face aplicatia Stick 9, in Byz7 (Stick 8 ramane cum e).
     In Download: KitStick9.Mod, Stick9.Mod si ecran-stick1.dex (fereastra stickului, o ai de la Stick 1, 7 si 8).
     1. tine minte fereastra care e acum in unelte, apoi pune Stick9.Mod in casa lui Byz7 si fereastra stickului in unelte;
     2. OLL2.Apk Stick9.Mod Stick9: aplicatia noua;
     3. pune la loc fereastra de dinainte.
     Pion & Claude, 24.12.2026 *)

  IMPORT Out, Nucleu, Dosar, Param;

  VAR ok: BOOLEAN; r: INTEGER;

BEGIN
  Out.String("KitStick9: aplicatia Stick 9 (stie de Poarta)"); Out.Ln;
  ok := Dosar.Schimba("~");
  r := Nucleu.Sh("cd /sdcard/Download && ls Stick9.Mod ecran-stick1.dex >/dev/null && cp -f $EULA_UNELTE/ecran.dex ~/ecran-inainte.dex && cp -f Stick9.Mod ~/");
  IF r = 0 THEN r := Nucleu.Sh("cp -f /sdcard/Download/ecran-stick1.dex $EULA_UNELTE/ecran.dex && echo '1/3 fereastra stickului pusa'") END;
  IF r # 0 THEN Out.String("lipseste ceva din Download: Stick9.Mod sau ecran-stick1.dex"); Out.Ln
  ELSE
    Out.String("2/3 fac aplicatia:"); Out.Ln;
    Param.Seteaza("Stick9.Mod Stick9");
    r := Nucleu.Cheama("OLL2", "Apk");
    IF r # 0 THEN Out.String("OLL2.Apk a raspuns "); Out.Int(r, 0); Out.String(": trimite-i lui Claude ce scrie mai sus"); Out.Ln END;
    r := Nucleu.Sh("cp -f ~/ecran-inainte.dex $EULA_UNELTE/ecran.dex && echo '3/3 fereastra de dinainte pusa la loc'")
  END
END KitStick9.
