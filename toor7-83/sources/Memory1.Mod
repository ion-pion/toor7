MODULE Memory1;  (* MEMORY 1 (15 dec 2026): English edition of Memorie2 - the memory of the Toor7 kernel
     (malloc / free / calloc / realloc), in Oberon.
     Memory is cut into pieces of 64 bytes ("granules"), numbered from 0 (the start of the free zone).
     Only the bookkeeping lives here: which pieces are taken and how long they are - the list of blocks, in address
     order, with neighbouring free blocks joined. The real addresses (up to 4 GB) are made by the assembly:
     base + 64 * granule.
     Zone finds the memory zone by itself, from the map given by the loader (multiboot); with Toor7 Gate the Gate
     has already chosen it.
     Pion & Claude, 10.12.2026 / 15.12.2026 *)

  IMPORT SYSTEM;

  CONST NB = 16384;   (* blocks (taken + free) *)

  VAR
    st, ln: ARRAY NB OF INTEGER;   (* start and length of each block, in granules *)
    taken: ARRAY NB OF BOOLEAN;
    nb: INTEGER;                   (* how many blocks *)
    used*, total*: INTEGER;        (* granules taken / in total *)
    zPage*, zPages*: INTEGER;      (* the zone found by Zone *)

  PROCEDURE Start*(granules: INTEGER);
  BEGIN nb := 1; st[0] := 0; ln[0] := granules; taken[0] := FALSE; used := 0; total := granules
  END Start;

  PROCEDURE Move(from, by: INTEGER);   (* the blocks from "from" on move by "by" places (+1 or -1) *)
    VAR i: INTEGER;
  BEGIN
    IF by > 0 THEN FOR i := nb - 1 TO from BY -1 DO st[i + 1] := st[i]; ln[i + 1] := ln[i]; taken[i + 1] := taken[i] END
    ELSE FOR i := from TO nb - 1 DO st[i - 1] := st[i]; ln[i - 1] := ln[i]; taken[i - 1] := taken[i] END
    END;
    nb := nb + by
  END Move;

  (* n granules; returns the first granule, -1 if there is no room (the first free block that is big enough) *)
  PROCEDURE Alloc*(n: INTEGER): INTEGER;
    VAR i, r: INTEGER;
  BEGIN r := -1; i := 0;
    IF n <= 0 THEN n := 1 END;
    WHILE (r < 0) & (i < nb) DO
      IF ~taken[i] & (ln[i] >= n) THEN
        IF (ln[i] > n) & (nb < NB) THEN   (* the rest stays free, right after *)
          Move(i + 1, 1); st[i + 1] := st[i] + n; ln[i + 1] := ln[i] - n; taken[i + 1] := FALSE; ln[i] := n
        END;
        taken[i] := TRUE; r := st[i]; used := used + ln[i]
      END;
      INC(i)
    END
    RETURN r
  END Alloc;

  PROCEDURE Find(g: INTEGER): INTEGER;   (* the block that starts at granule g, -1 = none *)
    VAR a, b, m, r: INTEGER;
  BEGIN a := 0; b := nb - 1; r := -1;
    WHILE (r < 0) & (a <= b) DO
      m := (a + b) DIV 2;
      IF st[m] = g THEN r := m ELSIF st[m] < g THEN a := m + 1 ELSE b := m - 1 END
    END
    RETURN r
  END Find;

  PROCEDURE Free*(g: INTEGER);
    VAR i: INTEGER;
  BEGIN
    i := Find(g);
    IF (i >= 0) & taken[i] THEN
      taken[i] := FALSE; used := used - ln[i];
      IF (i + 1 < nb) & ~taken[i + 1] THEN ln[i] := ln[i] + ln[i + 1]; Move(i + 2, -1) END;   (* with the one after *)
      IF (i > 0) & ~taken[i - 1] THEN ln[i - 1] := ln[i - 1] + ln[i]; Move(i + 1, -1) END     (* with the one before *)
    END
  END Free;

  PROCEDURE Size*(g: INTEGER): INTEGER;   (* how many granules the block taken at g has (0 = none) *)
    VAR i, r: INTEGER;
  BEGIN i := Find(g); r := 0; IF (i >= 0) & taken[i] THEN r := ln[i] END; RETURN r
  END Size;

  (* the memory map from the loader (multiboot 1, at address mb): the largest free zone from page "from"
     (the end of the kernel) up to 4 GB. The result in zPage, zPages (pages of 4 KB). *)
  PROCEDURE PageOf(lo, hi: INTEGER): INTEGER;   (* 64-bit address -> page; above 4 GB -> 100000H *)
    VAR r: INTEGER;
  BEGIN IF hi # 0 THEN r := 100000H ELSE r := ASR(lo, 12) MOD 100000H END; RETURN r
  END PageOf;

  PROCEDURE Zone*(mb, from: INTEGER);
    VAR fl, a, sf, s, f, n: INTEGER;
  BEGIN
    zPage := 0; zPages := 0;
    IF mb # 0 THEN
      fl := SYSTEM.GET32(mb);
      IF ODD(fl DIV 64) THEN   (* bit 6: memory map *)
        a := SYSTEM.GET32(mb + 48); sf := a + SYSTEM.GET32(mb + 44);
        WHILE a < sf DO
          IF SYSTEM.GET32(a + 20) = 1 THEN   (* free memory *)
            s := PageOf(SYSTEM.GET32(a + 4), SYSTEM.GET32(a + 8));
            IF SYSTEM.GET32(a + 4) MOD 1000H # 0 THEN INC(s) END;   (* starts at a whole page *)
            f := PageOf(SYSTEM.GET32(a + 4), SYSTEM.GET32(a + 8)) + PageOf(SYSTEM.GET32(a + 12), SYSTEM.GET32(a + 16));
            IF f > 100000H THEN f := 100000H END;
            IF s < from THEN s := from END;
            n := f - s;
            IF (s < 100000H) & (n > zPages) THEN zPage := s; zPages := n END
          END;
          a := a + SYSTEM.GET32(a) + 4
        END
      END
    END
  END Zone;

  PROCEDURE Blocks*(): INTEGER; BEGIN RETURN nb END Blocks;

END Memory1.
