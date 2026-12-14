# Toor7-69 — base version (14 Dec 2026)

Toor7 is a small bare-metal x86-64 kernel written only in **assembly and Oberon-07** (no C), booted by Limine
(multiboot1, UEFI). This folder is the new base version, replacing Toor7-49.

* Kernel: `Toor7-69.elf`, 235 KB (Oberon modules compiled with `-Oz`, no symbol table).
* Native programs ("fairies", zâne) run in ring 3 at 512 GB and use Toor7's own system calls (`zane/rtu1.s`).
* The network is modelled as cells of the 7×7×7 cube (layer z = 5), not as sockets.
* **Linux bridge** (`nucleu/puntea15.s`, assembly, ~17 KB code): static-pie Linux programs run unmodified — files and
  directories, dup/pipes/epoll/select, threads, DNS, vfork + execve + wait4. Toor7 understands Linux programs;
  it does not become Linux.
* **Terminal**: when the first program is a Linux shell (BusyBox hush), the kernel panel becomes a terminal
  (history, Tab completion, line editing, Ctrl+C / Ctrl+D / Ctrl+L). Native fairies also work in shell pipes and redirects.
* Oberon programs can be built either as native fairies (`rtu1.s`) or as tiny Linux ELFs (`linux/rt7.s`, ~4 KB programs).

## Layout
* `binare/Toor7-69.pxp` — everything for the USB stick (Limine, kernel, Pixipogo, BusyBox, test programs). The .pxp
  format: a line `PXP1 title`, then for each file `F <size> <path>` followed by the bytes, then `END`.
* `nucleu/` — kernel sources: `metal66.S` (assembly, includes `puntea15.s`), the Oberon modules, `b69.sh` (build),
  `kll.sh` / `kllz.sh` (compile one module), `puntea15.tpl` + `gen15.py` (generate the bridge with its syscall table).
  `Nucleu3x/4x.Mod` are declaration-only modules (their bodies are in the assembly).
* `compilator/Ollx.Mod` — OLLX, the Oberon-07 → LLVM IR compiler (itself built with oberonc, github.com/lboasso/oberonc).
  `Ceas`, `Ecran`, `Fisier`, `Out` are built into OLLX.
* `zane/` — native runtime (`rtu1.s`, `Mate1.Mod`, `user22.ld`) and a sample fairy.
* `linux/` — `rt7.s` + `ol7.sh` (Oberon → Linux ELF), BusyBox build notes (`busybox-patch.txt`, `busybox.config`,
  `pie-cc`; BusyBox is GPLv2), C test programs and shell scripts.
* `versiuni/` — change notes (Romanian) for every version 53 … 69, with rollback targets.

Build (paths in the scripts are those of the build machine): compile each module with OLLX + `kllz.sh`, then `sh b69.sh`.
Tested in QEMU (q35, OVMF, e1000, USB stick). Real-hardware testing is still in progress.

Ion Paraschiv (Pion) & Claude — "E pur si torque"
