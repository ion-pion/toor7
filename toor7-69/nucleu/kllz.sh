#!/bin/sh
# kllz.sh Modul - ca kll.sh, dar cu -Oz (cod cat mai mic) si obiectul in oz/
mkdir -p oz
sed -e '/^target /d' -e 's/^\(@[^ ]*\) = global/\1 = dso_local global/' -e 's/^\(define [^{]*\)) {$/\1) noredzone {/' $1.ll > oz/k_$1.ll &&
clang --target=x86_64-unknown-none -ffreestanding -fno-pic -mno-red-zone -Oz -Wno-override-module -c oz/k_$1.ll -o oz/$1.o
