The Oberon of Toor7 - OBERON.ELF and its modules (24.12.2026), after Project Oberon by N. Wirth and J. Gutknecht. Pion & Claude.

  OBERON.ELF is only this:
    Modules.Mod   the loader: object files -> the cells of the cube (7 x 7 x 7), keys, commands, the memory that comes back
    Kern.Mod      what is asked from the machine and from the kernel (declarations); the bodies are in kern1.s, the library in rto1.s
    Maths1.Mod    sin, cos, exp ... (the one of Pixipogo)
  Everything else is loaded from object files, Name.Obj:
    Fonts         the letters, drawn from strokes        Texts        texts in memory, readers, scanners, writers
    Viewers       the two tracks, the title bars         TextFrames   a text on the screen, the caret, calling commands
    Oberon        the loop, commands, tasks, traps       System       viewers, files, modules, the words of the kernel
    Edit          commands for texts                     Compiler     a text -> a module (XLP ... = OLLX, Llx2 = LLX, Obj7 joins them)
    Linux         programs through the bridge            Cube         the modules in the cube, seen
    Hello         a first module
    Web           files and pages from the net             House        the other Toor7s of the house
    Find          a word in all the texts
    Sound         samples for the sound card               Music        .mp3 .wav .cri, and a text that is a song
    Glow          the cube that shines and is played       Pictures     .jpg .png .gif .webp
    Shelf         the files of some kinds, in order
  and, from ../pixipogo, unchanged: Mesh8 (in OBERON.ELF, with mesh8.s), Tcp3, Tls8, Cert4, Roots2, Cipher3, Hash5, Big4, Aes1; Mp31, CriS1, CriV1, Pic6.

Build on Linux:  sh build.sh   -> out/   (uses ../native/OLLX.ELF and ../llx/LLX.ELF; clang only to assemble kern1.s and rto1.s)
Build on Toor7:  Build.Tool
An object file:  python3 tests/od7.py Name.Obj   lists what is in it; the form is described in src/Obj7.Mod and src/Llx2.Mod (Object).
Tests on Linux:  gcc -O1 -no-pie -w -o host tests/host.c -lrt;  ./host FOLDER 1280x800 SCRIPT   runs OBERON.ELF of FOLDER/PIXIPOGO/ without Toor7
  (tests/fuzz.py SEED N makes a script of random mouse and keys; tests/sc.py short ones). TestTexts.Do: the texts against a simple model.
patch93.py .. patch96.py, gate96.py, theme97.py, gate97.py: all the changes in the kernel and in the Gate, as replacements that stop when a text is not found (made on the sources of the version before).
tests/srv.py PORT [CERT KEY]: the web server of the tests; damaged.py PORT SEED: one that answers nearly right.
WAV=FILE ./host ...: what the sound card would get, 48 kHz, 16 bits, one channel; tests/cmpwav.py compares it with ffmpeg.
