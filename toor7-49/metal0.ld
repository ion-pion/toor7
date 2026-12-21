ENTRY(_start32)
SECTIONS {
  . = 0x100000;
  __load_start = .;
  .text : { *(.text.boot) *(.text*) }
  .rodata : { *(.rodata*) }
  .data : { *(.data*) }
  __load_end = .;
  .bss : { *(.bss*) *(COMMON) }
  __bss_end = .;
  /DISCARD/ : { *(.eh_frame) *(.comment) }
}
