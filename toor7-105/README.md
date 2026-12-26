# Toor7-105 — lavender (26 Dec 2026)

Starts from [Toor7-104](../toor7-104/), the first one that lives alone on the disk of a real laptop. Every program on this stick is ours, in Oberon and assembly.

- **Nora** (Nora50.Mod) looks like the browsers of today, in the colour of lavender: tabs (12), back, forward, again, start, the address with its lock and its star, suggestions while you write, menus on
  the three dots and on the right button, a first page with lavender in a light wind. Letters as wide as they are, bold, lists, quotes, code. Ctrl+T W Tab L R F D, Ctrl + - 0, Ctrl+1 … 9. The page `nora:help` tells the rest.
  Lavender at night, and the colours from before, are in the menu.
- **Ariel, written** (SynthT1.Mod): the synth as four texts, after the Oberon. *Sound.Text* is the sound: change a word or a number (the wheel does it too) and hear it. *Song.Text* is the song: `C4:1` is a note of one beat,
  `C4+E4+G4:2` a chord, `3,2,5:1` a node of the cube. *Song.Record* writes what you play. *Synth.Tool* holds the commands; a click on an underlined word does it. *Synth.Screens* is the synth as it was.
- **The keys of the machine are a piano**: Z S X D C … and Q 2 W 3 E …, several at once, as long as they are held; Space is the pedal. For this the kernel tells a fairy which keys are down.
- **A slow stick** is waited for up to 20 seconds (it was 2), and "the stick is full" is said only when it is full.

**What was tried where.** 104, from which this starts, runs on the laptop. 105 was tried in a simulator (14 times 1200 random clicks and keys) and in QEMU, **not yet on a real machine**; among others, the way the laptop
will take it: Toor7-104 alone on the disk, Titania brings 105.

- `Toor7-105.pxp` — the stick package (Gate 1j, the kernels 105 / 104 / 89 / 77, Pixipogo, the Oberon); for the phone app [Stick 9](../stick9/). A Toor7-101 or newer brings it by itself (TITANIA)
- the ready 256 MB USB image (`toor7-105-usb.zip`) is in [the release v105](https://github.com/ion-pion/toor7/releases/tag/v105)
- `sources/` — everything, with the notes of every version: `python3 build_native.py` builds the kernel, `gate/bg1j.sh` the Gate, `oberon/build.sh` the Oberon

**Careful with the installer**: "alone" erases the whole disk, the other system too, and there is no way back.

In the menu: 1 = Pixipogo, 2 = Toor7-104, the way back, 3 = the Oberon, 6 = the key test, S = the other system, I = the installer, M = the size of the screen, O = off.
