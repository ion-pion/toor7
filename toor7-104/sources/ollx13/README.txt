OLLX 13 - the Oberon-07 -> LLVM IR compiler, English edition (15.12.2026). Pion & Claude.

The same compiler as OLLX 12, now English inside: comments, names, the labels and runtime names it writes into the .ll
(%done, %loop, @oll.eopen ...). Messages were already English. The Romanian module names in programs (Ceas, Fisier,
Ecran, Retea and their members) are still accepted next to File, Screen, Clock, Net. OLLX_NO_MAIN=1 replaces
OLLX_FARA_MAIN=1 (the old name still works). The Byz7 window protocol (ESC ]7777;ecran-nativ, $EULA_ECRAN) is unchanged,
because the phone app knows it by these names.

Checked: the Toor7-79 kernel, PIXIPOGO.ELF and ILYRIUM.ELF built with OLLX 13 give exactly the same machine code as
with OLLX 12 (regress.sh compares them). Do not mix .o files from OLLX 12 and 13 in one program: the shared buffers
have new names.

Files: XLIO (files), XLR (exact reals), XLS (scanner), XLB (objects, types), XLM (.smb symbol files), XLG (LLVM IR
generator), XLP (parser), Ollx (the command), Dosar (stand-in for the Eula folder module, for oberonc on a computer).
Build on a computer with oberonc (Java):
  cd clase && java -cp OBERONC/bin oberonc . ../XLIO.Mod ../XLR.Mod ../XLS.Mod ../XLB.Mod ../XLM.Mod ../XLG.Mod ../XLP.Mod ../Ollx.Mod
Use: OLLX_MODULE="A.Mod B.Mod Prog.Mod" java -cp clase:OBERONC/bin Ollx   -> A.ll B.ll Prog.ll
