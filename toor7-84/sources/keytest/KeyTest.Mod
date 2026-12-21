MODULE KeyTest;  (* a test fairy: prints every key it takes from the queue (Toor7-84) *)
  IMPORT Out, Screen, Clock, Keys1;
  VAR seen, k, n, t0: INTEGER;
BEGIN
  IF Screen.Open() THEN END; seen := Screen.Read(16); n := 0; t0 := Clock.Ms();
  Out.String("KEYTEST ready, sign "); Out.Int(Screen.Read(31), 0); Out.Ln;
  WHILE Clock.Ms() - t0 < 60000 DO
    k := Keys1.Take(seen);
    WHILE k >= 0 DO INC(n); Out.String("KEY "); Out.Int(n, 0); Out.Char(" "); Out.Int(k, 0); Out.Ln; k := Keys1.Take(seen) END;
    Screen.Show; Clock.Wait(300)
  END
END KeyTest.
