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
patch93.py .. patch96.py, gate96.py, theme97.py, gate97.py, patch98.py (with tls98.py, http98.py, nora98.py; roots98.py made 98/Roots2.Mod), patch99.py (with desk99.py, fairy99.py, nora99.py and the new files in 99/): all the changes in the kernel and in the Gate, as replacements that stop when a text is not found (made on the sources of the version before).
patch100.py (with nora100.py, juno100.py, desk100.py and the ten new modules and film.s in 100/): the films of Toor7-100, on the sources of 99.
tests/films: how the players were compared with ffmpeg on Linux (h.c the pictures, ha.c the sound, hb.c with tb.py the MP4 reader, fz.py and fzb.py damaged files).
patch101.py (with desk101.py and the new modules, disk.s and mesh8decl.txt in 101/): downloads, updates, VIOLA and PORTIA of Toor7-101, on the sources of 100.
tests/files: Arch2, Ily1, Ilyrium2 and Sum1 tried on Linux (mk.sh TEST MODULES); site101.py the test site, mk102.py a pretended next version, u*.py the updates in QEMU.
patch102.py (with desk102.py; Gate1i.Mod is made by 102/g1i.py and 102/whole.txt from Gate1h.Mod): the installer for the whole disk, switching off, the disk
in TITANIA, on the sources of 101.
tests/disk: i.py the installer in many situations, e1 ... e5.py the whole way in QEMU, ftb.c with one.sh the file system against a model.
patch105.py (with 105/): the keys that are held, the patient stick, and the modules of Pixipogo that 105/ makes from those of 104: let.py (Letters1, OllGL7), keys.py (Keys1), n/nora.py (Nora50), syn9.py
(Synth9), cub.py (CubN58); SynthT1.Mod is new and written whole.
tests/simulator: a window for Pixipogo on Linux without Toor7 (host.c draws nothing by itself: it gives the picture, the keys, the clock and the net to the same modules, linked by clang);
only for tests, nothing of it is on the stick. fuzz.py clicks and types at random. tests/grub/d5.py ... d7.py: the update from 104, on a disk where Toor7 is alone and on a stick.
patch104.py (with 104/, g1j.py makes Gate1j.Mod from Gate1i.Mod): back to the stick, on the sources of 103.
tests/grub: grub.c is a pretended GRUB of Fedora, first in the boot list; r1 ... r5.py start the laptop as Pion does, choosing the stick by hand.
patch103.py (with 103/): the films (Avc2, Movie2, Film2, film.s) and the second processor (Twin1, twin1.s), on the sources of 102.
tests/films: h2.c with mk.sh the decoder against ffmpeg, bit for bit; sim.c with mksim.sh the player with a clock made slower; frame.py where the picture stands, against ffmpeg;
b1 ... b3.py in QEMU (SMP=1 or 2 processors). film.s is cab.s, mc.s, px.s, sm.s, stage.s and rows.s, one after the other.
tests/srv.py PORT [CERT KEY]: the web server of the tests; damaged.py PORT SEED: one that answers nearly right; site.py: the pages NORA was tried on (http, TLS 1.2, 1.3 with three kinds of keys).
WAV=FILE ./host ...: what the sound card would get, 48 kHz, 16 bits, one channel; tests/cmpwav.py compares it with ffmpeg.
