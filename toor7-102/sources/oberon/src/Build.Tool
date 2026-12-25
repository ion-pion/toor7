Toor7 makes its programs by itself

1. The Oberon, all its modules, in the order of need:

Compiler.Compile Fonts.Mod Texts.Mod Viewers.Mod Oberon.Mod
  TextFrames.Mod System.Mod Edit.Mod XLIO.Mod XLR.Mod XLS.Mod
  XLB.Mod XLM.Mod XLG.Mod XLP.Mod Llx2.Mod Obj7.Mod
  Compiler.Mod Linux.Mod Cube.Mod Hello.Mod Hash5.Mod Cipher3.Mod
  Big4.Mod Aes1.Mod Roots2.Mod Cert4.Mod Tcp3.Mod Tls8.Mod Web.Mod
  House.Mod Find.Mod Shelf.Mod Sound.Mod Mp31.Mod CriV1.Mod CriS1.Mod
  Music.Mod Glow.Mod Pic6.Mod Pictures.Mod ~

System.Restart    the new ones come; the texts that were not stored are lost
System.Keep    sets aside the modules that run now, in KEEP/. If one day the
  Oberon cannot start with the new ones, it starts with these by itself.
  The first change of a system module does it too.
A new procedure with * is a new interface: the modules that import it must
be compiled again ("was compiled against another ...").

2. OBERON.ELF, the part that loads them (one line after the other ended):

Linux.Run OLLX.ELF Maths1.Mod Kern.Mod Mesh8.Mod Modules.Mod
Linux.Run LLX.ELF -o OBERON2.ELF Kern.smb Mesh8.smb Maths1.ll Modules.ll

3. A program for Linux and for the bridge:

System.Open SALUT13.MOD
Linux.Run OLLX.ELF SALUT13.MOD
Linux.Run LLX.ELF S13.ELF SALUT13.ll
Linux.Run S13.ELF

4. Pixipogo, a fairy:

Linux.Run OLLX.ELF @PLIST.TXT
Linux.Run LLX.ELF -t PIXI2.ELF @PLL.TXT
Linux.Run PIXI2.ELF

5. The compiler and the back end themselves:

Linux.Run OLLX.ELF Arg.Mod XLIO.Mod XLR.Mod XLS.Mod XLB.Mod XLM.Mod XLG.Mod XLP.Mod OllxN.Mod
Linux.Run LLX.ELF OLLX2.ELF XLIO.ll XLR.ll XLS.ll XLB.ll XLM.ll XLG.ll XLP.ll OllxN.ll
Linux.Run OLLX.ELF Arg.Mod Llx2.Mod LlxN.Mod
Linux.Run LLX.ELF LLX2.ELF Llx2.ll LlxN.ll
