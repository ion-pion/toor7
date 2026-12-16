MODULE KitOll4;  (* KIT OLL4 (16 Dec 2026): OLLX 14, the shared compiler, with Net.ListenAll(port) (every network, not only 127.0.0.1) and Net.Ready(s or c) (1 = Accept or Read will not wait): an app can be a server and keep its screen. Same steps as KitOll3b. In Byz7, one line:
       ruleaza /sdcard/Download/KitOll4.Mod
     What it does:
       1. unpacks /sdcard/Download/Ollx14-Byz7-1.zip into Byz7's home (the OLLX 14 compiler XL*.Mod, OLL3.Mod, Salut13.Mod);
       2. compiles the compiler: XLIO XLR XLS XLB XLM XLG XLP, then OLL3 (Byz7's commands on it);
       3. OLL3.Run Salut13.Mod: the first program, compiled by OLLX 13 on the phone.
     Byz7's own oll, ollapk and OLL2 are not touched. Pion & Claude, 15.12.2026 *)

  IMPORT Out, Nucleu, Dosar, Param;

  VAR ok: BOOLEAN; r: INTEGER;

  PROCEDURE C(f: ARRAY OF CHAR);
    VAR e: ARRAY 512 OF CHAR;
  BEGIN
    IF ok THEN
      Out.String("   "); Out.String(f); Out.Ln;
      ok := Nucleu.Compileaza(f);
      IF ~ok THEN Nucleu.Eroare(e); Out.String("   failed: "); Out.String(e); Out.Ln END
    END
  END C;

BEGIN
  Out.String("KitOll4: OLLX 14 in Byz7 (OLL3): Net.ListenAll, Net.Ready"); Out.Ln;
  ok := Dosar.Schimba("~");
  r := Nucleu.Sh("cd ~ && unzip -o -q /sdcard/Download/Ollx14-Byz7-1.zip && echo '1/3 unpacked'");
  ok := r = 0;
  IF ~ok THEN Out.String("cannot find Download/Ollx14-Byz7-1.zip (or unzip failed)"); Out.Ln END;
  IF ok THEN Out.String("2/3 compiling the compiler:"); Out.Ln END;
  C("~/XLIO.Mod"); C("~/XLR.Mod"); C("~/XLS.Mod"); C("~/XLB.Mod"); C("~/XLM.Mod"); C("~/XLG.Mod"); C("~/XLP.Mod");
  C("~/OLL3.Mod");
  IF ok THEN
    Out.String("3/3 OLL3.Run Salut13.Mod:"); Out.Ln;
    Param.Seteaza("Salut13.Mod");
    r := Nucleu.Cheama("OLL3", "Run");
    IF r # 0 THEN Out.String("OLL3.Run returned "); Out.Int(r, 0); Out.Ln END
  END
END KitOll4.
