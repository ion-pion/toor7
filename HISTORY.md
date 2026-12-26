# The history of Toor7 in this repository

Every version that was published here, with the commit that brought it. On 21 Dec 2026 the tree was tidied: the
intermediate versions were taken out of it, but git keeps everything. To bring a folder back:

```sh
git checkout 414ca49 -- toor7-81        # a folder taken out at the tidy-up
git checkout 3a51e0c -- toor7-83        # Toor7-83, taken out with 85
```

| Version | Date | Commit | What it brought | In the tree now |
|---|---|---|---|---|
| Toor7-49 | 11 Dec 2026 | `5256856` | the first kernel with no C: assembly + Oberon only (271 KB) | `toor7-49/` |
| Toor7-69 | 14 Dec 2026 | `5d28b4b` | the base: BusyBox shell, Linux bridge, native fairies (Romanian) | `toor7-69/` |
| Toor7-77 | 15 Dec 2026 | `5a20151`, `81dd4c4` | the English reference edition; ILYRIUM 1 | `toor7-77/` |
| Toor7-78 | 15 Dec 2026 | `5098129` | Wi-Fi steps 2 and 3 (WPA2 crypto, the card) | taken out |
| Toor7-79 | 15 Dec 2026 | `88ee059` | Pixipogo in English | taken out |
| OLLX 13 | 15 Dec 2026 | `9b4ff82`, `b52a5ea` | the compiler in English; on the phone (OLL3) | `ollx13/` |
| Toor7-80 | 15 Dec 2026 | `d8badb7` | OLLX native, compiles itself inside Toor7 | taken out (its phone kit is in `ollx13/phone/`) |
| Toor7-81 | 15 Dec 2026 | `18b697b` | LLX 1, our own x86-64 back end | taken out |
| Toor7-82 | 15 Dec 2026 | `bc78506` | LLX 2 (faster), Pixipogo built inside Toor7, the Fat8 fix | taken out |
| Toor7 A1 | 16 Dec 2026 | `d4dfafb` | Toor7 + Pixipogo hosted on Android | taken out |
| OLLX 14 | 16 Dec 2026 | `44106e9` | Net.ListenAll and Net.Ready: one app is server and interface | `ollx14/` |
| Toor7 F1 | 16 Dec 2026 | `b226a2c` | Toor7 + Pixipogo on Fedora, server on 7007 | taken out |
| Toor7 A5, F2 | 16 Dec 2026 | `8d7e2db` | BRING, the origin of the torus, sound on Fedora | A5: `android-a5/`; F2 taken out |
| Toor7-83, F3 | 21 Dec 2026 | `a8b86c9` | Gate 1b, Nora scrolls with keys, the synth fits (sound) | taken out (its image: release v83); F3 taken out |
| docs | 21 Dec 2026 | `c2360d9` | ARCHITECTURE.md | `ARCHITECTURE.md` |
| Toor7-84, F4 | 21 Dec 2026 | `414ca49` | the key queue | `toor7-84/`, `fedora-f4/` |
| tidy-up | 21 Dec 2026 | `3a51e0c` | 49 into its folder, versions out of the tree, Releases | |
| Toor7-85 | 21 Dec 2026 | `3ec8c8e` | sound on bare metal: the kernel plays the synth's ring | `toor7-85/` |
| Toor7-86 … 88 | 22 Dec 2026 | with 89 | 86: programs read in blocks; 87: the trace that found the freeze on AMD; 88: **the freeze mended** (sysret), both sound cards tried - the first version that ran Pixipogo on the real laptop | their notes are in `toor7-89/sources/` |
| Toor7-89 | 22 Dec 2026 | `099af52` | a calm picture (no wiping before every frame), 46 -> 63 frames a second on the laptop; Gate 1e | `toor7-89/` |
| Toor7-90 | 23 Dec 2026 | with 97 | keys and a still mouse everywhere, the fairies really built (MP3 decoder in Oberon, pictures, books) | the notes of 90 ... 97 are in `toor7-97/sources/` |
| Toor7-90c | 23 Dec 2026 | with 97 | "clean": BusyBox, Limine and the last programs in C are gone; a shell of our own | |
| Toor7-91 | 23 Dec 2026 | with 97 | the files of the house (`/files`), the internal disk, the installer (Gate 1f) | |
| Toor7-92 | 23 Dec 2026 | with 97 | 91 and 90c in one: only Oberon and assembly | |
| Toor7-93 | 23 Dec 2026 | with 97 | **the Oberon of Toor7** in place of the Unix shell: texts, commands, modules in the cells of the cube | |
| Toor7-94, 95 | 23 Dec 2026 | with 97 | 94: files from the net and from the house, a search; 95: music and pictures - 95 ran on the real laptop on 24 Dec | |
| Toor7-96 | 24 Dec 2026 | with 97 | the whole screen of the laptop (Gate 1g), an Oberon to click in, a key test on the screen | |
| Toor7-97 | 24 Dec 2026 | `a624339` | every screen gold on dark violet, as Byz7; the Gate draws its own pages (1h); ran on the real laptop on 24 Dec, but Nora did not reach the internet | `toor7-97/` |
| Stick 9 | 24 Dec 2026 | `a624339` | the phone app that writes the stick and knows the Gate | `stick9/` |
| Toor7-98 | 24 Dec 2026 | with 99 | Nora goes on the net by herself, over the kernel's own network; three certificates that were not Mozilla's are out; files are really deleted | its notes are in `toor7-99/sources/` |
| Toor7-99 | 24 Dec 2026 | `c178157` | screens made for a laptop, not for a phone; smooth letters and shapes; a quiet start (the package is 99b, without an old trial); **runs on the real laptop, and Nora is on the internet there** (24 Dec, in the evening) | `toor7-99/` |
| Toor7-100 | 25 Dec 2026 | with 101 | films: MP4, H.264 and AAC decoded in Oberon, in Nora and in Juno | its notes are in `toor7-101/sources/` |
| Toor7-101 | 25 Dec 2026 | `a60c4a8` | downloads of any size; Toor7 brings its next version itself, from the latest release here; Viola (ILYRIUM) and Portia (Z7 Arch); big files over plain http no longer come with holes | `toor7-101/` |
| Toor7-102 | 25 Dec 2026 | `5b31549` | the installer can give Toor7 the whole disk (Gate 1i); switching off; the updates on the disk bring the Gate too | `toor7-102/` |
| Toor7-103 | 26 Dec 2026 | with 104 | the films: turned as the phone was held; against the stutter, a faster decoder in two halves, on two processors | its notes are in `toor7-104/sources/` |
| Toor7-104 | 26 Dec 2026 | `3b20ab3` | Gate 1j: when Toor7 runs from the stick, "start again" and the installer come back to the stick, not to the GRUB on the disk. The first one installed alone on the disk of the real laptop | `toor7-104/` |
| Toor7-105 | 26 Dec 2026 | (this commit) | Nora in the colour of lavender, with tabs and menus; the synth written as texts, as in the Oberon; the kernel tells which keys are held | `toor7-105/` |

Toor7-77 … 81 have the Fat8 bug that 82 fixed. Toor7-49 … 87 freeze on AMD processors (mended in 88).
Toor7-69 … 97, A5 and F4 trust three certificates too many (put right in 98; see the README).
Toor7-98 … 100: a big file over plain http could come with holes in it (mended in 101). The ready USB images and `.pxp` packages of 83, 84, 85, 89, 97, 99, 101, 102, 104 and 105 are in Releases;
the older ones stay in their folders in git.
