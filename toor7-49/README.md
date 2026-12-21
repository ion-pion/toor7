# Toor7-49 — the first kernel with no C (11 Dec 2026)

*Moved here from the top of the repository on 21 Dec 2026. The current version is in [`../toor7-84/`](../toor7-84/).*

**Toor7** is a small, standalone x86-64 operating system kernel written **only in assembly and Oberon** — no C.
The name is *root* spelled backwards ("toor").

It boots from a USB stick through the [Limine](https://github.com/limine-bootloader/limine) bootloader
(multiboot1, UEFI) and fits in **271 KB**.

![Toor7 running its first user program (ring 3)](toor7-49-ecran.png)

## Try it

Download **`toor7-49-usb.zip`** from [Releases](https://github.com/ion-pion/toor7/releases), unzip it and you get
`toor7-49.img` (64 MB, FAT32, Limine UEFI + Toor7 + first programs).

**On a real PC** (UEFI, x86-64): write the image to a USB stick with [balenaEtcher](https://etcher.balena.io),
[Rufus](https://rufus.ie) (DD mode) or `dd`, then boot from the stick. Secure Boot must be off.
F1 = kernel screen and shell (type `ajutor`), F2… = programs, Ctrl+Alt+Del = reboot.

**In QEMU** (the kernel looks for its files on a USB stick, so attach the image as one):

```sh
qemu-system-x86_64 -machine q35 -m 1024 \
  -drive if=pflash,format=raw,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd \
  -device qemu-xhci -drive if=none,id=st,format=raw,file=toor7-49.img -device usb-storage,drive=st \
  -netdev user,id=n0,hostfwd=tcp:127.0.0.1:8080-:80 -device e1000,netdev=n0 -serial stdio
```

Then open `http://127.0.0.1:8080/` for the 3D file space and `http://127.0.0.1:8080/actualizare` for updates
(the password is shown on the kernel screen, F1).

Romanian notes: [README.ro.md](README.ro.md) · change log: [VERSIUNI.txt](VERSIUNI.txt) (Romanian, like the code of this version)

## What it does

- **Preemptive multitasking** — 1000 Hz timer, round-robin scheduler with priorities (written in Oberon: `Plan3.Mod`)
- **User programs in ring 3** — each program gets its own address space at 512 GB (own page tables / CR3),
  loaded from ELF64 files on the stick; a crashing program is stopped, the rest of the system keeps running
- **System calls** via `syscall`/`sysret`
- **USB stick driver** (xHCI + mass storage) and **FAT32** read/write with long file names (`Fat6.Mod`)
- **Networking** — Intel e1000 and Realtek NICs, ARP, DHCP, TCP, a small web server and a 9P (Styx) file server
  (`Retea11.Mod`)
- **Graphics** — framebuffer, panels (F1…F8) where several programs share the screen as full / half / quarter cells,
  mouse and keyboard (PS/2)
- **Built-in shell** on F1: start/stop programs, view the journal
- **Updates without removing the stick** — programs and the kernel itself can be updated from a phone browser
  (`http://<ip>/actualizare`, password protected). A new kernel is tried for 60 s and the previous one is restored
  automatically if it fails.
- **Cub** — a 3D, coordinate-addressed (7×7×7 torus) file space served over serial, network and the browser

## Files

| File | What it is |
|---|---|
| `Toor7-49.elf` | ready-to-boot kernel (version 49, "kernel 1p") |
| `metal49.S` | the assembly part: boot, paging, interrupts, task switching, runtime, glue |
| `*.Mod` | Oberon modules — `Toor7c` (kernel main), `Plan3`, `Fat6`, `Fisiere2`, `Retea11`, `Cub3`, `Panou2`, `Actualizare3`, `Lipici1`, … |
| `b49.sh` | build script |
| `INIT46.ELF` | first user program (embedded in the kernel and written to the stick if missing) |

## Building

Oberon modules are compiled with **OLLX** (Oberon-07 → LLVM IR) and `kll.sh` (LLVM IR → object, no red zone);
`metal49.S` is assembled with clang and everything is linked with `ld.lld` using `metal0.ld`. See `b49.sh`.

## Booting

Put `BOOTX64.EFI` (Limine), a `limine.conf` with a `protocol: multiboot1` entry and `Toor7-49.elf` on a FAT32 USB stick.
Tested in QEMU (q35, OVMF, qemu-xhci, e1000); real hardware testing is in progress.

---

Ion Paraschiv (Pion) · Jahbalon Research · Iași, Romania · built with Claude

## Theme song

[Toor rising from the boot](https://github.com/ion-pion/toor7/releases/download/v49/toor7-theme.mp4) - made with Gemini by Pion.
