MODULE WpaTest;  (* WPATEST.ELF: runs Wpa2.SelfTest - the WPA2 cryptography of Toor7 against the published vectors. Pion & Claude, 15.12.2026 *)
  IMPORT Out, Wpa2;
  VAR r: INTEGER;
BEGIN r := Wpa2.SelfTest();
  IF r = 0 THEN Out.String("Wpa2: all 14 tests passed (SHA-1, HMAC, PBKDF2, PTK, MIC, AES, key unwrap, CCMP)")
  ELSE Out.String("Wpa2: test "); Out.Int(r, 0); Out.String(" failed")
  END; Out.Ln
END WpaTest.
