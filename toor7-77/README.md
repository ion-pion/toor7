# Toor7-77 — the English reference edition (15 Dec 2026)

Toor7: a bare-metal x86-64 kernel written only in **assembly + Oberon** (no C), by Pion (Ion Paraschiv) & Claude.
This is the **reference version**: everything — modules, procedures, comments, messages, assembly labels — is in English.
Later versions start from here.

- `Toor7-77.pxp` — the stick package (Gate 1 loader, Limine fallback, kernel, INIT.ELF, Pixipogo apps)
- `Toor7-77.elf` — the kernel alone (~237 KB)
- `sources/` — the kernel (Oberon modules, `kernel.S`, `bridge1.s`), `init/` (Init3), `ollx12/` (the OLLX 12 compiler), `gate/` (Toor7 Gate 1), `ilyrium/` (ILYRIUM 1)
- utilities on the stick: `Z7.ELF` (Z7 Arch archiver), `ILYRIUM.ELF` (the ILYRIUM v1 cipher, bit-exact with the browser version)
- `VERSIONS77.txt` — what changed, what still understands the old Romanian names, what was tested
- `asphalt-is-screaming.mp4` — the song of this release

Build: `python3 sources/build.py kernel.S` (needs OLLX 12, clang, ld.lld).
Back: `toor7-69/` (the previous base).

*E pur si torque.*
