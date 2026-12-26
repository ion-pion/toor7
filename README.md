# Toor7

**Toor7** is a small, standalone x86-64 operating system kernel written **only in assembly and Oberon**, with no C.
The name is *root* spelled backwards. It boots from a USB stick through its own UEFI loader, **Toor7 Gate**
(Oberon + assembly), and it carries **Pixipogo**, a desktop of "fairies" (programs) written in Oberon, and **an Oberon system
of its own**, after Wirth and Gutknecht: texts, commands in the texts, and modules that live in the cells of a cube, 7 x 7 x 7.

Current version: **Toor7-105** (26 Dec 2026), in [`toor7-105/`](toor7-105/). Every program on its stick is ours, in Oberon and assembly.

![Toor7-105: Nora in lavender, a page in a tab, the synth written as texts with its keys, Nora's help](docs/toor7-105.png)

*Toor7-105 in QEMU: Nora's first page and a page in another tab; Ariel, the synth, written as texts, with a song that plays (the notes that sound are lit in the text and on the keys);
the page on which Nora tells how she works.*

![Toor7-102: the desk, Titania and the disk, the installer, the Gate from the disk](docs/toor7-102.png)

*Toor7-102 in QEMU: the desk with the sign for switching off, Titania (which disk is in the laptop), the installer (next to another system, or the whole disk), the Gate and Titania
after that, from the disk, without the stick.*

![Toor7-99 on a real laptop](docs/laptop-99.jpg)

*24 Dec 2026: Toor7-99 on a real machine, an old ASUS laptop with an AMD processor, with no other system under it. The same evening Nora opened a news page of that
day on it, with its pictures, over our own network and our own HTTPS. ([The first time it ran there](docs/laptop.jpg): 22 Dec 2026, Toor7-89.)*

## Try it

- **Toor7-105**, the newest: `toor7-105-usb.zip` from [the release v105](https://github.com/ion-pion/toor7/releases/tag/v105). Nora in the colour of lavender, with tabs, menus and a first page;
  the synth written as texts, as in the Oberon, with the keys of the machine as a piano. Checked in QEMU, **not yet on a real machine**.
- **Toor7-104**, the newest that ran on a real laptop: `toor7-104-usb.zip` from [the release v104](https://github.com/ion-pion/toor7/releases/tag/v104). On 26 Dec 2026 an ASUS laptop with an AMD processor
  got it from the net by itself (Titania), and then its installer gave Toor7 the whole disk (466 GB, SATA): the laptop starts from it, alone, without a stick. It is the first installation on a real
  disk that we know of.
- **Toor7-99**: `toor7-99b-usb.zip` from [the release v99](https://github.com/ion-pion/toor7/releases/tag/v99). On 24 Dec 2026:
  the desk at 43 frames a second, the touchpad, the music player, Nora on the internet through the wired card (Realtek).
- **Toor7-89**, an older way back: `toor7-89-usb.zip` from [the release v89](https://github.com/ion-pion/toor7/releases/tag/v89).

Unzip it: you get an image of 256 MB (64 MB for 99 and 89; FAT32, with the Gate, the kernel, Pixipogo and, since 93, the Oberon).

**On a real PC** (UEFI, x86-64): write the image to a USB stick with [balenaEtcher](https://etcher.balena.io),
[Rufus](https://rufus.ie) (DD mode) or `dd`, then boot from the stick. Secure Boot must be off.
The Gate shows a menu (Up/Down and Enter, or a digit; since 96 the key M chooses the size of the screen). Ctrl+Alt+Del reboots.
In the menu of 105: 1 = Pixipogo, 2 = Toor7-104 (the way back), 3 = the Oberon (start with a click on `Hello.Do`), 6 = the key test, I = the installer, O = switch off.

**On the disk** (optional; the key I in the menu, or TITANIA, *The disk*): *next to* the system that is there (one folder on its boot partition, nothing deleted), or **alone: the whole disk is
erased**, everything on it, and belongs to Toor7. The installer shows the disk and asks; for the whole disk it wants the word ERASE. There is no way back from that one, so save what you need
first. SATA disks (AHCI) only.

**In QEMU** (the kernel looks for its files on a USB stick, so attach the image as one):

```sh
qemu-system-x86_64 -machine q35 -m 1024 \
  -drive if=pflash,format=raw,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd \
  -device qemu-xhci -drive if=none,id=st,format=raw,file=toor7-105.img -device usb-storage,drive=st \
  -netdev user,id=n0,hostfwd=tcp:127.0.0.1:8080-:80 -device e1000,netdev=n0 -serial stdio
```

Then open `http://127.0.0.1:8080/` for the 3D file space (the Cube), `/files` to send, open and listen to files, `/terminal` for commands and `/update` for updates
(the password is printed on the serial line and kept in `PIXIPOGO/PASSWORD.TXT`).

From a phone: each release also has a `.pxp`, one package that the **Stick 9** app ([`stick9/`](stick9/), for Byz7) writes to the stick.

**The next versions.** From 101 on Toor7 looks for them itself: TITANIA (settings), *Look for a new version of Toor7*. She reads `UPDATE.TXT` from the
[latest release](https://github.com/ion-pion/toor7/releases/latest) here, brings the package, compares its SHA-256, writes only what is different and keeps the version before in the menu.

## What it does

- **Preemptive multitasking** with priorities, **user programs in ring 3** (each in its own address space at 512 GB,
  loaded from ELF64 files), system calls through `syscall`/`sysret`; a crashing program is stopped, the rest goes on
- **An Oberon system** (since 93): no command line; a command is `Module.Procedure` in any text, called with a click. The compiler is a module too: a module
  is compiled and running a few milliseconds later. Web files, songs, pictures, a cube that plays
- **USB stick** (xHCI + mass storage), **the internal disk** (SATA, AHCI) and **FAT32** with long names, read and write
- **An installer**: into one folder of the disk, next to the other system, where one key takes it out again (91), or on the whole disk, alone (102)
- **Switching off** (102): through ACPI, or by the firmware when the board does not listen
- **Network**: Intel e1000 and Realtek cards, DHCP, DNS, TCP, a web server with the files of the house, a 9P (Styx) server; HTTPS (our own TLS 1.2 and 1.3) in Pixipogo and in the Oberon;
  **Nora**, a browser: tabs, pages, pictures, forms, cookies, scripts, films, downloads of any size (up to 2 GB) that are taken up again after a break
- **A synth written as texts** (Ariel, 105): the sound and the song are texts; what is changed in them is heard at once, what is played on the keys is written as notes
- **Films** (since 100): MP4 with H.264 pictures and AAC or MP3 sound, decoded in Oberon and assembly, from the net or from the stick (Juno); since 103 on two processors
- **ILYRIUM and Z7 Arch** (101): Viola locks files and words under a key, Portia packs many files in one cube
- **Graphics and sound**: framebuffer, panels, letters drawn from strokes with soft edges, 3D drawn by the processor, PS/2 keyboard, mouse and touchpad; HD Audio, with the fairies' notes and sample streams mixed
- **Runs Linux programs** (static x86-64) next to its own fairies; none is on the stick any more, the shell of BusyBox was the last
- **Builds itself**: the Oberon compiler **OLLX** and the back end **LLX** (`.ll` → x86-64 machine code → ELF, no clang,
  no assembler, no linker) run inside Toor7; Pixipogo, the Oberon and the compiler itself are rebuilt there, the same byte for byte (`Build.Tool`)
- **Updates without removing the stick**: from the net, by itself (101), or from a phone browser (password protected; a new kernel is tried and the
  previous one comes back if it fails)
- **The Cube**: a 3D, coordinate-addressed (7×7×7 torus) file space, over serial, network and the browser
- **Hosted editions**: the same Toor7 + Pixipogo as an Android app (A1…A5) and as a Fedora app (F1…F4); every machine is
  a server (port 7007) and a client, and they visit each other's cubes

## What is in this repository

| Folder | What it is |
|---|---|
| [`toor7-105/`](toor7-105/) | **current**: Nora in lavender, with tabs; the synth written as texts, the keys as a piano - checked in QEMU, not yet on the laptop |
| [`toor7-104/`](toor7-104/) | back to the stick after "start again"; the films and the second processor of 103 - **runs on the laptop, alone on its disk** |
| [`toor7-102/`](toor7-102/) | the installer for the whole disk, switching off - checked in QEMU |
| [`toor7-101/`](toor7-101/) | films (100); downloads, Toor7 brings its next version itself, ILYRIUM, Z7 Arch (101) - checked in QEMU |
| [`toor7-99/`](toor7-99/) | screens made for a laptop, smooth letters; Nora goes on the net by herself (98); the list of certificates put right (98) - **runs on the laptop** |
| [`toor7-97/`](toor7-97/) | only Oberon and assembly; the Oberon system, the files of the house, the installer, every screen gold on violet - **tried on the laptop** |
| [`stick9/`](stick9/) | the phone app that writes a `.pxp` package to a USB stick (Oberon, for Byz7) |
| [`toor7-89/`](toor7-89/) | runs on real AMD machines too; a calm picture, sound on machines with two sound cards, Gate 1e - **tried on the laptop** |
| [`toor7-85/`](toor7-85/) | sound on bare metal - the synth plays through the kernel's HD Audio driver |
| [`toor7-84/`](toor7-84/) | the key queue - no key is lost when you type fast |
| [`toor7-77/`](toor7-77/) | **the English reference edition** (with its song) |
| [`toor7-69/`](toor7-69/) | the earlier base (Romanian) |
| [`toor7-49/`](toor7-49/) | the first kernel with no C (Romanian) |
| [`ollx14/`](ollx14/), [`ollx13/`](ollx13/) | the Oberon-07 → LLVM IR compiler (phone, computer, Toor7) |
| [`android-a5/`](android-a5/) | Toor7 + Pixipogo hosted on Android (a Byz7 kit) |
| [`fedora-f4/`](fedora-f4/) | Toor7 + Pixipogo hosted on Fedora |
| [`docs/`](docs/) | pictures |

Ready images and stick packages are in [Releases](https://github.com/ion-pion/toor7/releases).
Every version ever published (78 … 83, A1, F1 … F3 are out of the tree) is listed in
[HISTORY.md](HISTORY.md), with the command that brings it back from git.

**Note:** Toor7-77 has a file-system bug that 82 fixed (with 5 or more files open at once, a file could get a few wrong
bytes). Use 83 or newer for real work; 77 stays as the reference for the code.

**AMD processors: use 88 or newer.** From 49 to 87 the kernel froze on them as soon as a program worked without pause (on Intel and in
QEMU it did not show). The story is in [`toor7-89/sources/VERSIONS88.txt`](toor7-89/sources/VERSIONS88.txt).

**The list of certificates: use 98 or newer to go on the net.** From 69 to 97 (and in `android-a5/` and `fedora-f4/`) Nora and the Oberon trusted, by mistake, three certificates
that are not in Mozilla's list: they belong to the network in which Claude works and had come in with that computer's list. Whoever holds their keys could have
passed for any site. They are out since 98; the 111 that stay were compared one by one with Mozilla's list (`toor7-99/sources/oberon/roots98.py`).
(The old Pixipogo of 89, kept in the menu of 99 ... 105 as a way back, still has that list inside, but its Nora does not go on the net on bare metal.)

**Big files over plain http: use 101 or newer.** In 98, 99 and 100 a big file that came over `http://` (not https) could have holes in it: the network part of Pixipogo threw bytes away
when its buffer was almost full. Over https the connection broke instead. Mended in 101.

**What ILYRIUM is worth.** While Viola was being written we counted the keys of ILYRIUM v1: at most 2^58, not 343^n (the password enters through one number of 32 bits, and the six cubes
have 2^26 settings). It is an experiment that nobody has tested in earnest. So the files that Viola locks have ChaCha20-Poly1305 around it, with a key made by PBKDF2; her *Words* have
ILYRIUM alone and are not for real secrets.

## Building

The Oberon modules are compiled with **OLLX** (Oberon-07 → LLVM IR); the kernel's assembly part (`kernel.S`,
`bridge1.s`) with clang as an assembler, and everything is linked with `ld.lld` (see `toor7-105/sources/build_native.py`; the Oberon: `toor7-105/sources/oberon/build.sh`).
Inside Toor7 itself: `OLLX.ELF` + `LLX.ELF`, no clang (open `Build.Tool` in the Oberon).
Each version folder has a `VERSIONS…txt` that says what changed and what was tested.
How the parts fit together (the kernel, the fairies, the contract between them, the servers): [ARCHITECTURE.md](ARCHITECTURE.md).

---

Ion Paraschiv (Pion) · Jahbalon Research · Iași, Romania · built with Claude

## Theme song

[Toor rising from the boot](https://github.com/ion-pion/toor7/releases/download/v49/toor7-theme.mp4) - made with Gemini by Pion.

*E pur si torque.*
