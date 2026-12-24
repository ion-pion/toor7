# Toor7-99 — a face made for a laptop (24 Dec 2026)

Starts from Toor7-97, through 98. Every program on this stick is ours, in Oberon and assembly.

- **Screens for a laptop** (99): until now Pixipogo was the screen of a phone, stretched. On a screen 1000 points wide or more: a desk with the clock at the left and the cube
  at the right, the fairies in one row that stays at the bottom of nearly every screen, lists and texts in columns.
- **Smooth letters and shapes** (99): drawn from strokes, at any size, with soft edges, instead of squares of 2, 3 or 4 points.
- **Nora on the net** (98): the browser of Pixipogo uses the kernel's own network, over the cable. Pages, pictures, forms, cookies, scripts; a link to a file keeps it on
  the stick, in the folder of its kind. HTTPS is our own (TLS 1.2 and 1.3; x25519, P-256, P-384).
- **The certificates** (98): three that were not from Mozilla's list are out; 111 remain, compared one by one.
- **Deleting** (98): files are really deleted now.
- **A quiet start** (99), and a switch for it in TITANIA (settings).

The package is **99b**: 99 without `WEB2.ELF`, an old trial that nothing starts and that still had the old list of certificates inside.

**What was tried where.** All of it in QEMU (what exactly is in `sources/VERSIONS98.txt` and `VERSIONS99.txt`). **On the real laptop** (ASUS, AMD), on 24 Dec 2026 in the evening:
the desk at 43 frames a second, the touchpad, TITANIA, PHILOMEL playing a song, and NORA on the internet through the wired card (Realtek), with a news page of that day and its
pictures over HTTPS. The installer was not tried on a real disk.
There is no player for films, no Wi-Fi and no microphone yet.

- `Toor7-99b.pxp` — the stick package (Gate 1h, the kernels 99 / 89 / 77, Pixipogo, the Oberon); for the phone app [Stick 9](../stick9/)
- the ready 64 MB USB image (`toor7-99b-usb.zip`) is in [the release v99](https://github.com/ion-pion/toor7/releases/tag/v99)
- `sources/` — everything: `python3 build_native.py` builds the kernel, `gate/bg1h.sh` the Gate, `oberon/build.sh` the Oberon

In the menu: 1 = Pixipogo, 2 = the Oberon, 5 = the key test, M = the size of the screen, 7 = Toor7-89, the way back.
