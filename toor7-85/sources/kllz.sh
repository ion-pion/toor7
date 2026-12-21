#!/bin/sh
# kllz.sh Module - compiles Module.ll with -Oz (smallest code) into oz/Module.o, for the kernel
mkdir -p oz
sed -e '/^target /d' -e 's/^\(@[^ ]*\) = global/\1 = dso_local global/' -e 's/^\(define [^{]*\)) {$/\1) noredzone {/' $1.ll > oz/k_$1.ll &&
clang --target=x86_64-unknown-none -ffreestanding -fno-pic -mno-red-zone -Oz -Wno-override-module -c oz/k_$1.ll -o oz/$1.o
