MODULE Wifi1;  (* WIFI 1 (15 dec 2026): the first step of the Wi-Fi of Toor7 - finding the card and waking it up.
     The shell command "wifi" (Kernel1) calls Probe:
       - lists the network cards on the PCI bus (class 02): on the laptop the Realtek 10ec:8136 (wired) and the
         Atheros 168c:0036 (AR9565, Wi-Fi); in QEMU the Intel e1000 8086:100e;
       - for an Atheros card: memory + bus master on, BAR0, then it wakes the chip (AR_RTC_FORCE_WAKE) and reads
         its revision (AR_SREV): the AR9565 must answer with MAC version 2C0H.
     It changes nothing else and sends nothing on the air. What comes next (they need this card to answer first):
       the AR9565 init values and calibration, the receive/transmit rings, scanning, then the WPA2 handshake
       with Wpa2 (the cryptography is ready and tested).
     Register names as in the Linux ath9k driver (reg.h), so the two can be compared.
     Pion & Claude, 15.12.2026 *)

  IMPORT SYSTEM, Out;

  CONST
    WAREG = 4004H; RTCRESET = 7040H; RTCSTATUS = 7044H; FORCEWAKE = 704CH; SREV = 4020H;
    ATHEROS = 168CH;

  PROCEDURE Pci(b, s, f, reg: INTEGER): INTEGER;
  BEGIN SYSTEM.OUT32(0CF8H, LSL(1, 31) + b * 65536 + s * 2048 + f * 256 + reg)
    RETURN SYSTEM.IN32(0CFCH)
  END Pci;

  PROCEDURE PciWrite(b, s, f, reg, v: INTEGER);
  BEGIN SYSTEM.OUT32(0CF8H, LSL(1, 31) + b * 65536 + s * 2048 + f * 256 + reg); SYSTEM.OUT32(0CFCH, v)
  END PciWrite;

  PROCEDURE Hex(v, n: INTEGER);   (* n hex digits *)
    VAR d: ARRAY 17 OF CHAR; t: ARRAY 9 OF CHAR; i: INTEGER;
  BEGIN d := "0123456789ABCDEF";
    FOR i := n - 1 TO 0 BY -1 DO t[i] := d[v MOD 16]; v := (v - v MOD 16) DIV 16 END;
    FOR i := 0 TO n - 1 DO Out.Char(t[i]) END
  END Hex;

  PROCEDURE Wait(n: INTEGER);   (* about n microseconds: port 80H takes ~1 us to read *)
    VAR i, x: INTEGER;
  BEGIN FOR i := 1 TO n DO x := SYSTEM.IN8(80H) END
  END Wait;

  PROCEDURE Atheros(b, s, f, id: INTEGER);
    VAR bar, hi, base, v, i, ver, rev: INTEGER;
  BEGIN
    bar := Pci(b, s, f, 10H); hi := 0;
    IF bar MOD 8 DIV 2 = 2 THEN hi := Pci(b, s, f, 14H) END;   (* a 64-bit BAR *)
    base := bar - bar MOD 16;
    Out.String("Wifi1:   BAR0 "); Hex(hi, 8); Hex(base, 8); Out.Ln;
    IF (hi # 0) OR (base = 0) THEN
      Out.String("Wifi1:   the registers are above 4 GB (or not set): this step stops here"); Out.Ln
    ELSE
      PciWrite(b, s, f, 4, Pci(b, s, f, 4) MOD 65536 DIV 8 * 8 + 6);   (* memory + bus master; no IO *)
      v := SYSTEM.GET32(base + RTCSTATUS);
      Out.String("Wifi1:   RTC status before: "); Hex(v, 8); Out.Ln;
      SYSTEM.PUT32(base + FORCEWAKE, 3);   (* AR_RTC_FORCE_WAKE_EN | AR_RTC_FORCE_WAKE_ON_INT *)
      i := 0; v := SYSTEM.GET32(base + RTCSTATUS);
      WHILE (v MOD 16 # 2) & (i < 2000) DO Wait(10); v := SYSTEM.GET32(base + RTCSTATUS); INC(i) END;   (* AR_RTC_STATUS_ON *)
      IF v MOD 16 # 2 THEN   (* Toor7-89: on the laptop it stayed off (31H: "shut down"): the power-on reset, as ath9k does it *)
        Out.String("Wifi1:   asleep ("); Hex(v, 8); Out.String("): power-on reset"); Out.Ln;
        v := SYSTEM.GET32(base + WAREG);
        IF ~ODD(v DIV 16384) THEN v := v + 16384 END;   (* AR_WA_D3_L1_DISABLE *)
        IF ~ODD(v DIV 16) THEN v := v + 16 END;         (* AR_WA_ASPM_TIMER_BASED_DISABLE *)
        SYSTEM.PUT32(base + WAREG, v); Wait(10);
        SYSTEM.PUT32(base + FORCEWAKE, 3);
        SYSTEM.PUT32(base + RTCRESET, 0); Wait(10); SYSTEM.PUT32(base + RTCRESET, 1);
        i := 0; v := SYSTEM.GET32(base + RTCSTATUS);
        WHILE (v MOD 16 # 2) & (i < 10000) DO Wait(10); v := SYSTEM.GET32(base + RTCSTATUS); INC(i) END
      END;
      IF v MOD 16 = 2 THEN Out.String("Wifi1:   the chip is awake (") ELSE Out.String("Wifi1:   the chip did not wake up (") END;
      Hex(v, 8); Out.String(" after "); Out.Int(i * 10, 0); Out.String(" us)"); Out.Ln;
      v := SYSTEM.GET32(base + SREV);
      Out.String("Wifi1:   AR_SREV "); Hex(v, 8);
      IF v MOD 256 = 0FFH THEN   (* AR9003 and newer: version in bits 18..31 (kept in place, DIV 1000H: 2C0H), revision in bits 8..11 *)
        ver := v DIV 262144 MOD 16384 * 64; rev := v DIV 256 MOD 16;
        Out.String(" - MAC version "); Hex(ver, 3); Out.String(", revision "); Out.Int(rev, 0);
        IF ver = 2C0H THEN Out.String(" = AR9565") END
      END;
      Out.Ln
    END
  END Atheros;

  PROCEDURE Probe*;
    VAR b, s, f, id, cl, n, fs: INTEGER;
  BEGIN n := 0;
    Out.String("Wifi1: network cards on the PCI bus:"); Out.Ln;
    FOR b := 0 TO 255 DO FOR s := 0 TO 31 DO
      fs := 0;
      IF Pci(b, s, 0, 0) MOD 65536 # 0FFFFH THEN
        fs := 1; IF Pci(b, s, 0, 0CH) DIV 65536 MOD 256 DIV 128 = 1 THEN fs := 8 END   (* a multi-function device *)
      END;
      FOR f := 0 TO fs - 1 DO
        id := Pci(b, s, f, 0);
        IF id MOD 65536 # 0FFFFH THEN
          cl := Pci(b, s, f, 8) DIV 16777216 MOD 256;
          IF cl = 2 THEN
            INC(n);
            Out.String("Wifi1: "); Out.Int(b, 0); Out.Char(":"); Out.Int(s, 0); Out.Char("."); Out.Int(f, 0); Out.Char(" ");
            Hex(id MOD 65536, 4); Out.Char(":"); Hex(id DIV 65536 MOD 65536, 4);
            IF id MOD 65536 = ATHEROS THEN Out.String("  Atheros (Wi-Fi)") END;
            Out.Ln;
            IF id MOD 65536 = ATHEROS THEN Atheros(b, s, f, id DIV 65536 MOD 65536) END
          END
        END
      END
    END END;
    IF n = 0 THEN Out.String("Wifi1: no network card found"); Out.Ln END
  END Probe;

END Wifi1.
