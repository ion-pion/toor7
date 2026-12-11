# Toor7

Nucleul **Toor7** ("toor" = *root* citit invers): un nucleu x86-64 propriu, scris doar în **assembly** și **Oberon**
(compilat cu OLLX, Oberon-07 → LLVM IR). Pornește de pe stick prin Limine (multiboot1, UEFI).

Versiunea de bază: **Toor7-49 (nucleul 1p, Metal 49)** — 271 KB, fără C.

- `Toor7-49.elf` — nucleul gata de pus pe stick
- `metal49.S` — partea în assembly (pornirea, planificatorul de jos, lipiciul, runtime-ul)
- `*.Mod` — modulele Oberon (Toor7c = nucleul, Plan3, Fat6, Fisiere2, Retea11, Cub3, Panou2, Actualizare3, Lipici1 ...)
- `b49.sh` — construirea (OLLX + `kll.sh` pentru module, clang ca assembler, ld.lld)
- `VERSIUNI.txt` — ce s-a schimbat

Ion Paraschiv (Pion) · Jahbalon Research · Iași
