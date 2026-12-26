MODULE Keyboard1;  (* KEYBOARD 1 (15 dec 2026): English edition of Tastatura3 - the PS/2 keyboard and mouse, in Oberon.
     The interrupts (IRQ1, IRQ12) put the bytes into queues (rk, rm) - that stays in the assembly; here the queues are read
     and the "input" (inbuf) is filled in:
       [0] left button, [1] x, [2] y, [3] clicks, [15] last key, [16] how many keys
     Keys: ASCII (with Shift), Enter 1066, Backspace 1067, Delete 1112, Esc 1111, arrows 1019 up, 1020 down,
     1021 left, 1022 right, Home 1122, End 1123, Page Up 1092, Page Down 1093, Tab 9 (as on Android: 1000 + the code); Ctrl+letter = 1 .. 26
     (Ctrl+C 3, Ctrl+D 4, Ctrl+L 12). Ctrl+Alt+Del: writes the files to the stick and reboots.
     Toor7-84, the key queue: every key also goes into a ring of 32 slots, [32 + n MOD 32] = the n-th key ([16] = n),
     and [31] = "KEYQ" says the ring is there. A fairy reads every key from the one it saw last up to [16], so keys
     typed faster than its frames are no longer lost ([15], the last key, stays for the old fairies).
     Forward passes the new keys to the fairy under the pointer, the whole queue, not only the last one.
     The mouse: 3-byte packets; a packet left unfinished for 30 ms is thrown away (resync); big moves are doubled
     (simple acceleration).
     Toor7-90, the mouse on the numeric keys, for when there is no mouse: 8 2 4 6 (and 7 9 1 3) move the pointer while they are held,
     slowly at first, then faster; 5 is the button (it can be held, to drag), 0 is a hold that stays until 0 or 5.
     Toor7-93, for the Oberon: a fairy also gets [4] all the buttons (1 left, 2 right, 4 middle) and [5] what is held down (1 Shift, 2 Ctrl,
     4 Alt); new keys: Ctrl+Enter = 10, F9 .. F12 = 1139 .. 1142 (F1 .. F8 are the panels); Ctrl+C also stops the command that runs. Pion & Claude, 10.12.2026 / 15.12.2026 *)

  IMPORT SYSTEM, KPixels, KRuntime, KLink;

  CONST QBASE = 32; QLEN = 32; QSIGN = 1364804939;   (* the key queue: slots 32..63; "KEYQ" in slot 31 *)

  VAR
    held: ARRAY 4 OF INTEGER; beat, modq: INTEGER;   (* Toor7-105: which keys are down now, 24 scan codes in each; how many times it was told *)
    low, up: ARRAY 58 OF INTEGER;     (* scan code (set 1) -> ASCII, without and with Shift *)
    kr, mr: INTEGER;                    (* how much we have read from the queues *)
    e0, shift, ctrl, alt: BOOLEAN;
    mn, mx, my, mdown, mall, tLast: INTEGER;
    pad: ARRAY 10 OF BOOLEAN; padT, padDown: INTEGER; stay: BOOLEAN;   (* the numeric keys as a mouse *)
    pk: ARRAY 3 OF INTEGER;
    inb: INTEGER;                       (* address of the input (inbuf) *)
    queue: ARRAY 64 OF INTEGER; cs, cc: INTEGER;   (* all keys, in order, for the kernel (Next) *)

  PROCEDURE In(k: INTEGER): INTEGER; BEGIN RETURN SYSTEM.GET32(inb + 4 * k) END In;
  PROCEDURE Put(k, v: INTEGER); BEGIN SYSTEM.PUT32(inb + 4 * k, v) END Put;

  PROCEDURE Mods(): INTEGER;   (* what is held down: 1 Shift, 2 Ctrl, 4 Alt *)
    VAR m: INTEGER;
  BEGIN m := 0; IF shift THEN m := 1 END; IF ctrl THEN m := m + 2 END; IF alt THEN m := m + 4 END; RETURN m
  END Mods;

  PROCEDURE Key(code: INTEGER);
    VAR n: INTEGER;
  BEGIN n := In(16) + 1; modq := (modq MOD 2097152) * 8 + Mods(); Put(15, code); Put(QBASE + n MOD QLEN, code); Put(31, QSIGN); Put(16, n);
    IF (cs + 1) MOD 64 # cc THEN queue[cs] := code; cs := (cs + 1) MOD 64 END
  END Key;

  (* the next key from the kernel queue (-1 = none); nothing is lost if several come at once *)
  PROCEDURE Next*(): INTEGER;
    VAR r: INTEGER;
  BEGIN r := -1; IF cc # cs THEN r := queue[cc]; cc := (cc + 1) MOD 64 END; RETURN r
  END Next;

  (* the bytes from the controller that have not come through an interrupt yet *)
  PROCEDURE Gather;
    VAR i, st, b, f, w: INTEGER;
  BEGIN
    f := KRuntime.Cli(); i := 0;
    WHILE i < 8 DO
      st := SYSTEM.IN8(64H);
      IF ~ODD(st) THEN i := 8
      ELSE
        b := SYSTEM.IN8(60H);
        IF ODD(st DIV 32) THEN   (* from the mouse *)
          w := SYSTEM.GET8(KPixels.AdrRmw());
          SYSTEM.PUT8(KPixels.AdrRm() + w, b); SYSTEM.PUT32(KRuntime.AdrRmt() + w * 8, KRuntime.Tsc());
          SYSTEM.PUT8(KPixels.AdrRmw(), (w + 1) MOD 256)
        ELSE
          w := SYSTEM.GET8(KPixels.AdrRkw());
          SYSTEM.PUT8(KPixels.AdrRk() + w, b); SYSTEM.PUT8(KPixels.AdrRkw(), (w + 1) MOD 256)
        END;
        INC(i)
      END
    END;
    KRuntime.Flags(f)
  END Gather;

  PROCEDURE PadOf(k: INTEGER): INTEGER;   (* the digit on numeric key k, -1 = not a digit *)
    VAR r: INTEGER;
  BEGIN
    IF k <= 73 THEN r := k - 64 ELSIF (k >= 75) & (k <= 77) THEN r := k - 71 ELSIF (k >= 79) & (k <= 81) THEN r := k - 78
    ELSIF k = 82 THEN r := 0 ELSE r := -1 END
    RETURN r
  END PadOf;

  PROCEDURE Pad(d: INTEGER; press: BOOLEAN);
  BEGIN
    IF press & ~pad[d] THEN
      IF d = 5 THEN stay := FALSE; padDown := 1; Put(3, In(3) + 1)
      ELSIF d = 0 THEN stay := ~stay; IF stay THEN padDown := 1; Put(3, In(3) + 1) ELSE padDown := 0 END
      END
    ELSIF ~press & (d = 5) THEN padDown := 0
    END;
    pad[d] := press
  END Pad;

  PROCEDURE PadMoves;   (* about 60 times a second *)
    VAR dx, dy, v: INTEGER;
  BEGIN
    dx := 0; dy := 0;
    IF pad[7] OR pad[4] OR pad[1] THEN DEC(dx) END; IF pad[9] OR pad[6] OR pad[3] THEN INC(dx) END;
    IF pad[7] OR pad[8] OR pad[9] THEN DEC(dy) END; IF pad[1] OR pad[2] OR pad[3] THEN INC(dy) END;
    IF (dx = 0) & (dy = 0) THEN padT := 0
    ELSE
      INC(padT); v := 2 + padT DIV 5; IF v > 16 THEN v := 16 END;
      mx := mx + dx * v; my := my + dy * v;
      IF mx < 0 THEN mx := 0 ELSIF mx >= KPixels.Width() THEN mx := KPixels.Width() - 1 END;
      IF my < 0 THEN my := 0 ELSIF my >= KPixels.Height() THEN my := KPixels.Height() - 1 END
    END
  END PadMoves;

  PROCEDURE Mark(k: INTEGER; down: BOOLEAN);   (* key k (scan code of set 1, without E0) goes down or up *)
    VAR b, w: INTEGER; was: BOOLEAN;
  BEGIN
    IF k < 96 THEN w := k DIV 24; b := LSL(1, k MOD 24); was := ODD(held[w] DIV b); IF down & ~was THEN held[w] := held[w] + b ELSIF ~down & was THEN held[w] := held[w] - b END END
  END Mark;

  PROCEDURE Keys;
    VAR c, k, ch: INTEGER; x: BOOLEAN;
  BEGIN
    WHILE kr # SYSTEM.GET8(KPixels.AdrRkw()) DO
      c := SYSTEM.GET8(KPixels.AdrRk() + kr); kr := (kr + 1) MOD 256;
      IF c = 0E0H THEN e0 := TRUE
      ELSE
        k := c MOD 128; x := e0; e0 := FALSE; IF ~x THEN Mark(k, c < 128) END;
        IF (k = 29) THEN ctrl := c < 128
        ELSIF (k = 56) THEN alt := c < 128
        ELSIF ~x & ((k = 42) OR (k = 54)) THEN shift := c < 128
        ELSIF ~x & (k >= 71) & (k <= 82) & (PadOf(k) >= 0) THEN Pad(PadOf(k), c < 128)
        ELSIF c < 128 THEN   (* a press; a release only matters for Mark *)
          IF (k = 83) & ctrl & alt THEN KRuntime.Reboot   (* Ctrl+Alt+Del *)
          ELSIF x THEN
            IF k = 72 THEN Key(1019) ELSIF k = 80 THEN Key(1020) ELSIF k = 75 THEN Key(1021)
            ELSIF k = 77 THEN Key(1022) ELSIF k = 28 THEN Key(1066) ELSIF k = 83 THEN Key(1112)
            ELSIF k = 71 THEN Key(1122) ELSIF k = 79 THEN Key(1123)
            ELSIF k = 73 THEN Key(1092) ELSIF k = 81 THEN Key(1093)   (* Toor7-83: Page Up / Page Down *)
            END
          ELSIF k = 28 THEN IF ctrl THEN Key(10) ELSE Key(1066) END
          ELSIF (k = 67) OR (k = 68) THEN Key(1072 + k)       (* F9, F10 *)
          ELSIF (k = 87) OR (k = 88) THEN Key(1054 + k)       (* F11, F12 *)
          ELSIF k = 14 THEN Key(1067)
          ELSIF k = 15 THEN Key(9)
          ELSIF k = 1 THEN Key(1111)
          ELSIF k <= 57 THEN
            IF shift THEN ch := up[k] ELSE ch := low[k] END;
            IF ctrl & (ch >= ORD("a")) & (ch <= ORD("z")) THEN Key(ch - 96)      (* Ctrl+A .. Ctrl+Z = 1 .. 26 *)
            ELSIF ctrl & (ch >= ORD("A")) & (ch <= ORD("Z")) THEN Key(ch - 64)
            ELSIF (ch >= 32) & (ch <= 126) THEN Key(ch)
            END
          END
        END
      END
    END
  END Keys;

  PROCEDURE Mouse;
    VAR b, t, dx, dy, k, lim, w: INTEGER;
  BEGIN
    lim := KRuntime.TscMs() * 30;   (* 30 ms in TSC ticks (the low 32 bits) *)
    w := SYSTEM.GET8(KPixels.AdrRmw());
    WHILE mr # w DO
      b := SYSTEM.GET8(KPixels.AdrRm() + mr); t := SYSTEM.GET32(KRuntime.AdrRmt() + mr * 8);
      mr := (mr + 1) MOD 256;
      IF (mn > 0) & (lim > 0) & ((t - tLast < 0) OR (t - tLast > lim)) THEN mn := 0 END;   (* an old packet: throw it away *)
      tLast := t;
      IF mn = 0 THEN
        IF b DIV 8 MOD 2 = 1 THEN IF (b DIV 64 = 0) THEN pk[0] := b; mn := 1 END END   (* the first byte: bit 3, no overflow *)
      ELSE
        pk[mn] := b; INC(mn);
        IF mn = 3 THEN
          mn := 0;
          dx := pk[1]; IF ODD(pk[0] DIV 16) THEN dx := dx - 256 END;
          dy := pk[2]; IF ODD(pk[0] DIV 32) THEN dy := dy - 256 END;
          k := KRuntime.MouseK(); IF (ABS(dx) >= 7) OR (ABS(dy) >= 7) THEN k := k * 2 END;
          mx := mx + dx * k; my := my - dy * k;
          IF mx < 0 THEN mx := 0 END; IF my < 0 THEN my := 0 END;
          IF mx >= KPixels.Width() THEN mx := KPixels.Width() - 1 END;
          IF my >= KPixels.Height() THEN my := KPixels.Height() - 1 END;
          b := pk[0] MOD 2;
          IF (b = 1) & (mdown = 0) THEN Put(3, In(3) + 1) END;   (* a new click *)
          mdown := b; mall := pk[0] MOD 8
        END
      END
    END;
    PadMoves; b := mdown; IF padDown = 1 THEN b := 1 END;
    Put(0, b); Put(1, mx); Put(2, my)   (* Toor7-90: always, not only when a packet came: on a fairy's panel the input is put
      back as it was (kernel.S, input), so a still mouse jumped back to the middle and a held button was seen for one step only *)
  END Mouse;

  (* the keys after number "from" go into the input of a fairy (dst = the address of its .in): its own count goes on,
     every key lands in its ring, and [15] gets the last one, for the fairies that read only that *)
  PROCEDURE Forward*(dst, from, id: INTEGER);   (* id: which program it is *)
    VAR n, c, code: INTEGER;
  BEGIN n := In(16);
    code := mall; IF ~ODD(code) & (In(0) # 0) THEN INC(code) END; SYSTEM.PUT32(dst + 16, code);
    SYSTEM.PUT32(dst + 20, Mods());
    SYSTEM.PUT32(dst + 40, 1145851208); INC(beat); SYSTEM.PUT32(dst + 44, beat); FOR c := 0 TO 3 DO SYSTEM.PUT32(dst + 104 + 4 * c, held[c]) END;   (* Toor7-105: slot 10 "HELD", 11 goes on while the program is shown, 26 .. 29 the keys that are down *)
    SYSTEM.PUT32(dst + 124, QSIGN);   (* Toor7-90: also before the first key: "this machine has keys" *)
    IF n - from > QLEN THEN from := n - QLEN END;
    WHILE from < n DO
      INC(from); code := In(QBASE + from MOD QLEN); IF code = 3 THEN KLink.Break(id) END;
      c := SYSTEM.GET32(dst + 64) + 1;
      SYSTEM.PUT32(dst + 4 * (QBASE + c MOD QLEN), code); SYSTEM.PUT32(dst + 60, code);
      SYSTEM.PUT32(dst + 64, c)
    END;
    SYSTEM.PUT32(dst + 120, SYSTEM.GET32(dst + 64) MOD 64 * 16777216 + modq)   (* Toor7-105: slot 30, Shift, Ctrl and Alt as they were at each of the last 8 keys (Keys1.Held) *)
  END Forward;

  (* called often (by the "panels" task): what came from keyboard and mouse goes into the input *)
  PROCEDURE Read*;
  BEGIN
    IF KRuntime.Ready() THEN
      inb := KRuntime.AdrInbuf();
      Gather; Keys; Mouse
    END
  END Read;

  PROCEDURE Start*;   (* start where the runtime left off *)
  BEGIN
    inb := KRuntime.AdrInbuf(); kr := KRuntime.Rkr(); mr := KRuntime.Rmr();
    mx := In(1); my := In(2); mdown := In(0); mall := mdown; padDown := 0; padT := 0; stay := FALSE; Put(31, QSIGN)
  END Start;

BEGIN
    held[0] := 0; held[1] := 0; held[2] := 0; held[3] := 0; beat := 0; modq := 0;
    low[1] := 27;
    up[1] := 27;
    low[2] := 49;
    up[2] := 33;
    low[3] := 50;
    up[3] := 64;
    low[4] := 51;
    up[4] := 35;
    low[5] := 52;
    up[5] := 36;
    low[6] := 53;
    up[6] := 37;
    low[7] := 54;
    up[7] := 94;
    low[8] := 55;
    up[8] := 38;
    low[9] := 56;
    up[9] := 42;
    low[10] := 57;
    up[10] := 40;
    low[11] := 48;
    up[11] := 41;
    low[12] := 45;
    up[12] := 95;
    low[13] := 61;
    up[13] := 43;
    low[14] := 8;
    up[14] := 8;
    low[15] := 9;
    up[15] := 9;
    low[16] := 113;
    up[16] := 81;
    low[17] := 119;
    up[17] := 87;
    low[18] := 101;
    up[18] := 69;
    low[19] := 114;
    up[19] := 82;
    low[20] := 116;
    up[20] := 84;
    low[21] := 121;
    up[21] := 89;
    low[22] := 117;
    up[22] := 85;
    low[23] := 105;
    up[23] := 73;
    low[24] := 111;
    up[24] := 79;
    low[25] := 112;
    up[25] := 80;
    low[26] := 91;
    up[26] := 123;
    low[27] := 93;
    up[27] := 125;
    low[28] := 10;
    up[28] := 10;
    low[30] := 97;
    up[30] := 65;
    low[31] := 115;
    up[31] := 83;
    low[32] := 100;
    up[32] := 68;
    low[33] := 102;
    up[33] := 70;
    low[34] := 103;
    up[34] := 71;
    low[35] := 104;
    up[35] := 72;
    low[36] := 106;
    up[36] := 74;
    low[37] := 107;
    up[37] := 75;
    low[38] := 108;
    up[38] := 76;
    low[39] := 59;
    up[39] := 58;
    low[40] := 39;
    up[40] := 34;
    low[41] := 96;
    up[41] := 126;
    low[43] := 92;
    up[43] := 124;
    low[44] := 122;
    up[44] := 90;
    low[45] := 120;
    up[45] := 88;
    low[46] := 99;
    up[46] := 67;
    low[47] := 118;
    up[47] := 86;
    low[48] := 98;
    up[48] := 66;
    low[49] := 110;
    up[49] := 78;
    low[50] := 109;
    up[50] := 77;
    low[51] := 44;
    up[51] := 60;
    low[52] := 46;
    up[52] := 62;
    low[53] := 47;
    up[53] := 63;
    low[55] := 42;
    up[55] := 42;
    low[57] := 32;
    up[57] := 32
END Keyboard1.
