#!/bin/sh
# kll.sh Modul - compileaza Modul.ll pentru nucleu: globale dso_local, fara red zone (intreruperile folosesc aceeasi stiva)
sed -e '/^target /d' -e 's/^\(@[^ ]*\) = global/\1 = dso_local global/' -e 's/^\(define [^{]*\)) {$/\1) noredzone {/' $1.ll > k_$1.ll &&
clang --target=x86_64-unknown-none -ffreestanding -fno-pic -mno-red-zone -O2 -Wno-override-module -c k_$1.ll -o $1.o
