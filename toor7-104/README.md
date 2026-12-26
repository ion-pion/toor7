# Toor7-104 — back to the stick (26 Dec 2026)

Starts from Toor7-103, which did not have a folder of its own here, and [Toor7-102](../toor7-102/). Every program on this stick is ours, in Oberon and assembly.

- **The installer no longer goes into GRUB** (104, Gate 1j). In 102, START THE INSTALLER started the laptop again, and the laptop took its own disk first. Now the Gate asks the firmware (`BootNext`) that
  the next start is from the stick again. The boot list itself is not changed; without the stick the laptop starts as always. If the stick stays in when Toor7 is switched off, the next start is from the stick too.
- **The films** (103): a picture made with the phone upright is turned as the phone was held; F fills the screen; against the stutter, a decoder 1.7 to 1.9 times as fast on one processor,
  a screen painted only when there is a new picture, and **the second processor** at work; I tells how it goes.

**What was tried where.** What was wrong on the laptop with the versions before is what 103 and 104 are for. They were checked in QEMU only (104 with a pretended GRUB first in the boot list). **Not yet on a real machine**:
whether the firmware of the laptop listens to `BootNext` is not known. If it does not: Esc (or F12) at the first picture, choose the stick; the installer waits there for an hour.

**Careful with the installer**: "alone" erases the whole disk, the other system too, and there is no way back.

- `Toor7-104.pxp` — the stick package (Gate 1j, the kernels 104 / 102 / 89 / 77, Pixipogo, the Oberon); for the phone app [Stick 9](../stick9/). A Toor7-101 or newer brings it by itself (TITANIA)
- the ready 256 MB USB image (`toor7-104-usb.zip`) is in [the release v104](https://github.com/ion-pion/toor7/releases/tag/v104)
- `sources/` — everything, with the notes of every version: `python3 build_native.py` builds the kernel, `gate/bg1j.sh` the Gate, `oberon/build.sh` the Oberon

In the menu: 1 = Pixipogo, 2 = Toor7-102, the way back, 3 = the Oberon, 6 = the key test, S = the other system, I = the installer, M = the size of the screen, O = off.
