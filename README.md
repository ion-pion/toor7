# Toor7

**Toor7** is a small, standalone x86-64 operating system kernel written **only in assembly and Oberon**, with no C.
The name is *root* spelled backwards. It boots from a USB stick through its own UEFI loader, **Toor7 Gate**
(Oberon + assembly), and it carries **Pixipogo**, a desktop of "fairies" (programs) written in Oberon, and **an Oberon system
of its own**, after Wirth and Gutknecht: texts, commands in the texts, and modules that live in the cells of a cube, 7 x 7 x 7.

Current version: **Toor7-99** (24 Dec 2026), in [`toor7-99/`](toor7-99/). Every program on its stick is ours, in Oberon and assembly.

![Toor7-99: the Gate, Pixipogo, Nora, the Oberon, the Court, Cobweb, the Synth, Herne](docs/toor7-99.png)

*Toor7-99: the boot menu, the desk of Pixipogo, Nora (the browser), the Oberon, the Court (all the programs), Cobweb (files), Synth Z7, Herne (a game).*

![Toor7-99 on a real laptop](docs/laptop-99.jpg)

*24 Dec 2026: Toor7-99 on a real machine, an old ASUS laptop with an AMD processor, with no other system under it. The same evening Nora opened a news page of that
day on it, with its pictures, over our own network and our own HTTPS. ([The first time it ran there](docs/laptop.jpg): 22 Dec 2026, Toor7-89.)*

## Try it

- **Toor7-99**, the current version: `toor7-99b-usb.zip` from [the release v99](https://github.com/ion-pion/toor7/releases/tag/v99). Runs on the real laptop (24 Dec 2026):
  the desk at 43 frames a second, the touchpad, the music player, Nora on the internet through the wired card (Realtek).
- **Toor7-89**, the way back: `toor7-89-usb.zip` from [the release v89](https://github.com/ion-pion/toor7/releases/tag/v89).

Unzip it: you get an image of 64 MB (FAT32, with the Gate, the kernel, Pixipogo and, in 99, the Oberon).

**On a real PC** (UEFI, x86-64): write the image to a USB stick with [balenaEtcher](https://etcher.balena.io),
[Rufus](https://rufus.ie) (DD mode) or `dd`, then boot from the stick. Secure Boot must be off.
The Gate shows a menu (Up/Down and Enter, or a digit; in 99 the key M chooses the size of the screen). Ctrl+Alt+Del reboots.
In the menu of 99: 1 = Pixipogo, 2 = the Oberon (start with a click on `Hello.Do`), 5 = the key test.

**In QEMU** (the kernel looks for its files on a USB stick, so attach the image as one):

```sh
qemu-system-x86_64 -machine q35 -m 1024 \
  -drive if=pflash,format=raw,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd \
  -device qemu-xhci -drive if=none,id=st,format=raw,file=toor7-99b.img -device usb-storage,drive=st \
  -netdev user,id=n0,hostfwd=tcp:127.0.0.1:8080-:80 -device e1000,netdev=n0 -serial stdio
```

Then open `http://127.0.0.1:8080/` for the 3D file space (the Cube), `/files` to send, open and listen to files, `/terminal` for commands and `/update` for updates
(the password is printed on the serial line and kept in `PIXIPOGO/PASSWORD.TXT`).

From a phone: each release also has a `.pxp`, one package that the **Stick 9** app ([`stick9/`](stick9/), for Byz7) writes to the stick.

## What it does

- **Preemptive multitasking** with priorities, **user programs in ring 3** (each in its own address space at 512 GB,
  loaded from ELF64 files), system calls through `syscall`/`sysret`; a crashing program is stopped, the rest goes on
- **An Oberon system** (since 93): no command line; a command is `Module.Procedure` in any text, called with a click. The compiler is a module too: a module
  is compiled and running a few milliseconds later. Web files, songs, pictures, a cube that plays
- **USB stick** (xHCI + mass storage), **the internal disk** (SATA, AHCI) and **FAT32** with long names, read and write
- **An installer** (since 91): Toor7 goes into one folder of the disk, next to the other system; nothing is repartitioned, and one key takes it out again
- **Network**: Intel e1000 and Realtek cards, DHCP, DNS, TCP, a web server with the files of the house, a 9P (Styx) server; HTTPS (our own TLS 1.2 and 1.3) in Pixipogo and in the Oberon;
  **Nora**, a browser: pages, pictures, forms, cookies, scripts, files saved to the stick
- **Graphics and sound**: framebuffer, panels, letters drawn from strokes with soft edges, 3D drawn by the processor, PS/2 keyboard, mouse and touchpad; HD Audio, with the fairies' notes and sample streams mixed
- **Runs Linux programs** (static x86-64) next to its own fairies; none is on the stick any more, the shell of BusyBox was the last
- **Builds itself**: the Oberon compiler **OLLX** and the back end **LLX** (`.ll` → x86-64 machine code → ELF, no clang,
  no assembler, no linker) run inside Toor7; Pixipogo, the Oberon and the compiler itself are rebuilt there, the same byte for byte (`Build.Tool`)
- **Updates without removing the stick**, from a phone browser (password protected; a new kernel is tried and the
  previous one comes back if it fails)
- **The Cube**: a 3D, coordinate-addressed (7×7×7 torus) file space, over serial, network and the browser
- **Hosted editions**: the same Toor7 + Pixipogo as an Android app (A1…A5) and as a Fedora app (F1…F4); every machine is
  a server (port 7007) and a client, and they visit each other's cubes

## What is in this repository

| Folder | What it is |
|---|---|
| [`toor7-99/`](toor7-99/) | **current**: screens made for a laptop, smooth letters; Nora goes on the net by herself (98); the list of certificates put right (98) - **runs on the laptop** |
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
(The old Pixipogo of 89, kept in the menu of 99 as the way back, still has that list inside, but its Nora does not go on the net on bare metal.)

## Building

The Oberon modules are compiled with **OLLX** (Oberon-07 → LLVM IR); the kernel's assembly part (`kernel.S`,
`bridge1.s`) with clang as an assembler, and everything is linked with `ld.lld` (see `toor7-99/sources/build_native.py`; the Oberon: `toor7-99/sources/oberon/build.sh`).
Inside Toor7 itself: `OLLX.ELF` + `LLX.ELF`, no clang (open `Build.Tool` in the Oberon).
Each version folder has a `VERSIONS…txt` that says what changed and what was tested.
How the parts fit together (the kernel, the fairies, the contract between them, the servers): [ARCHITECTURE.md](ARCHITECTURE.md).

---

Ion Paraschiv (Pion) · Jahbalon Research · Iași, Romania · built with Claude

## Theme song

[Toor rising from the boot](https://github.com/ion-pion/toor7/releases/download/v49/toor7-theme.mp4) - made with Gemini by Pion.

*E pur si torque.*
