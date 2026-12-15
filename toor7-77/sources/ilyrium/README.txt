ILYRIUM 1 (15.12.2026) - the ILYRIUM v1 cipher in Oberon, for Toor7 (and any x86-64 Linux)

ILYRIUM.ELF - 26 KB, no C, static-pie; on Toor7 it runs from the shell (BusyBox) or from the web terminal.
  ILYRIUM.ELF key PION.KEY [n]      a new secret key (6 cubes + n = 5..13 trajectory nodes)
  ILYRIUM.ELF enc PION.KEY IN OUT   encrypt a file       ILYRIUM.ELF dec PION.KEY IN OUT   decrypt it
  ILYRIUM.ELF text PION.KEY words   encrypt words        ILYRIUM.ELF hex PION.KEY HEX      decrypt a message
  ILYRIUM.ELF show PION.KEY         ILYRIUM.ELF test     (the vectors of ilyrium_v1.html)

Files:
  Ilyrium1.Mod   the cipher (Key, KeySeed, Encrypt, Decrypt, Trajectory) - can be used by other programs (Pixipogo, Nora)
  Ilyrium.Mod    the utility          Arg.Mod + rt8.s   argv and random bytes (RDRAND / getrandom), the Linux runtime
  build.sh       OLLX 12 -> LLVM -> ILYRIUM.ELF
  ilyrium_v1_core.js + vectors.js   the cipher taken from ilyrium_v1.html and the script that made the test vectors (node vectors.js)

Checked: the same bytes as ilyrium_v1.html (5 vectors, and a 300 KB random file encrypted here and decrypted
  by the browser code: identical); on Toor7 in QEMU: test 5/5, key, text, enc, dec.
Speed: about 58 KB/s (154 steps per byte, each with a Gaussian draw).
Same limits as v1: LCG generator, no integrity check, no formal cryptanalysis.
Note: the key space at n = 7 is 3^6 x 7^6 x 343^7 = about 4.8 x 10^25 (the v1 README says 6.7 x 10^22 - a slip).
  New keys made here choose every trajectory node at random, so they really use that space; keys from the
  browser page derive the trajectory from a seed and use only part of it.
