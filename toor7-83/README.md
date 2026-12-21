# Toor7-83 — the repairs after the check of the repository (21 Dec 2026)

Starts from Toor7-82. See [`sources/VERSIONS83.txt`](sources/VERSIONS83.txt) for the details.

- **Gate 1b** on the stick: the laptop error "memory at 00100000 is taken by the firmware" is gone (the kernel is
  loaded into free memory and moved to 1 MB only after the firmware lets go of it)
- **Nora 50**: arrows, Page Up / Page Down, Space, Home / End scroll the page; Esc / Backspace go back
- **Synth 9c**: the keys and the piano fit short screens, and the synth no longer draws over its own sound rows
- **Keyboard1**: Page Up / Page Down; **Fat8**: the last Romanian names are English (same machine code)

Files:

- `Toor7-83.pxp` — the stick package (Gate 1b, Limine fallback, kernels 83 / 82 / 77, Pixipogo, the tools); for Stick 8
- the ready 64 MB USB image (`toor7-83-usb.zip`) is in [the release v83](https://github.com/ion-pion/toor7/releases/tag/v83)
- `sources/` — the kernel, `gate/` (Gate 1b), `pixipogo/`, `llx/`, `native/` (OLLX), `wifi/`

Back: Toor7-82 and Toor7-77 are in the boot menu.
