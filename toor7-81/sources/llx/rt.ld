SECTIONS {
  . = 0x1000;
  .text : { *(.text*) }
  .rodata : { *(.rodata*) }
  .data : { *(.data*) }
  .bss : { *(.bss*) *(COMMON) }
  _end = .;
  __ehdr_start = 0;
  /DISCARD/ : { *(.note*) *(.comment) *(.eh_frame*) }
}
