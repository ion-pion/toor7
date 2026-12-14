MODULE Teava8;  (* TEAVA 8 (14 dec 2026): o teava poate fi tinuta de mai multe programe (shell: "ls | wc" - capatul de
     scriere il are ls, cel de citire wc). Fiecare capat stie ce grupuri il tin; Da(p, capat, g) il da si altuia (puntea11,
     la execve), Inchide il ia inapoi; capatul se inchide de-adevaratelea cand nu-l mai tine nimeni (sfarsit / EPIPE).
   TEAVA 7 (14 dec 2026): tevile (pipe) programelor Linux de pe Toor7, pentru puntea9. O teava = un inel de
     64 KB in nucleu, cu un capat de citire si unul de scriere (fd-urile le da puntea). Datele vin si pleaca direct din
     memoria programului (Nucleu36), ca la Dns7. 16 tevi.  Pion & Claude, 14.12.2026 *)
  IMPORT SYSTEM, Nucleu36;

  CONST NT = 16; B = 65536;

  VAR
    buf: ARRAY NT * B OF CHAR;
    rd, n, cit, scr: ARRAY NT OF INTEGER;   (* unde citesc, cati octeti; cate grupuri tin capatul de citire / scriere *)
    tine: ARRAY NT, 2, 64 OF BOOLEAN;   (* tine[p, capat, g]: grupul g are capatul *)
    tmp: ARRAY 4096 OF CHAR;

  PROCEDURE Noua*(g: INTEGER): INTEGER;   (* o teava libera, -1 *)
    VAR p, r: INTEGER;
  BEGIN
    r := -1; p := NT - 1;
    WHILE p >= 0 DO IF (cit[p] = 0) & (scr[p] = 0) THEN r := p END; DEC(p) END;
    IF (r >= 0) & (g >= 0) & (g < 64) THEN
      rd[r] := 0; n[r] := 0; cit[r] := 1; scr[r] := 1;
      FOR p := 0 TO 63 DO tine[r, 0, p] := FALSE; tine[r, 1, p] := FALSE END;
      tine[r, 0, g] := TRUE; tine[r, 1, g] := TRUE
    ELSE r := -1
    END
    RETURN r
  END Noua;

  PROCEDURE A(p, c, g: INTEGER): BOOLEAN;   (* grupul g tine capatul c al tevii p *)
  BEGIN RETURN (p >= 0) & (p < NT) & (g >= 0) & (g < 64) & tine[p, c, g]
  END A;

  PROCEDURE Da*(p, c, g: INTEGER);   (* capatul c il tine si grupul g *)
  BEGIN
    IF (p >= 0) & (p < NT) & (c >= 0) & (c < 2) & (g >= 0) & (g < 64) & ((cit[p] > 0) OR (scr[p] > 0)) & ~tine[p, c, g] THEN
      tine[p, c, g] := TRUE; IF c = 0 THEN INC(cit[p]) ELSE INC(scr[p]) END
    END
  END Da;

  PROCEDURE Scrie*(p, off, cat, g: INTEGER): INTEGER;   (* cati au intrat (0 = plina); -32: nimeni nu mai citeste *)
    VAR k, i, w, bucata, f: INTEGER;
  BEGIN
    f := -9;
    IF A(p, 1, g) THEN
      IF cit[p] = 0 THEN f := -32
      ELSE
        f := 0;
        WHILE (cat > 0) & (n[p] < B) DO
          bucata := cat; IF bucata > LEN(tmp) THEN bucata := LEN(tmp) END; IF bucata > B - n[p] THEN bucata := B - n[p] END;
          Nucleu36.DinProgram(SYSTEM.ADR(tmp[0]), off, bucata);
          w := (rd[p] + n[p]) MOD B;
          FOR i := 0 TO bucata - 1 DO buf[p * B + (w + i) MOD B] := tmp[i] END;
          n[p] := n[p] + bucata; off := off + bucata; cat := cat - bucata; f := f + bucata
        END
      END
    END
    RETURN f
  END Scrie;

  PROCEDURE Citeste*(p, off, cat, g: INTEGER): INTEGER;   (* cati octeti; 0 = sfarsit (nimeni nu mai scrie); -11 = inca nimic *)
    VAR k, i, bucata, f: INTEGER;
  BEGIN
    f := -9;
    IF A(p, 0, g) THEN
      IF n[p] = 0 THEN IF scr[p] = 0 THEN f := 0 ELSE f := -11 END
      ELSE
        f := 0;
        WHILE (cat > 0) & (n[p] > 0) DO
          bucata := cat; IF bucata > LEN(tmp) THEN bucata := LEN(tmp) END; IF bucata > n[p] THEN bucata := n[p] END;
          FOR i := 0 TO bucata - 1 DO tmp[i] := buf[p * B + (rd[p] + i) MOD B] END;
          Nucleu36.InProgram(off, SYSTEM.ADR(tmp[0]), bucata);
          rd[p] := (rd[p] + bucata) MOD B; n[p] := n[p] - bucata; off := off + bucata; cat := cat - bucata; f := f + bucata
        END
      END
    END
    RETURN f
  END Citeste;

  PROCEDURE Stare*(p, g: INTEGER): INTEGER;   (* 1 se poate citi (date sau sfarsit), 2 se poate scrie, 4 capatul celalalt inchis *)
    VAR s: INTEGER;
  BEGIN
    s := 0;
    IF A(p, 0, g) OR A(p, 1, g) THEN
      IF (n[p] > 0) OR (scr[p] = 0) THEN s := s + 1 END;
      IF (n[p] < B) & (cit[p] > 0) THEN s := s + 2 END;
      IF (scr[p] = 0) OR (cit[p] = 0) THEN s := s + 4 END
    END
    RETURN s
  END Stare;

  PROCEDURE Inchide*(p, capat, g: INTEGER);   (* capat 0 = citire, 1 = scriere *)
  BEGIN
    IF (capat >= 0) & (capat < 2) & A(p, capat, g) THEN
      tine[p, capat, g] := FALSE; IF capat = 0 THEN DEC(cit[p]) ELSE DEC(scr[p]) END
    END
  END Inchide;

  PROCEDURE UitaGrup*(g: INTEGER);   (* programul s-a terminat: tevile lui se elibereaza *)
    VAR p: INTEGER;
  BEGIN FOR p := 0 TO NT - 1 DO Inchide(p, 0, g); Inchide(p, 1, g) END
  END UitaGrup;

  PROCEDURE Init;
    VAR p: INTEGER;
  BEGIN FOR p := 0 TO NT - 1 DO cit[p] := 0; scr[p] := 0 END
  END Init;

BEGIN Init
END Teava8.
