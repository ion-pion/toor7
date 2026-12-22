# Toor7

**Toor7** is a small, standalone x86-64 operating system kernel written **only in assembly and Oberon**, with no C.
The name is *root* spelled backwards. It boots from a USB stick through its own UEFI loader, **Toor7 Gate**
(Oberon + assembly), and it carries **Pixipogo**, a phone-style desktop of "fairies" (programs) written in Oberon.

Current version: **Toor7-89** (22 Dec 2026), in [`toor7-89/`](toor7-89/).

![Pixipogo on Toor7, bare metal, on an old AMD laptop](docs/laptop.jpg)

*22 Dec 2026: the whole system on a real machine, an old ASUS laptop with an AMD processor - picture (63 frames a second), sound,
wired network, keyboard and touchpad, with no other system under it.*

## Try it

Download **`toor7-89-usb.zip`** from the [latest release](https://github.com/ion-pion/toor7/releases/latest) and unzip it. You get `toor7-89.img`
(64 MB, FAT32, with Gate 1e, the kernel and Pixipogo).

**On a real PC** (UEFI, x86-64): write the image to a USB stick with [balenaEtcher](https://etcher.balena.io),
[Rufus](https://rufus.ie) (DD mode) or `dd`, then boot from the stick. Secure Boot must be off.
The Gate shows a menu (Up/Down and Enter, or a digit). Ctrl+Alt+Del reboots.

**In QEMU** (the kernel looks for its files on a USB stick, so attach the image as one):

```sh
qemu-system-x86_64 -machine q35 -m 1024 \
  -drive if=pflash,format=raw,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd \
  -device qemu-xhci -drive if=none,id=st,format=raw,file=toor7-89.img -device usb-storage,drive=st \
  -netdev user,id=n0,hostfwd=tcp:127.0.0.1:8080-:80 -device e1000,netdev=n0 -serial stdio
```

Then open `http://127.0.0.1:8080/` for the 3D file space (the Cube), `/terminal` for a shell and `/update` for updates
(the password is printed on the serial line and kept in `PIXIPOGO/PASSWORD.TXT`).

From a phone: the release also has `Toor7-89.pxp`, one package that the **Stick 8** app (Byz7) writes to the stick.

## What it does

- **Preemptive multitasking** with priorities, **user programs in ring 3** (each in its own address space at 512 GB,
  loaded from ELF64 files), system calls through `syscall`/`sysret`; a crashing program is stopped, the rest goes on
- **USB stick** (xHCI + mass storage) and **FAT32** with long names, read and write
- **Network**: Intel e1000 and Realtek cards, DHCP, DNS, TCP, a web server, a 9P (Styx) server; HTTPS in Pixipogo
- **Graphics and sound**: framebuffer, panels, PS/2 keyboard, mouse and touchpad; HD Audio, with the fairies' notes and sample streams mixed
- **Runs Linux programs** (static x86-64, e.g. BusyBox) next to its own fairies
- **Builds itself**: the Oberon compiler **OLLX** and the back end **LLX** (`.ll` → x86-64 machine code → ELF, no clang,
  no assembler, no linker) run inside Toor7; Pixipogo can be rebuilt from its sources on Toor7 (`sh PIXI.SH`)
- **Updates without removing the stick**, from a phone browser (password protected; a new kernel is tried and the
  previous one comes back if it fails)
- **The Cube**: a 3D, coordinate-addressed (7×7×7 torus) file space, over serial, network and the browser
- **Hosted editions**: the same Toor7 + Pixipogo as an Android app (A1…A5) and as a Fedora app (F1…F4); every machine is
  a server (port 7007) and a client, and they visit each other's cubes

## What is in this repository

| Folder | What it is |
|---|---|
| [`toor7-89/`](toor7-89/) | **current**: runs on real AMD machines too; a calm picture, sound on machines with two sound cards, Gate 1e |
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

## Building

The Oberon modules are compiled with **OLLX** (Oberon-07 → LLVM IR); the kernel's assembly part (`kernel.S`,
`bridge1.s`) with clang as an assembler, and everything is linked with `ld.lld` (see `toor7-89/sources/build_native.py`, or `build.py` with Java).
Inside Toor7 itself: `OLLX.ELF` + `LLX.ELF`, no clang (see `toor7-89/sources/llx/`).
Each version folder has a `VERSIONS…txt` that says what changed and what was tested.
How the parts fit together (the kernel, the fairies, the contract between them, the servers): [ARCHITECTURE.md](ARCHITECTURE.md).

---

Ion Paraschiv (Pion) · Jahbalon Research · Iași, Romania · built with Claude

## Theme song

[Toor rising from the boot](https://github.com/ion-pion/toor7/releases/download/v49/toor7-theme.mp4) - made with Gemini by Pion.

*E pur si torque.*
