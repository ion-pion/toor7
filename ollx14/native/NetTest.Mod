MODULE NetTest;
  IMPORT Out, Net, Clock;
  VAR s, c, b, idle, k, t0: INTEGER; msg: ARRAY 64 OF CHAR;
BEGIN
  s := Net.ListenAll(7071); Out.String("listen "); Out.Int(s, 0); Out.Ln;
  idle := 0; t0 := Clock.Ms();
  WHILE Clock.Ms() - t0 < 4000 DO
    IF Net.Ready(s) = 1 THEN
      c := Net.Accept(s);
      WHILE Net.Ready(c) = 0 DO INC(idle) END;
      b := Net.Read(c); WHILE (b >= 0) & (b # 10) DO b := Net.Read(c) END;
      msg := "HTTP/1.0 200 OK"; k := 0; WHILE msg[k] # 0X DO Net.Write(c, ORD(msg[k])); INC(k) END;
      Net.Write(c, 13); Net.Write(c, 10); Net.Write(c, 13); Net.Write(c, 10);
      msg := "hello from the cube"; k := 0; WHILE msg[k] # 0X DO Net.Write(c, ORD(msg[k])); INC(k) END;
      Net.Send(c); Net.Close(c)
    ELSE INC(idle)
    END
  END;
  Out.String("idle loops "); Out.Int(idle, 0); Out.Ln
END NetTest.
