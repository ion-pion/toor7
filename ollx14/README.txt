OLLX 14 - the shared Oberon-07 -> LLVM IR compiler (phone, computer, Toor7), 16.12.2026. Pion & Claude.

OLLX 13 + two Net functions, so one app can be a server and keep its interface (Toor7 A4, the three devices):
  Net.ListenAll(port)   like Net.Listen, but on every network (0.0.0.0), not only 127.0.0.1   (Romanian: AscultaToti)
  Net.Ready(s or c)     1 = Accept (listening socket) or Read (connection: bytes, or its end) will not wait, 0 = not yet
                        (poll with no waiting; Romanian: Gata). The frame loop asks Ready, so the screen never freezes.
Nothing else changed: XLG (runtime @oll.rlistenall, @oll.rready, declare @poll) and XLP (names, codes 66, 67).

native/   the compiler compiled by itself (OLLX.ELF, Linux x86-64, no C): built with OLLX 13's OLLX.ELF, then by itself;
          the .ll of the second and third round are equal (fixpoint). NetTest.Mod: ListenAll + Ready, answered curl
          on 127.0.0.1 and on the machine's network address, while counting 24 million idle loops in 4 s.
phone/    KitOll4.Mod + Ollx14-Byz7-1.zip: in Byz7, ruleaza /sdcard/Download/KitOll4.Mod (OLL3 on OLLX 14).
Rollback: ollx13/ (the phone kit KitOll3b.Mod is in ollx13/phone/).
