# Toor7

**Toor7** is a small, standalone x86-64 operating system kernel written **only in assembly and Oberon**, with no C.
The name is *root* spelled backwards. It boots from a USB stick through its own UEFI loader, **Toor7 Gate**
(Oberon + assembly), and it carries **Pixipogo**, a phone-style desktop of "fairies" (programs) written in Oberon.

Current version: **Toor7-84** (21 Dec 2026), in [`toor7-84/`](toor7-84/).

![Toor7 running its first user program (ring 3)](toor7-49-ecran.png)

## Try it

Download [`toor7-84/toor7-84-usb.zip`](toor7-84/toor7-84-usb.zip) and unzip it. You get `toor7-84.img`
(64 MB, FAT32, with Gate 1b, the kernel and Pixipogo).

**On a real PC** (UEFI, x86-64): write the image to a USB stick with [balenaEtcher](https://etcher.balena.io),
[Rufus](https://rufus.ie) (DD mode) or `dd`, then boot from the stick. Secure Boot must be off.
The Gate shows a menu (Up/Down and Enter, or a digit). Ctrl+Alt+Del reboots.

**In QEMU** (the kernel looks for its files on a USB stick, so attach the image as one):

```sh
qemu-system-x86_64 -machine q35 -m 1024 \
  -drive if=pflash,format=raw,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd \
  -device qemu-xhci -drive if=none,id=st,format=raw,file=toor7-84.img -device usb-storage,drive=st \
  -netdev user,id=n0,hostfwd=tcp:127.0.0.1:8080-:80 -device e1000,netdev=n0 -serial stdio
```

Then open `http://127.0.0.1:8080/` for the 3D file space (the Cube), `/terminal` for a shell and `/update` for updates
(the password is printed on the serial line and kept in `PIXIPOGO/PASSWORD.TXT`).

From a phone: the `.pxp` file of each version is one package that the **Stick 8** app (Byz7) writes to the stick.

## What it does

- **Preemptive multitasking** with priorities, **user programs in ring 3** (each in its own address space at 512 GB,
  loaded from ELF64 files), system calls through `syscall`/`sysret`; a crashing program is stopped, the rest goes on
- **USB stick** (xHCI + mass storage) and **FAT32** with long names, read and write
- **Network**: Intel e1000 and Realtek cards, DHCP, DNS, TCP, a web server, a 9P (Styx) server; HTTPS in Pixipogo
- **Graphics**: framebuffer, panels, PS/2 keyboard, mouse and touchpad; HD Audio sound
- **Runs Linux programs** (static x86-64, e.g. BusyBox) next to its own fairies
- **Builds itself**: the Oberon compiler **OLLX** and the back end **LLX** (`.ll` → x86-64 machine code → ELF, no clang,
  no assembler, no linker) run inside Toor7; Pixipogo can be rebuilt from its sources on Toor7 (`sh PIXI.SH`)
- **Updates without removing the stick**, from a phone browser (password protected; a new kernel is tried and the
  previous one comes back if it fails)
- **The Cube**: a 3D, coordinate-addressed (7×7×7 torus) file space, over serial, network and the browser
- **Hosted editions**: the same Toor7 + Pixipogo as an Android app (A1…A5) and as a Fedora app (F1…F4); every machine is
  a server (port 7007) and a client, and they visit each other's cubes

## Versions in this repository

| Folder | What it is |
|---|---|
| [`toor7-84/`](toor7-84/) | **current**: the key queue - no key is lost when you type fast |
| [`fedora-f4/`](fedora-f4/) | Toor7 F4 for Fedora: F3 + the key queue |
| `toor7-83/` | Gate 1b (boots on laptops whose firmware holds the memory at 1 MB), Nora scrolls with the keys, the synth fits short screens |
| `fedora-f3/` | Toor7 F3 for Fedora: F2 + scrolling with keys and wheel, the synth fixed (sound) |
| `toor7-82/` | LLX 2 (faster), Pixipogo built inside Toor7, the Fat8 fix |
| `toor7-81/`, `toor7-80/` | LLX 1 (our own back end), OLLX native inside Toor7 |
| `toor7-79/`, `toor7-78/` | Pixipogo in English; Wi-Fi steps 2 and 3 (WPA2 crypto, the card) |
| `toor7-77/` | **the English reference edition** |
| `toor7-69/` | the previous base (Romanian) |
| `ollx13/`, `ollx14/` | the Oberon-07 → LLVM IR compiler (phone, computer, Toor7) |
| `android-a1/`, `android-a5/` | Toor7 hosted on Android (Byz7 kits) |
| `fedora-f1/`, `fedora-f2/` | Toor7 hosted on Fedora (older; F3 replaces them) |
| files at the top | Toor7-49, the first kernel with no C (Romanian notes: [README.ro.md](README.ro.md), [VERSIUNI.txt](VERSIUNI.txt)) |

**Note:** Toor7-77 … 81 have a file-system bug that 82 fixed (with 5 or more files open at once, a file could get a few
wrong bytes). Use 82 or newer.

## Building

The Oberon modules are compiled with **OLLX** (Oberon-07 → LLVM IR); the kernel's assembly part (`kernel.S`,
`bridge1.s`) with clang as an assembler, and everything is linked with `ld.lld` (see `toor7-84/sources/build.py`).
Inside Toor7 itself: `OLLX.ELF` + `LLX.ELF`, no clang (see `toor7-84/sources/llx/`).
Each version folder has a `VERSIONS…txt` that says what changed and what was tested.
How the parts fit together (the kernel, the fairies, the contract between them, the servers): [ARCHITECTURE.md](ARCHITECTURE.md).

---

Ion Paraschiv (Pion) · Jahbalon Research · Iași, Romania · built with Claude

## Theme song

[Toor rising from the boot](https://github.com/ion-pion/toor7/releases/download/v49/toor7-theme.mp4) - made with Gemini by Pion.

*E pur si torque.*
