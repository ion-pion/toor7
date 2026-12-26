MODULE S; IMPORT Clock, Mesh8, Synth9, OllGL6, Gl1, Avc2, Movie2, Box1;
  VAR first: BOOLEAN; draws*: INTEGER;
  PROCEDURE Again; BEGIN INC(draws); IF Movie2.Direct(1366, 768, FALSE) THEN END END Again;
  PROCEDURE Open*(s: ARRAY OF CHAR); BEGIN Movie2.SetAgain(Again); Movie2.Open(s); first := TRUE END Open;
  PROCEDURE Frame*;
  BEGIN Synth9.Sound; Movie2.Work;
    IF Movie2.fresh THEN INC(draws); IF Movie2.Direct(1366, 768, first) THEN END; first := FALSE ELSE Mesh8.Ring END
  END Frame;
  PROCEDURE Fill*(f: INTEGER); BEGIN Movie2.SetFill(f = 1) END Fill;
  PROCEDURE Get*(k: INTEGER): INTEGER;
    VAR r: INTEGER;
  BEGIN r := 0;
    IF k = 0 THEN r := Movie2.state ELSIF k = 1 THEN r := Movie2.Pos() ELSIF k = 2 THEN r := Movie2.rate ELSIF k = 3 THEN r := Movie2.want ELSIF k = 4 THEN r := Movie2.dropped ELSIF k = 5 THEN r := Movie2.Spare()
    ELSIF k = 6 THEN r := Avc2.Behind() ELSIF k = 7 THEN r := Movie2.Reading() ELSIF k = 8 THEN r := Synth9.under ELSIF k = 9 THEN IF Movie2.waiting THEN r := 1 END ELSIF k = 10 THEN r := Movie2.made ELSIF k = 11 THEN IF Avc2.noSoft THEN r := 1 END ELSIF k = 12 THEN IF Avc2.fast THEN r := 1 END ELSIF k = 13 THEN IF Movie2.two THEN r := 1 END ELSIF k = 14 THEN r := Box1.turn END
    RETURN r
  END Get;
  PROCEDURE Seek*(ms: INTEGER); BEGIN Movie2.Seek(ms) END Seek;
  PROCEDURE Pause*; BEGIN Movie2.Pause END Pause; PROCEDURE Play*; BEGIN Movie2.Play END Play; PROCEDURE Close*; BEGIN Movie2.Close END Close;
BEGIN draws := 0; first := TRUE
END S.
