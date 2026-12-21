echo "Pixipogo from its sources, inside Toor7 (OLLX + LLX, no clang):"
date +%s
./OLLX.ELF @PLIST.TXT > OLLX.LOG
date +%s
./LLX.ELF -t PIXI2.ELF @PLL.TXT
date +%s
