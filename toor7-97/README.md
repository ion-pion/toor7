# Toor7-97 — gold on violet, and an Oberon of its own (24 Dec 2026)

Starts from Toor7-89, through 90 … 96 (23 and 24 Dec 2026). Every program on this stick is ours, in Oberon and assembly: BusyBox and Limine are gone.

- **The Oberon** (93): texts, commands in the texts, modules in the cells of a cube. A click on an underlined word does it; the compiler is one of the modules.
  Files from the net and from the other machines of the house, a search in all the texts (94), music and pictures (95).
- **The files of the house** (91): `http://toor7.local/files` from the phone or the computer - send, open, listen.
- **The installer** (91): the key I in the menu puts Toor7 into one folder of the disk, next to the other system; D takes it out again.
- **Pixipogo** (90): the keyboard everywhere; the MP3 decoder, the pictures and the books are really there, in Oberon.
- **The whole screen** (96): the Gate asks the panel for its size; M in the menu chooses another one.
- **Every screen in the colours of Byz7** (97): dark violet and gold, from the boot menu to the pages for the phone.

**What was tried where.** All of it in QEMU (what exactly is in `sources/VERSIONS90.txt` … `VERSIONS97.txt`). On the real laptop (ASUS, AMD): Toor7-95, on 24 Dec 2026 -
picture, sound, keyboard, touchpad, network, Pixipogo and the Oberon. Then 97 itself, the same day: the Oberon, Init3, Pixipogo; Nora did not reach the internet there (put right in [98](../toor7-99/));
the installer was not tried on a real disk.

- `Toor7-97.pxp` — the stick package (Gate 1h, the kernels 97 / 89 / 77, Pixipogo, the Oberon); for the phone app [Stick 9](../stick9/)
- the ready 64 MB USB image (`toor7-97-usb.zip`) is in [the release v97](https://github.com/ion-pion/toor7/releases/tag/v97)
- `sources/` — everything: `python3 build_native.py` builds the kernel, `gate/bg1h.sh` the Gate, `oberon/build.sh` the Oberon

**Certificates.** This version trusts three certificates that are not in Mozilla's list (they came in by mistake). To go on the net use [Toor7-99](../toor7-99/); the story is in the main README.

Back: Toor7-89 with its own Pixipogo is in the boot menu (row 7).
