# Toor7-84 — the key queue (21 Dec 2026)

Starts from Toor7-83. See [`sources/VERSIONS84.txt`](sources/VERSIONS84.txt).

No key is lost any more when you type fast. Every fairy's input now has a ring of the last 32 keys
(slot 31 = `KEYQ`, slots 32..63); the kernel passes on every key (`Keyboard1.Forward`), and Pixipogo reads them one by
one (`Keys1.Take`). Old fairies still see the last key in slot 15.

- `Toor7-84.pxp` — the stick package (Gate 1b, kernels 84 / 83 / 77, Pixipogo, the tools, `KEYTEST.ELF`); for Stick 8
- the ready 64 MB USB image (`toor7-84-usb.zip`) is in [the release v84](https://github.com/ion-pion/toor7/releases/tag/v84)
- `sources/` — as in 83, plus `keytest/` (the small fairy that prints each key it takes)

Back: Toor7-83 and Toor7-77 are in the boot menu. On Fedora: [`../fedora-f4/`](../fedora-f4/).
