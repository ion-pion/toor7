MODULE Log1;  (* LOG 1 (15 dec 2026): English edition of Text1 - where the kernel's text goes (printf, Out, the "write"
     call of the programs), in Oberon.
       - to the serial port (COM1, 3F8H), with \r before \n; ESC ... BEL sequences (terminal titles) are skipped;
       - into the kernel log: the last 512 lines, each with the moment it came (Toor7 shows them on F1).
     Formatting (printf, with variable arguments) stays in the runtime; every character passes through here.
     Pion & Claude, 10.12.2026 *)

  IMPORT SYSTEM, Sched1;

  CONST NR = 512; LR = 100; Keep* = NR;   (* a line longer than LR - 1 goes on in the next one *)

  VAR
    line: ARRAY NR OF ARRAY LR OF CHAR; when: ARRAY NR OF INTEGER;
    n: INTEGER;                       (* how many lines there have been since boot *)
    now: ARRAY LR OF CHAR; na: INTEGER;
    esc: BOOLEAN;

  PROCEDURE Serial(c: INTEGER);
    VAR i: INTEGER;
  BEGIN i := 0;
    WHILE (i < 100000) & ~ODD(SYSTEM.IN8(3FDH) DIV 32) DO INC(i) END;   (* wait until it is empty *)
    SYSTEM.OUT8(3F8H, c)
  END Serial;

  PROCEDURE Commit;   (* the line is whole *)
    VAR k: INTEGER;
  BEGIN k := n MOD NR; now[na] := 0X; line[k] := now; when[k] := Sched1.Ticks(); INC(n); na := 0; now[0] := 0X
  END Commit;

  (* serial = FALSE: the runtime writes it itself (on the boot text screen and on serial) *)
  PROCEDURE Char*(c: INTEGER; serial: BOOLEAN);
  BEGIN
    c := c MOD 256;
    IF c = 27 THEN esc := TRUE
    ELSIF esc THEN IF c = 7 THEN esc := FALSE END
    ELSE
      IF serial THEN IF c = 10 THEN Serial(13) END; Serial(c) END;
      IF c = 10 THEN Commit
      ELSIF (c >= 32) & (c # 127) OR (c = 9) THEN   (* UTF-8 too: names with diacritics *)
        IF (na = LR - 1) OR (c >= 0C0H) & (na > LR - 5) THEN Commit END;   (* a letter of 2..4 bytes is not cut in two *)
        IF c = 9 THEN now[na] := " " ELSE now[na] := CHR(c) END; INC(na);
        WHILE (c = 9) & (na MOD 8 # 0) & (na < LR - 1) DO now[na] := " "; INC(na) END   (* a tab goes to the next column of 8 *)
      END
    END
  END Char;

  PROCEDURE Lines*(): INTEGER;   (* how many lines there have been since boot *)
  BEGIN RETURN n
  END Lines;

  (* line k (0 = the first since boot); FALSE if it has already left the log *)
  PROCEDURE Line*(k: INTEGER; VAR s: ARRAY OF CHAR; VAR ms: INTEGER): BOOLEAN;
    VAR i: INTEGER; ok: BOOLEAN;
  BEGIN ok := (k >= 0) & (k < n) & (k >= n - NR);
    IF ok THEN
      i := 0; WHILE (i < LEN(s) - 1) & (i < LR) & (line[k MOD NR][i] # 0X) DO s[i] := line[k MOD NR][i]; INC(i) END;
      s[i] := 0X; ms := when[k MOD NR]
    END
    RETURN ok
  END Line;

END Log1.
