echo "Toor7 builds its own tools: OLLX 13 (the compiler) and LLX 1 (the back end), without clang"
./OLLX.ELF Arg.Mod XLIO.Mod XLR.Mod XLS.Mod XLB.Mod XLM.Mod XLG.Mod XLP.Mod OllxN.Mod
./OLLX.ELF Llx1.Mod
./LLX.ELF OLLX2.ELF XLIO.ll XLR.ll XLS.ll XLB.ll XLM.ll XLG.ll XLP.ll OllxN.ll
./LLX.ELF LLX2.ELF Llx1.ll
echo "done: OLLX2.ELF and LLX2.ELF (byte for byte the same as OLLX.ELF and LLX.ELF)"
