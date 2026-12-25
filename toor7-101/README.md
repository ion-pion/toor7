# Toor7-101 — files from the net, and Toor7 brings its next version itself (25 Dec 2026)

Starts from Toor7-99, through 100. Every program on this stick is ours, in Oberon and assembly.

- **Films** (100): MP4 (H.264, AAC or MP3) in NORA, the browser, and in JUNO, from the stick. The decoders are new, in Oberon. WebM (VP8, VP9) not yet.
- **Downloads** (101, AUTOLYCUS): a link to a file brings it, beside the pages, up to 2 GB; a line that breaks is taken up again from the same byte, also after a restart. The
  arrow at the right of NORA's tools opens the list.
- **A new version** (101, TITANIA): *Look for a new version of Toor7* reads `UPDATE.TXT` from the latest release here, brings the package, compares its SHA-256, writes only what is
  different and keeps the version before in the second row of the menu. The power may go at any moment.
- **VIOLA** (101): ILYRIUM. *Files*: a file under a password, ILYRIUM inside and ChaCha20-Poly1305 around it. *Words*: ILYRIUM v1 alone, the same as `ILYRIUM.ELF`; it has at most
  2^58 keys, so not for real secrets.
- **PORTIA** (101): Z7 Arch. Many files packed in one cube (`.z7c`), looked into, taken out, checked.
- **Repaired** (101): in 98, 99 and 100 a big file over plain http could come with holes in it.

**What was tried where.** All of it in QEMU (what exactly is in `sources/VERSIONS100.txt` and `VERSIONS101.txt`): among others the update from 101 to a pretended 102, with the power cut
ten times. **100 and 101 were not started on a real machine yet**; [Toor7-99](../toor7-99/) ran on the real laptop (ASUS, AMD) on 24 Dec 2026. The way to GitHub itself was not tried from inside
Toor7 yet. The installer was not tried on a real disk. No Wi-Fi and no microphone yet.

- `Toor7-101.pxp` — the stick package (Gate 1h, the kernels 101 / 100 / 89 / 77, Pixipogo, the Oberon); for the phone app [Stick 9](../stick9/)
- the ready 256 MB USB image (`toor7-101-usb.zip`) is in [the release v101](https://github.com/ion-pion/toor7/releases/tag/v101)
- `sources/` — everything: `python3 build_native.py` builds the kernel, `gate/bg1h.sh` the Gate, `oberon/build.sh` the Oberon

In the menu: 1 = Pixipogo, 2 = Toor7-100, the one before, 3 = the Oberon, 6 = the key test, M = the size of the screen, 8 and 9 = Toor7-89 and Toor7-77.
