# Toor7-89 — a calm picture, and real AMD machines (22 Dec 2026)

Starts from Toor7-85, through 86, 87 and 88 (made the same day, on the way to the real laptop).

- **The freeze on AMD processors is mended (88).** The kernel had it from the first version: after a system call the program
  went on with a stack selector that Intel corrects by itself and AMD does not. The first clock tick that met a program at
  work stopped the machine. [`sources/VERSIONS88.txt`](sources/VERSIONS88.txt) tells how it was found.
- **A calm picture (89).** The kernel no longer wipes the screen before every frame, and copies it row by row in one piece:
  46 -> 63 frames a second on the laptop.
- **Sound on machines with two sound cards (88).** The driver goes on to the next card when the first has no speaker (often it is HDMI).
- **Faults show on the screen (88)**, not only on the serial port.
- **Programs load faster (86)**: read once, in blocks.
- **Gate 1e**: starts from a stick without `limine.conf` too, sees a stick plugged in later.

Checked on a real laptop (ASUS, AMD): Pixipogo with sound, Init3, the BusyBox shell, wired network. Not yet: the Wi-Fi card.

- `Toor7-89.pxp` — the stick package (Gate 1e, kernels 89 / 88 / 77, Pixipogo, the tools); for Stick 8
- the ready 64 MB USB image (`toor7-89-usb.zip`) is in [the release v89](https://github.com/ion-pion/toor7/releases/tag/v89)
- `sources/` — everything; `python3 build_native.py` builds the kernel, `gate/bg1e.sh` the Gate

Back: Toor7-88 is in the boot menu.
