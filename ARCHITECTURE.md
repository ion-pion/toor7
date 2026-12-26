# How Toor7 is built (Toor7-105)

One page for anyone who wants to understand, judge or extend Toor7: a person, or a model that has never seen it.
Everything here is taken from the sources in `toor7-105/sources/`.

## The two worlds

Toor7 is a **monolithic kernel** (assembly + Oberon, ~18 000 lines) with a **separate, unprivileged world** on top.

| | Kernel (ring 0) | Fairies (ring 3) |
|---|---|---|
| What | boot, memory, tasks, drivers, files, network, the Cube, the servers, updates | programs: Pixipogo (the desktop), the Oberon (texts, commands, modules) and the small tools |
| Language | Oberon modules + `kernel.S`, `bridge1.s` | Oberon (compiled by OLLX) + the small runtime `rtu1.s` |
| Where | low memory | each fairy in its own address space at 512 GB (own page tables, CR3) |
| Fails | the machine stops | the fairy is stopped, the rest goes on |

Linux programs (static x86-64 ELF) run as ring-3 tasks too, through a Linux system-call bridge
(`bridge1.s`, `KLinux`). They are guests: Toor7 understands them, it does not become Linux.

## Boot

UEFI firmware → **Toor7 Gate 1j** (`sources/gate/`, Oberon + asm) reads `limine.conf` from the stick (without it, it makes the
menu from the kernels it finds), draws the menu (the last entry first), sets the size of the screen (the one the panel asks for, or the one chosen
with M), loads the kernel (multiboot1 ELF) and jumps to it. It is also the installer: it copies Toor7 into the folder `\TOOR7` of the boot partition of the
disk, next to the other system, and puts itself first in the boot list; the key D takes everything out again. Or it takes the whole disk (102): a new GPT with one partition, FAT32, the
folder `\TOOR7` in it, and itself in `EFI\TOOR7\GATE.EFI` and `EFI\BOOT\BOOTX64.EFI`. The table and the empty file system are written sector by sector; the files go through the
firmware's own FAT driver, so that what comes back when they are compared is what the firmware will see at the next start. Limine is no longer there.
The Gate and the kernel talk through a record in memory (the command line, the free memory, the screen, since 1i where the ACPI tables are) and, the other way, through `GATE.TXT`: "install" or
"off", with the hour, good for a few minutes. `GATE.NEW` is a newer Gate that an update left for the disk.
The kernel: memory map (`Memory1`), screen, interrupts, clock (`KBase`), the USB stick (xHCI + mass storage) or the internal disk (`Disk1`, AHCI)
and FAT32 (`Fat9`, `Files2`), network (`Net2`), then the first program from the command line: `init=NAME.ELF`
(default `INIT.ELF`). Command line words: `disk` = the files are in the folder TOOR7 of the disk (the Gate adds it), `cubenet` = network on, `tz=+2` = time zone, `hlt` = the idle processor sleeps on
real hardware too, `trace` = a line on the screen in the first 15 s (`Watch1`: what ran last, for machines without a serial port).

**Back to the stick** (Gate 1j, 104). A laptop starts from its disk unless somebody chooses the stick by hand, so a word left in `GATE.TXT` before a new start was never read: the GRUB of the
disk came. Now, before a Toor7 of the stick starts, the Gate sets the UEFI variable `BootNext`: the next start, only that one, is from this stick. It uses the entry that brought it here
(`BootCurrent`), if that leads to the same partition or USB device, else one of its own (`Boot7077`, not in `BootOrder`). `BootOrder` is changed only by the installer.

## The contract between the kernel and a fairy

This is the border between the two worlds. Today it is partly written in code comments only; here it is in one place.

**Start.** The kernel loads the ELF64 at 512 GB and calls `_start(heap, end)` (rdi, rsi). `rtu1.s` turns the heap into
`malloc`/`free` and calls `main`.

**System calls** (`syscall`; rax = number, rdi rsi rdx r10 r8 = arguments, result in rax; `Call1.Mod`):

| Nr | Call | Nr | Call |
|---|---|---|---|
| 0 | exit(code) | 7 | draw(x, y, w, h, color) |
| 1 | write(h, buf, n) | 8 | key() |
| 2 | read(h, buf, n) | 9 | start(name) – start another fairy |
| 3 | open(name, mode) | 10 | alive(id) |
| 4 | close(h) | 11 | screen(kind): 0 = the pixels, 1 = the input, 16 = this part of my picture is new, put it on the glass now (103) |
| 5 | time() in ms | 12 | cube(message, len, answer, cap) |
| 6 | sleep(ms) | 13 | net(kind, cell, place, n) – see below |
| | | 14 | dir(kind, …) – files for Linux programs; how much room there is and whether the files are on the internal disk (101), which disks are inside (102); the second processor (103) |
| | | 15 | link(kind, …) – programs with pipes, the console, the traps of the caller, words for the kernel (used by the Oberon) |

The return to a fairy is `sysret`: STAR must hold 0x13, with the 3 of ring 3 already in it. Intel adds it by itself, AMD does not
(until 88 the kernel had 0x10 and froze on AMD).

Handles: 0 keyboard, 1–2 screen/serial, 3… files on the stick (paths as in Linux, `/` = the stick, current dir `/PIXIPOGO`).
The kernel also makes a virtual file `clock.txt`: `year month day hour minute second weekday` (time zone applied).

**The screen** (call 11, kind 0) is mapped into the fairy: a 32-byte header (width, height, the frame counter, …)
then one 32-bit pixel per point, `0RRGGBB`. The fairy draws into it and counts its frames in the header; the kernel
(`Panel1`) copies the fairy's cell to the real screen. A fairy owns a whole panel, a half or a quarter; F1…F8 change
panels.

**The input** (call 11, kind 1) is an array of 32-bit slots:

| Slot | Meaning |
|---|---|
| 0, 1, 2, 3 | button down, x, y, number of presses |
| 4, 5 | all the buttons (1 left, 2 right, 4 middle); what is held (1 Shift, 2 Ctrl, 4 Alt) |
| 15, 16 | the last key, how many keys so far (n) |
| 31 | `KEYQ` (1364804939) when the key queue is there |
| 32–63 | the key queue: the n-th key is at 32 + n MOD 32 (the last 32 keys) |
| 17 | 1 = the fairy is in the background |
| 7, 8, 9 | gravity x, y, z (phone only) |
| 10, 11 | 1145851208 = the kernel tells which keys are held (105); a counter that goes on while this fairy is shown |
| 26–29 | the held keys, 24 to a word, by scan code (set 1, 0 … 95) (105) |
| 30 | (n MOD 64) · 2^24 + three bits (1 Shift, 2 Ctrl, 4 Alt) for each of the last 8 keys, the newest lowest: how they stood when the key was pressed (`Keys1.Held`) (105) |
| 20–24 | sound stream: `SUN2` (this screen has sound), taken, played, sample rate, underruns |

A key that is pressed comes once, through the queue. Which keys are *held* is told apart (105, slots 26–29), so that a chord lasts as long as the fingers stay on it. If the counter in slot 11 stands
still, the fairy is no longer the one shown and must let every note go.

A fairy reads every key from the one it saw last up to slot 16 (`Keys1.Take(seen)` in Pixipogo); where there is no
queue (the phone), it falls back to slot 15. The kernel passes on every key to the fairy under the pointer
(`Keyboard1.Forward`).

Key codes are "1000 + the Android code": Enter 1066, Backspace 1067, Esc 1111, Up 1019, Down 1020, Left 1021,
Right 1022, Home 1122, End 1123, Page Up 1092, Page Down 1093, F9…F12 1139…1142; letters as ASCII; Ctrl+letter = 1…26, Ctrl+Enter 10.

**Sound.** Two ways, both mixed by the kernel (`Sound1`, HD Audio, 48 kHz): notes (`Screen.Note(hz, ms, volume)`, a queue
of 32 notes from slot 64 of the input) and a **stream of samples**: the fairy writes 16-bit samples into the 20 rows under
its picture, a ring that ends with `SUN2` and the count written; the kernel takes them as the card plays and puts back
taken (21) and played (22). The fairy says with call 11 how many rows it keeps for that, and the kernel does not show them (99). All the HD Audio cards are tried until one has a speaker. The phone and Fedora windows play the same ring.

**Drawing in Pixipogo.** There is no graphics driver: everything is drawn by the processor. `OllGL7` gathers what a screen asks for (cubes, boxes, lines, letters) in one list
per frame; `Gl1` draws it, the 3D with a depth for each point, in a window twice as large that is brought down, so that the edges are soft. `Letters1` draws the letters from
strokes, at any size, and keeps them; since 105 also a second set, with letters as wide as they are, for the pages (`Letters1.Flow`, `Letters1.Adv`). The parts that touch every point are in assembly (`mesh8.s`: `Paint`, `Dab`, `Tri`).

**The network for fairies** (call 13, `mesh8.s`): connections are **cells of the cube** (layer z = 5, cell = y·7 + x).
kind 0 open("name:port") → cell, 1 state, 2 send, 3 receive, 4 close, 5 reason, 6 ip, 7 bytes waiting.
TLS, HTTP and the browser are inside Pixipogo (Oberon: `Tls8`, `Http11`, `Nora50`), not in the kernel; since 98 Nora uses them on bare metal too; the Oberon loads the same `Tcp3`, `Tls8`, `Cert4` … as
modules, not one letter changed. Since 101 `Tls8` has two connections, one for the pages and one for the files.

**Films** (100). `Reel1` brings the bytes (from the net with Range, or from the stick), `Box1` reads the MP4, `Avc2` decodes H.264, `Aac1` the sound; `Movie2` keeps the time by the
samples that the sound card has really played; `Film2` is the screen. Since 103 `Avc2` is two halves: the *reader* turns the bits into a list of work (move this square, add these differences,
soften that edge), the *worker* makes the points from the list. The list is a ring in memory with one number that only the reader writes and one that only the worker writes, so
no lock is needed. The parts that take most of the time are in assembly (`film.s`), and every picture is the same, bit for bit, as those of ffmpeg.

**The second processor** (103, `Twin1`, `twin1.s`). The kernel, its tasks and the interrupts of the boards stay on the first one. A program may give one procedure of its own to the second one
(call 14, kind 15): it runs in the memory of that program, in ring 3, with a stack of its own, and may not call the system - any call means "done". `Movie2` gives it the worker of the
films; between two squares it also paints lines of the picture on the screen. It is found in the ACPI tables and woken (INIT, SIPI) only when a program asks for it the first time. If
it falls, the kernel stops only that piece of work, and the reader goes on with the list where the worker was.

**Long work beside the screen** (101). Pixipogo is one program with one loop. `Load1` (downloads) does a small part of its work at each turn of the loop. Where that is hard to cut
(locking a file, packing a cube, checking a SHA-256) the work runs as a coroutine, as in Modula-2: `Mesh8.Side(k, procedure, stack)`, `Turn(k)` from the loop, `Rest` from the work.

**A new version** (101, `Renew1`). `UPDATE.TXT` of the latest release says the number, the package (`.pxp`), its size and its SHA-256
(`sources/oberon/mkupdate.py` writes it). The package is brought whole and compared. Then, in this
order, so that the power may go at any moment: the new files, each read again after it was written, those that are the same passed over (the new kernel has its own name, and the menu still
starts the old Toor7); the Pixipogo of now is kept as `PIXIOLD.ELF`; the menu gets a row for it, the way back; the new `PIXIPOGO.ELF`; the new menu (`limine.conf`), with that row in it.
While this goes on `/UPDATE/HALF.TXT` is there; found after a start, it means that the update must be finished.

**The Cube** (call 12): the kernel keeps a 7×7×7 space of objects (files, machines, fairies) at coordinates;
fairies ask it with short text messages (`Cube1.Mod`).

## The Oberon (`sources/oberon/`, since Toor7-93)

After Project Oberon (N. Wirth, J. Gutknecht), written new for Toor7. `OBERON.ELF` is only a runtime and a loader (`Modules`); everything else is an object file,
`Name.Obj`, loaded when it is first needed and tied into the running system.

- **Commands.** There is no command line and no program that starts and ends. A command is an exported procedure without parameters, `Module.Procedure`, written in any
  text and called with a click; it finds its parameters in the text after its name.
- **The cube.** Modules live in 343 cells, 7 x 7 x 7. The cell comes from the name; if it is taken, one step along the diagonal. `Cube.Open` shows who needs whom.
- **Keys.** An object file carries the key of its interface and the keys it was compiled against; a module that does not fit is refused with its name.
- **The compiler** (OLLX and LLX) is a set of modules: a text becomes a loaded module in a few milliseconds, without files in between.
- **Traps** do not stop anything: the log names the procedure and the line. Memory comes back by a mark-and-sweep collector. `KEEP/` holds the last set of modules
  that worked.
- **Layers:** `Kern` (declarations of what the kernel gives) → `Fonts`, `Texts` → `Viewers` → `Oberon` (the loop, commands, tasks) → `TextFrames` → `System`, `Edit`,
  `Compiler`, `Linux`, `Cube`, `Web`, `House`, `Find`, `Sound`, `Music`, `Glow`, `Pictures`.

## The servers (kernel, always on)

| Port | What |
|---|---|
| 80 | `/` the Cube in 3D (browser), `/api/cub` (JSON: `[x, y, z, kind, "name", size, corner]`, kind 0 file, 1 machine, 2 fairy), `/files` (the files of the house: send, open, listen, save), `/terminal` (commands from the browser), `/update` (new fairies or a new kernel, tried for 60 s, the old one comes back if it fails) |
| 564 | the Cube over 9P (Styx): `mount -t 9p -o trans=tcp,port=564,version=9p2000 IP /mnt/cub` |

Only addresses of a home network are answered. Sending, deleting, `/terminal` and `/update` need the password in `PIXIPOGO/PASSWORD.TXT` (header `X-Password`).

## The hosted editions

The same Pixipogo modules run on Android (A1…A5, inside Byz7's Java window) and on Fedora (F1…F4, a Python/tkinter
window). Only one module changes: **`Plat7`**, the platform. The window plays the kernel's part through the same screen
and input arrays (mapped files) and small text files (`tcp.txt` for the network, `aud.txt` for the player,
`clock.txt`, `stare.txt`). There the server is inside the app, on port **7007**, with the same `/api/cub`; machines
list each other in `corners.txt` (`k NAME HOST:PORT`) and visit each other's cubes.

## The tools (Toor7 builds itself)

- **OLLX** (`native/`): Oberon-07 → LLVM IR. On Linux it also exists as a Java program; inside Toor7 it is `OLLX.ELF`.
- **LLX** (`llx/`): LLVM IR → x86-64 machine code → ELF, with no clang, assembler or linker. About the speed of clang -O0.
- Inside Toor7: the lines of `Build.Tool` (in the Oberon) rebuild the modules, OBERON.ELF, OLLX, LLX and Pixipogo, byte for byte.
- On Linux: `python3 build_native.py` (kernel; the same script name in `pixipogo/`, `keytest/`, `init/`), `gate/bg1j.sh` (the Gate), `oberon/build.sh` (the Oberon).
  The kernel, the Gate and Pixipogo pass through clang (LLVM) there; OLLX.ELF, LLX.ELF, OBERON.ELF and its modules do not.

## Known weak points (honest)

- The contract above grew from habits: the hosted network goes through text files (the key queue of Toor7-84 replaced
  the old "last key only"; the phone still has only that).
- The sound stream travels in hidden screen rows (on every platform the same, but it is a trick, not an interface).
- Inside the kernel, Oberon's safety is often bypassed (`SYSTEM.GET/PUT`, buffers at hand-placed addresses); all drivers
  run in ring 0; the kernel uses one CPU core, the films two; FAT32 has no journal.
- Switching off does not run the AML of the board (`_PTS`): it writes to the ports of ACPI, and if nothing happens the Gate asks the firmware.
- `/files`, `/terminal` and `/update` use plain HTTP and a 6-digit password; 9P has no authentication. Fine at home, not on the
  internet.
- The update trusts GitHub (its certificate, and the SHA-256 written beside the package); the packages are not signed yet.
- Hardware: one Realtek and Intel e1000 network cards, xHCI USB, SATA (AHCI) disks, PS/2 keyboard and touchpad, HD Audio; no Wi-Fi yet,
  no graphics driver (everything is drawn by the CPU).
