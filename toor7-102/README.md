# Toor7-102 — alone on the disk of the laptop, and switching off (25 Dec 2026)

Starts from [Toor7-101](../toor7-101/). Every program on this stick is ours, in Oberon and assembly.

- **The installer**: the key I in the boot menu, or TITANIA, *The disk*. *Next to* the system that is there, as since 91: one folder on its boot partition, nothing deleted. Or
  *alone*: **the whole disk is erased** and belongs to Toor7. It shows the disk and what is on it, and does nothing until the word ERASE is written. It compares every file
  with the stick, and after that the stick is not needed. A disk on USB is never offered.
- **Switching off**: the sign on the desk, at the right, at the top; TITANIA; the word `off` on F1 or from the phone; the key O in the boot menu.
- **Updates on the disk** bring the Gate too.
- **Large disks**: up to 1024 GB of a disk; what is free is counted little by little.

**What was tried where.** All of it in QEMU (what exactly is in `sources/VERSIONS102.txt`): disks from 3 GB to 3 TB, a pretended Fedora, the power cut in the middle, two disks inside. **Nothing of
it on a real machine yet**; [Toor7-99](../toor7-99/) ran on the real laptop (ASUS, AMD) on 24 Dec 2026. Before giving Toor7 a whole disk, save what is on it.
Not yet: NVMe disks and RAID mode (the installer says so and changes nothing), the battery, USB keyboards, Wi-Fi.

- `Toor7-102.pxp` — the stick package (Gate 1i, the kernels 102 / 101 / 89 / 77, Pixipogo, the Oberon); for the phone app [Stick 9](../stick9/). A Toor7-101 brings it by itself (TITANIA)
- the ready 256 MB USB image (`toor7-102-usb.zip`) is in [the release v102](https://github.com/ion-pion/toor7/releases/tag/v102)
- `sources/` — everything: `python3 build_native.py` builds the kernel, `gate/bg1i.sh` the Gate, `oberon/build.sh` the Oberon

In the menu: 1 = Pixipogo, 2 = Toor7-101, the one before, 3 = the Oberon, 6 = the key test, I = the installer, M = the size of the screen, O = off.
