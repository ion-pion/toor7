MODULE Font1;  (* FONT 1 (15 dec 2026): English edition of Litere2 - 6x11 letters (ASCII 32..126, from DejaVu Sans Mono, as in Cub3D),
     for the Toor7 kernel and the programs on top of it. Letter c, row r (0..10): Row(c, r), 6 bits,
     bit 5 = the left column. Made automatically from font27.h; |, $ and the apostrophe drawn by hand (they were missing from the table).
     Pion & Claude, 10.12.2026 / 15.12.2026 *)

  IMPORT Screen;

  VAR f: ARRAY 95 * 3 OF INTEGER;

  PROCEDURE Row*(c: CHAR; r: INTEGER): INTEGER;   (* 6 bits; 0 for what is not a letter *)
    VAR k, v: INTEGER;
  BEGIN v := 0; k := ORD(c) - 32;
    IF (k >= 0) & (k < 95) & (r >= 0) & (r < 11) THEN v := ASR(f[k * 3 + r DIV 5], 6 * (r MOD 5)) MOD 64 END
    RETURN v
  END Row;

  (* one letter of s, from i on (then i is after it): what is not ASCII comes as UTF-8, and is drawn without its marks *)
  PROCEDURE Letter(s: ARRAY OF CHAR; VAR i: INTEGER): CHAR;
    VAR c, u, d: INTEGER; r: CHAR; t: ARRAY 97 OF CHAR;
  BEGIN r := s[i]; c := ORD(r); INC(i);
    IF c >= 80H THEN
      r := "?"; u := 0; d := 0; IF c >= 0F0H THEN u := c MOD 8; d := 3 ELSIF c >= 0E0H THEN u := c MOD 16; d := 2 ELSIF c >= 0C0H THEN u := c MOD 32; d := 1 END;
      WHILE (d > 0) & (i < LEN(s)) & (ORD(s[i]) DIV 64 = 2) DO u := u * 64 + ORD(s[i]) MOD 64; INC(i); DEC(d) END;
      IF (u >= 0A0H) & (u < 100H) THEN t := "???????????<?-??o??????.???>????AAAAAAACEEEEIIIIDNOOOOOxOUUUUY?saaaaaaaceeeeiiiidnooooo?ouuuuy?y"; r := t[u - 0A0H]
      ELSIF (u >= 100H) & (u < 160H) THEN t := "AaAaAaCcCcCcCcDdDdEeEeEeEeEeGgGgGgGgHhHhIiIiIiIiIi??JjKk?LlLlLl??LlNnNnNn???OoOoOoOoRrRrRrSsSsSs"; r := t[u - 100H]
      ELSIF (u >= 160H) & (u < 180H) THEN t := "SsTtTt??UuUuUuUuUuUuWwYyYZzZzZz?"; r := t[u - 160H]
      ELSIF u = 218H THEN r := "S" ELSIF u = 219H THEN r := "s" ELSIF u = 21AH THEN r := "T" ELSIF u = 21BH THEN r := "t"
      ELSIF (u >= 2010H) & (u <= 2015H) THEN r := "-" ELSIF (u >= 2018H) & (u <= 201BH) THEN r := 27X ELSIF (u >= 201CH) & (u <= 201FH) THEN r := 22X
      END
    END
    RETURN r
  END Letter;

  (* text s at x, y (the top corner), letters enlarged z times; only the letter pixels are drawn *)
  PROCEDURE Write*(x, y: INTEGER; s: ARRAY OF CHAR; c, z: INTEGER);
    VAR i, r, k, v, a, b: INTEGER; h: CHAR;
  BEGIN i := 0;
    WHILE (i < LEN(s)) & (s[i] # 0X) DO
      h := Letter(s, i);
      FOR r := 0 TO 10 DO
        v := Row(h, r);
        IF v # 0 THEN
          FOR k := 0 TO 5 DO
            IF ODD(ASR(v, 5 - k)) THEN
              FOR a := 0 TO z - 1 DO FOR b := 0 TO z - 1 DO Screen.Put(x + k * z + b, y + r * z + a, c) END END
            END
          END
        END
      END;
      x := x + 7 * z
    END
  END Write;

  PROCEDURE Width*(s: ARRAY OF CHAR; z: INTEGER): INTEGER;   (* how wide the text comes out *)
    VAR i, n: INTEGER; h: CHAR;
  BEGIN i := 0; n := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO h := Letter(s, i); INC(n) END
    RETURN n * 7 * z
  END Width;

BEGIN
    f[33] := 68157440; f[34] := 16671; f[35] := 0;   (* +, drawn by hand (Toor7 shell) *)
    f[48] := 373866496; f[49] := 3220634; f[50] := 0;   (* 0, drawn by hand (Toor7 shell) *)
    f[270] := 503316480; f[271] := 7930626; f[272] := 0;   (* z, drawn by hand (Toor7 shell) *)
    f[21] := 68173824; f[22] := 0; f[23] := 0;   (* ', drawn by hand (Toor7 shell) *)
    f[6] := 340869120; f[7] := 0; f[8] := 0;   (* ", drawn by hand (Toor7 shell) *)
    f[3] := 204521472;
    f[4] := 3145996;
    f[9] := 522756096;
    f[10] := 5328840;
    f[12] := 276299776;
    f[13] := 7872924;
    f[15] := 446791680;
    f[16] := 1594764;
    f[18] := 406896640;
    f[19] := 8333789;
    f[24] := 136331520;
    f[25] := 68190728;
    f[27] := 68190720;
    f[28] := 136331524;
    f[30] := 204546048;
    f[31] := 18;
    f[37] := 204472320;
    f[38] := 8;
    f[40] := 768;
    f[43] := 3145728;
    f[45] := 67641344;
    f[46] := 272663044;
    f[51] := 68272128;
    f[52] := 7880964;
    f[54] := 38387712;
    f[55] := 7930372;
    f[57] := 38387712;
    f[58] := 7872652;
    f[60] := 37249024;
    f[61] := 536530;
    f[63] := 474079232;
    f[64] := 7348354;
    f[66] := 272687104;
    f[67] := 3744926;
    f[69] := 101310464;
    f[70] := 2130180;
    f[72] := 306831360;
    f[73] := 7939214;
    f[75] := 306823168;
    f[76] := 7348382;
    f[78] := 201326592;
    f[79] := 3145728;
    f[81] := 201326592;
    f[82] := 204472320;
    f[83] := 8;
    f[84] := 202113024;
    f[85] := 13104;
    f[87] := 1056964608;
    f[88] := 4032;
    f[90] := 213909504;
    f[91] := 197379;
    f[93] := 101310464;
    f[94] := 2097668;
    f[96] := 658825216;
    f[97] := 278829673;
    f[98] := 14;
    f[99] := 137412608;
    f[100] := 8726418;
    f[102] := 306831360;
    f[103] := 7943326;
    f[105] := 272687104;
    f[106] := 3736592;
    f[108] := 306823168;
    f[109] := 7414930;
    f[111] := 272752640;
    f[112] := 7930910;
    f[114] := 272756736;
    f[115] := 4260894;
    f[117] := 272687104;
    f[118] := 3744950;
    f[120] := 306782208;
    f[121] := 4793502;
    f[123] := 204595200;
    f[124] := 7914252;
    f[126] := 34136064;
    f[127] := 7364738;
    f[129] := 475078656;
    f[130] := 5055772;
    f[132] := 272695296;
    f[133] := 8193040;
    f[135] := 768552960;
    f[136] := 8788077;
    f[138] := 443097088;
    f[139] := 4810130;
    f[141] := 306757632;
    f[142] := 3220626;
    f[144] := 323870720;
    f[145] := 4260894;
    f[147] := 306757632;
    f[148] := 37299346;
    f[150] := 306831360;
    f[151] := 4531356;
    f[153] := 273268736;
    f[154] := 7938188;
    f[156] := 204730368;
    f[157] := 3195660;
    f[159] := 306782208;
    f[160] := 7939218;
    f[162] := 306843648;
    f[163] := 3195666;
    f[165] := 763760640;
    f[166] := 4794285;
    f[168] := 206123008;
    f[169] := 12919564;
    f[171] := 206254080;
    f[172] := 3195660;
    f[174] := 67760128;
    f[175] := 8192516;
    f[177] := 136348416;
    f[178] := 203457032;
    f[180] := 138477568;
    f[181] := 34095368;
    f[183] := 68174592;
    f[184] := 202391812;
    f[186] := 309903360;
    f[191] := 63;
    f[192] := 33280;
    f[195] := 503316480;
    f[196] := 7939970;
    f[198] := 507577344;
    f[199] := 7939218;
    f[201] := 234881024;
    f[202] := 3736592;
    f[204] := 503849088;
    f[205] := 7939218;
    f[207] := 234881024;
    f[208] := 3737490;
    f[210] := 505463168;
    f[211] := 2130440;
    f[213] := 503316480;
    f[214] := 41493650;
    f[215] := 28;
    f[216] := 507577344;
    f[217] := 4793490;
    f[219] := 469762304;
    f[220] := 7880964;
    f[222] := 469762304;
    f[223] := 68174084;
    f[224] := 24;
    f[225] := 306250752;
    f[226] := 5056276;
    f[228] := 136349184;
    f[229] := 1606152;
    f[231] := 1040187392;
    f[232] := 9853309;
    f[234] := 503316480;
    f[235] := 4793490;
    f[237] := 503316480;
    f[238] := 7939218;
    f[240] := 503316480;
    f[241] := 276374674;
    f[242] := 16;
    f[243] := 503316480;
    f[244] := 41493650;
    f[245] := 2;
    f[246] := 251658240;
    f[247] := 2130440;
    f[249] := 503316480;
    f[250] := 7873296;
    f[252] := 505446400;
    f[253] := 3703304;
    f[255] := 301989888;
    f[256] := 7939218;
    f[258] := 301989888;
    f[259] := 3196050;
    f[261] := 553648128;
    f[262] := 4843425;
    f[264] := 301989888;
    f[265] := 4768524;
    f[267] := 301989888;
    f[268] := 137413266;
    f[269] := 24;
    f[273] := 135283072;
    f[274] := 101728792;
    f[279] := 69240320;
    f[280] := 404783366;
    f[283] := 408;
    f[276] := 136348168;   (* | *)
    f[277] := 136348168;   (* | *)
    f[278] := 8;   (* | *)
    f[12] := 480371200;   (* $ *)
    f[13] := 2343562;   (* $ *)
    f[14] := 0;   (* $ *)
END Font1.
