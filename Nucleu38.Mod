MODULE Nucleu38;  (* ce ii da runtime-ul (metal17) lui Tastatura1: adresele cozilor si ale intrarii, ceasul TSC,
     repornirea. Doar declaratiile: Nucleu38.o NU se leaga.  Pion & Claude, 10.12.2026 *)
  PROCEDURE Gata*(): BOOLEAN; BEGIN RETURN FALSE END Gata;   (* controlerul PS/2 e pornit? *)
  PROCEDURE AdrInbuf*(): INTEGER; BEGIN RETURN 0 END AdrInbuf;
  PROCEDURE AdrRmt*(): INTEGER; BEGIN RETURN 0 END AdrRmt;   (* cand a venit fiecare octet de la mouse (TSC) *)
  PROCEDURE Rkr*(): INTEGER; BEGIN RETURN 0 END Rkr;   (* cat citise runtime-ul din cozi *)
  PROCEDURE Rmr*(): INTEGER; BEGIN RETURN 0 END Rmr;
  PROCEDURE Tsc*(): INTEGER; BEGIN RETURN 0 END Tsc;   (* partea de jos a TSC *)
  PROCEDURE TscMs*(): INTEGER; BEGIN RETURN 0 END TscMs;   (* batai de TSC intr-o milisecunda *)
  PROCEDURE MouseK*(): INTEGER; BEGIN RETURN 1 END MouseK;   (* viteza mouse-ului *)
  PROCEDURE Cli*(): INTEGER; BEGIN RETURN 0 END Cli;
  PROCEDURE Flags*(f: INTEGER); BEGIN END Flags;
  PROCEDURE Reporneste*; BEGIN END Reporneste;   (* fisierele pe stick, apoi repornire *)
END Nucleu38.
