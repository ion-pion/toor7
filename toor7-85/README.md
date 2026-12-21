# Toor7-85 — sound on bare metal (21 Dec 2026)

Starts from Toor7-84. See [`sources/VERSIONS85.txt`](sources/VERSIONS85.txt).

ARIEL, the synth of Pixipogo, now sounds on Toor7 itself. The kernel's HD Audio driver (`Sound1`) plays the same
"SUN2" ring of samples that the phone and Fedora windows play: the 20 rows under a fairy's picture. Pixipogo needed no
new interface, only two fixes: the 3D frame no longer covers those rows, and the synth writes further ahead when a slow
machine makes the card run dry.

- `Toor7-85.pxp` — the stick package (Gate 1b, kernels 85 / 84 / 77, Pixipogo, the tools); for Stick 8
- the ready 64 MB USB image (`toor7-85-usb.zip`) is in [the release v85](https://github.com/ion-pion/toor7/releases/tag/v85)
- `sources/` — as in 84, with `Sound1`, `KSound`, `kernel.S`, `pixipogo/Synth9`, `pixipogo/OllGL7`, `pixipogo/CubN58` changed

Back: Toor7-84 and Toor7-77 are in the boot menu.
