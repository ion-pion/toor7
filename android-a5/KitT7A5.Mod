MODULE KitT7A5;  (* KIT TOOR7 A5 (16 Dec 2026): BRING from a visited cube, the origin of the torus, Plat7. Needs OLLX 14 (KitOll4). In Byz7, one line:
       ruleaza /sdcard/Download/KitT7A5.Mod
     What it does:
       1. unpacks /sdcard/Download/Toor7-A5-sources.zip into ~/t7a5 (apart: your files in ~ stay untouched);
       2. puts the window ecran-cubn51.dex (it comes in the zip) into Byz7's tools;
       3. OLL3.Apk: the 50 modules (Pixipogo 57 + Toor7's Plat7, Kern7A, Page7A, Srv7A, Pan7A, Boot7A + Toor7A5)
          become the app "Toor7 A5" (ro.jahbalon.toor7a5), a new app: nothing on the phone is written over.
     Needs OLL3 (KitOll3b, 15 Dec). Pion & Claude, 16.12.2026 *)

  IMPORT Out, Nucleu, Dosar, Param, Strings;

  VAR ok: BOOLEAN; r: INTEGER; dir, all: ARRAY 8192 OF CHAR; q: ARRAY 2 OF CHAR;

  PROCEDURE M(name: ARRAY OF CHAR);   (* one module: ~/t7a5/name.Mod *)
  BEGIN
    Strings.Append(dir, all); Strings.Append("/", all); Strings.Append(name, all); Strings.Append(".Mod ", all)
  END M;

BEGIN
  Out.String("KitT7A5: Toor7 A5 = Toor7 hosted on Android + Pixipogo 57"); Out.Ln;
  r := Nucleu.Sh("cd ~ && mkdir -p t7a5 && cd t7a5 && unzip -o -q /sdcard/Download/Toor7-A5-sources.zip");
  ok := r = 0;
  IF ok THEN Out.String("1/3 unpacked into ~/t7a5"); Out.Ln
  ELSE Out.String("cannot find Download/Toor7-A5-sources.zip (or unzip failed)"); Out.Ln
  END;
  IF ok THEN
    Out.String("2/3 the window:"); Out.Ln;
    r := Nucleu.Sh("sh ~/t7a5/window.sh");
    Dosar.Acasa(dir); Strings.Append("/t7a5", dir);
    ok := Dosar.Schimba(dir);
    IF ~ok THEN Out.String("cannot enter "); Out.String(dir); Out.Ln END
  END;
  IF ok THEN
    all := "";
    M("Graphics1"); M("Motor2"); M("OllGL4"); M("OllGL7"); M("OllGL6"); M("Synth9"); M("Text1"); M("Keys1");
    M("Fs2"); M("Clip2"); M("Edit4"); M("Tor11"); M("Ob2"); M("Scr2"); M("Sal4"); M("Space1"); M("Arch1");
    M("Host5"); M("Shell13"); M("Desk6"); M("Fairies5"); M("Juno1"); M("Quince1"); M("Ceres1"); M("Files14");
    M("Boot5"); M("Pic6"); M("Films2"); M("Tcp3"); M("Gz2"); M("Cipher3"); M("Aes1"); M("Hash5");
    M("Big4"); M("Roots2"); M("Cert4"); M("Tls8"); M("Http11"); M("Tub1"); M("ZyN7v7"); M("ZyN7Dom12");
    M("Nora49"); M("Herne1"); M("Plat7"); M("Kern7A"); M("Page7A"); M("Srv7A"); M("Pan7A"); M("Boot7A"); M("Toor7A5");
    q[0] := 22X; q[1] := 0X; Strings.Append(q, all); Strings.Append("Toor7 A5", all); Strings.Append(q, all);
    Out.String("3/3 OLL3.Apk, 50 modules (a few minutes):"); Out.Ln;
    Param.Seteaza(all);
    r := Nucleu.Cheama("OLL3", "Apk");
    IF r # 0 THEN Out.String("OLL3.Apk returned "); Out.Int(r, 0); Out.Ln END
  END
END KitT7A5.
